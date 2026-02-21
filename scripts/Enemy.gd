extends PathFollow3D
class_name Enemy

# --- Exported Variables ---
@export_group("Base Stats")
@export var enemy_name: String = "Dark Soldier"
@export var speed: float = 3.0
@export var max_health: float = 30.0
@export var damage_to_base: int = 1
@export var gold_reward: int = 10
@export var hit_effect_scene: PackedScene

# --- Internal Variables ---
var current_health: float

# --- Nodes ---
@onready var sprite: Sprite3D = $CharacterBody3D/Sprite3D

func _ready():
	current_health = max_health
	add_to_group("Enemy")

func _process(delta):
	# Move along the path
	progress += speed * delta
	
	# Check if reached the end of the path
	if progress_ratio >= 1.0:
		reach_base()

func take_damage(amount: float):
	current_health -= amount
	
	# Visual feedback: Flash and Shake
	var tween = create_tween()
	tween.set_parallel(true)
	# Flash red
	tween.tween_property(sprite, "modulate", Color.RED, 0.05)
	tween.chain().tween_property(sprite, "modulate", Color(0.1, 0.1, 0.1, 1), 0.1)
	
	# Shake effect
	var original_pos = sprite.position
	tween.tween_property(sprite, "position", original_pos + Vector3(randf_range(-0.1, 0.1), 0.1, 0), 0.05)
	tween.chain().tween_property(sprite, "position", original_pos, 0.05)
	
	# Spawn particles
	if hit_effect_scene:
		var effect = hit_effect_scene.instantiate()
		get_tree().root.add_child(effect)
		effect.global_position = global_position + Vector3(0, 0.5, 0)
	
	if current_health <= 0:
		die()

func reach_base():
	# Emit signal or call a global manager to reduce base health
	print("Enemy reached base!")
	GameEvents.base_damaged.emit(damage_to_base)
	queue_free()

func die():
	# Reward gold to player
	GameEvents.gold_earned.emit(gold_reward)
	queue_free()
