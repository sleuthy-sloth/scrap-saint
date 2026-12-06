class_name TestExpeditionRun
extends RefCounted


static func run(t: TestCase) -> void:
	_pickup_and_extract(t)
	_fire_then_cool_down(t)
	_losing_both_tracks_ends_the_run(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)


static func _pickup_and_extract(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	t.check(not run.try_extract(), "extraction should fail away from the extraction point")
	t.check(not run.pickup(), "salvage should fail out of reach")

	run.saint_position = run.pickups[0]["position"]
	t.check(run.pickup(), "salvage in reach should be taken")
	t.equal(run.cargo.size(), 1, "one salvage should be carried")
	t.check(not run.pickup(), "taken salvage should not be taken twice")

	run.saint_position = run.extraction_position
	t.check(run.try_extract(), "extraction at the extraction point should succeed")
	t.equal(run.status, ExpeditionRun.Status.EXTRACTED, "a successful extraction should end the run as extracted")


static func _fire_then_cool_down(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	var target: ThreatController = run.threats[0]
	var before: float = target.integrity
	var first: Dictionary = run.fire()
	t.check(first["ok"], "a clear shot down the route should fire: %s" % first["reason"])
	t.check(target.integrity < before, "a hit should damage the threat")
	var second: Dictionary = run.fire()
	t.equal(second["reason"], "cooling down", "a second shot should wait for the cooldown")


static func _losing_both_tracks_ends_the_run(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint.damage.apply(&"left_track", 9999.0, &"test")
	run.saint.damage.apply(&"right_track", 9999.0, &"test")
	run.tick(0.0, Vector3.ZERO)
	t.equal(run.status, ExpeditionRun.Status.DEFEATED, "losing both tracks should end the run as defeated")
	t.check(run.recovered.has(StarterBuild.HEART_ID), "the heart should be recovered after defeat")
