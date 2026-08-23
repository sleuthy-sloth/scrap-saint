class_name PartCatalog
extends RefCounted

var _definitions: Dictionary[StringName, PartDefinition] = {}


func register(definition: PartDefinition) -> Error:
	if definition == null:
		return ERR_INVALID_DATA
	if definition.id.is_empty():
		return ERR_INVALID_DATA
	if _definitions.has(definition.id):
		return ERR_INVALID_DATA
	_definitions[definition.id] = definition
	return OK


func has(part_id: StringName) -> bool:
	return _definitions.has(part_id)


func get_definition(part_id: StringName) -> PartDefinition:
	return _definitions.get(part_id, null)


func part_ids() -> Array[StringName]:
	var ids: Array[StringName] = _definitions.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
