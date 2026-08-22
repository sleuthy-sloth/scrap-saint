# Ash Basin Vertical Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete 60–90-minute Ash Basin opening as a native macOS Godot vertical slice with physical mech assembly, two expeditions, defeat recovery, and the Tallyman guardian.

**Architecture:** Represent the Saint as a pure typed component graph independent of Godot scene nodes. Incremental validators and network solvers analyze graph commands in the workshop; deployment instantiates a frozen snapshot into runtime presentation, movement, damage, and salvage systems. Authored route chunks are assembled deterministically and validated for the deployed locomotion profile.

**Tech Stack:** Godot 4.x stable, statically typed GDScript, low-poly 3D, Godot Resource content, local headless test runner, macOS arm64 export.

**Spec:** `docs/superpowers/specs/2026-08-22-scrap-saint-design.md`

## Global Constraints

- Native arm64 macOS export; 60 FPS at 1440×900 logical resolution on an Apple Silicon MacBook.
- Offline single-player operation with no account, required telemetry, or runtime model API.
- The logical AssemblyGraph must remain independent of Godot presentation and physics nodes.
- Content uses typed Resources with stable string identifiers and startup validation.
- A legal deployed build requires heart, pilot capsule, recovery beacon, supported mobility, startup power, structural connectivity, and no volume overlap.
- Accessibility, save recovery, build validation, and content validation are release behavior.
- The slice contains 35 component definitions, two routes, six standard threats, one settlement request, and the Tallyman guardian.

---

### Task 1: Godot project, test harness, and application shell

**Files:**
- Create: `project.godot`
- Create: `src/app/app_root.gd`
- Create: `src/app/app_root.tscn`
- Create: `tests/test_case.gd`
- Create: `tests/test_runner.gd`
- Create: `tests/smoke/test_app_root.gd`

**Interfaces:**
- Produces: `TestCase.check(condition: bool, message: String)` and `equal(actual: Variant, expected: Variant, message: String)`.
- Produces: `AppRoot.change_mode(next_mode: StringName) -> void` for `workshop`, `route_map`, `expedition`, and `recovery`.

- [ ] **Step 1: Write the failing application-mode test**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var root := AppRoot.new()
    t.equal(root.current_mode, &"boot", "app starts in boot mode")
    root.change_mode(&"workshop")
    t.equal(root.current_mode, &"workshop", "app enters workshop")
```

- [ ] **Step 2: Add the test harness and verify failure**

```gdscript
class_name TestCase
extends RefCounted

var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)

func equal(actual: Variant, expected: Variant, message: String) -> void:
    check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])
```

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because `AppRoot` is undefined.

- [ ] **Step 3: Implement the shell and main scene**

```gdscript
class_name AppRoot
extends Node

signal mode_changed(mode: StringName)
var current_mode: StringName = &"boot"

func change_mode(next_mode: StringName) -> void:
    if next_mode == current_mode:
        return
    current_mode = next_mode
    mode_changed.emit(current_mode)
```

Create `app_root.tscn`, set it as `run/main_scene`, and configure a 1440×900 stretch viewport.

- [ ] **Step 4: Run test and launch smoke checks**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS.

Run: `godot --headless --path . --quit-after 2`
Expected: exit 0 with no parse errors.

- [ ] **Step 5: Commit**

```bash
git add project.godot src/app tests
git commit -m "build: create Godot application and test shell"
```

### Task 2: Component definitions, inventory records, and assembly graph

**Files:**
- Create: `src/assembly/part_definition.gd`
- Create: `src/assembly/attachment_face.gd`
- Create: `src/assembly/assembly_node.gd`
- Create: `src/assembly/assembly_graph.gd`
- Create: `src/inventory/part_record.gd`
- Create: `tests/assembly/test_assembly_graph.gd`

**Interfaces:**
- Produces: `AssemblyGraph.add_part(record_id: StringName, part_id: StringName, transform: Transform3D) -> Error`.
- Produces: `connect_parts(a_id: StringName, a_face: StringName, b_id: StringName, b_face: StringName) -> Error`, `remove_branch(root_id: StringName) -> Array[StringName]`, and `snapshot() -> Dictionary`.

- [ ] **Step 1: Write graph ownership and branch-removal tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var graph := AssemblyGraph.new()
    t.equal(graph.add_part(&"heart_1", &"heart", Transform3D.IDENTITY), OK, "heart added")
    t.equal(graph.add_part(&"beam_1", &"beam_short", Transform3D.IDENTITY), OK, "beam added")
    t.equal(graph.connect_parts(&"heart_1", "east", &"beam_1", "west"), OK, "parts connect")
    t.equal(graph.remove_branch(&"beam_1"), [&"beam_1"], "branch removal returns owned record")
    t.check(graph.nodes.has(&"heart_1"), "heart remains")
```

