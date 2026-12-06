class_name ExpeditionRun
extends RefCounted

## One expedition: the Saint, its threats, salvage and extraction point, advanced a tick
## at a time. Pure logic in arena space. Presentation reads the public state and calls
## tick, fire, pickup and try_extract. The Saint's parts sit at saint_position plus their
## local transform.

enum Status { ACTIVE, EXTRACTED, DEFEATED }

const WALK_SPEED: float = 6.0
const PICKUP_RANGE: float = 2.0
const EXTRACT_RANGE: float = 2.5
const WEAPON_ID: StringName = &"rivet_1"
const WEAPON_PART_ID: StringName = &"rivet_gun"
const THREAT_DIR: String = "res://content/threats/ash_basin/"
const MESSAGE_LIMIT: int = 24

var status: Status = Status.ACTIVE
var saint: SaintRuntime
var catalog: PartCatalog
var saint_position: Vector3 = Vector3.ZERO
var extraction_position: Vector3 = Vector3.ZERO
var threats: Array[ThreatController] = []
var pickups: Array[Dictionary] = []
var cargo: Array[StringName] = []
var recovered: Array[StringName] = []
var messages: Array[String] = []

var _campaign_seed: int = 0
var _cooldown: float = 0.0
var _events_seen: int = 0


func _init(graph: AssemblyGraph, catalog_ref: PartCatalog, chunks: Array[RouteChunkDefinition], chunk_ids: Array[StringName], campaign_seed: int) -> void:
	catalog = catalog_ref
	saint = SaintRuntime.new(graph, catalog_ref)
	_campaign_seed = campaign_seed
	for index: int in range(chunk_ids.size()):
		var chunk: RouteChunkDefinition = _find_chunk(chunks, chunk_ids[index])
		if chunk == null:
			continue
		if index == 0:
			saint_position = chunk.arena_origin
		if index == chunk_ids.size() - 1:
			extraction_position = chunk.arena_origin
		_spawn(chunk)


func tick(delta: float, move: Vector3) -> void:
	if status != Status.ACTIVE:
		return
	var snapshot: NetworkSnapshot = saint.power.snapshot
	saint.mobility.update_snapshot(snapshot)
	var plan: Dictionary = saint.mobility.plan({"direction": move, "sprint": false})
	if move.length() > 0.0 and bool(plan["feasible"]):
		saint_position += move.normalized() * WALK_SPEED * float(plan["speed_scale"]) * delta
	_cooldown = maxf(0.0, _cooldown - delta)
	for threat: ThreatController in threats:
		for event: Dictionary in threat.step(delta, saint_position):
			_on_threat_event(threat, event)
	_collect_damage_messages()
	if not _has_mobility():
		_enter_defeat()


func fire() -> Dictionary:
	if status != Status.ACTIVE:
		return {"ok": false, "reason": "the run is over"}
	if _cooldown > 0.0:
		return {"ok": false, "reason": "cooling down"}
	var target: ThreatController = _nearest_alive_threat()
	if target == null:
		return {"ok": false, "reason": "no target"}
	var result: Dictionary = FiringArc.check(saint.graph, catalog, WEAPON_ID, target.world_position - saint_position)
	if not bool(result["ok"]):
		_log("Rivet Gun holds fire: %s" % result["reason"])
		return result
	var weapon: PartDefinition = catalog.get_definition(WEAPON_PART_ID)
	_cooldown = weapon.weapon_cooldown
	for event: Dictionary in target.take_damage(weapon.weapon_damage):
		_on_threat_event(target, event)
	_log("Rivet Gun hits %s" % target.definition.display_name)
	_collect_damage_messages()
	return result


func pickup() -> bool:
	if status != Status.ACTIVE:
		return false
	for item: Dictionary in pickups:
		if bool(item["taken"]):
			continue
		var spot: Vector3 = item["position"]
		if spot.distance_to(saint_position) <= PICKUP_RANGE:
			item["taken"] = true
			cargo.append(item["id"])
			_log("Salvaged %s" % String(item["id"]))
			return true
	return false


