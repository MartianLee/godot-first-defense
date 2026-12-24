class_name SceneryMeshBuilder
extends CartoonMesh
## Cabin, trees and small things of the maps, in the style of the characters.

enum Kind {
	CABIN, BURROW, BURROW_ASH, BURROW_SNOW, BURROW_NIGHT,
	PINE, LEAFY_TREE, SNOWY_PINE, BURNT_TREE, NIGHT_PINE, TWISTED_TREE,
	ROCK, LAVA_ROCK, ICE, NIGHT_ROCK,
	BUSH, SNOWY_BUSH, NIGHT_BUSH, STUMP, BURNT_STUMP, SNOWMAN,
	FLOWERS, DAISIES, TOADSTOOL, GLOWING_MUSHROOMS, ASH_PLANT,
}

const WOOD := Color("96643c")
const WOOD_LIGHT := Color("b98552")
const WOOD_DARK := Color("6b4429")
const CHARRED := Color("4a3a38")
const EMBER := Color("ff8a3a")
const SNOW := Color("f4faff")
const TEAL := Color("5ff0d8")

static var _meshes: Dictionary = {}   # Kind -> ArrayMesh


static func mesh(kind: Kind) -> ArrayMesh:
	if not _meshes.has(kind):
		_meshes[kind] = SceneryMeshBuilder.new()._create_mesh(kind)
	return _meshes[kind]


static func build(kind: Kind) -> Node3D:
	return instance(mesh(kind))


func _create_mesh(kind: Kind) -> ArrayMesh:
	_detail = 1.0 if kind == Kind.CABIN else 0.65
	match kind:
		Kind.CABIN: _cabin()
		Kind.BURROW: _burrow(Color("7d5a3a"), Color("6fae3e"), Color("d8483c"))
		Kind.BURROW_ASH: _burrow(Color("5a4642"), Color("3e3032"), Color("ff7a30"))
		Kind.BURROW_SNOW: _burrow(Color("8d9bb0"), SNOW, Color("5b9be0"))
		Kind.BURROW_NIGHT: _burrow(Color("4c4560"), Color("3f6a62"), Color("b46ae0"))
		Kind.PINE: _pine(Color("3f8a45"), Color("5aa84e"), WOOD_DARK)
		Kind.LEAFY_TREE: _leafy_tree(Color("7cb83f"), Color("a3d455"), WOOD)
		Kind.SNOWY_PINE: _pine(Color("4b8a86"), Color("5f9f98"), WOOD_DARK, SNOW)
		Kind.BURNT_TREE: _burnt_tree()
		Kind.NIGHT_PINE: _pine(Color("2f5f6a"), Color("3f7a7c"), Color("4a3a50"))
		Kind.TWISTED_TREE: _twisted_tree()
		Kind.ROCK: _rock(Color("9a9c98"), Color("7fae4a"))
		Kind.NIGHT_ROCK: _rock(Color("6c6a88"), Color("4a8a80"))
		Kind.LAVA_ROCK: _lava_rock()
		Kind.ICE: _ice()
		Kind.BUSH: _bush(Color("5fa63e"), Color("86c44e"), Color("e0503f"))
		Kind.SNOWY_BUSH: _bush(Color("6fa39c"), SNOW, Color("e0503f"))
		Kind.NIGHT_BUSH: _bush(Color("37666c"), Color("4c8580"), TEAL)
		Kind.STUMP: _stump(WOOD, Color("e2bd85"))
		Kind.BURNT_STUMP: _stump(CHARRED, EMBER)
		Kind.SNOWMAN: _snowman()
		Kind.FLOWERS: _flowers(Color("ffd23f"), Color("f0803c"))
		Kind.DAISIES: _flowers(Color("fff8ea"), Color("ffd23f"))
		Kind.TOADSTOOL: _toadstools(Color("d8483c"), WHITE)
		Kind.GLOWING_MUSHROOMS: _toadstools(TEAL, Color("d8fff6"))
		Kind.ASH_PLANT: _ash_plant()
	return finish(0.0)


# ── Cabin ────────────────────────────────────────────────────────────────────

