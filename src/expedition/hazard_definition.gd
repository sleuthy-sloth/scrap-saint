class_name HazardDefinition
extends Resource

## Design data for one environmental hazard zone (spec §5.3). A zone heats every part
## of the Saint inside its radius; the damage itself flows through the heat consequences
## and the damage resolver, so there is no special-cased hazard damage path.

@export var id: StringName
@export var display_name: String
@export var heat_per_second: float = 5.0
@export var radius: float = 3.0
@export var local_offset: Vector3 = Vector3.ZERO
