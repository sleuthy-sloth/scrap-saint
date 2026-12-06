class_name StarterBuild
extends RefCounted

## The Ash Basin starting Saint: the emergency set from the spec plus one rivet gun on
## the beam's underside. Positions keep every part legal under BuildValidator, which a
## test checks. Part definitions load from the Ash Basin content resources.

const HEART_ID: StringName = &"heart_1"
const PART_DIR: String = "res://content/parts/ash_basin/"
const PART_IDS: Array[StringName] = [&"heart", &"capsule", &"beacon", &"beam_short", &"track", &"rivet_gun"]


static func catalog() -> PartCatalog:
	var result: PartCatalog = PartCatalog.new()
	for part_id: StringName in PART_IDS:
		var definition: PartDefinition = load(PART_DIR + String(part_id) + ".tres")
		result.register(definition)
	return result


static func graph() -> AssemblyGraph:
	var result: AssemblyGraph = AssemblyGraph.new()
	result.add_part(HEART_ID, &"heart", Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)))
	result.add_part(&"beam_1", &"beam_short", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	result.add_part(&"capsule_1", &"capsule", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	result.add_part(&"beacon_1", &"beacon", Transform3D(Basis(), Vector3(2.0, 1.0, 0.0)))
	result.add_part(&"left_track", &"track", Transform3D(Basis(), Vector3(2.5, 0.0, 2.0)))
	result.add_part(&"right_track", &"track", Transform3D(Basis(), Vector3(2.5, 0.0, -3.0)))
	result.add_part(&"rivet_1", &"rivet_gun", Transform3D(Basis(), Vector3(2.0, -1.0, 0.0)))
	result.connect_parts(HEART_ID, "east", &"beam_1", "west")
	result.connect_parts(&"beam_1", "east", &"capsule_1", "west")
	result.connect_parts(&"beam_1", "top", &"beacon_1", "bottom")
	result.connect_parts(&"beam_1", "north", &"left_track", "south")
	result.connect_parts(&"beam_1", "south", &"right_track", "north")
	result.connect_parts(&"beam_1", "bottom", &"rivet_1", "top")
	return result
