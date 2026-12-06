class_name WeaponSystem
extends RefCounted

## The Saint's installed weapons organised into the spec's three player-defined weapon
## groups (§5.1). A group shares one aim command, but each weapon respects its own arc
## and line of sight, so one press may fire some weapons and refuse others with a stated
## reason. Cooldowns are per weapon and survive group switching.

const GROUP_COUNT: int = 3

var _graph: AssemblyGraph
var _catalog: PartCatalog
var _is_disabled: Callable
var _groups: Dictionary[StringName, int] = {}
var _cooldowns: Dictionary[StringName, float] = {}


func _init(graph_ref: AssemblyGraph, catalog_ref: PartCatalog, is_disabled: Callable = Callable()) -> void:
	_graph = graph_ref
	_catalog = catalog_ref
	_is_disabled = is_disabled


func tick(delta: float) -> void:
	for record_id: StringName in _cooldowns.keys():
		_cooldowns[record_id] = maxf(0.0, _cooldowns[record_id] - delta)


func weapon_record_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _definition_for(record_id)
		if definition == null or definition.weapon_range <= 0.0:
			continue
		if not _is_active(record_id):
			continue
		result.append(record_id)
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func group_of(record_id: StringName) -> int:
	if not weapon_record_ids().has(record_id):
		return -1
	return int(_groups.get(record_id, 0))


func assign(record_id: StringName, group: int) -> bool:
	if group < 0 or group >= GROUP_COUNT:
		return false
	if not weapon_record_ids().has(record_id):
		return false
	_groups[record_id] = group
	return true


func is_cooling_down(record_id: StringName) -> bool:
	return float(_cooldowns.get(record_id, 0.0)) > 0.0


func is_any_cooling_down() -> bool:
	for record_id: StringName in _cooldowns.keys():
		if _cooldowns[record_id] > 0.0:
			return true
	return false


func fire(group: int, aim: Vector3) -> Dictionary:
	var fired: Array[Dictionary] = []
	var refused: Array[Dictionary] = []
	for record_id: StringName in weapon_record_ids():
		if group_of(record_id) != group:
			continue
		if is_cooling_down(record_id):
			refused.append(_refusal(record_id, "cooling down"))
			continue
		var check: Dictionary = FiringArc.check(_graph, _catalog, record_id, aim)
		if not bool(check["ok"]):
			refused.append(_refusal(record_id, String(check["reason"])))
			continue
		var definition: PartDefinition = _definition_for(record_id)
		_cooldowns[record_id] = definition.weapon_cooldown
		fired.append({
			"record_id": record_id,
			"name": _name_for(record_id),
			"damage": definition.weapon_damage,
			"recoil": Vector3(check["recoil"]),
			"heat": definition.weapon_heat_per_shot,
		})
	return {"fired": fired, "refused": refused}


func _refusal(record_id: StringName, reason: String) -> Dictionary:
	return {"record_id": record_id, "name": _name_for(record_id), "reason": reason}


func _definition_for(record_id: StringName) -> PartDefinition:
	if not _graph.nodes.has(record_id):
		return null
	return _catalog.get_definition(_graph.nodes[record_id].part_id)


func _name_for(record_id: StringName) -> String:
	var definition: PartDefinition = _definition_for(record_id)
	return definition.display_name if definition != null else String(record_id)


func _is_active(record_id: StringName) -> bool:
	if not _is_disabled.is_valid():
		return true
	return not bool(_is_disabled.call(record_id))
