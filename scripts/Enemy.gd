extends PathFollow3D
class_name Enemy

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

# --- Nodes ---
@onready var model: Node3D = $CharacterBody3D/Model
@onready var health_bar_sprite: Sprite3D = $CharacterBody3D/HealthBarSprite
@onready var progress_bar: ProgressBar = $CharacterBody3D/HealthBarViewport/ProgressBar

var anim_player: AnimationPlayer = null
var meshes: Array[MeshInstance3D] = []
var health_hide_timer: SceneTreeTimer = null

# --- Poison State ---
var poison_timer: float = 0.0
var poison_dps: float = 0.0
var poison_tick_acc: float = 0.0

var is_dead: bool = false

func _ready():
	current_health = max_health
	base_speed = speed
	add_to_group("Enemy")
	health_bar_sprite.hide()

	# Find animation player and meshes in the model
	if not is_instance_valid(model):
		return
	model.position.y = model_y_offset
	anim_player = model.find_child("AnimationPlayer", true, false)
	_find_meshes(model)
	_fix_material_transparency()

	# Play run/walk animation if available
	if anim_player:
		var anim_name = ""
		if anim_player.has_animation("run"):
			anim_name = "run"
		elif anim_player.has_animation("walk"):
			anim_name = "walk"
		elif anim_player.get_animation_list().size() > 0:
			anim_name = anim_player.get_animation_list()[0]

		if anim_name != "":
			var anim = anim_player.get_animation(anim_name)
			anim.loop_mode = Animation.LOOP_LINEAR # Force looping
			anim_player.play(anim_name)

func _find_meshes(node: Node):
	if node is MeshInstance3D:
		meshes.append(node)
	for child in node.get_children():
		_find_meshes(child)

func _fix_material_transparency():
	for mesh in meshes:
		if not mesh.mesh:
			continue
		for i in range(mesh.mesh.get_surface_count()):
			var mat: Material = mesh.get_surface_override_material(i)
			if not mat:
				mat = mesh.mesh.surface_get_material(i)
			if not mat:
				continue
			mat = mat.duplicate()
			mesh.set_surface_override_material(i, mat)
			if mat is StandardMaterial3D:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				var c: Color = mat.albedo_color
				c.a = 1.0
				mat.albedo_color = c

func apply_slow(factor: float, duration: float):
	slow_timer = duration
	speed = base_speed * factor
	_set_model_tint(Color(0.5, 0.7, 1.0)) # Ice blue

func apply_poison(dps: float, duration: float):
	poison_timer = duration
	poison_dps = dps
	poison_tick_acc = 0.0

func _set_model_tint(color: Color):
	for mesh in meshes:
		for i in range(mesh.get_surface_override_material_count()):
			var mat = mesh.get_surface_override_material(i)
			if not mat:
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
			_set_model_tint(Color.WHITE) # Normal

	# Handle poison tick
	if poison_timer > 0:
		poison_timer -= delta
		poison_tick_acc += delta
		if poison_tick_acc >= 1.0:
			poison_tick_acc -= 1.0
			take_damage(poison_dps)
		if poison_timer <= 0:
			poison_dps = 0.0

	# Move along the path
	progress += speed * delta
	
	# Rotation is now handled automatically by PathFollow3D in .tscn
	
	# Check if reached the end of the path
	if progress_ratio >= 1.0:
		reach_base()

func take_damage(amount: float):
	if is_dead:
		return
	current_health -= amount
	
	# Update Health Bar
	progress_bar.value = (current_health / max_health) * 100.0
	health_bar_sprite.show()
	
	# Reset hide timer
	_start_health_hide_timer()
	
	# Visual feedback: Flash
	_set_model_tint(Color.RED)
	get_tree().create_timer(0.1).timeout.connect(func(): 
		if is_instance_valid(self):
			_set_model_tint(Color(0.5, 0.7, 1.0) if slow_timer > 0 else Color.WHITE)
	)
	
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
	is_dead = true
	GameEvents.base_damaged.emit(damage_to_base)
	queue_free()

func die():
	is_dead = true
	_spawn_gold_popup()
	GameEvents.gold_earned.emit(gold_reward)
	GameEvents.enemy_defeated.emit()
	queue_free()

func _spawn_gold_popup() -> void:
	var label := Label3D.new()
	label.text = "+%d" % gold_reward
	label.modulate = Color(1.0, 0.88, 0.2)
	label.font_size = 52
	label.outline_size = 6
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
