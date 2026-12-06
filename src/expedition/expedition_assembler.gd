class_name ExpeditionAssembler
extends RefCounted

## Assembles a route's start, objective and extraction chunks from a seeded stream.
## Each attempt uses its own named seed, so the same campaign, route and visit always
## produce the same plan. Bounded retries fall back to the authored emergency chunks.

const MAX_ATTEMPTS: int = 4

var _chunks: Array[RouteChunkDefinition] = []


func _init(chunks: Array[RouteChunkDefinition]) -> void:
	_chunks = chunks


func build(route_id: StringName, campaign_seed: int, visit: int, profile: StringName) -> ExpeditionPlan:
	var plan: ExpeditionPlan = ExpeditionPlan.new()
	plan.route_id = route_id

	for attempt: int in range(MAX_ATTEMPTS):
		var picked: Array[StringName] = _try_pick(route_id, campaign_seed, visit, attempt)
		if picked.is_empty():
			continue
		if ReachabilityValidator.check(_chunks, picked, profile):
			plan.chunk_ids = picked
			plan.reachable = true
			return plan

	plan.used_fallback = true
	plan.chunk_ids = _emergency_sequence(route_id, profile)
	plan.reachable = not plan.chunk_ids.is_empty()
	return plan


func _try_pick(route_id: StringName, campaign_seed: int, visit: int, attempt: int) -> Array[StringName]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _stream_seed(route_id, campaign_seed, visit, attempt)
	var picked: Array[StringName] = []
	for slot: StringName in ReachabilityValidator.SLOT_ORDER:
		var candidates: Array[RouteChunkDefinition] = _candidates(route_id, slot, false)
		if candidates.is_empty():
			return []
		picked.append(candidates[rng.randi_range(0, candidates.size() - 1)].id)
	return picked


func _emergency_sequence(route_id: StringName, profile: StringName) -> Array[StringName]:
	var sequence: Array[StringName] = []
	for slot: StringName in ReachabilityValidator.SLOT_ORDER:
		var found: RouteChunkDefinition = null
		for chunk: RouteChunkDefinition in _candidates(route_id, slot, true):
			if chunk.emergency and ReachabilityValidator.can_traverse(chunk, profile):
				found = chunk
				break
		if found == null:
			return []
		sequence.append(found.id)
	return sequence


## Emergency chunks are only ever used as the fallback, never in a normal pick.
func _candidates(route_id: StringName, slot: StringName, emergency: bool) -> Array[RouteChunkDefinition]:
	var result: Array[RouteChunkDefinition] = []
	for chunk: RouteChunkDefinition in _chunks:
		if chunk.route_id == route_id and chunk.slot == slot and chunk.emergency == emergency:
			result.append(chunk)
	return result


static func _stream_seed(route_id: StringName, campaign_seed: int, visit: int, attempt: int) -> int:
	return ("route|%s|%d|%d|%d" % [route_id, campaign_seed, visit, attempt]).hash()
