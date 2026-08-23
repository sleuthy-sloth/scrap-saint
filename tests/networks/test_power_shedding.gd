extends RefCounted


static func run(t: TestCase) -> void:
	_test_undersupplied_sheds_weapon(t)
	_test_adequate_supply(t)
	_test_isolated_branch(t)
	_test_no_generators(t)
	_test_tie_break_determinism(t)
	_test_default_priority_sheds_first(t)
	_test_large_network_performance(t)


static func _test_undersupplied_sheds_weapon(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var solver: PowerSolver = PowerSolver.new(fixture.catalog)
	var priorities: Dictionary = {&"movement": 0, &"weapon": 2}
	var snapshot: NetworkSnapshot = solver.solve(fixture.graph, priorities)

	t.check(snapshot.active.has(&"gen_1"), "active should contain gen_1, got %s" % str(snapshot.active))
	t.check(snapshot.active.has(&"movement_1"), "active should contain movement_1, got %s" % str(snapshot.active))
	t.check(snapshot.shed.has(&"weapon_1"), "shed should contain weapon_1, got %s" % str(snapshot.shed))
	t.check(snapshot.isolated.is_empty(), "isolated should be empty, got %s" % str(snapshot.isolated))
	t.check(is_equal_approx(snapshot.supply, 10.0), "supply should be ~10.0, got %.3f" % snapshot.supply)
	t.check(is_equal_approx(snapshot.demand, 12.0), "demand should be ~12.0, got %.3f" % snapshot.demand)


static func _test_adequate_supply(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var extra_generator: PartDefinition = _make_def(&"generator_extra", &"power", 10.0, 10.0, 0.0, 50.0, 0.0)
	fixture.catalog.register(extra_generator)
	fixture.graph.add_part(&"gen_2", &"generator_extra", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	fixture.graph.connect_parts(&"gen_2", "west", &"gen_1", "east")

	var solver: PowerSolver = PowerSolver.new(fixture.catalog)
	var snapshot: NetworkSnapshot = solver.solve(fixture.graph, {&"movement": 0, &"weapon": 2})

	t.check(snapshot.shed.is_empty(), "nothing should be shed, got %s" % str(snapshot.shed))
	t.check(snapshot.active.has(&"gen_1"), "active should contain gen_1, got %s" % str(snapshot.active))
	t.check(snapshot.active.has(&"gen_2"), "active should contain gen_2, got %s" % str(snapshot.active))
	t.check(snapshot.active.has(&"movement_1"), "active should contain movement_1, got %s" % str(snapshot.active))
	t.check(snapshot.active.has(&"weapon_1"), "active should contain weapon_1, got %s" % str(snapshot.active))
	t.check(snapshot.isolated.is_empty(), "isolated should be empty, got %s" % str(snapshot.isolated))


static func _test_isolated_branch(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var orphan: PartDefinition = _make_def(&"orphan", &"electronics", 2.0, 0.0, 5.0, 30.0, 0.0)
	fixture.catalog.register(orphan)
	fixture.graph.add_part(&"orphan_1", &"orphan", Transform3D(Basis(), Vector3(8.0, 0.0, 0.0)))

	var solver: PowerSolver = PowerSolver.new(fixture.catalog)
	var snapshot: NetworkSnapshot = solver.solve(fixture.graph, {&"movement": 0, &"weapon": 2})

	t.check(snapshot.isolated.has(&"orphan_1"), "isolated should contain orphan_1, got %s" % str(snapshot.isolated))
	t.check(not snapshot.active.has(&"orphan_1"), "active should not contain orphan_1, got %s" % str(snapshot.active))
	t.check(is_equal_approx(snapshot.demand, 12.0), "demand should exclude orphan, ~12.0, got %.3f" % snapshot.demand)


static func _test_no_generators(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var consumer: PartDefinition = _make_def(&"consumer", &"electronics", 2.0, 0.0, 5.0, 30.0, 0.0)
	catalog.register(consumer)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"consumer_1", &"consumer", Transform3D())

	var solver: PowerSolver = PowerSolver.new(catalog)
	var snapshot: NetworkSnapshot = solver.solve(graph, {})

	t.check(snapshot.active.is_empty(), "active should be empty without generators, got %s" % str(snapshot.active))
	t.check(snapshot.shed.is_empty(), "shed should be empty without generators, got %s" % str(snapshot.shed))
	t.check(snapshot.isolated.has(&"consumer_1"), "consumer_1 should be isolated, got %s" % str(snapshot.isolated))
	t.check(is_equal_approx(snapshot.supply, 0.0), "supply should be 0.0, got %.3f" % snapshot.supply)
	t.check(is_equal_approx(snapshot.demand, 0.0), "demand should be 0.0, got %.3f" % snapshot.demand)


static func _test_tie_break_determinism(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var generator: PartDefinition = _make_def(&"generator", &"power", 10.0, 10.0, 0.0, 50.0, 0.0)
	var consumer: PartDefinition = _make_def(&"consumer", &"electronics", 2.0, 0.0, 6.0, 30.0, 0.0)
	catalog.register(generator)
	catalog.register(consumer)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"gen_1", &"generator", Transform3D())
	graph.add_part(&"consumer_a", &"consumer", Transform3D(Basis(), Vector3(-4.0, 0.0, 0.0)))
	graph.add_part(&"consumer_b", &"consumer", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	graph.connect_parts(&"gen_1", "west", &"consumer_a", "east")
	graph.connect_parts(&"gen_1", "east", &"consumer_b", "west")

	var solver: PowerSolver = PowerSolver.new(catalog)
	var first: NetworkSnapshot = solver.solve(graph, {&"consumer": 5})
	var second: NetworkSnapshot = solver.solve(graph, {&"consumer": 5})

	t.equal(first.shed, second.shed, "shed arrays should be deterministic")
	t.equal(first.active, second.active, "active arrays should be deterministic")


static func _test_default_priority_sheds_first(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	fixture.catalog.get_definition(&"movement").power_draw = 6.0
	fixture.catalog.get_definition(&"weapon").power_draw = 4.0

	var solver: PowerSolver = PowerSolver.new(fixture.catalog)
	var priorities: Dictionary = {&"movement": 5}
	var snapshot: NetworkSnapshot = solver.solve(fixture.graph, priorities)

	t.check(snapshot.shed.has(&"weapon_1"), "default-priority weapon should be shed, got %s" % str(snapshot.shed))
	t.check(snapshot.active.has(&"movement_1"), "prioritized movement should stay active, got %s" % str(snapshot.active))


static func _test_large_network_performance(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.large_network(150)
	var solver: PowerSolver = PowerSolver.new(fixture.catalog)
	var start: int = Time.get_ticks_usec()
	var snapshot: NetworkSnapshot = solver.solve(fixture.graph, {&"beam_load": 1})
	var elapsed_ms: float = (Time.get_ticks_usec() - start) / 1000.0

	t.check(elapsed_ms < 100.0, "large_network(150) solve took %.3f ms, expected < 100.0" % elapsed_ms)
	t.check(snapshot.active.has(&"node_0"), "generator node should be active, got %s" % str(snapshot.active))


static func _make_def(
	id: StringName,
	family: StringName,
	mass: float,
	power_generation: float,
	power_draw: float,
	heat_capacity: float,
	heat_generation: float
) -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = id
	definition.display_name = String(id)
	definition.family = family
	definition.mass = mass
	definition.integrity = 100.0
	definition.power_generation = power_generation
	definition.power_draw = power_draw
	definition.heat_capacity = heat_capacity
	definition.heat_generation = heat_generation
	definition.tags = PackedStringArray()
	definition.collision_size = Vector3.ONE
	definition.mobility_capacity = 0.0
	definition.required_role = &""
	definition.attachment_faces = []
	return definition
