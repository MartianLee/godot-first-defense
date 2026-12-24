extends Node
## Headless regression tests. Every test runs against the real Main.tscn.
##   godot --headless --fixed-fps 60 --path . res://tests/regression.tscn
##   (optional) TEST_FILTER=poison  runs only tests whose name contains "poison"
## Exit code: 0 = all passed, 1 = failure.

const UNIT := Unit.UnitType

var _failures: Array[String] = []
var _current: String = ""


func _ready() -> void:
	# Never touch the player's real save.
	SkillTree.save_path = "user://regression_test.cfg"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Live on root so this node survives the scene changes the tests make.
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	var filter := OS.get_environment("TEST_FILTER")
	var ran := 0
	for m in get_method_list():
		var test_name: String = m["name"]
		if not test_name.begins_with("test_") or (filter != "" and filter not in test_name):
			continue
		_current = test_name
		var before := _failures.size()
		await _fresh_game()
		await call(test_name)
		ran += 1
		print("%s  %s" % ["PASS" if _failures.size() == before else "FAIL", test_name])
	for f in _failures:
		print("  ✗ ", f)
	print("RESULT %d run, %d failed assertions" % [ran, _failures.size()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SkillTree.save_path))
	get_tree().quit(1 if ran == 0 or not _failures.is_empty() else 0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func eq(actual: Variant, expected: Variant, what: String) -> void:
	var same: bool = is_equal_approx(actual, expected) if (actual is float or expected is float) else actual == expected
	if not same:
		_failures.append("%s: %s — expected %s, got %s" % [_current, what, expected, actual])


func ok(condition: bool, what: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, what])


func node(node_name: String) -> Node:
	return get_tree().root.find_child(node_name, true, false)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func units() -> Array:
	return get_tree().get_nodes_in_group("Unit").filter(func(u): return not u.is_queued_for_deletion())


## Reset meta state and load a new Main scene with waves stopped.
func _fresh_game() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if node("AgentPlayer"):
		node("AgentPlayer").active = false
	for u in get_tree().get_nodes_in_group("Unit"):
		u.free()
	RelicManager._on_run_ended(0, 0, 0)
	for id in SkillTree.node_levels:
		SkillTree.node_levels[id] = 0
	SkillTree.run_history.clear()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
	await frames(6)
	node("WaveManager").timer.stop()
	node("PlacementManager").set_process(false)


func spawn_unit(type: int, stars: int = 1, pos: Vector3 = Vector3(3, 0, 3)) -> Unit:
	var u: Unit = load("res://scenes/Unit.tscn").instantiate()
	u.unit_type = type as Unit.UnitType
	u.stars = stars
	get_tree().current_scene.add_child(u)
	u.global_position = pos
	u.set_physics_process(false)
	return u


func spawn_enemy(prog: float, hp: float = 100000.0, spd: float = 0.0) -> Enemy:
	var e: Enemy = load("res://scenes/Enemy.tscn").instantiate()
	node("EnemyPath").add_child(e)
	e.progress = prog
	e.max_health = hp
	e.current_health = hp
	e.speed = spd
	e.base_speed = spd
	return e


