extends CharacterBody3D
class_name Unit

# --- Enums ---
enum ClassType { WARRIOR, ARCHER, MAGE, GUNNER }
enum ElementType { FIRE, ICE, ELECTRIC, EARTH }

# --- Exported Variables ---
@export_group("Base Stats")
@export var unit_name: String = "Animal Warrior"
@export var class_type: ClassType = ClassType.WARRIOR
@export var element_type: ElementType = ElementType.EARTH
@export var max_health: float = 100.0
@export var attack_damage: float = 10.0
@export var attack_range: float = 5.0
@export var attack_speed: float = 1.0

@export_group("Stars")
@export_range(1, 3) var stars: int = 1

@export_group("Combat")
@export var projectile_scene: PackedScene

# --- Internal Variables ---
var current_health: float
var attack_timer: float = 0.0
var target: Node3D = null
var is_dragging: bool = false

# --- Attack counters (for T2 skill effects) ---
var attack_count: int = 0          # mage_elemental_burst: every 10th attack hits 2x
var gunner_shot_count: int = 0     # gunner_barrage: every 5th shot fires AoE

# --- Buffs (Synergy) ---
var damage_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var has_ice_slow: bool = false
var had_earth_synergy: bool = false

# --- 클래스별 3D 모델 경로 (모델 준비된 클래스만 등록) ---
const CLASS_MODELS: Dictionary = {
	ClassType.GUNNER: "res://assets/models/unit-gunner1.glb",
	# ClassType.WARRIOR: "res://assets/models/unit-warrior1.glb",
	# ClassType.ARCHER:  "res://assets/models/unit-archer1.glb",
	# ClassType.MAGE:    "res://assets/models/unit-mage1.glb",
}

@export_group("Model")
@export var model_y_offset: float = 0.5  # 원점이 모델 중앙일 때 위로 올리는 값
@export var outline_scale: float = 1.06  # 아웃라인 두께 (1.0 기준)
@export var outline_color: Color = Color(1.0, 0.88, 0.0)  # 노란색

# --- Nodes ---
@onready var sprite: Sprite3D = $Sprite3D
@onready var selection_sprite: Sprite3D = $SelectionSprite
@onready var detection_area: Area3D = $DetectionArea

var _model_node: Node = null
var _outline_nodes: Array[MeshInstance3D] = []

func _ready():
	current_health = max_health
	setup_unit()
	apply_skill_tree_buffs()
	add_to_group("Unit")
	_load_3d_model()

	GameEvents.synergy_updated.connect(_on_synergy_updated)

func _load_3d_model() -> void:
	if not CLASS_MODELS.has(class_type):
		return
	var path: String = CLASS_MODELS[class_type]
	if not ResourceLoader.exists(path):
		return
	var model_instance := (load(path) as PackedScene).instantiate()
	_model_node = model_instance
	add_child(model_instance)
	model_instance.position.y = model_y_offset
	sprite.hide()
	_fix_model_transparency(model_instance)

func _fix_model_transparency(root: Node) -> void:
	var found: Array[MeshInstance3D] = []
	_collect_meshes(root, found)
	for mesh in found:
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

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func set_selected(is_selected: bool):
	if _model_node:
		_set_outline(is_selected)
	else:
		selection_sprite.visible = is_selected

func _set_outline(show: bool) -> void:
	# 기존 아웃라인 제거
	for node in _outline_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_outline_nodes.clear()

	if not show or not _model_node:
		return

	# 아웃라인용 재질 (앞면 컬링 → 뒷면만 노란색으로 렌더)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = outline_color
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED

	var found: Array[MeshInstance3D] = []
	_collect_meshes(_model_node, found)
	for mesh in found:
		var outline := MeshInstance3D.new()
		outline.mesh = mesh.mesh
		outline.scale = Vector3.ONE * outline_scale
		outline.material_override = mat
		mesh.add_child(outline)
		_outline_nodes.append(outline)

