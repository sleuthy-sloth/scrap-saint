class_name RouteChunkDefinition
extends Resource

## One authored piece of an expedition route. A route is three slots in order:
## start, objective, extraction. Several chunks may share a slot; the assembler
## picks one per slot from a seeded stream.

@export var id: StringName
@export var route_id: StringName
@export var slot: StringName
## Mobility profile required to traverse this chunk. Empty means any profile.
@export var mobility_requirement: StringName = &""
## Emergency chunks are the authored fallback. They must be traversable by every profile.
@export var emergency: bool = false
## Where the chunk sits in arena space. The run places the Saint, threats and pickups from it.
@export var arena_origin: Vector3 = Vector3.ZERO
@export var threat_ids: Array[StringName] = []
@export var pickup_ids: Array[StringName] = []
@export var hazard_ids: Array[StringName] = []
## A safe pad allows field repair work. Extraction points are safe pads.
@export var safe_pad: bool = false
## A guardian staged at this chunk. Spawned separately from the threats.
@export var guardian_id: StringName = &""