- [ ] **Step 2: Run and verify the missing graph failure**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because `AssemblyGraph` is undefined.

- [ ] **Step 3: Implement the pure data graph**

```gdscript
class_name AssemblyNode
extends RefCounted

var record_id: StringName
var part_id: StringName
var transform: Transform3D
var links: Dictionary[String, StringName] = {}
```

```gdscript
class_name AssemblyGraph
extends RefCounted

var nodes: Dictionary[StringName, AssemblyNode] = {}

func add_part(record_id: StringName, part_id: StringName, transform: Transform3D) -> Error:
    if record_id.is_empty() or part_id.is_empty() or nodes.has(record_id):
        return ERR_INVALID_DATA
    var node := AssemblyNode.new()
    node.record_id = record_id
    node.part_id = part_id
    node.transform = transform
    nodes[record_id] = node
    return OK
```

Implement symmetric links, cycle-safe traversal, stable sorted snapshots, and inventory ownership by unique record ID.

- [ ] **Step 4: Run graph, duplicate ownership, and serialization tests**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS; a record ID cannot exist twice and snapshot round-trip preserves transforms and links.

- [ ] **Step 5: Commit**

```bash
git add src/assembly src/inventory tests/assembly tests/test_runner.gd
git commit -m "feat: add component graph and inventory ownership"
```

### Task 3: Build validator, mass support, and collision rules

**Files:**
- Create: `src/assembly/part_catalog.gd`
- Create: `src/assembly/build_report.gd`
- Create: `src/assembly/build_validator.gd`
- Create: `tests/fixtures/assembly_fixture.gd`
- Create: `tests/assembly/test_build_validator.gd`

**Interfaces:**
- Consumes: `AssemblyGraph` and `PartCatalog`.
- Produces: `BuildValidator.validate(graph: AssemblyGraph) -> BuildReport`; report exposes `blockers`, `warnings`, `total_mass`, `center_of_mass`, and `support_margin`.
- Produces: `AssemblyFixture.emergency_saint() -> AssemblyFixture` with `catalog`, `graph`, and `disconnect(record_id: StringName)` for validator tests.

- [ ] **Step 1: Write legal, disconnected, and overloaded build tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var fixture := AssemblyFixture.emergency_saint()
    var report := BuildValidator.new(fixture.catalog).validate(fixture.graph)
    t.check(report.blockers.is_empty(), "emergency Saint is legal")
    fixture.disconnect(&"left_track")
    report = BuildValidator.new(fixture.catalog).validate(fixture.graph)
    t.check(report.blockers.has("disconnected part: left_track"), "disconnection blocks deployment")
```

- [ ] **Step 2: Run and verify failure before validator implementation**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because validator types are undefined.

- [ ] **Step 3: Implement explicit validation passes**

```gdscript
class_name BuildReport
extends RefCounted

var blockers: Array[String] = []
var warnings: Array[String] = []
var total_mass := 0.0
var center_of_mass := Vector3.ZERO
var support_margin := 0.0

func can_deploy() -> bool:
    return blockers.is_empty()
