extends RefCounted


static func run(t: TestCase) -> void:
	_test_add_and_connect(t)
	_test_remove_branch(t)
	_test_duplicate_rejected(t)
	_test_empty_ids_rejected(t)
	_test_connect_missing_node(t)
	_test_double_connect_rejected(t)
	_test_snapshot_round_trip(t)
	_test_remove_three_chain(t)


static func _test_add_and_connect(t: TestCase) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	var origin: Transform3D = Transform3D()
	t.equal(graph.add_part(&"heart_1", &"heart", origin), OK, "add heart should return OK")
	t.equal(graph.add_part(&"beam_1", &"beam", Transform3D(Basis(), Vector3(2, 0, 0))), OK, "add beam should return OK")
	t.equal(graph.connect_parts(&"heart_1", "east", &"beam_1", "west"), OK, "connect heart east to beam west should return OK")
	t.equal(graph.nodes[&"heart_1"].links["east"], &"beam_1", "heart east link should point to beam")
	t.equal(graph.nodes[&"beam_1"].links["west"], &"heart_1", "beam west link should point to heart")


static func _test_remove_branch(t: TestCase) -> void:
	var graph: AssemblyGraph = _heart_beam_graph()
	var removed: Array[StringName] = graph.remove_branch(&"beam_1")
	t.equal(removed.size(), 1, "remove beam branch should remove exactly one node")
	t.equal(removed[0], &"beam_1", "removed branch should contain beam_1")
	t.check(graph.nodes.has(&"heart_1"), "heart node should remain after beam removal")
	t.check(not graph.nodes.has(&"beam_1"), "beam node should be removed")
	t.check(graph.nodes[&"heart_1"].links.is_empty(), "heart should have no links after beam removal")


static func _test_duplicate_rejected(t: TestCase) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heart_1", &"heart", Transform3D())
	t.equal(graph.add_part(&"heart_1", &"heart_copy", Transform3D()), ERR_INVALID_DATA, "duplicate record_id should be rejected")


static func _test_empty_ids_rejected(t: TestCase) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	t.equal(graph.add_part(&"", &"heart", Transform3D()), ERR_INVALID_DATA, "empty record_id should be rejected")
	t.equal(graph.add_part(&"heart_1", &"", Transform3D()), ERR_INVALID_DATA, "empty part_id should be rejected")


static func _test_connect_missing_node(t: TestCase) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heart_1", &"heart", Transform3D())
	t.equal(graph.connect_parts(&"heart_1", "east", &"beam_1", "west"), ERR_INVALID_DATA, "connect to missing node should error")
	t.equal(graph.connect_parts(&"beam_1", "west", &"heart_1", "east"), ERR_INVALID_DATA, "connect from missing node should error")


static func _test_double_connect_rejected(t: TestCase) -> void:
	var graph: AssemblyGraph = _heart_beam_graph()
	t.equal(graph.connect_parts(&"heart_1", "east", &"beam_1", "north"), ERR_INVALID_DATA, "double-connecting occupied face should error")


static func _test_snapshot_round_trip(t: TestCase) -> void:
	var original: AssemblyGraph = _heart_beam_graph()
	original.nodes[&"beam_1"].transform = Transform3D(Basis(Vector3.UP, deg_to_rad(45.0)), Vector3(2, 1, 0))
	var data: Dictionary = original.snapshot()
	var restored: AssemblyGraph = AssemblyGraph.from_snapshot(data)

	t.equal(restored.nodes.size(), original.nodes.size(), "restored graph should have same node count")
	for record_id: StringName in original.nodes.keys():
		t.check(restored.nodes.has(record_id), "restored graph should contain %s" % record_id)
		var original_node: AssemblyNode = original.nodes[record_id]
		var restored_node: AssemblyNode = restored.nodes[record_id]
		t.equal(restored_node.part_id, original_node.part_id, "part_id should match for %s" % record_id)
		t.equal(restored_node.transform, original_node.transform, "transform should match for %s" % record_id)
		t.equal(restored_node.links, original_node.links, "links should match for %s" % record_id)


static func _test_remove_three_chain(t: TestCase) -> void:
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heart_1", &"heart", Transform3D())
	graph.add_part(&"a", &"beam", Transform3D(Basis(), Vector3(1, 0, 0)))
	graph.add_part(&"b", &"beam", Transform3D(Basis(), Vector3(2, 0, 0)))
	graph.add_part(&"c", &"beam", Transform3D(Basis(), Vector3(3, 0, 0)))
	graph.connect_parts(&"heart_1", "east", &"a", "west")
	graph.connect_parts(&"a", "east", &"b", "west")
	graph.connect_parts(&"b", "east", &"c", "west")

	var removed: Array[StringName] = graph.remove_branch(&"a")
	removed.sort()
	t.equal(removed.size(), 3, "remove branch on three-chain should remove three nodes")
	t.equal(removed, [&"a", &"b", &"c"], "removed set should be a, b, c")
	t.check(graph.nodes.has(&"heart_1"), "heart should remain after chain removal")
	t.check(graph.nodes[&"heart_1"].links.is_empty(), "heart link to removed chain should be detached")


static func _heart_beam_graph() -> AssemblyGraph:
	var graph: AssemblyGraph = AssemblyGraph.new()
	graph.add_part(&"heart_1", &"heart", Transform3D())
	graph.add_part(&"beam_1", &"beam", Transform3D(Basis(), Vector3(1, 0, 0)))
	graph.connect_parts(&"heart_1", "east", &"beam_1", "west")
	return graph
