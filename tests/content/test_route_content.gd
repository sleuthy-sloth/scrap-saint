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

	for slot: StringName in [&"start", &"objective", &"extraction"]:
		var crane_normal: int = 0
		var crane_emergency: int = 0
		for chunk: RouteChunkDefinition in chunks:
			if chunk.route_id != &"crane_forest" or chunk.slot != slot:
				continue
			if chunk.emergency:
				crane_emergency += 1
			else:
				crane_normal += 1
		t.check(crane_normal >= 1, "crane_forest should have a normal %s chunk" % slot)
		t.check(crane_emergency >= 1, "crane_forest should have an emergency %s chunk" % slot)

	for chunk: RouteChunkDefinition in chunks:
		if chunk.guardian_id != &"":
			var guardian_path: String = "res://content/guardians/ash_basin/%s.tres" % chunk.guardian_id
			t.check(ResourceLoader.exists(guardian_path), "chunk %s names a guardian with no definition" % chunk.id)

	for chunk: RouteChunkDefinition in chunks:
		for threat_id: StringName in chunk.threat_ids:
			var path: String = "res://content/threats/ash_basin/%s.tres" % threat_id
			t.check(ResourceLoader.exists(path), "chunk %s names a threat with no definition: %s" % [chunk.id, threat_id])
		for hazard_id: StringName in chunk.hazard_ids:
			var hazard_path: String = "res://content/hazards/ash_basin/%s.tres" % hazard_id
			t.check(ResourceLoader.exists(hazard_path), "chunk %s names a hazard with no definition: %s" % [chunk.id, hazard_id])
		for pickup_id: StringName in chunk.pickup_ids:
			var salvage_path: String = "res://content/salvage/ash_basin/%s.tres" % pickup_id
			t.check(ResourceLoader.exists(salvage_path), "chunk %s names a pickup with no salvage definition: %s" % [chunk.id, pickup_id])

	var assembler: ExpeditionAssembler = ExpeditionAssembler.new(chunks)
	var failures: int = 0
	for seed_value: int in range(1000):
		var plan: ExpeditionPlan = assembler.build(&"rail_cut", seed_value, 0, &"tracked")
		if not plan.reachable or not ReachabilityValidator.check(chunks, plan.chunk_ids, &"tracked"):
			failures += 1
	t.equal(failures, 0, "every seed should give a reachable rail_cut route for the tracked Saint")

	var campaign_plan: ExpeditionPlan = assembler.build(&"rail_cut", 445, 0, &"tracked")
	t.check(not campaign_plan.used_fallback, "the campaign seed should use the normal chunks, not the fallback")

	var crane_failures: int = 0
	for seed_value: int in range(1000):
		var crane_plan: ExpeditionPlan = assembler.build(&"crane_forest", seed_value, 0, &"tracked")
		if not crane_plan.reachable or not ReachabilityValidator.check(chunks, crane_plan.chunk_ids, &"tracked"):
			crane_failures += 1
	t.equal(crane_failures, 0, "every seed should give a reachable crane_forest route for the tracked Saint")

	var legged_plan: ExpeditionPlan = assembler.build(&"crane_forest", 445, 0, &"legged")
	t.check(legged_plan.used_fallback, "a legged Saint should fall back to the emergency chunks on the tracked-only route")
	t.check(legged_plan.reachable, "the emergency fallback should be reachable for the legged Saint")
