class_name TestExpeditionAssembly
extends RefCounted


static func run(t: TestCase) -> void:
	_same_seed_same_plan(t)
	_visits_vary(t)
	_sweep_reachable(t)
	_emergency_only_as_fallback(t)
	_fallback_when_profile_blocked(t)
	_unknown_route_unreachable(t)


static func _chunks() -> Array[RouteChunkDefinition]:
	var result: Array[RouteChunkDefinition] = []
	result.append(_chunk(&"start_open", &"rail_cut", &"start", &"", false))
	result.append(_chunk(&"start_tracked", &"rail_cut", &"start", &"tracked", false))
	result.append(_chunk(&"start_emergency", &"rail_cut", &"start", &"", true))
	result.append(_chunk(&"objective_open", &"rail_cut", &"objective", &"", false))
	result.append(_chunk(&"objective_legged", &"rail_cut", &"objective", &"legged", false))
	result.append(_chunk(&"objective_emergency", &"rail_cut", &"objective", &"", true))
	result.append(_chunk(&"extraction_open", &"rail_cut", &"extraction", &"", false))
	result.append(_chunk(&"extraction_tracked", &"rail_cut", &"extraction", &"tracked", false))
	result.append(_chunk(&"extraction_emergency", &"rail_cut", &"extraction", &"", true))
	return result


static func _chunk(id: StringName, route_id: StringName, slot: StringName, requirement: StringName, emergency: bool) -> RouteChunkDefinition:
	var chunk: RouteChunkDefinition = RouteChunkDefinition.new()
	chunk.id = id
	chunk.route_id = route_id
	chunk.slot = slot
	chunk.mobility_requirement = requirement
	chunk.emergency = emergency
	return chunk


static func _is_emergency(chunks: Array[RouteChunkDefinition], chunk_id: StringName) -> bool:
	for chunk: RouteChunkDefinition in chunks:
		if chunk.id == chunk_id:
			return chunk.emergency
	return false


static func _same_seed_same_plan(t: TestCase) -> void:
	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(_chunks())
	var a: ExpeditionPlan = assembler.build(&"rail_cut", 445, 0, &"tracked")
	var b: ExpeditionPlan = assembler.build(&"rail_cut", 445, 0, &"tracked")
	t.equal(a.chunk_ids, b.chunk_ids, "same seed, route and visit should give the same chunks")


static func _visits_vary(t: TestCase) -> void:
	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(_chunks())
	var seen: Dictionary[String, bool] = {}
	for visit: int in range(30):
		var plan: ExpeditionPlan = assembler.build(&"rail_cut", 445, visit, &"tracked")
		seen[str(plan.chunk_ids)] = true
	t.check(seen.size() > 1, "different visits should produce more than one route layout")


static func _sweep_reachable(t: TestCase) -> void:
	var chunks: Array[RouteChunkDefinition] = _chunks()
	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(chunks)
	for profile: StringName in [&"legged", &"tracked"]:
		var failures: int = 0
		for seed_value: int in range(1000):
			var plan: ExpeditionPlan = assembler.build(&"rail_cut", seed_value, 0, profile)
			if not plan.reachable or not ReachabilityValidator.check(chunks, plan.chunk_ids, profile):
				failures += 1
		t.equal(failures, 0, "1000 seeds should all be reachable for %s" % profile)


static func _emergency_only_as_fallback(t: TestCase) -> void:
	var chunks: Array[RouteChunkDefinition] = _chunks()
	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(chunks)
	var leaked: int = 0
	for seed_value: int in range(1000):
		var plan: ExpeditionPlan = assembler.build(&"rail_cut", seed_value, 0, &"tracked")
		if plan.used_fallback:
			continue
		for chunk_id: StringName in plan.chunk_ids:
			if _is_emergency(chunks, chunk_id):
				leaked += 1
	t.equal(leaked, 0, "emergency chunks should appear only when the fallback is used")


static func _fallback_when_profile_blocked(t: TestCase) -> void:
	# The only non-emergency start chunk needs &"tracked", so a &"walker" profile
	# cannot traverse any normal attempt and must use the emergency sequence.
	var chunks: Array[RouteChunkDefinition] = []
	chunks.append(_chunk(&"start_tracked", &"crane", &"start", &"tracked", false))
	chunks.append(_chunk(&"start_emergency", &"crane", &"start", &"", true))
	chunks.append(_chunk(&"objective_open", &"crane", &"objective", &"", false))
	chunks.append(_chunk(&"objective_emergency", &"crane", &"objective", &"", true))
	chunks.append(_chunk(&"extraction_open", &"crane", &"extraction", &"", false))
	chunks.append(_chunk(&"extraction_emergency", &"crane", &"extraction", &"", true))
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"crane", 7, 0, &"walker")
	t.check(plan.used_fallback, "blocked profile should use the emergency fallback")
	t.check(plan.reachable, "emergency fallback should be reachable")
	t.equal(plan.chunk_ids, [&"start_emergency", &"objective_emergency", &"extraction_emergency"], "fallback should be the emergency sequence")


static func _unknown_route_unreachable(t: TestCase) -> void:
	var plan: ExpeditionPlan = ExpeditionAssembler.new(_chunks()).build(&"nowhere", 1, 0, &"tracked")
	t.check(not plan.reachable, "a route with no chunks should not be reachable")
	t.check(plan.chunk_ids.is_empty(), "a route with no chunks should produce no chunks")
