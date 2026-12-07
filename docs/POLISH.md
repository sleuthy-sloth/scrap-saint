# Polish Ledger

Every system is measured against the seven criteria in
[`superpowers/plans/ash-basin-polished-slice-plan.md`](superpowers/plans/ash-basin-polished-slice-plan.md), section 3.

Key: `x` met, `~` partial, blank not met. Update this file at the end of every phase.

Status: Phase 0 and Phase 1 are committed to main and verified by CI run 6
(commit `c5a9d83`). Phase 2 is written in full (2a-2h: weapons and groups, mass
and stumble, heat consequences and venting, priority bands, hazards, cargo,
Focus Mode, field repair, the second route with six threats and the Tallyman,
and the acceptance spine), with tests, not yet run, not committed. All headless
tests passing is what `x` in Proven means here; nothing has been played by hand
yet, so no row is Feelable. CI only proves the code runs and its tests pass; it
says nothing about how the game feels.

| System | Complete | Proven | Legible | Feelable | Tunable | Accessible | Recoverable | Notes |
|---|---|---|---|---|---|---|---|---|
| Assembly graph and legal build validation | x | x |  |  |  |  |  | Overlays not built |
| Power flow and priority shedding | x | x |  |  |  |  |  | Bands settable per record; shedding follows them |
| Player-set priority bands | x |  |  |  |  |  |  | Three bands per record through the runtime API. No UI and no save persistence yet |
| Heat conduction | x | x |  |  |  |  |  | |
| Heat consequences (efficiency, damage, shutdown, fire) | x |  | ~ |  |  |  |  | HeatRegulator: four states, ambient cooling, distinct alert lines, heat HUD readout. Tests written, not yet run |
| Venting | x |  | ~ |  |  |  |  | Part-gated (emergency_vent tag), dumps 60 percent, exposes the Saint, repeated vents dump less. Tests written, not yet run |
| Mass, acceleration, braking | x |  |  |  |  |  |  | Tracked and legged profiles, slope grade and braking added. Tests written, not yet run |
| Support polygon and stumble | x |  | ~ |  |  |  |  | Hull from mobility boxes, mass-weighted centre of mass, margin-scaled threshold. Stumble logged and recovers. Tests written, not yet run |
| Weapons and firing arcs | x |  | ~ |  |  |  |  | Three behaviours in content (rivet gun, arc lance, rotary saw) with recoil and heat per shot applied on fire. Tests written, not yet run |
| Weapon groups | x |  | ~ |  |  |  |  | Three groups, per-weapon cooldowns survive switching; keys 1 2 3 and the HUD show the active group. Tests written, not yet run |
| Focus Mode | ~ | x | ~ |  |  |  |  | Wired into the expedition loop: Space slows the world to 0.25, a cooling weapon restores normal time. Refill simplified to whenever inactive |
| Damage cascade (armor, penetration, detach, volatile) | x | x |  |  |  |  |  | |
| Environmental damage sources | ~ |  | ~ |  |  |  |  | Ash Flare hazard zone heats the Saint; damage flows through the resolver. Electricity is Salt Relay content |
| Field repair at safe pads | ~ |  | ~ |  |  |  |  | Safe pads at extraction points, repair-material economy, threat advancement per action. Repair and brace are keyed (R and B); detach and reconnect await the Phase 3 workshop view |
| Threats and telegraphs | x |  | ~ |  |  |  |  | Six archetypes: patrol, telegraph, cancel, cooldown; stationary hazards; heat-attracted organisms; regional variant. Tests written, not yet run |
| Scavenger retreat and bargain | x |  | ~ |  |  |  |  | Rigs retreat below 35 percent integrity, surrender after two seconds, never attack again; attacking a surrendered crew destroys it for nothing. Tests written, not yet run |
| Salvage and cargo | ~ |  | ~ |  |  |  |  | Salvage definitions with mass; mass feeds mobility torque; jettison is irreversible and logged. Cargo does not shift the centre of mass yet |
| Expedition generation and reachability | x |  | ~ |  |  |  |  | Two routes (rail_cut, crane_forest). Crane forest's extraction requires the tracked profile, so a legged Saint falls back to the emergency chunks. 1000-seed sweeps for both. Tests written, not yet run |
| Defeat recovery | ~ | x |  |  |  |  |  | Heart kept, 40 to 70 percent of the wreck recovered. HUD shows the count only. No recovery screen, no emergency chassis |
| Tallyman guardian | x |  | ~ |  |  |  |  | Three phases (catalog beam marks an outer part, retrieval arms strike the mark, audit drones punish standing still); defeat by damage or by presenting the catalog plate. Tests written, not yet run |
| Settlement exchange | | | | | | | | Not built |
| Save and autosave | | | | | | | | Not built |
| Workshop UI and overlays | ~ | | | | | | | Session logic only, no UI |
| HUD and alert log | ~ |  | ~ | | | | | Heart, power margin, heat, cargo mass, weapon group and alert log. No per-part heat detail |
| Accessibility settings | ~ | | | | | | | Data resource only |
| Application shell and screens | ~ | x | | | | | | Expedition is a greybox screen. Route map, recovery and workshop are stubs |
| Art, audio and effects | | | | | | | | Primitive boxes only |

