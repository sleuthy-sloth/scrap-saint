class_name ThreatDefinition
extends Resource

## Design data for one hostile machine archetype. Stable id, tunable numbers.

@export var id: StringName
@export var display_name: String
@export var integrity: float = 30.0
@export var move_speed: float = 2.0
@export var attack_range: float = 2.0
@export var telegraph_seconds: float = 1.0
@export var attack_damage: float = 10.0
@export var cooldown_seconds: float = 2.0
## Piloted rigs value survival: they retreat when losing and bargain rather than fight on.
@export var retreats: bool = false
## Organisms drawn to a hot Saint speed up as its hottest part heats.
@export var heat_attraction: float = 0.0
## An industrial hazard behaves like an enemy without intent: it holds its ground.
@export var stationary: bool = false
