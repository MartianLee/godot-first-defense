extends Node
## Lets an AI play the game: runs the commands that mcp/server.mjs sends over a
## local socket. Idle unless the game was started with "-- --agent-port=<port>".
##
## Game time stands still between commands, so the AI can think as long as it
## likes. Only "advance" lets time pass.

const SAVE_PATH := "user://agent_progress.cfg"  # the player's own records stay untouched
const MAP_LIMIT := 9.0            # units can stand at -9..9 on both axes
const MAX_ADVANCE_SEC := 60.0
const MAX_ENEMIES_LISTED := 8
const UI_SETTLE_SEC := 0.6        # lets panels finish fading before time stops

const ABILITIES: Dictionary = {
	Unit.UnitType.VINE_GOLEM: "Melee. Every hit slows the target.",
	Unit.UnitType.TORTOISE_KNIGHT: "Melee. No special ability; brings two synergy tags.",
	Unit.UnitType.MOLE_SOLDIER: "Ground slam: 75% damage to every enemy within 5.",
	Unit.UnitType.ROCK_MONKEY: "Throws rocks: 60% splash damage within 3 of the target.",
	Unit.UnitType.POISON_FROG: "Poisons the target.",
	Unit.UnitType.SEED_FAIRY: "Slows the target strongly for 3.5 s.",
	Unit.UnitType.LIGHTNING_SQUIRREL: "Fast attacks that jump to 1 more enemy.",
	Unit.UnitType.FLAME_WOODPECKER: "Very fast single-target attacks with long range.",
	Unit.UnitType.SONGBIRD: "Does not attack. Activates the music synergy for everyone.",
	Unit.UnitType.SPORE_MOSS: "Poisons every enemy within 6 every 1.5 s and earns 1 gold every 10 s.",
	Unit.UnitType.SHIELD_SPIDER: "Webs: heavy slow for 4 s plus light poison.",
	Unit.UnitType.BOMB_TOAD: "70% splash within 3 of the target; every 8 s a blast for 3x damage around itself.",
	Unit.UnitType.THORN_HEDGEHOG: "Melee. 40% splash damage around the target.",
	Unit.UnitType.DRUM_BEAVER: "Does not attack. Activates the music synergy and slows all enemies around it every 6 s.",
	Unit.UnitType.THUNDER_MOTH: "Lightning that jumps to 2 more enemies.",
}
const TAG_KEYS: Array[String] = ["nature", "guardian", "poison", "chain", "music", "beast"]  # Unit.Tag order
const SYNERGIES: Dictionary = {
	Unit.Tag.NATURE: "attacks slow enemies",
	Unit.Tag.GUARDIAN: "guardian units deal +30% damage",
	Unit.Tag.POISON: "+50% poison damage",
	Unit.Tag.CHAIN: "chain attacks hit 1 more enemy",
	Unit.Tag.MUSIC: "all units attack 30% faster",
	Unit.Tag.BEAST: "all units deal +25% damage",
}
const ENEMY_NAMES: Array[String] = ["normal", "runner", "armored", "healer", "splitter", "boss"]  # Enemy.EnemyVariant order

var active: bool = false

var _speed: float = 1.0
var _next_unit_id: int = 1
var _relic_choices: Array = []
var _stopped_by: String = ""