## Phase 1 deviations from the plan

- Two threat archetypes in the spine, not six. The other four belong to Phase 2.
- One route (`rail_cut`) with one normal chunk per slot. The second route and the Tallyman are Phase 2.
- Weapon recoil is computed and returned but not applied to the Saint. Stumble is Phase 2b.
- No runtime heat simulation in the expedition.
- Defeat is reported in the HUD. The recovery screen and rebuild flow are not built.


## Phase 2 progress

CI run 8, the first Phase 2 push, failed: a dropped `for` line in
`ExpeditionRun._spawn` broke the script's parse, so every suite referencing
`ExpeditionRun` failed to load; two test bugs in `test_mass_profiles` (a filler
mass small enough to leave the legged build spare torque, and a hull threshold
inside the right track's own footprint); and `HeatRegulator.step` now writes
temperatures per key instead of reassigning the typed dictionary from the
solver's return. CI now also publishes the full test output to the run's public
summary page, because GitHub gates job logs behind sign-in even on public
repositories.

Written: 2a weapons and targeting (WeaponSystem, three groups,
arc lance and rotary saw content), 2b mass, balance and stumble
(StabilityController, mobility profiles, slope and braking), 2c power and heat
consequences (HeatRegulator, venting, priority bands, the Ash Flare hazard), 2d
cargo with mass and jettison, and 2f Focus Mode wired into the loop.

Remaining in Phase 2: 2e the field repair view at safe pads, 2g the second route,
six threats and the Tallyman, 2h the acceptance spine.

Deviations so far:

- Aim is the nearest living threat; mouse aim over the active group arrives with
  controls in Phase 3e.
- Recoil is applied in the Saint's local space. The arena Saint does not rotate
  yet, so local and world match; revisit if rotation arrives.
- Collision disturbance has no source yet: the arena has no obstacles. The
  interface (`apply_impulse`) is ready for Phase 2's remaining work.
- Slope grade is a plan() input; no terrain produces one in the arena yet.
- Hazards damage through heat only: the Ash Flare raises part temperature and the
  consequences flow; no direct-damage hazard exists in Ash Basin content.
- Cargo mass feeds mobility torque but does not shift the centre of mass; bin
  positions arrive with the workshop.
- Priority bands are not persisted (there is no save system yet).
- Focus refill is simplified: it refills whenever inactive, not only during
  normal-speed movement and at safe pads.
- Ambient cooling (0.5 degrees per second) is a new tuning dial; most content
  heat_generation rates are small beside it, so weapons carry heat per shot.
- Field work is keyed (R repairs, B braces the worst-damaged part) rather than a
  dedicated field-workshop view; the full view is the Phase 3 workshop.
- The Tallyman's catalog plate is a pickup on the guardian route; presenting it
  is a key press (P). A marked part is tinted magenta in the greybox.
- The acceptance spine round-trips in-memory campaign state (cargo plus a graph
  snapshot), not a save file; the save system is Phase 3.
- The Latch settlement request is not in the acceptance spine yet; exchange
  arrives with Phase 3.