func try_extract() -> bool:
	if status != Status.ACTIVE:
		return false
	if extraction_position.distance_to(saint_position) > EXTRACT_RANGE:
		_log("Not at the extraction point")
		return false
	status = Status.EXTRACTED
	_log("Extracted with %d salvage" % cargo.size())
	return true


func recent_messages(count: int) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for index: int in range(maxi(0, messages.size() - count), messages.size()):
		result.append(messages[index])
	return result


func _spawn(chunk: RouteChunkDefinition) -> void:
	for threat_index: int in range(chunk.threat_ids.size()):
		var definition: ThreatDefinition = load(THREAT_DIR + String(chunk.threat_ids[threat_index]) + ".tres")
		var start: Vector3 = chunk.arena_origin + Vector3(3.0 * threat_index, 0.0, 5.0)
		threats.append(ThreatController.new(definition, start))
	for pickup_id: StringName in chunk.pickup_ids:
		var item: Dictionary = {
			"id": StringName("%s_%d" % [pickup_id, pickups.size()]),
			"position": chunk.arena_origin + Vector3(0.0, 0.0, -3.0),
			"taken": false,
		}
		pickups.append(item)


func _find_chunk(chunks: Array[RouteChunkDefinition], chunk_id: StringName) -> RouteChunkDefinition:
	for chunk: RouteChunkDefinition in chunks:
		if chunk.id == chunk_id:
			return chunk
	return null


func _on_threat_event(threat: ThreatController, event: Dictionary) -> void:
	var label: String = threat.definition.display_name
	match event["type"]:
		"telegraph":
			_log("%s winds up an attack" % label)
		"cancelled":
			_log("%s stands down" % label)
		"attack":
			_strike(threat, float(event["damage"]))
		"destroyed":
			_log("%s destroyed" % label)


func _strike(threat: ThreatController, damage: float) -> void:
	var target_id: StringName = _nearest_part(threat.world_position)
	if target_id.is_empty():
		return
	saint.damage.apply(target_id, damage, threat.definition.id)


func _nearest_part(point: Vector3) -> StringName:
	var best: StringName = &""
	var best_distance: float = INF
	for record_id: StringName in saint.graph.nodes.keys():
		var node: AssemblyNode = saint.graph.nodes[record_id]
		var distance: float = (saint_position + node.transform.origin).distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = record_id
	return best


func _nearest_alive_threat() -> ThreatController:
	var best: ThreatController = null
	var best_distance: float = INF
	for threat: ThreatController in threats:
		if not threat.is_alive():
			continue
		var distance: float = threat.world_position.distance_to(saint_position)
		if distance < best_distance:
			best_distance = distance
			best = threat
	return best


func _collect_damage_messages() -> void:
	var all: Array[Dictionary] = saint.damage.events()
	for index: int in range(_events_seen, all.size()):
		var event: Dictionary = all[index]
		var outcome: String = event["outcome"]
		if outcome == "absorbed":
			continue
		var part: PartDefinition = catalog.get_definition(event["part_id"])
		var label: String = part.display_name if part != null else String(event["part_id"])
		_log("%s %s" % [label, outcome])
	_events_seen = all.size()


func _has_mobility() -> bool:
	for record_id: StringName in saint.graph.nodes.keys():
		var node: AssemblyNode = saint.graph.nodes[record_id]
		var definition: PartDefinition = catalog.get_definition(node.part_id)
		if definition != null and definition.mobility_capacity > 0.0 and not saint.damage.is_disabled(record_id):
			return true
	return false


func _enter_defeat() -> void:
	status = Status.DEFEATED
	var wreck: Array[StringName] = []
	for record_id: StringName in saint.graph.nodes.keys():
		wreck.append(record_id)
	for record_id: StringName in saint.damage.detached_records():
		wreck.append(record_id)
	for item: StringName in cargo:
		wreck.append(item)
	recovered = RecoveryService.recover(wreck, StarterBuild.HEART_ID, _campaign_seed)
	_log("The Saint is disabled. %d parts recovered" % recovered.size())


func _log(text: String) -> void:
	messages.append(text)
	if messages.size() > MESSAGE_LIMIT:
		messages.remove_at(0)
