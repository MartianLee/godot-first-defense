extends Node3D

@export var enemy_scene: PackedScene
@export var path_node_path: NodePath
@onready var path_node: Path3D = get_node(path_node_path)

@export var preparation_time: float = 10.0

# --- Base Stats (Wave 1) ---
const BASE_ENEMY_HP: float    = 50.0
const BASE_ENEMY_SPEED: float = 3.8

# --- State ---
var current_wave: int = 0
var enemies_to_spawn: int = 0
var enemies_alive: int = 0
var enemies_killed: int = 0
var is_preparation: bool = true
var is_game_over: bool = false
var _wave_total: int = 0

# --- Current Wave Modifiers ---
var _wave_hp_mult: float       = 1.0
var _wave_speed_mult: float    = 1.0
var _wave_dmg_resist: float    = 1.0
var _wave_interval_mult: float = 1.0
var _wave_types: Array         = []

@onready var timer: Timer = $Timer

func _ready():
	GameEvents.game_over.connect(_on_game_over)
	GameEvents.enemy_defeated.connect(_on_enemy_defeated)
	GameEvents.wave_finished.connect(_on_wave_finished_skill)
	GameEvents.enemy_split.connect(_on_enemy_split)
	await get_tree().process_frame
	start_game()

func _on_enemy_defeated() -> void:
	enemies_killed += 1

func _on_game_over() -> void:
	is_game_over = true
	var essence := enemies_killed * 1 + current_wave * 5
	GameEvents.run_ended.emit(current_wave, enemies_killed, essence)

func _on_wave_finished_skill(_wave: int) -> void:
	if SkillTree.is_unlocked("global_cabin_regen"):
		GameEvents.base_healed.emit(1)

func start_game():
	if current_wave == 0:
		start_preparation()

func start_preparation():
	is_preparation = true
	current_wave += 1
	var hint: String = get_wave_type_hint(current_wave)
	var effective_time: float = preparation_time + RelicManager.get_prep_time_bonus()
	GameEvents.preparation_started.emit(current_wave, effective_time, hint)

	timer.wait_time = effective_time
	timer.one_shot = true
	timer.start()

func skip_preparation():
	if is_preparation:
		timer.stop()
		start_wave()

func _on_timer_timeout():
	if is_preparation:
		start_wave()
	else:
		spawn_next_enemy()

# ── Wave Type Logic ─────────────────────────────────────────────────────────

func _get_wave_types(wave: int) -> Array:
	var types: Array = []
	if wave % 10 == 0:
		types.append("elite")
		types.append("boss")
	elif wave % 5 == 0:
		types.append("rush")
	if wave % 7 == 0:
		types.append("swarm")
	return types

func get_wave_type_hint(wave: int) -> String:
	var types: Array = _get_wave_types(wave)
	if types.is_empty():
		return ""
	var parts: Array = []
	for t: String in types:
		match t:
			"rush":
				parts.append("⚡ 러시 — 빠른 버섯 떼. 슬로우 유닛을 경로 앞에 배치하세요.")
			"elite":
				parts.append("🛡 정예 — 강철 버섯 등장. 독·지속 피해 유닛을 우선 배치하세요.")
			"boss":
				parts.append("💀 보스 포함 — 대장 버섯에게 집중 화력 + 슬로우 필수.")
			"swarm":
				parts.append("🌊 군세 — 약하지만 엄청난 수의 버섯. 광역 유닛이 핵심!")
	return "\n".join(parts)

# ── Wave Start / Spawn ───────────────────────────────────────────────────────

func start_wave():
	is_preparation = false

	# Build wave modifiers
	_wave_types        = _get_wave_types(current_wave)
	_wave_hp_mult      = 1.0
	_wave_speed_mult   = 1.0
	_wave_dmg_resist   = 1.0
	_wave_interval_mult = 1.0

	var count_mult: float = 1.0

	for t: String in _wave_types:
		match t:
			"rush":
				_wave_hp_mult    *= 0.55
				_wave_speed_mult *= 1.6
				count_mult       *= 1.8
			"elite":
				_wave_hp_mult    *= 3.0
				_wave_dmg_resist  = 0.5
				count_mult       *= 0.4
			"swarm":
				_wave_hp_mult       *= 0.4
				_wave_interval_mult *= 0.5
				count_mult          *= 2.5
			# "boss" handled via spawn_boss(); no regular-count modifier

	var base_count: int = 7 + current_wave * 2 + (current_wave / 5) * 3
	enemies_to_spawn = int(base_count * count_mult)
	enemies_alive = 0
	_wave_total = enemies_to_spawn + (1 if "boss" in _wave_types else 0)

	GameEvents.wave_started.emit(current_wave)
	GameEvents.wave_enemy_count_changed.emit(_wave_total, _wave_total)

	if "boss" in _wave_types:
		spawn_boss()

	spawn_next_enemy()

func spawn_next_enemy():
	if enemies_to_spawn > 0:
		enemies_to_spawn -= 1
		spawn_enemy()

		var interval: float = max(0.30, 0.80 - current_wave * 0.022)
		interval *= _wave_interval_mult
		timer.wait_time = interval
		timer.one_shot = true
		timer.start()

