class_name UnitMeshBuilder
# Builds a primitive 3D placeholder mesh for each unit type.
# When a real GLB model is available, Unit.gd uses that instead.
# Unit types (int): 0=VINE_GOLEM, 1=TORTOISE_KNIGHT, 2=MOLE_SOLDIER,
#   3=ROCK_MONKEY, 4=POISON_FROG, 5=SEED_FAIRY, 6=LIGHTNING_SQUIRREL,
#   7=FLAME_WOODPECKER, 8=SONGBIRD, 9=SPORE_MOSS, 10=SHIELD_SPIDER, 11=BOMB_TOAD
#   12=THORN_HEDGEHOG, 13=DRUM_BEAVER, 14=THUNDER_MOTH

static func build(unit_type: int) -> Node3D:
	var root := Node3D.new()
	match unit_type:
		0: # VINE_GOLEM — tall green cylinder + round head
			_cylinder(root, Vector3(0, 0.42, 0), Vector3(0.55, 0.72, 0.55), Color(0.12, 0.58, 0.18))
			_sphere(root, Vector3(0, 1.02, 0), Vector3(0.5, 0.5, 0.5), Color(0.1, 0.52, 0.14))

		1: # TORTOISE_KNIGHT — wide flat shell + small head
			_cylinder(root, Vector3(0, 0.24, 0), Vector3(0.82, 0.36, 0.82), Color(0.22, 0.46, 0.18))
			_sphere(root, Vector3(0, 0.48, 0.28), Vector3(0.36, 0.34, 0.34), Color(0.32, 0.58, 0.24))

		2: # MOLE_SOLDIER — cylinder body + sphere head + cone snout
			_cylinder(root, Vector3(0, 0.38, 0), Vector3(0.48, 0.64, 0.48), Color(0.46, 0.34, 0.22))
			_sphere(root, Vector3(0, 0.88, 0), Vector3(0.42, 0.4, 0.42), Color(0.5, 0.38, 0.26))
			_cone(root, Vector3(0, 0.88, 0.36), Vector3(0.14, 0.28, 0.14), Color(0.68, 0.58, 0.46))

		3: # ROCK_MONKEY — round body + head + curled tail
			_sphere(root, Vector3(0, 0.44, 0), Vector3(0.52, 0.52, 0.52), Color(0.52, 0.42, 0.3))
			_sphere(root, Vector3(0, 0.9, 0), Vector3(0.38, 0.38, 0.38), Color(0.56, 0.46, 0.34))
			_cylinder(root, Vector3(0, 0.44, -0.5), Vector3(0.1, 0.5, 0.1), Color(0.48, 0.38, 0.26))

		4: # POISON_FROG — squat body + two bulging eyes
			_sphere(root, Vector3(0, 0.3, 0), Vector3(0.64, 0.44, 0.64), Color(0.16, 0.76, 0.2))
			_sphere(root, Vector3(-0.22, 0.58, 0.2), Vector3(0.2, 0.2, 0.2), Color(0.26, 0.88, 0.3))
			_sphere(root, Vector3(0.22, 0.58, 0.2), Vector3(0.2, 0.2, 0.2), Color(0.26, 0.88, 0.3))

		5: # SEED_FAIRY — small round body + two wing flaps
			_sphere(root, Vector3(0, 0.5, 0), Vector3(0.32, 0.38, 0.32), Color(0.78, 0.94, 0.56))
			_box(root, Vector3(-0.44, 0.52, 0), Vector3(0.34, 0.07, 0.14), Color(0.84, 1.0, 0.66))
			_box(root, Vector3(0.44, 0.52, 0), Vector3(0.34, 0.07, 0.14), Color(0.84, 1.0, 0.66))

		6: # LIGHTNING_SQUIRREL — cylinder body + head + two ear cones
			_cylinder(root, Vector3(0, 0.36, 0), Vector3(0.38, 0.48, 0.38), Color(1.0, 0.82, 0.06))
			_sphere(root, Vector3(0, 0.8, 0), Vector3(0.36, 0.36, 0.36), Color(1.0, 0.88, 0.1))
			_cone(root, Vector3(-0.16, 1.06, 0), Vector3(0.1, 0.24, 0.1), Color(1.0, 0.78, 0.06))
			_cone(root, Vector3(0.16, 1.06, 0), Vector3(0.1, 0.24, 0.1), Color(1.0, 0.78, 0.06))

		7: # FLAME_WOODPECKER — red sphere body + beak cylinder + head crest
			_sphere(root, Vector3(0, 0.46, 0), Vector3(0.42, 0.48, 0.42), Color(0.88, 0.16, 0.06))
			_cone(root, Vector3(0, 0.84, 0), Vector3(0.14, 0.28, 0.14), Color(1.0, 0.28, 0.06))
			_cylinder(root, Vector3(0, 0.46, 0.38), Vector3(0.09, 0.04, 0.28), Color(1.0, 0.66, 0.16))

		8: # SONGBIRD — blue sphere body + beak + wing flaps
			_sphere(root, Vector3(0, 0.44, 0), Vector3(0.38, 0.44, 0.38), Color(0.26, 0.6, 1.0))
			_cylinder(root, Vector3(0, 0.44, 0.3), Vector3(0.07, 0.04, 0.18), Color(1.0, 0.84, 0.26))
			_box(root, Vector3(-0.32, 0.46, 0), Vector3(0.22, 0.06, 0.28), Color(0.36, 0.7, 1.0))
			_box(root, Vector3(0.32, 0.46, 0), Vector3(0.22, 0.06, 0.28), Color(0.36, 0.7, 1.0))

		9: # SPORE_MOSS — stem + mushroom cap (flat disk) + cap sphere
			_cylinder(root, Vector3(0, 0.14, 0), Vector3(0.14, 0.3, 0.14), Color(0.46, 0.66, 0.26))
			_cylinder(root, Vector3(0, 0.4, 0), Vector3(0.7, 0.1, 0.7), Color(0.56, 0.26, 0.66))
			_sphere(root, Vector3(0, 0.46, 0), Vector3(0.3, 0.16, 0.3), Color(0.6, 0.3, 0.7))

		10: # SHIELD_SPIDER — round body + 4 leg cylinders
			_sphere(root, Vector3(0, 0.38, 0), Vector3(0.48, 0.38, 0.48), Color(0.36, 0.4, 0.62))
			for i in range(4):
				var a := i * PI * 0.5
				_cylinder(root, Vector3(cos(a) * 0.48, 0.26, sin(a) * 0.48),
					Vector3(0.07, 0.34, 0.07), Color(0.3, 0.36, 0.56))

		11: # BOMB_TOAD — large green sphere body + head + yellow eyes
			_sphere(root, Vector3(0, 0.5, 0), Vector3(0.7, 0.64, 0.7), Color(0.16, 0.4, 0.2))
			_sphere(root, Vector3(0, 0.9, 0.2), Vector3(0.44, 0.36, 0.36), Color(0.2, 0.46, 0.24))
			_sphere(root, Vector3(-0.18, 0.96, 0.34), Vector3(0.14, 0.14, 0.14), Color(0.9, 0.9, 0.16))
			_sphere(root, Vector3(0.18, 0.96, 0.34), Vector3(0.14, 0.14, 0.14), Color(0.9, 0.9, 0.16))

		12: # THORN_HEDGEHOG — round grey-brown body + head + spine cones on back
			_sphere(root, Vector3(0, 0.36, 0), Vector3(0.56, 0.46, 0.56), Color(0.52, 0.42, 0.34))
			_sphere(root, Vector3(0, 0.6, 0.24), Vector3(0.28, 0.26, 0.26), Color(0.48, 0.38, 0.3))
			for i in range(5):
				var a := (i - 2) * 0.4
				_cone(root, Vector3(a * 0.28, 0.74, -0.1), Vector3(0.08, 0.32, 0.08), Color(0.22, 0.2, 0.18))

		13: # DRUM_BEAVER — round brown body + flat tail + drum to the side
			_cylinder(root, Vector3(0, 0.38, 0), Vector3(0.52, 0.58, 0.52), Color(0.46, 0.3, 0.16))
			_sphere(root, Vector3(0, 0.82, 0.16), Vector3(0.38, 0.36, 0.34), Color(0.5, 0.34, 0.2))
			_box(root, Vector3(0, 0.14, -0.44), Vector3(0.42, 0.08, 0.52), Color(0.36, 0.22, 0.1))
			_cylinder(root, Vector3(0.54, 0.5, 0), Vector3(0.28, 0.3, 0.08), Color(0.72, 0.44, 0.12))

		14: # THUNDER_MOTH — slim purple body + large wing flaps + antennae
			_cylinder(root, Vector3(0, 0.44, 0), Vector3(0.22, 0.6, 0.22), Color(0.46, 0.3, 0.72))
			_sphere(root, Vector3(0, 0.82, 0), Vector3(0.28, 0.28, 0.28), Color(0.52, 0.36, 0.78))
			_box(root, Vector3(-0.6, 0.52, 0), Vector3(0.52, 0.04, 0.42), Color(0.72, 0.58, 1.0))
			_box(root, Vector3(0.6, 0.52, 0), Vector3(0.52, 0.04, 0.42), Color(0.72, 0.58, 1.0))
			_cone(root, Vector3(-0.1, 1.0, 0), Vector3(0.05, 0.22, 0.05), Color(0.88, 0.76, 1.0))
			_cone(root, Vector3(0.1, 1.0, 0), Vector3(0.05, 0.22, 0.05), Color(0.88, 0.76, 1.0))

	return root


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return m

static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, sc: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = sc
	mi.material_override = _mat(color)
	parent.add_child(mi)

static func _sphere(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, SphereMesh.new(), pos, sc, color)

static func _cylinder(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, CylinderMesh.new(), pos, sc, color)

static func _box(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, BoxMesh.new(), pos, sc, color)

static func _cone(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	_mi(parent, m, pos, sc, color)
