extends CharacterBody3D
class_name Unit

# --- Enums ---
enum UnitType {
	VINE_GOLEM, TORTOISE_KNIGHT, MOLE_SOLDIER,
	ROCK_MONKEY, POISON_FROG, SEED_FAIRY,
	LIGHTNING_SQUIRREL, FLAME_WOODPECKER,
	SONGBIRD, SPORE_MOSS,
	SHIELD_SPIDER, BOMB_TOAD,
	# 신규 3종 (PRD §3.2 추가)
	THORN_HEDGEHOG, DRUM_BEAVER, THUNDER_MOTH
}
enum Tag { NATURE, GUARDIAN, POISON, CHAIN, MUSIC, BEAST }

const BASE_SCALE: float = 1.5   # 기본 크기 배율 (터치/가시성 개선)

# --- Unit Data (per-type base stats) ---
const UNIT_DATA: Dictionary = {
	UnitType.VINE_GOLEM:         { "name": "덩굴 골렘",       "tags": [Tag.NATURE, Tag.GUARDIAN], "hp": 200.0, "damage": 22.0, "range": 2.5, "speed": 0.8, "cost": 10 },
	UnitType.TORTOISE_KNIGHT:    { "name": "거북 기사",        "tags": [Tag.GUARDIAN, Tag.NATURE], "hp": 300.0, "damage": 15.0, "range": 2.0, "speed": 0.6, "cost": 12 },
	UnitType.MOLE_SOLDIER:       { "name": "두더지 병사",      "tags": [Tag.NATURE, Tag.BEAST],    "hp": 120.0, "damage": 18.0, "range": 2.5, "speed": 1.0, "cost":  8 },
	UnitType.ROCK_MONKEY:        { "name": "돌 던지는 원숭이", "tags": [Tag.BEAST, Tag.CHAIN],     "hp": 100.0, "damage": 25.0, "range": 5.0, "speed": 1.0, "cost": 10 },
	UnitType.POISON_FROG:        { "name": "독 개구리",        "tags": [Tag.POISON, Tag.BEAST],    "hp":  90.0, "damage": 10.0, "range": 6.0, "speed": 1.2, "cost":  8 },
	UnitType.SEED_FAIRY:         { "name": "씨앗 요정",        "tags": [Tag.NATURE, Tag.POISON],   "hp":  70.0, "damage":  8.0, "range": 7.0, "speed": 0.8, "cost": 10 },
	UnitType.LIGHTNING_SQUIRREL: { "name": "번개 다람쥐",      "tags": [Tag.CHAIN, Tag.BEAST],     "hp":  80.0, "damage": 18.0, "range": 7.0, "speed": 2.0, "cost": 10 },
	UnitType.FLAME_WOODPECKER:   { "name": "화염 딱따구리",    "tags": [Tag.CHAIN],                "hp":  75.0, "damage": 12.0, "range": 8.0, "speed": 3.0, "cost": 10 },
	UnitType.SONGBIRD:           { "name": "노래하는 새",      "tags": [Tag.MUSIC],                "hp":  60.0, "damage":  0.0, "range": 5.0, "speed": 0.0, "cost": 12 },
	UnitType.SPORE_MOSS:         { "name": "포자 이끼 구체",   "tags": [Tag.POISON, Tag.NATURE],   "hp":  80.0, "damage":  8.0, "range": 4.0, "speed": 0.0, "cost": 10 },
	UnitType.SHIELD_SPIDER:      { "name": "방패 거미",        "tags": [Tag.GUARDIAN, Tag.POISON], "hp": 110.0, "damage": 10.0, "range": 6.0, "speed": 1.5, "cost": 10 },
	UnitType.BOMB_TOAD:          { "name": "폭탄 두꺼비",      "tags": [Tag.BEAST, Tag.CHAIN],     "hp": 100.0, "damage": 20.0, "range": 5.0, "speed": 0.7, "cost": 12 },
	# 신규 3종
	UnitType.THORN_HEDGEHOG:     { "name": "가시 고슴도치",    "tags": [Tag.BEAST, Tag.GUARDIAN],  "hp": 140.0, "damage": 14.0, "range": 2.2, "speed": 0.9, "cost":  8 },
	UnitType.DRUM_BEAVER:        { "name": "드럼 비버",        "tags": [Tag.MUSIC, Tag.GUARDIAN],  "hp": 100.0, "damage":  8.0, "range": 5.0, "speed": 0.6, "cost": 12 },
	UnitType.THUNDER_MOTH:       { "name": "번개 나방",        "tags": [Tag.CHAIN, Tag.NATURE],    "hp":  85.0, "damage": 20.0, "range": 6.5, "speed": 1.4, "cost": 12 },
}



