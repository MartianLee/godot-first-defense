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

@export_group("Model")
@export var model_y_offset: float = 0.5  # 원점이 모델 중앙일 때 위로 올리는 값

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

var meshes: Array[MeshInstance3D] = []
var _natural_colors: Array[Color] = []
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
	# Hide the GLB placeholder until the procedural mesh is built next frame
	if is_instance_valid(model):
		model.hide()
	call_deferred("_setup_model")

func _setup_model() -> void:
	if not is_instance_valid(model):
		return
	model.position.y = model_y_offset
	# Remove GLB content and replace with procedural mesh for this variant
	for child in model.get_children():
		child.free()
	var mesh_root := EnemyMeshBuilder.build(variant)
	model.add_child(mesh_root)
	model.show()
	# Discover all MeshInstance3D nodes and store their original colors
	meshes.clear()
	_find_meshes(model)
	_store_natural_colors()

func _find_meshes(node: Node):
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_find_meshes(child)

func _store_natural_colors() -> void:
	_natural_colors.clear()
	for mesh in meshes:
		var mat := mesh.material_override as StandardMaterial3D
		_natural_colors.append(mat.albedo_color if mat else Color.WHITE)

func _restore_natural_colors() -> void:
	for i: int in meshes.size():
		if i < _natural_colors.size():
			var mat := meshes[i].material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = _natural_colors[i]

func apply_slow(factor: float, duration: float):
	slow_timer = duration
	speed = base_speed * factor
	_set_model_tint(Color(0.5, 0.7, 1.0)) # Ice blue

func apply_poison(dps: float, duration: float):
	# Refreshing must not reset the tick accumulator, or fast attackers would
	# keep postponing the next tick forever.
	poison_dps = maxf(poison_dps, dps)
	poison_timer = maxf(poison_timer, duration)

func _set_model_tint(color: Color):
	for mesh in meshes:
		# Procedural meshes (EnemyMeshBuilder) use material_override
		if mesh.material_override is StandardMaterial3D:
			(mesh.material_override as StandardMaterial3D).albedo_color = color
			continue
		# GLB meshes use per-surface overrides
		for i in range(mesh.get_surface_override_material_count()):
			var mat = mesh.get_surface_override_material(i)
			if not mat:
				if mesh.mesh and mesh.mesh.surface_get_material(i):
					mat = mesh.mesh.surface_get_material(i).duplicate()
					mesh.set_surface_override_material(i, mat)
			if mat is StandardMaterial3D:
				mat.albedo_color = color

func _process(delta):
	# Handle slow decay
	if slow_timer > 0:
		slow_timer -= delta
		if slow_timer <= 0:
			speed = base_speed
			_restore_natural_colors()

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
	
	# Rotation is now handled automatically by PathFollow3D in .tscn
	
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
	_set_model_tint(Color.RED)
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(self):
			if slow_timer > 0:
				_set_model_tint(Color(0.5, 0.7, 1.0))
			else:
				_restore_natural_colors()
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