## A press + release as the engine delivers it: touch (emulated) and mouse.
func click(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = pos
		touch.pressed = pressed
		get_viewport().push_input(touch, true)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = pos
		mouse.global_position = pos
		mouse.pressed = pressed
		get_viewport().push_input(mouse, true)
		await frames(2)


## Press, move and release through the engine's own input path, so it adds the
## emulated touch (or mouse) events exactly as it does for a player.
func drag(from: Vector2, to: Vector2, finger := false) -> void:
	const STEPS := 8
	node("HUD").intro_panel.hide() # covers the middle of the map
	var to_window := get_viewport().get_final_transform()
	from = to_window * from
	to = to_window * to
	for i in STEPS + 2: # first = press, last = release
		var is_button := i == 0 or i == STEPS + 1
		var e: InputEvent
		if finger:
			e = InputEventScreenTouch.new() if is_button else InputEventScreenDrag.new()
		else:
			e = InputEventMouseButton.new() if is_button else InputEventMouseMotion.new()
			e.button_mask = 0 if i == STEPS + 1 else MOUSE_BUTTON_MASK_LEFT
			if is_button:
				e.button_index = MOUSE_BUTTON_LEFT
		e.position = from.lerp(to, clampf(float(i) / STEPS, 0.0, 1.0))
		if is_button:
			e.pressed = i == 0
		else:
			e.relative = (to - from) / STEPS
		if not finger:
			e.global_position = e.position
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(2)


func buy_first_slot() -> Unit:
	var shop := node("ShopManager")
	shop.current_gold = 100
	shop.buy_unit_from_slot(0)
	await frames(3)
	return node("PlacementManager").selected_unit


# ── Run lifecycle ────────────────────────────────────────────────────────────

func test_restart_removes_previous_units() -> void:
	node("ShopManager").reroll(true)
	await buy_first_slot()
	node("PlacementManager").force_drop_current()
	RelicManager._spawn_free_unit()
	await frames(3)
	ok(units().size() > 0, "setup should leave units on the field")
	node("HUD")._on_restart_button_pressed()
	await frames(6)
	eq(units().size(), 0, "units on field after restart")


func test_synergies_reset_on_new_run() -> void:
	spawn_unit(UNIT.SONGBIRD)
	UnitManager.update_synergies()
	node("HUD")._on_restart_button_pressed()
	await frames(6)
	eq(UnitManager.active_synergies[Unit.Tag.MUSIC]["count"], 0, "music count in new run")


func test_run_result_recorded_once() -> void:
	node("Cabin").current_health = 1.0
	GameEvents.base_damaged.emit(1)
	GameEvents.base_damaged.emit(1)
	eq(SkillTree.run_history.size(), 1, "run history entries")


# ── Skill tree ───────────────────────────────────────────────────────────────

func test_every_skill_id_used_in_code_exists() -> void:
	var regex := RegEx.create_from_string("is_unlocked\\(\"([a-z_]+)\"\\)")
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		for m in regex.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			ok(SkillTree.SKILL_NODES.has(m.get_string(1)), "%s uses unknown skill id '%s'" % [file, m.get_string(1)])


func test_cabin_regen_heals_on_wave_clear() -> void:
	SkillTree.node_levels["cabin_regen"] = 1
	node("Cabin").current_health = 10.0
	GameEvents.wave_finished.emit(1)
	eq(node("Cabin").current_health, 11.0, "cabin HP")


func test_extra_gold_raises_enemy_reward() -> void:
	SkillTree.node_levels["extra_gold"] = 1
	node("WaveManager").current_wave = 1
	node("WaveManager").spawn_enemy()
	eq(node("EnemyPath").get_child(-1).gold_reward, 3, "wave 1 enemy gold")


func test_nature_slow_upgrade_makes_slow_stronger() -> void:
	SkillTree.node_levels["nature_slow"] = 1
	var golem := spawn_unit(UNIT.VINE_GOLEM)
	var enemy := spawn_enemy(8.0, 100000.0, 4.0)
	await frames(2)
	golem.target = enemy
	golem.perform_attack()
	eq(enemy.speed, 4.0 * 0.3, "speed of slowed enemy (70% slow)")


# ── Combat ───────────────────────────────────────────────────────────────────

func test_poison_ticks_while_being_refreshed() -> void:
	var enemy := spawn_enemy(8.0)
	await frames(2)
	for i in 12: # refreshed every 0.5 s for 6 s
		enemy.apply_poison(4.0, 2.0)
		await get_tree().create_timer(0.5).timeout
	ok(enemy.max_health - enemy.current_health >= 20.0, "poison dealt only %.1f in 6 s at 4 dps" % (enemy.max_health - enemy.current_health))


func test_weaker_poison_does_not_replace_stronger() -> void:
	var enemy := spawn_enemy(8.0)
	enemy.apply_poison(10.0, 2.0)
	enemy.apply_poison(2.0, 2.0)
	eq(enemy.poison_dps, 10.0, "active poison dps")


func test_enemy_killed_by_poison_does_not_hit_base() -> void:
	var enemy := spawn_enemy(1.0, 1.0, 100000.0)
	enemy.apply_poison(50.0, 2.0)
	enemy.poison_tick_acc = 1.0
	await frames(3)
	eq(node("Cabin").current_health, 20.0, "cabin HP")


func test_splash_hits_each_enemy_once() -> void:
	var center := spawn_enemy(8.0)
	var neighbour := spawn_enemy(9.0)
	var monkey := spawn_unit(UNIT.ROCK_MONKEY)
	await frames(2)
	monkey._aoe_around(center, 10.0, 3.0)
	eq(neighbour.max_health - neighbour.current_health, 10.0, "splash damage on neighbour")


func test_healer_still_heals_neighbours() -> void:
	var healer := spawn_enemy(8.0)
	var hurt := spawn_enemy(9.0, 100.0)
	await frames(2)
	hurt.current_health = 50.0
	healer._heal_nearby_enemies()
	eq(hurt.current_health, 54.0, "healed HP")


func test_area_attacks_keep_their_radius_when_starred_up() -> void:
	var radii := {UNIT.MOLE_SOLDIER: 5.0, UNIT.BOMB_TOAD: 7.0, UNIT.SPORE_MOSS: 6.0, UNIT.DRUM_BEAVER: 7.0}
	for type: int in radii:
		for stars: int in [1, 3]:
			var u := spawn_unit(type, stars, Vector3(0, 0, -6.5))
			var line: Array = []
			for k in 29:
				line.append(spawn_enemy(k * 2.0, 100000.0, 4.0))
			await frames(4)
			for e: Enemy in line:
				e.speed = 4.0
				e.current_health = e.max_health
			u.target = line[4]
			match type:
				UNIT.MOLE_SOLDIER: u.perform_attack()
				UNIT.BOMB_TOAD: u._bomb_mega_blast()
				UNIT.SPORE_MOSS: u._spore_attack()
				UNIT.DRUM_BEAVER: u._drum_beat_slow()
			var hits := 0
			var farthest := 0.0
			for e: Enemy in line:
				if e.current_health < e.max_health or e.poison_timer > 0.0 or e.speed < 4.0:
					hits += 1
					farthest = maxf(farthest, u.global_position.distance_to(e.global_position))
			ok(farthest <= radii[type] + 0.01, "%s %d★ (radius %.1f) hit an enemy %.1f m away" % [u.unit_name, stars, radii[type], farthest])
			ok(farthest > radii[type] - 2.0, "%s %d★ (radius %.1f) only reached %.1f m" % [u.unit_name, stars, radii[type], farthest])
			node("HUD").show_unit_info(u, true)
			ok(node("HUD").stat_rows["area"].row.visible and node("HUD").stat_rows["area"].value.text == "%.1f" % radii[type], "%s info panel does not show its area radius" % u.unit_name)
			ok(hits > 0, "%s %d★ hit nobody" % [u.unit_name, stars])
			u.free()
			for e: Enemy in line:
				e.free()


func test_units_can_target_everything_in_range() -> void:
	var u := spawn_unit(UNIT.FLAME_WOODPECKER, 1, Vector3(0, 0, -6.5))
	RelicManager.add_relic("eye_eagle") # range 8.0 -> 9.5
	var enemy := spawn_enemy(17.0) # (8, 0, -7): 8.0 m away
	enemy.progress = 18.0
	await frames(6)
	ok(u.global_position.distance_to(enemy.global_position) > 8.0, "setup: enemy must be outside base range")
	u.find_target()
	ok(u.target != null, "enemy inside boosted range was not detected")


func test_hit_effect_starts_at_enemy() -> void:
	var enemy := spawn_enemy(14.0)
	await frames(2)
	var seen: Array = []
	var watch := func(n: Node) -> void:
		if n is CPUParticles3D:
			seen.append(n.position)
	get_tree().node_added.connect(watch)
	enemy.take_damage(1.0)
	get_tree().node_added.disconnect(watch)
	eq(seen, [enemy.global_position + Vector3(0, 0.5, 0)], "effect position when it starts emitting")


# ── Relics ───────────────────────────────────────────────────────────────────

func test_stat_relics_affect_placed_units() -> void:
	var u := spawn_unit(UNIT.VINE_GOLEM)
	for id in ["stone_sharp", "feather_light", "shield_worn", "eye_eagle"]:
		RelicManager.add_relic(id)
	eq(u.attack_damage, 22.0 * 1.1, "attack")
	eq(u.attack_speed, 0.8 * 1.12 * 1.10, "attack speed")
	eq(u.attack_range, 4.0, "range")


func test_chord_sky_follows_music_synergy() -> void:
	var u := spawn_unit(UNIT.VINE_GOLEM)
	RelicManager.add_relic("chord_sky")
	eq(u.attack_speed, 0.8, "speed without music")
	var bird := spawn_unit(UNIT.SONGBIRD)
	UnitManager.update_synergies()
	eq(u.attack_speed, 0.8 * 1.2, "speed with music")
	bird.free()
	UnitManager.update_synergies()
	eq(u.attack_speed, 0.8, "speed after music is gone")


func test_moonlight_survives_star_upgrade() -> void:
	RelicManager.owned_relics.append("sword_moonlight")
	var u := spawn_unit(UNIT.VINE_GOLEM)
	RelicManager._on_wave_started(1)
	eq(u.attack_damage, 33.0, "attack while blessed")
	u.upgrade_star()
	eq(u.attack_damage, 49.5, "attack after upgrade while blessed")
	RelicManager._on_wave_finished(1)
	eq(u.attack_damage, 33.0, "2★ attack after the wave")


func test_oath_steel_expires_after_retrigger() -> void:
	var u := spawn_unit(UNIT.VINE_GOLEM)
	RelicManager.trigger_oath_steel(u.global_position)
	RelicManager.trigger_oath_steel(u.global_position)
	eq(u.attack_damage, 27.5, "attack while buffed (no stacking)")
	RelicManager._process(6.0)
	eq(u.attack_damage, 22.0, "attack after expiry")


func test_mirror_clone_is_not_a_real_unit() -> void:
	RelicManager.owned_relics.append("mirror_clone")
	spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	await frames(1)
	RelicManager._spawn_mirror_clone()
	var clone: Unit = RelicManager._mirror_units[0]
	var second := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(-3, 0, 3))
	UnitManager.check_combination(second)
	await frames(12)
	if not is_instance_valid(clone):
		ok(false, "clone was consumed by a merge")
		return
	eq(units().size(), 3, "units after placing the 2nd real golem next to a clone")
	eq(node("ShopManager")._count_active_units(), 2, "occupied unit slots")
	var gold: int = node("ShopManager").current_gold
	clone.sell()
	eq(node("ShopManager").current_gold, gold, "gold after trying to sell the clone")
	node("HUD").show_unit_info(clone, true)
	ok(not node("HUD").sell_button.visible, "sell button is offered for a clone")


