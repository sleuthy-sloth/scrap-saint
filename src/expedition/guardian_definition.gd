class_name GuardianDefinition
extends Resource

## Design data for one route guardian (§5.5 of the spec). The Tallyman runs three
## authored phases and can be defeated by damage or by presenting a recovered catalog
## plate. Every magnitude lives here.

@export var id: StringName
@export var display_name: String
@export var integrity: float = 180.0
@export var catalog_cooldown: float = 6.0
@export var arm_cooldown: float = 5.0
@export var arm_damage: float = 25.0
@export var drone_cooldown: float = 4.0
@export var drone_damage: float = 8.0
@export var stationary_limit: float = 3.0
