extends RefCounted


static func run(t: TestCase) -> void:
	var app: AppRoot = AppRoot.new()
	t.equal(app.current_mode, &"boot", "AppRoot should start in boot mode")
	app.change_mode(&"workshop")
	t.equal(app.current_mode, &"workshop", "AppRoot should switch to workshop mode")
	app.free()