func test_free_unit_updates_synergies_and_stays_clear() -> void:
	for i in 8:
		RelicManager._spawn_free_unit()
	await frames(12)
	var total := 0
	for tag in UnitManager.active_synergies:
		total += UnitManager.active_synergies[tag]["count"]
	ok(total > 0, "synergies ignore free units")
	for u: Unit in units():
		ok(u.global_position.length() > 2.0, "free unit inside the cabin at %s" % u.global_position)
		ok(_path_distance(u.global_position) >= 1.19, "free unit on the path at %s" % u.global_position)


func _path_distance(pos: Vector3) -> float:
	var path: Path3D = node("EnemyPath")
	return pos.distance_to(path.curve.get_closest_point(pos))


# ── Economy ──────────────────────────────────────────────────────────────────

func test_discounted_units_cannot_be_sold_for_profit() -> void:
	RelicManager.owned_relics.append_array(["contract_trader", "hand_midas"])
	node("ShopManager").reroll(true)
	var u := await buy_first_slot()
	node("PlacementManager").force_drop_current()
	u.sell()
	eq(node("ShopManager").current_gold, 100, "gold after buying and selling at 100% refund")


func test_merged_unit_refunds_what_was_paid() -> void:
	RelicManager.owned_relics.append("hand_midas")
	var u := spawn_unit(UNIT.MOLE_SOLDIER, 1, Vector3(3, 0, 3))
	spawn_unit(UNIT.MOLE_SOLDIER, 1, Vector3(-3, 0, 3))
	spawn_unit(UNIT.MOLE_SOLDIER, 1, Vector3(3, 0, -3))
	UnitManager.check_combination(u)
	await frames(12)
	eq(u.stars, 2, "stars")
	var gold: int = node("ShopManager").current_gold
	u.sell()
	eq(node("ShopManager").current_gold - gold, 24, "refund for three 8G units")


func test_held_unit_occupies_a_slot() -> void:
	for i in 7:
		spawn_unit(i, 1, Vector3(-4.5 + i * 1.5, 0, 5))
	node("ShopManager").reroll(true)
	await buy_first_slot()
	node("ShopManager").buy_unit_from_slot(1)
	await frames(3)
	eq(units().size(), 8, "units with a limit of 8")


# ── Shop UI ──────────────────────────────────────────────────────────────────

func test_level_up_button_shows_real_cost() -> void:
	var shop := node("ShopManager")
	var hud := node("HUD")
	for level in [1, 2, 3, 4]:
		shop.base_level = level
		var cost: int = shop.LEVEL_UP_COSTS[level - 1]
		hud._update_level_up_btn_state(level, cost - 1)
		ok(str(cost) in hud.level_up_btn.text, "Lv%d button says '%s', cost is %d" % [level, hud.level_up_btn.text, cost])
		ok(hud.level_up_btn.disabled, "Lv%d button enabled with %d gold" % [level, cost - 1])


func _slot_buttons() -> Array:
	return node("ShopUI").find_children("Slot*", "Button", true, false)


func test_all_seven_slots_visible_and_buyable() -> void:
	var shop := node("ShopManager")
	shop.base_level = 5
	shop.reroll(true)
	await frames(3)
	eq(_slot_buttons().filter(func(b): return b.visible).size(), 7, "visible slots at base Lv5")
	if _slot_buttons().size() == 7:
		shop.current_gold = 100
		_slot_buttons()[6].pressed.emit()
		ok(shop.shop_slots[6].is_sold, "7th slot cannot be bought")
		await frames(3)


func test_side_panel_controls_do_not_overlap() -> void:
	var hud := node("HUD")
	var shop := node("ShopManager")
	shop.base_level = 5
	shop.reroll(true)
	await frames(3)
	var controls: Array = _slot_buttons() + [hud.reroll_button, hud.level_up_btn, hud.base_level_label, hud.unit_slot_label]
	var screen: Rect2 = hud.shop_bg.get_global_rect()
	for i in controls.size():
		var a: Rect2 = controls[i].get_global_rect()
		ok(screen.encloses(a), "%s %s outside shop panel %s" % [controls[i].text.left(12), a, screen])
		for j in range(i + 1, controls.size()):
			ok(not a.intersects(controls[j].get_global_rect()), "'%s' overlaps '%s'" % [controls[i].text.left(12), controls[j].text.left(12)])


func test_shop_shows_discounted_price() -> void:
	RelicManager.add_relic("contract_trader")
	await frames(2)
	var item: Dictionary = node("ShopManager").shop_slots[0]
	eq(_slot_buttons()[0].get_node("%Price").text, str(item.cost - 3), "price on the card")


func test_every_unit_has_a_portrait() -> void:
	for type: int in UNIT.values():
		var path := UITheme.portrait_path(type)
		ok(ResourceLoader.exists(path), "missing %s, run tools/render_portraits.tscn" % path)


## Shows every unit type on the seven cards of the full shop, a few at a time.
func _each_shop_card(check: Callable) -> void:
	var shop := node("ShopManager")
	shop.base_level = 5
	shop.reroll(true)
	var types: Array = UNIT.values()
	for start in range(0, types.size(), 7):
		for i in 7:
			var type: int = types[(start + i) % types.size()]
			var data: Dictionary = Unit.UNIT_DATA[type]
			shop.shop_slots[i].merge({"unit_type": type, "name": data.name, "tags": data.tags, "cost": data.cost}, true)
		GameEvents.shop_refreshed.emit(shop.shop_slots)
		await frames(2)
		for i in 7:
			check.call(_slot_buttons()[i], shop.shop_slots[i])


func test_shop_card_shows_the_portrait_of_its_unit() -> void:
	await _each_shop_card(func(card: Button, item: Dictionary):
		var picture: TextureRect = card.get_node_or_null("%Portrait")
		ok(picture != null, "card has no portrait")
		if picture:
			eq(picture.texture.resource_path, UITheme.portrait_path(item.unit_type), item.name)
			ok(minf(picture.size.x, picture.size.y) >= 56.0, "portrait is only %s" % picture.size))


