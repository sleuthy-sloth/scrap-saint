class_name WorkshopView
extends Node3D

@export var controller: WorkshopController:
	get:
		return controller
	set(value):
		bind_controller(value)

var last_overlay_summary: String = ""


func bind_controller(value: WorkshopController) -> void:
	if controller != null:
		controller.session_changed.disconnect(_on_session_changed)
		controller.overlay_changed.disconnect(_on_overlay_changed)

	controller = value

	if controller != null:
		controller.session_changed.connect(_on_session_changed)
		controller.overlay_changed.connect(_on_overlay_changed)
		_refresh_summary()


func _on_session_changed() -> void:
	_refresh_summary()


func _on_overlay_changed() -> void:
	_refresh_summary()


func _refresh_summary() -> void:
	if controller == null:
		last_overlay_summary = "No controller"
		return

	var report: BuildReport = controller.get_overlay_report()
	last_overlay_summary = "Blockers: %d, Warnings: %d" % [report.blockers.size(), report.warnings.size()]