# Real GLB models — add entries when 3D assets are ready
const UNIT_MODELS: Dictionary = {
	# UnitType.VINE_GOLEM: "res://assets/models/unit-vine-golem.glb",
}

# --- Exported ---
@export var unit_type: UnitType = UnitType.VINE_GOLEM
@export_range(1, 3) var stars: int = 1
@export var projectile_scene: PackedScene

@export_group("Model")
@export var outline_scale: float = 1.06
@export var outline_color: Color = Color(1.0, 0.88, 0.0)

# --- Derived stats (set by setup_unit) ---
var unit_name: String = ""
var tags: Array = []
var max_health: float = 100.0
var current_health: float = 100.0
var attack_damage: float = 10.0
var attack_range: float = 5.0
var attack_speed: float = 1.0
var base_max_health: float = 100.0  # post-SkillTree, pre-synergy baseline

# --- State ---
var is_dragging: bool = false
var attack_timer: float = 0.0
var target: Node3D = null
var attack_count: int = 0

# --- Special timers (Songbird / Spore Moss / Bomb Toad) ---
var _special_timer: float = 0.0
var _gold_timer: float = 0.0

# --- Synergy buffs ---
var damage_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var has_nature_slow: bool = false
var has_chain_synergy: bool = false
var poison_damage_mult: float = 1.0
var had_guardian_synergy: bool = false

# --- Nodes ---
@onready var sprite: Sprite3D = $Sprite3D
@onready var selection_sprite: Sprite3D = $SelectionSprite
@onready var detection_area: Area3D = $DetectionArea

var _model_node: Node = null
var _outline_nodes: Array[MeshInstance3D] = []


func _ready() -> void:
	setup_unit()
	apply_skill_tree_buffs()
	apply_relic_buffs()
	add_to_group("Unit")
	_load_model()
	_update_detection_radius()
	GameEvents.synergy_updated.connect(_on_synergy_updated)


func setup_unit() -> void:
	var data: Dictionary = UNIT_DATA[unit_type]
	unit_name = data["name"]
	tags = (data["tags"] as Array).duplicate()
	var star_mult := 1.0 + (stars - 1) * 0.5
	max_health = data["hp"] * star_mult
	base_max_health = max_health
	current_health = max_health
	attack_damage = data["damage"] * star_mult
	attack_range = data["range"]
	attack_speed = data["speed"]
	var s := star_mult * BASE_SCALE
	scale = Vector3(s, s, s)


func apply_skill_tree_buffs() -> void:
	attack_damage *= SkillTree.get_damage_multiplier(tags)
	attack_speed *= SkillTree.get_attack_speed_multiplier(tags)
	attack_range *= SkillTree.get_range_multiplier(tags)


func apply_relic_buffs() -> void:
	attack_damage *= RelicManager.get_attack_damage_mult()
	attack_speed *= RelicManager.get_speed_mult()
	attack_range += RelicManager.get_range_bonus()


