class_name GuardianController
extends RefCounted

## The route guardian. Three authored phases: the catalog beam marks an outer part, the
## retrieval arms seize the marked part, and the audit drones punish a Saint that stands
## still. It can be destroyed by damage or stood down by presenting a recovered catalog
## plate. It reports events and never touches the Saint itself; the run applies effects.

enum Phase { CATALOG, ARMS, DRONES }
enum State { ACTIVE, STAND_DOWN, DESTROYED }

const CATALOG_PHASE_FRACTION: float = 0.66
const ARMS_PHASE_FRACTION: float = 0.33
const DRONE_WATCH_INTERVAL: float = 1.0
const WARN_FRACTION: float = 0.5
const CALM_FRACTION: float = 0.25

var definition: GuardianDefinition
var world_position: Vector3 = Vector3.ZERO
var integrity: float = 0.0
var state: State = State.ACTIVE
var phase: Phase = Phase.CATALOG

var _timer: float = 0.0
var _warned: bool = false


func _init(definition_ref: GuardianDefinition, start: Vector3) -> void:
	definition = definition_ref
	world_position = start
	integrity = definition.integrity


func is_active() -> bool:
	return state == State.ACTIVE


func take_damage(amount: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.ACTIVE:
		return events
	integrity = maxf(0.0, integrity - amount)
	if integrity > 0.0:
		return events
	state = State.DESTROYED
	events.append({"type": "destroyed"})
	return events


func stand_down() -> bool:
	if state != State.ACTIVE:
		return false
	state = State.STAND_DOWN
	return true


func step(delta: float, stationary_for: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.ACTIVE:
		return events
	var new_phase: Phase = _phase_for_integrity()
	if new_phase != phase:
		phase = new_phase
		events.append({"type": "phase", "phase": phase})
	_timer -= delta
	if _timer > 0.0:
		return events
	match phase:
		Phase.CATALOG:
			_timer = definition.catalog_cooldown
			events.append({"type": "mark"})
		Phase.ARMS:
			_timer = definition.arm_cooldown
			events.append({"type": "strike", "damage": definition.arm_damage, "marked": true})
		Phase.DRONES:
			if stationary_for >= definition.stationary_limit:
				_timer = definition.drone_cooldown
				_warned = false
				events.append({"type": "strike", "damage": definition.drone_damage, "marked": false})
			elif stationary_for >= definition.stationary_limit * WARN_FRACTION:
				_timer = DRONE_WATCH_INTERVAL
				if not _warned:
					_warned = true
					events.append({"type": "warn"})
			else:
				_timer = DRONE_WATCH_INTERVAL
				_warned = stationary_for >= definition.stationary_limit * CALM_FRACTION
	return events


func _phase_for_integrity() -> Phase:
	var fraction: float = integrity / maxf(0.01, definition.integrity)
	if fraction > CATALOG_PHASE_FRACTION:
		return Phase.CATALOG
	if fraction > ARMS_PHASE_FRACTION:
		return Phase.ARMS
	return Phase.DRONES
