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
const SALVAGE_DIR: String = "res://content/salvage/ash_basin/"
const HAZARD_DIR: String = "res://content/hazards/ash_basin/"
const MESSAGE_LIMIT: int = 24
const EXPOSURE_SECONDS: float = 6.0
const EXPOSED_THREAT_SPEED: float = 1.5
const MIN_VENT_HEAT: float = 50.0
const GUARDIAN_DIR: String = "res://content/guardians/ash_basin/"
const SAFE_PAD_RANGE: float = 3.0
const THREAT_ADVANCE_ACTIONS: int = 2
const MAX_THREATS: int = 8
const EXTRA_THREAT_IDS: Array[StringName] = [&"feral_maintenance", &"security_platform", &"scavenger_rig", &"ember_polyp", &"press_stamp", &"feral_sweeper"]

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
var hazards: Array[Dictionary] = []
var focus_held: bool = false
var exposure_left: float = 0.0
var guardian: GuardianController = null
var marked_part: StringName = &""
var safe_pads: Array[Vector3] = []
var repair_material: int = 0

var _salvage: Dictionary[StringName, SalvageDefinition] = {}
var _cargo_details: Dictionary[StringName, Dictionary] = {}
var _inside_hazard: Dictionary[StringName, bool] = {}
var _vent_effectiveness: float = 1.0
var _field_actions: int = 0
var _stationary_time: float = 0.0
var _previous_saint_position: Vector3 = Vector3.ZERO

var weapons: WeaponSystem
var stability: StabilityController
var active_group: int = 0

var _campaign_seed: int = 0
var _events_seen: int = 0


func _init(graph: AssemblyGraph, catalog_ref: PartCatalog, chunks: Array[RouteChunkDefinition], chunk_ids: Array[StringName], campaign_seed: int) -> void:
	catalog = catalog_ref
	saint = SaintRuntime.new(graph, catalog_ref)
	weapons = WeaponSystem.new(graph, catalog_ref, func(record_id: StringName) -> bool:
		return saint.damage.is_disabled(record_id) or saint.is_heat_shutdown(record_id))
	stability = StabilityController.new(graph, catalog_ref, saint.damage.is_disabled)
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
	saint.set_focus(focus_held, weapons.is_any_cooling_down())
	saint.tick(delta)
	var scaled: float = delta * saint.time_scale()
	var snapshot: NetworkSnapshot = saint.power.snapshot
	saint.mobility.update_snapshot(snapshot)
	stability.update_snapshot(snapshot)
	var move_intent: Vector3 = Vector3.ZERO if stability.is_stumbling() else move
	var plan: Dictionary = saint.mobility.plan({"direction": move_intent, "sprint": false, "extra_mass": cargo_mass()})
	if move_intent.length() > 0.0 and bool(plan["feasible"]):
		saint_position += move_intent.normalized() * WALK_SPEED * float(plan["speed_scale"]) * scaled
	weapons.tick(scaled)
	if stability.tick(scaled, move):
		_log("The Saint stumbles (support margin %.1f)" % stability.support_margin())
	for event: Dictionary in saint.simulate(scaled):
		_log_heat_event(event)
	_update_hazards(scaled)
	if exposure_left > 0.0:
		exposure_left = maxf(0.0, exposure_left - delta)
		if exposure_left <= 0.0:
			_vent_effectiveness = 1.0
			_log("The Saint's heat signature fades")
	var threat_speed: float = EXPOSED_THREAT_SPEED if exposure_left > 0.0 else 1.0
	if guardian != null and guardian.is_active():
		for event: Dictionary in guardian.step(scaled, _stationary_time):
			_on_guardian_event(event)
	var heat_factor: float = minf(1.0, saint.hottest_heat() / 100.0)
	for threat: ThreatController in threats:
		var threat_speed_i: float = threat_speed * (1.0 + threat.definition.heat_attraction * heat_factor)
		for event: Dictionary in threat.step(scaled, saint_position, threat_speed_i):
			_on_threat_event(threat, event)
	if saint_position.distance_to(_previous_saint_position) < 0.01:
		_stationary_time += scaled
	else:
		_stationary_time = 0.0
	_previous_saint_position = saint_position
	_collect_damage_messages()
	if not _has_mobility():
		_enter_defeat()