func test_shop_card_text_fits() -> void:
	await _each_shop_card(func(card: Button, item: Dictionary):
		var face := card.get_global_rect()
		var parts: Array[Control] = [card.get_node("%Name"), card.get_node("%Tags"), card.get_node("%Price")]
		for part in parts:
			ok(face.encloses(part.get_global_rect()), "%s: %s sticks out of the card" % [item.name, part.name])
			for other in parts:
				ok(part == other or not part.get_global_rect().intersects(other.get_global_rect()), "%s: %s covers %s" % [item.name, part.name, other.name])
		var label: Label = parts[0]
		var width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		ok(width <= label.size.x, "%s needs %d px, the card has %d" % [item.name, width, label.size.x]))


func test_shop_cards_use_the_height_of_the_panel() -> void:
	node("ShopManager").reroll(true)
	await frames(3)
	var last: Control = _slot_buttons()[4]
	ok(node("ShopUI").get_global_rect().end.y - last.get_global_rect().end.y < 8.0, "empty space below 5 cards")


func test_unaffordable_card_is_darker() -> void:
	var shop := node("ShopManager")
	shop.reroll(true)
	var picture: Control = _slot_buttons()[0].get_node_or_null("%Portrait")
	ok(picture != null, "card has no portrait")
	if picture:
		GameEvents.gold_changed.emit(100)
		eq(picture.modulate, Color.WHITE, "affordable")
		GameEvents.gold_changed.emit(0)
		ok(picture.modulate.v < 0.8, "too expensive, but still bright")


func test_sell_button_is_on_screen() -> void:
	var hud := node("HUD")
	hud.show_unit_info(spawn_unit(UNIT.MOLE_SOLDIER), true) # longest stat text
	await frames(3)
	var sell: Rect2 = hud.sell_button.get_global_rect()
	ok(Rect2(0, 64, 1280, 656).encloses(sell), "sell button rect %s" % sell)
	ok(not hud.unit_info_panel.get_global_rect().intersects(hud.synergy_bg.get_global_rect()), "info panel overlaps synergy panel")
	ok(not sell.intersects(hud.unit_stats_box.get_global_rect()), "stats overlap sell button")
	ok(hud.unit_stats_box.size.y <= hud.unit_info_panel.size.y - 96.0, "stats are taller than the panel")


func test_game_over_panel_covers_the_rest_of_the_hud() -> void:
	var panel: Control = node("HUD").game_over_panel
	eq(panel.get_index(), panel.get_parent().get_child_count() - 1, "game over panel draw order")


# ── Camera ───────────────────────────────────────────────────────────────────

## Runs `check` in windows shaped like a PC, a phone and a tablet.
func _in_every_screen_shape(check: Callable) -> void:
	var before := get_window().size
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(1688, 780), Vector2i(1133, 744)]:
		get_window().size = shape
		await frames(3)
		await check.call(shape)
	get_window().size = before
	await frames(3)


func test_game_fills_every_screen_shape() -> void:
	await _in_every_screen_shape(func(shape: Vector2i) -> void:
		var view := get_viewport().get_visible_rect().size
		ok(absf(view.x / view.y - float(shape.x) / shape.y) < 0.01, "%s shows %s, so it has black bars" % [shape, view]))


func test_whole_map_is_visible_between_the_panels() -> void:
	await _in_every_screen_shape(func(shape: Vector2i) -> void:
		var hud := node("HUD")
		var free := Rect2(hud.synergy_bg.get_global_rect().end.x, hud.top_bar_bg.size.y, 0, 0)
		free.end = Vector2(hud.shop_bg.get_global_rect().position.x, get_viewport().get_visible_rect().size.y)
		for corner: Vector3 in [Vector3(-9, 0, -9), Vector3(9, 0, -9), Vector3(-9, 0, 9), Vector3(9, 0, 9)]:
			var at: Vector2 = node("Camera3D").unproject_position(corner)
			ok(free.has_point(at), "%s: %s is at %s, outside %s" % [shape, corner, at, free]))


func test_map_follows_the_finger() -> void:
	var cam: Camera3D = node("Camera3D")
	for zoom: float in [1.0, 2.0]:
		cam.set_zoom(zoom)
		var from := cam.unproject_position(Vector3.ZERO)
		cam._handle_pan(Vector2(30, 20))
		ok(cam.unproject_position(Vector3.ZERO).distance_to(from + Vector2(30, 20)) < 1.0, "zoom %s: the map moved by %s" % [zoom, cam.unproject_position(Vector3.ZERO) - from])


func test_camera_never_loses_the_map() -> void:
	var cam: Camera3D = node("Camera3D")
	for zoom: float in [0.1, 1.0, 5.0]:
		cam.set_zoom(zoom)
		for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			for i in 20:
				cam._handle_pan(direction * 500.0)
			var center := get_viewport().get_visible_rect().get_center()
			var ground: Vector3 = Plane.PLANE_XZ.intersects_ray(cam.project_ray_origin(center), cam.project_ray_normal(center))
			ok(maxf(absf(ground.x), absf(ground.z)) <= 10.0, "zoom %s, %s: looking at %s" % [zoom, direction, ground])


func test_every_corner_can_be_reached_when_zoomed_in() -> void:
	var cam: Camera3D = node("Camera3D")
	cam.set_zoom(5.0)
	for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, 8)]:
		for i in 20:
			cam._handle_pan(Vector2(-corner.x, -corner.z) * 50.0)
		ok(get_viewport().get_visible_rect().grow(-150.0).has_point(cam.unproject_position(corner)), "%s is at %s" % [corner, cam.unproject_position(corner)])


func test_mouse_wheel_zooms() -> void:
	var cam: Camera3D = node("Camera3D")
	var before := cam.size
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.position = Vector2(640, 400)
	wheel.pressed = true
	get_viewport().push_input(wheel, true)
	await frames(2)
	ok(cam.size < before, "size stayed %s" % cam.size)


# ── Map scenery ──────────────────────────────────────────────────────────────

func test_forest_reaches_the_edges_of_every_screen() -> void:
	var cam: Camera3D = node("Camera3D")
	await _in_every_screen_shape(func(shape: Vector2i) -> void:
		for direction: Vector2 in [Vector2(1, 1), Vector2(-1, -1)]:
			for i in 20:
				cam._handle_pan(direction * 500.0)
			var view := get_viewport().get_visible_rect().size
			for corner: Vector2 in [Vector2.ZERO, Vector2(view.x, 0), Vector2(0, view.y), view]:
				var at: Vector3 = Plane.PLANE_XZ.intersects_ray(cam.project_ray_origin(corner), cam.project_ray_normal(corner))
				var half: Vector2 = node("Surface").mesh.size * 0.5
				ok(absf(at.x) < half.x and absf(at.z) < half.y, "%s: the ground ends before %s" % [shape, at])
				var nearest := INF
				for prop: Dictionary in node("Decorations").props:
					nearest = minf(nearest, prop.position.distance_to(at))
				ok(nearest < 5.0, "%s: nothing grows around %s" % [shape, at]))


