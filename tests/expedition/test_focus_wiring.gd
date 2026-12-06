class_name TestFocusWiring
extends RefCounted


static func run(t: TestCase) -> void:
	_focus_slows_the_world(t)
	_firing_restores_normal_time(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)


static func _step(run: ExpeditionRun) -> float:
	var before: Vector3 = run.saint_position
	run.tick(0.1, Vector3(1.0, 0.0, 0.0))
	return run.saint_position.distance_to(before)


static func _focus_slows_the_world(t: TestCase) -> void:
	var normal_run: ExpeditionRun = _new_run()
	var normal_step: float = _step(normal_run)
	var focused_run: ExpeditionRun = _new_run()
	focused_run.focus_held = true
	var focused_step: float = _step(focused_run)
	t.equal(focused_run.saint.time_scale(), 0.25, "holding focus should slow the simulation to a quarter")
	t.check(focused_step < normal_step * 0.5, "focus should slow movement")
	focused_run.focus_held = false
	_step(focused_run)
	t.equal(focused_run.saint.time_scale(), 1.0, "releasing focus should restore normal time")


static func _firing_restores_normal_time(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.focus_held = true
	_step(run)
	t.equal(run.saint.time_scale(), 0.25, "focus should be active before firing")
	var shot: Dictionary = run.fire()
	t.check(bool(shot["ok"]), "a clear shot down the route should fire: %s" % shot.get("reason", ""))
	run.tick(0.1, Vector3.ZERO)
	t.equal(run.saint.time_scale(), 1.0, "while a weapon cools, the world should run at normal time")