```

Run passes in this order: required parts, structural connectivity, volume overlap, supported mobility, startup power, and record ownership. Calculate center of mass from part mass and transform origin; compare its ground projection with the active support polygon. Poor margin is a warning, not a blocker.

Implement the test fixture from six in-memory definitions: heart, pilot capsule, beacon, beam, left track, and right track. Connect both tracks and all required parts to the heart through the beam; `disconnect()` removes both symmetric face links for the named record.

- [ ] **Step 4: Run all validator cases and randomized graph bounds**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS; validation terminates for 500 generated graphs with at most 150 nodes.

- [ ] **Step 5: Commit**

```bash
git add src/assembly tests/fixtures/assembly_fixture.gd tests/assembly tests/test_runner.gd
git commit -m "feat: validate Saint structure mass and mobility"
```

### Task 4: Power, heat, and priority solvers

**Files:**
- Create: `src/networks/power_solver.gd`
- Create: `src/networks/heat_solver.gd`
- Create: `src/networks/network_snapshot.gd`
- Create: `tests/fixtures/network_fixture.gd`
- Create: `tests/networks/test_power_shedding.gd`
- Create: `tests/networks/test_heat_transfer.gd`

**Interfaces:**
- Consumes: connected AssemblyGraph and PartCatalog.
- Produces: `PowerSolver.solve(graph: AssemblyGraph, priorities: Dictionary) -> NetworkSnapshot` and `HeatSolver.step(graph: AssemblyGraph, temperatures: Dictionary, delta: float) -> Dictionary`.
- Produces: `NetworkFixture.undersupplied() -> NetworkFixture` with `catalog`, `graph`, `temperatures`, and `energy_error(before: Dictionary, after: Dictionary) -> float`.

- [ ] **Step 1: Write power-priority and heat-conservation tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var fixture := NetworkFixture.undersupplied()
    var result := PowerSolver.new(fixture.catalog).solve(fixture.graph, {&"movement": 0, &"weapon": 2})
    t.check(result.active.has(&"movement"), "movement remains powered")
    t.check(result.shed.has(&"weapon"), "low-priority weapon is shed")
    var next := HeatSolver.new(fixture.catalog).step(fixture.graph, fixture.temperatures, 0.25)
    t.check(fixture.energy_error(fixture.temperatures, next) < 0.001, "passive heat transfer is conserved")
```

- [ ] **Step 2: Run and confirm missing solvers fail**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because solver classes are undefined.

- [ ] **Step 3: Implement bounded graph solvers**

```gdscript
class_name NetworkSnapshot
extends RefCounted

var active: Array[StringName] = []
var shed: Array[StringName] = []
var isolated: Array[StringName] = []
var supply := 0.0
var demand := 0.0
```

Traverse only structural links tagged for power or heat. Shed consumers by priority, then stable record ID. Clamp heat exchange so no component transfers more energy than it contains; generators and radiators apply explicit source/sink terms after passive transfer.

Implement the network fixture with one 10-unit generator, one 6-unit movement consumer, one 6-unit weapon consumer, and conductive links between all three. `energy_error()` sums `temperature * heat_capacity` before and after and returns the absolute difference for a passive step.

- [ ] **Step 4: Run network tests and 150-node performance fixture**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS; a local graph edit settles within the 100 ms plan budget on the development Mac.

- [ ] **Step 5: Commit**

```bash
git add src/networks tests/fixtures/network_fixture.gd tests/networks tests/test_runner.gd
git commit -m "feat: solve Saint power and heat networks"
```

### Task 5: Workshop commands, undo, overlays, and 35-part catalog

**Files:**
- Create: `src/workshop/workshop_command.gd`
- Create: `src/workshop/workshop_session.gd`
- Create: `src/workshop/workshop_controller.gd`
- Create: `src/workshop/workshop_view.tscn`
- Create: `content/parts/ash_basin/*.tres`
- Create: `tests/fixtures/workshop_fixture.gd`
- Create: `tests/workshop/test_undo_redo.gd`
- Create: `tests/content/test_ash_basin_parts.gd`

**Interfaces:**
- Consumes: graph, validators, solvers, and inventory records.
- Produces: `WorkshopSession.execute(command: WorkshopCommand) -> Error`, `undo() -> Error`, `redo() -> Error`, and read-only overlay snapshots.
- Produces: `WorkshopFixture.session() -> WorkshopSession` containing the legal emergency Saint and one uninstalled `beam_9` record.

- [ ] **Step 1: Write undo/redo and content-budget tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var session := WorkshopFixture.session()
    var before := session.graph.snapshot()
    t.equal(session.execute(WorkshopCommand.add(&"beam_9", &"beam_short", Transform3D.IDENTITY)), OK, "add executes")
    t.equal(session.undo(), OK, "add can be undone")
    t.equal(session.graph.snapshot(), before, "undo restores graph exactly")
    t.equal(session.redo(), OK, "add can be redone")