func test_scenery_keeps_off_the_path_and_the_cabin() -> void:
	for stage in 4:
		node("MapManager")._apply_stage_immediate(stage)
		await frames(2)
		var props: Array = node("Decorations").props
		ok(props.size() > 100, "stage %d has only %d props" % [stage, props.size()])
		for prop: Dictionary in props:
			if prop.is_burrow:
				continue
			ok(_path_distance(prop.position) >= 0.7 + prop.radius, "stage %d: prop on the path at %s" % [stage, prop.position])
			ok(prop.position.length() > 2.2, "stage %d: prop in the cabin at %s" % [stage, prop.position])


func test_trees_never_hide_the_field() -> void:
	for stage in 4:
		node("MapManager")._apply_stage_immediate(stage)
		await frames(2)
		for prop: Dictionary in node("Decorations").props:
			if prop.height < 1.8 or prop.is_burrow:
				continue
			# Seen from 45 degrees, something 3 high covers the 3 units behind it.
			var covered := Rect2(prop.position.x - prop.radius, prop.position.z - prop.height, prop.radius * 2.0, prop.height)
			ok(not covered.intersects(Rect2(-9, -9, 18, 18)), "stage %d: the tree at %s hides the field" % [stage, prop.position])


func test_every_map_has_its_own_look() -> void:
	var looks: Array = []
	for stage in 4:
		node("MapManager")._apply_stage_immediate(stage)
		await frames(2)
		var kinds := {}
		for prop: Dictionary in node("Decorations").props:
			kinds[prop.kind] = true
		var grass: Color = node("Surface").material_override.get_shader_parameter("grass")
		for other: Dictionary in looks:
			var shared := kinds.keys().filter(func(k: int) -> bool: return other.kinds.has(k))
			ok(shared.size() <= 2, "stage %d shares %d kinds of props with another one" % [stage, shared.size()])
			ok(grass != other.grass, "stage %d has the ground of another one" % stage)
		looks.append({"kinds": kinds, "grass": grass})


func test_painted_path_is_where_the_enemies_walk() -> void:
	for stage in 4:
		node("MapManager")._apply_stage_immediate(stage)
		var curve: Curve3D = node("EnemyPath").curve
		var material: ShaderMaterial = node("Surface").material_override
		var painted: PackedVector2Array = material.get_shader_parameter("path_points")
		eq(material.get_shader_parameter("path_count"), curve.point_count, "points of the painted path")
		for i in curve.point_count:
			var p := curve.get_point_position(i)
			eq(painted[i], Vector2(p.x, p.z), "stage %d, point %d" % [stage, i])


func test_props_make_room_for_units() -> void:
	var scenery := node("Decorations")
	ok(scenery.movable.size() > 3, "only %d props stand in the field" % scenery.movable.size())
	var prop: Node3D = scenery.movable[0]
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, prop.position)
	await frames(20)
	ok(not prop.visible, "the prop sticks out of the unit")
	u.global_position = Vector3(0, 0, 20)
	await frames(20)
	ok(prop.visible, "the prop did not come back")


func test_units_cannot_be_put_inside_the_cabin() -> void:
	for at: Vector3 in [Vector3.ZERO, Vector3(0.5, 0, 0.3), Vector3(-0.8, 0, 0.6)]:
		var valid: Vector3 = node("PlacementManager")._get_valid_pos(at)
		ok(valid.length() > 1.7, "%s became %s" % [at, valid])
		ok(_path_distance(valid) >= 1.19, "%s became %s on the path" % [at, valid])


func test_tapping_the_forest_does_not_place_a_unit_there() -> void:
	eq(node("PlacementManager")._raycast_ground(node("Camera3D").unproject_position(Vector3(0, 0, -11.5))), Vector3.INF, "ground hit in the forest")


func test_warmup_builds_the_scenery_in_advance() -> void:
	SceneryMeshBuilder._meshes.clear()
	await node("Warmup").prepare()
	eq(SceneryMeshBuilder._meshes.size(), SceneryMeshBuilder.Kind.size(), "scenery models")


# ── Warm-up ──────────────────────────────────────────────────────────────────

func test_warmup_builds_every_character_in_advance() -> void:
	UnitMeshBuilder._meshes.clear()
	EnemyMeshBuilder._meshes.clear()
	await node("Warmup").prepare()
	eq(UnitMeshBuilder._meshes.size(), UNIT.size(), "unit models")
	eq(EnemyMeshBuilder._meshes.size(), Enemy.EnemyVariant.size(), "enemy models")


func test_warmup_leaves_nothing_on_the_map() -> void:
	var root_nodes := get_tree().root.get_child_count()
	var camera := get_viewport().get_camera_3d()
	var environment: Environment = node("WorldEnvironment").environment
	await node("Warmup").prepare()
	await frames(2)
	eq(get_tree().root.get_child_count(), root_nodes, "nodes below root")
	eq(node("Warmup").get_child_count(), 0, "nodes of the warm-up")
	eq(get_viewport().get_camera_3d(), camera, "camera")
	eq(get_viewport().world_3d.environment, environment, "environment")
	eq(units().size() + get_tree().get_node_count_in_group("Enemy") + get_tree().get_node_count_in_group("HitEffect"), 0, "characters and effects")


func test_warmup_decodes_the_battle_music() -> void:
	await node("Warmup").prepare()
	for player: AudioStreamPlayer in [node("HUD")._bgm_battle, node("HUD")._bgm_boss]:
		ok(player.stream in node("Warmup")._kept, "%s is not prepared" % player.stream.resource_path)
		ok(player.stream.loop, "%s would stop at its end" % player.stream.resource_path)


func test_warmup_reports_its_progress() -> void:
	var seen: Array[float] = []
	var on_progress := func(done: float) -> void: seen.append(done)
	node("Warmup").progressed.connect(on_progress)
	await node("Warmup").prepare()
	node("Warmup").progressed.disconnect(on_progress)
	ok(seen.size() > 10, "only %d steps" % seen.size())
	var sorted := seen.duplicate()
	sorted.sort()
	eq(seen, sorted, "progress")
	eq(seen.back(), 1.0, "final progress")


# ── Placement ────────────────────────────────────────────────────────────────

func test_bought_unit_appears_on_the_map() -> void:
	var u := await buy_first_slot()
	ok(absf(u.global_position.x) <= 9.5 and absf(u.global_position.z) <= 9.5, "held unit at %s" % u.global_position)
	ok(_path_distance(Vector3(u.global_position.x, 0, u.global_position.z)) >= 1.19, "held unit on path")


func test_cancel_button_refunds_purchase() -> void:
	var u := await buy_first_slot()
	ok(u != null and node("ShopManager").current_gold < 100, "setup: purchase should cost gold")
	await click(node("HUD").cancel_placement_btn.get_global_rect().get_center())
	eq(node("ShopManager").current_gold, 100, "gold after cancel")
	eq(units().size(), 0, "units after cancel")
	ok(not node("PlacementManager").is_placing, "still placing")
	ok(not node("ShopManager").shop_slots[0].is_sold, "slot stays sold out")


func test_cancel_button_stays_when_buying_again_right_after_cancel() -> void:
	var btn: Button = node("HUD").cancel_placement_btn
	await buy_first_slot()
	node("PlacementManager").cancel_placement()
	await frames(3) # the button is still fading out
	await buy_first_slot()
	await frames(30)
	ok(node("PlacementManager").is_placing, "not placing")
	ok(btn.visible, "cancel button was hidden by the previous fade-out")


