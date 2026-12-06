class_name TestRouteContent
extends RefCounted


static func run(t: TestCase) -> void:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	t.check(not chunks.is_empty(), "route content should load")

	for slot: StringName in [&"start", &"objective", &"extraction"]:
		var normal: int = 0
		var emergency: int = 0
		for chunk: RouteChunkDefinition in chunks:
			if chunk.route_id != &"rail_cut" or chunk.slot != slot:
				continue
			if chunk.emergency:
				emergency += 1
			else:
				normal += 1
		t.check(normal >= 1, "rail_cut should have a normal %s chunk" % slot)
		t.check(emergency >= 1, "rail_cut should have an emergency %s chunk" % slot)

	for chunk: RouteChunkDefinition in chunks:
		for threat_id: StringName in chunk.threat_ids:
			var path: String = "res://content/threats/ash_basin/%s.tres" % threat_id
			t.check(ResourceLoader.exists(path), "chunk %s names a threat with no definition: %s" % [chunk.id, threat_id])

	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(chunks)
	var failures: int = 0
	for seed_value: int in range(1000):
		var plan: ExpeditionPlan = assembler.build(&"rail_cut", seed_value, 0, &"tracked")
		if not plan.reachable or not ReachabilityValidator.check(chunks, plan.chunk_ids, &"tracked"):
			failures += 1
	t.equal(failures, 0, "every seed should give a reachable rail_cut route for the tracked Saint")

	var campaign_plan: ExpeditionPlan = assembler.build(&"rail_cut", 445, 0, &"tracked")
	t.check(not campaign_plan.used_fallback, "the campaign seed should use the normal chunks, not the fallback")
