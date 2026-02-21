extends Node3D

@export var enemy_scene: PackedScene
@export var path_node_path: NodePath
@onready var path_node: Path3D = get_node(path_node_path)

# --- Configuration ---
@export var preparation_time: float = 10.0
@export var base_enemy_count: int = 5
@export var spawn_interval: float = 1.0

# --- State ---
var current_wave: int = 0
var enemies_to_spawn: int = 0
var enemies_alive: int = 0
var is_preparation: bool = true

@onready var timer: Timer = $Timer

func _ready():
	start_preparation()

func start_preparation():
	is_preparation = true
	current_wave += 1
	GameEvents.preparation_started.emit(preparation_time)
	
	timer.wait_time = preparation_time
	timer.one_shot = true
	timer.start()
	print("Preparation for Wave ", current_wave, " started!")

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
	enemies_to_spawn = base_enemy_count + (current_wave * 2) # More enemies each wave
	enemies_alive = 0 # Will be counted as they are instantiated
	
	GameEvents.wave_started.emit(current_wave)
	
	# Start spawning first enemy
	spawn_next_enemy()

func spawn_next_enemy():
	if enemies_to_spawn > 0:
		spawn_enemy()
		enemies_to_spawn -= 1
		
		# Set timer for next spawn in this wave
		timer.wait_time = spawn_interval
		timer.one_shot = true
		timer.start()
	else:
		# No more enemies to spawn for this wave
		pass

func spawn_enemy():
	if not enemy_scene:
		push_error("WaveManager: enemy_scene is null!")
		return
		
	var new_enemy = enemy_scene.instantiate()
	path_node.add_child(new_enemy)
	
	# Increase difficulty based on wave
	new_enemy.max_health += (current_wave - 1) * 10.0
	new_enemy.current_health = new_enemy.max_health
	new_enemy.speed += (current_wave - 1) * 0.2
	
	enemies_alive += 1
	# Connect to tree_exited to know when an enemy is destroyed or reaches base
	new_enemy.tree_exited.connect(_on_enemy_destroyed)

func _on_enemy_destroyed():
	enemies_alive -= 1
	if not is_preparation and enemies_to_spawn <= 0 and enemies_alive <= 0:
		finish_wave()

func finish_wave():
	print("Wave ", current_wave, " Finished!")
	GameEvents.wave_finished.emit(current_wave)
	
	# Small delay before next preparation
	await get_tree().create_timer(2.0).timeout
	start_preparation()
