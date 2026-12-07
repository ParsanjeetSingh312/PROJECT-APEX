class_name TireModel
## The tyre grip curve: Hans Pacejka's "Magic Formula", used by real tyre engineers.
##
##     force = D · sin(C · atan(B · slip))
##
## - slip: how much the tyre slides (slip angle, slip ratio, or both combined).
## - D: the PEAK force = grip coefficient × the weight pressing on the tyre.
## - B: how steeply grip rises with a little slip (stiffness).
## - C: the shape. Above 1 the curve goes up, peaks, then FALLS again.
##
## That fall is the important part: a tyre slid past its peak grips LESS, so a slide
## feeds itself and the car snaps. Our numbers (B 20, C 1.3) peak at about 7.5° of slip
## angle, and a tyre sliding fully sideways keeps about 91 % of its peak grip: enough
## fall to feel the limit, gentle enough to catch a slide.
## A locked wheel (slip 1.0) keeps about 77 %.


## Force for a given slip, using the curve above (the sign of slip carries through).
static func magic_formula(slip: float, peak: float, b: float, c: float) -> float:
	return peak * sin(c * atan(b * slip))
