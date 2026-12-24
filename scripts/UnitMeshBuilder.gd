class_name UnitMeshBuilder
extends CartoonMesh
## The cartoon character of each unit type. Meshes are cached, so all units of a
## type share one mesh.

## Units lean back by this angle, which turns the face up to the camera.
const LEAN := deg_to_rad(-20.0)

static var _meshes: Dictionary = {}   # unit type -> ArrayMesh


static func build(unit_type: int) -> Node3D:
	if not _meshes.has(unit_type):
		_meshes[unit_type] = UnitMeshBuilder.new()._create_mesh(unit_type)
	return instance(_meshes[unit_type])


func _create_mesh(unit_type: int) -> ArrayMesh:
	match unit_type:
		Unit.UnitType.VINE_GOLEM: _vine_golem()
		Unit.UnitType.TORTOISE_KNIGHT: _tortoise_knight()
		Unit.UnitType.MOLE_SOLDIER: _mole_soldier()
		Unit.UnitType.ROCK_MONKEY: _rock_monkey()
		Unit.UnitType.POISON_FROG: _poison_frog()
		Unit.UnitType.SEED_FAIRY: _seed_fairy()
		Unit.UnitType.LIGHTNING_SQUIRREL: _lightning_squirrel()
		Unit.UnitType.FLAME_WOODPECKER: _flame_woodpecker()
		Unit.UnitType.SONGBIRD: _songbird()
		Unit.UnitType.SPORE_MOSS: _spore_moss()
		Unit.UnitType.SHIELD_SPIDER: _shield_spider()
		Unit.UnitType.BOMB_TOAD: _bomb_toad()
		Unit.UnitType.THORN_HEDGEHOG: _thorn_hedgehog()
		Unit.UnitType.DRUM_BEAVER: _drum_beaver()
		Unit.UnitType.THUNDER_MOTH: _thunder_moth()
	return finish(LEAN)


# ── Characters ───────────────────────────────────────────────────────────────

func _vine_golem() -> void:
	var bark := Color("8a5f3c")
	var bark_light := Color("a87849")
	var vine := Color("6fae3a")
	var leaf := Color("4f9a34")
	drum2(Vector3(0.18, 0.13, 0), Vector3(0.24, 0.27, 0.27), bark)
	cube(Vector3(0, 0.48, 0), Vector3(0.62, 0.52, 0.46), bark, Vector3.ZERO, 1.15)
	cube(Vector3(0, 0.38, 0), Vector3(0.68, 0.07, 0.52), vine, Vector3(0, 0, 8))
	cube(Vector3(0, 0.58, 0), Vector3(0.74, 0.07, 0.56), vine, Vector3(0, 0, -8))
	# Long arms with heavy fists
	drum2(Vector3(0.47, 0.5, 0.04), Vector3(0.19, 0.46, 0.2), bark, Vector3(-8, 0, 14))
	ball2(Vector3(0.54, 0.24, 0.09), Vector3(0.3, 0.28, 0.3), bark_light)
	leaf2(Vector3(0.42, 0.76, 0.04), Vector3(0.24, 0.08, 0.4), leaf, Vector3(0, 65, 22))
	cube(Vector3(0, 0.94, 0.05), Vector3(0.5, 0.42, 0.42), bark_light, Vector3(-8, 0, 0))
	# Branch horns
	spike2(Vector3(0.21, 1.2, 0), Vector3(0.12, 0.28, 0.12), bark, Vector3(0, 0, -24))
	leaf2(Vector3(0.31, 1.28, 0.03), Vector3(0.12, 0.05, 0.22), vine, Vector3(30, 60, 0))
	leaf_shape(Vector3(0, 1.17, 0.1), Vector3(0.18, 0.06, 0.28), leaf, Vector3(20, 0, 0))
	eyes(0.12, 0.98, 0.26, 0.085)
	mark(Vector3(0, 0.86, 0.275), Vector3(0.13, 0.03, 0.03), INK)


