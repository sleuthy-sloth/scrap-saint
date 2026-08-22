class_name AssemblyGraph
extends RefCounted

var nodes: Dictionary[StringName, AssemblyNode] = {}


func add_part(record_id: StringName, part_id: StringName, transform: Transform3D) -> Error:
	if record_id.is_empty() or part_id.is_empty():
		return ERR_INVALID_DATA
	if nodes.has(record_id):
		return ERR_INVALID_DATA

	var node: AssemblyNode = AssemblyNode.new()
	node.record_id = record_id
	node.part_id = part_id
	node.transform = transform
	nodes[record_id] = node
	return OK


func connect_parts(a_id: StringName, a_face: String, b_id: StringName, b_face: String) -> Error:
	if not nodes.has(a_id) or not nodes.has(b_id):
		return ERR_INVALID_DATA

	var a: AssemblyNode = nodes[a_id]
	var b: AssemblyNode = nodes[b_id]
	if a.links.has(a_face) or b.links.has(b_face):
		return ERR_INVALID_DATA

	a.links[a_face] = b_id
	b.links[b_face] = a_id
	return OK


func remove_branch(root_id: StringName) -> Array[StringName]:
	if not nodes.has(root_id):
		return []

	var anchor_id: StringName = _find_anchor_id()
	var removed: Dictionary[StringName, bool] = {root_id: true}

	if anchor_id != root_id:
		# Components that survive without root_id are those still connected to the
		# anchor. Everything else is part of the removed branch.
		var seen: Dictionary[StringName, bool] = {}
		for record_id: StringName in nodes.keys():
			if record_id == root_id or seen.has(record_id):
				continue
			var component: Dictionary[StringName, bool] = {}
			var frontier: Array[StringName] = [record_id]
			while not frontier.is_empty():
				var current_id: StringName = frontier.pop_back()
				if seen.has(current_id):
					continue
				seen[current_id] = true
				component[current_id] = true
				for neighbor_id: StringName in nodes[current_id].links.values():
					if neighbor_id != root_id and not seen.has(neighbor_id):
						frontier.append(neighbor_id)
			if not component.has(anchor_id):
				for component_id: StringName in component.keys():
					removed[component_id] = true

	# Detach symmetric links from surviving neighbors before erasing nodes.
	for removed_id: StringName in removed.keys():
		var node: AssemblyNode = nodes[removed_id]
		for face: String in node.links.keys():
			var neighbor_id: StringName = node.links[face]
			if removed.has(neighbor_id) or not nodes.has(neighbor_id):
				continue
			var neighbor: AssemblyNode = nodes[neighbor_id]
			for neighbor_face: String in neighbor.links.keys():
				if neighbor.links[neighbor_face] == removed_id:
					neighbor.links.erase(neighbor_face)
					break

	var removed_ids: Array[StringName] = removed.keys()
	removed_ids.sort()
	for removed_id: StringName in removed_ids:
		nodes.erase(removed_id)

	return removed_ids


func snapshot() -> Dictionary:
	var node_datas: Array[Dictionary] = []
	var record_ids: Array[StringName] = nodes.keys()
	record_ids.sort()

	for record_id: StringName in record_ids:
		var node: AssemblyNode = nodes[record_id]
		var link_keys: Array = node.links.keys()
		link_keys.sort()
		var links_dict: Dictionary = {}
		for face: String in link_keys:
			links_dict[face] = node.links[face]
		node_datas.append({
			"record_id": node.record_id,
			"part_id": node.part_id,
			"transform": _transform_to_array(node.transform),
			"links": links_dict,
		})

	return {
		"version": 1,
		"nodes": node_datas,
	}


static func from_snapshot(data: Dictionary) -> AssemblyGraph:
	var graph: AssemblyGraph = AssemblyGraph.new()
	if not data.has("nodes"):
		return graph

	var node_datas: Array = data["nodes"]
	var data_by_id: Dictionary[StringName, Dictionary] = {}
	for node_data: Dictionary in node_datas:
		var record_id: StringName = node_data.get("record_id", &"")
		data_by_id[record_id] = node_data
		var part_id: StringName = node_data.get("part_id", &"")
		var transform: Transform3D = _transform_from_array(node_data.get("transform", []))
		graph.add_part(record_id, part_id, transform)

	for a_id: StringName in data_by_id.keys():
		var node_data: Dictionary = data_by_id[a_id]
		var links: Dictionary = node_data.get("links", {})
		for a_face: String in links.keys():
			var b_id: StringName = links[a_face]
			if not graph.nodes.has(a_id) or not graph.nodes.has(b_id):
				continue
			var a: AssemblyNode = graph.nodes[a_id]
			if a.links.has(a_face):
				continue
			var b_data: Dictionary = data_by_id.get(b_id, {})
			var b_links: Dictionary = b_data.get("links", {})
			var b_face: String = ""
			for face: String in b_links.keys():
				if b_links[face] == a_id:
					b_face = face
					break
			if b_face.is_empty():
				continue
			graph.connect_parts(a_id, a_face, b_id, b_face)

	return graph


func _find_anchor_id() -> StringName:
	var anchor_id: StringName = &""
	for record_id: StringName in nodes.keys():
		if anchor_id.is_empty() or String(record_id) < String(anchor_id):
			anchor_id = record_id
	return anchor_id


static func _transform_to_array(transform: Transform3D) -> Array:
	return [
		transform.basis.x.x, transform.basis.x.y, transform.basis.x.z,
		transform.basis.y.x, transform.basis.y.y, transform.basis.y.z,
		transform.basis.z.x, transform.basis.z.y, transform.basis.z.z,
		transform.origin.x, transform.origin.y, transform.origin.z,
	]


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
