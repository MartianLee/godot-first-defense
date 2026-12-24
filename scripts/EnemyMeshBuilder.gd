class_name EnemyMeshBuilder
extends CartoonMesh
## The mushroom of each Enemy variant: a pale body with a face, under a big cap.
## Meshes are cached, so all enemies of a variant share one mesh.

const STEM := Color("f3dcb9")
const CAP_ROUNDNESS := 0.6
const CAP_TAPER := 0.42

static var _meshes: Dictionary = {}   # Enemy.EnemyVariant -> ArrayMesh


static func build(variant: int) -> Node3D:
	if not _meshes.has(variant):
		_meshes[variant] = EnemyMeshBuilder.new()._create_mesh(variant)
	return instance(_meshes[variant])


func _create_mesh(variant: int) -> ArrayMesh:
	match variant:
		Enemy.EnemyVariant.RUNNER: _runner()
		Enemy.EnemyVariant.ARMORED: _armored()
		Enemy.EnemyVariant.HEALER: _healer()
		Enemy.EnemyVariant.SPLITTER: _splitter()
		Enemy.EnemyVariant.BOSS: _boss()
		_: _normal()
	return finish(0.0)


# ── Variants ─────────────────────────────────────────────────────────────────

## Plain purple mushroom.
func _normal() -> void:
	var spot := Color("d9b8f0")
	_stem(1.0, STEM)
	_cap(Vector3(0, 0.78, -0.02), Vector3(1.02, 0.46, 0.98), Color("8a4fb0"))
	_spots(Vector3(0, 0.78, -0.02), Vector3(1.02, 0.46, 0.98), spot, [[-28, 25, 0.2], [30, 40, 0.15], [5, 68, 0.17], [70, 20, 0.15], [-78, 38, 0.16], [180, 30, 0.2]])
	eyes(0.12, 0.42, 0.25, 0.085)
	mark(Vector3(0, 0.33, 0.265), Vector3(0.09, 0.035, 0.03), INK)


## Slim, with long legs, red shoes and a headband streaming behind.
func _runner() -> void:
	var shoe := Color("d8443a")
	limb(Vector3(0.12, 0.34, 0), Vector3(0.17, 0.1, 0.14), 0.11, STEM)
	limb(Vector3(-0.12, 0.34, 0), Vector3(-0.17, 0.14, -0.14), 0.11, STEM)
	ball(Vector3(0.17, 0.07, 0.2), Vector3(0.2, 0.14, 0.32), shoe)
	ball(Vector3(-0.17, 0.11, -0.08), Vector3(0.2, 0.14, 0.32), shoe, Vector3(35, 0, 0))
	drum(Vector3(0, 0.5, 0), Vector3(0.44, 0.46, 0.42), STEM)
	ball(Vector3(0.27, 0.48, -0.06), Vector3(0.13, 0.26, 0.14), STEM, Vector3(40, 0, 20))
	ball(Vector3(-0.27, 0.48, 0.1), Vector3(0.13, 0.26, 0.14), STEM, Vector3(-40, 0, -20))
	drum(Vector3(0, 0.68, 0), Vector3(0.5, 0.09, 0.48), shoe)
	leaf_shape(Vector3(0.12, 0.66, -0.4), Vector3(0.12, 0.06, 0.4), shoe, Vector3(-12, -14, 0))
	leaf_shape(Vector3(-0.06, 0.6, -0.42), Vector3(0.12, 0.06, 0.4), shoe, Vector3(14, 10, 0))
	_cap(Vector3(0, 0.95, -0.05), Vector3(0.78, 0.5, 0.78), Color("f59b2d"), Vector3(-6, 0, 0))
	_spots(Vector3(0, 0.95, -0.05), Vector3(0.78, 0.5, 0.78), Color("ffe08a"), [[-30, 25, 0.15], [35, 38, 0.13], [0, 66, 0.14], [90, 25, 0.13], [-95, 30, 0.13]])
	eyes(0.1, 0.54, 0.205, 0.08)
	_brows(0.11, 0.625, 0.215, 0.12)