```

Content test: load `content/parts/ash_basin` and assert exactly 35 unique IDs covering all seven part families, both locomotion families, pilot capsule, recovery beacon, and emergency fabrication set.

- [ ] **Step 2: Run and verify missing workshop/content failures**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL on undefined commands and absent component resources.

- [ ] **Step 3: Implement reversible graph commands and workshop view**

```gdscript
class_name WorkshopSession
extends RefCounted

var graph: AssemblyGraph
var undo_stack: Array[WorkshopCommand] = []
var redo_stack: Array[WorkshopCommand] = []

func execute(command: WorkshopCommand) -> Error:
    var error := command.apply(graph)
    if error == OK:
        undo_stack.append(command)
        redo_stack.clear()
    return error
```

Add fixed-step rotation, attachment highlighting, blocker/warning list, and overlays for structure, power, heat, balance, armor, weapon arcs, and cargo. Presentation calls session commands; it does not edit graph dictionaries directly.

Implement `WorkshopFixture.session()` by loading the validated six-part emergency fixture, adding `beam_9` to inventory, and constructing the session with empty undo and redo stacks.

- [ ] **Step 4: Author the part catalog and run all workshop checks**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS with 35 validated parts and exact undo/redo restoration.

- [ ] **Step 5: Commit**

```bash
git add src/workshop content/parts/ash_basin tests/fixtures/workshop_fixture.gd tests/workshop tests/content tests/test_runner.gd
git commit -m "feat: build Ash Basin Saint workshop"
```

### Task 6: Saint runtime, movement, damage, Focus Mode, and field repair

**Files:**
- Create: `src/saint/saint_runtime.gd`
- Create: `src/saint/mobility_controller.gd`
- Create: `src/saint/damage_resolver.gd`
- Create: `src/saint/field_repair_service.gd`
- Create: `src/accessibility/accessibility_settings.gd`
- Create: `tests/fixtures/saint_fixture.gd`
- Create: `tests/saint/test_damage_cascade.gd`
- Create: `tests/saint/test_emergency_mobility.gd`

**Interfaces:**
- Consumes: frozen AssemblyGraph snapshot, part definitions, network solvers, and typed input commands.
- Produces: runtime part states, movement intent, immutable damage events, salvageable detachments, and `FieldRepairService.apply(action: Dictionary) -> Error`.
- Produces: `SaintFixture.asymmetric_walker() -> SaintRuntime` with a heart, two legs, `left_bus`, and downstream `left_saw`.

- [ ] **Step 1: Write damage isolation and emergency-movement tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var saint := SaintFixture.asymmetric_walker()
    saint.damage.apply(&"left_bus", 999.0, &"impact")
    t.check(saint.power.snapshot.isolated.has(&"left_saw"), "severed bus isolates weapon")
    t.check(saint.can_emergency_move(), "heart powers slow movement after branch loss")
    t.check(not saint.damage.heart_destroyed, "heart cannot be permanently destroyed")
```

- [ ] **Step 2: Run and confirm missing runtime failure**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because runtime and damage types are undefined.

- [ ] **Step 3: Implement runtime instantiation and bounded failure**

Instantiate one runtime component per graph node, preserving record ID. Movement derives torque, total mass, support margin, and active mobility. Damage resolves armor, integrity, disabled/detached state, and one warned volatile transition before explosion.

```gdscript
class_name AccessibilitySettings
extends Resource

@export_range(0.75, 2.0, 0.05) var ui_scale := 1.0
@export_range(0.25, 4.0, 0.25) var focus_capacity_multiplier := 1.0
@export_range(0.5, 1.5, 0.05) var incoming_damage_multiplier := 1.0
@export var aim_assist := true
@export var reduced_motion := false
```

Field repair may brace, detach, reconnect, or spend repair material only at safe pads. Focus Mode runs at 25 percent while not firing.

Implement the asymmetric test fixture with the left saw connected only through `left_bus`; the heart's emergency output powers the pilot capsule and both legs at reduced torque after that bus is destroyed.

- [ ] **Step 4: Run runtime, damage, assist, and field-repair tests**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: PASS; damage never duplicates component ownership and all audio alerts have a visual event code.

- [ ] **Step 5: Commit**

```bash
git add src/saint src/accessibility tests/fixtures/saint_fixture.gd tests/saint tests/test_runner.gd
git commit -m "feat: run damage and repair modular Saints"
```

