class_name BuildReport
extends RefCounted

var blockers: Array[String] = []
var warnings: Array[String] = []
var total_mass: float = 0.0
var center_of_mass: Vector3 = Vector3.ZERO
var support_margin: float = 0.0


func can_deploy() -> bool:
	return blockers.is_empty()