## Steel helmet with rivets and horns, and a breastplate.
func _armored() -> void:
	var cap_pos := Vector3(0, 0.8, -0.02)
	var cap_size := Vector3(1.12, 0.52, 1.06)
	_stem(1.12, STEM)
	drum(Vector3(0, 0.24, 0.0), Vector3(0.68, 0.24, 0.64), STEEL_DARK)
	mark(Vector3(0, 0.25, 0.32), Vector3(0.16, 0.14, 0.06), GOLD)
	_cap(cap_pos, cap_size, STEEL)
	drum(Vector3(0, 0.63, -0.02), Vector3(1.18, 0.11, 1.12), STEEL_DARK)
	cube(Vector3(0, 0.93, 0.12), Vector3(0.12, 0.42, 0.5), STEEL_DARK, Vector3(-38, 0, 0))
	for a in range(-75, 76, 30):
		mark(Vector3(sin(deg_to_rad(a)) * 0.585, 0.64, cos(deg_to_rad(a)) * 0.555 - 0.02), Vector3(0.09, 0.07, 0.09), Color("e6ecf2"))
	stick(Vector3(0.44, 0.84, 0), Vector3(0.68, 1.2, 0.04), 0.2, WHITE)
	stick(Vector3(-0.44, 0.84, 0), Vector3(-0.68, 1.2, 0.04), 0.2, WHITE)
	eyes(0.14, 0.44, 0.285, 0.09)
	_brows(0.15, 0.535, 0.3, 0.15)


## White cap with a green cross, rosy cheeks and a glowing halo of spores.
func _healer() -> void:
	var green := Color("37b06a")
	_stem(0.96, STEM)
	_cap(Vector3(0, 0.77, -0.02), Vector3(0.98, 0.48, 0.94), Color("f4f7ee"))
	drum(Vector3(0, 0.6, -0.02), Vector3(1.02, 0.08, 0.98), green)
	_cube_mark(Vector3(0, 0.95, 0.17), Vector3(0.13, 0.05, 0.4), green, Vector3(42, 0, 0))
	_cube_mark(Vector3(0, 0.95, 0.17), Vector3(0.4, 0.05, 0.13), green, Vector3(42, 0, 0))
	for p: Vector3 in [Vector3(0.52, 1.0, 0.1), Vector3(-0.54, 0.94, 0.05), Vector3(0.28, 1.2, -0.12)]:
		ball(p, Vector3(0.11, 0.11, 0.11), Color("8ff0a8"))
	eyes(0.12, 0.41, 0.24, 0.085)
	mark2(Vector3(0.18, 0.34, 0.215), Vector3(0.1, 0.06, 0.05), BLUSH)
	mark(Vector3(0, 0.33, 0.255), Vector3(0.08, 0.03, 0.03), INK)


## Two heads growing apart from one body.
func _splitter() -> void:
	var pink := Color("e0559a")
	var spot := Color("ffd0e4")
	drum2(Vector3(0.18, 0.09, 0.03), Vector3(0.2, 0.18, 0.24), STEM)
	drum(Vector3(0, 0.24, 0), Vector3(0.66, 0.28, 0.46), STEM)
	for side: float in [-1.0, 1.0]:
		var cap_pos := Vector3(0.31 * side, 0.8, -0.02)
		var cap_size := Vector3(0.68, 0.42, 0.72)
		drum(Vector3(0.22 * side, 0.44, 0), Vector3(0.38, 0.44, 0.4), STEM, Vector3(0, 0, -14 * side))
		_cap(cap_pos, cap_size, pink, Vector3(0, 0, -12 * side))
		_spots(cap_pos, cap_size, spot, [[-25 * side, 25, 0.13], [40 * side, 38, 0.12], [0, 66, 0.12], [100 * side, 28, 0.13]])
		for x: float in [-0.075, 0.075]:
			mark(Vector3(0.23 * side + x, 0.47, 0.205), Vector3(0.08, 0.1, 0.06), INK)
			mark(Vector3(0.23 * side + x + 0.014, 0.5, 0.235), Vector3(0.032, 0.032, 0.032), WHITE)
	# Jagged seam between them
	for i in 3:
		_cube_mark(Vector3(0.02 if i % 2 else -0.02, 0.17 + i * 0.075, 0.235), Vector3(0.035, 0.1, 0.03), Color("9a2f66"), Vector3(0, 0, 35 if i % 2 else -35))


