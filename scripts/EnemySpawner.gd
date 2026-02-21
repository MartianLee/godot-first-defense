extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_interval: float = 2.0
@export var path_node_path: NodePath

@onready var path_node: Path3D = get_node(path_node_path)
@onready var timer: Timer = $Timer

func _ready():
	if not path_node:
		push_error("EnemySpawner: path_node is not set!")
		return
	
	timer.wait_time = spawn_interval
	timer.start()

func _on_timer_timeout():
	spawn_enemy()

func spawn_enemy():
	if not enemy_scene: return
	
	var new_enemy = enemy_scene.instantiate()
	path_node.add_child(new_enemy)
	# PathFollow3D (Enemy) starts at progress 0
