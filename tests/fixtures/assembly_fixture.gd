class_name AssemblyFixture
extends RefCounted

var catalog: PartCatalog
var graph: AssemblyGraph
var inventory: Array[PartRecord] = []


static func emergency_saint() -> AssemblyFixture:
	var fixture: AssemblyFixture = AssemblyFixture.new()
	fixture.catalog = PartCatalog.new()

	var heart: PartDefinition = _make_def(
		&"heart", &"chassis", 40.0,
		30.0, 0.0, Vector3(2.0, 2.0, 2.0), 0.0, &"heart"
	)
	var capsule: PartDefinition = _make_def(
		&"capsule", &"protection", 10.0,
		0.0, 4.0, Vector3(1.0, 1.0, 1.0), 0.0, &"pilot_capsule"
	)
	var beacon: PartDefinition = _make_def(
		&"beacon", &"protection", 5.0,
		0.0, 2.0, Vector3(0.5, 0.5, 0.5), 0.0, &"recovery_beacon"
	)
	var beam: PartDefinition = _make_def(
		&"beam_short", &"structure", 8.0,
		0.0, 0.0, Vector3(2.0, 0.5, 0.5), 0.0, &""
	)
	var track: PartDefinition = _make_def(
		&"track", &"locomotion", 20.0,
		0.0, 0.0, Vector3(3.0, 1.0, 2.0), 60.0, &""
	)

	for definition: PartDefinition in [heart, capsule, beacon, beam, track]:
		fixture.catalog.register(definition)

	fixture.graph = AssemblyGraph.new()
	fixture.graph.add_part(&"heart_1", &"heart", Transform3D())
	fixture.graph.add_part(&"beam_1", &"beam_short", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	fixture.graph.add_part(&"capsule_1", &"capsule", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	fixture.graph.add_part(&"beacon_1", &"beacon", Transform3D(Basis(), Vector3(2.0, 1.0, 0.0)))
	fixture.graph.add_part(&"left_track", &"track", Transform3D(Basis(), Vector3(2.5, 0.0, 2.0)))
	fixture.graph.add_part(&"right_track", &"track", Transform3D(Basis(), Vector3(2.5, 0.0, -3.0)))

	fixture.graph.connect_parts(&"heart_1", "east", &"beam_1", "west")
	fixture.graph.connect_parts(&"beam_1", "east", &"capsule_1", "west")
	fixture.graph.connect_parts(&"beam_1", "top", &"beacon_1", "bottom")
	fixture.graph.connect_parts(&"beam_1", "north", &"left_track", "south")
	fixture.graph.connect_parts(&"beam_1", "south", &"right_track", "north")

	return fixture


static func randomized(seed_value: int, node_count: int) -> AssemblyFixture:
	var fixture: AssemblyFixture = emergency_saint()
	fixture.graph = AssemblyGraph.new()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value

	var part_keys: Array[StringName] = [&"heart", &"capsule", &"beacon", &"beam_short", &"track"]
	var occupied: Dictionary[Vector3i, StringName] = {}
	var positions: Array[Vector3i] = []

	var origin: Vector3i = Vector3i.ZERO
	fixture.graph.add_part(&"node_0", part_keys[0], Transform3D(Basis(), Vector3(origin)))
	occupied[origin] = &"node_0"
	positions.append(origin)

	var directions: Array[Vector3i] = [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	var face_for_dir: Dictionary[Vector3i, String] = {
		Vector3i(1, 0, 0): "+x",
		Vector3i(-1, 0, 0): "-x",
		Vector3i(0, 1, 0): "+y",
		Vector3i(0, -1, 0): "-y",
		Vector3i(0, 0, 1): "+z",
		Vector3i(0, 0, -1): "-z",
	}
	var opposite: Dictionary[String, String] = {
		"+x": "-x", "-x": "+x",
		"+y": "-y", "-y": "+y",
		"+z": "-z", "-z": "+z",
	}

	for i: int in range(1, node_count):
		var placed: bool = false
		var attempts: int = 0
		while not placed and attempts < 1000:
			attempts += 1
			var base_idx: int = rng.randi_range(0, positions.size() - 1)
			var base_pos: Vector3i = positions[base_idx]
			var dir_idx: int = rng.randi_range(0, directions.size() - 1)
			var dir: Vector3i = directions[dir_idx]
			var next_pos: Vector3i = base_pos + dir * 4
			if occupied.has(next_pos):
				continue
			var record_id: StringName = "node_%d" % i
			var part_idx: int = rng.randi_range(0, part_keys.size() - 1)
			var part_id: StringName = part_keys[part_idx]
			fixture.graph.add_part(record_id, part_id, Transform3D(Basis(), Vector3(next_pos)))
			occupied[next_pos] = record_id
			positions.append(next_pos)

			var face: String = face_for_dir[dir]
			var neighbor_id: StringName = occupied[base_pos]
			var neighbor_node: AssemblyNode = fixture.graph.nodes[neighbor_id]
			if not neighbor_node.links.has(face) and not fixture.graph.nodes[record_id].links.has(opposite[face]):
				fixture.graph.connect_parts(neighbor_id, face, record_id, opposite[face])
			placed = true

		if not placed:
			push_warning("AssemblyFixture.randomized could not place node %d after 1000 attempts" % i)
			break

	return fixture


func detach_record(record_id: StringName) -> void:
	if not graph.nodes.has(record_id):
		return
	var node: AssemblyNode = graph.nodes[record_id]
	for face: String in node.links.keys():
		var neighbor_id: StringName = node.links[face]
		if graph.nodes.has(neighbor_id):
			var neighbor: AssemblyNode = graph.nodes[neighbor_id]
			for neighbor_face: String in neighbor.links.keys():
				if neighbor.links[neighbor_face] == record_id:
					neighbor.links.erase(neighbor_face)
					break
	node.links.clear()


static func _make_def(
	id: StringName,
	family: StringName,
	mass: float,
	power_generation: float,
	power_draw: float,
	collision_size: Vector3,
	mobility_capacity: float,
	required_role: StringName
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
	definition.mobility_capacity = mobility_capacity
	definition.required_role = required_role
	definition.attachment_faces = []
	return definition
