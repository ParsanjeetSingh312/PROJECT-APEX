// A floor with grid lines drawn in WORLD space (metres), so you can judge
// speed and distance while testing the car.
// Thin lines every `cell_size` metres, turquoise lines every `cell_size * major_every`.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.30, 0.31, 0.33);
uniform vec3 line_color : source_color = vec3(0.75, 0.76, 0.78);
uniform vec3 major_line_color : source_color = vec3(0.0, 0.85, 0.80);
uniform float cell_size = 5.0;     // metres between thin lines
uniform float major_every = 10.0;  // a thick line every 10 cells (= 50 m)
uniform float line_width = 0.06;   // metres

varying vec3 world_pos;

void vertex() {
	// MODEL_MATRIX turns the mesh's own (local) position into a world position.
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Returns 1.0 on a grid line and 0.0 between lines, with soft (anti-aliased) edges.
// `blur` is how much the position changes per pixel, so far-away lines stay smooth.
float grid(vec2 p, vec2 blur, float size, float width) {
	vec2 dist = abs(fract(p / size - 0.5) - 0.5) * size;  // distance to nearest line
	vec2 line = 1.0 - smoothstep(vec2(width) - blur, vec2(width) + blur, dist);
	return max(line.x, line.y);
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 blur = fwidth(p);
	float minor = grid(p, blur, cell_size, line_width);
	float major = grid(p, blur, cell_size * major_every, line_width * 2.0);
	vec3 col = mix(base_color, line_color, minor * 0.6);
	col = mix(col, major_line_color, major);
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
