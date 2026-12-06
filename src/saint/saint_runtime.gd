class_name SaintRuntime
extends RefCounted

const FOCUS_DRAIN: float = 0.2
const FOCUS_REFILL: float = 0.1

enum PriorityBand { HIGH = 100, MEDIUM = 1000, LOW = 2000 }

class PowerState extends RefCounted:
	var _runtime_ref: WeakRef

	func _init(runtime: SaintRuntime) -> void:
		_runtime_ref = weakref(runtime)

	var snapshot: NetworkSnapshot:
		get:
			var runtime: SaintRuntime = _runtime_ref.get_ref() as SaintRuntime
			if runtime == null:
				return NetworkSnapshot.new()
			return runtime._solve_power()


var graph: AssemblyGraph
var catalog: PartCatalog
var damage: DamageResolver
var mobility: MobilityController
var repair: FieldRepairService
var power: PowerState
var heat: HeatRegulator

var _settings: AccessibilitySettings = null
var _power_solver: PowerSolver
var _heart_record_id: StringName = &""
var _focus_active: bool = false
var _focus_firing: bool = false
var _focus_meter: float = 0.0
var _focus_capacity: float = 1.0
var _priority_bands: Dictionary[StringName, int] = {}


func _init(graph_ref: AssemblyGraph, catalog_ref: PartCatalog, settings: AccessibilitySettings = null) -> void:
	graph = graph_ref
	catalog = catalog_ref
	_settings = settings
	_power_solver = PowerSolver.new(catalog)
	var multiplier: float = 1.0
	var focus_capacity_multiplier: float = 1.0
	var expanded_focus_meter: bool = false
	if _settings != null:
		multiplier = _settings.incoming_damage_multiplier
		focus_capacity_multiplier = _settings.focus_capacity_multiplier
		expanded_focus_meter = _settings.expanded_focus_meter
	damage = DamageResolver.new(graph, catalog, multiplier)
	mobility = MobilityController.new(graph, catalog)
	repair = FieldRepairService.new(graph, catalog, damage)
	power = PowerState.new(self)
	heat = HeatRegulator.new(catalog_ref, damage)
	_find_heart()
	_focus_capacity = 1.0 * focus_capacity_multiplier * (3.0 if expanded_focus_meter else 1.0)
	_focus_meter = _focus_capacity
	_solve_power()


func _find_heart() -> void:
	for record_id: StringName in graph.nodes.keys():
		var definition: PartDefinition = catalog.get_definition(graph.nodes[record_id].part_id)
		if definition != null and definition.required_role == &"heart":
			_heart_record_id = record_id
			return


func _solve_power() -> NetworkSnapshot:
	var filtered: AssemblyGraph = _build_filtered_graph()
	var snapshot: NetworkSnapshot = _power_solver.solve(filtered, _priority_bands, heat.efficiency_map())
	mobility.update_snapshot(snapshot)
	return snapshot


func _build_filtered_graph() -> AssemblyGraph:
	var data: Dictionary = graph.snapshot()
	var nodes: Array = data.get("nodes", [])
	var filtered_nodes: Array = []
	var shutdown: Array[StringName] = heat.shutdown_ids()
	for node_data: Dictionary in nodes:
		var record_id: StringName = node_data.get("record_id", &"")
		if damage.is_disabled(record_id) or shutdown.has(record_id):
			continue
		filtered_nodes.append(node_data)
	data["nodes"] = filtered_nodes
	return AssemblyGraph.from_snapshot(data)


func can_emergency_move() -> bool:
	if _heart_record_id == &"" or not graph.nodes.has(_heart_record_id):
		return false
	var has_capsule: bool = false
	var has_leg: bool = false
	for record_id: StringName in graph.nodes.keys():
		var definition: PartDefinition = catalog.get_definition(graph.nodes[record_id].part_id)
		if definition == null:
			continue
		if definition.required_role == &"pilot_capsule":
			has_capsule = true
		if definition.tags.has("legs"):
			has_leg = true
	return has_capsule and has_leg


func is_emergency_power() -> bool:
	return _heart_record_id != &"" and graph.nodes.has(_heart_record_id) and power.snapshot.isolated.size() > 0


func set_focus(active: bool, firing: bool) -> void:
	_focus_firing = firing
	if active and _focus_meter <= 0.0:
		_focus_active = false
		return
	_focus_active = active and not firing


func time_scale() -> float:
	if _focus_active and not _focus_firing:
		return 0.25
	return 1.0


func tick(delta: float) -> void:
	_focus_meter = clampf(_focus_meter, 0.0, _focus_capacity)
	if _focus_active:
		_focus_meter -= FOCUS_DRAIN * delta
		if _focus_meter <= 0.0:
			_focus_meter = 0.0
			_focus_active = false
	else:
		_focus_meter += FOCUS_REFILL * delta
		if _focus_meter > _focus_capacity:
			_focus_meter = _focus_capacity


func set_priority_band(record_id: StringName, band: int) -> bool:
	if band != PriorityBand.HIGH and band != PriorityBand.MEDIUM and band != PriorityBand.LOW:
		return false
	_priority_bands[record_id] = band
	return true


func priority_band(record_id: StringName) -> int:
	return int(_priority_bands.get(record_id, PriorityBand.MEDIUM))


func simulate(delta: float) -> Array[Dictionary]:
	return heat.step(graph, delta)


func has_vent() -> bool:
	for record_id: StringName in graph.nodes.keys():
		if damage.is_disabled(record_id):
			continue
		var definition: PartDefinition = catalog.get_definition(graph.nodes[record_id].part_id)
		if definition != null and definition.tags.has("vent"):
			return true
	return false


func stored_heat() -> float:
	return heat.stored_heat(graph)


func vent(effectiveness: float) -> float:
	return heat.vent_dump(graph, effectiveness)


func heat_of(record_id: StringName) -> float:
	return heat.heat_of(record_id)


func heat_state(record_id: StringName) -> StringName:
	return heat.state_of(record_id)


func hottest_heat() -> float:
	return heat.hottest_heat()


func is_heat_shutdown(record_id: StringName) -> bool:
	return heat.state_of(record_id) == HeatRegulator.STATE_SHUTDOWN


var focus_meter: float:
	get:
		return _focus_meter
