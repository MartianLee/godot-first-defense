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

# --- Nodes ---
@onready var sprite: Sprite3D = $Sprite3D
@onready var selection_sprite: Sprite3D = $SelectionSprite
@onready var detection_area: Area3D = $DetectionArea

func _ready():
	current_health = max_health
	setup_unit()
	apply_skill_tree_buffs()
	add_to_group("Unit")

	GameEvents.synergy_updated.connect(_on_synergy_updated)

func set_selected(is_selected: bool):
	selection_sprite.visible = is_selected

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
		if attack_timer <= 0:
			perform_attack()
	else:
		target = null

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