func _tortoise_knight() -> void:
	var skin := Color("a6cf5b")
	var shell := Color("3f7f4a")
	var plate := Color("63a85c")
	drum2(Vector3(0.29, 0.1, 0.24), Vector3(0.23, 0.22, 0.26), skin)
	drum2(Vector3(0.29, 0.1, -0.24), Vector3(0.23, 0.22, 0.26), skin)
	drum(Vector3(0, 0.27, -0.08), Vector3(0.94, 0.16, 0.9), Color("ead9a4"))
	ball(Vector3(0, 0.38, -0.1), Vector3(0.88, 0.8, 0.84), shell)
	mark(Vector3(0, 0.71, -0.13), Vector3(0.36, 0.2, 0.34), plate)
	mark2(Vector3(0.28, 0.6, -0.1), Vector3(0.24, 0.24, 0.32), plate, Vector3(0, 0, -45))
	# Knight's helmet
	ball(Vector3(0, 0.53, 0.42), Vector3(0.5, 0.48, 0.44), skin)
	ball(Vector3(0, 0.7, 0.33), Vector3(0.52, 0.36, 0.48), STEEL)
	drum(Vector3(0, 0.68, 0.35), Vector3(0.54, 0.07, 0.5), STEEL_DARK, Vector3(-22, 0, 0))
	ball(Vector3(0, 0.92, 0.22), Vector3(0.13, 0.2, 0.34), Color("d9483b"), Vector3(-25, 0, 0))
	eyes(0.12, 0.55, 0.615, 0.085)
	# Shield and sword
	drum(Vector3(-0.42, 0.36, 0.46), Vector3(0.44, 0.09, 0.44), GOLD, Vector3(75, -18, 0))
	drum(Vector3(-0.43, 0.37, 0.49), Vector3(0.34, 0.09, 0.34), Color("3f78c4"), Vector3(75, -18, 0))
	mark(Vector3(-0.445, 0.385, 0.545), Vector3(0.12, 0.12, 0.08), GOLD)
	ball(Vector3(0.44, 0.34, 0.42), Vector3(0.18, 0.18, 0.18), skin)
	cube(Vector3(0.46, 0.66, 0.42), Vector3(0.1, 0.52, 0.05), Color("dfe7ee"), Vector3(0, 0, -6), 0.7)
	cube(Vector3(0.44, 0.42, 0.42), Vector3(0.24, 0.06, 0.09), GOLD, Vector3(0, 0, -6))


func _mole_soldier() -> void:
	var fur := Color("6e5a57")
	var belly := Color("a88f83")
	var pink := Color("f2a49a")
	var helmet := Color("5f8a3c")
	ball2(Vector3(0.18, 0.07, 0.12), Vector3(0.24, 0.14, 0.32), pink)
	ball(Vector3(0, 0.44, 0), Vector3(0.78, 0.82, 0.68), fur)
	ball(Vector3(0, 0.34, 0.15), Vector3(0.5, 0.5, 0.42), belly)
	# Digging claws
	ball2(Vector3(0.42, 0.38, 0.2), Vector3(0.3, 0.24, 0.26), pink, Vector3(0, 0, 20))
	for i in 3:
		spike2(Vector3(0.36 + i * 0.075, 0.35 + i * 0.03, 0.36), Vector3(0.07, 0.2, 0.07), WHITE, Vector3(100, 0, 0))
	ball(Vector3(0, 0.76, 0.06), Vector3(0.6, 0.54, 0.54), fur)
	ball(Vector3(0, 0.72, 0.32), Vector3(0.28, 0.22, 0.26), belly)
	ball(Vector3(0, 0.77, 0.45), Vector3(0.14, 0.12, 0.12), pink)
	eyes(0.17, 0.82, 0.29, 0.075)
	# Army helmet
	drum(Vector3(0, 0.95, 0.02), Vector3(0.7, 0.07, 0.66), helmet, Vector3(-6, 0, 0))
	ball(Vector3(0, 0.98, 0), Vector3(0.58, 0.42, 0.54), helmet)
	cube(Vector3(0, 1.08, 0.24), Vector3(0.14, 0.14, 0.05), GOLD, Vector3(-40, 0, 45))


