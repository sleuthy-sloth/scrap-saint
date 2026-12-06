class_name TestRecoilStumble
extends RefCounted


static func run(t: TestCase) -> void:
	_threshold_is_monotonic_in_margin(t)
	_poor_balance_stumbles_first(t)
	_disturbance_decays(t)
	_stumble_blocks_then_releases_movement(t)
	_firing_applies_recoil(t)


static func _mobility(part_id: StringName, mass: float) -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = part_id
	definition.display_name = String(part_id)
	definition.mass = mass
	definition.mobility_capacity = 25.0
	definition.collision_size = Vector3(2.0, 2.0, 2.0)
	return definition


static func _block(part_id: StringName, mass: float) -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = part_id
	definition.display_name = String(part_id)
	definition.mass = mass
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _stable() -> StabilityController:
	var catalog: PartCatalog = PartCatalog.new()
	for part_id: StringName in [&"leg_a", &"leg_b", &"leg_c", &"leg_d"]:
		catalog.register(_mobility(part_id, 10.0))
	catalog.register(_block(&"ballast", 40.0))
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"leg_a", &"leg_a", Transform3D(Basis(), Vector3(3.0, 0.0, 3.0)))
	graph.add_part(&"leg_b", &"leg_b", Transform3D(Basis(), Vector3(-3.0, 0.0, 3.0)))
	graph.add_part(&"leg_c", &"leg_c", Transform3D(Basis(), Vector3(3.0, 0.0, -3.0)))
	graph.add_part(&"leg_d", &"leg_d", Transform3D(Basis(), Vector3(-3.0, 0.0, -3.0)))
	graph.add_part(&"ballast", &"ballast", Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)))
	return StabilityController.new(graph, catalog)


static func _unbalanced() -> StabilityController:
	var catalog: PartCatalog = PartCatalog.new()
	for part_id: StringName in [&"leg_a", &"leg_b", &"leg_c", &"leg_d"]:
		catalog.register(_mobility(part_id, 10.0))
	catalog.register(_block(&"ballast", 60.0))
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"leg_a", &"leg_a", Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)))
	graph.add_part(&"leg_b", &"leg_b", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	graph.add_part(&"leg_c", &"leg_c", Transform3D(Basis(), Vector3(0.0, 0.0, 2.0)))
	graph.add_part(&"leg_d", &"leg_d", Transform3D(Basis(), Vector3(2.0, 0.0, 2.0)))
	graph.add_part(&"ballast", &"ballast", Transform3D(Basis(), Vector3(10.0, 0.0, 0.0)))
	return StabilityController.new(graph, catalog)


static func _threshold_is_monotonic_in_margin(t: TestCase) -> void:
	var stable: StabilityController = _stable()
	var unbalanced: StabilityController = _unbalanced()
	t.check(stable.support_margin() > unbalanced.support_margin(), "the balanced build should have a larger support margin")
	t.check(stable.stumble_threshold() > unbalanced.stumble_threshold(), "a larger margin should raise the stumble threshold")
	t.check(stable.stumble_threshold() > 0.0 and unbalanced.stumble_threshold() > 0.0, "even a poor margin should leave a threshold")


static func _poor_balance_stumbles_first(t: TestCase) -> void:
	var stable: StabilityController = _stable()
	var unbalanced: StabilityController = _unbalanced()
	var iterations: int = 0
	while iterations < 8:
		stable.apply_impulse(Vector3(0.6, 0.0, 0.0))
		unbalanced.apply_impulse(Vector3(0.6, 0.0, 0.0))
		stable.tick(0.1, Vector3.ZERO)
		unbalanced.tick(0.1, Vector3.ZERO)
		iterations += 1
		if unbalanced.is_stumbling():
			break
	t.check(unbalanced.is_stumbling(), "the unbalanced build should stumble within eight small impulses")
	t.check(not stable.is_stumbling(), "the balanced build should hold its footing through the same impulses")
	var guard: int = 0
	while not stable.is_stumbling() and guard < 200:
		stable.apply_impulse(Vector3(0.6, 0.0, 0.0))
		stable.tick(0.1, Vector3.ZERO)
		guard += 1
	t.check(stable.is_stumbling(), "enough disturbance should eventually stumble even the balanced build")


static func _disturbance_decays(t: TestCase) -> void:
	var stable: StabilityController = _stable()
	stable.apply_impulse(Vector3(0.5, 0.0, 0.0))
	t.check(stable.disturbance() > 0.0, "an impulse should raise the disturbance")
	var after_impulse: float = stable.disturbance()
	stable.tick(1.0, Vector3.ZERO)
	t.check(stable.disturbance() < after_impulse, "the disturbance should decay when nothing disturbs the Saint")
	t.check(stable.disturbance() >= 0.0, "the disturbance should never go negative")


static func _stumble_blocks_then_releases_movement(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	var guard: int = 0
	while not run.stability.is_stumbling() and guard < 400:
		run.stability.apply_impulse(Vector3(5.0, 0.0, 0.0))
		run.stability.tick(0.05, Vector3.ZERO)
		guard += 1
	t.check(run.stability.is_stumbling(), "a heavy enough disturbance should stumble the Saint")
	var before: Vector3 = run.saint_position
	run.tick(0.1, Vector3(1.0, 0.0, 0.0))
	t.check(run.saint_position.distance_to(before) < 0.0001, "a stumbling Saint should not move")
	t.check("\n".join(run.recent_messages(24)).contains("stumbles"), "the alert log should report the stumble")
	var released: int = 0
	while run.stability.is_stumbling() and released < 40:
		run.tick(0.1, Vector3(1.0, 0.0, 0.0))
		released += 1
	t.check(not run.stability.is_stumbling(), "the stumble should wear off")
	var resumed: Vector3 = run.saint_position
	run.tick(0.1, Vector3(1.0, 0.0, 0.0))
	t.check(run.saint_position.distance_to(resumed) > 0.0, "movement should resume once the stumble clears")


static func _firing_applies_recoil(t: TestCase) -> void:
	var run: ExpeditionRun = _new_run()
	var before: float = run.stability.disturbance()
	var shot: Dictionary = run.fire()
	t.check(bool(shot["ok"]), "a clear shot down the route should fire: %s" % shot["reason"])
	t.check(run.stability.disturbance() > before, "firing should apply the weapon's recoil to the Saint")


static func _new_run() -> ExpeditionRun:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"rail_cut", 445, 0, &"tracked")
	return ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)
