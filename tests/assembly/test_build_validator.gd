extends RefCounted


static func run(t: TestCase) -> void:
	_test_legal_emergency_saint(t)
	_test_disconnect_left_track(t)
	_test_remove_beacon(t)
	_test_overload(t)
	_test_power_deficit(t)
	_test_overlap(t)
	_test_unknown_part_id(t)
	_test_duplicate_ownership(t)
	_test_poor_balance(t)
	_test_empty_graph(t)
	_test_determinism(t)
	_test_randomized_bounds(t)


static func _test_legal_emergency_saint(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	t.check(report.blockers.is_empty(), "legal Saint should have no blockers, got %s" % str(report.blockers))
	t.check(report.can_deploy(), "legal Saint should be deployable")
	t.check(report.warnings.is_empty(), "legal Saint should have no warnings, got %s" % str(report.warnings))
	t.check(is_equal_approx(report.total_mass, 103.0), "total mass should be ~103.0, got %.3f" % report.total_mass)


static func _test_disconnect_left_track(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	fixture.detach_record(&"left_track")
	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	t.check(report.blockers.has("disconnected part: left_track"), "disconnected left_track should be reported, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "disconnected graph should not deploy")


static func _test_remove_beacon(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	fixture.graph.remove_branch(&"beacon_1")
	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	t.check(report.blockers.has("missing required part: recovery_beacon"), "removing beacon should require recovery_beacon, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "graph missing beacon should not deploy")


static func _test_overload(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var heavy: PartDefinition = _make_def(&"heavy_plate", &"structure", 200.0, 0.0, 0.0, Vector3(1.0, 1.0, 1.0))
	fixture.catalog.register(heavy)
	fixture.graph.add_part(&"heavy_1", &"heavy_plate", Transform3D(Basis(), Vector3(2.0, 1.0, 2.0)))
	fixture.graph.connect_parts(&"beam_1", "top", &"heavy_1", "bottom")

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	var found: bool = false
	for blocker: String in report.blockers:
		if blocker.begins_with("unsupported mass:"):
			found = true
			break
	t.check(found, "overloaded graph should report unsupported mass, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "overloaded graph should not deploy")


static func _test_power_deficit(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var consumer: PartDefinition = _make_def(&"radar", &"electronics", 2.0, 0.0, 40.0, Vector3(0.5, 0.5, 0.5))
	fixture.catalog.register(consumer)
	fixture.graph.add_part(&"radar_1", &"radar", Transform3D(Basis(), Vector3(2.0, -1.0, 2.0)))
	fixture.graph.connect_parts(&"beam_1", "bottom", &"radar_1", "top")

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	var found: bool = false
	for blocker: String in report.blockers:
		if blocker.begins_with("startup power deficit:"):
			found = true
			break
	t.check(found, "power deficit graph should report startup power deficit, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "power deficit graph should not deploy")


static func _test_overlap(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var transform: Transform3D = Transform3D(Basis(), Vector3(2.0, 0.0, 0.0))
	fixture.graph.add_part(&"overlap_a", &"beam_short", transform)
	fixture.graph.add_part(&"overlap_b", &"beam_short", transform)

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	var found: bool = false
	for blocker: String in report.blockers:
		if blocker.begins_with("overlapping parts:"):
			found = true
			break
	t.check(found, "overlapping parts should be reported, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "overlapping graph should not deploy")


static func _test_unknown_part_id(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	fixture.graph.add_part(&"mystery_1", &"not_registered", Transform3D(Basis(), Vector3(6.0, 0.0, 0.0)))

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	var found: bool = false
	for blocker: String in report.blockers:
		if blocker.begins_with("unknown part definition:"):
			found = true
			break
	t.check(found, "unknown part_id should be reported, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "graph with unknown part should not deploy")


static func _test_duplicate_ownership(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var record: PartRecord = PartRecord.new()
	record.record_id = &"heart_1"
	record.part_id = &"heart"
	record.condition = &"good"
	record.story_flag = false
	fixture.inventory.append(record)

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate_with_inventory(fixture.graph, fixture.inventory)

	t.check(report.blockers.has("duplicate ownership: heart_1"), "duplicate ownership should be reported, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "graph with duplicate ownership should not deploy")


static func _test_poor_balance(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	# Shift both tracks far +X: the COM projection ends up well outside the
	# support footprint, which must warn without blocking deployment.
	fixture.graph.nodes[&"left_track"].transform = Transform3D(Basis(), Vector3(12.0, 0.0, 2.0))
	fixture.graph.nodes[&"right_track"].transform = Transform3D(Basis(), Vector3(12.0, 0.0, -3.0))

	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var report: BuildReport = validator.validate(fixture.graph)

	var found: bool = false
	for warning: String in report.warnings:
		if warning.begins_with("poor support margin:"):
			found = true
			break
	t.check(found, "poor balance should warn, got %s" % str(report.warnings))
	t.check(report.can_deploy(), "poor balance should still be deployable")


static func _test_empty_graph(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var validator: BuildValidator = BuildValidator.new(catalog)
	var report: BuildReport = validator.validate(AssemblyGraph.new())

	t.check(report.blockers.has("missing required part: heart"), "empty graph should miss heart, got %s" % str(report.blockers))
	t.check(report.blockers.has("missing required part: pilot_capsule"), "empty graph should miss pilot_capsule, got %s" % str(report.blockers))
	t.check(report.blockers.has("missing required part: recovery_beacon"), "empty graph should miss recovery_beacon, got %s" % str(report.blockers))
	t.check(not report.can_deploy(), "empty graph should not deploy")


static func _test_determinism(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	fixture.detach_record(&"left_track")
	var validator: BuildValidator = BuildValidator.new(fixture.catalog)
	var first: BuildReport = validator.validate(fixture.graph)
	var second: BuildReport = validator.validate(fixture.graph)

	t.equal(first.blockers, second.blockers, "blockers should be deterministic")
	t.equal(first.warnings, second.warnings, "warnings should be deterministic")


static func _test_randomized_bounds(t: TestCase) -> void:
	for i: int in range(500):
		var node_count: int = (i % 150) + 1
		var fixture: AssemblyFixture = AssemblyFixture.randomized(20260822 + i, node_count)
		var validator: BuildValidator = BuildValidator.new(fixture.catalog)
		var report: BuildReport = validator.validate(fixture.graph)
		t.check(report != null, "randomized graph %d should produce a report" % i)


static func _make_def(
	id: StringName,
	family: StringName,
	mass: float,
	power_generation: float,
	power_draw: float,
	collision_size: Vector3
) -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = id
	definition.display_name = String(id)
	definition.family = family
	definition.mass = mass
	definition.integrity = 100.0
	definition.power_generation = power_generation
	definition.power_draw = power_draw
	definition.heat_capacity = 100.0
	definition.heat_generation = 0.0
	definition.tags = PackedStringArray()
	definition.collision_size = collision_size
	definition.mobility_capacity = 0.0
	definition.required_role = &""
	definition.attachment_faces = []
	return definition
