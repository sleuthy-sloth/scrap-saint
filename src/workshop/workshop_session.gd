class_name WorkshopSession
extends RefCounted

var graph: AssemblyGraph
var catalog: PartCatalog
var validator: BuildValidator
var undo_stack: Array[WorkshopCommand] = []
var redo_stack: Array[WorkshopCommand] = []


func _init(graph_ref: AssemblyGraph, catalog_ref: PartCatalog) -> void:
	graph = graph_ref
	catalog = catalog_ref
	validator = BuildValidator.new(catalog_ref)


func execute(command: WorkshopCommand) -> Error:
	var err: Error = command.apply(graph)
	if err == OK:
		undo_stack.append(command)
		redo_stack.clear()
	return err


func undo() -> Error:
	if undo_stack.is_empty():
		return ERR_UNAVAILABLE
	var command: WorkshopCommand = undo_stack.pop_back()
	var err: Error = command.revert(graph)
	if err == OK:
		redo_stack.append(command)
	else:
		undo_stack.append(command)
	return err


func redo() -> Error:
	if redo_stack.is_empty():
		return ERR_UNAVAILABLE
	var command: WorkshopCommand = redo_stack.pop_back()
	var err: Error = command.apply(graph)
	if err == OK:
		undo_stack.append(command)
	else:
		redo_stack.append(command)
	return err


func overlay_report() -> BuildReport:
	return validator.validate(graph)


func overlay_snapshot() -> Dictionary:
	var report: BuildReport = validator.validate(graph)
	var part_entries: Array[Dictionary] = []

	var record_ids: Array[StringName] = graph.nodes.keys()
	record_ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	for record_id: StringName in record_ids:
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = catalog.get_definition(node.part_id)
		var entry: Dictionary = {
			"record_id": record_id,
			"part_id": node.part_id,
			"family": &"",
			"display_name": "",
			"mass": 0.0,
			"integrity": 0.0,
			"power_generation": 0.0,
			"power_draw": 0.0,
			"heat_capacity": 0.0,
			"heat_generation": 0.0,
			"mobility_capacity": 0.0,
			"collision_size": Vector3.ZERO,
			"origin": node.transform.origin,
		}
		if definition != null:
			entry["family"] = definition.family
			entry["display_name"] = definition.display_name
			entry["mass"] = definition.mass
			entry["integrity"] = definition.integrity
			entry["power_generation"] = definition.power_generation
			entry["power_draw"] = definition.power_draw
			entry["heat_capacity"] = definition.heat_capacity
			entry["heat_generation"] = definition.heat_generation
			entry["mobility_capacity"] = definition.mobility_capacity
			entry["collision_size"] = definition.collision_size
		part_entries.append(entry)

	return {
		"parts": part_entries,
		"report": {
			"blockers": report.blockers.duplicate(),
			"warnings": report.warnings.duplicate(),
			"total_mass": report.total_mass,
			"center_of_mass": report.center_of_mass,
			"support_margin": report.support_margin,
			"can_deploy": report.can_deploy(),
		},
	}