func sell():
	var base_costs = [15, 20, 30, 25]
	var unit_cost = base_costs[class_type]
	var total_value = unit_cost * pow(3, stars - 1)
	var refund = int(total_value * 0.7)
	GameEvents.gold_earned.emit(refund)
	die()

func apply_class_stats():
	match class_type:
		ClassType.WARRIOR:
			unit_name = "Bear Warrior"
			attack_range = 2.0
			attack_damage = 20.0
			attack_speed = 1.2
			sprite.modulate = Color(0.8, 0.5, 0.2)
		ClassType.ARCHER:
			unit_name = "Rabbit Archer"
			attack_range = 8.0
			attack_damage = 12.0
			attack_speed = 1.8
			sprite.modulate = Color(0.2, 0.8, 0.2)
		ClassType.MAGE:
			unit_name = "Cat Mage"
			attack_range = 6.0
			attack_damage = 30.0
			attack_speed = 0.6
			sprite.modulate = Color(0.6, 0.2, 0.9)
		ClassType.GUNNER:
			unit_name = "Fox Gunner"
			attack_range = 10.0
			attack_damage = 15.0
			attack_speed = 2.5
			sprite.modulate = Color(0.9, 0.3, 0.1)

func setup_unit():
	var multiplier = 1.0 + (stars - 1) * 0.5
	scale = Vector3(multiplier, multiplier, multiplier)
	max_health = 100.0 * multiplier
	current_health = max_health
	apply_class_stats()
	attack_damage = attack_damage * multiplier

# Apply permanent SkillTree buffs on top of the base+star stats.
func apply_skill_tree_buffs():
	attack_damage *= SkillTree.get_damage_multiplier(class_type)
	var hp_mult := SkillTree.get_hp_multiplier(class_type)
	max_health *= hp_mult
	current_health = max_health
	attack_speed *= SkillTree.get_attack_speed_multiplier(class_type)
	attack_range *= SkillTree.get_range_multiplier(class_type)

func _on_synergy_updated(synergies: Dictionary):
	var thresh := SkillTree.get_synergy_threshold()
	damage_multiplier = 1.3 if synergies[ElementType.FIRE]["count"] >= thresh else 1.0
	speed_multiplier  = 1.3 if synergies[ElementType.ELECTRIC]["count"] >= thresh else 1.0
	has_ice_slow      = synergies[ElementType.ICE]["count"] >= thresh

	var earth_active: bool = synergies[ElementType.EARTH]["count"] >= thresh
	if earth_active and not had_earth_synergy:
		var new_max = 100.0 * (1.0 + (stars - 1) * 0.5) * SkillTree.get_hp_multiplier(class_type) * 1.3
		max_health = new_max
		current_health = min(current_health + 20, max_health)
	elif not earth_active and had_earth_synergy:
		var base_max = 100.0 * (1.0 + (stars - 1) * 0.5) * SkillTree.get_hp_multiplier(class_type)
		max_health = base_max
		current_health = min(current_health, max_health)
	had_earth_synergy = earth_active

func upgrade_star():
	if stars < 3:
		stars += 1
		setup_unit()
		apply_skill_tree_buffs()
		var tween = create_tween()
		tween.tween_property(self, "scale", scale * 1.5, 0.1)
		tween.tween_property(self, "scale", scale, 0.1)

func _physics_process(delta):
	if is_dragging:
		return

	if attack_timer > 0:
		attack_timer -= delta

	if target == null or not is_instance_valid(target):
		find_target()
	elif global_position.distance_to(target.global_position) <= attack_range:
		_face_target(delta)
		if attack_timer <= 0:
			perform_attack()
	else:
		target = null

func _face_target(delta: float) -> void:
	var dir := target.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		return
	# atan2(dir.x, dir.z) → +Z축이 타겟을 향하는 각도
	# 모델 전면이 -Z라면 아래 angle에 PI를 더할 것
	var target_angle := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_angle, delta * 10.0)

