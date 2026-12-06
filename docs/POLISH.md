# Polish Ledger

Every system is measured against the seven criteria in
[`superpowers/plans/ash-basin-polished-slice-plan.md`](superpowers/plans/ash-basin-polished-slice-plan.md), section 3.

Key: `x` met, `~` partial, blank not met. Update this file at the end of every phase.

Status: Phase 0 and Phase 1 are committed to main and verified by CI run 6
(commit `c5a9d83`): all 16 headless suites pass, the project imports, and the
universal macOS build exports. All headless tests passing is what `x` in Proven
means here; nothing has been played by hand yet, so no row is Feelable. CI only
proves the code runs and its tests pass; it says nothing about how the game feels.

| System | Complete | Proven | Legible | Feelable | Tunable | Accessible | Recoverable | Notes |
|---|---|---|---|---|---|---|---|---|
| Assembly graph and legal build validation | x | x |  |  |  |  |  | Overlays not built |
| Power flow and priority shedding | ~ | x |  |  |  |  |  | Player priority bands missing |
| Player-set priority bands | | | | | | | | Not built |
| Heat conduction | x | x |  |  |  |  |  | |
| Heat consequences (efficiency, damage, shutdown, fire) | ~ | ~ |  |  |  |  |  | Partial |
| Venting | | | | | | | | Not built |
| Mass, acceleration, braking | x | x |  |  |  |  |  | |
| Support polygon and stumble | ~ | ~ |  |  |  |  |  | Stumble not built |
| Weapons and firing arcs | ~ | x |  |  |  |  |  | One rivet gun. Range, arc and blocked line are tested. Recoil is computed but not applied (stumble is 2b) |
| Weapon groups | | | | | | | | Not built |
| Focus Mode | | | | | | | | Not built |
| Damage cascade (armor, penetration, detach, volatile) | x | x |  |  |  |  |  | |
| Environmental damage sources | | | | | | | | Not built |
| Field repair at safe pads | ~ | x |  |  |  |  |  | Logic only, no view |
| Threats and telegraphs | ~ | x | ~ |  |  |  |  | Two archetypes. Telegraph, cancel and cooldown. Telegraph shown by colour only. No navigation, no scavenger behaviour |
| Scavenger retreat and bargain | | | | | | | | Not built |
| Salvage and cargo | ~ | x |  |  |  |  |  | One pickup in the route. Cargo is a count, not mass |
| Expedition generation and reachability | ~ | x |  |  |  |  |  | One normal chunk per slot in content, so visits do not change the layout yet. 1000-seed sweep in tests |
| Defeat recovery | ~ | x |  |  |  |  |  | Heart kept, 40 to 70 percent of the wreck recovered. HUD shows the count only. No recovery screen, no emergency chassis |
| Tallyman guardian | | | | | | | | Not built |
| Settlement exchange | | | | | | | | Not built |
| Save and autosave | | | | | | | | Not built |
| Workshop UI and overlays | ~ | | | | | | | Session logic only, no UI |
| HUD and alert log | ~ | | ~ | | | | | Heart, power margin, salvage and alert log. No heat readout |
| Accessibility settings | ~ | | | | | | | Data resource only |
| Application shell and screens | ~ | x | | | | | | Expedition is a greybox screen. Route map, recovery and workshop are stubs |
| Art, audio and effects | | | | | | | | Primitive boxes only |

## Phase 1 deviations from the plan

- Two threat archetypes in the spine, not six. The other four belong to Phase 2.
- One route (`rail_cut`) with one normal chunk per slot. The second route and the Tallyman are Phase 2.
- Weapon recoil is computed and returned but not applied to the Saint. Stumble is Phase 2b.
- No runtime heat simulation in the expedition.
- Defeat is reported in the HUD. The recovery screen and rebuild flow are not built.