func fire(group: int = -1) -> Dictionary:
	if group < 0:
		group = active_group
	if status != Status.ACTIVE:
		return {"ok": false, "reason": "the run is over"}
	var threat_target: ThreatController = _nearest_alive_threat()
	var threat_distance: float = INF
	if threat_target != null:
		threat_distance = threat_target.world_position.distance_to(saint_position)
	var guardian_target: bool = false
	var guardian_distance: float = INF
	if guardian != null and guardian.is_active():
		guardian_distance = guardian.world_position.distance_to(saint_position)
		guardian_target = guardian_distance < threat_distance
	if threat_target == null and not guardian_target:
		return {"ok": false, "reason": "no target"}
	var aim_origin: Vector3 = guardian.world_position if guardian_target else threat_target.world_position
	var result: Dictionary = weapons.fire(group, aim_origin - saint_position)
	var fired: Array = result["fired"]
	var refused: Array = result["refused"]
	if fired.is_empty():
		var reason: String = "no weapons in group"
		if not refused.is_empty():
			reason = String(refused[0]["reason"])
			_log("%s holds fire: %s" % [String(refused[0]["name"]), reason])
		else:
			_log("No weapon answers the aim command")
		return {"ok": false, "reason": reason, "refused": refused}
	var impulse: Vector3 = Vector3.ZERO
	var target_label: String = "The Tallyman" if guardian_target else threat_target.definition.display_name
	for shot: Dictionary in fired:
		if guardian_target:
			for event: Dictionary in guardian.take_damage(float(shot["damage"])):
				_on_guardian_event(event)
		else:
			for event: Dictionary in threat_target.take_damage(float(shot["damage"])):
				_on_threat_event(threat_target, event)
		impulse += Vector3(shot["recoil"])
		saint.heat.add_heat(StringName(shot["record_id"]), float(shot["heat"]))
		_log("%s hits %s" % [String(shot["name"]), target_label])
	stability.apply_impulse(impulse)
	_collect_damage_messages()
	return {"ok": true, "fired": fired, "refused": refused}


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
			var salvage: SalvageDefinition = _salvage.get(item["salvage_id"])
			var label: String = salvage.display_name if salvage != null else String(item["salvage_id"])
			var mass: float = salvage.mass if salvage != null else 1.0
			_cargo_details[item["id"]] = {"name": label, "mass": mass, "salvage_id": String(item["salvage_id"])}
			if salvage != null and salvage.repair_material > 0:
				repair_material += salvage.repair_material
				_log("Collected %d repair material with %s" % [salvage.repair_material, label])
			else:
				_log("Salvaged %s" % label)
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


func cargo_mass() -> float:
	var mass: float = 0.0
	for cargo_id: StringName in cargo:
		var details: Dictionary = _cargo_details.get(cargo_id, {})
		mass += float(details.get("mass", 0.0))
	return mass


func jettison(cargo_id: StringName) -> bool:
	if status != Status.ACTIVE:
		return false
	if not cargo.has(cargo_id):
		return false
	var details: Dictionary = _cargo_details.get(cargo_id, {})
	cargo.erase(cargo_id)
	_cargo_details.erase(cargo_id)
	_log("Jettisoned %s (%.1f mass lost)" % [String(details.get("name", cargo_id)), float(details.get("mass", 0.0))])
	return true


func vent() -> Dictionary:
	if status != Status.ACTIVE:
		return {"ok": false, "reason": "the run is over"}
	if not saint.has_vent():
		_log("No vent is installed")
		return {"ok": false, "reason": "no vent installed"}
	if saint.stored_heat() < MIN_VENT_HEAT:
		_log("There is no stored heat worth venting")
		return {"ok": false, "reason": "no heat to vent"}
	var dumped: float = saint.vent(_vent_effectiveness)
	_log("The Saint vents %.0f degrees of heat and stands exposed" % dumped)
	_vent_effectiveness = 0.5
	exposure_left = EXPOSURE_SECONDS
	return {"ok": true, "dumped": dumped}


