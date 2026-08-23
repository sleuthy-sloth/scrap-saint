extends RefCounted


static func run(t: TestCase) -> void:
	_test_passive_conservation(t)
	_test_gradient_direction(t)
	_test_clamp_safety(t)
	_test_source_term(t)
	_test_radiator_sink(t)
	_test_insulator_omitted(t)
	_test_input_purity(t)
	_test_large_network_performance(t)


static func _test_passive_conservation(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var solver: HeatSolver = HeatSolver.new(fixture.catalog)
	var after: Dictionary = solver.step(fixture.graph, fixture.temperatures, 0.25)
	var error: float = fixture.energy_error(fixture.temperatures, after)
	t.check(error < 0.001, "energy error should be < 0.001, got %.6f" % error)


static func _test_gradient_direction(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var solver: HeatSolver = HeatSolver.new(fixture.catalog)
	var after: Dictionary = solver.step(fixture.graph, fixture.temperatures, 0.25)

	t.check(after[&"gen_1"] < fixture.temperatures[&"gen_1"], "gen_1 should cool down, before %.3f after %.3f" % [fixture.temperatures[&"gen_1"], after[&"gen_1"]])
	t.check(after[&"movement_1"] > fixture.temperatures[&"movement_1"], "movement_1 should warm up, before %.3f after %.3f" % [fixture.temperatures[&"movement_1"], after[&"movement_1"]])
	t.check(after[&"weapon_1"] > fixture.temperatures[&"weapon_1"], "weapon_1 should warm up, before %.3f after %.3f" % [fixture.temperatures[&"weapon_1"], after[&"weapon_1"]])


static func _test_clamp_safety(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var solver: HeatSolver = HeatSolver.new(fixture.catalog)
	var after: Dictionary = solver.step(fixture.graph, fixture.temperatures, 1000.0)

	for record_id: StringName in after.keys():
		t.check(after[record_id] >= 0.0, "temperature for %s should be non-negative, got %.3f" % [record_id, after[record_id]])

	var error: float = fixture.energy_error(fixture.temperatures, after)
	t.check(error < 0.001, "energy error should be < 0.001 with clamp, got %.6f" % error)


static func _test_source_term(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var heater: PartDefinition = _make_def(&"heater", &"electronics", 2.0, 0.0, 0.0, 20.0, 10.0)
	catalog.register(heater)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heater_1", &"heater", Transform3D())

	var solver: HeatSolver = HeatSolver.new(catalog)
	var before: Dictionary = {&"heater_1": 0.0}
	var after: Dictionary = solver.step(graph, before, 1.0)
	var expected: float = 10.0 * 1.0 / 20.0
	t.check(is_equal_approx(after[&"heater_1"], expected), "heater should rise to %.3f, got %.3f" % [expected, after[&"heater_1"]])


static func _test_radiator_sink(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var radiator: PartDefinition = _make_def(&"radiator", &"protection", 2.0, 0.0, 0.0, 20.0, -5.0)
	catalog.register(radiator)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"radiator_1", &"radiator", Transform3D())

	var solver: HeatSolver = HeatSolver.new(catalog)
	var before: Dictionary = {&"radiator_1": 100.0}
	var after: Dictionary = solver.step(graph, before, 1.0)

	t.check(after[&"radiator_1"] < before[&"radiator_1"], "radiator should cool down, before %.3f after %.3f" % [before[&"radiator_1"], after[&"radiator_1"]])
	t.check(after[&"radiator_1"] >= 0.0, "radiator temperature should not go negative, got %.3f" % after[&"radiator_1"])


static func _test_insulator_omitted(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	var generator: PartDefinition = _make_def(&"generator", &"power", 10.0, 10.0, 0.0, 50.0, 0.0)
	var insulator: PartDefinition = _make_def(&"insulator", &"protection", 2.0, 0.0, 0.0, 0.0, 0.0)
	catalog.register(generator)
	catalog.register(insulator)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"gen_1", &"generator", Transform3D())
	graph.add_part(&"insulator_1", &"insulator", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	graph.connect_parts(&"gen_1", "south", &"insulator_1", "north")

	var temperatures: Dictionary = {&"gen_1": 100.0, &"insulator_1": 1000.0}

	var solver: HeatSolver = HeatSolver.new(catalog)
	var after: Dictionary = solver.step(graph, temperatures, 0.25)

	t.check(not after.has(&"insulator_1"), "insulator should be omitted from output")
	t.check(after[&"gen_1"] == temperatures[&"gen_1"], "gen_1 should be unaffected by insulator, before %.3f after %.3f" % [temperatures[&"gen_1"], after[&"gen_1"]])


static func _test_input_purity(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.undersupplied()
	var solver: HeatSolver = HeatSolver.new(fixture.catalog)
	var original_copy: Dictionary = fixture.temperatures.duplicate()
	var after: Dictionary = solver.step(fixture.graph, fixture.temperatures, 0.25)

	t.check(fixture.temperatures == original_copy, "input temperatures dictionary should not be mutated")


static func _test_large_network_performance(t: TestCase) -> void:
	var fixture: NetworkFixture = NetworkFixture.large_network(150)
	var solver: HeatSolver = HeatSolver.new(fixture.catalog)
	var start: int = Time.get_ticks_usec()
	var after: Dictionary = solver.step(fixture.graph, fixture.temperatures, 0.1)
	var elapsed_ms: float = (Time.get_ticks_usec() - start) / 1000.0

	t.check(elapsed_ms < 100.0, "large_network(150) heat step took %.3f ms, expected < 100.0" % elapsed_ms)
	t.check(after.has(&"node_0"), "generator node should still be in output")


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