func _update_detection_radius() -> void:
	if not detection_area:
		return
	var shape_node := detection_area.get_child(0) as CollisionShape3D
	if shape_node:
		var sphere := SphereShape3D.new()
		sphere.radius = max(attack_range + 2.0, 5.0)
		shape_node.shape = sphere


# ── Model Loading ─────────────────────────────────────────────────────────────

func _load_model() -> void:
	if UNIT_MODELS.has(unit_type):
		var path: String = UNIT_MODELS[unit_type]
		if ResourceLoader.exists(path):
			var inst := (load(path) as PackedScene).instantiate()
			_model_node = inst
			add_child(inst)
			_fix_model_transparency(inst)
			sprite.hide()
			return
	# Fall back to primitive mesh builder
	var mesh_root := UnitMeshBuilder.build(int(unit_type))
	_model_node = mesh_root
	add_child(mesh_root)
	sprite.hide()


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
				var smat := mat as StandardMaterial3D
				smat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				var c: Color = smat.albedo_color
				c.a = 1.0
				smat.albedo_color = c


func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, result)


# ── Selection / Outline ───────────────────────────────────────────────────────

func set_selected(is_selected: bool) -> void:
	if _model_node:
		_set_outline(is_selected)
	else:
		selection_sprite.visible = is_selected


func _set_outline(show: bool) -> void:
	for node in _outline_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_outline_nodes.clear()
	if not show or not _model_node:
		return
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


# ── Economy ───────────────────────────────────────────────────────────────────

func sell() -> void:
	var cost: int = UNIT_DATA[unit_type]["cost"]
	var total := cost * pow(3, stars - 1)
	GameEvents.gold_earned.emit(int(total * RelicManager.get_sell_refund_rate()))
	die()


# ── Star Upgrade ──────────────────────────────────────────────────────────────

func upgrade_star() -> void:
	if stars < 3:
		stars += 1
		setup_unit()
		apply_skill_tree_buffs()
		apply_relic_buffs()
		var tween := create_tween()
		tween.tween_property(self, "scale", scale * 1.5, 0.1)
		tween.tween_property(self, "scale", scale, 0.1)


# ── Synergy ───────────────────────────────────────────────────────────────────

func _on_synergy_updated(synergies: Dictionary) -> void:
	var thresh: int = SkillTree.get_synergy_threshold()

	# 각 태그별 유닛 수 추출
	var beast_count:    int = int((synergies.get(Tag.BEAST,    {}) as Dictionary).get("count", 0))
	var nature_count:   int = int((synergies.get(Tag.NATURE,   {}) as Dictionary).get("count", 0))
	var chain_count:    int = int((synergies.get(Tag.CHAIN,    {}) as Dictionary).get("count", 0))
	var poison_count:   int = int((synergies.get(Tag.POISON,   {}) as Dictionary).get("count", 0))
	var music_count:    int = int((synergies.get(Tag.MUSIC,    {}) as Dictionary).get("count", 0))
	var guardian_count: int = int((synergies.get(Tag.GUARDIAN, {}) as Dictionary).get("count", 0))

	# BEAST (2+): +25% attack damage for all units
	damage_multiplier = 1.25 if beast_count >= thresh else 1.0

	# NATURE (2+): attacks apply slow
	has_nature_slow = nature_count >= thresh

	# CHAIN (2+): chain/pierce hits 1 more target
	has_chain_synergy = chain_count >= thresh

	# POISON (2+): +50% poison damage
	poison_damage_mult = 1.5 if poison_count >= thresh else 1.0

	# MUSIC (1+): +30% attack speed (+music_power bonus) for all units
	speed_multiplier = (1.30 + SkillTree.get_music_speed_bonus()) if music_count >= 1 else 1.0

	# GUARDIAN (2+): +30% 공격력 (수호 태그 유닛만)
	var guardian_active: bool = guardian_count >= thresh
	had_guardian_synergy = guardian_active


# ── Physics / AI Loop ─────────────────────────────────────────────────────────

