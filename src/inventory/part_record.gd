class_name PartRecord
extends Resource

# Ownership invariant: a record_id exists at most once across inventory
# and installed locations. This record is the canonical owner of its
# record_id until the part is installed (which transfers ownership to an
# AssemblyNode) or destroyed.

@export var record_id: StringName
@export var part_id: StringName
@export var condition: StringName
@export var story_flag: bool