var _peer: StreamPeerTCP = null
var _received := PackedByteArray()
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameEvents.relic_offer_started.connect(_on_relic_offer)
	GameEvents.relic_selection_done.connect(func(): _relic_choices = [])
	GameEvents.preparation_started.connect(func(_w, _d, _h): _stopped_by = "next_preparation")
	GameEvents.game_over.connect(func(): _stopped_by = "game_over")
	set_process(false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--agent-port="):
			_connect_to_server(arg.get_slice("=", 1).to_int())


func _on_relic_offer(choices: Array) -> void:
	_relic_choices = choices
	_stopped_by = "choose_relic"


# ── Commands ─────────────────────────────────────────────────────────────────

## Runs one command. The result is the new game state, or {"error": reason}.
func execute(command: String, args: Dictionary = {}) -> Dictionary:
	match command:
		"guide": return _guide()
		"new_game": return await _new_game(args)
	if not _node("WaveManager"):
		return _error("No game is running. Start one first.")
	match command:
		"state": return _state()
		"screenshot": return _screenshot()
	var phase := _phase()
	if phase == "game_over":
		return _error("The game is over. Start a new one.")
	match command:
		"choose_relic": return await _choose_relic(args)
		"buy_unit": return await _buy_unit(args)
		"move_unit": return _move_unit(args)
		"sell_unit": return _sell_unit(args)
		"reroll": return _reroll()
		"upgrade_cabin": return _upgrade_cabin()
		"start_wave":
			if phase != "preparation":
				return _error("A wave can only be started during the preparation phase, but the phase is '%s'." % phase)
			_node("HUD")._on_intro_skip_pressed()
			return _state()
		"advance":
			if phase == "choose_relic":
				return _error("Choose a relic first; time stands still until then.")
			return await _advance(args)
	return _error("Unknown command '%s'." % command)


func _new_game(args: Dictionary) -> Dictionary:
	active = true
	_speed = clampf(float(args.get("speed", 1.0)), 0.5, 4.0)
	_relic_choices = []
	_next_unit_id = 1
	RelicManager._on_run_ended(0, 0, 0)  # an abandoned run may have left relics
	get_tree().paused = false
	Engine.time_scale = 0.0
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
	for i in 6: # managers finish their setup over a few frames
		await get_tree().process_frame
	_node("HUD").intro_panel.hide()
	return _state()


func _buy_unit(args: Dictionary) -> Dictionary:
	var shop := _node("ShopManager")
	var slot := int(args.get("slot", -1))
	if slot < 0 or slot >= shop.shop_slots.size():
		return _error("Slot must be 0 to %d." % (shop.shop_slots.size() - 1))
	var item: Dictionary = shop.shop_slots[slot]
	if item.is_sold:
		return _error("Slot %d is sold out. Reroll the shop for new units." % slot)
	if UnitManager.count_units() >= shop.get_max_units():
		return _error("All %d unit slots are in use. Sell a unit or upgrade the cabin." % shop.get_max_units())
	var price: int = shop.get_unit_price(item)
	if shop.current_gold < price:
		return _error("Not enough gold: %s costs %d, you have %d." % [item.name, price, shop.current_gold])
	var pos := _position(args)
	if not pos.is_finite():
		return _error("x and z must be between %d and %d." % [-MAP_LIMIT, MAP_LIMIT])

	shop.buy_unit_from_slot(slot)
	await get_tree().process_frame  # the shop hands the unit over at the end of the frame
	await get_tree().process_frame
	var placement := _node("PlacementManager")
	var unit: Unit = placement.selected_unit
	unit.global_position = _free_spot(pos, unit)
	placement._finish_placement_at_current_pos()
	placement.deselect_unit()
	return _state()


func _move_unit(args: Dictionary) -> Dictionary:
	var unit := _find_unit(args)
	if not unit:
		return _unknown_unit(args)
	var pos := _position(args)
	if not pos.is_finite():
		return _error("x and z must be between %d and %d." % [-MAP_LIMIT, MAP_LIMIT])
	unit.global_position = _free_spot(pos, unit)
	return _state()


func _sell_unit(args: Dictionary) -> Dictionary:
	var unit := _find_unit(args)
	if not unit:
		return _unknown_unit(args)
	unit.sell()
	_node("PlacementManager").deselect_unit()
	return _state()


func _reroll() -> Dictionary:
	var shop := _node("ShopManager")
	if shop.current_gold < shop.get_reroll_price():
		return _error("Not enough gold: a reroll costs %d, you have %d." % [shop.get_reroll_price(), shop.current_gold])
	shop.reroll()
	return _state()


func _upgrade_cabin() -> Dictionary:
	var shop := _node("ShopManager")
	if shop.base_level > shop.LEVEL_UP_COSTS.size():
		return _error("The cabin is already at the highest level.")
	var cost: int = shop.LEVEL_UP_COSTS[shop.base_level - 1]
	if shop.current_gold < cost:
		return _error("Not enough gold: the upgrade costs %d, you have %d." % [cost, shop.current_gold])
	shop.upgrade_base()
	return _state()


func _choose_relic(args: Dictionary) -> Dictionary:
	if _relic_choices.is_empty():
		return _error("There is no relic to choose right now.")
	var index := int(args.get("index", -1))
	if index < 0 or index >= _relic_choices.size():
		return _error("Index must be 0 to %d." % (_relic_choices.size() - 1))
	_node("HUD")._on_relic_card_selected(_relic_choices[index])
	await get_tree().process_frame
	return _state()


## Lets game time pass; stops early when the AI has to decide something.
func _advance(args: Dictionary) -> Dictionary:
	var seconds := clampf(float(args.get("seconds", 10.0)), 0.1, MAX_ADVANCE_SEC)
	var kills: int = _node("WaveManager").enemies_killed
	var health: float = _node("Cabin").current_health
	var elapsed := 0.0
	_stopped_by = ""
	Engine.time_scale = _speed
	while elapsed < seconds and _stopped_by.is_empty():
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if _stopped_by:
		await get_tree().create_timer(UI_SETTLE_SEC).timeout
		_node("HUD").intro_panel.hide()  # it would cover the map until time moves on
	Engine.time_scale = 0.0
	var result := {"advanced": {
		"seconds": _round(elapsed),
		"stopped_by": _stopped_by if _stopped_by else "time",
		"enemies_defeated": _node("WaveManager").enemies_killed - kills,
		"cabin_health_change": int(_node("Cabin").current_health - health),
	}}
	result.merge(_state())
	return result


func _screenshot() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return _error("There is no picture in headless mode.")
	RenderingServer.force_draw()
	var image := get_viewport().get_texture().get_image()
	image.resize(960, 960 * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	return {"jpeg": Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.85))}