func _physics_process(delta: float) -> void:
	if is_dragging:
		return

	# Support units with no standard attack loop
	match unit_type:
		UnitType.SONGBIRD:
			# Existence triggers MUSIC synergy; no direct action needed
			return
		UnitType.DRUM_BEAVER:
			# Existence triggers MUSIC synergy; also periodic drum AoE slow
			_special_timer += delta
			if _special_timer >= 6.0:
				_special_timer = 0.0
				_drum_beat_slow()
			return
		UnitType.SPORE_MOSS:
			_special_timer += delta
			_gold_timer += delta
			if _special_timer >= 1.5:
				_special_timer = 0.0
				_spore_attack()
			if _gold_timer >= 10.0:
				_gold_timer = 0.0
				GameEvents.gold_earned.emit(1)
			return

	# Bomb Toad: periodic mega explosion in addition to normal attacks
	if unit_type == UnitType.BOMB_TOAD:
		_special_timer += delta
		if _special_timer >= 8.0:
			_special_timer = 0.0
			_bomb_mega_blast()

	# Standard attack loop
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


func _spore_attack() -> void:
	var bodies := detection_area.get_overlapping_bodies()
	var pdmg := attack_damage * damage_multiplier * poison_damage_mult
	for body in bodies:
		if not body.is_in_group("Enemy"):
			continue
		var e: Node = body if body.has_method("apply_poison") else body.get_parent()
		if e.has_method("apply_poison"):
			e.apply_poison(pdmg, 2.0)


func _drum_beat_slow() -> void:
	# 드럼 비버: 6초마다 주변 범위 내 모든 적에게 AoE slow
	var bodies := detection_area.get_overlapping_bodies()
	for body in bodies:
		if not body.is_in_group("Enemy"):
			continue
		var e: Node = body if body.has_method("apply_slow") else body.get_parent()
		if e.has_method("apply_slow"):
			e.apply_slow(0.45, 2.5)


func _bomb_mega_blast() -> void:
	var bodies := detection_area.get_overlapping_bodies()
	var mega := attack_damage * damage_multiplier * 3.0
	for body in bodies:
		if not body.is_in_group("Enemy"):
			continue
		var e: Node = body if body.has_method("take_damage") else body.get_parent()
		if e.has_method("take_damage"):
			e.take_damage(mega)


func _face_target(delta: float) -> void:
	var dir := target.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		return
	var target_angle := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_angle, delta * 10.0)


func find_target() -> void:
	var bodies := detection_area.get_overlapping_bodies()
	var closest := 1000.0
	var best: Node3D = null
	for body in bodies:
		if body.is_in_group("Enemy"):
			var d := global_position.distance_to(body.global_position)
			if d < closest:
				closest = d
				best = body
	target = best


# ── Attack Logic ──────────────────────────────────────────────────────────────

