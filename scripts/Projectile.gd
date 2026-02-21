extends Node3D
class_name Projectile

@export var speed: float = 15.0
@export var damage: float = 10.0

var target: Node3D = null

func setup(p_target: Node3D, p_damage: float):
	target = p_target
	damage = p_damage

func _process(delta):
	if not is_instance_valid(target):
		queue_free()
		return
	
	var target_pos = target.global_position + Vector3(0, 0.5, 0)
	var direction = (target_pos - global_position).normalized()
	global_position += direction * speed * delta
	
	if global_position.distance_to(target_pos) < 0.5:
		impact()

func impact():
	var enemy_script_node = target
	if is_instance_valid(target) and not target.has_method("take_damage") and target.get_parent().has_method("take_damage"):
		enemy_script_node = target.get_parent()

	if is_instance_valid(enemy_script_node) and enemy_script_node.has_method("take_damage"):
		enemy_script_node.take_damage(damage)
		if has_meta("apply_slow") and enemy_script_node.has_method("apply_slow"):
			enemy_script_node.apply_slow(0.5, 2.0)
	# Add impact particles here
	queue_free()
