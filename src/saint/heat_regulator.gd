class_name HeatRegulator
extends RefCounted

## Steps the heat network and turns temperature into consequences (spec §4.5): output
## degrades past the efficiency threshold, condition damage accrues while overheating,
## parts shut down past the shutdown threshold, and a burning part takes heavy damage
## until it is destroyed. Ambient cooling lets a machine recover. Every threshold lives
## here so balance stays data.

const AMBIENT_COOLING_PER_SECOND: float = 0.5
const EFFICIENCY_TEMPERATURE: float = 40.0
const DEGRADED_OUTPUT: float = 0.5
const DAMAGE_TEMPERATURE: float = 60.0
const CONDITION_DAMAGE_PER_SECOND: float = 3.0
const DAMAGE_STEP: float = 5.0
const SHUTDOWN_TEMPERATURE: float = 80.0
const FIRE_TEMPERATURE: float = 95.0
const FIRE_DAMAGE_PER_SECOND: float = 10.0
const EXIT_HYSTERESIS: float = 5.0
const VENT_PORTION: float = 0.6

const STATE_NOMINAL: StringName = &"nominal"
const STATE_DEGRADED: StringName = &"degraded"
const STATE_OVERHEATING: StringName = &"overheating"
const STATE_SHUTDOWN: StringName = &"shutdown"
const STATE_FIRE: StringName = &"fire"

var _catalog: PartCatalog
var _damage: DamageResolver
var _solver: HeatSolver
var _temperatures: Dictionary[StringName, float] = {}
var _states: Dictionary[StringName, StringName] = {}
var _pending_damage: Dictionary[StringName, float] = {}
var _events: Array[Dictionary] = []


func _init(catalog_ref: PartCatalog, damage_ref: DamageResolver) -> void:
	_catalog = catalog_ref
	_damage = damage_ref
	_solver = HeatSolver.new(catalog_ref)


func step(graph: AssemblyGraph, delta: float) -> Array[Dictionary]:
	_temperatures = _solver.step(graph, _temperatures, delta)
	for record_id: StringName in _temperatures.keys():
		_temperatures[record_id] = maxf(0.0, _temperatures[record_id] - AMBIENT_COOLING_PER_SECOND * delta)
	_evaluate(graph, delta)
	_prune(graph)
	var out: Array[Dictionary] = _events
	_events = []
	return out


func add_heat(record_id: StringName, degrees: float) -> void:
	_temperatures[record_id] = maxf(0.0, float(_temperatures.get(record_id, 0.0)) + degrees)


func heat_of(record_id: StringName) -> float:
	return float(_temperatures.get(record_id, 0.0))


func state_of(record_id: StringName) -> StringName:
	return _states.get(record_id, STATE_NOMINAL)


func hottest_heat() -> float:
	var hottest: float = 0.0
	for record_id: StringName in _temperatures.keys():
		hottest = maxf(hottest, _temperatures[record_id])
	return hottest


func shutdown_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for record_id: StringName in _states.keys():
		if _states[record_id] == STATE_SHUTDOWN:
			result.append(record_id)
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func efficiency_map() -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	for record_id: StringName in _temperatures.keys():
		result[record_id] = DEGRADED_OUTPUT if _temperatures[record_id] >= EFFICIENCY_TEMPERATURE else 1.0
	return result


func stored_heat(graph: AssemblyGraph) -> float:
	var total: float = 0.0
	for record_id: StringName in graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(graph.nodes[record_id].part_id)
		if definition == null:
			continue
		total += float(_temperatures.get(record_id, 0.0)) * definition.heat_capacity
	return total


func vent_dump(graph: AssemblyGraph, effectiveness: float) -> float:
	var portion: float = clampf(VENT_PORTION * effectiveness, 0.0, 1.0)
	var dumped: float = stored_heat(graph) * portion
	for record_id: StringName in _temperatures.keys():
		_temperatures[record_id] *= 1.0 - portion
	return dumped


func _evaluate(graph: AssemblyGraph, delta: float) -> void:
	for record_id: StringName in graph.nodes.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null:
			continue
		var temperature: float = float(_temperatures.get(record_id, 0.0))
		var previous: StringName = _states.get(record_id, STATE_NOMINAL)
		var next: StringName = _state_for(temperature)
		# A part only cools out of a hot state once it is genuinely cold again.
		if previous != STATE_NOMINAL and next == STATE_NOMINAL and temperature > EFFICIENCY_TEMPERATURE - EXIT_HYSTERESIS:
			next = STATE_DEGRADED
		if next != previous:
			_states[record_id] = next
			_events.append({
				"record_id": record_id,
				"part_id": node.part_id,
				"previous": previous,
				"state": next,
			})
		var rate: float = 0.0
		if next == STATE_OVERHEATING:
			rate = CONDITION_DAMAGE_PER_SECOND
		elif next == STATE_FIRE:
			rate = FIRE_DAMAGE_PER_SECOND
		if rate > 0.0:
			_pending_damage[record_id] = float(_pending_damage.get(record_id, 0.0)) + rate * delta
			if _pending_damage[record_id] >= DAMAGE_STEP:
				_damage.apply(record_id, _pending_damage[record_id], &"heat", false)
				_pending_damage[record_id] = 0.0


func _state_for(temperature: float) -> StringName:
	if temperature >= FIRE_TEMPERATURE:
		return STATE_FIRE
	if temperature >= SHUTDOWN_TEMPERATURE:
		return STATE_SHUTDOWN
	if temperature >= DAMAGE_TEMPERATURE:
		return STATE_OVERHEATING
	if temperature >= EFFICIENCY_TEMPERATURE:
		return STATE_DEGRADED
	return STATE_NOMINAL


func _prune(graph: AssemblyGraph) -> void:
	for record_id: StringName in _temperatures.keys():
		if not graph.nodes.has(record_id):
			_temperatures.erase(record_id)
			_states.erase(record_id)
			_pending_damage.erase(record_id)
