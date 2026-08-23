class_name NetworkFixture
extends RefCounted

var catalog: PartCatalog
var graph: AssemblyGraph
var temperatures: Dictionary = {}


static func undersupplied() -> NetworkFixture:
	var fixture: NetworkFixture = NetworkFixture.new()
	fixture.catalog = PartCatalog.new()

	var generator: PartDefinition = _make_def(
		&"generator", &"power", 10.0,
		10.0, 0.0, 50.0, 0.0
	)
	var movement: PartDefinition = _make_def(
		&"movement", &"locomotion", 8.0,
		0.0, 6.0, 30.0, 0.0
	)
	var weapon: PartDefinition = _make_def(
		&"weapon", &"weapons", 6.0,
		0.0, 6.0, 30.0, 0.0
	)

	for definition: PartDefinition in [generator, movement, weapon]:
		fixture.catalog.register(definition)

	fixture.graph = AssemblyGraph.new()
	fixture.graph.add_part(&"gen_1", &"generator", Transform3D())
	fixture.graph.add_part(&"movement_1", &"movement", Transform3D(Basis(), Vector3(-4.0, 0.0, 0.0)))
	fixture.graph.add_part(&"weapon_1", &"weapon", Transform3D(Basis(), Vector3(0.0, 0.0, -4.0)))

	fixture.graph.connect_parts(&"gen_1", "east", &"movement_1", "west")
	fixture.graph.connect_parts(&"gen_1", "north", &"weapon_1", "south")

	fixture.temperatures = {
		&"gen_1": 40.0,
		&"movement_1": 10.0,
		&"weapon_1": 10.0,
	}

	return fixture


static func large_network(node_count: int) -> NetworkFixture:
	var fixture: NetworkFixture = NetworkFixture.new()
	fixture.catalog = PartCatalog.new()

	var generator: PartDefinition = _make_def(
		&"generator", &"power", 10.0,
		float(node_count), 0.0, 50.0, 0.0
	)
	var beam_load: PartDefinition = _make_def(
		&"beam_load", &"structure", 4.0,
		0.0, 1.0, 20.0, 0.0
	)

	fixture.catalog.register(generator)
	fixture.catalog.register(beam_load)

	fixture.graph = AssemblyGraph.new()
	fixture.graph.add_part(&"node_0", &"generator", Transform3D())
	fixture.temperatures[&"node_0"] = 20.0

	for i: int in range(1, node_count):
		var record_id: StringName = "node_%d" % i
		var origin: Vector3 = Vector3(i * 4.0, 0.0, 0.0)
		fixture.graph.add_part(record_id, &"beam_load", Transform3D(Basis(), origin))
		fixture.temperatures[record_id] = 20.0
		var prev_id: StringName = "node_%d" % (i - 1)
		fixture.graph.connect_parts(prev_id, "out", record_id, "in")

	return fixture


func energy_error(before: Dictionary, after: Dictionary) -> float:
	var before_energy: float = _energy_of(before)
	var after_energy: float = _energy_of(after)
	return absf(after_energy - before_energy)


func _energy_of(temperatures: Dictionary) -> float:
	var total: float = 0.0
	for record_id: StringName in temperatures.keys():
		var node: AssemblyNode = graph.nodes.get(record_id, null)
		if node == null:
			continue
		var definition: PartDefinition = catalog.get_definition(node.part_id)
		if definition == null:
			continue
		total += float(temperatures[record_id]) * definition.heat_capacity
	return total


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
