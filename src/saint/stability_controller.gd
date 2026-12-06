class_name StabilityController
extends RefCounted

## Mass, balance and stumble (spec §4.6). The support polygon is the convex hull of the
## ground projection of every active mobility part's collision box; the centre of mass
## is the mass-weighted average of every installed part. The margin between the two sets
## the stumble threshold: recoil, collisions and sharp turns raise the disturbance, and
## a Saint whose disturbance crosses the threshold stumbles and loses its footing for a
## moment. Every magnitude lives here, so balance stays data.

const REFERENCE_MASS: float = 40.0
const STUMBLE_BASE_THRESHOLD: float = 3.0
const REFERENCE_MARGIN: float = 1.5
const MIN_MARGIN_FACTOR: float = 0.25
const MAX_MARGIN_FACTOR: float = 3.0
const DISTURBANCE_DECAY_PER_SECOND: float = 0.8
const SHARP_TURN_ANGLE: float = PI * 0.5
const TURN_DISTURBANCE: float = 1.0
const STUMBLE_SECONDS: float = 1.2
const NO_SUPPORT_MARGIN: float = -1000000.0

var _graph: AssemblyGraph
var _catalog: PartCatalog
var _is_disabled: Callable
var _snapshot: NetworkSnapshot = null
var _disturbance: float = 0.0
var _stumble_left: float = 0.0
var _last_move: Vector3 = Vector3.ZERO


func _init(graph_ref: AssemblyGraph, catalog_ref: PartCatalog, is_disabled: Callable = Callable()) -> void:
	_graph = graph_ref
	_catalog = catalog_ref
	_is_disabled = is_disabled


func update_snapshot(snapshot: NetworkSnapshot) -> void:
	_snapshot = snapshot


func total_mass() -> float:
	var mass: float = 0.0
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition != null:
			mass += definition.mass
	return mass


func center_of_mass() -> Vector2:
	var mass: float = 0.0
	var sum: Vector2 = Vector2.ZERO
	for record_id: StringName in _graph.nodes.keys():
		var definition: PartDefinition = _catalog.get_definition(_graph.nodes[record_id].part_id)
		if definition == null:
			continue
		var origin: Vector3 = _graph.nodes[record_id].transform.origin
		mass += definition.mass
		sum += Vector2(origin.x, origin.z) * definition.mass
	if mass <= 0.0:
		return Vector2.ZERO
	return sum / mass


func support_polygon() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for record_id: StringName in _graph.nodes.keys():
		if not _is_supporting(record_id):
			continue
		var node: AssemblyNode = _graph.nodes[record_id]
		var definition: PartDefinition = _catalog.get_definition(node.part_id)
		if definition == null or definition.mobility_capacity <= 0.0:
			continue
		var half: Vector3 = definition.collision_size * 0.5
		var axes: Basis = node.transform.basis
		var extents: Vector3 = axes.x.abs() * half.x + axes.y.abs() * half.y + axes.z.abs() * half.z
		var center: Vector3 = node.transform.origin
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				points.append(Vector2(center.x + extents.x * sx, center.z + extents.z * sz))
	return _convex_hull(points)


func support_margin() -> float:
	var hull: PackedVector2Array = support_polygon()
	if hull.is_empty():
		return NO_SUPPORT_MARGIN
	if hull.size() < 3:
		return 0.0
	var com: Vector2 = center_of_mass()
	var reference: Vector2 = Vector2.ZERO
	for point: Vector2 in hull:
		reference += point
	reference /= float(hull.size())
	var margin: float = INF
	for index: int in range(hull.size()):
		var a: Vector2 = hull[index]
		var b: Vector2 = hull[(index + 1) % hull.size()]
		margin = minf(margin, _signed_distance(com, a, b, reference))
	return margin


func stumble_threshold() -> float:
	var factor: float = clampf(support_margin() / REFERENCE_MARGIN, MIN_MARGIN_FACTOR, MAX_MARGIN_FACTOR)
	return STUMBLE_BASE_THRESHOLD * factor


func apply_impulse(impulse: Vector3) -> void:
	_disturbance += impulse.length() * REFERENCE_MASS / maxf(REFERENCE_MASS, total_mass())


func tick(delta: float, move: Vector3) -> bool:
	var stumbled: bool = false
	_disturbance = maxf(0.0, _disturbance - DISTURBANCE_DECAY_PER_SECOND * delta)
	if _stumble_left > 0.0:
		_stumble_left = maxf(0.0, _stumble_left - delta)
	elif _is_sharp_turn(move):
		_disturbance += TURN_DISTURBANCE * REFERENCE_MASS / maxf(REFERENCE_MASS, total_mass())
	if _stumble_left <= 0.0 and _disturbance >= stumble_threshold():
		_stumble_left = STUMBLE_SECONDS
		_disturbance = 0.0
		stumbled = true
	_last_move = move
	return stumbled


func is_stumbling() -> bool:
	return _stumble_left > 0.0


func disturbance() -> float:
	return _disturbance


func _is_sharp_turn(move: Vector3) -> bool:
	var previous: Vector2 = Vector2(_last_move.x, _last_move.z)
	var current: Vector2 = Vector2(move.x, move.z)
	if previous.length() < 0.0001 or current.length() < 0.0001:
		return false
	return absf(previous.angle_to(current)) >= SHARP_TURN_ANGLE


func _is_supporting(record_id: StringName) -> bool:
	if not _is_active(record_id):
		return false
	if _snapshot != null:
		if _snapshot.isolated.has(record_id) or _snapshot.shed.has(record_id):
			return false
	return true


func _is_active(record_id: StringName) -> bool:
	if not _is_disabled.is_valid():
		return true
	return not bool(_is_disabled.call(record_id))


static func _convex_hull(points: PackedVector2Array) -> PackedVector2Array:
	var unique: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		if not unique.has(point):
			unique.append(point)
	if unique.size() <= 2:
		return unique
	var start: int = 0
	for index: int in range(unique.size()):
		if unique[index].y < unique[start].y or (is_equal_approx(unique[index].y, unique[start].y) and unique[index].x < unique[start].x):
			start = index
	var hull: PackedVector2Array = PackedVector2Array()
	var current: int = start
	while true:
		hull.append(unique[current])
		var next: int = -1
		for candidate: int in range(unique.size()):
			if candidate == current:
				continue
			if next == -1:
				next = candidate
				continue
			var cross: float = (unique[next] - unique[current]).cross(unique[candidate] - unique[current])
			var candidate_distance: float = unique[current].distance_squared_to(unique[candidate])
			var next_distance: float = unique[current].distance_squared_to(unique[next])
			if cross < 0.0 or (is_zero_approx(cross) and candidate_distance > next_distance):
				next = candidate
		if next == start or hull.size() > unique.size():
			break
		current = next
	return hull


static func _signed_distance(point: Vector2, a: Vector2, b: Vector2, inside_reference: Vector2) -> float:
	var edge: Vector2 = b - a
	if edge.length() < 0.0001:
		return point.distance_to(a)
	var normal: Vector2 = Vector2(edge.y, -edge.x)
	if normal.dot(inside_reference - a) < 0.0:
		normal = -normal
	return normal.normalized().dot(point - a)
