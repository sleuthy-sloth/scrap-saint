# Plan: Ash Basin Vertical Slice to Polished Release

**Revision 2.** Revision 1 planned the missing content and presentation. This revision
addresses a larger problem it missed: **about a third of the mechanics the spec defines
for the slice are not built and were not scheduled.** You cannot polish mechanics you
have not built, and you cannot polish a game you cannot play. So this plan reorders the
whole thing around a thin playable spine, adds a first-class mechanics-completion phase,
and makes polish a continuous practice with a named convergence phase at the end.

Design authority remains [`../specs/2026-08-22-scrap-saint-design.md`](../specs/2026-08-22-scrap-saint-design.md)
(referred to below as "the spec"). The older task plan
[`2026-08-22-ash-basin-vertical-slice.md`](2026-08-22-ash-basin-vertical-slice.md) is
still the contract for tasks 2–6, which are implemented.

---

## 1. The stance

Three changes of principle from revision 1.

**Polish is not a phase, it is a habit with a deadline.** Every phase below ends with its
own polish items checked. Phase 5 then converges on the accumulated debt. A plan that
puts "polish" in one late box always discovers, at the end, that the thing being polished
was never fully built.

**Prove the loop thin before widening it.** Revision 1 went straight from logic to a full
35-part, two-route, six-threat game. That is the standard way a vertical slice dies: a
month of work with nothing playable, then a rush. This plan hits **a complete playable
expedition** at roughly week two of work, then widens it.

**Mechanics completeness is a gate, not an aspiration.** The spec's slice includes
systems revision 1 never scheduled: weapons with firing arcs, heat consequences, venting,
cargo mass as a real tradeoff, player-set power priorities, field repair at safe pads,
scavenger retreat and bargaining. §2 lists every one. §3 defines what "completely
polished" means for each, as a checklist that can be argued with.

---

## 2. Mechanics coverage: what the spec requires against what exists

Built means code exists. Proven means tests exist. Legible means a player can see it.

| Spec rule | Built | Proven | Legible | Owner phase |
|---|---|---|---|---|
| §4.3 legal build requirements | yes | yes | no | 2, 3 |
| §4.4 power flow + shedding | yes | yes | no | 3 |
| §4.4 **player-set priority bands** (three) | **no** | no | no | 2 |
| §4.4 emergency heart power | yes | yes | no | 3 |
| §4.5 heat conduction | yes | yes | no | 3 |
| §4.5 **vent heat: reveal + hazard cost** | **no** | no | no | 2 |
| §4.5 **heat consequences: efficiency loss, condition damage, shutdown, fire** | partial | partial | no | 2 |
| §4.6 mass, acceleration, braking | yes | yes | no | 3 |
| §4.6 support polygon, slope handling | partial | partial | no | 2 |
| §4.6 **stumble under recoil, collision, sharp turn** | **no** | no | no | 2 |
| §4.7 **weapon firing arcs, blocked arcs, recoil** | **no** | no | no | 2 |
| §4.7 **three weapon groups** | **no** | no | no | 2 |
| §5.2 **Focus Mode at 25%, draining meter** | **no** | no | no | 2 |
| §5.2 telegraphs: direction, charge, target area | no | no | no | 2, 4 |
| §5.3 damage: armor, penetration, detach, volatile | yes | yes | no | 3 |
| §5.3 **environmental damage sources** | **no** | no | no | 2 |
| §5.4 **field repair at safe pads: reroute, brace, jettison** | logic only | yes | no | 2 |
| §5.4 threat advancement per field action | no | no | no | 2 |
| §5.5 four threat behaviours **plus scavenger retreat and bargain** | no | no | no | 2 |
| §6.1 salvage types, scan vs full condition | no | no | no | 3 |
| §6.1 **cargo mass competing with mobility, heat, survivability** | **no** | no | no | 2 |
| §6.2 inventory filters, build templates with substitutions | no | no | no | 3 |
| §6.3 emergency fabrication (no-cost legal build) | no | no | no | 3 |
| §6.4 settlement exchange: **both sides of the trade shown** | no | no | no | 3 |
| §8.1/8.2 Keeper knowledge, Reliquary upgrade branches | no | no | no | 3 |
| §9.3 controls incl. weapon-group inputs, remapping | no | no | no | 3 |
| §9.4 accessibility matrix | data only | no | no | 2, 5 |

