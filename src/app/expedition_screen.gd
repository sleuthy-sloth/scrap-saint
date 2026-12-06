class_name ExpeditionScreen
extends Node3D

## The expedition mode: a greybox arena with the Saint, its threats, salvage and the
## extraction point, drawn from ExpeditionRun. Presentation only; the rules live in
## ExpeditionRun and what it uses. Keys: W A S D move, F fire, E salvage, X extract.

signal continue_pressed

const CAMPAIGN_SEED: int = 445
const ROUTE_ID: StringName = &"rail_cut"
const PROFILE: StringName = &"tracked"
const CAMERA_OFFSET: Vector3 = Vector3(20.0, 20.0, 20.0)
const GROUND_Y: float = -1.5
const FLOOR_COLOR: Color = Color(0.32, 0.30, 0.28)
const THREAT_COLOR: Color = Color(0.75, 0.2, 0.2)
const TELEGRAPH_COLOR: Color = Color(0.95, 0.85, 0.2)
const PICKUP_COLOR: Color = Color(0.3, 0.8, 0.35)
const EXTRACT_COLOR: Color = Color(0.3, 0.5, 0.9)
const HAZARD_COLOR: Color = Color(0.9, 0.5, 0.1)
const GUARDIAN_COLOR: Color = Color(0.55, 0.3, 0.75)

var mode: StringName = &"expedition"
var run: ExpeditionRun

var _saint_root: Node3D
var _camera: Camera3D
var _part_nodes: Dictionary[StringName, MeshInstance3D] = {}
var _threat_nodes: Array[MeshInstance3D] = []
var _pickup_nodes: Array[MeshInstance3D] = []
var _guardian_node: MeshInstance3D
var _status_label: Label
var _log_label: Label
var _continue_button: Button


func _ready() -> void:
	var chunks: Array[RouteChunkDefinition] = RouteCatalog.load_chunks()
	var plan: ExpeditionPlan = ExpeditionAssembler.new(chunks).build(ROUTE_ID, CAMPAIGN_SEED, 0, PROFILE)
	run = ExpeditionRun.new(StarterBuild.graph(), StarterBuild.catalog(), chunks, plan.chunk_ids, CAMPAIGN_SEED)
	_build_world()
	_build_hud()
	_refresh()


func _process(delta: float) -> void:
	var forward: Vector3 = Vector3(-1.0, 0.0, -1.0).normalized()
	var right: Vector3 = Vector3(1.0, 0.0, -1.0).normalized()
	var move: Vector3 = Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move += forward
	if Input.is_key_pressed(KEY_S):
		move -= forward
	if Input.is_key_pressed(KEY_D):
		move += right
	if Input.is_key_pressed(KEY_A):
		move -= right
	run.focus_held = Input.is_key_pressed(KEY_SPACE)
	run.tick(delta, move)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			run.active_group = int(key.keycode) - int(KEY_1)
		KEY_F:
			run.fire()
		KEY_V:
			run.vent()
		KEY_J:
			if run.cargo.size() > 0:
				run.jettison(run.cargo[run.cargo.size() - 1])
		KEY_R:
			run.field_repair("repair")
		KEY_B:
			run.field_repair("brace")
		KEY_P:
			run.present_plate()
		KEY_E:
			run.pickup()
		KEY_X:
			run.try_extract()


func _build_world() -> void:
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(light)

	var floor_node: MeshInstance3D = _box_node(Vector3(90.0, 0.2, 40.0), FLOOR_COLOR)
	floor_node.position = Vector3(20.0, GROUND_Y - 0.1, 0.0)
	add_child(floor_node)

	var marker: MeshInstance3D = _box_node(Vector3(3.0, 0.1, 3.0), EXTRACT_COLOR)
	marker.position = Vector3(run.extraction_position.x, GROUND_Y + 0.05, run.extraction_position.z)
	add_child(marker)

	for zone: Dictionary in run.hazards:
		var definition: HazardDefinition = zone["definition"]
		var spot: Vector3 = zone["position"]
		var hazard_node: MeshInstance3D = _box_node(Vector3(definition.radius * 2.0, 0.2, definition.radius * 2.0), HAZARD_COLOR)
		hazard_node.position = Vector3(spot.x, GROUND_Y + 0.05, spot.z)
		add_child(hazard_node)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 22.0
	_camera.current = true
	add_child(_camera)

	_saint_root = Node3D.new()
	add_child(_saint_root)
	var graph: AssemblyGraph = run.saint.graph
	for record_id: StringName in graph.nodes.keys():
		var node: AssemblyNode = graph.nodes[record_id]
		var definition: PartDefinition = run.catalog.get_definition(node.part_id)
		var part: MeshInstance3D = PartVisual.make(definition)
		part.transform = node.transform
		_saint_root.add_child(part)
		_part_nodes[record_id] = part

	for _threat: ThreatController in run.threats:
		var threat_node: MeshInstance3D = _box_node(Vector3(1.5, 1.5, 1.5), THREAT_COLOR)
		add_child(threat_node)
		_threat_nodes.append(threat_node)

	if run.guardian != null:
		_guardian_node = _box_node(Vector3(3.0, 3.0, 3.0), GUARDIAN_COLOR)
		add_child(_guardian_node)

	for _pickup: Dictionary in run.pickups:
		var pickup_node: MeshInstance3D = _box_node(Vector3(0.6, 0.6, 0.6), PICKUP_COLOR)
		add_child(pickup_node)
		_pickup_nodes.append(pickup_node)