func _rock_monkey() -> void:
	var fur := Color("a5653a")
	var skin := Color("f1c795")
	var stone := Color("9a9c9c")
	ball2(Vector3(0.17, 0.08, 0.1), Vector3(0.23, 0.16, 0.32), skin)
	ball(Vector3(0, 0.34, 0), Vector3(0.52, 0.54, 0.46), fur)
	ball(Vector3(0, 0.32, 0.13), Vector3(0.34, 0.38, 0.26), skin)
	tail([Vector3(0.1, 0.18, -0.2), Vector3(0.32, 0.14, -0.28), Vector3(0.48, 0.24, -0.26), Vector3(0.52, 0.4, -0.22), Vector3(0.42, 0.48, -0.2)], 0.1, 0.09, fur)
	# Head, wide ears and a pale face
	ball2(Vector3(0.33, 0.74, 0), Vector3(0.24, 0.26, 0.12), fur)
	mark2(Vector3(0.34, 0.74, 0.05), Vector3(0.14, 0.16, 0.08), skin)
	ball(Vector3(0, 0.74, 0.03), Vector3(0.6, 0.54, 0.52), fur)
	ball2(Vector3(0.1, 0.79, 0.2), Vector3(0.24, 0.26, 0.2), skin)
	ball(Vector3(0, 0.66, 0.24), Vector3(0.38, 0.24, 0.22), skin)
	eyes(0.1, 0.8, 0.29, 0.08)
	mark(Vector3(0, 0.64, 0.345), Vector3(0.14, 0.035, 0.03), INK)
	# Arms holding a boulder overhead
	drum2(Vector3(0.36, 0.72, 0.0), Vector3(0.13, 0.62, 0.14), fur, Vector3(0, 0, -6))
	ball2(Vector3(0.36, 1.06, 0.0), Vector3(0.18, 0.18, 0.18), skin)
	cube(Vector3(0, 1.24, -0.04), Vector3(0.72, 0.44, 0.54), stone, Vector3(4, 14, -5), 0.8)
	mark(Vector3(-0.17, 1.38, 0.13), Vector3(0.18, 0.1, 0.14), Color("c3c6c4"), Vector3(30, 0, 0))
	mark(Vector3(0.2, 1.24, 0.22), Vector3(0.12, 0.09, 0.06), Color("74787a"))


func _poison_frog() -> void:
	var skin := Color("7fd13b")
	var spot := Color("8d4fc2")
	var belly := Color("e9f6a8")
	ball2(Vector3(0.36, 0.2, -0.12), Vector3(0.36, 0.4, 0.5), skin, Vector3(0, 20, 0))
	ball2(Vector3(0.4, 0.05, 0.12), Vector3(0.3, 0.1, 0.32), spot)
	ball(Vector3(0, 0.34, 0), Vector3(0.82, 0.58, 0.74), skin)
	ball(Vector3(0, 0.26, 0.14), Vector3(0.6, 0.42, 0.54), belly)
	drum2(Vector3(0.2, 0.14, 0.32), Vector3(0.13, 0.26, 0.14), skin)
	ball2(Vector3(0.2, 0.05, 0.4), Vector3(0.24, 0.1, 0.22), spot)
	ball(Vector3(0, 0.56, 0.06), Vector3(0.76, 0.44, 0.6), skin)
	# Popping eyes
	ball2(Vector3(0.22, 0.78, 0.12), Vector3(0.3, 0.3, 0.28), skin)
	ball2(Vector3(0.22, 0.81, 0.18), Vector3(0.22, 0.22, 0.22), Color("ffe25a"))
	mark2(Vector3(0.22, 0.83, 0.27), Vector3(0.1, 0.14, 0.07), INK)
	mark(Vector3(0, 0.52, 0.355), Vector3(0.42, 0.03, 0.04), INK, Vector3(0, 0, 0))
	mark2(Vector3(0.28, 0.55, 0.29), Vector3(0.12, 0.08, 0.06), BLUSH)
	# Warning spots and a drop of poison
	mark(Vector3(0, 0.75, -0.02), Vector3(0.16, 0.08, 0.18), spot)
	mark2(Vector3(0.27, 0.62, -0.17), Vector3(0.16, 0.12, 0.16), spot)
	mark(Vector3(0, 0.62, -0.25), Vector3(0.2, 0.14, 0.12), spot)
	ball(Vector3(0.12, 0.43, 0.37), Vector3(0.09, 0.15, 0.07), spot)