func spawn_enemy():
	if not enemy_scene:
		push_error("WaveManager: enemy_scene is null!")
		return

	var new_enemy: Enemy = enemy_scene.instantiate() as Enemy
	path_node.add_child(new_enemy)

	# HP: 25% compound growth per wave
	var hp: float = BASE_ENEMY_HP * pow(1.25, current_wave - 1) * _wave_hp_mult
	new_enemy.max_health    = hp
	new_enemy.current_health = hp

	# Speed: gradual increase
	var spd: float = (BASE_ENEMY_SPEED + current_wave * 0.12) * _wave_speed_mult
	new_enemy.speed      = spd
	new_enemy.base_speed = spd

	# Wave-level damage resistance (elite)
	new_enemy.damage_resistance = _wave_dmg_resist

	# Gold: decreases at later waves
	var wave_gold: int = 2
	if current_wave >= 20:
		wave_gold = 1
	new_enemy.gold_reward = wave_gold

	# Pick and apply variant
	var v: int = _pick_enemy_variant(current_wave)
	_apply_variant(new_enemy, v)

	# SkillTree: 황금 숲
	if SkillTree.is_unlocked("global_golden_forest"):
		new_enemy.gold_reward += 1

	enemies_alive += 1
	new_enemy.tree_exited.connect(_on_enemy_destroyed)
	_emit_enemy_count()

func spawn_boss():
	if not enemy_scene:
		return

	var boss: Enemy = enemy_scene.instantiate() as Enemy
	path_node.add_child(boss)

	var hp: float = BASE_ENEMY_HP * pow(1.25, current_wave - 1) * 6.5
	boss.max_health    = hp
	boss.current_health = hp

	var spd: float = (BASE_ENEMY_SPEED + current_wave * 0.12) * 0.65
	boss.speed      = spd
	boss.base_speed = spd

	boss.damage_to_base = 2
	boss.gold_reward    = 8
	boss.variant        = Enemy.EnemyVariant.BOSS

	enemies_alive += 1
	boss.tree_exited.connect(_on_enemy_destroyed)
	_emit_enemy_count()

# ── Enemy Variant Helpers ───────────────────────────────────────────────────

func _pick_enemy_variant(wave: int) -> int:
	var pool: Array = [
		Enemy.EnemyVariant.NORMAL,
		Enemy.EnemyVariant.NORMAL,
		Enemy.EnemyVariant.NORMAL,
	]
	if wave >= 4:
		pool.append(Enemy.EnemyVariant.RUNNER)
		pool.append(Enemy.EnemyVariant.RUNNER)
	if wave >= 7:
		pool.append(Enemy.EnemyVariant.ARMORED)
	if wave >= 10:
		pool.append(Enemy.EnemyVariant.HEALER)
	if wave >= 13:
		pool.append(Enemy.EnemyVariant.SPLITTER)
	return pool[randi() % pool.size()]

func _apply_variant(enemy: Enemy, v: int) -> void:
	enemy.variant = v
	match v:
		Enemy.EnemyVariant.RUNNER:
			enemy.speed       *= 1.9
			enemy.base_speed   = enemy.speed
			enemy.max_health  *= 0.4
			enemy.current_health = enemy.max_health
		Enemy.EnemyVariant.ARMORED:
			enemy.max_health  *= 2.2
			enemy.current_health = enemy.max_health
			enemy.damage_resistance = min(enemy.damage_resistance, 0.45)
			enemy.gold_reward  = 4
		Enemy.EnemyVariant.HEALER:
			enemy.max_health  *= 0.8
			enemy.current_health = enemy.max_health
			enemy.gold_reward  = 4
		Enemy.EnemyVariant.SPLITTER:
			enemy.gold_reward  = 6

# ── Wave End ────────────────────────────────────────────────────────────────

func _on_enemy_destroyed():
	enemies_alive -= 1
	_emit_enemy_count()
	if not is_preparation and enemies_to_spawn <= 0 and enemies_alive <= 0:
		finish_wave()

func _on_enemy_split(path_node_ref: Node3D, prog: float) -> void:
	for i: int in 2:
		if not enemy_scene:
			break
		var mini: Enemy = enemy_scene.instantiate() as Enemy
		path_node_ref.add_child(mini)
		mini.progress = prog

		var hp: float = BASE_ENEMY_HP * pow(1.25, current_wave - 1) * 0.35
		mini.max_health    = hp
		mini.current_health = hp

		var spd: float = BASE_ENEMY_SPEED + current_wave * 0.12
		mini.speed      = spd
		mini.base_speed = spd

		mini.gold_reward = 1

		enemies_alive += 1
		_wave_total += 1
		mini.tree_exited.connect(_on_enemy_destroyed)

func _emit_enemy_count() -> void:
	var remaining := enemies_alive + enemies_to_spawn
	GameEvents.wave_enemy_count_changed.emit(remaining, _wave_total)

func finish_wave():
	if is_game_over:
		return

	# Wave clear gold bonus (invest_wise: ×2)
	var bonus_gold: int = current_wave
	if RelicManager.has("invest_wise"):
		bonus_gold *= 2
	GameEvents.gold_earned.emit(bonus_gold)

	GameEvents.wave_finished.emit(current_wave)

	if not is_inside_tree():
		return

	await get_tree().create_timer(2.0).timeout

	if is_game_over:
		return

	# 5웨이브마다 유물 선택 제공
	if current_wave % 5 == 0:
		RelicManager.generate_offer()
		await GameEvents.relic_selection_done

	if is_game_over:
		return
	start_preparation()
