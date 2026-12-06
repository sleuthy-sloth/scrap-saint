class_name TestVenting
extends RefCounted

const VENT_PATH: String = "res://content/parts/ash_basin/emergency_vent.tres"


static func run(t: TestCase) -> void:
	_vent_requires_an_installed_part(t)
	_vent_dumps_heat_and_exposes_the_saint(t)
	_venting_twice_is_not_free(t)
	_exposure_hastens_threats(t)
	_exposure_ends_and_forgives(t)


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)


static func _vent_run() -> ExpeditionRun:
	var catalog: PartCatalog = StarterBuild.catalog()
	catalog.register(load(VENT_PATH))
	var graph: AssemblyGraph = StarterBuild.graph()
	graph.add_part(&"vent_1", &"emergency_vent", Transform3D(Basis(), Vector3(4.0, 1.0, 0.0)))
	graph.connect_parts(&"capsule_1", "top", &"vent_1", "bottom")
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(graph, catalog, chunks, plan.chunk_ids, 445)


static func _vent_requires_an_installed_part(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	var result: Dictionary = run.vent()
	t.check(not bool(result["ok"]), "a Saint without a vent should not vent")
	t.equal(String(result["reason"]), "no vent installed", "the refusal should say why")


static func _vent_dumps_heat_and_exposes_the_saint(t: TestCase) -> void:
	var run: ExpeditionRun = _vent_run()
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	var before: float = run.saint.heat_of(&"rivet_1")
	var result: Dictionary = run.vent()
	t.check(bool(result["ok"]), "a Saint with a vent and stored heat should vent: %s" % result.get("reason", ""))
	t.check(run.saint.heat_of(&"rivet_1") < before * 0.5, "a vent should dump most of the stored heat")
	t.check(run.is_exposed(), "venting should expose the Saint")
	t.check("\n".join(run.recent_messages(24)).contains("vents"), "the alert log should report the vent")


static func _venting_twice_is_not_free(t: TestCase) -> void:
	var run: ExpeditionRun = _vent_run()
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	var first: Dictionary = run.vent()
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	var second: Dictionary = run.vent()
	t.check(bool(second["ok"]), "a second vent should still work")
	t.check(float(second["dumped"]) < float(first["dumped"]), "a second vent while already exposed should dump less")


static func _exposure_hastens_threats(t: TestCase) -> void:
	var run: ExpeditionRun = _vent_run()
	var threat: ThreatController = run.threats[0]
	var start_distance: float = threat.world_position.distance_to(run.saint_position)
	run.tick(0.5, Vector3.ZERO)
	var normal_gain: float = start_distance - threat.world_position.distance_to(run.saint_position)
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	run.vent()
	t.check(run.is_exposed(), "the Saint should be exposed after venting")
	var mid_distance: float = threat.world_position.distance_to(run.saint_position)
	run.tick(0.5, Vector3.ZERO)
	var exposed_gain: float = mid_distance - threat.world_position.distance_to(run.saint_position)
	t.check(exposed_gain > normal_gain * 1.2, "an exposed Saint should be approached faster")


static func _exposure_ends_and_forgives(t: TestCase) -> void:
	var run: ExpeditionRun = _vent_run()
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	run.vent()
	t.check(run.is_exposed(), "the Saint should start exposed")
	for _i: int in range(70):
		run.tick(0.1, Vector3.ZERO)
	t.check(not run.is_exposed(), "exposure should wear off")
	run.saint.heat.add_heat(&"rivet_1", 60.0)
	var third: Dictionary = run.vent()
	t.check(float(third["dumped"]) > 0.0, "a vent after exposure should be effective again")