func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(16.0, 16.0)
	layer.add_child(column)

	_status_label = Label.new()
	column.add_child(_status_label)

	var controls: Label = Label.new()
	controls.text = "W A S D move   1 2 3 group   F fire   V vent   J jettison   R repair   B brace   P plate   Space focus   E salvage   X extract"
	column.add_child(controls)

	_log_label = Label.new()
	column.add_child(_log_label)

	_continue_button = Button.new()
	_continue_button.text = "Continue"
	_continue_button.visible = false
	_continue_button.pressed.connect(_on_continue_pressed)
	column.add_child(_continue_button)


func _refresh() -> void:
	var saint_pos: Vector3 = run.saint_position
	_saint_root.position = Vector3(saint_pos.x, GROUND_Y + 1.5, saint_pos.z)
	_camera.position = _saint_root.position + CAMERA_OFFSET
	_camera.look_at(_saint_root.position, Vector3.UP)
	_refresh_parts()
	_refresh_threats()
	_refresh_pickups()
	_refresh_guardian()
	_refresh_hud()


func _refresh_guardian() -> void:
	if _guardian_node == null:
		return
	_guardian_node.visible = run.guardian != null and run.guardian.is_active()
	if _guardian_node.visible:
		var spot: Vector3 = run.guardian.world_position
		_guardian_node.position = Vector3(spot.x, GROUND_Y + 1.5, spot.z)


func _refresh_parts() -> void:
	var graph: AssemblyGraph = run.saint.graph
	for record_id: StringName in _part_nodes.keys():
		if not graph.nodes.has(record_id):
			_part_nodes[record_id].queue_free()
			_part_nodes.erase(record_id)
		else:
			var disabled: bool = run.saint.damage.is_disabled(record_id)
			PartVisual.set_disabled(_part_nodes[record_id], disabled)
			PartVisual.set_marked(_part_nodes[record_id], record_id == run.marked_part, disabled)


func _refresh_threats() -> void:
	for index: int in range(run.threats.size()):
		var threat: ThreatController = run.threats[index]
		var node: MeshInstance3D = _threat_nodes[index]
		node.visible = threat.is_alive()
		node.position = Vector3(threat.world_position.x, GROUND_Y + 0.75, threat.world_position.z)
		var surface: StandardMaterial3D = node.material_override as StandardMaterial3D
		surface.albedo_color = TELEGRAPH_COLOR if threat.state == ThreatController.State.TELEGRAPH else THREAT_COLOR


func _refresh_pickups() -> void:
	for index: int in range(run.pickups.size()):
		var item: Dictionary = run.pickups[index]
		var node: MeshInstance3D = _pickup_nodes[index]
		var spot: Vector3 = item["position"]
		node.visible = not bool(item["taken"])
		node.position = Vector3(spot.x, GROUND_Y + 0.3, spot.z)


func _refresh_hud() -> void:
	var heart: float = run.saint.damage.integrity_of(StarterBuild.HEART_ID)
	var snapshot: NetworkSnapshot = run.saint.power.snapshot
	_status_label.text = "Heart %d   Power margin %.1f   Heat %d   Cargo %.1f   Group %d   %s" % [
		roundi(heart), snapshot.supply - snapshot.demand, roundi(run.saint.hottest_heat()), run.cargo_mass(), run.active_group + 1, _status_text(),
	]
	_log_label.text = "\n".join(run.recent_messages(6))
	_continue_button.visible = run.status != ExpeditionRun.Status.ACTIVE


func _status_text() -> String:
	match run.status:
		ExpeditionRun.Status.EXTRACTED:
			return "Extracted"
		ExpeditionRun.Status.DEFEATED:
			return "Disabled, %d parts recovered" % run.recovered.size()
	return "Under way"


func _box_node(size: Vector3, color: Color) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.material_override = PartVisual.solid_material(color)
	return node


func _on_continue_pressed() -> void:
	continue_pressed.emit()
