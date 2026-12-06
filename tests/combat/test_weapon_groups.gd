class_name TestWeaponGroups
extends RefCounted

const RIVET_PATH: String = "res://content/parts/ash_basin/rivet_gun.tres"
const LANCE_PATH: String = "res://content/parts/ash_basin/arc_lance.tres"
const HEART_PATH: String = "res://content/parts/ash_basin/heart.tres"


static func run(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(load(RIVET_PATH))
	catalog.register(load(LANCE_PATH))
	catalog.register(load(HEART_PATH))

	_discovery_and_default_group(t, catalog)
	_assignment_validation(t, catalog)
	_group_selective_fire(t, catalog)
	_shared_aim_individual_arcs(t, catalog)
	_cooldown_survives_switching(t, catalog)
	_blocked_arc_refuses_with_a_reason(t, catalog)
	_disabled_weapon_does_not_fire(t, catalog)


static func _graph() -> AssemblyGraph:
	var result: AssemblyGraph = AssemblyGraph.new()
	result.add_part(&"rivet_1", &"rivet_gun", Transform3D.IDENTITY)
	result.add_part(&"lance_1", &"arc_lance", Transform3D(Basis(), Vector3(0.0, 1.0, 0.0)))
	return result


static func _discovery_and_default_group(t: TestCase, catalog: PartCatalog) -> void:
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog)
	var ids: Array[StringName] = weapons.weapon_record_ids()
	t.equal(ids.size(), 2, "both installed weapons should be discovered")
	t.check(ids.has(&"rivet_1") and ids.has(&"lance_1"), "the rivet gun and the arc lance should both be weapons")
	t.equal(weapons.group_of(&"rivet_1"), 0, "an unassigned weapon should default to the first group")
	t.equal(weapons.group_of(&"heart_1"), -1, "a part that is not a weapon should have no group")


static func _assignment_validation(t: TestCase, catalog: PartCatalog) -> void:
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog)
	t.check(not weapons.assign(&"rivet_1", 3), "a group index beyond the three groups should be refused")
	t.check(not weapons.assign(&"rivet_1", -1), "a negative group index should be refused")
	t.check(not weapons.assign(&"heart_1", 0), "a part that is not a weapon should not be assignable")
	t.check(weapons.assign(&"lance_1", 1), "a weapon should join the second group")
	t.equal(weapons.group_of(&"lance_1"), 1, "the assignment should stick")


static func _group_selective_fire(t: TestCase, catalog: PartCatalog) -> void:
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog)
	weapons.assign(&"rivet_1", 0)
	weapons.assign(&"lance_1", 1)
	var rivet_shot: Dictionary = weapons.fire(0, Vector3(10.0, 0.0, 0.0))
	t.equal(rivet_shot["fired"].size(), 1, "group one should fire only its own weapon")
	t.equal(String(rivet_shot["fired"][0]["record_id"]), "rivet_1", "the rivet gun should answer group one")
	var lance_shot: Dictionary = weapons.fire(1, Vector3(10.0, 0.0, 0.0))
	t.equal(lance_shot["fired"].size(), 1, "group two should fire only its own weapon")
	t.equal(String(lance_shot["fired"][0]["record_id"]), "lance_1", "the arc lance should answer group two")


static func _shared_aim_individual_arcs(t: TestCase, catalog: PartCatalog) -> void:
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog)
	var shot: Dictionary = weapons.fire(0, Vector3(10.0, 0.0, 3.6))
	t.equal(shot["fired"].size(), 1, "a shared aim should fire the weapon whose arc covers the target")
	t.equal(String(shot["fired"][0]["record_id"]), "rivet_1", "the rivet gun's wide arc should cover the target")
	t.equal(shot["refused"].size(), 1, "a shared aim should refuse the weapon whose arc misses the target")
	t.equal(String(shot["refused"][0]["reason"]), "outside arc", "the lance should refuse a target outside its narrow arc")


static func _cooldown_survives_switching(t: TestCase, catalog: PartCatalog) -> void:
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog)
	weapons.assign(&"rivet_1", 0)
	weapons.assign(&"lance_1", 1)
	weapons.fire(0, Vector3(10.0, 0.0, 0.0))
	t.check(weapons.is_cooling_down(&"rivet_1"), "a shot should start the weapon's cooldown")
	weapons.assign(&"rivet_1", 1)
	t.check(weapons.is_cooling_down(&"rivet_1"), "the cooldown should survive moving the weapon between groups")
	var switched: Dictionary = weapons.fire(1, Vector3(10.0, 0.0, 0.0))
	t.equal(String(switched["fired"][0]["record_id"]), "lance_1", "the lance should fire while the rivet gun cools")
	t.check(_refused_reasons(switched).has("cooling down"), "the cooling rivet gun should refuse with a stated reason")
	weapons.tick(0.6)
	t.check(not weapons.is_cooling_down(&"rivet_1"), "the rivet gun's 0.5s cooldown should elapse")
	t.check(weapons.is_cooling_down(&"lance_1"), "the lance's 1.2s cooldown should still hold")


static func _blocked_arc_refuses_with_a_reason(t: TestCase, catalog: PartCatalog) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"rivet_1", &"rivet_gun", Transform3D.IDENTITY)
	graph.add_part(&"heart_1", &"heart", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	var weapons: WeaponSystem = WeaponSystem.new(graph, catalog)
	var shot: Dictionary = weapons.fire(0, Vector3(10.0, 0.0, 0.0))
	t.equal(shot["fired"].size(), 0, "a part on the line of fire should stop the shot")
	t.equal(String(shot["refused"][0]["reason"]), "blocked by heart_1", "a blocked shot should name the blocking part")


static func _disabled_weapon_does_not_fire(t: TestCase, catalog: PartCatalog) -> void:
	var rivet_disabled: Callable = func(record_id: StringName) -> bool:
		return record_id == &"rivet_1"
	var weapons: WeaponSystem = WeaponSystem.new(_graph(), catalog, rivet_disabled)
	t.check(not weapons.weapon_record_ids().has(&"rivet_1"), "a disabled weapon should not be discovered")
	var shot: Dictionary = weapons.fire(0, Vector3(10.0, 0.0, 0.0))
	t.equal(shot["fired"].size(), 1, "the remaining weapon should still answer")
	t.equal(String(shot["fired"][0]["record_id"]), "lance_1", "the lance should fire while the rivet gun is disabled")


static func _refused_reasons(result: Dictionary) -> Array[String]:
	var reasons: Array[String] = []
	for entry: Dictionary in result["refused"]:
		reasons.append(String(entry["reason"]))
	return reasons