Sixteen rules are simply not built. Weapons are the largest omission: the slice cannot
demonstrate combat that "rewards engineering" (§2.3) when there is nothing to aim. Every
one of these is in scope for the slice per §7.1 and §13.2.

---

## 3. What "completely polished" means, concretely

An item is polished when all seven hold. This is the checklist every phase is measured
against, and the reason "polish" stops being a vague phase.

1. **Complete** — every rule the spec states for it is implemented, including the edge
   cases named in §11.8.
2. **Proven** — automated coverage exists for the rule *and* for its failure modes.
3. **Legible** — a player can see the state and predict the consequence from the
   interface alone, with no numbers they cannot trace (§2.6).
4. **Feelable** — it has feedback in at least two channels: visual, audio, motion, or a
   written line in the alert log (§9.2's "component and consequence" rule).
5. **Tunable** — every magnitude lives in one place, a content resource or a named
   constant, so balance is data and not a code change.
6. **Accessible** — every variant §9.4 asks for exists, or is recorded as a deliberate,
   written deviation.
7. **Recoverable** — the failure path is as designed as the success path: it says what
   happened, and the player can act on it.

Anything short of all seven is "working", not "polished". Track the seven as columns in a
`docs/POLISH.md` ledger, one row per system, and update it at the end of every phase.

---

## 4. The revised shape

Seven phases. The second one is new and is the most important change: it produces a
playable game in about two weeks of up-front work, before breadth.

```
P0  Clear the deck          1–2 d    engine pinned, CI green, stubs navigable
P1  Playable spine          5–7 d    one full expedition, one part set, ugly, playable
P2  Mechanics completion    12–16 d  all 35 parts, both routes, weapons, heat, power,
                                     cargo, field repair, Focus Mode, the Tallyman
P3  Legibility and depth    10–14 d  workshop UI, teaching, telegraphs, exchange,
                                     inventory, fabrication, upgrades
P4  Art and audio polish    10–14 d  real meshes, environment, threats, adaptive mix
P5  Convergence             10–14 d  tuning loops, feel, accessibility audit, performance,
                                     failure states
P6  Gate and playtest       4–6 d    signed build, three strangers, pass or fail
```

**Total: 52–73 focused days** (revision 1 said 43–62; that range was wrong because it
omitted the mechanics in §2). At two hours a day this is seven to nine months. At one
hour a day, do not start.

The spine at the end of P1 is the decision point worth watching: from there on, every
week ends with something playable, which is the only reliable protection a solo project
has against drifting.

---

## 5. Phase 0 — Clear the deck (1–2 days)

- **0.1 Pin the engine.** `project.godot` says `4.2` and `"Mobile"`; the README says
  4.7.2. Pick one, set `config/features` and renderer, record the decision in
  `AGENTS.md`. Keep `mobile`: right for this art direction and cheaper on the target.
- **0.2 Fix the dangling icon.** `config/icon` points at an `icon.svg` that does not
  exist. Add a placeholder or drop the line.
- **0.3 Export presets.** `export_presets.cfg`, macOS arm64. Get an unsigned debug
  export working *today*. Packaging surprises found in P0 cost an hour; found in P6 they
  cost a week.
- **0.4 Navigable shell.** `AppRoot` currently emits `mode_changed` into a scene with no
  children. Make it instantiate and swap a child screen per mode, with stub scenes for
  `workshop`, `route_map`, `expedition`, `recovery`. Add `app_root.gd` coverage for the
  swap, not just the mode value.
- **0.5 CI.** macOS runner: import, headless suite, export, artifact. Everything after
  this is checkable from a phone.
- **0.6 The ledger.** Create `docs/POLISH.md` seeded from §3's seven columns and §2's
  table. This file is how the plan stays honest.
- **0.7 README correction.** It claims `content/` does not exist and that only the shell
  shipped. Both are false and they undermine every status decision made from them.

**Exit:** exported build launches; suite green in CI; five screens click through; ledger
exists; engine pinned.

---

## 6. Phase 1 — Playable spine (5–7 days)

The point of this phase is a complete, ugly, playable game loop. Ruthless scoping: one
route, six parts, two threats, no guardian, primitive geometry, no audio. If a week
produces nothing playable, the plan has failed and it is better to know that now.

- **1a. Traversal and camera.** Fixed-compass isometric `Camera3D`, bounded zoom, no
  rotation (§5.1). One greybox arena. `mobility_controller` wired to real input.
- **1b. Saint rendering on primitives.** Define the **part-mesh contract** now: model
  path, face markers, collision shape, damage states, audio profile (§4.1). Back it with
  primitives sized from mass and footprint. This contract is the load-bearing decision of
  the whole plan: real art swaps in behind it in P4 without touching gameplay.
- **1c. One working weapon.** One `WeaponProfile`, real firing arc, blocked-arc check
  against installed geometry, recoil impulse feeding the stumble rule early so the feel
  is known before breadth. Deliberately before the weapon system is generalised.
- **1d. One route, one objective, one extraction.** Minimal assembler, seeded, with
  reachability validated for a single mobility profile.
- **1e. Two threats, telegraphs included.** Patrol, telegraph, attack, die. Telegraphs
  from the first threat, never retrofitted.
- **1f. One salvage pickup, one extraction, one defeat-and-recover.** The recovery path
  is in the spine because it is the loop's emotional centre (§2.4) and is much harder to
  add later than to grow.
- **1g. Minimum loop UI.** A HUD with heart integrity, heat, power margin and extraction
  direction, and an alert log that names component plus consequence (§9.2). Ugly is
  fine; absent is not.

**Exit:** you personally play build → deploy → fight → salvage → extract, and
separately deploy → fight → be disabled → recover → rebuild, without touching a console.

**Small polish lock:** telegraph legibility at isometric zoom; camera bounds feel; alert
log wording. Three items, an hour each, done now.

---

## 7. Phase 2 — Mechanics completion (12–16 days)

Close every **no** in §2. This is where the game becomes the game. Each item is
logic → tests → the thin visual representation it needs to be legible, in that order,
inside the same item.

### 2a. Weapons and targeting (4–5 days)

- `WeaponProfile` content resource: damage, arc width, range, recoil, heat per shot,
  power draw, ammunition or power cost, mount requirements (§4.7).
- Firing arcs derived from installed geometry. **A weapon blocked by another part cannot
  fire through it** — this is the rule that makes assembly decisions matter in combat and
  must be tested against a purpose-built blocked build, not just asserted.
- Three weapon groups (§5.1), each with a shared aim command while individual weapons
  respect their own arcs and line of sight.
- Recoil applies to the Saint's mass and support polygon, feeding 2b's stumble rule.
- Tools double as improvised weapons (§4.7). One tool that fights badly is enough for the
  slice; test it rather than decorate it.
- **Tests:** arc geometry; blocked-arc produces no fire and a stated reason; threats obey
  the same arcs; recoil moves the support polygon; group switching preserves per-weapon
  cooldown state.

### 2b. Mobility, mass, and stumble (3–4 days)

- Support polygon from active mobility parts, projected against centre of mass (§4.6).
- Braking, slope handling, energy use from total mass.
- Stumble under recoil, collision, and sharp turns, scaled by support margin — this is
  what makes a top-heavy build *feel* top-heavy rather than merely report poorly.
- Emergency heart movement preserved and tested (§4.4).
- **Tests:** support-margin calculation; stumble probability monotonic in margin; a
  tracked and a legged fixture differ measurably in acceleration, braking, and margin;
  emergency movement still legal after branch loss.

### 2c. Power, heat, and their consequences (3–4 days)

- Player-set **three priority bands** in workshop and at safe pads; persist in the save
  (§4.4). The solver already takes priorities; give them a home.
- Heat **consequences**: efficiency loss, accelerated condition damage, forced shutdown,
  and fire (§4.5). Each needs a distinct, visible state and a distinct alert line.
- **Venting**: dumps stored heat for a short recovery, at the cost of revealing the Saint
  and damaging nearby vegetation or civilians (§4.5, §10.2). The slice's first genuine
  tradeoff mechanic; build the cost, not just the button.
- **Environmental damage sources** (§5.3): heat, electricity, and regional hazards routed
  through the existing damage resolver rather than special-cased.
- **Tests:** shedding follows bands and stable ids; heat never transfers more than a
  component contains (existing property, keep it); efficiency monotonic in temperature;
  vent reduces heat, raises exposure, damages flagged hazard objects; shutdown is
  recoverable, fire is bounded.

### 2d. Cargo as a tradeoff (1–2 days)

Cargo mass competes with mobility, heat tolerance, and survivability (§3.2 step 5, §6.1).
Cargo occupies real bins with visible capacity, adds mass to the support-polygon maths,
and can be secured or jettisoned. A slice where cargo is a free upgrade has failed a
design pillar. **Tests:** cargo changes acceleration and heat; jettison is irreversible
mid-expedition and reports what was lost.

### 2e. Field repair at safe pads (1–2 days)

The logic exists (`field_repair_service`, brace/detach/jettison). Add the limited
field-workshop view, the repair-material economy, and **regional threat advancement per
action** (§5.4) so recovery is not unlimited. **Tests:** actions require a safe pad,
consume material, advance threat; bracing a volatile part converts one lethal hit to
disabled (already covered) and stays covered when reached from the view.

### 2f. Focus Mode (1 day)

25 percent simulation while not firing, draining meter, refill during normal-speed
movement and at safe pads; inspect damaged branches, change priorities, select targets
(§5.2). The accessibility option expands the meter (§9.4). **Tests:** time scale is
exactly 0.25 while active and restored exactly on exit; drain and refill monotonic; input
during Focus cannot desync the state.

### 2g. Both routes, six threats, the Tallyman (3–4 days)

- Second route set (`crane_forest`); six standard archetypes (feral maintenance machine,
  security platform, scavenger rig, heat-attracted organism, one industrial hazard, one
  regional variant), all with telegraphs.
- **Scavenger retreat and bargain** (§5.5): piloted rigs value survival, so they retreat
  and can be bargained with; crews eject from destroyed rigs and the game never rewards
  attacking surrendered crews. One of the spec's tonal commitments; the slice should
  carry it.
- The Tallyman, three authored phases: catalog beam marks exposed families; retrieval
  arms detach marked outer parts; audit drones force movement. Defeat by damage **or** by
  presenting a valid recovered catalog plate.
- **Tests:** 1,000 seeds per route per mobility profile all reachable; every archetype
  telegraphs before it hits; guardian each phase reachable from any prior state, both
  defeat paths, no soft-lock; threats outside nav bounds despawn without blocking
  objectives.

### 2h. Acceptance spine (1 day)

`tests/acceptance/test_ash_basin_slice.gd`: deploy → `rail_cut` → Latch request →
`crane_forest` → Tallyman → save → restore, asserting identical inventory ownership and
settlement state. From here every regression is caught in one command.

**Exit:** §2's "no" column is empty for mechanics; the acceptance spine passes; the loop
has doubled in content and is still playable.

**Small polish lock:** weapon feedback timing, heat threshold legibility, vent cost
legibility, cargo weight legibility. Hours, not days.

---

## 8. Phase 3 — Legibility and depth (10–14 days)

Now the game is complete; this phase makes it *understandable*, which is what the player
actually experiences. Spec §2.6 ("legible depth") and §9 are the contract.

### 3a. The workshop, properly (4–5 days)

Isometric platform, collapsible part library left, build analysis right, drag, fixed-step
rotate, snap to highlighted faces, removal previews dependents, undo/redo (§9.1).

- Overlays: structure, power (with priority bands editable), heat, mass and balance,
  weapon arcs (against real geometry), armor coverage, cargo.
- **Colour-independent by construction**, not by a later pass: patterns and shapes carry
  distinction, colour reinforces (§9.4).
- Deployment checklist: hard blockers separated from predicted risks, each naming the
  component and the reason, at the location (§9.1).
- The overlays read only from `WorkshopSession`'s snapshot and report. Validation logic in
  the view is a bug, not a shortcut.

### 3b. The legibility matrix (2 days)

Write `docs/LEGIBILITY.md`: one row per mechanic, columns for *what the player needs to
know*, *where the cue lives* (workshop overlay, HUD, silhouette, alert log, audio), and
*how it is tested*. If a mechanic has no cue, either it gets one or it should not exist —
that is the pillar test. This document is also the onboarding script in disguise.

### 3c. Teaching (2 days)

First legal build reachable in under three minutes with in-context prompts only, then the
prompts stop. One idea per beat: attach, connect, power, balance, deploy. The region's
stated lesson is assembly (§7.1); if the slice does not teach assembly unassisted, the
gate fails by definition.

### 3d. Inventory, fabrication, exchange, upgrades (3–4 days)

- Inventory filters by family, mass, condition, connector and function; saved build
  templates that list missing substitutions rather than refusing to load (§6.2).
- Emergency fabrication so a player can always field a legal Saint (§6.3, §3.4).
- Latch's exchange screen showing **both** what the Saint gains by keeping the part and
  what the settlement achieves with it (§6.4). One request done honestly is worth more
  than three done thinly.
- Five Keeper/Reliquary upgrade branches (§8.2), wired to milestone progress.
- Salvage scanning: model and obvious damage visible now, full condition revealed at the
  Reliquary or with a diagnostic tool (§6.1).

### 3e. Screens and controls (2 days)

Route map (biome, distance, hazard, objective type, one likely salvage family — nothing
more, §3.3), settlement, rebuild, recovery, title, pause, settings. Controls per §9.3:
camera-relative keyboard movement, optional point-to-move, mouse aim, three weapon-group
inputs, Space for Focus, trackpad pan and zoom with edge scrolling off by default, full
key remapping and toggle alternatives for held inputs. Settings binds every
`AccessibilitySettings` field plus font scale, reduced motion, shake, aim assist, target
lock, damage and aggression scalars, salvage recovery scalar, audio channels.

**Exit:** a stranger can watch a build happen and explain why it is legal; every §2 row
has a cue; onboarding works on someone who has never seen the game.

**Small polish lock:** overlay readability at 1440×900, alert log phrasing, screen
transition timing.

---

## 9. Phase 4 — Art and audio polish (10–14 days)

Starts only when P3's exit holds. Producing art for a loop that still moves is how art
gets remade.

- **4a. Part meshes** (4–5 days): 35 parts, low-poly, silhouette-first, shared materials,
  three damage states each, recognisable at isometric zoom (§10.1). Regional identity
  retained so a finished Saint reads as a route history.
- **4b. Environment** (3–4 days): Ash Basin modular kit — scrapyard, collapsed rail, ash
  dune, crane forest — matching the authored chunks. Charcoal steel with worn enamel.
- **4c. Threats and guardian** (2 days): six archetypes plus the Tallyman. **Telegraphs
  are gameplay**: if a wind-up is unreadable at zoom, the region's lesson is lost.
- **4d. Audio** (2–3 days): scoped honestly — one adaptive music bed, one Ash Basin
  ambience set, modular profiles for the seven part families rather than all
  thirty-five, and the component-contributed mechanical mix of §10.3 where it matters
  most (locomotion, generator, damage, isolated subsystem). Every audio warning keeps its
  written equivalent.
- **4e. Effects** (2 days): power pulses on active connectors, heat colour and shimmer,
  coolant trail, unstable-part spark cadence, balance warning at the support polygon. All
  with reduced-motion and reduced-flash variants.

**Exit:** the slice looks and sounds like the game; every telegraph reads in motion; every
warning has two channels.

---

## 10. Phase 5 — Convergence (10–14 days)

The dedicated polish phase, now with a fixed backlog rather than an open-ended mandate.
Work in loops: pick the highest-leverage defect, fix, playtest, repeat.

- **5a. Feel** (3 days): debris, impact, camera shake within reduced-motion bounds, input
  buffering, telegraph timing, UI transitions. Timeboxed; new ideas go to a post-slice
  list.
- **5b. Balance** (3–4 days): the method matters more than the numbers. Maintain a small
  matrix of legal builds (tracked heavy, legged scrapper, hybrid cutter, cargo carrier,
  one deliberately bad build) crossed with the six threats, and play each. Success is not
  "fair" — it is **two substantially different viable Saints** (§12.3) and no build that
  dominates, which is the dominance risk in the spec's own register (§16).
- **5c. Accessibility audit** (2 days): walk §9.4 line by line in the running build. Tick
  or record a deliberate deviation in the ledger. Nothing silently dropped.
- **5d. Performance** (2 days): stress fixture with a 150-component Saint, 24 threats,
  weather, salvage, audio and HUD at 1440×900 — sustained 60 FPS on the target MacBook,
  workshop analysis within 100 ms of a local edit (§12.2). Build the fixture here if it
  does not exist; it cannot be verified later without it.
- **5e. Failure states** (1–2 days): walk all eight clause-11.8 modes in the running app,
  not only in tests — missing model fallback, invalid content excluded, missing
  `PartDefinition` becoming inert scrap, invalid saved build opening in recovery,
  generation fallback to the emergency route, stuck threat despawn, checksum failure
  offering the newest valid autosave, diagnostic export.
- **5f. Ledger sweep** (1 day): every row in `docs/POLISH.md` green or explicitly
  deviated, with the reason written down.

**Exit:** all seven polish criteria hold for every system, performance met on real
hardware, ledger honest.

---

## 11. Phase 6 — Gate and playtest (4–6 days)

- **6a. Signed build**: sign and notarize the arm64 export. Even for three testers —
  Gatekeeper warnings contaminate results.
- **6b. `docs/PLAYTEST.md`**: written for a facilitator who is not you. What to say, what
  never to say, what to record, the four gate questions, and the §12.3 questions.
- **6c. Three external players** who are not you and get no help.
- **6d. Gate**: spec §13.2, quoted exactly — each can **build legally without developer
  help, explain one failure, recover from defeat, and create a second viable
  silhouette.**
- **6e. Failure report and decision**: collect without defending in the room, fix in one
  pass. Pass → schedule Salt Relay. Fail → the failing item is the whole of the next
  phase and no campaign content starts.

---

## 12. Test matrix

Existing: assembly graph, build validator, power shedding, heat transfer, undo/redo,
damage cascade, emergency mobility, content parts, smoke. Add:

| Suite | Proves |
|---|---|
| `combat/test_firing_arcs` | Arc geometry; blocked arcs fire nothing and say why; threats obey arcs |
| `combat/test_weapon_groups` | Three groups, per-weapon state survives switching, shared aim |
| `combat/test_recoil_stumble` | Recoil moves the support polygon; stumble monotonic in margin |
| `mobility/test_mass_profiles` | Tracked vs legged differ measurably; slope and braking from mass |
| `networks/test_priority_bands` | Player bands persist, shed in order, survive save round-trip |
| `networks/test_heat_consequences` | Efficiency loss, condition damage, shutdown, fire, all bounded |
| `networks/test_venting` | Heat drops, exposure rises, hazards damaged, twice is not free |
| `networks/test_environmental_damage` | Heat, electricity and hazards route through the resolver |
| `cargo/test_cargo_tradeoff` | Mass affects acceleration and heat; jettison reports loss |
| `expedition/test_route_reachability` | 1,000 seeds per route per mobility profile |
| `expedition/test_determinism` | Route, loot and encounters identical for a seed across sessions |
| `combat/test_threat_telegraphs` | Every attack telegraphed before it lands; no soft-locks |
| `combat/test_scavenger_behaviour` | Retreat when losing, bargain when able, no reward for surrendered crews |
| `guardians/test_tallyman_phases` | Three phases, both defeat paths, no unreachable state |
| `salvage/test_salvage_extraction` | Types, scan vs full condition, condition survives extraction |
| `salvage/test_defeat_recovery` | Heart preserved, 40–70% recovered, no duplicate record ids |
| `campaign/test_settlement_exchange` | Both sides of a trade exposed; state persists |
| `campaign/test_fabrication` | Emergency build always legal; no duplication of unique parts |
| `save/test_roundtrip` | Six declared states, atomic write, corrupt fallback |
| `save/test_migration` | Old schema loads; missing definition becomes inert scrap |
| `acceptance/test_ash_basin_slice` | Whole loop, ownership identical after restore |
| `performance/test_stress` | 150 parts / 24 threats at budget (reported on CI, asserted on hardware) |
| `content/test_validation` | ids unique, references resolve, models and audio present |

---

## 13. Tuning dials

Every magnitude in one place, so balance is data. Collect these in content resources or
a single named constants file, never inline in logic:

weapon damage, arc width, range, recoil, heat per shot · threat telegraph duration,
attack window, aggression · heat thresholds: efficiency loss, shutdown, fire · vent
exposure duration and hazard radius · support-margin thresholds: warning, stumble ·
recovery percentage floor and ceiling · field-repair material cost per action and threat
advance per action · salvage table weights per region · Focus meter capacity, drain,
refill · autosave rotation count.

---

## 14. Risks added by this revision

| Risk | Mitigation |
|---|---|
| Mechanics completion (P2) overruns and the slice never ships | P1's spine makes the game shippable at any later point; cut breadth (§15) before cutting P2's completeness |
| Weapons expand into a combat game nobody scoped | One weapon in P1, arcs and groups in P2, no new archetypes after P2 without cutting one |
| Polish phase becomes endless | Fixed backlog in §10 plus a ledger that must be green or explicitly deviated; new ideas go post-slice |
| Conflict with `AGENTS.md`'s one-model-per-feature rule | Every P2 subsection is one feature with one owner; §2's table is the ownership contract |
| Balance work reveals the build system does not produce two viable Saints | That is a finding, not a failure — it is what the gate is for, and it must surface in P5, not P6 |

---

## 15. If the schedule has to shrink

Cut in this order, and write each cut into `docs/POLISH.md` as a deviation:

1. Six threat archetypes → five (drop the regional variant).
2. Adaptive music → one loop plus ambience.
3. Five Reliquary upgrade branches → three.
4. Focus meter drains only at safe pads; two salvage types instead of five.

Do **not** cut: firing arcs and blocked arcs, heat consequences, cargo tradeoff, the
recovery loop, the Tallyman's catalog-plate path, or the external playtest. Those are the
slice's argument for the whole game.

---

## 16. Open decisions

1. **Engine version**: 4.7.x or 4.2? Decide in P0.1; every phase inherits it.
2. **Art kit or primitives plus one hero sequence?** The plan assumes a real kit. The
   cheaper path moves the gate forward weeks at the cost of the "premium" claim.
3. **Weapons at slice scope**: how many distinct behaviours? Three (projectile, melee
   cutter, arc/electric) is the minimum that makes arcs meaningful; more is content.
4. **Does the Tallyman drop a unique component** as §8.3 says guardians do? If yes it
   belongs in P2, as loot; if no, record the deviation.
