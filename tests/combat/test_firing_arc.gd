class_name TestFiringArc
extends RefCounted

const RIVET_PATH: String = "res://content/parts/ash_basin/rivet_gun.tres"
const HEART_PATH: String = "res://content/parts/ash_basin/heart.tres"


static func run(t: TestCase) -> void:
	var rivet: PartDefinition = load(RIVET_PATH)
	var heart: PartDefinition = load(HEART_PATH)
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(rivet)
	catalog.register(heart)

	var open: AssemblyGraph = AssemblyGraph.new()
	open.add_part(&"rivet_1", &"rivet_gun", Transform3D.IDENTITY)

	var clear: Dictionary = FiringArc.check(open, catalog, &"rivet_1", Vector3(6.0, 0.0, 0.0))
	t.check(clear["ok"], "a clear shot down the firing axis should fire: %s" % clear["reason"])
	t.check(Vector3(clear["recoil"]).length() > 0.0, "a shot should produce a recoil impulse")

	var blocked_graph: AssemblyGraph = AssemblyGraph.new()
	blocked_graph.add_part(&"rivet_1", &"rivet_gun", Transform3D.IDENTITY)
	blocked_graph.add_part(&"heart_1", &"heart", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	var blocked: Dictionary = FiringArc.check(blocked_graph, catalog, &"rivet_1", Vector3(6.0, 0.0, 0.0))
	t.check(not blocked["ok"], "a part on the line of fire should block the shot")
	t.equal(blocked["reason"], "blocked by heart_1", "a blocked shot should name the blocking part")

	var outside: Dictionary = FiringArc.check(open, catalog, &"rivet_1", Vector3(0.0, 0.0, 6.0))
	t.equal(outside["reason"], "outside arc", "a target 90 degrees off the axis should be outside the arc")

	var far: Dictionary = FiringArc.check(open, catalog, &"rivet_1", Vector3(30.0, 0.0, 0.0))
	t.equal(far["reason"], "out of range", "a target beyond weapon range should be out of range")

	var not_weapon: Dictionary = FiringArc.check(blocked_graph, catalog, &"heart_1", Vector3(6.0, 0.0, 0.0))
	t.equal(not_weapon["reason"], "not a weapon", "a non-weapon part should not fire")
