class_name TestMassProfiles
extends RefCounted

const TRACK_PATH: String = "res://content/parts/ash_basin/track.tres"
const LEG_PATH: String = "res://content/parts/ash_basin/leg_simple.tres"


static func run(t: TestCase) -> void:
	_profiles_change_the_plan(t)
	_braking_and_slopes_cost_torque(t)
	_lost_mobility_shrinks_the_support_polygon(t)


static func _block(part_id: StringName, mass: float) -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = part_id
	definition.display_name = String(part_id)
	definition.mass = mass
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _plan(part_path: String, filler_mass: float, slope_grade: float = 0.0, braking: bool = false) -> Dictionary:
	var mover: PartDefinition = load(part_path)
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(mover)
	catalog.register(_block(&"ballast", filler_mass))
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"mover_1", mover.id, Transform3D.IDENTITY)
	graph.add_part(&"ballast", &"ballast", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	var mobility: MobilityController = MobilityController.new(graph, catalog)
	mobility.update_snapshot(NetworkSnapshot.new())
	return mobility.plan({
		"direction": Vector3(1.0, 0.0, 0.0),
		"sprint": false,
		"slope_grade": slope_grade,
		"braking": braking,
	})


static func _profiles_change_the_plan(t: TestCase) -> void:
	var tracked: Dictionary = _plan(TRACK_PATH, 110.0)
	var legged: Dictionary = _plan(LEG_PATH, 110.0)
	t.check(absf(float(tracked["torque_required"]) - 26.0) < 0.001, "130 mass on tracks should need about 26 torque")
	t.check(float(legged["torque_required"]) > float(tracked["torque_required"]), "the legged profile should cost more torque for the same mass")
	t.check(float(tracked["speed_scale"]) > float(legged["speed_scale"]), "the tracked profile should keep more speed under the same load")
	t.equal(String(tracked["profile"]), "tracks", "the tracked build should report the tracks profile")
	t.equal(String(legged["profile"]), "legs", "the legged build should report the legs profile")


static func _braking_and_slopes_cost_torque(t: TestCase) -> void:
	var flat: Dictionary = _plan(TRACK_PATH, 110.0)
	var slope: Dictionary = _plan(TRACK_PATH, 110.0, 1.0)
	var braking: Dictionary = _plan(TRACK_PATH, 110.0, 0.0, true)
	var legged_flat: Dictionary = _plan(LEG_PATH, 110.0)
	var legged_slope: Dictionary = _plan(LEG_PATH, 110.0, 1.0)
	var track_slope_ratio: float = float(slope["torque_required"]) / float(flat["torque_required"])
	var leg_slope_ratio: float = float(legged_slope["torque_required"]) / float(legged_flat["torque_required"])
	t.check(track_slope_ratio > 1.0 and track_slope_ratio < leg_slope_ratio, "a slope should cost the tracked profile less than the legged profile")
	t.check(float(braking["torque_required"]) > float(flat["torque_required"]), "braking should cost torque")


static func _lost_mobility_shrinks_the_support_polygon(t: TestCase) -> void:
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(load(TRACK_PATH))
	catalog.register(_block(&"ballast", 60.0))
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"track_left", &"track", Transform3D(Basis(), Vector3(-2.0, 0.0, 0.0)))
	graph.add_part(&"track_right", &"track", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	graph.add_part(&"ballast", &"ballast", Transform3D(Basis(), Vector3(2.5, 0.0, 0.0)))

	var full: StabilityController = StabilityController.new(graph, catalog)
	var snapshot: NetworkSnapshot = NetworkSnapshot.new()
	snapshot.isolated.append(&"track_right")
	var reduced: StabilityController = StabilityController.new(graph, catalog)
	reduced.update_snapshot(snapshot)

	t.check(_has_point_beyond_x(full.support_polygon(), 3.0), "the full polygon should include the right track's footprint")
	t.check(not _has_point_beyond_x(reduced.support_polygon(), 3.6), "an isolated track should leave the Saint without the right track's support")
	t.check(full.support_margin() > reduced.support_margin(), "losing a track should shrink the support margin")
	t.check(reduced.support_margin() < 0.0, "a Saint leaning on one track should have its centre of mass outside the polygon")

	var disabled: StabilityController = StabilityController.new(graph, catalog, func(record_id: StringName) -> bool:
		return record_id == &"track_left")
	t.check(not _has_point_beyond_x(disabled.support_polygon(), 3.6), "a disabled track should not support the Saint")


static func _has_point_beyond_x(points: PackedVector2Array, threshold: float) -> bool:
	for point: Vector2 in points:
		if point.x > threshold:
			return true
	return false