func is_exposed() -> bool:
	return exposure_left > 0.0


func present_plate() -> Dictionary:
	if status != Status.ACTIVE:
		return {"ok": false, "reason": "the run is over"}
	if guardian == null or not guardian.is_active():
		return {"ok": false, "reason": "no active guardian"}
	for cargo_id: StringName in cargo:
		if String(_cargo_details.get(cargo_id, {}).get("salvage_id", "")) == "catalog_plate":
			guardian.stand_down()
			_log("The Tallyman accepts the catalog plate and stands down")
			return {"ok": true}
	_log("No recovered catalog plate to present")
	return {"ok": false, "reason": "no catalog plate"}


func is_at_safe_pad() -> bool:
	for pad: Vector3 in safe_pads:
		if pad.distance_to(saint_position) <= SAFE_PAD_RANGE:
			return true
	return false


func field_repair(op: String) -> Error:
	if status != Status.ACTIVE:
		return FAILED
	if not is_at_safe_pad():
		_log("Not at a safe pad")
		return ERR_UNAUTHORIZED
	var target: StringName = _worst_part()
	if target == &"":
		return ERR_INVALID_DATA
	saint.repair.set_context(true, repair_material)
	var error: Error = saint.repair.apply({"op": op, "record_id": target})
	if error != OK:
		return error
	var label: String = _part_label(saint.graph.nodes[target].part_id, target)
	if op == "repair":
		repair_material -= 1
		_log("Field-repaired the %s" % label)
	else:
		_log("Braced the %s" % label)
	_field_actions += 1
	_advance_threat()
	return OK


func _worst_part() -> StringName:
	var best: StringName = &""
	var best_ratio: float = 2.0
	for record_id: StringName in saint.graph.nodes.keys():
		if record_id == StarterBuild.HEART_ID:
			continue
		var definition: PartDefinition = catalog.get_definition(saint.graph.nodes[record_id].part_id)
		if definition == null or definition.integrity <= 0.0:
			continue
		var ratio: float = saint.damage.integrity_of(record_id) / definition.integrity
		if ratio < best_ratio:
			best_ratio = ratio
			best = record_id
	return best


func _advance_threat() -> void:
	if threats.size() >= MAX_THREATS:
		return
	if _field_actions % THREAT_ADVANCE_ACTIONS != 0:
		return
	var archetype: StringName = EXTRA_THREAT_IDS[threats.size() % EXTRA_THREAT_IDS.size()]
	var definition: ThreatDefinition = load(THREAT_DIR + String(archetype) + ".tres")
	threats.append(ThreatController.new(definition, saint_position + Vector3(6.0, 0.0, 6.0)))
	_log("The clamor of field work draws %s" % definition.display_name)


func _outer_part() -> StringName:
	var best: StringName = &""
	var best_links: int = 999
	for record_id: StringName in saint.graph.nodes.keys():
		if record_id == StarterBuild.HEART_ID or saint.damage.is_disabled(record_id):
			continue
		var links: int = saint.graph.nodes[record_id].links.size()
		if links < best_links:
			best_links = links
			best = record_id
	return best


func _on_guardian_event(event: Dictionary) -> void:
	match String(event["type"]):
		"phase":
			if int(event["phase"]) == GuardianController.Phase.ARMS:
				_log("The Tallyman extends its retrieval arms")
			elif int(event["phase"]) == GuardianController.Phase.DRONES:
				_log("The Tallyman releases its audit drones")
		"mark":
			var marked: StringName = _outer_part()
			if marked != &"":
				marked_part = marked
				_log("The catalog beam marks the %s" % _part_label(saint.graph.nodes[marked].part_id, marked))
		"warn":
			_log("The audit drones close in on the stationary Saint")
		"strike":
			_guardian_strike(float(event["damage"]), bool(event.get("marked", false)))
		"destroyed":
			_log("The Tallyman is destroyed")