func _seed_fairy() -> void:
	var skin := Color("a9d957")
	var seed_brown := Color("b9783f")
	var leaf := Color("5cb046")
	var wing := Color("d5f4c4")
	# Leaf wings, tilted towards the camera
	leaf2(Vector3(0.44, 0.72, -0.16), Vector3(0.34, 0.06, 0.66), wing, Vector3(62, 62, 0))
	leaf2(Vector3(0.36, 0.42, -0.16), Vector3(0.24, 0.06, 0.46), wing, Vector3(-20, 68, 0))
	# Acorn body
	drum2(Vector3(0.1, 0.09, 0.02), Vector3(0.1, 0.18, 0.12), skin)
	ball(Vector3(0, 0.32, 0), Vector3(0.44, 0.44, 0.42), Color("e2ab5e"))
	drum(Vector3(0, 0.44, 0), Vector3(0.46, 0.15, 0.44), seed_brown, Vector3.ZERO, 0.75)
	ball(Vector3(0, 0.74, 0.02), Vector3(0.58, 0.52, 0.52), skin)
	eyes(0.14, 0.75, 0.26, 0.1)
	mark2(Vector3(0.2, 0.67, 0.22), Vector3(0.1, 0.06, 0.05), BLUSH)
	mark(Vector3(0, 0.66, 0.275), Vector3(0.08, 0.03, 0.03), INK)
	# Sprout
	drum(Vector3(0, 1.03, 0), Vector3(0.06, 0.16, 0.06), leaf)
	leaf2(Vector3(0.16, 1.14, 0.03), Vector3(0.22, 0.07, 0.4), leaf, Vector3(24, 78, 0))
	# Wand with a glowing seed
	drum(Vector3(0.3, 0.46, 0.2), Vector3(0.08, 0.2, 0.08), skin, Vector3(-50, 0, 40))
	drum(Vector3(0.4, 0.54, 0.3), Vector3(0.05, 0.56, 0.05), seed_brown, Vector3(0, 0, -10))
	ball(Vector3(0.45, 0.86, 0.3), Vector3(0.18, 0.2, 0.18), Color("7fe6d2"))


func _lightning_squirrel() -> void:
	var fur := Color("f3a52c")
	var cream := Color("fff0c4")
	var bolt := Color("ffe23d")
	# Huge tail that ends in a lightning bolt
	ball(Vector3(0, 0.3, -0.36), Vector3(0.36, 0.44, 0.34), fur)
	ball(Vector3(0, 0.66, -0.44), Vector3(0.48, 0.6, 0.38), fur)
	ball(Vector3(0, 1.0, -0.36), Vector3(0.42, 0.42, 0.38), cream)
	cube(Vector3(-0.06, 1.23, -0.3), Vector3(0.14, 0.32, 0.1), bolt, Vector3(0, 0, -30))
	cube(Vector3(0.04, 1.27, -0.29), Vector3(0.26, 0.11, 0.1), bolt, Vector3(0, 0, 8))
	spike(Vector3(0.13, 1.41, -0.29), Vector3(0.14, 0.3, 0.1), bolt, Vector3(0, 0, -30))
	ball2(Vector3(0.16, 0.08, 0.1), Vector3(0.22, 0.16, 0.34), fur)
	ball(Vector3(0, 0.32, 0), Vector3(0.48, 0.52, 0.44), fur)
	ball(Vector3(0, 0.3, 0.12), Vector3(0.32, 0.38, 0.26), cream)
	# Head
	spike2(Vector3(0.19, 1.0, 0.0), Vector3(0.18, 0.34, 0.12), fur, Vector3(0, 0, -12))
	spike2(Vector3(0.19, 0.97, 0.04), Vector3(0.09, 0.22, 0.08), cream, Vector3(0, 0, -12))
	ball(Vector3(0, 0.72, 0.06), Vector3(0.62, 0.52, 0.52), fur)
	ball2(Vector3(0.12, 0.64, 0.23), Vector3(0.26, 0.2, 0.2), cream)
	eyes(0.16, 0.77, 0.275, 0.1)
	mark(Vector3(0, 0.71, 0.335), Vector3(0.07, 0.05, 0.05), INK)
	mark2(Vector3(0.25, 0.66, 0.21), Vector3(0.12, 0.1, 0.08), Color("e8543a"))
	# Sparking paws
	ball2(Vector3(0.22, 0.4, 0.2), Vector3(0.12, 0.22, 0.12), fur, Vector3(-50, 0, -20))
	ball(Vector3(0, 0.44, 0.32), Vector3(0.18, 0.18, 0.16), bolt)


