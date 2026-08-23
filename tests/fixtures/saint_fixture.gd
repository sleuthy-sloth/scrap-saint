class_name SaintFixture
extends RefCounted


static func asymmetric_walker() -> SaintRuntime:
	var catalog: PartCatalog = PartCatalog.new()

	var heart: PartDefinition = load("res://content/parts/ash_basin/heart.tres")
	var capsule: PartDefinition = load("res://content/parts/ash_basin/capsule.tres")
	var leg: PartDefinition = load("res://content/parts/ash_basin/leg_simple.tres")
	var bus: PartDefinition = load("res://content/parts/ash_basin/beam_long.tres").duplicate()
	bus.destruction_mode = PartDefinition.DestructionMode.DISABLED
	var saw: PartDefinition = load("res://content/parts/ash_basin/rotary_saw.tres")

	for definition: PartDefinition in [heart, capsule, leg, bus, saw]:
		catalog.register(definition)

	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heart_1", &"heart", Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)))
	graph.add_part(&"capsule_1", &"capsule", Transform3D(Basis(), Vector3(0.0, 1.5, 0.0)))
	graph.add_part(&"leg_left", &"leg_simple", Transform3D(Basis(), Vector3(0.0, -2.5, 0.0)))
	graph.add_part(&"leg_right", &"leg_simple", Transform3D(Basis(), Vector3(1.5, 0.0, 0.0)))
	graph.add_part(&"left_bus", &"beam_long", Transform3D(Basis(), Vector3(0.0, 0.0, 1.25)))
	graph.add_part(&"left_saw", &"rotary_saw", Transform3D(Basis(), Vector3(3.25, 0.0, 1.25)))

	graph.connect_parts(&"heart_1", "top", &"capsule_1", "bottom")
	graph.connect_parts(&"heart_1", "bottom", &"leg_left", "top")
	graph.connect_parts(&"heart_1", "east", &"leg_right", "west")
	graph.connect_parts(&"heart_1", "north", &"left_bus", "south")
	graph.connect_parts(&"left_bus", "east", &"left_saw", "west")

	var settings: AccessibilitySettings = AccessibilitySettings.new()
	return SaintRuntime.new(graph, catalog, settings)


static func catalog_only() -> PartCatalog:
	var catalog: PartCatalog = PartCatalog.new()
	var heart: PartDefinition = load("res://content/parts/ash_basin/heart.tres")
	var capsule: PartDefinition = load("res://content/parts/ash_basin/capsule.tres")
	var leg: PartDefinition = load("res://content/parts/ash_basin/leg_simple.tres")
	var bus: PartDefinition = load("res://content/parts/ash_basin/beam_long.tres").duplicate()
	bus.destruction_mode = PartDefinition.DestructionMode.DISABLED
	var saw: PartDefinition = load("res://content/parts/ash_basin/rotary_saw.tres")
	for definition: PartDefinition in [heart, capsule, leg, bus, saw]:
		catalog.register(definition)
	return catalog
