class_name FiringArc
extends RefCounted

## Decides whether an installed weapon may fire at a point. A weapon fires along the
## local +X axis of its part. A shot is refused when the target is out of range or
## outside the arc, or when another installed part's bounds lie on the line of fire
## before the target. Positions are in the Saint's local space.

const DIRECTION_EPSILON: float = 0.0001


static func check(graph: AssemblyGraph, catalog: PartCatalog, weapon_id: StringName, target: Vector3) -> Dictionary:
	var result: Dictionary = {"ok": false, "reason": "", "recoil": Vector3.ZERO}
	if not graph.nodes.has(weapon_id):
		result["reason"] = "no such weapon"
		return result
	var node: AssemblyNode = graph.nodes[weapon_id]
	var definition: PartDefinition = catalog.get_definition(node.part_id)
	if definition == null or definition.weapon_range <= 0.0:
		result["reason"] = "not a weapon"
		return result

	var origin: Vector3 = node.transform.origin
	var forward: Vector3 = node.transform.basis.x.normalized()
	result["recoil"] = -forward * definition.weapon_recoil

	var to_target: Vector3 = target - origin
	var distance: float = to_target.length()
	if distance > definition.weapon_range:
		result["reason"] = "out of range"
		return result
	if distance < DIRECTION_EPSILON:
		result["reason"] = "no direction"
		return result
	var half_arc: float = deg_to_rad(definition.weapon_arc_degrees) * 0.5
	if forward.dot(to_target / distance) < cos(half_arc):
		result["reason"] = "outside arc"
		return result

	for other_id: StringName in graph.nodes.keys():
		if other_id == weapon_id:
			continue
		var other: AssemblyNode = graph.nodes[other_id]
		var other_definition: PartDefinition = catalog.get_definition(other.part_id)
		if other_definition == null:
			continue
		var half: Vector3 = other_definition.collision_size * 0.5
		var axes: Basis = other.transform.basis
		var extents: Vector3 = axes.x.abs() * half.x + axes.y.abs() * half.y + axes.z.abs() * half.z
		var center: Vector3 = other.transform.origin
		if _segment_hits_box(origin, target, center - extents, center + extents):
			result["reason"] = "blocked by %s" % other_id
			return result

	result["ok"] = true
	result["reason"] = "clear"
	return result


static func _segment_hits_box(start: Vector3, end: Vector3, box_min: Vector3, box_max: Vector3) -> bool:
	var direction: Vector3 = end - start
	var t_enter: float = 0.0
	var t_exit: float = 1.0
	for axis: int in range(3):
		var origin_component: float = start[axis]
		var direction_component: float = direction[axis]
		var low: float = box_min[axis]
		var high: float = box_max[axis]
		if absf(direction_component) < DIRECTION_EPSILON:
			if origin_component < low or origin_component > high:
				return false
			continue
		var t0: float = (low - origin_component) / direction_component
		var t1: float = (high - origin_component) / direction_component
		if t0 > t1:
			var swap: float = t0
			t0 = t1
			t1 = swap
		t_enter = maxf(t_enter, t0)
		t_exit = minf(t_exit, t1)
		if t_enter > t_exit:
			return false
	return true
