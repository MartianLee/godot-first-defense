extends Node3D

@export var enemy_scene: PackedScene
@export var path_node_path: NodePath
@onready var path_node: Path3D = get_node(path_node_path)

# --- Configuration ---
@export var preparation_time: float = 10.0
@export var base_enemy_count: int = 5
@export var spawn_interval: float = 0.8

# --- State ---
var current_wave: int = 0
var enemies_to_spawn: int = 0
var enemies_alive: int = 0
var enemies_killed: int = 0      # total kills this run (for Essence calc)
var is_preparation: bool = true
var is_game_over: bool = false

@onready var timer: Timer = $Timer

func _ready():
	GameEvents.game_over.connect(_on_game_over)
	GameEvents.enemy_defeated.connect(_on_enemy_defeated)
	GameEvents.wave_finished.connect(_on_wave_finished_skill)
	# Always auto-start: Lobby handles the pre-game flow
	# 한 프레임 대기 — HUD 등 다른 노드의 _ready()가 모두 완료된 뒤 시작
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
	GameEvents.preparation_started.emit(current_wave, preparation_time)

	timer.wait_time = preparation_time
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

func start_wave():
	is_preparation = false
	enemies_to_spawn = base_enemy_count + (current_wave * 2)
	enemies_alive = 0

	GameEvents.wave_started.emit(current_wave)
	spawn_next_enemy()

func spawn_next_enemy():
	if enemies_to_spawn > 0:
		spawn_enemy()
		enemies_to_spawn -= 1

		timer.wait_time = spawn_interval
		timer.one_shot = true
		timer.start()

func spawn_enemy():
	if not enemy_scene:
		push_error("WaveManager: enemy_scene is null!")
		return

	var new_enemy = enemy_scene.instantiate()
	path_node.add_child(new_enemy)

	new_enemy.max_health += (current_wave - 1) * 15.0
	new_enemy.current_health = new_enemy.max_health
	new_enemy.speed += (current_wave - 1) * 0.2

	# Skill tree: 황금 숲 — bonus gold per kill
	if SkillTree.is_unlocked("global_golden_forest"):
		new_enemy.gold_reward += 1

	enemies_alive += 1
	new_enemy.tree_exited.connect(_on_enemy_destroyed)

func _on_enemy_destroyed():
	enemies_alive -= 1
	if not is_preparation and enemies_to_spawn <= 0 and enemies_alive <= 0:
		finish_wave()

func finish_wave():
	if is_game_over:
		return

	GameEvents.wave_finished.emit(current_wave)

	if not is_inside_tree():
		return

	await get_tree().create_timer(2.0).timeout

	if is_game_over:
		return
	start_preparation()
