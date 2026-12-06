class_name TestFieldRepair
extends RefCounted


static func run(t: TestCase) -> void:
	_work_requires_a_safe_pad(t)
	_repair_consumes_material(t)
	_brace_converts_a_lethal_hit(t)
	_actions_advance_the_threat(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)


static func _work_requires_a_safe_pad(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	t.check(not run.is_at_safe_pad(), "the start of the route should not be a safe pad")
	t.equal(run.field_repair("repair"), ERR_UNAUTHORIZED, "field work away from a safe pad should be refused")
	run.saint_position = run.extraction_position
	t.check(run.is_at_safe_pad(), "the extraction point should be a safe pad")
	run.repair_material = 1
	t.equal(run.field_repair("repair"), OK, "field work at a safe pad should be allowed")


static func _repair_consumes_material(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.extraction_position
	run.repair_material = 0
	run.saint.damage.apply(&"rivet_1", 30.0, &"test")
	t.equal(run.field_repair("repair"), FAILED, "repair without material should fail")
	run.repair_material = 2
	t.equal(run.field_repair("repair"), OK, "repair with material should succeed")
	t.equal(run.saint.damage.integrity_of(&"rivet_1"), 75.0, "repair should restore full integrity")
	t.equal(run.repair_material, 1, "repair should consume one material")
	run.saint.damage.apply(&"capsule_1", 20.0, &"test")
	t.equal(run.field_repair("repair"), OK, "a second repair should work")
	t.equal(run.repair_material, 0, "the second repair should consume the last material")
	run.saint.damage.apply(&"capsule_1", 20.0, &"test")
	t.equal(run.field_repair("repair"), FAILED, "repair without material left should fail")


static func _brace_converts_a_lethal_hit(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.extraction_position
	run.repair_material = 1
	run.saint.damage.apply(&"rivet_1", 30.0, &"test")
	t.equal(run.field_repair("brace"), OK, "bracing at a safe pad should succeed")
	t.check(run.saint.damage.is_braced(&"rivet_1"), "the worst-damaged part should be braced")
	run.saint.damage.apply(&"rivet_1", 999.0, &"test")
	t.check(run.saint.damage.is_disabled(&"rivet_1"), "a braced part should be disabled by a lethal hit")
	t.check(run.saint.graph.nodes.has(&"rivet_1"), "a braced part should stay installed")


static func _actions_advance_the_threat(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.extraction_position
	run.repair_material = 10
	run.saint.damage.apply(&"rivet_1", 30.0, &"test")
	var before: int = run.threats.size()
	t.equal(run.field_repair("repair"), OK, "the first action should work")
	t.equal(run.threats.size(), before, "one action should not yet draw attention")
	run.saint.damage.apply(&"beacon_1", 10.0, &"test")
	t.equal(run.field_repair("repair"), OK, "the second action should work")
	t.check(run.threats.size() > before, "repeated field actions should advance the regional threat")