### Task 7: Deterministic routes, threats, salvage, and recovery

**Files:**
- Create: `src/expedition/route_chunk_definition.gd`
- Create: `src/expedition/expedition_assembler.gd`
- Create: `src/expedition/reachability_validator.gd`
- Create: `src/combat/threat_controller.gd`
- Create: `src/salvage/salvage_service.gd`
- Create: `src/salvage/recovery_service.gd`
- Create: `content/regions/ash_basin/*.tres`
- Create: `tests/fixtures/expedition_fixture.gd`
- Create: `tests/fixtures/recovery_fixture.gd`
- Create: `tests/expedition/test_route_reachability.gd`
- Create: `tests/salvage/test_defeat_recovery.gd`

**Interfaces:**
- Consumes: campaign seed, route choice, visit count, deployed mobility profile, runtime component states.
- Produces: `ExpeditionAssembler.build(request: Dictionary) -> Dictionary`, `SalvageService.extract(run_state: Dictionary) -> Dictionary`, `RecoveryService.new(seed: int, base_rate: float)`, and `recover(run_state: Dictionary) -> Dictionary`.
- Produces: `ExpeditionFixture.request(seed: int, region: StringName, route: StringName, mobility: StringName) -> Dictionary` and `RecoveryFixture.destroyed_saint() -> Dictionary`.

- [ ] **Step 1: Write reachability and no-duplication recovery tests**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var request := ExpeditionFixture.request(445, &"ash_basin", &"rail_cut", &"tracked")
    var a := ExpeditionAssembler.fixture().build(request)
    var b := ExpeditionAssembler.fixture().build(request)
    t.equal(a.chunk_ids, b.chunk_ids, "same seed produces same route")
    t.check(ReachabilityValidator.check(a, &"tracked"), "required path is reachable")
    var recovered := RecoveryService.new(445, 0.6).recover(RecoveryFixture.destroyed_saint())
    var unique_ids: Dictionary[StringName, bool] = {}
    for record_id: StringName in recovered.record_ids:
        unique_ids[record_id] = true
    t.equal(recovered.record_ids.size(), unique_ids.size(), "recovery does not duplicate parts")
```

- [ ] **Step 2: Run and verify missing generation/recovery failures**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because expedition and recovery services are undefined.

- [ ] **Step 3: Implement authored-chunk generation and ownership-safe recovery**

Derive a child seed from campaign seed, region ID, route ID, and visit count. Connect marked entrances, validate start-to-objective-to-extraction reachability, retry bounded alternatives, then fall back to an authored emergency route.

Recovery always preserves the heart, known blueprints, and story state. Sort eligible wreckage by seeded draw and recover the configured 40–70 percent without creating new record IDs.

Implement the expedition request with explicit seed, region, route, visit count zero, and mobility tag. Implement the destroyed-Saint fixture with one heart record, nine recoverable component records, one cargo record, route depth two, no settlement bonus, and a deployed recovery beacon.

- [ ] **Step 4: Author two routes and six threats, then test 1,000 seeds**

Create rail-cut and crane-forest route sets, six threat definitions, extraction, safe pads, and salvage tables. Run:

`godot --headless --path . --script res://tests/test_runner.gd`

Expected: PASS; all required paths are reachable for legal legged and tracked slice fixtures.

- [ ] **Step 5: Commit**

```bash
git add src/expedition src/combat src/salvage content/regions/ash_basin tests/fixtures/expedition_fixture.gd tests/fixtures/recovery_fixture.gd tests/expedition tests/salvage tests/test_runner.gd
git commit -m "feat: generate recoverable Ash Basin expeditions"
```

### Task 8: Reliquary, Latch request, Tallyman guardian, saves, and acceptance

**Files:**
- Create: `src/campaign/campaign_state.gd`
- Create: `src/campaign/settlement_service.gd`
- Create: `src/save/save_service.gd`
- Create: `src/save/save_migrator.gd`
- Create: `src/guardians/tallyman_controller.gd`
- Create: `src/ui/expedition_hud.tscn`
- Create: `src/ui/route_map.tscn`
- Create: `content/settlements/latch.tres`
- Create: `content/guardians/tallyman.tres`
- Create: `tests/fixtures/ash_basin_fixture.gd`
- Create: `tests/acceptance/test_ash_basin_slice.gd`
- Create: `tests/performance/ash_basin_stress.gd`
- Create: `docs/PLAYTEST.md`