func _cabin() -> void:
	var stone := Color("a39d94")
	cube(Vector3(0, 0.08, 0), Vector3(2.7, 0.24, 2.4), stone)
	cube(Vector3(0, 0.85, 0), Vector3(2.0, 1.5, 1.7), WOOD_DARK)
	for i in 5:   # log walls
		var y := 0.32 + i * 0.27
		var log_color := WOOD if i % 2 == 0 else WOOD_LIGHT
		drum(Vector3(0, y, 0.86), Vector3(0.3, 2.5, 0.3), log_color, Vector3(0, 0, 90))
		drum2(Vector3(1.05, y, 0), Vector3(0.3, 2.1, 0.3), log_color, Vector3(90, 0, 0))
	for i in 3:   # gable
		drum(Vector3(0, 1.66 + i * 0.25, 0.84), Vector3(0.28, 1.9 - i * 0.6, 0.28), WOOD if i % 2 else WOOD_LIGHT, Vector3(0, 0, 90))
	# Roof: overlapping rows of planks, from the eaves up to the ridge
	for i in 4:
		var t := i / 3.0
		cube2(Vector3(lerpf(1.42, 0.24, t), lerpf(1.42, 2.42, t), 0.05), Vector3(0.66, 0.15, 2.7),
			Color("b8523a") if i % 2 == 0 else Color("cf6a48"), Vector3(0, 0, -34))
	drum(Vector3(0, 2.56, 0.05), Vector3(0.26, 2.8, 0.26), Color("8f3d2c"), Vector3(90, 0, 0))
	# Chimney
	cube(Vector3(0.72, 2.4, -0.5), Vector3(0.44, 1.1, 0.44), stone)
	cube(Vector3(0.72, 2.95, -0.5), Vector3(0.58, 0.18, 0.58), Color("827b73"))
	# Door with a step, and lit windows
	cube(Vector3(0, 0.72, 1.0), Vector3(0.78, 1.18, 0.12), WOOD_DARK)
	cube(Vector3(0, 0.7, 1.05), Vector3(0.6, 1.02, 0.12), Color("c98d4e"))
	mark(Vector3(0.18, 0.68, 1.13), Vector3(0.1, 0.1, 0.08), INK)
	cube(Vector3(0, 0.1, 1.32), Vector3(1.0, 0.18, 0.46), stone)
	cube2(Vector3(0.74, 0.92, 1.0), Vector3(0.5, 0.5, 0.12), WOOD_DARK)
	mark2(Vector3(0.74, 0.92, 1.06), Vector3(0.38, 0.38, 0.08), Color("ffdf7a"))
	mark2(Vector3(0.74, 0.92, 1.1), Vector3(0.05, 0.4, 0.05), WOOD_DARK)
	mark2(Vector3(0.74, 0.92, 1.1), Vector3(0.4, 0.05, 0.05), WOOD_DARK)
	# Barrel and firewood
	drum(Vector3(1.5, 0.36, 0.95), Vector3(0.5, 0.68, 0.5), WOOD_LIGHT)
	drum(Vector3(1.5, 0.36, 0.95), Vector3(0.54, 0.1, 0.54), STEEL_DARK)
	for at: Vector2 in [Vector2(-1.68, 0.16), Vector2(-1.38, 0.16), Vector2(-1.53, 0.42)]:
		drum(Vector3(at.x, at.y, 0.95), Vector3(0.29, 0.7, 0.29), WOOD, Vector3(90, 0, 0))
		mark(Vector3(at.x, at.y, 1.3), Vector3(0.2, 0.2, 0.06), Color("e2bd85"))


## Where the enemies come from; the opening faces +Z.
func _burrow(earth: Color, cover: Color, cap: Color) -> void:
	ball(Vector3(0, 0.45, -0.35), Vector3(2.5, 1.9, 2.0), earth)
	ball(Vector3(0, 0.98, -0.42), Vector3(2.1, 1.05, 1.7), cover)
	ball(Vector3(0, 0.42, 0.42), Vector3(1.45, 1.35, 0.5), earth.darkened(0.25))
	mark(Vector3(0, 0.4, 0.6), Vector3(1.1, 1.1, 0.24), Color("1a1210"))
	for x: float in [-0.72, 0.72]:
		ball(Vector3(x, 0.18, 0.62), Vector3(0.42, 0.4, 0.4), Color("8f8a84"))
	drum(Vector3(0.5, 1.6, -0.3), Vector3(0.2, 0.4, 0.2), WHITE)
	ball(Vector3(0.5, 1.82, -0.3), Vector3(0.7, 0.42, 0.7), cap)
	mark(Vector3(0.42, 1.98, -0.14), Vector3(0.16, 0.12, 0.16), WHITE)
	mark(Vector3(0.68, 1.93, -0.12), Vector3(0.12, 0.1, 0.12), WHITE)
	drum(Vector3(-0.45, 1.5, -0.2), Vector3(0.15, 0.28, 0.15), WHITE)
	ball(Vector3(-0.45, 1.66, -0.2), Vector3(0.48, 0.3, 0.48), cap)


# ── Trees ────────────────────────────────────────────────────────────────────

