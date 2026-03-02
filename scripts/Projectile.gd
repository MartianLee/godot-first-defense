extends Node3D
class_name Projectile

@export var speed: float = 15.0
@export var damage: float = 10.0

var target: Node3D = null
var pierce_count: int = 0          # remaining pierces (0 = no pierce)
var hit_enemies: Array = []         # enemies already struck this flight

# Optional effect flags (set via set_meta before adding to tree)
# "apply_slow"   -> bool
# "apply_poison" -> bool
# "poison_damage"-> float

# ── Visuals ───────────────────────────────────────────────────────────────────
var _mesh_instance: MeshInstance3D = null
var _rot_speed: Vector3 = Vector3.ZERO

## shape: "sphere" | "disc" | "needle" | "box"
func configure_visuals(shape: String, color: Color, proj_scale: Vector3,
		proj_speed: float, rot_speed: Vector3 = Vector3.ZERO,
		emission_mult: float = 2.0) -> void:
	speed = proj_speed
	_rot_speed = rot_speed

	# Remove default Sprite3D from the scene
	for child in get_children():
		if child is Sprite3D:
			child.queue_free()

	var mesh: Mesh
	match shape:
		"disc":
			var m := CylinderMesh.new()
			m.top_radius = 0.5; m.bottom_radius = 0.5; m.height = 0.15
			mesh = m
		"needle":
			var m := CylinderMesh.new()
			m.top_radius = 0.10; m.bottom_radius = 0.38; m.height = 1.0
			mesh = m
		"box":
			var m := BoxMesh.new()
			m.size = Vector3(1.0, 1.3, 1.0)
			mesh = m
		_: # "sphere" (default)
			var m := SphereMesh.new()
			m.radius = 0.5; m.height = 1.0
			mesh = m

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission_mult
	mesh.surface_set_material(0, mat)

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = mesh
	_mesh_instance.scale = proj_scale
	if shape == "box":
		_mesh_instance.rotation_degrees.y = 45.0
	add_child(_mesh_instance)

func setup(p_target: Node3D, p_damage: float) -> void:
	target = p_target
	damage = p_damage

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return

	var target_pos := target.global_position + Vector3(0, 0.5, 0)
	var direction := (target_pos - global_position).normalized()
	global_position += direction * speed * delta

	# Mesh rotation animation
	if is_instance_valid(_mesh_instance) and _rot_speed != Vector3.ZERO:
		_mesh_instance.rotation += _rot_speed * delta

	if global_position.distance_to(target_pos) < 0.5:
		impact(target)

func impact(hit_target: Node3D) -> void:
	var enemy_node := hit_target
	if is_instance_valid(hit_target) and not hit_target.has_method("take_damage"):
		if hit_target.get_parent().has_method("take_damage"):
			enemy_node = hit_target.get_parent()

	if is_instance_valid(enemy_node) and enemy_node.has_method("take_damage"):
		if not hit_enemies.has(enemy_node):
			hit_enemies.append(enemy_node)
			enemy_node.take_damage(damage)

			if has_meta("apply_slow") and enemy_node.has_method("apply_slow"):
				var factor := get_meta("slow_factor", 0.5) as float
				var duration := get_meta("slow_duration", 2.0) as float
				enemy_node.apply_slow(factor, duration)

			if has_meta("apply_poison") and enemy_node.has_method("apply_poison"):
				var pdmg: float = get_meta("poison_damage", damage * 0.3)
				enemy_node.apply_poison(pdmg, 2.0)

	# Pierce: find a new target from the same area if pierces remain
	if pierce_count > 0:
		pierce_count -= 1
		var new_target := _find_next_target()
		if new_target:
			target = new_target
			return

	queue_free()

func _find_next_target() -> Node3D:
	# Search the scene tree for the closest enemy not yet hit
	var enemies := get_tree().get_nodes_in_group("Enemy")
	var best: Node3D = null
	var best_dist := 20.0
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var root := e if e.has_method("take_damage") else e.get_parent()
		if hit_enemies.has(root):
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	return best
