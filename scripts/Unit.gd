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
@export var attack_speed: float = 1.0 # Attacks per second

@export_group("Stars")
@export_range(1, 3) var stars: int = 1

@export_group("Combat")
@export var projectile_scene: PackedScene

# --- Internal Variables ---
var current_health: float
var attack_timer: float = 0.0
var target: Node3D = null
var is_dragging: bool = false

# --- Nodes ---
@onready var sprite: Sprite3D = $Sprite3D
@onready var detection_area: Area3D = $DetectionArea

func _ready():
	current_health = max_health
	apply_class_stats()
	setup_unit()

func apply_class_stats():
	# Configure unit based on its class
	match class_type:
		ClassType.WARRIOR:
			unit_name = "Bear Warrior"
			attack_range = 2.0
			attack_damage = 20.0
			attack_speed = 1.2
			sprite.modulate = Color(0.8, 0.5, 0.2) # Brownish
		ClassType.ARCHER:
			unit_name = "Rabbit Archer"
			attack_range = 8.0
			attack_damage = 12.0
			attack_speed = 1.8
			sprite.modulate = Color(0.2, 0.8, 0.2) # Greenish
		ClassType.MAGE:
			unit_name = "Cat Mage"
			attack_range = 6.0
			attack_damage = 30.0
			attack_speed = 0.6
			sprite.modulate = Color(0.6, 0.2, 0.9) # Purplish
		ClassType.GUNNER:
			unit_name = "Fox Gunner"
			attack_range = 10.0
			attack_damage = 15.0
			attack_speed = 2.5
			sprite.modulate = Color(0.9, 0.3, 0.1) # Orangish

func setup_unit():
	# Update scale and stats based on stars
	var multiplier = 1.0 + (stars - 1) * 0.5 # 1.0, 1.5, 2.0
	scale = Vector3(multiplier, multiplier, multiplier)
	
	# Scale stats
	max_health = max_health * multiplier
	current_health = max_health
	attack_damage = attack_damage * multiplier

func upgrade_star():
	if stars < 3:
		stars += 1
		setup_unit()
		apply_class_stats() # Re-apply colors/stats
		
		# Visual feedback for upgrade
		var tween = create_tween()
		tween.tween_property(self, "scale", scale * 1.5, 0.1)
		tween.tween_property(self, "scale", scale, 0.1)
		print(unit_name, " upgraded to ", stars, " stars!")

func _physics_process(delta):
	if is_dragging: return # Pause AI while being moved
	
	if attack_timer > 0:
		attack_timer -= delta
	
	if target == null or not is_instance_valid(target):
		find_target()
	elif global_position.distance_to(target.global_position) <= attack_range:
		if attack_timer <= 0:
			perform_attack()
	else:
		target = null # Lose target if too far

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
	
	# The script 'Enemy.gd' is on the parent (PathFollow3D), 
	# while 'target' is the CharacterBody3D.
	var enemy_script_node = target
	if not target.has_method("take_damage") and target.get_parent().has_method("take_damage"):
		enemy_script_node = target.get_parent()

	match class_type:
		ClassType.WARRIOR:
			if enemy_script_node.has_method("take_damage"):
				enemy_script_node.take_damage(attack_damage)
		
		ClassType.ARCHER, ClassType.MAGE, ClassType.GUNNER:
			if projectile_scene:
				var proj = projectile_scene.instantiate()
				get_tree().root.add_child(proj)
				proj.global_position = global_position + Vector3(0, 0.5, 0)
				proj.setup(enemy_script_node, attack_damage)
	
	attack_timer = 1.0 / attack_speed

func take_damage(amount: float):
	current_health -= amount
	if current_health <= 0:
		die()

func die():
	queue_free()