func _flame_woodpecker() -> void:
	var red := Color("dc3f2c")
	var orange := Color("ff8b26")
	var yellow := Color("ffd23c")
	var wing := Color("4a3542")
	# Tail feathers
	for i in 3:
		leaf_shape(Vector3((i - 1) * 0.1, 0.24, -0.4), Vector3(0.14, 0.06, 0.44), wing if i != 1 else red, Vector3(20, (i - 1) * -18, 0))
	drum2(Vector3(0.11, 0.09, 0.02), Vector3(0.06, 0.18, 0.06), orange)
	ball2(Vector3(0.11, 0.03, 0.08), Vector3(0.16, 0.06, 0.22), orange)
	ball(Vector3(0, 0.42, 0), Vector3(0.54, 0.6, 0.52), red)
	ball(Vector3(0, 0.38, 0.12), Vector3(0.38, 0.46, 0.34), WHITE)
	leaf2(Vector3(0.31, 0.42, -0.06), Vector3(0.16, 0.36, 0.56), wing, Vector3(24, 6, 8))
	leaf2(Vector3(0.37, 0.4, 0.0), Vector3(0.08, 0.16, 0.34), orange, Vector3(24, 6, 8))
	# Head with a crest of fire
	ball(Vector3(0, 0.82, 0.06), Vector3(0.52, 0.48, 0.5), red)
	spike(Vector3(0, 1.16, -0.02), Vector3(0.28, 0.46, 0.28), orange, Vector3(-14, 0, 0))
	spike2(Vector3(0.15, 1.06, -0.03), Vector3(0.2, 0.34, 0.2), orange, Vector3(-14, 0, -26))
	spike(Vector3(0, 1.1, 0.08), Vector3(0.16, 0.32, 0.14), yellow, Vector3(-10, 0, 0))
	mark2(Vector3(0.14, 0.84, 0.21), Vector3(0.2, 0.2, 0.16), WHITE)
	eyes(0.14, 0.85, 0.29, 0.09)
	spike(Vector3(0, 0.77, 0.48), Vector3(0.14, 0.42, 0.14), yellow, Vector3(94, 0, 0))


func _songbird() -> void:
	var blue := Color("4aa3e8")
	var deep := Color("2f6fc0")
	var cream := Color("fff1cf")
	var note := Color("7a4fc9")
	for i in 3:
		leaf_shape(Vector3((i - 1) * 0.08, 0.3, -0.42), Vector3(0.14, 0.06, 0.4), deep, Vector3(28, (i - 1) * -20, 0))
	drum2(Vector3(0.12, 0.08, 0.04), Vector3(0.05, 0.16, 0.05), GOLD)
	ball2(Vector3(0.12, 0.03, 0.1), Vector3(0.16, 0.06, 0.2), GOLD)
	# Round body: head and chest are one ball
	ball(Vector3(0, 0.52, 0), Vector3(0.8, 0.78, 0.74), blue)
	ball(Vector3(0, 0.42, 0.13), Vector3(0.6, 0.56, 0.52), cream)
	leaf2(Vector3(0.44, 0.52, -0.04), Vector3(0.14, 0.34, 0.5), deep, Vector3(-28, 14, -18))
	for i in 3:
		leaf_shape(Vector3((i - 1) * 0.07, 0.96, -0.04), Vector3(0.09, 0.24, 0.09), deep, Vector3(-18, 0, (i - 1) * -28))
	eyes(0.2, 0.67, 0.31, 0.1)
	mark2(Vector3(0.27, 0.56, 0.31), Vector3(0.13, 0.08, 0.06), BLUSH)
	# Open, singing beak
	spike(Vector3(0, 0.63, 0.46), Vector3(0.18, 0.2, 0.1), GOLD, Vector3(70, 0, 0))
	ball(Vector3(0, 0.56, 0.4), Vector3(0.12, 0.08, 0.12), Color("b93f3a"))
	spike(Vector3(0, 0.51, 0.42), Vector3(0.14, 0.14, 0.08), GOLD, Vector3(115, 0, 0))
	# Music notes
	ball(Vector3(0.5, 0.86, 0.16), Vector3(0.17, 0.13, 0.1), note, Vector3(0, 0, 20))
	cube(Vector3(0.565, 1.02, 0.16), Vector3(0.04, 0.32, 0.05), note)
	cube(Vector3(0.62, 1.13, 0.16), Vector3(0.14, 0.08, 0.05), note, Vector3(0, 0, -30))


