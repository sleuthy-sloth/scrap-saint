class_name ReachabilityValidator
extends RefCounted

## Checks that a chosen chunk sequence can be traversed by one mobility profile.

const SLOT_ORDER: Array[StringName] = [&"start", &"objective", &"extraction"]


static func can_traverse(chunk: RouteChunkDefinition, profile: StringName) -> bool:
	return chunk.mobility_requirement == &"" or chunk.mobility_requirement == profile


static func check(chunks: Array[RouteChunkDefinition], chunk_ids: Array[StringName], profile: StringName) -> bool:
	if chunk_ids.size() != SLOT_ORDER.size():
		return false
	for index: int in range(chunk_ids.size()):
		var chunk: RouteChunkDefinition = _find(chunks, chunk_ids[index])
		if chunk == null or chunk.slot != SLOT_ORDER[index] or not can_traverse(chunk, profile):
			return false
	return true


static func _find(chunks: Array[RouteChunkDefinition], chunk_id: StringName) -> RouteChunkDefinition:
	for chunk: RouteChunkDefinition in chunks:
		if chunk.id == chunk_id:
			return chunk
	return null