func perform_attack() -> void:
	if not is_instance_valid(target):
		return
	var enemy_node: Node = target
	if not target.has_method("take_damage") and target.get_parent().has_method("take_damage"):
		enemy_node = target.get_parent()

	var final_damage := attack_damage * damage_multiplier
	attack_count += 1

	# GUARDIAN 시너지: +30% 공격력 (수호 태그 유닛만)
	if had_guardian_synergy and Tag.GUARDIAN in tags:
		final_damage *= 1.30

	# Beast crit (beast_crit skill unlocked)
	if Tag.BEAST in tags and SkillTree.is_unlocked("beast_crit") and randf() < 0.20:
		final_damage *= 2.0

	# Relic: fury_beast (+35% when HP < 50%, BEAST units)
	if RelicManager.has("fury_beast") and Tag.BEAST in tags and current_health < max_health * 0.5:
		final_damage *= 1.35
	# Relic: sword_infinite (배치 유닛 수 × 5%, max +60%)
	if RelicManager.has("sword_infinite"):
		var unit_count := get_tree().get_nodes_in_group("Unit").size()
		final_damage *= 1.0 + min(unit_count * 0.05, 0.60)
	# Relic: crown_fate (유물 수 × 4%, max +40%)
	if RelicManager.has("crown_fate"):
		final_damage *= 1.0 + min(RelicManager.count() * 0.04, 0.40)
	# Relic: resonance_chain (+15% for CHAIN units)
	if RelicManager.has("resonance_chain") and Tag.CHAIN in tags:
		final_damage *= 1.15

	match unit_type:
		UnitType.VINE_GOLEM:
			# Melee — always applies slow (unique ability)
			_melee_hit(enemy_node, final_damage)
			if enemy_node.has_method("apply_slow"):
				enemy_node.apply_slow(0.5 if not SkillTree.is_unlocked("nature_slow") else 0.7, 2.0)

		UnitType.TORTOISE_KNIGHT:
			# Melee — no special, but very high HP
			_melee_hit(enemy_node, final_damage)
			if has_nature_slow and enemy_node.has_method("apply_slow"):
				enemy_node.apply_slow(0.5 if not SkillTree.is_unlocked("nature_slow") else 0.7, 2.0)

		UnitType.MOLE_SOLDIER:
			# Ground slam: hits all enemies inside detection area for 75%
			var bodies := detection_area.get_overlapping_bodies()
			for body in bodies:
				if not body.is_in_group("Enemy"):
					continue
				var e: Node = body if body.has_method("take_damage") else body.get_parent()
				if e.has_method("take_damage"):
					e.take_damage(final_damage * 0.75)
					if has_nature_slow and e.has_method("apply_slow"):
						e.apply_slow(0.5, 2.0)

		UnitType.ROCK_MONKEY:
			# Ranged throw + 60% AoE splash around target
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj and has_nature_slow:
				proj.set_meta("apply_slow", true)
			_aoe_around(enemy_node, final_damage * 0.6, 3.0)

		UnitType.POISON_FROG:
			# Ranged projectile — always poisons
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				proj.set_meta("apply_poison", true)
				proj.set_meta("poison_damage", final_damage * 0.4 * poison_damage_mult)

		UnitType.SEED_FAIRY:
			# Ranged projectile — strong slow
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				proj.set_meta("apply_slow", true)
				proj.set_meta("slow_factor", 0.35)
				proj.set_meta("slow_duration", 3.5)
				if SkillTree.is_unlocked("poison_dot") and randf() < 0.20:
					proj.set_meta("apply_poison", true)
					proj.set_meta("poison_damage", final_damage * 0.3 * poison_damage_mult)

		UnitType.LIGHTNING_SQUIRREL:
			# Ranged — chain lightning (pierce_count = chain targets)
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				var chain := 1 + (1 if has_chain_synergy else 0)
				proj.pierce_count = max(proj.pierce_count, chain)
				if has_nature_slow:
					proj.set_meta("apply_slow", true)

		UnitType.FLAME_WOODPECKER:
			# Ranged — very fast, chain synergy adds pierce
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				if has_chain_synergy:
					proj.pierce_count = max(proj.pierce_count, 1)
				if has_nature_slow:
					proj.set_meta("apply_slow", true)

		UnitType.SHIELD_SPIDER:
			# Ranged — heavy web slow + light poison
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				proj.set_meta("apply_slow", true)
				proj.set_meta("slow_factor", 0.3)
				proj.set_meta("slow_duration", 4.0)
				proj.set_meta("apply_poison", true)
				proj.set_meta("poison_damage", final_damage * 0.2 * poison_damage_mult)

		UnitType.BOMB_TOAD:
			# Ranged + 70% AoE blast around target
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj and has_nature_slow:
				proj.set_meta("apply_slow", true)
			_aoe_around(enemy_node, final_damage * 0.7, 3.0)

		UnitType.THORN_HEDGEHOG:
			# Melee + thorn counter-hit: deals 40% bonus to all enemies in melee range
			_melee_hit(enemy_node, final_damage)
			_aoe_around(enemy_node, final_damage * 0.4, 2.5)
			if has_nature_slow and enemy_node.has_method("apply_slow"):
				enemy_node.apply_slow(0.4, 1.5)

		UnitType.THUNDER_MOTH:
			# Ranged chain — pierce_count=2, NATURE synergy adds slow
			var proj := _spawn_projectile(enemy_node, final_damage)
			if proj:
				var chain := 2 + (1 if has_chain_synergy else 0)
				proj.pierce_count = max(proj.pierce_count, chain)
				if has_nature_slow:
					proj.set_meta("apply_slow", true)

	attack_timer = 1.0 / (attack_speed * speed_multiplier)

	# Relic: rune_explosion (공격 착탄 시 반경 1m AoE 20%)
	if RelicManager.has("rune_explosion") and is_instance_valid(enemy_node):
		_aoe_around(enemy_node, attack_damage * damage_multiplier * 0.20, 1.0)

	# Guardian thorns: AoE splash for all GUARDIAN-tagged units (guardian_thorns skill)
	if Tag.GUARDIAN in tags and SkillTree.is_unlocked("guardian_thorns") and is_instance_valid(enemy_node):
		_aoe_around(enemy_node, final_damage * 0.30, 2.5)


