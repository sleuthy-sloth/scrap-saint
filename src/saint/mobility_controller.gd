class_name MobilityController
extends RefCounted

var _graph: AssemblyGraph
var _catalog: PartCatalog
var _snapshot: NetworkSnapshot = null


func _init(graph: AssemblyGraph, catalog: PartCatalog) -> void:
	_graph = graph
	_catalog = catalog


func update_snapshot(snapshot: NetworkSnapshot) -> void:
	_snapshot = snapshot


func plan(intent: Dictionary) -> Dictionary:
	var direction: Vector3 = intent.get("direction", Vector3.FORWARD)
	var sprint: bool = intent.get("sprint", false)
	var total_mass: float = total_mass()
	var torque_available: float = _torque_available()
	var torque_required: float = _torque_required(total_mass, direction, sprint)
	var feasible: bool = torque_available >= torque_required and _powered_mobility_count() >= 1
	var speed_scale: float = 0.0
	if torque_required > 0.0:
		speed_scale = clampf(torque_available / torque_required, 0.0, 1.0)
	var emergency: bool = _is_emergency()
	var support_margin_ok: bool = _powered_mobility_count() >= 1
	return {
		"feasible": feasible,
		"torque_available": torque_available,
		"torque_required": torque_required,
		"speed_scale": speed_scale,
		"emergency": emergency,
		"support_margin_ok": support_margin_ok,
	}


func total_mass() -> float:
	var mass: float = 0.0
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition != null:
			mass += definition.mass
	return mass


func _torque_available() -> float:
	var torque: float = 0.0
	if _snapshot == null:
		return torque
	for record_id: StringName in _graph.nodes.keys():
		if _snapshot.isolated.has(record_id) or _snapshot.shed.has(record_id):
			continue
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition == null:
			continue
		if definition.mobility_capacity > 0.0:
			torque += definition.mobility_capacity
	return torque * _emergency_factor()


func _powered_mobility_count() -> int:
	var count: int = 0
	if _snapshot == null:
		return count
	for record_id: StringName in _graph.nodes.keys():
		if _snapshot.isolated.has(record_id) or _snapshot.shed.has(record_id):
			continue
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition != null and definition.mobility_capacity > 0.0:
			count += 1
	return count


func _emergency_factor() -> float:
	return 0.5 if _is_emergency() else 1.0


func _is_emergency() -> bool:
	return _snapshot != null and not _snapshot.isolated.is_empty()


func _torque_required(total_mass: float, direction: Vector3, sprint: bool) -> float:
	var scale: float = 0.2
	if sprint:
		scale *= 2.0
	return total_mass * scale * direction.length()
