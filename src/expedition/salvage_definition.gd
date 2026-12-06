class_name SalvageDefinition
extends Resource

## Design data for one kind of carried salvage (spec §6.1). Mass is the tradeoff: cargo
## competes with mobility and heat, and can be jettisoned but not recovered.

@export var id: StringName
@export var display_name: String
@export var mass: float = 1.0
## Repair material carried instead of plain mass; consumed by field work at safe pads.
@export var repair_material: int = 0