# ── Description of the game ──────────────────────────────────────────────────

func _phase() -> String:
	var waves := _node("WaveManager")
	if waves.is_game_over:
		return "game_over"
	if not _relic_choices.is_empty():
		return "choose_relic"
	if waves.is_preparation:
		return "preparation"
	return "wave" if waves.enemies_to_spawn + waves.enemies_alive > 0 else "wave_cleared"


func _state() -> Dictionary:
	var waves := _node("WaveManager")
	var shop := _node("ShopManager")
	var cabin := _node("Cabin")
	var phase := _phase()
	var state := {
		"phase": phase,
		"wave": waves.current_wave,
		"wave_types": waves._get_wave_types(waves.current_wave),
		"cabin_health": [int(cabin.current_health), int(cabin.max_health)],
		"gold": shop.current_gold,
		"cabin_level": shop.base_level,
		"unit_slots": [UnitManager.count_units(), shop.get_max_units()],
		"reroll_price": shop.get_reroll_price(),
	}
	if shop.base_level <= shop.LEVEL_UP_COSTS.size():
		state["upgrade_cabin_price"] = shop.LEVEL_UP_COSTS[shop.base_level - 1]
	if phase == "preparation":
		state["preparation_seconds_left"] = _round(waves.timer.time_left)
	if phase == "wave":
		state["enemies_left"] = waves.enemies_to_spawn + waves.enemies_alive
		state["leading_enemies"] = _leading_enemies()
	if phase == "choose_relic":
		state["relic_choices"] = _relic_choices.map(_describe_relic)

	state["shop"] = []
	for i in shop.shop_slots.size():
		var item: Dictionary = shop.shop_slots[i]
		state["shop"].append({"slot": i, "name": item.name, "tags": _tag_names(item.tags),
			"price": shop.get_unit_price(item), "sold": item.is_sold})
	state["units"] = _units().map(_describe_unit)
	state["synergies"] = {}
	for tag: int in SYNERGIES:
		var count: int = UnitManager.active_synergies.get(tag, {}).get("count", 0)
		if count > 0:
			var needed := 1 if tag == Unit.Tag.MUSIC else SkillTree.get_synergy_threshold()
			state["synergies"][TAG_KEYS[tag]] = "active" if count >= needed else "%d of %d" % [count, needed]
	state["relics"] = RelicManager.owned_relics.map(func(id): return RelicManager.RELIC_DATA[id]["name"])

	var points: Array = []
	var curve: Curve3D = _node("EnemyPath").curve
	for i in curve.point_count:
		var p := curve.get_point_position(i)
		points.append([_round(p.x), _round(p.z)])
	state["map"] = {"enemy_path": points, "cabin": [0, 0]}
	return state


