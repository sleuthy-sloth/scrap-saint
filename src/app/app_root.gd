class_name AppRoot
extends Node

signal mode_changed(mode: StringName)

const VALID_MODES: Array[StringName] = [
	&"boot",
	&"workshop",
	&"route_map",
	&"expedition",
	&"recovery",
]

const NEXT_MODE: Dictionary[StringName, StringName] = {
	&"boot": &"workshop",
	&"workshop": &"route_map",
	&"route_map": &"expedition",
	&"expedition": &"recovery",
	&"recovery": &"workshop",
}

var current_mode: StringName = &"boot"
var screen = null


func _ready() -> void:
	assert(VALID_MODES.has(current_mode), "AppRoot initial mode must be one of the valid modes.")
	_show_screen()


func change_mode(next_mode: StringName) -> void:
	if next_mode == current_mode:
		return
	assert(VALID_MODES.has(next_mode), "AppRoot change_mode called with invalid mode: %s" % next_mode)
	current_mode = next_mode
	_show_screen()
	mode_changed.emit(current_mode)


func _show_screen() -> void:
	if not is_inside_tree():
		return
	if screen != null:
		screen.queue_free()
	if current_mode == &"expedition":
		screen = ExpeditionScreen.new()
	else:
		screen = ModeScreen.new()
		screen.mode = current_mode
	screen.continue_pressed.connect(_on_continue_pressed)
	add_child(screen)


func _on_continue_pressed() -> void:
	change_mode(NEXT_MODE[current_mode])
