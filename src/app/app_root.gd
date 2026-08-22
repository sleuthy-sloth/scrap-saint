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

var current_mode: StringName = &"boot"


func _ready() -> void:
	assert(VALID_MODES.has(current_mode), "AppRoot initial mode must be one of the valid modes.")


func change_mode(next_mode: StringName) -> void:
	if next_mode == current_mode:
		return
	assert(VALID_MODES.has(next_mode), "AppRoot change_mode called with invalid mode: %s" % next_mode)
	current_mode = next_mode
	mode_changed.emit(current_mode)