func _spore_moss() -> void:
	var moss := Color("5f9e3d")
	var moss_light := Color("86c14c")
	var cap := Color("37b3a6")
	var spore := Color("d8f05a")
	ball(Vector3(0, 0.42, 0), Vector3(0.86, 0.8, 0.82), moss)
	# Tufts all around
	for i in 9:
		var a := TAU * i / 9.0
		ball(Vector3(cos(a) * 0.36, 0.16 + 0.05 * (i % 2), sin(a) * 0.34), Vector3(0.28, 0.3, 0.28), moss)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		ball(Vector3(cos(a) * 0.29, 0.68, sin(a) * 0.27 - 0.03), Vector3(0.24, 0.2, 0.24), moss_light)
	eyes(0.16, 0.5, 0.385, 0.11)
	mark2(Vector3(0.27, 0.41, 0.35), Vector3(0.12, 0.08, 0.06), BLUSH)
	mark(Vector3(0, 0.42, 0.41), Vector3(0.09, 0.05, 0.03), INK)
	# Little toadstools
	_toadstool(Vector3(0, 0.76, -0.02), 1.0, cap)
	_toadstool(Vector3(0.3, 0.68, 0.04), 0.6, cap)
	_toadstool(Vector3(-0.29, 0.68, -0.1), 0.7, cap)
	for p: Vector3 in [Vector3(-0.44, 0.88, 0.18), Vector3(0.48, 0.98, 0.1), Vector3(-0.24, 1.2, 0.05)]:
		ball(p, Vector3(0.1, 0.1, 0.1), spore)


func _toadstool(at: Vector3, s: float, cap: Color) -> void:
	drum(at + Vector3(0, 0.12, 0) * s, Vector3(0.14, 0.26, 0.14) * s, WHITE)
	ball(at + Vector3(0, 0.29, 0) * s, Vector3(0.44, 0.28, 0.44) * s, cap)
	mark(at + Vector3(0.08, 0.38, 0.12) * s, Vector3(0.1, 0.07, 0.1) * s, WHITE)
	mark(at + Vector3(-0.12, 0.38, 0.04) * s, Vector3(0.08, 0.06, 0.08) * s, WHITE)


func _shield_spider() -> void:
	var body := Color("6a5aa8")
	var leg := Color("4b3f80")
	# Four bent legs on each side
	for i in 4:
		var a := deg_to_rad(-48.0 + i * 32.0)
		var out := Vector3(cos(a), 0, sin(a))
		var knee := out * 0.52 + Vector3(0, 0.5, 0)
		var foot := out * 0.76 + Vector3(0, 0.04, 0)
		limb(Vector3(0, 0.34, 0) + out * 0.2, knee, 0.1, leg)
		limb(knee, foot, 0.08, leg)
		var flip := Vector3(-1, 1, 1)
		limb(Vector3(0, 0.34, 0) + out * flip * 0.2, knee * flip, 0.1, leg)
		limb(knee * flip, foot * flip, 0.08, leg)
	# Shield carried as a back plate
	ball(Vector3(0, 0.48, -0.2), Vector3(0.7, 0.62, 0.66), body)
	drum(Vector3(0, 0.72, -0.18), Vector3(0.72, 0.12, 0.72), GOLD, Vector3(28, 0, 0))
	drum(Vector3(0, 0.76, -0.16), Vector3(0.58, 0.12, 0.58), Color("3f78c4"), Vector3(28, 0, 0))
	cube(Vector3(0, 0.81, -0.135), Vector3(0.1, 0.08, 0.44), WHITE, Vector3(28, 0, 0))
	cube(Vector3(0, 0.81, -0.135), Vector3(0.4, 0.08, 0.1), WHITE, Vector3(28, 0, 0))
	# Face
	ball(Vector3(0, 0.4, 0.26), Vector3(0.54, 0.46, 0.44), body)
	eyes(0.12, 0.45, 0.45, 0.12)
	eyes(0.21, 0.56, 0.36, 0.07)
	spike2(Vector3(0.07, 0.25, 0.44), Vector3(0.07, 0.13, 0.07), WHITE, Vector3(170, 0, 0))


