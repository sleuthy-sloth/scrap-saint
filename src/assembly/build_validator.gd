class_name BuildValidator
extends RefCounted

const REQUIRED_ROLES: Array[StringName] = [&"heart", &"pilot_capsule", &"recovery_beacon"]

var _catalog: PartCatalog


func _init(catalog_ref: PartCatalog) -> void:
	_catalog = catalog_ref


func validate(graph: AssemblyGraph) -> BuildReport:
	var report: BuildReport = BuildReport.new()
	var definitions_by_record: Dictionary[StringName, PartDefinition] = {}

	_pass_ownership(graph, report, definitions_by_record)
	_pass_required_roles(graph, report, definitions_by_record)
	_pass_connectivity(graph, report, definitions_by_record)
	_pass_overlap(graph, report, definitions_by_record)
	_pass_mobility(graph, report, definitions_by_record)
	_pass_power(graph, report, definitions_by_record)

	_finalize_report(report)
	return report


func validate_with_inventory(graph: AssemblyGraph, inventory: Array[PartRecord]) -> BuildReport:
	var report: BuildReport = validate(graph)
	for record: PartRecord in inventory:
		if graph.nodes.has(record.record_id):
			report.blockers.append("duplicate ownership: %s" % record.record_id)
	_finalize_report(report)
	return report


