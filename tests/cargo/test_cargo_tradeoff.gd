class_name TestCargoTradeoff
extends RefCounted


static func run(t: TestCase) -> void:
	_pickup_adds_mass(t)
	_jettison_is_irreversible_and_reports(t)
	_jettison_refuses_after_the_run(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)


static func _pickup_adds_mass(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	t.check(run.cargo_mass() <= 0.0, "an empty hold should carry no mass")
	var plan_before: Dictionary = run.saint.mobility.plan({"direction": Vector3(1.0, 0.0, 0.0), "extra_mass": 0.0})
	run.saint_position = run.pickups[0]["position"]
	t.check(run.pickup(), "salvage in reach should be taken")
	t.check(run.cargo_mass() > 0.0, "carried salvage should add mass")
	var plan_after: Dictionary = run.saint.mobility.plan({"direction": Vector3(1.0, 0.0, 0.0), "extra_mass": run.cargo_mass()})
	t.check(float(plan_after["torque_required"]) > float(plan_before["torque_required"]), "cargo mass should raise torque demand")


static func _jettison_is_irreversible_and_reports(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.pickups[0]["position"]
	run.pickup()
	var held: StringName = run.cargo[0]
	var mass_before: float = run.cargo_mass()
	t.check(run.jettison(held), "jettisoning carried cargo should work")
	t.check(not run.cargo.has(held), "jettisoned cargo should leave the hold")
	t.check(run.cargo_mass() < mass_before, "jettisoned mass should leave the hold")
	t.check(not run.jettison(held), "the same cargo cannot be jettisoned twice")
	t.check("\n".join(run.recent_messages(24)).contains("Jettisoned"), "the alert log should report the loss")


static func _jettison_refuses_after_the_run(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.pickups[0]["position"]
	run.pickup()
	run.saint_position = run.extraction_position
	t.check(run.try_extract(), "extraction at the extraction point should succeed")
	t.check(run.cargo.size() > 0, "cargo should survive extraction")
	t.check(not run.jettison(run.cargo[0]), "jettisoning after the run should refuse")
