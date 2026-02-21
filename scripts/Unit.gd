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

# --- Buffs (Synergy) ---
var damage_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var has_ice_slow: bool = false

# --- Nodes ---
@onready var sprite: Sprite3D = $Sprite3D
@onready var selection_sprite: Sprite3D = $SelectionSprite
@onready var detection_area: Area3D = $DetectionArea

func _ready():
	current_health = max_health
	apply_class_stats()
	setup_unit()
	
	GameEvents.synergy_updated.connect(_on_synergy_updated)

func set_selected(is_selected: bool):
	selection_sprite.visible = is_selected

func sell():
	# Calculate refund (e.g., 70% of cost)
	var base_costs = [15, 20, 30, 25]
	var unit_cost = base_costs[class_type]
	# Account for stars (each star-up takes 3 units)
	var total_value = unit_cost * pow(3, stars - 1)
	var refund = int(total_value * 0.7)
	
	GameEvents.gold_earned.emit(refund)
	die()

func apply_class_stats():
	# Configure unit based on its class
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
	# Base damage depends on class but scales with stars
	apply_class_stats() 
	attack_damage = attack_damage * multiplier

func _on_synergy_updated(synergies: Dictionary):
	# Fire: 2+ units -> +30% Attack Damage
	damage_multiplier = 1.3 if synergies[ElementType.FIRE]["count"] >= 2 else 1.0
	
	# Electric: 2+ units -> +30% Attack Speed
	speed_multiplier = 1.3 if synergies[ElementType.ELECTRIC]["count"] >= 2 else 1.0
	
	# Ice: 2+ units -> Slow enemies
	has_ice_slow = true if synergies[ElementType.ICE]["count"] >= 2 else false
	
	# Earth: 2+ units -> +30% Health
	if synergies[ElementType.EARTH]["count"] >= 2:
		var new_max = 100.0 * (1.0 + (stars - 1) * 0.5) * 1.3
		if max_health < new_max:
			max_health = new_max
			current_health = min(current_health + 20, max_health)

func upgrade_star():
	if stars < 3:
		stars += 1
		setup_unit()
		# Visual feedback for upgrade
		var tween = create_tween()
		tween.tween_property(self, "scale", scale * 1.5, 0.1)
		tween.tween_property(self, "scale", scale, 0.1)

func _physics_process(delta):
	if is_dragging: return 
	
	if attack_timer > 0:
		attack_timer -= delta * speed_multiplier
	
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
	if not is_instance_valid(target): return
	
	var enemy_script_node = target
	if not target.has_method("take_damage") and target.get_parent().has_method("take_damage"):
		enemy_script_node = target.get_parent()

	var final_damage = attack_damage * damage_multiplier

	match class_type:
		ClassType.WARRIOR:
			if enemy_script_node.has_method("take_damage"):
				enemy_script_node.take_damage(final_damage)
				if has_ice_slow and enemy_script_node.has_method("apply_slow"):
					enemy_script_node.apply_slow(0.5, 2.0)
		
		ClassType.ARCHER, ClassType.MAGE, ClassType.GUNNER:
			if projectile_scene:
				var proj = projectile_scene.instantiate()
				get_tree().root.add_child(proj)
				proj.global_position = global_position + Vector3(0, 0.5, 0)
				proj.setup(enemy_script_node, final_damage)
				if has_ice_slow:
					proj.set_meta("apply_slow", true)
	
	attack_timer = 1.0 / (attack_speed * speed_multiplier)

func take_damage(amount: float):
	current_health -= amount
	if current_health <= 0:
		die()

func die():
	# Tell UnitManager to update synergies as one unit is gone
	queue_free()
	# Update synergies in the next frame
	get_tree().process_frame.connect(func(): UnitManager.update_synergies(), CONNECT_ONE_SHOT)
