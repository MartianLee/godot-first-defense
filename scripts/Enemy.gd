extends PathFollow3D
class_name Enemy

enum EnemyVariant { NORMAL, RUNNER, ARMORED, HEALER, SPLITTER, BOSS }

# --- Exported Variables ---
@export_group("Base Stats")
@export var enemy_name: String = "Dark Soldier"
@export var speed: float = 3.8
@export var max_health: float = 50.0
@export var damage_to_base: int = 1
@export var gold_reward: int = 5
@export var hit_effect_scene: PackedScene

# --- Internal Variables ---
var current_health: float
var slow_timer: float = 0.0
var base_speed: float = 4.0

# --- Variant ---
var variant: int = EnemyVariant.NORMAL
var damage_resistance: float = 1.0   # 1.0 = full damage, 0.5 = 50% damage taken

# --- Healer State ---
const HEAL_RADIUS: float = 3.5
const HEAL_PCT_PER_SEC: float = 0.04
var heal_tick_acc: float = 0.0

# --- Nodes ---
@onready var model: Node3D = $CharacterBody3D/Model
@onready var health_bar_sprite: Sprite3D = $CharacterBody3D/HealthBarSprite
@onready var progress_bar: ProgressBar = $CharacterBody3D/HealthBarViewport/ProgressBar

# --- Model ---
const LEAN: float = deg_to_rad(-26.0)     # tilts the face from under the cap up to the camera
const MAX_TURN: float = deg_to_rad(70.0)  # never turns its back to the camera
const MODEL_SCALE: float = 1.25
const SLOW_TINT := Color(0.5, 0.7, 1.0)
const HIT_TINT := Color(1.0, 0.35, 0.3)
var _materials: Array[StandardMaterial3D] = []   # this enemy's own copies, for tinting
var _yaw: float = 0.0
var _walk: float = randf() * TAU
var health_hide_timer: SceneTreeTimer = null

# --- Poison State ---
var poison_timer: float = 0.0
var poison_dps: float = 0.0
var poison_tick_acc: float = 0.0

var is_dead: bool = false

func _ready():
	current_health = max_health
	base_speed = speed
	# Only the CharacterBody3D child is in the "Enemy" group (set in Enemy.tscn).
	# Adding this root as well made every area attack hit twice.
	health_bar_sprite.hide()
	_setup_model.call_deferred() # the variant is set right after the enemy is added

func _setup_model() -> void:
	if not is_inside_tree():
		return # already gone, e.g. killed in the frame it appeared
	var root := EnemyMeshBuilder.build(variant)
	model.add_child(root)
	var body := root.get_child(0) as MeshInstance3D
	for i in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
		body.set_surface_override_material(i, material)
		_materials.append(material)
	health_bar_sprite.position.y = body.mesh.get_aabb().size.y * MODEL_SCALE + 0.2
	_yaw = _travel_yaw()
	_animate(0.0)

## Direction of travel, limited so that the face stays visible.
func _travel_yaw() -> float:
	var forward := -global_basis.z
	return clampf(atan2(forward.x, forward.z), -MAX_TURN, MAX_TURN)

## Waddle along the path.
func _animate(delta: float) -> void:
	_walk += delta * speed * 2.6
	_yaw = lerp_angle(_yaw, _travel_yaw(), minf(1.0, delta * 8.0))
	model.global_basis = Basis(Vector3.RIGHT, LEAN) * Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, sin(_walk) * 0.1) * Basis.from_scale(Vector3.ONE * MODEL_SCALE)
	model.position.y = absf(sin(_walk)) * 0.07

func apply_slow(factor: float, duration: float):
	slow_timer = duration
	speed = base_speed * factor
	_set_tint(SLOW_TINT)

func apply_poison(dps: float, duration: float):
	# Refreshing must not reset the tick accumulator, or fast attackers would
	# keep postponing the next tick forever.
	poison_dps = maxf(poison_dps, dps)
	poison_timer = maxf(poison_timer, duration)

func _set_tint(color: Color) -> void:
	for material in _materials:
		material.albedo_color = color

func _process(delta):
	# Handle slow decay
	if slow_timer > 0:
		slow_timer -= delta
		if slow_timer <= 0:
			speed = base_speed
			_set_tint(Color.WHITE)

	# Handle poison tick
	if poison_timer > 0:
		poison_timer -= delta
		poison_tick_acc += delta
		if poison_tick_acc >= 1.0:
			poison_tick_acc -= 1.0
			take_damage(poison_dps)
			if is_dead:
				return
		if poison_timer <= 0:
			poison_dps = 0.0
			poison_tick_acc = 0.0

	# Healer: periodically heal nearby enemies
	if variant == EnemyVariant.HEALER and not is_dead:
		heal_tick_acc += delta
		if heal_tick_acc >= 1.0:
			heal_tick_acc -= 1.0
			_heal_nearby_enemies()

	# Move along the path
	progress += speed * delta
	
	_animate(delta)

	# Check if reached the end of the path
	if progress_ratio >= 1.0:
		reach_base()

func take_damage(amount: float):
	if is_dead:
		return
	current_health -= amount * damage_resistance
	
	# Update Health Bar
	progress_bar.value = (current_health / max_health) * 100.0
	health_bar_sprite.show()
	
	# Reset hide timer
	_start_health_hide_timer()
	
	# Visual feedback: Flash
	_set_tint(HIT_TINT)
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(self):
			_set_tint(SLOW_TINT if slow_timer > 0 else Color.WHITE)
	)
	
	if hit_effect_scene:
		var effect = hit_effect_scene.instantiate()
		# Position first: the particles start emitting as soon as they enter the tree.
		effect.position = global_position + Vector3(0, 0.5, 0)
		get_tree().root.add_child(effect)
	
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
	is_dead = true
	GameEvents.base_damaged.emit(damage_to_base)
	queue_free()

func die():
	is_dead = true
	if variant == EnemyVariant.SPLITTER:
		GameEvents.enemy_split.emit(get_parent() as Node3D, progress)
	_spawn_gold_popup()
	GameEvents.gold_earned.emit(gold_reward)
	GameEvents.enemy_defeated.emit()
	queue_free()

func _heal_nearby_enemies() -> void:
	for e: Node in get_tree().get_nodes_in_group("Enemy"):
		var enemy := e.get_parent() as Enemy
		if enemy == null or enemy == self or enemy.is_dead:
			continue
		if global_position.distance_to(enemy.global_position) <= HEAL_RADIUS:
			var heal_amount: float = enemy.max_health * HEAL_PCT_PER_SEC
			enemy.current_health = min(enemy.current_health + heal_amount, enemy.max_health)
			enemy.progress_bar.value = (enemy.current_health / enemy.max_health) * 100.0

func _spawn_gold_popup() -> void:
	var label := Label3D.new()
	label.text = "+%d" % gold_reward
	label.modulate = Color(1.0, 0.88, 0.2)
	label.font_size = 104
	label.outline_size = 12
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.render_priority = 1
	get_tree().root.add_child(label)
	label.global_position = global_position + Vector3(0, 1.2, 0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position",
		label.global_position + Vector3(0, 2.2, 0), 1.1)
	tween.tween_property(label, "modulate:a", 0.0, 1.1)
	tween.chain().tween_callback(label.queue_free)
