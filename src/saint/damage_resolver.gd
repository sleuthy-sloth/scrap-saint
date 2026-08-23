class_name DamageResolver
extends RefCounted

const EXPLOSION_SPLASH: float = 25.0

var _graph: AssemblyGraph
var _catalog: PartCatalog
var _multiplier: float = 1.0
var _integrity: Dictionary[StringName, float] = {}
var _disabled: Dictionary[StringName, bool] = {}
var _volatile_primed: Dictionary[StringName, bool] = {}
var _braced: Dictionary[StringName, bool] = {}
var _detached: Dictionary[StringName, Dictionary] = {}
var _events: Array[Dictionary] = []
var _heart_record_id: StringName = &""


func _init(graph: AssemblyGraph, catalog: PartCatalog, incoming_damage_multiplier: float = 1.0) -> void:
	_graph = graph
	_catalog = catalog
	_multiplier = incoming_damage_multiplier
	_initialize_integrity()
	_find_heart()


func _initialize_integrity() -> void:
	for record_id: StringName in _graph.nodes.keys():
		_integrity[record_id] = _max_integrity_for(record_id)


func _find_heart() -> void:
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition != null and definition.required_role == &"heart":
			_heart_record_id = record_id
			return


func _max_integrity_for(record_id: StringName) -> float:
	if not _graph.nodes.has(record_id):
		return 0.0
	var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
	if definition == null:
		return 0.0
	return definition.integrity


func _is_heart(record_id: StringName) -> bool:
	return record_id == _heart_record_id and _heart_record_id != &""


func apply(record_id: StringName, amount: float, source: StringName) -> Dictionary:
	if not _graph.nodes.has(record_id):
		return {}

	if _disabled.has(record_id):
		var absorbed_event: Dictionary = _build_event(record_id, amount, 0.0, source, "absorbed", [], true)
		_log_event(absorbed_event)
		return absorbed_event

	var node: AssemblyNode = _graph.nodes[record_id]
	var definition: PartDefinition = _catalog.get_definition(node.part_id)
	if definition == null:
		return {}

	if not _integrity.has(record_id):
		_integrity[record_id] = definition.integrity

	var armor: float = definition.armor
	var effective: float = maxf(0.0, amount * _multiplier - armor)
	var affected: Array[StringName] = []

	if effective <= 0.0:
		var event: Dictionary = _build_event(record_id, amount, 0.0, source, "absorbed", affected, true)
		_log_event(event)
		return event

	var outcome: String = "damaged"
	var consequence: String = _consequence_for(record_id, "damaged")
	_integrity[record_id] -= effective

	if definition.volatile and not _volatile_primed.has(record_id) and _integrity[record_id] <= 0.0:
		_integrity[record_id] = 1.0
		_volatile_primed[record_id] = true
		outcome = "warned"
		consequence = _consequence_for(record_id, "warned")
	elif _braced.has(record_id) and _integrity[record_id] <= 0.0:
		_braced.erase(record_id)
		_disabled[record_id] = true
		_integrity[record_id] = 0.0
		outcome = "disabled"
		consequence = _consequence_for(record_id, "disabled")
	elif _is_heart(record_id):
		if _integrity[record_id] < 1.0:
			_integrity[record_id] = 1.0
	elif _integrity[record_id] <= 0.0:
		match definition.destruction_mode:
			PartDefinition.DestructionMode.DISABLED:
				_disabled[record_id] = true
				_integrity[record_id] = 0.0
				outcome = "disabled"
				consequence = _consequence_for(record_id, "disabled")
			PartDefinition.DestructionMode.DETACH:
				_detached[record_id] = {"part_id": node.part_id, "transform": node.transform}
				_graph.remove_branch(record_id)
				outcome = "detached"
				consequence = _consequence_for(record_id, "detached")
			PartDefinition.DestructionMode.EXPLODE:
				var neighbor_ids: Array[StringName] = _neighbor_ids(record_id)
				_graph.remove_branch(record_id)
				for neighbor_id: StringName in neighbor_ids:
					_apply_splash(neighbor_id, EXPLOSION_SPLASH, record_id)
				outcome = "exploded"
				consequence = _consequence_for(record_id, "exploded")
				affected = neighbor_ids.duplicate()

	if amount > armor and not _is_heart(record_id) and _graph.nodes.has(record_id):
		var neighbors: Array[StringName] = _neighbor_ids(record_id)
		if neighbors.size() >= 1:
			neighbors.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
			var pen_target: StringName = neighbors[0]
			var pen_amount: float = effective * 0.5
			var pen_event: Dictionary = apply(pen_target, pen_amount, &"penetration")
			if pen_event.has("outcome") and pen_event["outcome"] != "absorbed":
				affected.append(pen_target)

	var final_event: Dictionary = _build_event(record_id, amount, effective, source, outcome, affected, true)
	_log_event(final_event)
	return final_event


