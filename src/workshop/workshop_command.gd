class_name WorkshopCommand
extends RefCounted

enum Kind { ADD, REMOVE, ROTATE, MOVE }

var kind: Kind
var record_id: StringName
var part_id: StringName
var transform: Transform3D
var axis: Vector3
var angle_rad: float
var offset: Vector3

var _old_transform: Transform3D
var _old_origin: Vector3
var _removed_nodes: Array[Dictionary] = []
var _cross_links: Array[Dictionary] = []


static func add(record_id: StringName, part_id: StringName, transform: Transform3D) -> WorkshopCommand:
	var command := WorkshopCommand.new()
	command.kind = Kind.ADD
	command.record_id = record_id
	command.part_id = part_id
	command.transform = transform
	return command


static func remove(record_id: StringName) -> WorkshopCommand:
	var command := WorkshopCommand.new()
	command.kind = Kind.REMOVE
	command.record_id = record_id
	return command


static func rotate(record_id: StringName, axis: Vector3, angle_rad: float) -> WorkshopCommand:
	var command := WorkshopCommand.new()
	command.kind = Kind.ROTATE
	command.record_id = record_id
	command.axis = axis
	command.angle_rad = angle_rad
	return command


static func move(record_id: StringName, offset: Vector3) -> WorkshopCommand:
	var command := WorkshopCommand.new()
	command.kind = Kind.MOVE
	command.record_id = record_id
	command.offset = offset
	return command


func apply(graph: AssemblyGraph) -> Error:
	match kind:
		Kind.ADD:
			return graph.add_part(record_id, part_id, transform)
		Kind.REMOVE:
			return _apply_remove(graph)
		Kind.ROTATE:
			return _apply_rotate(graph)
		Kind.MOVE:
			return _apply_move(graph)
	return ERR_INVALID_DATA


func revert(graph: AssemblyGraph) -> Error:
	match kind:
		Kind.ADD:
			graph.remove_branch(record_id)
			return OK
		Kind.REMOVE:
			return _revert_remove(graph)
		Kind.ROTATE:
			return _revert_rotate(graph)
		Kind.MOVE:
			return _revert_move(graph)
	return ERR_INVALID_DATA


func _apply_remove(graph: AssemblyGraph) -> Error:
	if not graph.nodes.has(record_id):
		return ERR_INVALID_DATA

	var full_snapshot: Dictionary = graph.snapshot()
	var removed_ids: Array[StringName] = graph.remove_branch(record_id)

	var removed_lookup: Dictionary[StringName, bool] = {}
	for id: StringName in removed_ids:
		removed_lookup[id] = true

	_removed_nodes = []
	var all_nodes: Array = full_snapshot.get("nodes", [])
	for node_data: Dictionary in all_nodes:
		var node_id: StringName = node_data.get("record_id", &"")
		if removed_lookup.has(node_id):
			_removed_nodes.append(node_data)

	_cross_links = []
	for removed_node: Dictionary in _removed_nodes:
		var removed_id: StringName = removed_node.get("record_id", &"")
		var removed_links: Dictionary = removed_node.get("links", {})
		for face: String in removed_links.keys():
			var neighbor_id: StringName = removed_links[face]
			if removed_lookup.has(neighbor_id):
				continue
			var neighbor_face := _find_face_for_neighbor(all_nodes, neighbor_id, removed_id)
			if neighbor_face.is_empty():
				continue
			_cross_links.append({
				"a_id": removed_id,
				"a_face": face,
				"b_id": neighbor_id,
				"b_face": neighbor_face,
			})

	return OK


func _revert_remove(graph: AssemblyGraph) -> Error:
	for node_data: Dictionary in _removed_nodes:
		var id: StringName = node_data.get("record_id", &"")
		var pid: StringName = node_data.get("part_id", &"")
		var xf: Transform3D = _transform_from_array(node_data.get("transform", []))
		var err: Error = graph.add_part(id, pid, xf)
		if err != OK:
			return err

	var removed_lookup: Dictionary[StringName, bool] = {}
	for node_data: Dictionary in _removed_nodes:
		removed_lookup[node_data.get("record_id", &"")] = true

	for i: int in range(_removed_nodes.size()):
		var a_data: Dictionary = _removed_nodes[i]
		var a_id: StringName = a_data.get("record_id", &"")
		var a_links: Dictionary = a_data.get("links", {})
		for face: String in a_links.keys():
			var b_id: StringName = a_links[face]
			if not removed_lookup.has(b_id):
				continue
			if String(a_id) >= String(b_id):
				continue
			var b_data: Dictionary = _find_node_data(_removed_nodes, b_id)
			var b_links: Dictionary = b_data.get("links", {})
			var b_face := ""
			for b_face_key: String in b_links.keys():
				if b_links[b_face_key] == a_id:
					b_face = b_face_key
					break
			if b_face.is_empty():
				continue
			graph.connect_parts(a_id, face, b_id, b_face)

	for cross: Dictionary in _cross_links:
		var a_id: StringName = cross.get("a_id", &"")
		var a_face: String = cross.get("a_face", "")
		var b_id: StringName = cross.get("b_id", &"")
		var b_face: String = cross.get("b_face", "")
		if a_id.is_empty() or b_id.is_empty() or a_face.is_empty() or b_face.is_empty():
			continue
		graph.connect_parts(a_id, a_face, b_id, b_face)

	return OK


func _apply_rotate(graph: AssemblyGraph) -> Error:
	if not graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	var node: AssemblyNode = graph.nodes[record_id]
	_old_transform = node.transform
	var normalized_axis: Vector3 = axis.normalized()
	var new_basis: Basis = Basis(normalized_axis, angle_rad) * _old_transform.basis
	node.transform = Transform3D(new_basis, _old_transform.origin)
	return OK


func _revert_rotate(graph: AssemblyGraph) -> Error:
	if not graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	graph.nodes[record_id].transform = _old_transform
	return OK


func _apply_move(graph: AssemblyGraph) -> Error:
	if not graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	var node: AssemblyNode = graph.nodes[record_id]
	_old_origin = node.transform.origin
	node.transform.origin = _old_origin + offset
	return OK


func _revert_move(graph: AssemblyGraph) -> Error:
	if not graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	graph.nodes[record_id].transform.origin = _old_origin
	return OK


func _find_face_for_neighbor(all_nodes: Array, owner_id: StringName, neighbor_id: StringName) -> String:
	for node_data: Dictionary in all_nodes:
		if node_data.get("record_id", &"") != owner_id:
			continue
		var links: Dictionary = node_data.get("links", {})
		for face: String in links.keys():
			if links[face] == neighbor_id:
				return face
	return ""


func _find_node_data(nodes: Array[Dictionary], record_id: StringName) -> Dictionary:
	for node_data: Dictionary in nodes:
		if node_data.get("record_id", &"") == record_id:
			return node_data
	return {}


static func _transform_from_array(values: Array) -> Transform3D:
	if values.size() < 12:
		return Transform3D()
	var basis: Basis = Basis(
		Vector3(values[0], values[1], values[2]),
		Vector3(values[3], values[4], values[5]),
		Vector3(values[6], values[7], values[8])
	)
	var origin: Vector3 = Vector3(values[9], values[10], values[11])
	return Transform3D(basis, origin)
