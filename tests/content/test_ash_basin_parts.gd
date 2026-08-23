class_name TestAshBasinParts
extends RefCounted


static func run(t: TestCase) -> void:
	var dir: DirAccess = DirAccess.open("res://content/parts/ash_basin")
	t.check(dir != null, "should open ash_basin content directory")
	if dir == null:
		return

	dir.list_dir_begin()
	var entry_name: String = dir.get_next()

	var definitions: Dictionary[StringName, PartDefinition] = {}
	var files_loaded: int = 0

	while entry_name != "":
		if entry_name == "." or entry_name == ".." or dir.current_is_dir():
			entry_name = dir.get_next()
			continue
		if not entry_name.ends_with(".tres"):
			entry_name = dir.get_next()
			continue

		var path: String = "res://content/parts/ash_basin/".path_join(entry_name)
		var resource: Resource = load(path)
		t.check(resource is PartDefinition, "%s should load as PartDefinition" % path)
		if resource is PartDefinition:
			var definition: PartDefinition = resource as PartDefinition
			definitions[definition.id] = definition
			files_loaded += 1
		entry_name = dir.get_next()
	dir.list_dir_end()

	t.equal(files_loaded, 35, "should load exactly 35 .tres files")
	t.equal(definitions.size(), 35, "should have exactly 35 unique part ids")

	var expected_families: Array[StringName] = [
		&"structure", &"mobility", &"power", &"cooling", &"weapons", &"tools", &"protection_cargo"
	]
	var actual_families: Dictionary[StringName, bool] = {}
	for definition: PartDefinition in definitions.values():
		actual_families[definition.family] = true

	for family: StringName in expected_families:
		t.check(actual_families.has(family), "family %s should be present" % family)

	var has_track: bool = definitions.has(&"track")
	t.check(has_track, "locomotion id 'track' should be present")

	var has_legs: bool = false
	for definition: PartDefinition in definitions.values():
		if definition.tags.has("legs"):
			has_legs = true
			break
	t.check(has_legs, "at least one part should have tag 'legs'")

	for role: StringName in [&"heart", &"pilot_capsule", &"recovery_beacon"]:
		var found: bool = false
		for definition: PartDefinition in definitions.values():
			if definition.required_role == role:
				found = true
				break
		t.check(found, "required role %s should be present" % role)

	for emergency_id: StringName in [&"heart", &"capsule", &"beacon", &"beam_short", &"track"]:
		t.check(definitions.has(emergency_id), "emergency set id %s should be present" % emergency_id)

	for definition: PartDefinition in definitions.values():
		t.check(definition.mass > 0.0, "%s mass should be > 0" % definition.id)
		t.check(definition.integrity > 0.0, "%s integrity should be > 0" % definition.id)
		t.check(
			definition.collision_size != Vector3.ZERO,
			"%s collision_size should be non-zero" % definition.id
		)
		t.check(not definition.display_name.is_empty(), "%s display_name should be non-empty" % definition.id)