func _apply_splash(record_id: StringName, amount: float, source: StringName) -> void:
	if not _graph.nodes.has(record_id) or _disabled.has(record_id) or _is_heart(record_id):
		return
	var node: AssemblyNode = _graph.nodes[record_id]
	var definition: PartDefinition = _catalog.get_definition(node.part_id)
	if definition == null:
		return
	if not _integrity.has(record_id):
		_integrity[record_id] = definition.integrity

	var effective: float = maxf(0.0, amount * _multiplier - definition.armor)
	if effective <= 0.0:
		return

	_integrity[record_id] -= effective
	var outcome: String = "damaged"
	if _integrity[record_id] <= 0.0:
		match definition.destruction_mode:
			PartDefinition.DestructionMode.DISABLED:
				_disabled[record_id] = true
				_integrity[record_id] = 0.0
				outcome = "disabled"
			PartDefinition.DestructionMode.DETACH:
				_detached[record_id] = {"part_id": node.part_id, "transform": node.transform}
				_graph.remove_branch(record_id)
				outcome = "detached"
			PartDefinition.DestructionMode.EXPLODE:
				_graph.remove_branch(record_id)
				outcome = "exploded"

	var event: Dictionary = _build_event(record_id, amount, effective, source, outcome, [], true)
	_log_event(event)


func _neighbor_ids(record_id: StringName) -> Array[StringName]:
	if not _graph.nodes.has(record_id):
		return []
	var result: Array[StringName] = []
	for neighbor_id: StringName in _graph.nodes[record_id].links.values():
		result.append(neighbor_id)
	return result


func _build_event(record_id: StringName, amount: float, effective: float, source: StringName, outcome: String, affected: Array[StringName], deep_copy_affected: bool) -> Dictionary:
	var part_id: StringName = &""
	if _graph.nodes.has(record_id):
		part_id = _graph.nodes[record_id].part_id
	elif _detached.has(record_id):
		part_id = _detached[record_id].get("part_id", &"")

	return {
		"record_id": record_id,
		"part_id": part_id,
		"source": source,
		"amount": amount,
		"effective": effective,
		"outcome": outcome,
		"consequence": _consequence_for(record_id, outcome),
		"affected": affected.duplicate() if deep_copy_affected else affected,
	}


func _consequence_for(record_id: StringName, outcome: String) -> String:
	var part_id: StringName = &""
	if _graph.nodes.has(record_id):
		part_id = _graph.nodes[record_id].part_id
	elif _detached.has(record_id):
		part_id = _detached[record_id].get("part_id", &"")
	return "%s %s" % [part_id, outcome]


func _log_event(event: Dictionary) -> void:
	_events.append(event.duplicate(true))


func integrity_of(record_id: StringName) -> float:
	if not _integrity.has(record_id):
		if _graph.nodes.has(record_id):
			_integrity[record_id] = _max_integrity_for(record_id)
	return _integrity.get(record_id, 0.0)


func is_disabled(record_id: StringName) -> bool:
	return _disabled.has(record_id)


var heart_destroyed: bool:
	get:
		return false


func events() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for event: Dictionary in _events:
		copy.append(event.duplicate(true))
	return copy


func detached_records() -> Array[StringName]:
	var ids: Array[StringName] = _detached.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func detached_details(record_id: StringName) -> Dictionary:
	if _detached.has(record_id):
		return _detached[record_id].duplicate(true)
	return {}


func mark_braced(record_id: StringName) -> void:
	if _graph.nodes.has(record_id):
		_braced[record_id] = true


func is_braced(record_id: StringName) -> bool:
	return _braced.has(record_id)


func restore_integrity(record_id: StringName) -> void:
	if not _graph.nodes.has(record_id):
		return
	var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
	if definition == null:
		return
	_integrity[record_id] = definition.integrity
	_disabled.erase(record_id)


func detach_controlled(record_id: StringName) -> void:
	if not _graph.nodes.has(record_id):
		return
	var capture: Dictionary[StringName, Dictionary] = {}
	for id: StringName in _graph.nodes.keys():
		var node: AssemblyNode = _graph.nodes[id]
		capture[id] = {"part_id": node.part_id, "transform": node.transform}
	var removed_ids: Array[StringName] = _graph.remove_branch(record_id)
	for id: StringName in removed_ids:
		if capture.has(id):
			_detached[id] = capture[id]


func release_detached(record_id: StringName) -> void:
	_detached.erase(record_id)
