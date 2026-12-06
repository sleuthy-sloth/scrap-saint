class_name RouteCatalog
extends RefCounted

## Loads every authored route chunk for the Ash Basin.

const ROUTE_DIR: String = "res://content/routes/ash_basin"


static func load_chunks() -> Array[RouteChunkDefinition]:
	var result: Array[RouteChunkDefinition] = []
	var dir: DirAccess = DirAccess.open(ROUTE_DIR)
	if dir == null:
		return result
	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while entry_name != "":
		if entry_name.ends_with(".tres"):
			var chunk: RouteChunkDefinition = load(ROUTE_DIR.path_join(entry_name))
			if chunk != null:
				result.append(chunk)
		entry_name = dir.get_next()
	dir.list_dir_end()
	return result