**Interfaces:**
- Consumes: inventory, assembly snapshots, route outcomes, settlement decisions, guardian state, and accessibility settings.
- Produces: versioned campaign serialization, three rotating autosaves, route-map commands, ending flags, and complete slice progression.
- Produces: `AshBasinFixture.new(seed: int)`, `deploy_emergency_saint()`, `complete_route(route: StringName)`, `fulfill_latch_request(request: StringName)`, `defeat_tallyman() -> Dictionary`, `save_and_restore() -> AshBasinFixture`, `all_owned_record_ids() -> Array[StringName]`, and `settlement_state(id: StringName) -> StringName`.

- [ ] **Step 1: Write the end-to-end slice and save-ownership test**

```gdscript
extends RefCounted

static func run(t: TestCase) -> void:
    var slice := AshBasinFixture.new(8871)
    slice.deploy_emergency_saint()
    slice.complete_route(&"rail_cut")
    slice.fulfill_latch_request(&"water_pump")
    slice.complete_route(&"crane_forest")
    var result := slice.defeat_tallyman()
    t.check(result.guardian_complete, "guardian completes Ash Basin")
    var restored := slice.save_and_restore()
    t.equal(restored.all_owned_record_ids(), slice.all_owned_record_ids(), "save preserves exact part ownership")
    t.equal(restored.settlement_state(&"latch"), &"water_restored", "settlement consequence persists")
```

- [ ] **Step 2: Run and confirm failure before campaign integration**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: FAIL because the campaign fixture, guardian, and save service are incomplete.

- [ ] **Step 3: Implement campaign state, atomic saves, guardian phases, and HUD**

Save schema version 1 includes seed, region, route visits, inventory records, assembly graphs, settlement flags, blueprints, upgrades, guardian outcome, checksum, and timestamp. Write to `.tmp`, rotate three autosaves, then atomically rename.

The Tallyman has three authored phases: catalog beam that marks exposed component families, retrieval arms that detach marked outer parts, and audit drones that force movement. The guardian may be defeated through damage or by presenting a valid recovered catalog plate.

The HUD shows heart integrity, heat, power margin, weapon groups, repair material, cargo mass, and extraction direction. Damage alerts name both component and consequence.

Implement `AshBasinFixture` as a test-only facade that composes production workshop, expedition, salvage, recovery, settlement, guardian, campaign, and in-memory save services through their public interfaces. Ownership queries collect record IDs from installed, stored, cargo, and detached-but-recovered locations and return a sorted array.

- [ ] **Step 4: Run full acceptance, corruption, and performance checks**

Run: `godot --headless --path . --script res://tests/test_runner.gd`
Expected: all tests PASS, including corrupt-save recovery and exact inventory ownership.

Run: `godot --headless --path . --script res://tests/performance/ash_basin_stress.gd`
Expected: 150-part/24-threat fixture completes without solver backlog; perform the interactive 60 FPS profile on target hardware.

Follow `docs/PLAYTEST.md` with at least three external players. The production gate passes when each can build legally without developer help, explain one failure, recover from defeat, and create a second viable silhouette.

- [ ] **Step 5: Commit**

```bash
git add src/campaign src/save src/guardians src/ui content/settlements content/guardians tests/fixtures/ash_basin_fixture.gd tests/acceptance tests/performance docs/PLAYTEST.md tests/test_runner.gd
git commit -m "feat: complete Ash Basin vertical slice"
```

## Final Verification

- [ ] Run `godot --headless --path . --script res://tests/test_runner.gd`; expected: exit 0 and all suites PASS.
- [ ] Run `godot --headless --path . --quit-after 2`; expected: exit 0 with no resource or parse errors.
- [ ] Export the arm64 macOS development build; expected: assemble, deploy, extract, recover, save, reload, defeat Tallyman, and quit cleanly.
- [ ] Profile the 150-component/24-threat stress fixture at 1440×900 logical resolution on the target Apple Silicon MacBook; expected: sustained 60 FPS.
- [ ] Review the implementation against every Ash Basin requirement in the GDD and record intentional deviations before full campaign production.
