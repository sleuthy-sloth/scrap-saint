# Repository Working Agreement

Read `docs/superpowers/specs/2026-08-22-scrap-saint-design.md` before proposing architecture or gameplay changes.

## Product constraints

- Use Godot 4.7.2-stable (pinned in `project.godot` and CI) and statically typed GDScript.
- Preserve the native Apple Silicon macOS target and 60 FPS performance budget.
- Keep the game offline; do not add runtime model calls or mandatory telemetry.
- Protect the five-region premium scope and the Ash Basin vertical-slice gate.
- Treat accessibility, save recovery, build validation, and content validation as required behavior.

## Model roles

- GPT-5.6 Sol owns architecture, integration, solver boundaries, cross-system changes, difficult debugging, performance, and final review.
- OX Alpha owns bounded prototypes, alternative solver approaches, generation fixtures, test ideas, balance critique, and adversarial review.
- Do not have both models edit the same feature concurrently.
- Every implementation task must name owned files, interfaces, invariants, performance budgets, tests, and exclusions.
- Prototype code enters production only after the integrator reviews it and relevant tests pass.

## Change discipline

- Keep the logical assembly graph independent of Godot presentation nodes.
- Prefer focused systems with typed public interfaces and bounded algorithms.
- Store content in validated typed Resources with stable identifiers.
- Add automated coverage for assembly topology, save ownership, generation reachability, and failure recovery.
- Record intentional GDD deviations in the pull request or commit message.