func _bomb_toad() -> void:
	var skin := Color("a08a3c")
	var wart := Color("7a6a2c")
	var belly := Color("ecdc9c")
	ball2(Vector3(0.38, 0.18, -0.06), Vector3(0.36, 0.36, 0.52), skin, Vector3(0, 18, 0))
	ball2(Vector3(0.38, 0.05, 0.2), Vector3(0.28, 0.1, 0.28), wart)
	ball(Vector3(0, 0.36, 0), Vector3(0.88, 0.68, 0.78), skin)
	ball(Vector3(0, 0.29, 0.14), Vector3(0.68, 0.5, 0.58), belly)
	ball2(Vector3(0.2, 0.06, 0.38), Vector3(0.22, 0.12, 0.22), skin)
	ball(Vector3(0, 0.55, 0.14), Vector3(0.78, 0.38, 0.54), skin)
	# Sleepy eyes under heavy lids
	ball2(Vector3(0.23, 0.72, 0.2), Vector3(0.26, 0.24, 0.24), Color("ffd84a"))
	ball2(Vector3(0.23, 0.77, 0.18), Vector3(0.29, 0.18, 0.27), skin)
	mark2(Vector3(0.23, 0.7, 0.31), Vector3(0.09, 0.09, 0.05), INK)
	mark(Vector3(0, 0.51, 0.405), Vector3(0.5, 0.03, 0.04), INK)
	mark2(Vector3(0.36, 0.48, 0.16), Vector3(0.12, 0.12, 0.12), wart)
	mark2(Vector3(0.31, 0.57, 0.31), Vector3(0.09, 0.08, 0.08), wart)
	# Bomb on its back
	ball(Vector3(0, 0.88, -0.2), Vector3(0.62, 0.62, 0.62), Color("3b4152"))
	mark(Vector3(-0.13, 1.06, -0.02), Vector3(0.14, 0.1, 0.08), Color("8d97ad"), Vector3(-45, 0, 20))
	drum(Vector3(0.06, 1.19, -0.2), Vector3(0.2, 0.1, 0.2), STEEL_DARK, Vector3(0, 0, -12))
	tail([Vector3(0.07, 1.24, -0.2), Vector3(0.12, 1.32, -0.2), Vector3(0.2, 1.34, -0.18)], 0.05, 0.05, Color("d8b27a"))
	ball(Vector3(0.24, 1.36, -0.16), Vector3(0.17, 0.17, 0.17), Color("ff7a2a"))
	mark(Vector3(0.24, 1.38, -0.1), Vector3(0.09, 0.09, 0.09), Color("ffe667"))


func _thorn_hedgehog() -> void:
	var quill := Color("7b5138")
	var tip := Color("f0d9a8")
	var skin := Color("f0c48c")
	ball2(Vector3(0.2, 0.07, 0.24), Vector3(0.2, 0.14, 0.26), skin)
	ball2(Vector3(0.24, 0.07, -0.16), Vector3(0.2, 0.14, 0.24), skin)
	ball(Vector3(0, 0.42, -0.06), Vector3(0.82, 0.74, 0.8), quill)
	# Rows of quills fanning out from the back
	for row in 4:
		var tilt := 18.0 + row * 27.0          # angle away from straight up
		var count := 5 + row * 2
		for i in count:
			var turn := lerpf(-130.0, 130.0, float(i) / (count - 1)) + 180.0
			var dir := Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(tilt)).rotated(Vector3.UP, deg_to_rad(turn))
			var base := Vector3(0, 0.42, -0.06) + dir * 0.3
			stick(base, base + dir * 0.36, 0.16, quill)
			stick(base + dir * 0.22, base + dir * 0.37, 0.075, tip)
	# Face
	ball(Vector3(0, 0.38, 0.2), Vector3(0.6, 0.52, 0.46), skin)
	ball2(Vector3(0.25, 0.6, 0.18), Vector3(0.16, 0.16, 0.1), skin)
	ball(Vector3(0, 0.36, 0.42), Vector3(0.22, 0.18, 0.2), skin)
	mark(Vector3(0, 0.41, 0.52), Vector3(0.1, 0.09, 0.08), INK)
	eyes(0.15, 0.46, 0.385, 0.095)
	mark2(Vector3(0.2, 0.36, 0.385), Vector3(0.11, 0.07, 0.05), BLUSH)