func test_buying_while_holding_a_unit_loses_nothing() -> void:
	var shop := node("ShopManager")
	var first: Unit = await buy_first_slot()
	shop.buy_unit_from_slot(1)
	await frames(5)
	var held := 0
	for u in get_tree().get_nodes_in_group("Unit"):
		if u.is_dragging:
			held += 1
	eq(held, 1, "units stuck in the held state")
	ok(is_instance_valid(first), "first unit vanished")


func test_cancel_moving_returns_unit_to_its_place() -> void:
	var pm := node("PlacementManager")
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	pm.start_placement(u)
	u.global_position = Vector3(-4, 0.8, 4)
	pm.cancel_placement()
	eq(u.global_position, Vector3(3, 0, 3), "position after cancelled move")
	eq(units().size(), 1, "units")


func test_click_on_map_places_held_unit() -> void:
	var u := await buy_first_slot()
	var target := Vector3(4, 0, 4)
	await click(node("Camera3D").unproject_position(target))
	ok(not node("PlacementManager").is_placing, "still placing")
	ok(u.global_position.distance_to(target) < 0.3, "placed at %s" % u.global_position)


func test_click_on_shop_does_not_place_unit_under_it() -> void:
	node("Camera3D").global_position.x -= 5.0 # put ground underneath the shop panel
	var u := await buy_first_slot()
	var before := u.global_position
	await click(node("HUD").reroll_button.get_global_rect().get_center())
	ok(node("PlacementManager").is_placing, "clicking the shop dropped the held unit")
	eq(u.global_position, before, "held unit position")


func test_dragging_a_unit_does_not_pan_the_camera() -> void:
	var cam: Camera3D = node("Camera3D")
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	await frames(5)
	var before := cam.global_position
	await drag(cam.unproject_position(Vector3(3, 0.5, 3)), cam.unproject_position(Vector3(-4, 0, 4)))
	eq(cam.global_position, before, "camera position after moving a unit")
	ok(u.global_position.distance_to(Vector3(-4, 0, 4)) < 1.0, "unit ended at %s" % u.global_position)
	ok(not node("PlacementManager").is_placing, "still holding the unit")


func test_dragging_a_just_bought_unit_moves_it_not_the_camera() -> void:
	var cam: Camera3D = node("Camera3D")
	var u := await buy_first_slot()
	var before := cam.global_position
	await drag(cam.unproject_position(u.global_position), cam.unproject_position(Vector3(5, 0, 5)))
	eq(cam.global_position, before, "camera position after dragging the bought unit")
	ok(u.global_position.distance_to(Vector3(5, 0, 5)) < 1.0, "unit ended at %s" % u.global_position)
	ok(not node("PlacementManager").is_placing, "still holding the unit")


func test_a_finger_drags_a_just_bought_unit() -> void:
	var cam: Camera3D = node("Camera3D")
	var u := await buy_first_slot()
	var before := cam.global_position
	await drag(cam.unproject_position(u.global_position), cam.unproject_position(Vector3(5, 0, 5)), true)
	eq(cam.global_position, before, "camera position after dragging with a finger")
	ok(u.global_position.distance_to(Vector3(5, 0, 5)) < 1.0, "unit ended at %s" % u.global_position)


func test_pressing_just_beside_a_unit_still_grabs_it() -> void:
	var cam: Camera3D = node("Camera3D")
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	await frames(5)
	var before := cam.global_position
	var beside := cam.unproject_position(Vector3(3, 0.5, 3)) + Vector2(38, 0)
	await drag(beside, cam.unproject_position(Vector3(-4, 0, 4)))
	eq(cam.global_position, before, "camera position after a near miss")
	ok(u.global_position.distance_to(Vector3(-4, 0, 4)) < 1.0, "unit ended at %s" % u.global_position)


func test_panning_the_map_keeps_the_bought_unit_in_hand() -> void:
	var cam: Camera3D = node("Camera3D")
	await buy_first_slot()
	var before := cam.global_position
	await drag(cam.unproject_position(Vector3(-5, 0, 5)), cam.unproject_position(Vector3(-2, 0, 5)))
	ok(cam.global_position.x < before.x - 0.5, "camera did not pan")
	ok(node("PlacementManager").is_placing, "panning dropped the unit")


func test_clicking_a_unit_selects_it_without_picking_it_up() -> void:
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	await frames(5)
	node("HUD").intro_panel.hide()
	await click(node("Camera3D").unproject_position(Vector3(3, 0.5, 3)))
	eq(node("PlacementManager").selected_unit_locked, u, "selected unit")
	eq(u.global_position, Vector3(3, 0, 3), "position after a plain click")


func test_dragging_the_ground_pans_the_camera() -> void:
	var cam: Camera3D = node("Camera3D")
	var before := cam.global_position
	await drag(cam.unproject_position(Vector3(-4, 0, 4)), cam.unproject_position(Vector3(-1, 0, 4)))
	ok(cam.global_position.x < before.x - 0.5, "camera did not pan")


func test_releasing_a_unit_over_the_shop_ends_the_drag() -> void:
	var cam: Camera3D = node("Camera3D")
	spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	await frames(5)
	await drag(cam.unproject_position(Vector3(3, 0.5, 3)), node("HUD").reroll_button.get_global_rect().get_center())
	ok(not node("PlacementManager").is_placing, "still holding the unit")
	var before := cam.global_position
	await drag(cam.unproject_position(Vector3(-4, 0, 4)), cam.unproject_position(Vector3(-1, 0, 4)))
	ok(cam.global_position.x < before.x - 0.5, "camera no longer pans")


func test_units_leave_the_new_path_on_stage_change() -> void:
	var on_new_path: Array = [Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(-4, 0, 1.4)]
	for p in on_new_path:
		spawn_unit(UNIT.VINE_GOLEM, 1, p)
	node("MapManager")._apply_stage_immediate(3)
	await frames(2)
	for u: Unit in units():
		ok(_path_distance(u.global_position) >= 1.19, "unit still on path at %s" % u.global_position)
		for other: Unit in units():
			ok(u == other or u.global_position.distance_to(other.global_position) > 1.0, "units stacked at %s" % u.global_position)


# ── Unit models ──────────────────────────────────────────────────────────────

func test_every_unit_model_is_one_mesh_standing_on_the_ground() -> void:
	for type: int in Unit.UNIT_DATA:
		var model := UnitMeshBuilder.build(type)
		var unit_name: String = Unit.UNIT_DATA[type]["name"]
		eq(model.get_child_count(), 1, "%s mesh count" % unit_name)
		var box: AABB = (model.get_child(0) as MeshInstance3D).mesh.get_aabb()
		ok(absf(box.position.y) < 0.03, "%s feet are at %.2f" % [unit_name, box.position.y])
		ok(box.size.y > 0.7 and box.size.y < 1.6, "%s height is %.2f" % [unit_name, box.size.y])
		ok(maxf(box.size.x, box.size.z) < 1.7, "%s footprint is %s" % [unit_name, box.size])
		model.free()


