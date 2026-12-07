# Project Apex *(working title)*

An original, realistic 3D open-wheel racing game built in **Godot 4.7** by two people learning game development as they go. It has three separate driver stories set in **Miami**, **Las Vegas** and **Japan**.

## Start here
0. **[PRD](docs/PRD.md):** everything in one place: what we're making, what's built, what's next. **New teammate or new Claude session? Read this first.**
1. **[GDD](docs/GDD.md):** what the game is (one page).
2. **[Roadmap](docs/ROADMAP.md):** the 14 phases, with tasks, terms explained, and which repos and skills each phase uses.
3. **[Tools](docs/TOOLS.md):** what to install, and when.
4. **[Architecture](docs/ARCHITECTURE.md):** how the project is organised.
5. **[Scope and publishing](docs/SCOPE-AND-PUBLISHING.md):** size, timeline, platforms, stores, costs, legal.
6. **[Reference checklist](reference/README.md):** the screenshots to collect before building.
7. **[Working together](CONTRIBUTING.md):** how the two of us share the repo, branches and pull requests.
8. **[CLAUDE.md](CLAUDE.md):** the rules Claude Code follows in this repo.

## Folders
| Folder | What's in it |
|---|---|
| `docs/` | Design and planning documents |
| `lessons/` | A short note for each finished task |
| `reference/` | Your inspiration screenshots (never shipped) |
| `art-source/` | Working files: Blender, Krita, raw audio, Effekseer projects |
| `native/` | C++ GDExtension code (from Phase 10) |
| `tools/` | Helper scripts |
| `game/` | **The Godot project** (open `game/project.godot` in Godot 4.7.2) |

## Current status
Phases 0–1 done, Phase 2 (F1 physics) mostly working, Phase 3 started: a drivable 5.4 km Miami greybox circuit with barriers and fences. **Next:** lap timer (P3.5), Terrain3D surroundings (P3.4), `CarSpec` and gearbox (P2.2, P2.6). Details in the [PRD](docs/PRD.md#6-where-we-are-now-2026-12-07).
