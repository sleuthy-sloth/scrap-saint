class_name TestPriorityBands
extends RefCounted


static func run(t: TestCase) -> void:
	_bands_decide_what_sheds(t)
	_unbanded_parts_shed_before_high_priority(t)
	_invalid_bands_are_refused(t)


static func _core() -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = &"core"
	definition.display_name = "Core"
	definition.required_role = &"heart"
	definition.power_generation = 20.0
	definition.mass = 30.0
	definition.integrity = 100.0
	definition.heat_capacity = 0.0
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _consumer() -> PartDefinition:
	var definition: PartDefinition = PartDefinition.new()
	definition.id = &"consumer"
	definition.display_name = "Consumer"
	definition.power_draw = 15.0
	definition.mass = 10.0
	definition.integrity = 50.0
	definition.heat_capacity = 0.0
	definition.collision_size = Vector3(1.0, 1.0, 1.0)
	return definition


static func _saint() -> SaintRuntime:
	var catalog: PartCatalog = PartCatalog.new()
	catalog.register(_core())
	catalog.register(_consumer())
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"core_1", &"core", Transform3D.IDENTITY)
	graph.add_part(&"consumer_a", &"consumer", Transform3D(Basis(), Vector3(2.0, 0.0, 0.0)))
	graph.add_part(&"consumer_b", &"consumer", Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	graph.connect_parts(&"core_1", "east", &"consumer_a", "west")
	graph.connect_parts(&"consumer_a", "east", &"consumer_b", "west")
	return SaintRuntime.new(graph, catalog)


static func _bands_decide_what_sheds(t: TestCase) -> void:
	var saint: SaintRuntime = _saint()
	t.equal(saint.priority_band(&"consumer_a"), SaintRuntime.PriorityBand.MEDIUM, "an unbanded part should read as medium priority")
	t.check(saint.set_priority_band(&"consumer_a", SaintRuntime.PriorityBand.LOW), "a valid band should be accepted")
	var snapshot: NetworkSnapshot = saint.power.snapshot
	t.check(snapshot.shed.has(&"consumer_a"), "the low-priority band should shed first")
	t.check(not snapshot.shed.has(&"consumer_b"), "the medium part should keep power while the low band absorbs the shortfall")

	var swapped: SaintRuntime = _saint()
	swapped.set_priority_band(&"consumer_a", SaintRuntime.PriorityBand.HIGH)
	swapped.set_priority_band(&"consumer_b", SaintRuntime.PriorityBand.LOW)
	var swapped_snapshot: NetworkSnapshot = swapped.power.snapshot
	t.check(swapped_snapshot.shed.has(&"consumer_b"), "with the bands swapped, the low band should shed instead")
	t.check(not swapped_snapshot.shed.has(&"consumer_a"), "the high-priority part should keep power")


static func _unbanded_parts_shed_before_high_priority(t: TestCase) -> void:
	var saint: SaintRuntime = _saint()
	t.check(saint.set_priority_band(&"consumer_a", SaintRuntime.PriorityBand.HIGH), "a valid band should be accepted")
	var snapshot: NetworkSnapshot = saint.power.snapshot
	t.check(snapshot.shed.has(&"consumer_b"), "an unbanded part should shed before a high-priority part")
	t.check(not snapshot.shed.has(&"consumer_a"), "the high-priority part should keep power")


static func _invalid_bands_are_refused(t: TestCase) -> void:
	var saint: SaintRuntime = _saint()
	t.check(not saint.set_priority_band(&"consumer_a", 500), "a value outside the three bands should be refused")
	t.equal(saint.priority_band(&"consumer_a"), SaintRuntime.PriorityBand.MEDIUM, "a refused band should leave the priority unchanged")
