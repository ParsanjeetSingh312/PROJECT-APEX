# Project Apex — Tools

**Updated:** 2026-12-06 · [Roadmap](ROADMAP.md)

Every tool below is free unless its cost is listed. "Phase" is when you first need it, so don't install everything on day one.

**On this laptop right now:** Git ✅ and Python ✅ are installed. Godot, Blender, Git LFS and VS Code are still to install (task P0.1).

## Core (Phase 0)
| Tool | Cost | What we use it for | Get it |
|---|---|---|---|
| **Godot 4.7.x** (standard, *not* .NET) | Free, MIT | The engine and editor | [godotengine.org/download](https://godotengine.org/download) |
| **Git** | Free | Version history | ✅ installed |
| **Git LFS** | Free | Big files (models, sounds, textures) | [git-lfs.com](https://git-lfs.com) |
| **GitHub** (private repo) | Free | Sharing code between you two, plus a task board (GitHub Projects) | [github.com](https://github.com) |
| **GitHub Desktop** *(optional)* | Free | Git with buttons instead of commands | [desktop.github.com](https://desktop.github.com) |
| **VS Code** + **godot-tools** extension | Free | A comfier code editor (Godot's built-in editor works too) | [code.visualstudio.com](https://code.visualstudio.com) · [godot-vscode-plugin](https://github.com/godotengine/godot-vscode-plugin) |
| **Discord** | Free | Talking, screen-sharing while pair-programming | [discord.com](https://discord.com) |

## Art: 3D, textures, 2D (Phases 3, 5, 7)
| Tool | Cost | What we use it for | Get it |
|---|---|---|---|
| **Blender** (latest LTS) | Free | Modelling the car, track props, characters; UVs, baking, export to `.glb` | [blender.org](https://www.blender.org/download/) |
| **Material Maker** | Free, open source (built with Godot) | Making PBR textures from nodes: asphalt, carbon fibre, kerbs | [materialmaker.org](https://www.materialmaker.org) |
| **Krita** | Free | Painting textures, livery designs, UI art | [krita.org](https://krita.org) |
| **Inkscape** | Free | Vector logos for original sponsors and team badges, HUD icons | [inkscape.org](https://inkscape.org) |
| **ArmorPaint** *(optional)* | Small fee, or free if built from source | Painting directly on the 3D car, like Substance Painter | [armorpaint.org](https://armorpaint.org) |
| **PureRef** | Free (pay what you want) | Mood boards of your reference screenshots | [pureref.com](https://www.pureref.com) |
| **TerraForge3D** *(optional)* | Free | Generating terrain heightmaps for Terrain3D | [GitHub](https://github.com/Jaysmito101/TerraForge3D) |
| **Mixamo** | Free (Adobe account) | Base character animations for story mode (Phase 11) | [mixamo.com](https://www.mixamo.com) |

## Audio (Phase 6)
| Tool | Cost | What we use it for | Get it |
|---|---|---|---|
| **Audacity** | Free | Cutting, looping and cleaning recordings | [audacityteam.org](https://www.audacityteam.org) |
| **Reaper** | 60-day trial, then US$60 personal licence | Full audio workstation: engine layers, mixing, music | [reaper.fm](https://www.reaper.fm) |
| **LMMS** *(free alternative to Reaper)* | Free | Making music | [lmms.io](https://lmms.io) |
| **Vital** | Free tier | Synthesiser: music, electric-motor whine, synthesised engine experiments | [vital.audio](https://vital.audio) |
| A phone or handheld recorder | — | Recording real sounds: engines (with permission), crowds, sea, gulls | — |

## VFX (Phase 7)
| Tool | Cost | What we use it for | Get it |
|---|---|---|---|
| **Effekseer** editor + Godot plugin | Free, MIT | Tire smoke, sparks, heat haze, petals | [effekseer.github.io](https://effekseer.github.io/en/) |

## Godot plugins (installed into `game/addons/` when their phase starts)
| Plugin | Phase | What for |
|---|---|---|
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) | 3 | Terrain around the circuits |
| [Effekseer for Godot](https://github.com/effekseer/EffekseerForGodot) | 7 | Playing Effekseer effects |
| [GdUnit4](https://github.com/MikeSchulze/gdUnit4) | 2 | Automated tests |
| [Road Generator](https://github.com/TheDuckCow/godot-road-generator) *(optional)* | 3 | Roads from splines, if we don't write our own |
| [GodotSteam](https://github.com/GodotSteam/GodotSteam) | 13 | Steam achievements and overlay |

**Before installing any plugin,** check its releases page says it supports Godot 4.7.

## C++ (Phase 10)
| Tool | Cost | What we use it for | Get it |
|---|---|---|---|
| **Visual Studio 2022 Community** ("Desktop development with C++") | Free | C++ compiler (MSVC) and debugger | [visualstudio.microsoft.com](https://visualstudio.microsoft.com/vs/community/) |
| **SCons** | Free (installed with Python's `pip`) | Builds the GDExtension | [scons.org](https://scons.org) |
| **godot-cpp** | Free | C++ bindings for Godot | [GitHub](https://github.com/godotengine/godot-cpp) |

## Testing, profiling, capture
| Tool | Cost | What we use it for |
|---|---|---|
| Godot **Profiler / Monitors** (built in) | Free | Finding what's slow |
| [**RenderDoc**](https://renderdoc.org) | Free | Inspecting a single GPU frame (Phase 7+) |
| [**OBS Studio**](https://obsproject.com) | Free | Recording gameplay for playtests and trailers |

## Publishing (Phase 13)
| Tool | Cost | What we use it for |
|---|---|---|
| [**itch.io**](https://itch.io) + [**butler**](https://itch.io/docs/butler/) | Free | Playtest builds and demo uploads |
| [**Steamworks**](https://partner.steamgames.com) | US$100 per game (Steam Direct fee) | The Steam release |

## Hardware
- **A gamepad** (Xbox or PlayStation): strongly recommended from Phase 1. The handling is tuned for it.
- **Steering wheel and pedals:** optional, Phase 13.
- **Headphones:** essential in Phase 6.
- **Your friend's PC:** if it has a dedicated GPU, use it as the "target PC" for performance checks.
