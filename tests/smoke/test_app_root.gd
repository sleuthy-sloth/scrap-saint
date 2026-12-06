extends RefCounted


static func run(t: TestCase) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var app: AppRoot = AppRoot.new()
	tree.root.add_child(app)

	t.equal(app.current_mode, &"boot", "AppRoot should start in boot mode")
	t.equal(app.screen.mode, &"boot", "boot screen should be shown on start")

	app.change_mode(&"workshop")
	t.equal(app.current_mode, &"workshop", "AppRoot should switch to workshop mode")
	t.equal(app.screen.mode, &"workshop", "workshop screen should replace boot screen")

	var expected: Array[StringName] = [&"route_map", &"expedition", &"recovery", &"workshop"]
	for next_mode: StringName in expected:
		app.screen.continue_pressed.emit()
		t.equal(app.screen.mode, next_mode, "Continue should advance to %s" % next_mode)

	tree.root.remove_child(app)
	app.free()