func _describe_unit(unit: Unit) -> Dictionary:
	return {
		"id": unit.get_meta("agent_id"), "name": unit.unit_name, "stars": unit.stars, "tags": _tag_names(unit.tags),
		"x": _round(unit.global_position.x), "z": _round(unit.global_position.z),
		"damage": _round(unit.attack_damage * unit.damage_multiplier),
		"attacks_per_second": _round(unit.attack_speed * unit.speed_multiplier),
		"range": _round(unit.attack_range),
		"path_in_range": _path_in_range(unit), "sell_value": unit.get_sell_value(),
	}


## Length of enemy path the unit can reach: tells the AI how good the spot is.
func _path_in_range(unit: Unit) -> float:
	var path: Path3D = _node("EnemyPath")
	var length := path.curve.get_baked_length()
	var covered := 0.0
	for i in int(length * 2.0):
		if path.to_global(path.curve.sample_baked(i * 0.5)).distance_to(unit.global_position) <= unit.attack_range:
			covered += 0.5
	return covered


func _leading_enemies() -> Array:
	var enemies := _node("EnemyPath").get_children().filter(func(e): return e is Enemy and not e.is_dead)
	enemies.sort_custom(func(a, b): return a.progress > b.progress)
	return enemies.slice(0, MAX_ENEMIES_LISTED).map(func(e): return {
		"type": ENEMY_NAMES[e.variant], "health": [ceili(e.current_health), ceili(e.max_health)],
		"x": _round(e.global_position.x), "z": _round(e.global_position.z),
		"path_done_percent": roundi(e.progress_ratio * 100),
	})


func _describe_relic(id: String) -> Dictionary:
	var relic: Dictionary = RelicManager.RELIC_DATA[id]
	return {"name": relic["name"], "effect": relic["desc"].replace("\n", " "), "rarity": RelicManager.RARITY_NAMES[relic["rarity"]]}


func _guide() -> Dictionary:
	var unit_list: Array = []
	for type: int in Unit.UNIT_DATA:
		var data: Dictionary = Unit.UNIT_DATA[type]
		unit_list.append({"name": data["name"], "tags": _tag_names(data["tags"]), "price": data["cost"],
			"damage": data["damage"], "range": data["range"], "attacks_per_second": data["speed"], "ability": ABILITIES[type]})
	var synergy_list := {}
	for tag: int in SYNERGIES:
		synergy_list[TAG_KEYS[tag]] = "%s+ different units: %s" % [1 if tag == Unit.Tag.MUSIC else SkillTree.get_synergy_threshold(), SYNERGIES[tag]]
	return {
		"goal": "Keep the cabin alive for as many waves as possible. Every enemy that reaches it costs health.",
		"rules": [
			"Enemies walk along enemy_path to the cabin at (0, 0). Units attack what comes within their range on their own.",
			"Placing a third equal unit (same name and stars) merges the three into one with one more star, up to 3 stars. Each star adds 50% damage.",
			"Gold comes from defeated enemies and from clearing a wave. It buys units, shop rerolls and cabin upgrades (2 more unit slots, better units in the shop).",
			"Units can be moved at any time for free. Units, enemies and the cabin have positions x and z from -9 to 9; the path itself cannot be built on.",
			"Enemy health grows by 25% per wave. Every 5th wave is a rush of fast enemies, every 7th a swarm, every 10th has a boss and tough enemies.",
			"Every 5 waves you choose one of 3 relics. Every 10 waves the map and the enemy path change: check positions again.",
		],
		"units": unit_list,
		"synergies": synergy_list,
	}