func _pine(leaf: Color, tip: Color, bark: Color, snow := Color.TRANSPARENT) -> void:
	drum(Vector3(0, 0.3, 0), Vector3(0.36, 0.7, 0.36), bark)
	spike(Vector3(0, 1.0, 0), Vector3(1.9, 1.15, 1.9), leaf)
	spike(Vector3(0, 1.6, 0), Vector3(1.5, 1.05, 1.5), leaf.lerp(tip, 0.5))
	spike(Vector3(0, 2.2, 0), Vector3(1.05, 1.0, 1.05), tip)
	if snow.a > 0.0:
		mark(Vector3(0, 1.28, 0), Vector3(1.5, 0.62, 1.5), snow)
		mark(Vector3(0, 1.88, 0), Vector3(1.16, 0.6, 1.16), snow)
		mark(Vector3(0, 2.48, 0), Vector3(0.72, 0.62, 0.72), snow)


func _leafy_tree(leaf: Color, light: Color, bark: Color) -> void:
	drum(Vector3(0, 0.45, 0), Vector3(0.36, 1.0, 0.36), bark)
	ball(Vector3(0.52, 1.35, 0.1), Vector3(1.05, 0.95, 1.0), leaf.darkened(0.1))
	ball(Vector3(-0.52, 1.4, 0.05), Vector3(1.1, 1.0, 1.05), leaf.darkened(0.05))
	ball(Vector3(0, 1.75, 0), Vector3(1.5, 1.35, 1.4), leaf)
	mark(Vector3(-0.18, 2.12, 0.34), Vector3(0.85, 0.5, 0.6), light)


func _burnt_tree() -> void:
	stick(Vector3(0, 0, 0), Vector3(0.08, 1.5, 0), 0.4, CHARRED, 0.5)
	stick(Vector3(0.08, 1.35, 0), Vector3(0.5, 2.3, 0.1), 0.24, CHARRED)
	stick(Vector3(0.06, 1.3, 0), Vector3(-0.42, 2.0, 0.05), 0.2, CHARRED)
	stick(Vector3(0.03, 0.8, 0), Vector3(-0.6, 1.25, 0.15), 0.16, CHARRED)
	stick(Vector3(0.3, 1.85, 0), Vector3(0.75, 1.95, 0.15), 0.13, CHARRED)
	mark(Vector3(0.05, 0.55, 0.17), Vector3(0.1, 0.4, 0.1), EMBER)
	mark(Vector3(0.12, 1.1, 0.14), Vector3(0.08, 0.26, 0.1), EMBER)


func _twisted_tree() -> void:
	var bark := Color("5b4a68")
	tail([Vector3(0, 0, 0), Vector3(0.2, 0.6, 0), Vector3(-0.08, 1.15, 0), Vector3(0.15, 1.6, 0)], 0.42, 0.24, bark)
	ball(Vector3(0.6, 1.75, 0.05), Vector3(1.0, 0.75, 0.95), Color("6a4a9a"))
	ball(Vector3(-0.42, 1.7, 0), Vector3(1.0, 0.8, 0.95), Color("5a3f88"))
	ball(Vector3(0.1, 2.15, 0), Vector3(1.35, 0.95, 1.2), Color("7a58ae"))
	mark(Vector3(-0.05, 2.45, 0.3), Vector3(0.7, 0.35, 0.5), Color("a07fd0"))


# ── Rocks and small things ───────────────────────────────────────────────────

func _rock(stone: Color, moss: Color) -> void:
	cube(Vector3(0, 0.3, 0), Vector3(1.05, 0.75, 0.85), stone, Vector3(0, 20, 8), 0.75)
	cube(Vector3(0.52, 0.18, 0.22), Vector3(0.55, 0.42, 0.5), stone.darkened(0.12), Vector3(0, -15, -6), 0.8)
	mark(Vector3(-0.1, 0.62, 0.02), Vector3(0.7, 0.18, 0.55), moss, Vector3(0, 20, 8))


func _lava_rock() -> void:
	var stone := Color("56474a")
	spike(Vector3(0, 0.6, 0), Vector3(0.95, 1.4, 0.85), stone, Vector3(0, 0, 6))
	spike(Vector3(0.5, 0.34, 0.15), Vector3(0.6, 0.85, 0.55), stone.lightened(0.08), Vector3(0, 0, -16))
	spike(Vector3(-0.48, 0.28, 0.12), Vector3(0.55, 0.7, 0.5), stone, Vector3(0, 0, 18))
	mark(Vector3(0.0, 0.34, 0.36), Vector3(0.1, 0.5, 0.12), EMBER, Vector3(-14, 0, 12))
	mark(Vector3(0.14, 0.2, 0.38), Vector3(0.26, 0.09, 0.12), EMBER, Vector3(0, 0, 25))


