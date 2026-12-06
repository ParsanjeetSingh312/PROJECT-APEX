# Project Apex — Scope, deployment and publishing

**Updated:** 2026-12-06 · [GDD](GDD.md) · [Roadmap](ROADMAP.md)

*Scope* means how big the job is: how much content, how long it takes, where it ships and what it costs. Store fees and rules change, so re-check each number on the store's own site before you rely on it.

## 1. How big is the game?

| Content | Count (full game) |
|---|---|
| Cars | 1 car model, about 10 liveries (player plus AI teams) |
| Circuits | 3 original circuits (Miami, Las Vegas, Japan), each 4.5–6 km |
| Story | 3 stories × 3–5 chapters = 9–15 chapters |
| Characters | 3 main drivers plus about 3–6 side characters (rivals, team boss) |
| Cutscenes | about 15–30 short scenes |
| Music | about 9–12 original tracks (3–4 per city plus menus) |
| Sound | engine set, tires, surfaces, impacts, 3 city ambiences, UI |
| Modes | Story, Time Trial, Quick Race |

**Not in scope:** online multiplayer (racing netcode is a huge project of its own), weather and rain (maybe after release), career management, licensed teams or circuits.

## 2. How long will it take?

Two beginners, about 8–10 hours a week each:

| Milestone | Cumulative time | What you have |
|---|---|---|
| M1 greybox drive | 1.5–2.5 months | It feels like an F1 car |
| M2 Miami greybox time trial | 2.5–4 months | Full laps, 4 cameras |
| **M3 vertical slice** | **5–8 months** | Real car, sound, Miami look, menus; shareable .exe |
| M4 race day | 6–10 months | 10-car races against AI |
| M5 first story | 8–13 months | Miami story complete |
| M6 all three stories | 11–19 months | Vegas and Japan complete |
| **M7 release** | **14–24 months** | On Steam |

The biggest swing factor is **art time** (car, three environments, characters). If M3 takes much longer than 8 months, cut to **one story and Time Trial** for a first release, then add Vegas and Japan as free updates.

## 3. Where can it ship?

| Platform | Verdict | Why |
|---|---|---|
| **Windows PC** | ✅ Launch platform | Godot exports directly; this is where most racing players are |
| **Linux / Steam Deck** | ✅ Shortly after | Godot exports to Linux natively. For Deck: gamepad-only menus, a 1280×800 layout, the Low preset at 30+ FPS |
| **macOS** | 🟡 Later | Godot supports it, but signing and notarising builds needs an Apple Developer account (US$99 a year) and a Mac to test on |
| **Web browser** | ❌ | Godot's web export doesn't support the Forward+ renderer, and the game is too heavy |
| **Mobile** | ❌ | Realistic 3D racing at this detail is too heavy, and touch controls are a different game |
| **PlayStation / Xbox / Switch** | ❌ for now | Godot can't export to consoles by itself. It needs a porting partner (W4 Games or similar), approved developer accounts and dev kits. Revisit only after a successful PC launch |

## 4. Where to publish

| Store | Cost to list | Store's cut | Use it for |
|---|---|---|---|
| **itch.io** | Free | You choose (default 10%, can be 0%) | Private playtests from M3, then a free public demo (Miami Time Trial) |
| **Steam** | US$100 per game (Steam Direct), recouped after the game earns US$1,000 | 30% (lower above US$10M and US$50M in sales) | Main release |
| Epic Games Store *(later)* | Free to self-publish | 12% | Second storefront after Steam |

**Steam timeline rules** (check current rules on Steamworks):
- After paying the fee there is a **30-day wait** before you can release.
- The "Coming Soon" store page must be live for **at least 2 weeks** before release. Put it up much earlier (at M5) to collect **wishlists**, because wishlists are what Steam's algorithm watches.
- The store page and the build are both reviewed (allow about a week).
- **Steam Next Fest:** a free demo festival several times a year. Enter with the Miami demo.

**Release plan:** M3 private itch playtests → public itch demo → M5 Steam "Coming Soon" page → Next Fest with demo → M7 release.

## 5. What will it cost?

| Item | Cost |
|---|---|
| Godot, Blender, Krita, Material Maker, Audacity, Effekseer, VS Code, Git | Free |
| Godot royalties | None, ever (MIT licence) |
| Steam Direct fee | US$100 (recouped after US$1,000 in sales) |
| Reaper (optional) | US$60 |
| Gamepad (if you don't have one) | about US$40–60 |
| Apple Developer (only if shipping macOS) | US$99 a year |
| Music, sound, models | US$0, because we make them (pillar 4) |
| **Minimum total to release on Steam** | **about US$100** |

## 6. System requirements (draft, confirmed in Phase 13)

| | Minimum | Recommended |
|---|---|---|
| OS | Windows 10 64-bit | Windows 11 64-bit |
| CPU | 4-core, 2.5 GHz (Intel i5 8th gen / Ryzen 3) | 6-core (i5 12th gen / Ryzen 5 5600) |
| RAM | 8 GB | 16 GB |
| GPU | Intel Iris Xe / GTX 1050 Ti (Low, 720p) | GTX 1660 Super / RTX 2060 (High, 1080p 60 FPS) |
| Storage | 6 GB [ASSUMPTION] | 6 GB SSD |

**Estimated download size:** 3–6 GB. Textures are most of it: the car with liveries about 0.3 GB, each circuit about 1–1.5 GB, audio and music about 0.3–0.5 GB.

## Legal and IP

These rules keep the game safe to sell (decision D-005):
- **Don't use** "F1", "Formula 1", "Formula One", "FIA", F1 logos or fonts in the title, store page or game. Say "open-wheel racing" or "formula-style racing".
- **No real teams, drivers, sponsors or car designs.** Invent original teams, liveries and sponsor brands; designing them is fun, and it's yours.
- **Circuits:** setting a race in Miami, Las Vegas or a Japanese city is fine. **Copying an official circuit's layout, name or branding is not.** "Suzuka Circuit" is a trademark, so the Japan track gets an original name and layout that captures the *feel* (hills, a flowing rhythm, blossoms).
- **Sound:** record or synthesise our own. Never sample TV broadcasts, games or YouTube.
- **Inspiration ≠ copying:** Battlefield 1 inspires only the *structure* (separate stories, shared cause). Its characters, story and look are not used.
- **Fonts:** only fonts whose licence allows commercial games (for example, SIL Open Font License fonts from Google Fonts).
- **Open-source credits:** Godot, Jolt, Terrain3D and Effekseer use permissive licences (mostly MIT). Ship their licence texts in a Credits screen or a `licenses/` file.
- **Placeholder and AI-generated assets:** never in a release build (pillar 4). Files are named `ph_*` so they're easy to find.
- **Age rating:** Steam uses a content questionnaire. A racing game with no violence rates for all ages.
- **Privacy:** if the game collects no personal data and has no online features, the privacy policy is short and simple.
