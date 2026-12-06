class_name TestEnvironmentalDamage
extends RefCounted


static func run(t: TestCase) -> void:
	_the_flare_heats_and_hurts(t)
	_leaving_the_zone_lets_the_saint_cool(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	var run: ExpeditionRun = ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)
	for threat: ThreatController in run.threats:
		threat.take_damage(9999.0)
	return run


static func _heat_damage_seen(run: ExpeditionRun) -> bool:
	for event: Dictionary in run.saint.damage.events():
		if String(event["source"]) == "heat" and String(event["outcome"]) != "absorbed":
			return true
	return false


static func _the_flare_heats_and_hurts(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.extraction_position + Vector3(6.0, 0.0, 0.0)
	var hurt: bool = false
	var guard: int = 0
	while guard < 250 and not hurt:
		run.tick(0.1, Vector3.ZERO)
		if _heat_damage_seen(run):
			hurt = true
		guard += 1
	t.check(hurt, "standing in the flare should heat parts until they take heat-sourced damage")
	t.check("\n".join(run.recent_messages(24)).contains("enters"), "entering a hazard zone should be reported")


static func _leaving_the_zone_lets_the_saint_cool(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	run.saint_position = run.extraction_position + Vector3(6.0, 0.0, 0.0)
	var guard: int = 0
	while guard < 250 and run.saint.heat_state(&"rivet_1") != HeatRegulator.STATE_OVERHEATING:
		run.tick(0.1, Vector3.ZERO)
		guard += 1
	t.check(guard < 250, "the flare should push a part into overheating")
	run.saint_position = run.extraction_position
	guard = 0
	while guard < 800 and run.saint.heat_state(&"rivet_1") != HeatRegulator.STATE_NOMINAL:
		run.tick(0.1, Vector3.ZERO)
		guard += 1
	t.check(run.saint.heat_state(&"rivet_1") == HeatRegulator.STATE_NOMINAL, "away from the flare the part should cool back to nominal")
	var settled: float = run.saint.damage.integrity_of(&"rivet_1")
	for _i: int in range(20):
		run.tick(0.1, Vector3.ZERO)
	t.equal(run.saint.damage.integrity_of(&"rivet_1"), settled, "once cooled, condition damage should stop")
