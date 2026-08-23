class_name WorkshopController
extends Node

signal session_changed
signal overlay_changed

var session: WorkshopSession


func start(new_session: WorkshopSession) -> void:
	session = new_session


func try_execute(command: WorkshopCommand) -> Error:
	if session == null:
		return ERR_UNAVAILABLE
	var err: Error = session.execute(command)
	if err == OK:
		session_changed.emit()
		overlay_changed.emit()
	return err


func try_undo() -> Error:
	if session == null:
		return ERR_UNAVAILABLE
	var err: Error = session.undo()
	if err == OK:
		session_changed.emit()
		overlay_changed.emit()
	return err


func try_redo() -> Error:
	if session == null:
		return ERR_UNAVAILABLE
	var err: Error = session.redo()
	if err == OK:
		session_changed.emit()
		overlay_changed.emit()
	return err


func get_overlay_report() -> BuildReport:
	if session == null:
		return BuildReport.new()
	return session.overlay_report()


func get_overlay_snapshot() -> Dictionary:
	if session == null:
		return {}
	return session.overlay_snapshot()
