class_name TestHeatConsequences
extends RefCounted


static func run(t: TestCase) -> void:
	_efficiency_degrades_output(t)
	_overheating_takes_condition_damage(t)
	_shutdown_removes_power_until_it_cools(t)
	_fire_burns_the_part_out(t)


static func _core() -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = &"core"
	definition.display_name = "Core"
	definition.required_role = &"heart"
	definition.power_generation = 20.0
	definition.mass = 30.0
	definition.integrity = 100.0
	definition.heat_capacity = 0.0
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _hot_cell() -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = &"hot_cell"
	definition.display_name = "Hot Cell"
	definition.power_generation = 45.0
	definition.power_draw = 0.0
	definition.mass = 5.0
	definition.integrity = 40.0
	definition.heat_capacity = 5.0
	definition.heat_generation = 5.0
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _hot_saint() -> SaintRuntime:
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(_core())
	catalog.register(_hot_cell())
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"core_1", &"core", Transform3D.IDENTITY)
	graph.add_part(&"hot_cell_1", &"hot_cell", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	graph.connect_parts(&"core_1", "east", &"hot_cell_1", "west")
	return SaintRuntime.new(graph, catalog)


static func _efficiency_degrades_output(t: TestCase) -> void:
	var saint: SaintRuntime = _hot_saint()
	t.equal(saint.power.snapshot.supply, 65.0, "a cool generator should supply its full rating")
	saint.heat.add_heat(&"hot_cell_1", 41.0)
	saint.simulate(0.1)
	t.equal(saint.heat_state(&"hot_cell_1"), HeatRegulator.STATE_DEGRADED, "a part past the efficiency threshold should read as degraded")
	t.equal(saint.power.snapshot.supply, 42.5, "a degraded generator should supply half output: 20 + 45 * 0.5")


static func _overheating_takes_condition_damage(t: TestCase) -> void:
	var saint: SaintRuntime = _hot_saint()
	saint.heat.add_heat(&"hot_cell_1", 65.0)
	var before: float = saint.damage.integrity_of(&"hot_cell_1")
	var damaged: bool = false
	for _i: int in range(40):
		saint.simulate(0.1)
		if saint.damage.integrity_of(&"hot_cell_1") < before:
			damaged = true
			break
	t.check(damaged, "an overheating part should take condition damage")
	t.check(saint.heat_state(&"hot_cell_1") == HeatRegulator.STATE_OVERHEATING, "the part should read as overheating while damaged")
	t.check(saint.damage.integrity_of(&"hot_cell_1") > 0.0, "overheating damage should be gradual, not instant")


static func _shutdown_removes_power_until_it_cools(t: TestCase) -> void:
	var saint: SaintRuntime = _hot_saint()
	saint.heat.add_heat(&"hot_cell_1", 85.0)
	saint.simulate(0.1)
	t.equal(saint.heat_state(&"hot_cell_1"), HeatRegulator.STATE_SHUTDOWN, "a part past the shutdown threshold should read as shut down")
	t.check(saint.is_heat_shutdown(&"hot_cell_1"), "the shutdown should be queryable")
	t.equal(saint.power.snapshot.supply, 20.0, "a shut-down generator should supply no power")
	saint.vent(1.0)
	saint.simulate(0.1)
	t.check(saint.heat_state(&"hot_cell_1") == HeatRegulator.STATE_NOMINAL, "a vented part should restart once it cools")
	t.equal(saint.power.snapshot.supply, 65.0, "power should return after the restart")


static func _fire_burns_the_part_out(t: TestCase) -> void:
	var saint: SaintRuntime = _hot_saint()
	saint.heat.add_heat(&"hot_cell_1", 96.0)
	var guard: int = 0
	while saint.graph.nodes.has(&"hot_cell_1") and guard < 150:
		if saint.heat_of(&"hot_cell_1") < 96.0:
			saint.heat.add_heat(&"hot_cell_1", 2.0)
		saint.simulate(0.1)
		guard += 1
	t.check(not saint.graph.nodes.has(&"hot_cell_1"), "a burning part should eventually burn out")
	t.check(guard < 150, "the burn-out should be bounded, not eternal")
	t.equal(saint.power.snapshot.supply, 20.0, "with the burning part gone, only the core should supply power")
