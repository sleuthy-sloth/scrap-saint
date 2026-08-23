extends RefCounted


static func run(t: TestCase) -> void:
	_test_healthy_baseline(t)
	_test_emergency_posture(t)
	_test_focus_mode(t)
	_test_field_repair(t)
	_test_incoming_damage_multiplier(t)


static func _test_healthy_baseline(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	t.check(saint.can_emergency_move(), "healthy saint should be able to emergency move")
	t.equal(saint.is_emergency_power(), false, "healthy saint should not be in emergency power")
	t.equal(saint.time_scale(), 1.0, "default time scale should be 1.0")
	var plan: Dictionary = saint.mobility.plan({"direction": Vector3.FORWARD, "sprint": false})
	t.check(plan.get("feasible", false), "healthy plan should be feasible")
	t.equal(plan.get("torque_available", -1.0), 50.0, "healthy torque should be 50.0")


static func _test_emergency_posture(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	var healthy_plan: Dictionary = saint.mobility.plan({"direction": Vector3.FORWARD, "sprint": false})
	var healthy_torque: float = healthy_plan.get("torque_available", 0.0)
	var healthy_mass: float = saint.mobility.total_mass()

	saint.damage.apply(&"left_bus", 999.0, &"impact")

	t.check(saint.can_emergency_move(), "emergency saint should still be able to move")
	t.equal(saint.is_emergency_power(), true, "destroying left_bus should trigger emergency power")
	t.check(saint.power.snapshot.isolated.has(&"left_saw"), "left_saw should be isolated")

	var emergency_plan: Dictionary = saint.mobility.plan({"direction": Vector3.FORWARD, "sprint": false})
	t.equal(emergency_plan.get("torque_available", -1.0), healthy_torque * 0.5, "emergency torque should be exactly half healthy torque")
	t.equal(saint.mobility.total_mass(), healthy_mass, "mass should be unchanged in emergency")


static func _test_focus_mode(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()
	saint.set_focus(true, false)
	t.equal(saint.time_scale(), 0.25, "focus active without firing should slow time")
	saint.set_focus(true, true)
	t.equal(saint.time_scale(), 1.0, "focus active while firing should be normal time")
	saint.set_focus(false, false)
	t.equal(saint.time_scale(), 1.0, "focus inactive should be normal time")

	# Meter drain while active, refill while inactive.
	saint.set_focus(true, false)
	saint.tick(1.0)
	t.equal(saint.focus_meter, 0.8, "focus meter should drain by 0.2 per second")
	saint.set_focus(false, false)
	saint.tick(1.0)
	t.equal(saint.focus_meter, 0.9, "focus meter should refill by 0.1 per second")

	# Expanded focus meter triples capacity.
	var expanded_settings: AccessibilitySettings = AccessibilitySettings.new()
	expanded_settings.expanded_focus_meter = true
	var expanded: SaintRuntime = SaintRuntime.new(saint.graph, saint.catalog, expanded_settings)
	expanded.set_focus(true, false)
	expanded.tick(3.0)
	t.check(expanded.focus_meter > 0.0, "expanded meter should have remaining capacity after 3s drain")
	t.equal(expanded.focus_meter, 3.0 - 3.0 * 0.2, "expanded meter capacity should be 3.0")


static func _test_field_repair(t: TestCase) -> void:
	var saint: SaintRuntime = SaintFixture.asymmetric_walker()

	# All ops unauthorized off-pad.
	saint.repair.set_context(false, 5)
	t.equal(saint.repair.apply({"op": "repair", "record_id": &"left_bus"}), ERR_UNAUTHORIZED, "repair off-pad unauthorized")
	t.equal(saint.repair.apply({"op": "brace", "record_id": &"left_bus"}), ERR_UNAUTHORIZED, "brace off-pad unauthorized")
	t.equal(saint.repair.apply({"op": "detach", "record_id": &"left_bus"}), ERR_UNAUTHORIZED, "detach off-pad unauthorized")
	t.equal(saint.repair.apply({"op": "reconnect", "record_id": &"left_bus", "a_face": "south", "b_id": &"heart_1", "b_face": "north"}), ERR_UNAUTHORIZED, "reconnect off-pad unauthorized")

	# Repair at pad restores integrity and consumes material.
	saint.damage.apply(&"left_bus", 50.0, &"impact")
	var damaged_integrity: float = saint.damage.integrity_of(&"left_bus")
	saint.repair.set_context(true, 2)
	t.equal(saint.repair.apply({"op": "repair", "record_id": &"left_bus"}), OK, "repair at pad should succeed")
	t.equal(saint.damage.integrity_of(&"left_bus"), 90.0, "repair should restore integrity to definition max")
	t.equal(saint.repair.apply({"op": "repair", "record_id": &"left_bus"}), OK, "second repair should consume last material")
	t.equal(saint.repair.apply({"op": "repair", "record_id": &"left_bus"}), FAILED, "repair without material should fail")

	# Reconnect re-links a detached record.
	var fresh: SaintRuntime = SaintFixture.asymmetric_walker()
	fresh.repair.set_context(true, 0)
	fresh.repair.apply({"op": "detach", "record_id": &"left_bus"})
	t.check(not fresh.graph.nodes.has(&"left_bus"), "detach should remove left_bus from graph")
	t.check(fresh.damage.detached_records().has(&"left_bus"), "left_bus should be in detached registry")
	var reconnect_err: Error = fresh.repair.apply({
		"op": "reconnect",
		"record_id": &"left_bus",
		"a_face": "south",
		"b_id": &"heart_1",
		"b_face": "north",
	})
	t.equal(reconnect_err, OK, "reconnect should succeed")
	t.check(fresh.graph.nodes.has(&"left_bus"), "reconnect should restore left_bus to graph")
	t.check(not fresh.power.snapshot.isolated.has(&"left_saw"), "reconnected branch should no longer be isolated")

	# Heart guard on detach and reconnect-target.
	t.equal(fresh.repair.apply({"op": "detach", "record_id": &"heart_1"}), ERR_UNAUTHORIZED, "detaching heart should be unauthorized")

	var heart_target: SaintRuntime = SaintFixture.asymmetric_walker()
	heart_target.damage.detach_controlled(&"heart_1")
	heart_target.repair.set_context(true, 0)
	t.equal(
		heart_target.repair.apply({
			"op": "reconnect",
			"record_id": &"heart_1",
			"a_face": "south",
			"b_id": &"capsule_1",
			"b_face": "north",
		}),
		ERR_UNAUTHORIZED,
		"reconnecting heart should be unauthorized"
	)
	t.check(heart_target.damage.detached_records().has(&"heart_1"), "heart should remain in detached registry after unauthorized reconnect")


static func _test_incoming_damage_multiplier(t: TestCase) -> void:
	var settings: AccessibilitySettings = AccessibilitySettings.new()
	settings.incoming_damage_multiplier = 0.5
	var saint: SaintRuntime = SaintRuntime.new(SaintFixture.asymmetric_walker().graph, SaintFixture.catalog_only(), settings)

	var armor_def: PartDefinition = load("res://content/parts/ash_basin/armor_plate.tres").duplicate()
	armor_def.armor = 20.0
	armor_def.id = &"armor_test"
	saint.catalog.register(armor_def)
	saint.graph.add_part(&"armor_1", &"armor_test", Transform3D(Basis(), Vector3(-2.0, 0.0, 0.0)))
	saint.graph.connect_parts(&"heart_1", "west", &"armor_1", "east")

	var event: Dictionary = saint.damage.apply(&"armor_1", 100.0, &"impact")
	t.equal(event.get("effective", -1.0), 30.0, "0.5 multiplier should halve effective damage after armor: (100*0.5 - 20)")