## Huge crimson mushroom with horns, a gold crown and fangs.
func _boss() -> void:
	var skin := Color("e2b48c")
	var cap_pos := Vector3(0, 1.12, -0.03)
	var cap_size := Vector3(1.56, 0.72, 1.46)
	_stem(1.62, skin)
	_cap(cap_pos, cap_size, Color("b3262e"))
	drum(Vector3(0, 0.88, -0.03), Vector3(1.6, 0.09, 1.5), Color("7c1820"))
	_spots(cap_pos, cap_size, Color("ffb28a"), [[-32, 24, 0.24], [30, 30, 0.2], [68, 22, 0.2], [-72, 34, 0.22], [180, 30, 0.24]])
	stick(Vector3(0.6, 1.16, 0), Vector3(0.86, 1.62, 0.1), 0.26, WHITE)
	stick(Vector3(-0.6, 1.16, 0), Vector3(-0.86, 1.62, 0.1), 0.26, WHITE)
	# Crown
	drum(Vector3(0, 1.5, 0), Vector3(0.52, 0.16, 0.5), GOLD)
	for i in 5:
		var a := TAU * i / 5.0
		spike(Vector3(sin(a) * 0.21, 1.64, cos(a) * 0.2), Vector3(0.16, 0.26, 0.12), GOLD, Vector3(0, rad_to_deg(a), 0))
	mark(Vector3(0, 1.51, 0.25), Vector3(0.12, 0.11, 0.06), Color("4ac0e8"))
	# Glaring face
	mark2(Vector3(0.2, 0.68, 0.385), Vector3(0.23, 0.22, 0.12), Color("ffd84a"))
	mark2(Vector3(0.18, 0.67, 0.44), Vector3(0.1, 0.14, 0.05), INK)
	_brows(0.21, 0.8, 0.41, 0.3)
	mark(Vector3(0, 0.49, 0.415), Vector3(0.36, 0.09, 0.05), INK)
	for x: float in [-0.12, 0.12]:
		_blob(Vector3(x, 0.48, 0.44), Vector3(0.08, 0.13, 0.05), Color(WHITE, 0.0), Vector3(180, 0, 0), 0.6, 1.0, 0.06)


# ── Parts ────────────────────────────────────────────────────────────────────

## Chubby body with stubby legs and arms.
func _stem(s: float, color: Color) -> void:
	drum2(Vector3(0.14, 0.09, 0.03) * s, Vector3(0.21, 0.18, 0.24) * s, color)
	drum(Vector3(0, 0.36, 0) * s, Vector3(0.56, 0.54, 0.5) * s, color, Vector3.ZERO, 0.88)
	ball2(Vector3(0.3, 0.32, 0.07) * s, Vector3(0.14, 0.27, 0.16) * s, color, Vector3(-15, 0, 22))


func _cap(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_blob(pos, size, color, rot, CAP_ROUNDNESS, 1.0, CAP_TAPER)


## Spots on a cap, each [degrees around from the front, height (0 = rim, 90 = top), size].
func _spots(cap_pos: Vector3, cap_size: Vector3, color: Color, spots: Array) -> void:
	for spot: Array in spots:
		var around := deg_to_rad(spot[0])
		var y := float(spot[1]) / 90.0
		var up := asin(pow(y, 1.0 / CAP_ROUNDNESS))
		var width := _pow(cos(up), CAP_ROUNDNESS) * lerpf(1.0, CAP_TAPER, (y + 1.0) * 0.5)
		var on_cap := Vector3(sin(around) * width, y, cos(around) * width) * cap_size * 0.5
		mark(cap_pos + on_cap * 0.93, Vector3.ONE * float(spot[2]), color)


## Angry eyebrows.
func _brows(x: float, y: float, z: float, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		_cube_mark(Vector3(x * side, y, z), Vector3(width, width * 0.32, 0.05), INK, Vector3(0, 0, 24 * side))


func _cube_mark(pos: Vector3, size: Vector3, color: Color, rot: Vector3) -> void:
	_blob(pos, size, Color(color, 0.0), rot, 0.35, 0.4)