func find_target():
	var overlapping_bodies = detection_area.get_overlapping_bodies()
	var closest_dist = 1000.0
	var new_target = null
	for body in overlapping_bodies:
		if body.is_in_group("Enemy"):
			var dist = global_position.distance_to(body.global_position)
			if dist < closest_dist:
				closest_dist = dist
				new_target = body
	target = new_target

func perform_attack():
	if not is_instance_valid(target):
		return

	var enemy_node = target
	if not target.has_method("take_damage") and target.get_parent().has_method("take_damage"):
		enemy_node = target.get_parent()

	var final_damage := attack_damage * damage_multiplier
	attack_count += 1

	match class_type:
		ClassType.WARRIOR:
			if enemy_node.has_method("take_damage"):
				enemy_node.take_damage(final_damage)
				if has_ice_slow and enemy_node.has_method("apply_slow"):
					enemy_node.apply_slow(0.5, 2.0)
			# T2: 광역 강타
			if SkillTree.is_unlocked("warrior_aoe_strike"):
				_perform_aoe_strike(enemy_node, final_damage * 0.5)

		ClassType.ARCHER, ClassType.MAGE, ClassType.GUNNER:
			if projectile_scene:
				# T2: 원소 폭발 (mage burst every 10th attack)
				var burst := 1.0
				if class_type == ClassType.MAGE and SkillTree.is_unlocked("mage_elemental_burst"):
					if attack_count % 10 == 0:
						burst = 2.0

				# T2: 총잡이 치명타
				if class_type == ClassType.GUNNER and SkillTree.is_unlocked("gunner_critical"):
					if randf() < 0.15:
						burst *= 2.0

				var proj = projectile_scene.instantiate()
				get_tree().root.add_child(proj)
				proj.global_position = global_position + Vector3(0, 0.5, 0)
				proj.setup(enemy_node, final_damage * burst)

				# Pierce
				var pierce := SkillTree.get_pierce_count(class_type)
				if pierce > 0:
					proj.pierce_count = pierce

				# Slow flag
				if has_ice_slow:
					proj.set_meta("apply_slow", true)

				# T2: 독화살 (archer)
				if class_type == ClassType.ARCHER and SkillTree.is_unlocked("archer_poison_arrow"):
					if randf() < 0.20:
						proj.set_meta("apply_poison", true)
						proj.set_meta("poison_damage", final_damage * 0.3)

				# T2: 포격 지원 (gunner barrage)
				if class_type == ClassType.GUNNER and SkillTree.is_unlocked("gunner_barrage"):
					gunner_shot_count += 1
					if gunner_shot_count % 5 == 0:
						_perform_barrage()

	attack_timer = 1.0 / (attack_speed * speed_multiplier)

# Warrior AoE: hits one nearby enemy (not the main target) for reduced damage.
func _perform_aoe_strike(main_target: Node3D, aoe_damage: float) -> void:
	var bodies := detection_area.get_overlapping_bodies()
	for body in bodies:
		if not body.is_in_group("Enemy"):
			continue
		var body_node := body if body.has_method("take_damage") else body.get_parent()
		if body_node == main_target:
			continue
		if body_node.has_method("take_damage"):
			body_node.take_damage(aoe_damage)
			return  # Only one additional target

# Gunner barrage: AoE hit on all enemies inside detection range.
func _perform_barrage() -> void:
	var bodies := detection_area.get_overlapping_bodies()
	for body in bodies:
		if not body.is_in_group("Enemy"):
			continue
		var body_node := body if body.has_method("take_damage") else body.get_parent()
		if body_node.has_method("take_damage"):
			body_node.take_damage(attack_damage * 0.5 * damage_multiplier)

func take_damage(amount: float):
	current_health -= amount
	if current_health <= 0:
		die()

func die():
	queue_free()
	get_tree().process_frame.connect(func(): UnitManager.update_synergies(), CONNECT_ONE_SHOT)