func _pass_ownership(
	graph: AssemblyGraph,
	report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	for record_id: StringName in graph.nodes.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null:
			report.blockers.append("unknown part definition: %s" % node.part_id)
		else:
			definitions_by_record[record_id] = definition


func _pass_required_roles(
	graph: AssemblyGraph,
	report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	var present_roles: Dictionary[StringName, bool] = {}
	for definition: PartDefinition in definitions_by_record.values():
		if not definition.required_role.is_empty():
			present_roles[definition.required_role] = true

	for role: StringName in REQUIRED_ROLES:
		if not present_roles.has(role):
			report.blockers.append("missing required part: %s" % role)


func _pass_connectivity(
	graph: AssemblyGraph,
	report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	var heart_id: StringName = &""
	for record_id: StringName in definitions_by_record.keys():
		var definition: PartDefinition = definitions_by_record[record_id]
		if definition.required_role == &"heart":
			heart_id = record_id
			break

	if heart_id.is_empty():
		return

	var visited: Dictionary[StringName, bool] = {}
	var frontier: Array[StringName] = [heart_id]
	while not frontier.is_empty():
		var current_id: StringName = frontier.pop_back()
		if visited.has(current_id):
			continue
		visited[current_id] = true
		var node: AssemblyNode = graph.nodes[current_id]
		for neighbor_id: StringName in node.links.values():
			if not visited.has(neighbor_id):
				frontier.append(neighbor_id)

	for record_id: StringName in graph.nodes.keys():
		if not visited.has(record_id):
			report.blockers.append("disconnected part: %s" % record_id)


func _pass_overlap(
	graph: AssemblyGraph,
	_report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	var record_ids: Array[StringName] = definitions_by_record.keys()
	record_ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	var bounds: Dictionary[StringName, Dictionary] = {}
	for record_id: StringName in record_ids:
		bounds[record_id] = _compute_bounds(graph.nodes[record_id], definitions_by_record[record_id])

	for i: int in range(record_ids.size()):
		var a_id: StringName = record_ids[i]
		var a: Dictionary = bounds[a_id]
		for j: int in range(i + 1, record_ids.size()):
			var b_id: StringName = record_ids[j]
			var b: Dictionary = bounds[b_id]
			if _aabbs_overlap(a, b):
				_report.blockers.append("overlapping parts: %s / %s" % [a_id, b_id])


func _pass_mobility(
	graph: AssemblyGraph,
	report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	var total_mass: float = 0.0
	var total_capacity: float = 0.0
	var weighted_origin: Vector3 = Vector3.ZERO
	var support_points: Array[Vector2] = []

	for record_id: StringName in graph.nodes.keys():
		if not definitions_by_record.has(record_id):
			continue
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = definitions_by_record[record_id]
		total_mass += definition.mass
		total_capacity += definition.mobility_capacity
		weighted_origin += node.transform.origin * definition.mass
		if definition.mobility_capacity > 0.0:
			_append_support_points(node, definition, support_points)

	report.total_mass = total_mass
	if total_mass > 0.0:
		report.center_of_mass = weighted_origin / total_mass
	else:
		report.center_of_mass = Vector3.ZERO

	if total_mass > 0.0 and total_capacity < total_mass:
		report.blockers.append(
			"unsupported mass: %.1f exceeds capacity %.1f" % [total_mass, total_capacity]
		)

	report.support_margin = _compute_support_margin(report.center_of_mass, support_points)
	if total_mass > 0.0 and report.support_margin < 0.5:
		report.warnings.append("poor support margin: %.1f" % report.support_margin)


func _pass_power(
	graph: AssemblyGraph,
	report: BuildReport,
	definitions_by_record: Dictionary[StringName, PartDefinition]
) -> void:
	var total_generation: float = 0.0
	var total_draw: float = 0.0

	for record_id: StringName in graph.nodes.keys():
		if not definitions_by_record.has(record_id):
			continue
		var definition: PartDefinition = definitions_by_record[record_id]
		total_generation += definition.power_generation
		total_draw += definition.power_draw

	if total_draw > total_generation:
		report.blockers.append(
			"startup power deficit: demand %.1f exceeds supply %.1f" % [total_draw, total_generation]
		)


func _finalize_report(report: BuildReport) -> void:
	report.blockers = _sorted_unique(report.blockers)
	report.warnings = _sorted_unique(report.warnings)


func _compute_bounds(node: AssemblyNode, definition: PartDefinition) -> Dictionary:
	var half_size: Vector3 = definition.collision_size * 0.5
	var basis: Basis = node.transform.basis
	var half_extents: Vector3 = basis.x.abs() * half_size.x + basis.y.abs() * half_size.y + basis.z.abs() * half_size.z
	return {
		"min": node.transform.origin - half_extents,
		"max": node.transform.origin + half_extents,
	}


func _aabbs_overlap(a: Dictionary, b: Dictionary) -> bool:
	return (
		a["min"].x < b["max"].x and a["max"].x > b["min"].x
		and a["min"].y < b["max"].y and a["max"].y > b["min"].y
		and a["min"].z < b["max"].z and a["max"].z > b["min"].z
	)


func _append_support_points(
	node: AssemblyNode,
	definition: PartDefinition,
	support_points: Array[Vector2]
) -> void:
	# The support polygon is formed by the ground footprints of active mobility
	# parts (GDD 4.6). Footprint corners come from the part's world AABB, which
	# conservatively covers rotated shapes; point-like parts fall back to origin.
	if definition.collision_size == Vector3.ZERO:
		support_points.append(Vector2(node.transform.origin.x, node.transform.origin.z))
		return
	var bounds: Dictionary = _compute_bounds(node, definition)
	var min_bounds: Vector3 = bounds["min"]
	var max_bounds: Vector3 = bounds["max"]
	support_points.append(Vector2(min_bounds.x, min_bounds.z))
	support_points.append(Vector2(max_bounds.x, min_bounds.z))
	support_points.append(Vector2(max_bounds.x, max_bounds.z))
	support_points.append(Vector2(min_bounds.x, max_bounds.z))


func _compute_support_margin(center_of_mass: Vector3, support_points: Array[Vector2]) -> float:
	if support_points.is_empty():
		return 0.0

	var com_xz: Vector2 = Vector2(center_of_mass.x, center_of_mass.z)
	var hull: Array[Vector2] = _convex_hull(support_points)
	if hull.size() == 1:
		return -(com_xz - hull[0]).length()
	if hull.size() == 2:
		return -_distance_to_segment(com_xz, hull[0], hull[1])

	# Normalize winding to counter-clockwise so the interior lies to the left
	# of every directed edge and signed distances are positive inside the hull.
	if _signed_area(hull) < 0.0:
		hull.reverse()

	var margin: float = INF
	for i: int in range(hull.size()):
		var a: Vector2 = hull[i]
		var b: Vector2 = hull[(i + 1) % hull.size()]
		var edge: Vector2 = b - a
		var edge_length: float = edge.length()
		if edge_length == 0.0:
			continue
		var signed_distance: float = edge.cross(com_xz - a) / edge_length
		margin = min(margin, signed_distance)

	return margin if margin != INF else 0.0


func _signed_area(hull: Array[Vector2]) -> float:
	var area: float = 0.0
	for i: int in range(hull.size()):
		var a: Vector2 = hull[i]
		var b: Vector2 = hull[(i + 1) % hull.size()]
		area += a.cross(b)
	return area * 0.5


func _distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var length_squared: float = ab.length_squared()
	if length_squared == 0.0:
		return (point - a).length()
	var t: float = clampf((point - a).dot(ab) / length_squared, 0.0, 1.0)
	return (point - (a + ab * t)).length()


func _convex_hull(points: Array[Vector2]) -> Array[Vector2]:
	if points.size() <= 1:
		return points.duplicate()

	var unique_points: Array[Vector2] = []
	var seen: Dictionary = {}
	for point: Vector2 in points:
		var key: String = "%f,%f" % [point.x, point.y]
		if seen.has(key):
			continue
		seen[key] = true
		unique_points.append(point)

	if unique_points.size() == 1:
		return unique_points

	var start: Vector2 = unique_points[0]
	for point: Vector2 in unique_points:
		if point.x < start.x or (is_equal_approx(point.x, start.x) and point.y < start.y):
			start = point

	var hull: Array[Vector2] = []
	var current: Vector2 = start
	while true:
		hull.append(current)
		var next: Vector2 = unique_points[0]
		for point: Vector2 in unique_points:
			if point == current:
				continue
			if next == current:
				next = point
				continue
			var cross: float = (next - current).cross(point - current)
			if cross > 0.0:
				next = point
			elif is_equal_approx(cross, 0.0):
				if (point - current).length_squared() > (next - current).length_squared():
					next = point
		if next == start:
			break
		current = next

	return hull


func _sorted_unique(items: Array[String]) -> Array[String]:
	items.sort()
	var result: Array[String] = []
	var last: String = ""
	for item: String in items:
		if result.is_empty() or item != last:
			result.append(item)
			last = item
	return result
