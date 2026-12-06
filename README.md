![Scrap Saint](docs/media/banner.svg)

# Scrap Saint

![Godot 4.x](https://img.shields.io/badge/engine-Godot%204.x-478cbf)
![GDScript](https://img.shields.io/badge/GDScript-statically%20typed-6d9e3f)
![macOS Apple Silicon](https://img.shields.io/badge/macOS-Apple%20Silicon-black)
![Status](https://img.shields.io/badge/status-pre--production%20vertical%20slice-orange)

*Carry the heart. Rebuild the Saint. Salvage what remains.*

## About

*Scrap Saint* is a real-time isometric salvage roguelite. You carry an ancient machine-heart across a dying industrial world, rebuilding its body from whatever survives each expedition.

The remaining settlements call machines containing these hearts **Saints**. The Saints are not supernatural, but generations of ritual have grown around technology nobody fully understands. You are a young Keeper guiding the last unclaimed Saint toward the dormant Crown Engine, an atmospheric machine that may stabilize the wasteland.

You are an inventive field engineer, not a pilot collecting better loot. You bolt together an awkward machine from mismatched industrial relics, discover how it moves, compensate for its flaws, and return with stories written directly onto its damaged body.

Survival matters, but the journey is about what you build and whom that construction serves. The finished game is planned as a premium, offline, single-player macOS experience built around keyboard, mouse, and trackpad.

## Features

These systems are design targets for the vertical slice and full campaign, not shipped features. The design avoids invisible item-score arithmetic, random rarity colors, and large collections of percentage modifiers; every build rule must be explainable through overlays, previews, and visible behavior.

- **Physical assembly graph** — every part occupies real space; position changes balance, protection, firing arcs, heat exposure, and whether a severed connection disables downstream systems.
- **Power network with priority shedding** — power travels through structural connectors; three priority bands let low-priority consumers shut down first when supply drops.
- **Heat network with conductive transfer and venting** — adjacent conductive faces share heat; pumps move it toward sinks and radiators; venting reveals the Saint at a cost.
- **Mass, balance, and support polygon** — total mass affects acceleration and slope handling; center of mass is projected against the support polygon formed by active mobility parts.
- **Damage visible on silhouettes** — armor protects what it covers, penetrating hits damage attached parts behind the impact, and destruction changes the Saint's silhouette before the player reads a number.
- **Deterministic semi-procedural expeditions** — routes are assembled from authored chunks and seeded for reproducibility; required paths remain reachable by the validated mobility profile.
- **Settlement requests with real consequences** — fulfilling or refusing requests changes local infrastructure and grants route intelligence, recovery support, repairs, fabrication patterns, or story consequences.
- **Defeat recovery without permadeath** — a disabled Saint ejects its heart into a recovery capsule; the Reliquary retrieves the heart and a portion of the wreckage, then fabricates an emergency chassis if needed.
- **Accessibility-first controls and overlays** — scalable HUD, high-contrast network patterns, color-independent indicators, reduced motion, aim assistance, target lock, expanded Focus Mode, adjustable damage and salvage recovery, and full key remapping.

## The Five Regions

| Region | Landscape | Mechanical Lesson |
|---|---|---|
| **Ash Basin** | Open scrapyards, collapsed rail lines, ash dunes, and crane forests. | Assembly, extraction, basic power, and physical damage. |
| **Salt Relay** | Reflective flats crossed by transmission towers and electrical storms. | Conductivity, grounding, power buffering, and route timing. |
| **Verdant Works** | An overgrown chemical works where aggressive plant life consumes industrial heat. | Corrosion, heat signatures, biological hazards, and nonviolent traversal. |
| **Glass Furnace** | Ceramic foundries, lava channels, mirrored slag, and abandoned fabrication lines. | Extreme heat, armor tradeoffs, coolant routing, and replacement labor. |
| **Crown Engine** | A vertical industrial pilgrimage road leading into the atmospheric machine. | Synthesis of power, heat, balance, cargo, and settlement support. |

## Screenshots

Media will land here with the first playable greybox build.

## Development Status

Pre-production. The Ash Basin vertical slice is in progress per [`docs/superpowers/plans/2026-08-22-ash-basin-vertical-slice.md`](docs/superpowers/plans/2026-08-22-ash-basin-vertical-slice.md). The complete design baseline lives in [`docs/superpowers/specs/2026-08-22-scrap-saint-design.md`](docs/superpowers/specs/2026-08-22-scrap-saint-design.md).

The vertical slice is the production gate: full campaign work begins only if external players can build without developer help, understand a major failure, recover from defeat, and create multiple viable machine shapes.

Shipped so far:

- Pure assembly model, build validator, power and heat solvers, reversible workshop commands, Saint runtime with damage cascades and field repair, and 35 Ash Basin part definitions in `content/parts/ash_basin/`.
- Headless test suites run by `tests/test_runner.gd`, and a navigable application shell with a stub screen per mode.

The Ash Basin vertical slice is written: Phases 0–1 are verified by CI; Phase 2 is written in full and awaiting its CI run. It draws two routes with three weapon behaviours in three selectable groups (firing arcs, blocked lines, recoil, heat per shot), a balance and stumble model over the support polygon, a heat simulation with efficiency loss, condition damage, shutdown, fire and part-gated venting, six threat archetypes with telegraphs (including scavenger retreat and bargain), the Tallyman guardian with three phases and two defeat paths, an environmental hazard zone, salvage and cargo with mass and jettison, field repair at safe pads, Focus Mode, and defeat recovery, as a greybox screen. CI runs all 29 headless suites, imports the project, and exports an unsigned universal macOS build to `build/ScrapSaint.zip`. Nothing has been played by hand yet, so the mechanics are proven by tests but not felt. There is no art, audio, campaign, or settlement layer. Progress is tracked in [`docs/POLISH.md`](docs/POLISH.md).

Phase 2 of [`docs/superpowers/plans/ash-basin-polished-slice-plan.md`](docs/superpowers/plans/ash-basin-polished-slice-plan.md) is written in full and awaiting its CI run. Next: Phase 3 (legibility and depth) — the workshop UI, teaching, telegraph presentation, inventory, exchange, upgrades, and real controls.

## Getting Started (development)

```bash
git clone <repository-url>
cd scrap-saint
```

Bootstrap the Godot project cache:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
```

Run the headless test suite:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_runner.gd
```

Developed against Godot 4.7.2 stable on macOS.

## Repository Layout

```text
.
├── src/            # Godot source (app shell, assembly, solvers, UI)
├── tests/          # Headless GDScript test suites and runner
├── content/        # Validated Godot Resources (parts, regions, settlements)
├── docs/
│   ├── media/      # Banner and future screenshots
│   └── superpowers/# GDD, plans, and specifications
├── project.godot   # Godot project configuration
└── README.md       # This file
```

`content/parts/ash_basin/` holds the 35 Ash Basin part definitions.

## Roadmap

Milestones from the GDD production plan. Each milestone gates the next; the plan protects the five-region premium scope and treats accessibility, save recovery, build validation, and content validation as required behavior.

1. **Mechanical foundation** — pure assembly model, component resources, attachment and collision validation, power and heat solvers, build serialization, greybox movement arena.
2. **Vertical slice** — the Ash Basin opening with workshop, route map, 35 component definitions, legged and tracked locomotion, two routes, six threats, the Tallyman guardian, and defeat recovery.
3. **Production systems** — all component families, inventory, fabrication, settlement exchange, Reliquary progression, expedition tools, full recovery rules, and content validation.
4. **Campaign content** — Salt Relay, Verdant Works, Glass Furnace, and Crown Engine, each validated and playtested before the next begins.
5. **Replayability and release** — New Pilgrimage mode, final accessibility work, balance passes, performance optimization, localization preparation, signing, notarization, and release packaging.

## Model Workflow

- **GPT-5.6 Sol** — lead architect and integrator; owns assembly and solver boundaries, cross-system changes, difficult debugging, performance optimization, save compatibility, and release acceptance.
- **OX Alpha** — independent prototyper and adversarial reviewer; owns isolated prototypes, alternate solver approaches, generation fixtures, test generation, balance critique, and adversarial review.

See [AGENTS.md](AGENTS.md) for the full repository working agreement.

## Rights

This repository is public, but no open-source license has been selected. No license to copy, modify, or distribute the project is granted until a `LICENSE` file is added by the repository owner.
