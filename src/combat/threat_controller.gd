class_name ThreatController
extends RefCounted

## One hostile machine. It patrols toward the Saint, telegraphs before it strikes, and
## calls the strike off if the Saint leaves range. It reports events and never touches
## the Saint itself; the expedition run applies the damage.

enum State { PATROL, TELEGRAPH, COOLDOWN, DEAD }

const CANCEL_RANGE_FACTOR: float = 1.5

var definition: ThreatDefinition
var world_position: Vector3 = Vector3.ZERO
var integrity: float = 0.0
var state: State = State.PATROL

var _timer: float = 0.0


func _init(definition_ref: ThreatDefinition, start: Vector3) -> void:
	definition = definition_ref
	world_position = start
	integrity = definition.integrity


func is_alive() -> bool:
	return state != State.DEAD


func take_damage(amount: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not is_alive():
		return events
	integrity -= amount
	if integrity > 0.0:
		return events
	state = State.DEAD
	events.append({"type": "destroyed", "threat_id": definition.id})
	return events


func step(delta: float, target: Vector3) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not is_alive():
		return events
	var distance: float = _flat_distance(world_position, target)
	match state:
		State.PATROL:
			if distance <= definition.attack_range:
				state = State.TELEGRAPH
				_timer = definition.telegraph_seconds
				events.append({"type": "telegraph", "threat_id": definition.id})
			else:
				var goal: Vector3 = Vector3(target.x, world_position.y, target.z)
				world_position = world_position.move_toward(goal, definition.move_speed * delta)
		State.TELEGRAPH:
			if distance > definition.attack_range * CANCEL_RANGE_FACTOR:
				state = State.PATROL
				events.append({"type": "cancelled", "threat_id": definition.id})
			else:
				_timer -= delta
				if _timer <= 0.0:
					state = State.COOLDOWN
					_timer = definition.cooldown_seconds
					events.append({"type": "attack", "threat_id": definition.id, "damage": definition.attack_damage})
		State.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				state = State.PATROL
	return events


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