func _guardian_strike(amount: float, at_marked: bool) -> void:
	var target: StringName = marked_part
	if not at_marked or target == &"" or not saint.graph.nodes.has(target):
		target = _nearest_part(guardian.world_position)
	if target == &"" or not saint.graph.nodes.has(target):
		return
	var label: String = _part_label(saint.graph.nodes[target].part_id, target)
	saint.damage.apply(target, amount, &"tallyman")
	_log("The Tallyman strikes the %s" % label)
	if not saint.graph.nodes.has(target):
		marked_part = &""


func _update_hazards(delta: float) -> void:
	for zone: Dictionary in hazards:
		var definition: HazardDefinition = zone["definition"]
		var inside: bool = saint_position.distance_to(zone["position"]) <= definition.radius
		if inside and not _inside_hazard.has(definition.id):
			_inside_hazard[definition.id] = true
			_log("The Saint enters %s" % definition.display_name)
		elif not inside and _inside_hazard.has(definition.id):
			_inside_hazard.erase(definition.id)
			_log("The Saint leaves %s" % definition.display_name)
		if inside:
			for record_id: StringName in saint.graph.nodes.keys():
				saint.heat.add_heat(record_id, definition.heat_per_second * delta)


func _log_heat_event(event: Dictionary) -> void:
	var label: String = _part_label(event["part_id"], event["record_id"])
	match String(event["state"]):
		"degraded":
			_log("%s runs hot: output degraded" % label)
		"overheating":
			_log("%s is overheating: condition damage" % label)
		"shutdown":
			_log("%s shuts down from heat" % label)
		"fire":
			_log("%s is on fire" % label)
		"nominal":
			if String(event["previous"]) == "shutdown":
				_log("%s restarts after cooling" % label)


func _part_label(part_id: StringName, record_id: StringName) -> String:
	var definition: PartDefinition = catalog.get_definition(part_id)
	return definition.display_name if definition != null else String(record_id)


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
	var pickups_in_chunk: int = 0
	for pickup_id: StringName in chunk.pickup_ids:
		var salvage_path: String = SALVAGE_DIR + String(pickup_id) + ".tres"
		if ResourceLoader.exists(salvage_path):
			_salvage[pickup_id] = load(salvage_path)
		var item: Dictionary = {
			"id": StringName("%s_%d" % [pickup_id, pickups.size()]),
			"salvage_id": pickup_id,
			"position": chunk.arena_origin + Vector3(0.0, 0.0, -3.0 - 2.0 * pickups_in_chunk),
			"taken": false,
		}
		pickups.append(item)
		pickups_in_chunk += 1
	for hazard_id: StringName in chunk.hazard_ids:
		var hazard: HazardDefinition = load(HAZARD_DIR + String(hazard_id) + ".tres")
		hazards.append({"definition": hazard, "position": chunk.arena_origin + hazard.local_offset})
	if chunk.safe_pad:
		safe_pads.append(chunk.arena_origin)
	if chunk.guardian_id != &"":
		var guardian_path: String = GUARDIAN_DIR + String(chunk.guardian_id) + ".tres"
		if ResourceLoader.exists(guardian_path):
			var guardian_definition: GuardianDefinition = load(guardian_path)
			guardian = GuardianController.new(guardian_definition, chunk.arena_origin + Vector3(8.0, 0.0, 0.0))
			_log("%s blocks the route" % guardian_definition.display_name)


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
		"retreats":
			_log("%s breaks off and retreats" % label)
		"bargain":
			_log("%s bargains: the crew offers its salvage to be left alone" % label)
		"destroyed":
			if bool(event.get("surrendered", false)):
				_log("The surrendered crew of %s is destroyed. Nothing is gained" % label)
			else:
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
