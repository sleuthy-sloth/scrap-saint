class_name PartDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var family: StringName
@export var mass: float
@export var integrity: float
@export var attachment_faces: Array[AttachmentFace]
@export var power_generation: float
@export var power_draw: float
@export var heat_capacity: float
@export var heat_generation: float
@export var tags: PackedStringArray
@export var collision_size: Vector3 = Vector3.ZERO
@export var mobility_capacity: float = 0.0
@export var required_role: StringName = &""

@export var armor: float = 0.0
@export var volatile: bool = false

enum DestructionMode { DISABLED, DETACH, EXPLODE }
@export var destruction_mode: DestructionMode = DestructionMode.DETACH

# Weapon fields. A part with weapon_range > 0 is a weapon. It fires along its local +X axis.
@export var weapon_range: float = 0.0
@export var weapon_arc_degrees: float = 0.0
@export var weapon_damage: float = 0.0
@export var weapon_recoil: float = 0.0
@export var weapon_cooldown: float = 0.0
@export var weapon_heat_per_shot: float = 0.0
