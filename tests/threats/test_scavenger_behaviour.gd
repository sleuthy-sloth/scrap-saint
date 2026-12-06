class_name TestScavengerBehaviour
extends RefCounted

const RIG_PATH: String = "res://content/threats/ash_basin/scavenger_rig.tres"
const FERAL_PATH: String = "res://content/threats/ash_basin/feral_maintenance.tres"


static func run(t: TestCase) -> void:
	_a_losing_rig_retreats_and_bargains(t)
	_a_surrendered_crew_never_fights(t)
	_attacking_a_surrendered_crew_destroys_it(t)
	_a_rig_at_full_integrity_fights_on(t)


static func _rig() -> ThreatController:
	return ThreatController.new(load(RIG_PATH), Vector3.ZERO)


static func _events_of(threat: ThreatController, seconds: float, target: Vector3) -> Array:
	var seen: Array = []
	for _i: int in range(int(seconds * 10.0)):
		for event: Dictionary in threat.step(0.1, target):
			seen.append(event)
	return seen


static func _has_type(events: Array, event_type: String) -> bool:
	for event: Dictionary in events:
		if String(event["type"]) == event_type:
			return true
	return false


static func _a_losing_rig_retreats_and_bargains(t: TestCase) -> void:
	var rig: ThreatController = _rig()
	rig.take_damage(30.0)
	t.check(rig.integrity <= 40.0 * 0.35, "the rig should be below its retreat threshold")
	var retreat_events: Array = _events_of(rig, 0.1, Vector3(10.0, 0.0, 0.0))
	t.check(rig.state == ThreatController.State.RETREAT, "a losing rig should retreat on its next step")
	t.check(_has_type(retreat_events, "retreats"), "retreating should be reported as an event")
	var bargain_events: Array = _events_of(rig, 2.0, Vector3(10.0, 0.0, 0.0))
	t.check(rig.state == ThreatController.State.SURRENDERED, "a retreating rig should surrender to bargain")
	t.check(_has_type(bargain_events, "bargain"), "the bargain should be offered as an event")


static func _a_surrendered_crew_never_fights(t: TestCase) -> void:
	var rig: ThreatController = _rig()
	rig.take_damage(30.0)
	_events_of(rig, 3.0, Vector3.ZERO)
	t.check(rig.state == ThreatController.State.SURRENDERED, "the crew should have surrendered")
	var attacks: Array = _events_of(rig, 20.0, Vector3.ZERO)
	t.check(not _has_type(attacks, "telegraph"), "a surrendered crew should never telegraph")
	t.check(not _has_type(attacks, "attack"), "a surrendered crew should never attack")


static func _attacking_a_surrendered_crew_destroys_it(t: TestCase) -> void:
	var rig: ThreatController = _rig()
	rig.take_damage(30.0)
	_events_of(rig, 3.0, Vector3.ZERO)
	t.check(rig.state == ThreatController.State.SURRENDERED, "the crew should have surrendered")
	var events: Array = rig.take_damage(5.0)
	t.check(_has_type(events, "destroyed"), "attacking a surrendered crew should destroy it")
	t.check(rig.state == ThreatController.State.DEAD, "a destroyed surrendered crew should be dead")
	var second: Array = rig.take_damage(5.0)
	t.check(not _has_type(second, "destroyed"), "a dead crew should not be destroyed twice")


static func _a_rig_at_full_integrity_fights_on(t: TestCase) -> void:
	var feral: ThreatController = ThreatController.new(load(FERAL_PATH), Vector3.ZERO)
	feral.take_damage(20.0)
	t.check(feral.integrity <= 30.0 * 0.35, "the feral unit should be as badly hurt as the rig was")
	var events: Array = _events_of(feral, 1.5, Vector3(0.5, 0.0, 0.0))
	t.check(not _has_type(events, "retreats"), "a threat that does not retreat should fight on")
	t.check(_has_type(events, "telegraph"), "a hurt feral unit should still telegraph")