func _drum_beaver() -> void:
	var fur := Color("96592f")
	var cream := Color("e8bd86")
	var drum_red := Color("d8443a")
	ball(Vector3(0.0, 0.12, -0.46), Vector3(0.42, 0.1, 0.5), Color("5d3a26"), Vector3(14, 0, 0))
	ball2(Vector3(0.2, 0.06, 0.16), Vector3(0.24, 0.13, 0.32), Color("5d3a26"))
	ball(Vector3(0, 0.4, -0.04), Vector3(0.7, 0.72, 0.6), fur)
	# Head
	ball2(Vector3(0.23, 1.03, -0.02), Vector3(0.18, 0.18, 0.1), fur)
	ball(Vector3(0, 0.82, 0.02), Vector3(0.64, 0.52, 0.52), fur)
	ball2(Vector3(0.09, 0.74, 0.23), Vector3(0.24, 0.2, 0.18), cream)
	mark(Vector3(0, 0.81, 0.3), Vector3(0.14, 0.1, 0.1), INK)
	cube2(Vector3(0.04, 0.64, 0.285), Vector3(0.075, 0.12, 0.05), WHITE)
	eyes(0.17, 0.87, 0.23, 0.09)
	# Drum on the belly
	drum(Vector3(0, 0.34, 0.34), Vector3(0.58, 0.32, 0.5), drum_red, Vector3(18, 0, 0))
	drum(Vector3(0, 0.22, 0.3), Vector3(0.62, 0.07, 0.54), GOLD, Vector3(18, 0, 0))
	drum(Vector3(0, 0.46, 0.38), Vector3(0.62, 0.08, 0.54), GOLD, Vector3(18, 0, 0))
	drum(Vector3(0, 0.495, 0.39), Vector3(0.5, 0.06, 0.43), WHITE, Vector3(18, 0, 0))
	# Drumsticks, one up and one down
	ball2(Vector3(0.38, 0.54, 0.16), Vector3(0.18, 0.28, 0.2), fur, Vector3(-40, 0, 20))
	stick(Vector3(0.4, 0.6, 0.24), Vector3(0.24, 0.86, 0.44), 0.055, cream, 1.0)
	ball(Vector3(0.23, 0.87, 0.45), Vector3(0.12, 0.12, 0.12), cream)
	stick(Vector3(-0.4, 0.6, 0.24), Vector3(-0.12, 0.6, 0.5), 0.055, cream, 1.0)
	ball(Vector3(-0.11, 0.6, 0.51), Vector3(0.12, 0.12, 0.12), cream)


func _thunder_moth() -> void:
	var fur := Color("8a63d2")
	var wing := Color("5b3da6")
	var light := Color("c9b2ff")
	var bolt := Color("ffe23d")
	# Wings spread towards the camera, with lightning-yellow eye spots
	ball2(Vector3(0.44, 0.76, -0.1), Vector3(0.66, 0.07, 0.5), wing, Vector3(48, -8, 22))
	mark2(Vector3(0.46, 0.79, -0.06), Vector3(0.42, 0.07, 0.3), light, Vector3(48, -8, 22))
	mark2(Vector3(0.48, 0.82, -0.02), Vector3(0.2, 0.07, 0.17), bolt, Vector3(48, -8, 22))
	ball2(Vector3(0.34, 0.34, -0.06), Vector3(0.44, 0.07, 0.4), wing, Vector3(56, 0, -22))
	mark2(Vector3(0.36, 0.36, -0.02), Vector3(0.2, 0.07, 0.18), bolt, Vector3(56, 0, -22))
	# Striped, fuzzy body
	ball(Vector3(0, 0.2, 0.04), Vector3(0.26, 0.4, 0.26), bolt)
	ball(Vector3(0, 0.27, 0.05), Vector3(0.33, 0.12, 0.32), wing)
	ball(Vector3(0, 0.47, 0.06), Vector3(0.44, 0.34, 0.4), light)
	ball(Vector3(0, 0.76, 0.1), Vector3(0.52, 0.46, 0.46), fur)
	eyes(0.13, 0.78, 0.31, 0.11)
	mark2(Vector3(0.19, 0.69, 0.28), Vector3(0.1, 0.06, 0.05), BLUSH)
	# Feathered antennae
	leaf2(Vector3(0.18, 1.08, 0.08), Vector3(0.12, 0.38, 0.07), bolt, Vector3(0, 0, -32))