func _melee_hit(enemy_node: Node3D, dmg: float) -> void:
	if is_instance_valid(enemy_node) and enemy_node.has_method("take_damage"):
		enemy_node.take_damage(dmg)


func _spawn_projectile(enemy_node: Node3D, dmg: float) -> Node3D:
	if not projectile_scene:
		return null
	var proj := projectile_scene.instantiate()
	get_tree().root.add_child(proj)
	proj.global_position = global_position + Vector3(0, 0.5, 0)
	proj.setup(enemy_node, dmg)
	# Apply SkillTree pierce for chain-tagged units
	var pierce := SkillTree.get_pierce_count(tags)
	if pierce > 0:
		proj.pierce_count = pierce
	return proj


func _aoe_around(center: Node3D, dmg: float, radius: float) -> void:
	var all_enemies := get_tree().get_nodes_in_group("Enemy")
	for e_body in all_enemies:
		if not is_instance_valid(e_body):
			continue
		var e: Node = e_body if e_body.has_method("take_damage") else e_body.get_parent()
		if e == center:
			continue
		if center.global_position.distance_to(e_body.global_position) <= radius:
			if e.has_method("take_damage"):
				e.take_damage(dmg)


# ── Health / Death ────────────────────────────────────────────────────────────

func take_damage(amount: float) -> void:
	current_health -= amount
	if current_health <= 0:
		die()


func die() -> void:
	# Relic: oath_steel (수호 유닛 사망 → 주변 아군 공격력 +25%, 5초)
	if RelicManager.has("oath_steel") and Tag.GUARDIAN in tags:
		RelicManager.trigger_oath_steel(global_position)
	# Relic: poison_compendium (독 유닛 사망 → 주변 2m 적에게 독 전이)
	if RelicManager.has("poison_compendium") and Tag.POISON in tags:
		_poison_aoe_on_death()
	queue_free()
	get_tree().process_frame.connect(func(): UnitManager.update_synergies(), CONNECT_ONE_SHOT)


func _poison_aoe_on_death() -> void:
	var all_enemies := get_tree().get_nodes_in_group("Enemy")
	var pdmg := attack_damage * 4.0
	for e_body in all_enemies:
		if not is_instance_valid(e_body):
			continue
		if global_position.distance_to(e_body.global_position) <= 2.0:
			var e: Node = e_body if e_body.has_method("apply_poison") else e_body.get_parent()
			if e.has_method("apply_poison"):
				e.apply_poison(pdmg, 3.0)
