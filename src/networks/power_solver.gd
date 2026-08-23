class_name PowerSolver
extends RefCounted

var _catalog: PartCatalog


func _init(catalog_ref: PartCatalog) -> void:
	_catalog = catalog_ref


func solve(graph: AssemblyGraph, priorities: Dictionary) -> NetworkSnapshot:
	var snapshot: NetworkSnapshot = NetworkSnapshot.new()

	var generator_ids: Array[StringName] = []
	var networked: Dictionary[StringName, bool] = {}

	for record_id: StringName in graph.nodes.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null:
			continue
		if definition.power_generation > 0.0:
			generator_ids.append(record_id)
			snapshot.supply += definition.power_generation
			networked[record_id] = true

	var frontier: Array[StringName] = generator_ids.duplicate()
	while not frontier.is_empty():
		var current_id: StringName = frontier.pop_front()
		var current_node: AssemblyNode = graph.nodes[current_id]
		for neighbor_id: StringName in current_node.links.values():
			if not networked.has(neighbor_id):
				networked[neighbor_id] = true
				frontier.append(neighbor_id)

	var consumer_draws: Dictionary[StringName, float] = {}
	for record_id: StringName in networked.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null:
			continue
		if definition.power_draw > 0.0 and definition.power_generation <= 0.0:
			consumer_draws[record_id] = definition.power_draw
			snapshot.demand += definition.power_draw

	for record_id: StringName in graph.nodes.keys():
		if not networked.has(record_id):
			snapshot.isolated.append(record_id)

	var demand_remaining: float = snapshot.demand
	var shed_set: Dictionary[StringName, bool] = {}
	print("DEBUG power: supply=", snapshot.supply, " demand=", snapshot.demand, " consumers=", consumer_draws.keys())
	if demand_remaining >= snapshot.supply:
		var candidates: Array[Dictionary] = []
		for record_id: StringName in consumer_draws.keys():
			var node: AssemblyNode = graph.nodes[record_id]
			var priority: int = priorities.get(node.part_id, 1000)
			candidates.append({
				"record_id": record_id,
				"draw": consumer_draws[record_id],
				"priority": priority,
			})

		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["priority"] != b["priority"]:
				return a["priority"] > b["priority"]
			return String(a["record_id"]) > String(b["record_id"])
		)

		print("DEBUG power candidates before sort: ", candidates)
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["priority"] != b["priority"]:
				return a["priority"] > b["priority"]
			return String(a["record_id"]) > String(b["record_id"])
		)
		print("DEBUG power candidates after sort: ", candidates)
		for candidate: Dictionary in candidates:
			if demand_remaining <= snapshot.supply:
				break
			var record_id: StringName = candidate["record_id"]
			print("DEBUG power shedding: ", record_id)
			shed_set[record_id] = true
			demand_remaining -= candidate["draw"]

	for record_id: StringName in generator_ids:
		snapshot.active.append(record_id)
	for record_id: StringName in consumer_draws.keys():
		if not shed_set.has(record_id):
			snapshot.active.append(record_id)

	snapshot.active.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for record_id: StringName in shed_set.keys():
		snapshot.shed.append(record_id)
	snapshot.shed.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	snapshot.isolated.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	return snapshot
