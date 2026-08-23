extends RefCounted


static func run(t: TestCase) -> void:
	_test_armor_interception(t)
	_test_penetration(t)
	_test_penetration_one_hop_bound(t)
	_test_branch_isolation(t)
	_test_destruction_modes(t)
	_test_splash_warns_volatile(t)
	_test_heart_protection(t)
	_test_events_immutable(t)
	_test_event_consequences(t)


static func _test_armor_interception(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var armor_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	armor_def.armor = 50.0
	armor_def.id = &"armor_test"
	saint.catalog.register(armor_def)
	saint.graph.add_part(&"armor_1", &"armor_test", Transform3D(Basis(), Vector3(-2.0, 0.0, 0.0)))
	saint.graph.connect_parts(&"heart_1", "west", &"armor_1", "east")

	var before: float = saint.damage.integrity_of(&"armor_1")
	var absorbed: Dictionary = saint.damage.apply(&"armor_1", 30.0, &"impact")
	t.equal(absorbed.get("outcome", ""), "absorbed", "sub-armor hit should be absorbed")
	t.equal(saint.damage.integrity_of(&"armor_1"), before, "sub-armor hit should not change integrity")

	var damaged: Dictionary = saint.damage.apply(&"armor_1", 70.0, &"impact")
	t.equal(damaged.get("outcome", ""), "damaged", "over-armor hit should damage")
	t.equal(damaged.get("effective", -1.0), 20.0, "effective should be amount - armor")
	t.equal(saint.damage.integrity_of(&"armor_1"), before - 20.0, "integrity should drop by effective amount")


static func _test_penetration(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var armor_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	armor_def.armor = 50.0
	armor_def.id = &"armor_test"
	saint.catalog.register(armor_def)
	saint.graph.add_part(&"beam_1", &"beam_long", Transform3D(Basis(), Vector3(-2.0, 0.0, 0.0)))
	saint.graph.add_part(&"armor_1", &"armor_test", Transform3D(Basis(), Vector3(-6.0, 0.0, 0.0)))
	saint.graph.connect_parts(&"heart_1", "west", &"beam_1", "east")
	saint.graph.connect_parts(&"beam_1", "west", &"armor_1", "east")

	var beam_before: float = saint.damage.integrity_of(&"beam_1")
	var heart_before: float = saint.damage.integrity_of(&"heart_1")
	var event: Dictionary = saint.damage.apply(&"armor_1", 120.0, &"impact")
	t.equal(event.get("outcome", ""), "damaged", "armor hit should damage")
	t.equal(event.get("effective", -1.0), 70.0, "effective should be 70")

	var affected: Array = event.get("affected", [])
	t.check(affected.size() == 1, "penetration should hit exactly one neighbor")
	t.check(affected.has(&"beam_1"), "penetration should hit beam_1")
	t.equal(saint.damage.integrity_of(&"beam_1"), beam_before - 35.0, "beam should take 50% effective penetration")
	t.equal(saint.damage.integrity_of(&"heart_1"), heart_before, "heart should not be touched by one-hop penetration")


static func _test_penetration_one_hop_bound(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	saint.graph.add_part(&"chain_a", &"beam_long", Transform3D(Basis(), Vector3(5.0, 0.0, 0.0)))
	saint.graph.add_part(&"chain_b", &"beam_long", Transform3D(Basis(), Vector3(9.0, 0.0, 0.0)))
	saint.graph.add_part(&"chain_c", &"beam_long", Transform3D(Basis(), Vector3(13.0, 0.0, 0.0)))
	saint.graph.connect_parts(&"heart_1", "east", &"chain_a", "west")
	saint.graph.connect_parts(&"chain_a", "east", &"chain_b", "west")
	saint.graph.connect_parts(&"chain_b", "east", &"chain_c", "west")

	var c_before: float = saint.damage.integrity_of(&"chain_c")
	var event: Dictionary = saint.damage.apply(&"chain_a", 50.0, &"impact")
	t.equal(event.get("outcome", ""), "damaged", "chain_a should be damaged")
	var affected: Array = event.get("affected", [])
	t.check(affected.size() == 1, "penetration should affect exactly one neighbor")
	t.check(affected.has(&"chain_b"), "penetration should hit chain_b")
	t.equal(saint.damage.integrity_of(&"chain_b"), 90.0 - 25.0, "chain_b should take 50% effective penetration")
	t.equal(saint.damage.integrity_of(&"chain_c"), c_before, "chain_c should be untouched by one-hop bound")


static func _test_branch_isolation(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var saw_before: float = saint.damage.integrity_of(&"left_saw")
	var event: Dictionary = saint.damage.apply(&"left_bus", 999.0, &"impact")
	t.equal(event.get("outcome", ""), "disabled", "left_bus should be disabled")
	t.check(saint.graph.nodes.has(&"left_bus"), "disabled bus should stay attached")
	t.check(saint.power.snapshot.isolated.has(&"left_saw"), "left_saw should be isolated after bus disabled")
	t.equal(saint.damage.integrity_of(&"left_saw"), saw_before, "left_saw integrity should be intact")


static func _test_destruction_modes(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()

	# DETACH: add a part that detaches when destroyed.
	var detach_def: PartDefinition = load("res://content/parts/ash_basin/plate_frame.tres").duplicate()
	detach_def.id = &"detach_test"
	detach_def.destruction_mode = PartDefinition.DestructionMode.DETACH
	saint.catalog.register(detach_def)
	saint.graph.add_part(&"detach_1", &"detach_test", Transform3D(Basis(), Vector3(0.0, 0.0, -2.0)))
	saint.graph.connect_parts(&"heart_1", "south", &"detach_1", "north")

	var detach_event: Dictionary = saint.damage.apply(&"detach_1", 999.0, &"impact")
	t.equal(detach_event.get("outcome", ""), "detached", "detach-mode part should detach")
	t.check(not saint.graph.nodes.has(&"detach_1"), "detached part should leave graph")
	t.check(saint.damage.detached_records().has(&"detach_1"), "detach_1 should be in detached registry")
	var details: Dictionary = saint.damage.detached_details(&"detach_1")
	t.equal(details.get("part_id", &""), &"detach_test", "detached details should store part_id")
	t.check(details.has("transform"), "detached details should store transform")

	# VOLATILE + EXPLODE: first lethal hit warns, second destroys.
	var volatile_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	volatile_def.id = &"volatile_test"
	volatile_def.volatile = true
	volatile_def.destruction_mode = PartDefinition.DestructionMode.EXPLODE
	volatile_def.armor = 0.0
	saint.catalog.register(volatile_def)
	saint.graph.add_part(&"volatile_1", &"volatile_test", Transform3D(Basis(), Vector3(0.0, 0.0, 2.5)))
	saint.graph.connect_parts(&"heart_1", "north", &"volatile_1", "south")

	var warn_event: Dictionary = saint.damage.apply(&"volatile_1", 999.0, &"impact")
	t.equal(warn_event.get("outcome", ""), "warned", "first lethal hit on volatile should warn")
	t.check(saint.graph.nodes.has(&"volatile_1"), "warned volatile should remain attached")
	var explode_event: Dictionary = saint.damage.apply(&"volatile_1", 999.0, &"impact")
	t.equal(explode_event.get("outcome", ""), "exploded", "second lethal hit on volatile should explode")
	t.check(not saint.graph.nodes.has(&"volatile_1"), "exploded volatile should leave graph")

	# BRACE on primed volatile converts next lethal hit to DISABLED.
	var braced_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	braced_def.id = &"braced_test"
	braced_def.volatile = true
	braced_def.destruction_mode = PartDefinition.DestructionMode.EXPLODE
	braced_def.armor = 0.0
	saint.catalog.register(braced_def)
	saint.graph.add_part(&"braced_1", &"braced_test", Transform3D(Basis(), Vector3(0.0, 0.0, 4.5)))
	saint.graph.connect_parts(&"heart_1", "north", &"braced_1", "south")

	saint.damage.apply(&"braced_1", 999.0, &"impact")
	saint.repair.set_context(true, 0)
	var brace_err: Error = saint.repair.apply({"op": "brace", "record_id": &"braced_1"})
	t.equal(brace_err, OK, "brace should succeed at safe pad")
	var braced_event: Dictionary = saint.damage.apply(&"braced_1", 999.0, &"impact")
	t.equal(braced_event.get("outcome", ""), "disabled", "brace should convert lethal hit to disabled")
	t.check(saint.graph.nodes.has(&"braced_1"), "braced part should stay attached as disabled")
	t.check(saint.damage.is_disabled(&"braced_1"), "braced part should be disabled")


static func _test_splash_warns_volatile(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var explode_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	explode_def.id = &"explode_splash_test"
	explode_def.armor = 0.0
	explode_def.volatile = false
	explode_def.destruction_mode = PartDefinition.DestructionMode.EXPLODE
	saint.catalog.register(explode_def)

	var volatile_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	volatile_def.id = &"volatile_splash_test"
	volatile_def.armor = 0.0
	volatile_def.volatile = true
	volatile_def.destruction_mode = PartDefinition.DestructionMode.EXPLODE
	volatile_def.integrity = 20.0
	saint.catalog.register(volatile_def)

	saint.graph.add_part(&"exploder_1", &"explode_splash_test", Transform3D(Basis(), Vector3(0.0, 0.0, -3.0)))
	saint.graph.add_part(&"volatile_2", &"volatile_splash_test", Transform3D(Basis(), Vector3(-3.0, 0.0, 0.0)))
	saint.graph.connect_parts(&"heart_1", "south", &"exploder_1", "north")
	saint.graph.connect_parts(&"heart_1", "west", &"volatile_2", "east")
	saint.graph.connect_parts(&"exploder_1", "west", &"volatile_2", "south")

	saint.damage.apply(&"exploder_1", 999.0, &"impact")
	var warned_found: bool = false
	for event: Dictionary in saint.damage.events():
		if event.get("record_id", &"") == &"volatile_2" and event.get("outcome", "") == "warned":
			warned_found = true
			break
	t.check(warned_found, "splash-lethal volatile part should emit warned outcome first")
	t.check(saint.graph.nodes.has(&"volatile_2"), "warned volatile should remain attached")
	t.equal(saint.damage.integrity_of(&"volatile_2"), 1.0, "warned volatile integrity should floor at 1.0")


static func _test_heart_protection(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	for i: int in range(3):
		var event: Dictionary = saint.damage.apply(&"heart_1", 999.0, &"impact")
		var outcome: String = event.get("outcome", "")
		t.check(outcome != "detached" and outcome != "exploded", "heart should never detach or explode")
	t.equal(saint.damage.heart_destroyed, false, "heart_destroyed must be false")
	t.equal(saint.damage.integrity_of(&"heart_1"), 1.0, "heart integrity should floor at 1.0")


static func _test_events_immutable(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var event: Dictionary = saint.damage.apply(&"left_bus", 50.0, &"impact")
	var original_outcome: String = event.get("outcome", "")
	event["outcome"] = "tampered"
	var logged: Array[Dictionary] = saint.damage.events()
	t.equal(logged[logged.size() - 1].get("outcome", ""), original_outcome, "mutating returned event should not corrupt log")


static func _test_event_consequences(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	saint.damage.apply(&"left_bus", 50.0, &"impact")
	var events: Array[Dictionary] = saint.damage.events()
	for event: Dictionary in events:
		var consequence: String = event.get("consequence", "")
		t.check(not consequence.is_empty(), "every event should have a consequence")
		var part_id: StringName = event.get("part_id", &"")
		var outcome: String = event.get("outcome", "")
		t.check(consequence.contains(String(part_id)), "consequence should name component")
		t.check(consequence.contains(outcome), "consequence should name outcome")
