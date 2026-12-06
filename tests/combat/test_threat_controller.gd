class_name TestThreatController
extends RefCounted


static func run(t: TestCase) -> void:
	_telegraph_comes_before_attack(t)
	_leaving_range_cancels(t)
	_destroyed_threat_is_inert(t)


static func _definition() -> ThreatDefinition:
	var definition: ThreatDefinition = ThreatDefinition.new()
	definition.id = &"test_threat"
	definition.display_name = "Test Threat"
	definition.integrity = 20.0
	definition.move_speed = 0.0
	definition.attack_range = 2.0
	definition.telegraph_seconds = 1.0
	definition.attack_damage = 7.0
	definition.cooldown_seconds = 2.0
	return definition


static func _telegraph_comes_before_attack(t: TestCase) -> void:
	var threat: ThreatController = ThreatController.new(_definition(), Vector3.ZERO)
	var target: Vector3 = Vector3(1.0, 0.0, 0.0)
	var kinds: Array[String] = []
	var attack_time: float = -1.0
	var elapsed: float = 0.0
	for _step: int in range(30):
		elapsed += 0.1
		for event: Dictionary in threat.step(0.1, target):
			kinds.append(event["type"])
			if event["type"] == "attack" and attack_time < 0.0:
				attack_time = elapsed
				t.equal(event["damage"], 7.0, "attack should carry the definition damage")

	t.check(not kinds.is_empty(), "an in-range threat should act")
	t.equal(kinds[0], "telegraph", "the first event should be the telegraph")
	t.check(attack_time >= 1.0 - 0.000001, "an attack should not land before the telegraph has run its course")
	t.check(attack_time > 0.0, "an attack should follow the telegraph")


static func _leaving_range_cancels(t: TestCase) -> void:
	var threat: ThreatController = ThreatController.new(_definition(), Vector3.ZERO)
	threat.step(0.1, Vector3(1.0, 0.0, 0.0))
	var events: Array[Dictionary] = threat.step(0.1, Vector3(10.0, 0.0, 0.0))
	t.check(not events.is_empty(), "leaving range during a telegraph should produce an event")
	t.equal(events[0]["type"], "cancelled", "leaving range during a telegraph should cancel it")


static func _destroyed_threat_is_inert(t: TestCase) -> void:
	var threat: ThreatController = ThreatController.new(_definition(), Vector3.ZERO)
	var death: Array[Dictionary] = threat.take_damage(25.0)
	t.equal(death[0]["type"], "destroyed", "lethal damage should destroy the threat")
	t.check(not threat.is_alive(), "a destroyed threat should not be alive")
	t.check(threat.step(1.0, Vector3(1.0, 0.0, 0.0)).is_empty(), "a destroyed threat should produce no events")
