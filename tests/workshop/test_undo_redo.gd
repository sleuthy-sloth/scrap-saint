class_name TestUndoRedo
extends RefCounted


static func run(t: TestCase) -> void:
	_acceptance_flow(t)
	_remove_exactness(t)
	_rotate_move_exactness(t)
	_mixed_chain(t)
	_error_cases(t)
	_overlay_clean(t)


static func _acceptance_flow(t: TestCase) -> void:
	var session: WorkshopSession = WorkshopFixture.session()
	var before: Dictionary = session.graph.snapshot()

	var add_command: WorkshopCommand = WorkshopCommand.add(
		&"beam_9", &"beam_short", Transform3D.IDENTITY
	)
	t.equal(session.execute(add_command), OK, "add beam_9 should succeed")
	t.check(session.graph.nodes.has(&"beam_9"), "beam_9 should be present after add")

	t.equal(session.undo(), OK, "undo add should succeed")
	t.equal(session.graph.snapshot(), before, "undo add should restore exact prior snapshot")

	t.equal(session.redo(), OK, "redo add should succeed")
	t.check(session.graph.nodes.has(&"beam_9"), "beam_9 should be present after redo")


static func _remove_exactness(t: TestCase) -> void:
	var session: WorkshopSession = WorkshopFixture.session()
	var before: Dictionary = session.graph.snapshot()

	var remove_command: WorkshopCommand = WorkshopCommand.remove(&"beacon_1")
	t.equal(session.execute(remove_command), OK, "remove beacon_1 should succeed")
	t.check(not session.graph.nodes.has(&"beacon_1"), "beacon_1 should be absent after remove")

	t.equal(session.undo(), OK, "undo remove should succeed")
	t.equal(session.graph.snapshot(), before, "undo remove should restore exact prior snapshot")

	var beam_node: AssemblyNode = session.graph.nodes.get(&"beam_1")
	t.equal(beam_node.links.get("top"), &"beacon_1", "cross-link from beam_1 to beacon_1 restored")

	t.equal(session.redo(), OK, "redo remove should succeed")
	t.check(not session.graph.nodes.has(&"beacon_1"), "beacon_1 should be absent after redo")


static func _rotate_move_exactness(t: TestCase) -> void:
	var session: WorkshopSession = WorkshopFixture.session()
	var original: Transform3D = session.graph.nodes[&"left_track"].transform

	var rotate_command: WorkshopCommand = WorkshopCommand.rotate(&"left_track", Vector3.UP, PI / 2.0)
	t.equal(session.execute(rotate_command), OK, "rotate left_track should succeed")

	var move_command: WorkshopCommand = WorkshopCommand.move(&"left_track", Vector3(1.0, 2.0, 3.0))
	t.equal(session.execute(move_command), OK, "move left_track should succeed")

	t.equal(session.undo(), OK, "undo move should succeed")
	t.equal(session.undo(), OK, "undo rotate should succeed")
	t.equal(
		session.graph.nodes[&"left_track"].transform,
		original,
		"undo rotate+move restores original transform"
	)

	t.equal(session.redo(), OK, "redo rotate should succeed")
	t.equal(session.redo(), OK, "redo move should succeed")
	t.equal(
		session.graph.nodes[&"left_track"].transform,
		Transform3D(Basis(Vector3.UP, PI / 2.0) * original.basis, original.origin + Vector3(1.0, 2.0, 3.0)),
		"redo rotate+move reapplies transform"
	)


static func _mixed_chain(t: TestCase) -> void:
	var session: WorkshopSession = WorkshopFixture.session()
	var initial: Dictionary = session.graph.snapshot()

	var add_command: WorkshopCommand = WorkshopCommand.add(
		&"beam_9", &"beam_short", Transform3D.IDENTITY
	)
	t.equal(session.execute(add_command), OK, "chain add should succeed")

	var move_command: WorkshopCommand = WorkshopCommand.move(&"beam_9", Vector3(10.0, 0.0, 0.0))
	t.equal(session.execute(move_command), OK, "chain move should succeed")

	var remove_command: WorkshopCommand = WorkshopCommand.remove(&"capsule_1")
	t.equal(session.execute(remove_command), OK, "chain remove should succeed")

	var after: Dictionary = session.graph.snapshot()

	for _i: int in range(3):
		t.equal(session.undo(), OK, "chain undo step should succeed")
	t.equal(session.graph.snapshot(), initial, "undo all restores initial snapshot")

	for _i: int in range(3):
		t.equal(session.redo(), OK, "chain redo step should succeed")
	t.equal(session.graph.snapshot(), after, "redo all restores after snapshot")


static func _error_cases(t: TestCase) -> void:
	var session: WorkshopSession = WorkshopFixture.session()

	t.equal(session.undo(), ERR_UNAVAILABLE, "undo on empty stack returns ERR_UNAVAILABLE")
	t.equal(session.redo(), ERR_UNAVAILABLE, "redo on empty stack returns ERR_UNAVAILABLE")

	var undo_size_before: int = session.undo_stack.size()
	var redo_size_before: int = session.redo_stack.size()
	var duplicate: WorkshopCommand = WorkshopCommand.add(&"heart_1", &"heart", Transform3D.IDENTITY)
	t.equal(duplicate.apply(session.graph), ERR_INVALID_DATA, "duplicate add returns error")
	t.equal(session.undo_stack.size(), undo_size_before, "undo stack unchanged after failed apply")
	t.equal(session.redo_stack.size(), redo_size_before, "redo stack unchanged after failed apply")


static func _overlay_clean(t: TestCase) -> void:
	var fixture: AssemblyFixture = AssemblyFixture.emergency_saint()
	var session: WorkshopSession = WorkshopSession.new(fixture.graph, fixture.catalog)
	var report: BuildReport = session.overlay_report()
	t.check(report.blockers.is_empty(), "clean emergency saint should have no blockers: %s" % str(report.blockers))
	t.check(report.can_deploy(), "clean emergency saint should be deployable")