# ── Helpers ──────────────────────────────────────────────────────────────────

func _node(node_name: String) -> Node:
	return get_tree().root.find_child(node_name, true, false)


func _error(reason: String) -> Dictionary:
	return {"error": reason}


func _round(value: float) -> float:
	return snappedf(value, 0.1)


func _tag_names(tags: Array) -> Array:
	return tags.map(func(tag): return TAG_KEYS[tag])


## The player's units; every one gets a short id the AI can refer to.
func _units() -> Array:
	var list := get_tree().get_nodes_in_group("Unit").filter(func(u): return not u.is_queued_for_deletion() and not u.is_mirror_clone)
	for unit: Unit in list:
		if not unit.has_meta("agent_id"):
			unit.set_meta("agent_id", _next_unit_id)
			_next_unit_id += 1
	return list


func _find_unit(args: Dictionary) -> Unit:
	for unit: Unit in _units():
		if unit.get_meta("agent_id") == int(args.get("unit_id", -1)):
			return unit
	return null


func _unknown_unit(args: Dictionary) -> Dictionary:
	return _error("There is no unit with id %s. Ids are listed under 'units' in the game state." % args.get("unit_id"))


func _position(args: Dictionary) -> Vector3:
	var pos := Vector3(float(args.get("x", INF)), 0.0, float(args.get("z", INF)))
	return pos if absf(pos.x) <= MAP_LIMIT and absf(pos.z) <= MAP_LIMIT else Vector3.INF


func _free_spot(pos: Vector3, unit: Unit) -> Vector3:
	var placement := _node("PlacementManager")
	return pos if placement._is_free_spot(pos, unit) else placement.find_safe_position(pos, unit)


# ── Connection to the MCP server ─────────────────────────────────────────────
# One JSON object per line: {"id", "command", "args"} in, {"id", "result"} out.

func _connect_to_server(port: int) -> void:
	SkillTree.save_path = SAVE_PATH
	SkillTree.essence = 0
	SkillTree.total_spent = 0
	SkillTree.best_wave = 0
	SkillTree.run_history = []
	SkillTree.seen_relics = []
	SkillTree.load_data()
	active = true
	_peer = StreamPeerTCP.new()
	_peer.connect_to_host("127.0.0.1", port)
	set_process(true)


func _process(_delta: float) -> void:
	_peer.poll()
	if _peer.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		return
	if _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		get_tree().quit()  # the MCP server is gone
		return
	if _busy:
		return
	if _peer.get_available_bytes() > 0:
		_received.append_array(_peer.get_data(_peer.get_available_bytes())[1])
	var line_end := _received.find(10)
	if line_end < 0:
		OS.delay_msec(10)  # nothing to do: do not keep a CPU core busy
		return
	var line := _received.slice(0, line_end).get_string_from_utf8()
	_received = _received.slice(line_end + 1)
	_answer(line)


func _answer(line: String) -> void:
	var request: Variant = JSON.parse_string(line)
	if not request is Dictionary:
		return
	_busy = true
	var result := await execute(str(request.get("command", "")), request.get("args", {}))
	_peer.put_data((JSON.stringify({"id": request.get("id"), "result": result}) + "\n").to_utf8_buffer())
	_busy = false
