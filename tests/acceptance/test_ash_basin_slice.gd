class_name TestAshBasinSlice
extends RefCounted

## The acceptance spine: the whole Ash Basin loop, asserted end to end. deploy ->
## salvage -> extract on rail_cut; the Tallyman by plate and by damage on crane_forest;
## and a campaign-state round trip that keeps ownership identical.

static func run(t: TestCase) -> void:
	_rail_cut_loop(t)
	_crane_forest_plate_path(t)
	_crane_forest_damage_path(t)
	_state_roundtrip(t)


static func _new_run(route: StringName, campaign_seed: int) -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(route, campaign_seed, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, campaign_seed)


static func _plan_for(route: StringName, campaign_seed: int) -> ExpeditionPlan:
	return ExpeditionAssembler.new(RouteCatalog.load_chunks()).build(route, campaign_seed, 0, &"tracked")


static func _plate_position(run: ExpeditionRun) -> Vector3:
	for item: Dictionary in run.pickups:
		if String(item["salvage_id"]) == "catalog_plate":
			return item["position"]
	return run.extraction_position


static func _arrays_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for index: int in range(a.size()):
		if a[index] != b[index]:
			return false
	return true


static func _rail_cut_loop(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run(&"rail_cut", 445)
	run.saint_position = run.pickups[0]["position"]
	t.check(run.pickup(), "salvage should be taken in reach")
	t.equal(run.cargo.size(), 1, "one salvage should be carried")
	run.saint_position = run.extraction_position
	t.check(run.try_extract(), "extraction should succeed at the extraction point")
	t.equal(run.status, ExpeditionRun.Status.EXTRACTED, "the loop should end extracted")


static func _crane_forest_plate_path(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run(&"crane_forest", 445)
	t.check(run.guardian != null, "crane_forest should stage the Tallyman")
	run.saint_position = _plate_position(run)
	t.check(run.pickup(), "the catalog plate should be salvaged")
	var result: Dictionary = run.present_plate()
	t.check(bool(result["ok"]), "the plate should stand the Tallyman down: %s" % result.get("reason", ""))
	t.check(run.guardian.state == GuardianController.State.STAND_DOWN, "the Tallyman should be stood down")
	var integrity: float = run.guardian.integrity
	for _i: int in range(20):
		run.tick(0.1, Vector3.ZERO)
	t.equal(run.guardian.integrity, integrity, "a stood-down Tallyman should not accrue damage or act")
	run.saint_position = run.extraction_position
	t.check(run.try_extract(), "extraction should succeed after the stand-down")
	t.equal(run.status, ExpeditionRun.Status.EXTRACTED, "the plate path should end extracted")


static func _crane_forest_damage_path(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run(&"crane_forest", 445)
	run.saint_position = run.guardian.world_position + Vector3(-10.0, 0.0, 0.0)
	var destroyed: bool = false
	for _i: int in range(200):
		if not run.guardian.is_active():
			destroyed = true
			break
		run.fire()
		run.tick(0.5, Vector3.ZERO)
	t.check(destroyed, "sustained fire should destroy the Tallyman")
	t.equal(run.status, ExpeditionRun.Status.ACTIVE, "destroying the guardian should not end the run")
	run.saint_position = run.extraction_position
	t.check(run.try_extract(), "extraction should succeed after the destruction")


static func _state_roundtrip(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run(&"rail_cut", 445)
	run.saint_position = run.pickups[0]["position"]
	run.pickup()
	var state: Dictionary = {
		"cargo": Array(run.cargo),
		"graph": run.saint.graph.snapshot(),
	}
	var restored_graph: AssemblyGraph = AssemblyGraph.from_snapshot(state["graph"])
	var rebuilt: ExpeditionRun = ExpeditionRun.new(restored_graph, StarterBuild.catalog(), RouteCatalog.load_chunks(), _plan_for(&"rail_cut", 445).chunk_ids, 445)
	t.equal(rebuilt.saint.graph.nodes.keys().size(), run.saint.graph.nodes.keys().size(), "the restored build should keep every part")
	for record_id: StringName in run.saint.graph.nodes.keys():
		t.check(rebuilt.saint.graph.nodes.has(record_id), "the restored build should keep %s" % record_id)
		t.equal(String(rebuilt.saint.graph.nodes[record_id].part_id), String(run.saint.graph.nodes[record_id].part_id), "the restored %s should be the same part" % record_id)
	t.check(_arrays_equal(state["cargo"], Array(run.cargo)), "the restored campaign should own the same cargo")