func test_units_of_one_type_share_their_mesh() -> void:
	var a := UnitMeshBuilder.build(UNIT.VINE_GOLEM)
	var b := UnitMeshBuilder.build(UNIT.VINE_GOLEM)
	eq((a.get_child(0) as MeshInstance3D).mesh, (b.get_child(0) as MeshInstance3D).mesh, "mesh")
	a.free()
	b.free()


func test_a_unit_keeps_its_face_visible_when_the_enemy_is_behind_it() -> void:
	var u := spawn_unit(UNIT.LIGHTNING_SQUIRREL, 1, Vector3(3, 0, 3))
	var enemy := Node3D.new()
	add_child(enemy)
	enemy.global_position = Vector3(3.5, 0, -5)
	u.target = enemy
	for i in 60:
		u._face_target(0.05)
	ok(u.global_basis.z.z > 0.2, "unit faces %s, away from the camera" % u.global_basis.z)
	ok(u.global_basis.z.x > 0.5, "unit does not turn to the enemy's side: %s" % u.global_basis.z)
	enemy.queue_free()


func test_attack_animation_settles_back_to_rest() -> void:
	var u := spawn_unit(UNIT.VINE_GOLEM, 1, Vector3(3, 0, 3))
	u.set_process(false)
	u._play_attack()
	u._animate(0.1)
	ok(u._model_node.position.z > 0.05, "no lunge: %s" % u._model_node.position)
	u._animate(1.0)
	ok(absf(u._model_node.position.z) < 0.001, "model stays off its spot: %s" % u._model_node.position)


# ── Enemy models ─────────────────────────────────────────────────────────────

func test_every_enemy_model_is_one_mesh_standing_on_the_ground() -> void:
	for variant: String in Enemy.EnemyVariant:
		var model := EnemyMeshBuilder.build(Enemy.EnemyVariant[variant])
		eq(model.get_child_count(), 1, "%s mesh count" % variant)
		var box: AABB = (model.get_child(0) as MeshInstance3D).mesh.get_aabb()
		ok(absf(box.position.y) < 0.03, "%s feet are at %.2f" % [variant, box.position.y])
		ok(box.size.y > 0.7 and box.size.y < 1.9, "%s height is %.2f" % [variant, box.size.y])
		model.free()
	var e := spawn_enemy(3.0)
	await frames(3)
	ok(absf(e.model.global_position.y - e.global_position.y) < 0.1, "model floats at %.2f" % e.model.global_position.y)


func test_slow_tint_affects_only_that_enemy_and_wears_off() -> void:
	var slowed := spawn_enemy(3.0)
	var other := spawn_enemy(6.0)
	await frames(3)
	slowed.apply_slow(0.5, 0.2)
	ok(enemy_color(slowed) != Color.WHITE, "slowed enemy is not tinted")
	eq(enemy_color(other), Color.WHITE, "colour of the other enemy")
	await get_tree().create_timer(0.4).timeout
	eq(enemy_color(slowed), Color.WHITE, "colour after the slow ended")


func test_enemies_never_turn_their_back_to_the_camera() -> void:
	var length: float = (node("EnemyPath") as Path3D).curve.get_baked_length()
	var e := spawn_enemy(0.0)
	await frames(3)
	for i in 20:
		e.progress = length * i / 20.0
		for k in 30:
			e._animate(0.05)
		ok(e.model.global_basis.z.z > 0.0, "at %d%% of the path the face points to %s" % [i * 5, e.model.global_basis.z])


func enemy_color(e: Enemy) -> Color:
	var mesh := e.model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return (mesh.get_active_material(0) as StandardMaterial3D).albedo_color


# ── Performance ──────────────────────────────────────────────────────────────

func test_a_crowd_of_enemies_stays_cheap_to_draw() -> void:
	var a := spawn_enemy(3.0)
	var b := spawn_enemy(6.0)
	await frames(3)
	eq(a.find_children("*", "SubViewport", true, false).size(), 0, "viewports per enemy")
	var mesh_a := a.model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh_b := b.model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	eq(mesh_a.mesh.get_surface_count(), 1, "surfaces per character")
	eq(mesh_a.get_active_material(0), mesh_b.get_active_material(0), "material of two enemies")
	for type: int in Unit.UNIT_DATA:
		var model := UnitMeshBuilder.build(type)
		var triangles: int = (model.get_child(0) as MeshInstance3D).mesh.get_faces().size() / 3
		ok(triangles < 6000, "%s has %d triangles" % [Unit.UNIT_DATA[type]["name"], triangles])
		model.free()


func test_health_bar_shows_the_remaining_health_then_hides() -> void:
	var e := spawn_enemy(3.0, 100.0)
	await frames(3)
	ok(not e.health_bar.visible, "bar is visible before any damage")
	e.take_damage(25.0)
	ok(e.health_bar.visible, "bar is hidden after damage")
	ok(absf(e.health_bar.get_instance_shader_parameter("fill") - 0.75) < 0.01, "bar shows %s" % e.health_bar.get_instance_shader_parameter("fill"))
	e._process(3.5)
	ok(not e.health_bar.visible, "bar never hides")


func test_a_hit_flashes_and_returns_to_the_slow_tint() -> void:
	var e := spawn_enemy(3.0)
	await frames(3)
	e.apply_slow(0.5, 5.0)
	var slow_color := enemy_color(e)
	e.take_damage(1.0)
	ok(enemy_color(e) != slow_color, "no flash on hit")
	e._process(0.2)
	eq(enemy_color(e), slow_color, "colour after the flash")


func test_hit_sparks_are_capped() -> void:
	var e := spawn_enemy(3.0)
	await frames(3)
	for i in 60:
		e.take_damage(1.0)
	ok(get_tree().get_node_count_in_group("HitEffect") > 0, "no sparks at all")
	ok(get_tree().get_node_count_in_group("HitEffect") <= 20, "%d sparks alive" % get_tree().get_node_count_in_group("HitEffect"))


func test_3d_resolution_is_capped_on_dense_screens() -> void:
	var map := node("MapManager")
	eq(map.render_scale_for(720.0), 1.0, "scale on a 720p window")
	eq(map.render_scale_for(1080.0), 1.0, "scale on a 1080p window")
	eq(map.render_scale_for(1440.0), 0.75, "scale on a phone with 1440 physical rows")


func test_window_title_is_the_game_name() -> void:
	eq(get_window().title, "First Defense", "window title")


# ── AI player (MCP) ──────────────────────────────────────────────────────────

func agent(command: String, args: Dictionary = {}) -> Dictionary:
	return await node("AgentPlayer").execute(command, args)


func agent_game() -> Dictionary:
	var state := await agent("new_game")
	node("ShopManager").current_gold = 100
	return state


func test_agent_sees_a_fresh_run() -> void:
	var state := await agent_game()
	eq(state.get("phase"), "preparation", "phase")
	eq(state.get("wave"), 1, "wave")
	eq(state.get("gold"), 25, "gold")
	eq(state.get("shop", []).size(), 5, "shop slots")
	eq(state.get("units", [0]).size(), 0, "units")
	ok(state["map"]["enemy_path"].size() > 2, "path should be described")
	ok(JSON.stringify(state).length() < 4000, "state should stay small")


