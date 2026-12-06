class_name ModeScreen
extends Control

signal continue_pressed

var mode: StringName = &""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column: VBoxContainer = VBoxContainer.new()
	center.add_child(column)

	var title: Label = Label.new()
	title.text = "%s (stub)" % String(mode).capitalize()
	column.add_child(title)

	var button: Button = Button.new()
	button.text = "Continue"
	button.pressed.connect(_on_button_pressed)
	column.add_child(button)


func _on_button_pressed() -> void:
	continue_pressed.emit()
