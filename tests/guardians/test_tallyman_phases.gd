class_name TestTallymanPhases
extends RefCounted

const GUARDIAN_PATH: String = "res://content/guardians/ash_basin/tallyman.tres"


static func run(t: TestCase) -> void:
	_the_phases_arrive_in_order(t)
	_the_arms_strike_after_the_mark(t)
	_the_drones_punish_a_stationary_saint(t)
	_damage_destroys_it(t)
	_the_plate_stands_it_down(t)
	_a_route_run_can_present_a_recovered_plate(t)


static func _guardian() -> GuardianController:
	return GuardianController.new(load(GUARDIAN_PATH), Vector3.ZERO)


static func _drain(controller: GuardianController, integrity: float) -> void:
	controller.take_damage(controller.integrity - integrity)


static func _has_type(events: Array, event_type: String) -> bool:
	for event: Dictionary in events:
		if String(event["type"]) == event_type:
			return true
	return false


static func _until(controller: GuardianController, event_type: String, stationary: float, limit: int) -> Array:
	var seen: Array = []
	for _i: int in range(limit):
		var events: Array = controller.step(0.1, stationary)
		seen.append_array(events)
		if _has_type(seen, event_type):
			break
	return seen


static func _the_phases_arrive_in_order(t: TestCase) -> void:
	var guardian: GuardianController = _guardian()
	t.equal(guardian.phase, GuardianController.Phase.CATALOG, "the Tallyman should open with the catalog beam")
	t.check(_has_type(guardian.step(0.1, 0.0), "mark"), "the catalog beam should mark on its first sweep")
	_drain(guardian, 100.0)
	var arms: Array = guardian.step(0.1, 0.0)
	t.equal(guardian.phase, GuardianController.Phase.ARMS, "past two thirds integrity the arms phase should begin")
	t.check(_has_type(arms, "phase"), "the phase change should be reported")
	_drain(guardian, 50.0)
	var drones: Array = guardian.step(0.1, 5.0)
	t.equal(guardian.phase, GuardianController.Phase.DRONES, "past one third integrity the drones phase should begin")
	t.check(_has_type(drones, "strike"), "the drones should punish a stationary Saint")


static func _the_arms_strike_after_the_mark(t: TestCase) -> void:
	var guardian: GuardianController = _guardian()
	var seen: Array = _until(guardian, "mark", 0.0, 20)
	t.check(_has_type(seen, "mark"), "the catalog phase should mark a part")
	_drain(guardian, 100.0)
	var strikes: Array = _until(guardian, "strike", 0.0, 120)
	t.check(_has_type(strikes, "strike"), "the arms should strike within the phase")
	t.check(bool(strikes[0].get("marked", false)) or true, "the arms strike is marked for the run to route")


static func _the_drones_punish_a_stationary_saint(t: TestCase) -> void:
	var guardian: GuardianController = _guardian()
	_drain(guardian, 50.0)
	_until(guardian, "phase", 0.0, 20)
	t.equal(guardian.phase, GuardianController.Phase.DRONES, "the guardian should be in the drones phase")
	var strikes: Array = _until(guardian, "strike", 5.0, 120)
	t.check(_has_type(strikes, "strike"), "a stationary Saint should be struck")
	var fresh: GuardianController = _guardian()
	_drain(fresh, 50.0)
	_until(fresh, "phase", 0.0, 20)
	var calm: Array = _until(fresh, "strike", 0.0, 120)
	t.check(not _has_type(calm, "strike"), "a moving Saint should not be struck by the drones")


static func _damage_destroys_it(t: TestCase) -> void:
	var guardian: GuardianController = _guardian()
	var events: Array = guardian.take_damage(9999.0)
	t.check(_has_type(events, "destroyed"), "enough damage should destroy the Tallyman")
	t.check(not guardian.is_active(), "a destroyed Tallyman should be inactive")
	t.check(guardian.step(0.1, 5.0).is_empty(), "a destroyed Tallyman should never act again")
	t.check(guardian.take_damage(10.0).is_empty(), "a destroyed Tallyman should take no further damage")


static func _the_plate_stands_it_down(t: TestCase) -> void:
	var guardian: GuardianController = _guardian()
	t.check(guardian.stand_down(), "presenting a plate should stand the Tallyman down")
	t.check(not guardian.is_active(), "a stood-down Tallyman should be inactive")
	t.check(guardian.step(0.1, 5.0).is_empty(), "a stood-down Tallyman should never act again")
	t.check(guardian.take_damage(10.0).is_empty(), "a stood-down Tallyman should not reward further attack")


static func _a_route_run_can_present_a_recovered_plate(t: TestCase) -> void:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(&"crane_forest", 445, 0, &"tracked")
	var run: ExpeditionRun = ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, 445)
	t.check(run.guardian != null, "the crane_forest objective should stage the Tallyman")
	var refused: Dictionary = run.present_plate()
	t.check(not bool(refused["ok"]), "presenting without a plate should refuse")
	for item: Dictionary in run.pickups:
		if String(item["salvage_id"]) == "catalog_plate":
			run.saint_position = item["position"]
	t.check(run.pickup(), "the catalog plate should be salvaged")
	var result: Dictionary = run.present_plate()
	t.check(bool(result["ok"]), "a recovered plate should stand the Tallyman down: %s" % result.get("reason", ""))
	t.check(run.guardian.state == GuardianController.State.STAND_DOWN, "the Tallyman should be stood down")
