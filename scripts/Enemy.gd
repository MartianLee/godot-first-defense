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
var slow_timer: float = 0.0
var base_speed: float = 4.0

# --- Nodes ---
@onready var sprite: Sprite3D = $CharacterBody3D/Sprite3D
@onready var health_bar_sprite: Sprite3D = $CharacterBody3D/HealthBarSprite
@onready var progress_bar: ProgressBar = $CharacterBody3D/HealthBarViewport/ProgressBar

var health_hide_timer: SceneTreeTimer = null

func _ready():
	current_health = max_health
	base_speed = speed
	add_to_group("Enemy")
	health_bar_sprite.hide()

func apply_slow(factor: float, duration: float):
	slow_timer = duration
	speed = base_speed * factor
	sprite.modulate = Color(0.5, 0.7, 1.0) # Ice blue

func _process(delta):
	# Handle slow decay
	if slow_timer > 0:
		slow_timer -= delta
		if slow_timer <= 0:
			speed = base_speed
			sprite.modulate = Color(0.1, 0.1, 0.1, 1) # Normal
			
	# Move along the path
	progress += speed * delta
	
	# Check if reached the end of the path
	if progress_ratio >= 1.0:
		reach_base()

func take_damage(amount: float):
	current_health -= amount
	
	# Update Health Bar
	progress_bar.value = (current_health / max_health) * 100.0
	health_bar_sprite.show()
	
	# Reset hide timer
	_start_health_hide_timer()
	
	# Visual feedback: Flash and Shake
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate", Color.RED, 0.05)
	tween.chain().tween_property(sprite, "modulate", Color(0.1, 0.1, 0.1, 1), 0.1)
	
	var original_pos = sprite.position
	tween.tween_property(sprite, "position", original_pos + Vector3(randf_range(-0.1, 0.1), 0.1, 0), 0.05)
	tween.chain().tween_property(sprite, "position", original_pos, 0.05)
	
	if hit_effect_scene:
		var effect = hit_effect_scene.instantiate()
		get_tree().root.add_child(effect)
		effect.global_position = global_position + Vector3(0, 0.5, 0)
	
	if current_health <= 0:
		die()

func _start_health_hide_timer():
	# Use a simple counter or a tween to hide
	var timer_id = "health_hide_" + str(get_instance_id())
	if has_meta(timer_id):
		var old_tween = get_meta(timer_id) as Tween
		if old_tween: old_tween.kill()
	
	var hide_tween = create_tween()
	set_meta(timer_id, hide_tween)
	hide_tween.tween_interval(3.0) # Show for 3 seconds
	hide_tween.tween_callback(func(): health_bar_sprite.hide())

func reach_base():
	# Emit signal or call a global manager to reduce base health
	print("Enemy reached base!")
	GameEvents.base_damaged.emit(damage_to_base)
	queue_free()

func die():
	# Reward gold to player
	GameEvents.gold_earned.emit(gold_reward)
	queue_free()