func test_agent_time_stands_still_between_commands() -> void:
	await agent_game()
	var left: float = node("WaveManager").timer.time_left
	await frames(30)
	eq(node("WaveManager").timer.time_left, left, "preparation time while the AI thinks")
	var state := await agent("advance", {"seconds": 3})
	ok(absf(state["preparation_seconds_left"] - (left - 3.0)) < 0.3, "3 s should pass, left: %s" % state["preparation_seconds_left"])


func test_agent_buys_and_places_a_unit() -> void:
	await agent_game()
	var price: int = (await agent("state"))["shop"][1]["price"]
	var state := await agent("buy_unit", {"slot": 1, "x": 3.0, "z": 4.5})
	eq(state["gold"], 100 - price, "gold after buying")
	eq(state["units"].size(), 1, "units on the map")
	eq(Vector2(state["units"][0]["x"], state["units"][0]["z"]), Vector2(3.0, 4.5), "position")
	eq(state["shop"][1]["sold"], true, "slot sold")
	eq(units()[0].is_dragging, false, "unit is placed, not held")
	eq(node("PlacementManager").is_placing, false, "placement mode")


func test_agent_unit_on_a_taken_spot_goes_next_to_it() -> void:
	await agent_game()
	for i in 3: # three different units, so that they do not merge
		node("ShopManager").shop_slots[i].unit_type = [UNIT.MOLE_SOLDIER, UNIT.ROCK_MONKEY, UNIT.POISON_FROG][i]
	await agent("buy_unit", {"slot": 0, "x": 3.0, "z": 4.5})
	await agent("buy_unit", {"slot": 1, "x": 3.0, "z": 4.5})   # taken
	await agent("buy_unit", {"slot": 2, "x": 8.0, "z": 0.0})   # on the path
	var placement := node("PlacementManager")
	eq(units().size(), 3, "units on the map")
	for u in units():
		ok(placement._is_free_spot(u.global_position, u), "%s should stand on a free spot" % u.global_position)


func test_agent_gets_reasons_for_impossible_moves() -> void:
	await agent_game()
	node("ShopManager").current_gold = 0
	var impossible := {
		"buy_unit": {"slot": 0, "x": 3, "z": 3}, "reroll": {}, "upgrade_cabin": {},
		"sell_unit": {"unit_id": 99}, "move_unit": {"unit_id": 99, "x": 0, "z": 0},
		"choose_relic": {"index": 0}, "fly": {},
	}
	for command: String in impossible:
		var result := await agent(command, impossible[command])
		ok(str(result.get("error", "")).length() > 10, "%s should explain why it fails: %s" % [command, result])
	node("ShopManager").current_gold = 100
	ok((await agent("buy_unit", {"slot": 9})).has("error"), "unknown slot")
	ok((await agent("buy_unit", {"slot": 0, "x": 50, "z": 0})).has("error"), "outside the map")
	eq(node("ShopManager").current_gold, 100, "gold after failed commands")


func test_agent_moves_and_sells_a_unit() -> void:
	await agent_game()
	var id: int = (await agent("buy_unit", {"slot": 0, "x": 3.0, "z": 4.5}))["units"][0]["id"]
	var state := await agent("move_unit", {"unit_id": id, "x": -4.5, "z": 3.0})
	eq(Vector2(state["units"][0]["x"], state["units"][0]["z"]), Vector2(-4.5, 3.0), "new position")
	var gold: int = state["gold"]
	var value: int = state["units"][0]["sell_value"]
	state = await agent("sell_unit", {"unit_id": id})
	eq(state["gold"], gold + value, "gold after selling")
	eq(state["units"].size(), 0, "units after selling")


func test_agent_three_equal_units_merge() -> void:
	await agent_game()
	for slot: Dictionary in node("ShopManager").shop_slots:
		slot.unit_type = UNIT.MOLE_SOLDIER
	var state := {}
	for i in 3:
		state = await agent("buy_unit", {"slot": i, "x": -3.0 + 3.0 * i, "z": 4.5})
	eq(state["units"].size(), 1, "units after the merge")
	eq(state["units"][0]["stars"], 2, "stars after the merge")


func test_agent_advance_stops_when_the_wave_is_cleared() -> void:
	await agent_game()
	await agent("start_wave")
	eq((await agent("state"))["phase"], "wave", "phase after start")
	node("WaveManager").enemies_to_spawn = 0
	await agent("advance", {"seconds": 0.5})
	for e in node("EnemyPath").get_children():
		if e is Enemy:
			e.take_damage(1000000.0)
	var state := await agent("advance", {"seconds": 30})
	eq(state["advanced"]["stopped_by"], "next_preparation", "reason to stop")
	ok(state["advanced"]["seconds"] < 5.0, "should stop early, not after %s s" % state["advanced"]["seconds"])
	eq(state["wave"], 2, "wave")


func test_agent_chooses_a_relic() -> void:
	await agent_game()
	node("WaveManager").is_preparation = false
	RelicManager.generate_offer()
	var state := await agent("state")
	eq(state["phase"], "choose_relic", "phase")
	eq(state["relic_choices"].size(), 3, "choices")
	ok((await agent("advance", {"seconds": 1})).has("error"), "time cannot pass before the choice")
	state = await agent("choose_relic", {"index": 1})
	eq(state["relics"].size(), 1, "relics owned")
	eq(get_tree().paused, false, "game goes on")


func test_agent_sees_the_end_of_the_run() -> void:
	await agent_game()
	await agent("start_wave")
	node("Cabin").current_health = 1.0
	GameEvents.base_damaged.emit(1)
	var state := await agent("state")
	eq(state["phase"], "game_over", "phase")
	state = await agent("new_game")
	eq(state["phase"], "preparation", "phase of the next run")


func test_agent_game_keeps_running_in_the_background() -> void:
	await agent_game()
	node("HUD").notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	eq(get_tree().paused, false, "paused after losing focus")


func test_agent_guide_covers_every_unit() -> void:
	var guide := await agent("guide")
	eq(guide.get("units", []).size(), Unit.UNIT_DATA.size(), "units in the guide")
	for u: Dictionary in guide.get("units", []):
		ok(str(u.get("ability", "")).length() > 5, "%s needs an ability text" % u.get("name"))


func test_agent_screen_stays_clear_between_waves() -> void:
	await agent_game()
	var hud := node("HUD")
	for i in 2:
		await agent("start_wave")
		await agent("advance", {"seconds": 1})
		eq(hud.enemy_counter_pill.visible, true, "enemy counter in wave %d" % (i + 1))
		node("WaveManager").enemies_to_spawn = 0
		for e in node("EnemyPath").get_children():
			if e is Enemy:
				e.take_damage(1000000.0)
		var state := await agent("advance", {"seconds": 30})
		eq(state["phase"], "preparation", "phase")
		eq(hud.intro_panel.visible, false, "the preparation panel would cover the map")
