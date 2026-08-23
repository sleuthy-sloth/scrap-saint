class_name HeatSolver
extends RefCounted

const CONDUCTANCE: float = 0.5

var _catalog: PartCatalog


func _init(catalog_ref: PartCatalog) -> void:
	_catalog = catalog_ref


func step(graph: AssemblyGraph, temperatures: Dictionary, delta: float) -> Dictionary:
	var next: Dictionary = {}
	var capacities: Dictionary[StringName, float] = {}
	var generations: Dictionary[StringName, float] = {}
	var participating: Dictionary[StringName, bool] = {}

	for record_id: StringName in graph.nodes.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null:
			continue
		if definition.heat_capacity > 0.0:
			participating[record_id] = true
			capacities[record_id] = definition.heat_capacity
			generations[record_id] = definition.heat_generation
			next[record_id] = float(temperatures.get(record_id, 0.0))

	var flows: Dictionary = {}
	for a_id: StringName in graph.nodes.keys():
		if not participating.has(a_id):
			continue
		var a_node: AssemblyNode = graph.nodes[a_id]
		for b_id: StringName in a_node.links.values():
			if not participating.has(b_id):
				continue
			if String(a_id) >= String(b_id):
				continue

			var t_a: float = next[a_id]
			var t_b: float = next[b_id]
			var c_a: float = capacities[a_id]
			var c_b: float = capacities[b_id]
			var min_capacity: float = minf(c_a, c_b)
			var energy_flow: float = CONDUCTANCE * delta * (t_a - t_b) * min_capacity
			var max_energy: float = 0.5 * minf(t_a * c_a, t_b * c_b)
			energy_flow = clampf(energy_flow, -max_energy, max_energy)

			flows[[a_id, b_id]] = energy_flow

	for key: Array in flows.keys():
		var a_id: StringName = key[0]
		var b_id: StringName = key[1]
		var flow: float = flows[key]
		next[a_id] -= flow / capacities[a_id]
		next[b_id] += flow / capacities[b_id]

	for record_id: StringName in participating.keys():
		var capacity: float = capacities[record_id]
		var generation: float = generations[record_id]
		next[record_id] += generation * delta / capacity
		if next[record_id] < 0.0:
			next[record_id] = 0.0

	return next
