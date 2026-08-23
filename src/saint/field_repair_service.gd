class_name FieldRepairService
extends RefCounted

var _graph: AssemblyGraph
var _catalog: PartCatalog
var _damage: DamageResolver
var _at_safe_pad: bool = false
var _repair_material: int = 0


func _init(graph: AssemblyGraph, catalog: PartCatalog, damage: DamageResolver) -> void:
	_graph = graph
	_catalog = catalog
	_damage = damage


func set_context(at_safe_pad: bool, repair_material: int) -> void:
	_at_safe_pad = at_safe_pad
	_repair_material = repair_material


func apply(action: Dictionary) -> Error:
	var op: String = action.get("op", "")
	match op:
		"brace":
			return _op_brace(action)
		"detach":
			return _op_detach(action)
		"reconnect":
			return _op_reconnect(action)
		"repair":
			return _op_repair(action)
		_:
			return ERR_INVALID_DATA


func _op_brace(action: Dictionary) -> Error:
	if not _at_safe_pad:
		return ERR_UNAUTHORIZED
	var record_id: StringName = action.get("record_id", &"")
	if not _graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	_damage.mark_braced(record_id)
	return OK


func _op_detach(action: Dictionary) -> Error:
	if not _at_safe_pad:
		return ERR_UNAUTHORIZED
	var record_id: StringName = action.get("record_id", &"")
	if not _graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
	if definition != null and definition.required_role == &"heart":
		return ERR_UNAUTHORIZED
	_damage.detach_controlled(record_id)
	return OK


func _op_reconnect(action: Dictionary) -> Error:
	if not _at_safe_pad:
		return ERR_UNAUTHORIZED
	var record_id: StringName = action.get("record_id", &"")
	var a_face: String = action.get("a_face", "")
	var b_id: StringName = action.get("b_id", &"")
	var b_face: String = action.get("b_face", "")

	var details: Dictionary = _damage.detached_details(record_id)
	if details.is_empty():
		return ERR_INVALID_DATA

	var part_id: StringName = details.get("part_id", &"")
	var transform: Transform3D = details.get("transform", Transform3D())

	var definition: PartDefinition = _catalog.get_definition(part_id)
	if definition != null and definition.required_role == &"heart":
		return ERR_UNAUTHORIZED

	var add_err: Error = _graph.add_part(record_id, part_id, transform)
	if add_err != OK:
		return add_err
	_damage.release_detached(record_id)
	var connect_err: Error = _graph.connect_parts(record_id, a_face, b_id, b_face)
	if connect_err != OK:
		_graph.remove_branch(record_id)
		_damage.restore_detached(record_id, details)
		return connect_err
	return OK


func _op_repair(action: Dictionary) -> Error:
	if not _at_safe_pad:
		return ERR_UNAUTHORIZED
	var record_id: StringName = action.get("record_id", &"")
	if not _graph.nodes.has(record_id):
		return ERR_INVALID_DATA
	if _repair_material < 1:
		return FAILED
	_repair_material -= 1
	_damage.restore_integrity(record_id)
	return OK