func _ice() -> void:
	var ice := Color("a8dcf5")
	spike(Vector3(0, 0.62, 0), Vector3(0.55, 1.4, 0.5), ice, Vector3(0, 0, 5))
	spike(Vector3(0.36, 0.38, 0.1), Vector3(0.42, 0.9, 0.4), ice.lightened(0.3), Vector3(0, 0, -20))
	spike(Vector3(-0.34, 0.32, 0.12), Vector3(0.4, 0.78, 0.36), ice.darkened(0.08), Vector3(0, 0, 22))
	mark(Vector3(-0.08, 0.6, 0.2), Vector3(0.08, 0.55, 0.08), WHITE, Vector3(-8, 0, 5))
	ball(Vector3(0, 0.04, 0.05), Vector3(1.2, 0.24, 0.85), SNOW)


func _bush(leaf: Color, light: Color, berry: Color) -> void:
	ball2(Vector3(0.4, 0.27, 0), Vector3(0.72, 0.6, 0.62), leaf.darkened(0.08))
	ball(Vector3(0, 0.38, 0.04), Vector3(0.88, 0.8, 0.74), leaf)
	mark(Vector3(-0.08, 0.64, 0.2), Vector3(0.52, 0.26, 0.36), light)
	for at: Vector3 in [Vector3(0.24, 0.4, 0.37), Vector3(-0.3, 0.32, 0.36), Vector3(0.03, 0.2, 0.42), Vector3(0.52, 0.3, 0.26)]:
		mark(at, Vector3.ONE * 0.12, berry)


func _stump(bark: Color, cut: Color) -> void:
	drum(Vector3(0, 0.24, 0), Vector3(0.7, 0.54, 0.7), bark, Vector3.ZERO, 0.85)
	ball2(Vector3(0.32, 0.08, 0.14), Vector3(0.34, 0.2, 0.26), bark)
	mark(Vector3(0, 0.5, 0), Vector3(0.52, 0.06, 0.52), cut)
	mark(Vector3(0, 0.53, 0), Vector3(0.28, 0.05, 0.28), cut.darkened(0.2))
	mark(Vector3(0, 0.555, 0), Vector3(0.13, 0.04, 0.13), cut)


func _snowman() -> void:
	ball(Vector3(0, 0.42, 0), Vector3(0.95, 0.9, 0.9), SNOW)
	ball(Vector3(0, 1.05, 0.03), Vector3(0.68, 0.64, 0.64), SNOW)
	eyes(0.12, 1.14, 0.32, 0.07)
	spike(Vector3(0, 1.04, 0.48), Vector3(0.12, 0.36, 0.12), Color("f08a3c"), Vector3(90, 0, 0))
	drum(Vector3(0, 0.76, 0.03), Vector3(0.62, 0.16, 0.6), Color("d8483c"))
	drum(Vector3(0, 1.4, 0), Vector3(0.4, 0.34, 0.4), Color("4a4458"))
	drum(Vector3(0, 1.28, 0), Vector3(0.66, 0.08, 0.66), Color("4a4458"))
	for y: float in [0.34, 0.52]:
		mark(Vector3(0, y, 0.45), Vector3.ONE * 0.09, INK)
	for side: float in [-1.0, 1.0]:
		stick(Vector3(0.36 * side, 0.6, 0), Vector3(0.82 * side, 0.92, 0.05), 0.07, WOOD_DARK)


func _flowers(petal: Color, heart: Color) -> void:
	for at: Vector3 in [Vector3(-0.22, 0.3, 0.05), Vector3(0.2, 0.36, -0.08), Vector3(0.04, 0.24, 0.24)]:
		mark(Vector3(at.x, at.y * 0.5, at.z), Vector3(0.05, at.y, 0.05), Color("4d8a34"))
		for k in 5:
			var turn := TAU * k / 5.0
			mark(at + Vector3(cos(turn), 0.12, sin(turn)) * 0.085, Vector3(0.12, 0.06, 0.12), petal)
		mark(at + Vector3(0, 0.03, 0), Vector3(0.09, 0.07, 0.09), heart)


func _toadstools(cap: Color, spots: Color) -> void:
	for at: Vector3 in [Vector3(0, 0.36, 0), Vector3(0.3, 0.22, 0.12), Vector3(-0.24, 0.18, 0.18)]:
		var s := at.y * 1.25
		drum(Vector3(at.x, at.y * 0.45, at.z), Vector3(s * 0.32, at.y, s * 0.32), WHITE)
		ball(at, Vector3(s, s * 0.62, s), cap)
		mark(at + Vector3(-0.12, 0.24, 0.2) * s, Vector3(0.24, 0.16, 0.24) * s, spots)
		mark(at + Vector3(0.2, 0.2, 0.16) * s, Vector3(0.18, 0.12, 0.18) * s, spots)


func _ash_plant() -> void:
	for k in 5:
		var turn := TAU * k / 5.0
		var tip := Vector3(cos(turn) * 0.32, 0.34 + 0.1 * (k % 2), sin(turn) * 0.26)
		stick(Vector3.ZERO, tip, 0.1, Color("7a4a3c"))
		mark(tip, Vector3.ONE * 0.09, EMBER)
