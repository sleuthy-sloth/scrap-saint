class_name MobilityController
extends RefCounted

## Turns an intent into a movement plan. Torque demand scales with total mass, the
## mobility profile (§4.6: legged assemblies spend more torque and climb poorly, tracked
## assemblies grip), slope grade, and braking. Supply comes from powered, connected
## mobility parts in the network snapshot.

const TRACKS_TAG: String = "tracks"
const LEGS_TAG: String = "legs"
const PROFILE_TORQUE_FACTOR: Dictionary = {&"tracks": 1.0, &"legs": 1.15}
const PROFILE_SLOPE_FACTOR: Dictionary = {&"tracks": 0.5, &"legs": 1.0}
const DEFAULT_TORQUE_FACTOR: float = 1.0
const DEFAULT_SLOPE_FACTOR: float = 1.0
const BRAKING_TORQUE_FACTOR: float = 1.4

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
	var extra_mass: float = float(intent.get("extra_mass", 0.0))
	var slope_grade: float = float(intent.get("slope_grade", 0.0))
	var braking: bool = bool(intent.get("braking", false))
	var profile: StringName = _dominant_profile()
	var torque_available: float = _torque_available()
	var torque_required: float = _torque_required(total_mass() + extra_mass, direction, sprint)
	torque_required *= _profile_factor(PROFILE_TORQUE_FACTOR, profile, DEFAULT_TORQUE_FACTOR)
	torque_required *= 1.0 + _profile_factor(PROFILE_SLOPE_FACTOR, profile, DEFAULT_SLOPE_FACTOR) * slope_grade
	if braking:
		torque_required *= BRAKING_TORQUE_FACTOR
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
		"profile": profile,
	}


func total_mass() -> float:
	var mass: float = 0.0
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition != null:
			mass += definition.mass
	return mass


func _torque_available() -> float:
	if _snapshot == null:
		return 0.0
	var torque: float = 0.0
	for definition: PartDefinition in _powered_mobility_definitions():
		torque += definition.mobility_capacity
	return torque * _emergency_factor()


func _powered_mobility_count() -> int:
	if _snapshot == null:
		return 0
	return _powered_mobility_definitions().size()


func _powered_mobility_definitions() -> Array[PartDefinition]:
	var result: Array[PartDefinition] = []
	if _snapshot == null:
		return result
	for record_id: StringName in _graph.nodes.keys():
		if _snapshot.isolated.has(record_id) or _snapshot.shed.has(record_id):
			continue
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition == null:
			continue
		if definition.mobility_capacity > 0.0:
			result.append(definition)
	return result


func _dominant_profile() -> StringName:
	if _snapshot == null:
		return &""
	var tracks: int = 0
	var legs: int = 0
	for definition: PartDefinition in _powered_mobility_definitions():
		if definition.tags.has(TRACKS_TAG):
			tracks += 1
		elif definition.tags.has(LEGS_TAG):
			legs += 1
	if tracks > legs:
		return &"tracks"
	if legs > 0:
		return &"legs"
	return &""


func _profile_factor(table: Dictionary, profile: StringName, default_value: float) -> float:
	return float(table.get(profile, default_value))


func _emergency_factor() -> float:
	return 0.5 if _is_emergency() else 1.0


func _is_emergency() -> bool:
	return _snapshot != null and not _snapshot.isolated.is_empty()


func _torque_required(total_mass: float, direction: Vector3, sprint: bool) -> float:
	var scale: float = 0.2
	if sprint:
		scale *= 2.0
	return total_mass * scale * direction.length()
