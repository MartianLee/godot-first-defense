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

const MAX_TURN: float = deg_to_rad(65.0)  # 카메라를 등지지 않는 최대 회전
const FLYING_UNITS: Array = [UnitType.SEED_FAIRY, UnitType.THUNDER_MOTH]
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
# --- Exported ---
@export var unit_type: UnitType = UnitType.VINE_GOLEM
@export_range(1, 3) var stars: int = 1
@export var projectile_scene: PackedScene

@export_group("Model")
@export var outline_width: float = 0.07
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

# --- Economy ---
var invested_gold: int = -1          # gold paid for this unit incl. merged copies (-1 = list price)
var is_mirror_clone: bool = false    # temporary relic clone: no selling, merging or slot use

# --- Timed damage buffs: buff id -> multiplier ---
var _damage_buffs: Dictionary = {}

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

var _model_node: Node3D = null
var _anim_time: float = randf() * TAU  # random phase, so units do not breathe in step
var _attack_anim: float = 0.0          # 1 at the moment of attack, falls to 0
var _outline_node: MeshInstance3D = null


func _ready() -> void:
	setup_unit()
	if invested_gold < 0:
		invested_gold = int(UNIT_DATA[unit_type]["cost"] * pow(3, stars - 1))
	add_to_group("Unit")
	_load_model()
	GameEvents.synergy_updated.connect(_on_synergy_updated)
	GameEvents.relic_obtained.connect(func(_id: String): recalculate_stats())


func setup_unit() -> void:
	var data: Dictionary = UNIT_DATA[unit_type]
	unit_name = data["name"]
	tags = (data["tags"] as Array).duplicate()
	var star_mult := _star_multiplier()
	max_health = data["hp"] * star_mult
	base_max_health = max_health
	current_health = max_health
	scale = Vector3.ONE * star_mult * BASE_SCALE
	recalculate_stats()


func _star_multiplier() -> float:
	return 1.0 + (stars - 1) * 0.5


## Rebuild attack stats from base data and every active modifier.
## Call whenever a relic, synergy, star level or timed buff changes.
func recalculate_stats() -> void:
	var data: Dictionary = UNIT_DATA[unit_type]
	attack_damage = data["damage"] * _star_multiplier() \
		* SkillTree.get_damage_multiplier(tags) * RelicManager.get_attack_damage_mult()
	for id in _damage_buffs:
		attack_damage *= _damage_buffs[id]
	attack_speed = data["speed"] * SkillTree.get_attack_speed_multiplier(tags) * RelicManager.get_speed_mult()
	attack_range = data["range"] * SkillTree.get_range_multiplier(tags) + RelicManager.get_range_bonus()
	_update_detection_radius()


## Reach of self-centred area attacks in world units (0 = unit has none).
## Independent of the visual scale, so it does not grow with the star level.
func get_area_radius() -> float:
	if unit_type in [UnitType.MOLE_SOLDIER, UnitType.BOMB_TOAD, UnitType.SPORE_MOSS, UnitType.DRUM_BEAVER]:
		return maxf(attack_range + 2.0, 5.0)
	return 0.0


func set_damage_buff(id: String, multiplier: float) -> void:
	_damage_buffs[id] = multiplier
	recalculate_stats()


func clear_damage_buff(id: String) -> void:
	if _damage_buffs.erase(id):
		recalculate_stats()


## Speed multiplier applied by NATURE slows (0.3 = 70% slower).
func _nature_slow_factor() -> float:
	return 0.3 if SkillTree.is_unlocked("nature_slow") else 0.5


## The detection area only has to cover attack_range. The unit is scaled up with
## its star level, so divide that out to keep the radius in world units.
func _update_detection_radius() -> void:
	if not detection_area:
		return
	var shape_node := detection_area.get_child(0) as CollisionShape3D
	if shape_node:
		var sphere := SphereShape3D.new()
		sphere.radius = (attack_range + 1.0) / (_star_multiplier() * BASE_SCALE)
		shape_node.shape = sphere


# ── Model Loading ─────────────────────────────────────────────────────────────

func _load_model() -> void:
	_model_node = UnitMeshBuilder.build(unit_type)
	add_child(_model_node)
	sprite.hide()


# ── Selection / Outline ───────────────────────────────────────────────────────

func set_selected(is_selected: bool) -> void:
	if _model_node:
		_set_outline(is_selected)
	else:
		selection_sprite.visible = is_selected


## Yellow line around the whole figure. The body is drawn with stencil-writing
## materials meanwhile, which keeps the line off its own face.
func _set_outline(show: bool) -> void:
	if is_instance_valid(_outline_node):
		if show:
			return
		var old_body := _outline_node.get_parent() as MeshInstance3D
		for i in old_body.mesh.get_surface_count():
			old_body.set_surface_override_material(i, null)
		_outline_node.free()
		return
	if not show:
		return
	var body := _model_node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	for i in body.mesh.get_surface_count():
		body.set_surface_override_material(i, CartoonMesh.masked(body.mesh.surface_get_material(i)))
	_outline_node = MeshInstance3D.new()
	_outline_node.mesh = body.mesh
	_outline_node.material_override = CartoonMesh.silhouette_material(outline_color, outline_width)
	_outline_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(_outline_node)


# ── Economy ───────────────────────────────────────────────────────────────────

func sell() -> void:
	if is_mirror_clone:
		return
	GameEvents.gold_earned.emit(get_sell_value())
	die()


func get_sell_value() -> int:
	return int(invested_gold * RelicManager.get_sell_refund_rate())


# ── Star Upgrade ──────────────────────────────────────────────────────────────

func upgrade_star() -> void:
	if stars < 3:
		stars += 1
		setup_unit()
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

	# Some relics depend on active synergies (chord_sky)
	recalculate_stats()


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
	_play_attack()
	for e in _enemies_near(global_position, get_area_radius()):
		e.apply_poison(attack_damage * damage_multiplier * poison_damage_mult, 2.0)


func _drum_beat_slow() -> void:
	_play_attack()
	# 드럼 비버: 6초마다 광역 반경 내 모든 적에게 AoE slow
	for e in _enemies_near(global_position, get_area_radius()):
		e.apply_slow(0.45, 2.5)


func _bomb_mega_blast() -> void:
	for e in _enemies_near(global_position, get_area_radius()):
		e.take_damage(attack_damage * damage_multiplier * 3.0)


# ── Animation ─────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	_animate(delta)


func _play_attack() -> void:
	_attack_anim = 1.0


## Idle breathing (or hovering), plus a quick lunge and squash on attack.
func _animate(delta: float) -> void:
	if not _model_node:
		return
	_anim_time += delta
	_attack_anim = maxf(0.0, _attack_anim - delta * 5.0)
	var lunge := sin(_attack_anim * PI)
	var breath := sin(_anim_time * 3.0) * 0.025
	var hover := 0.12 + sin(_anim_time * 4.0) * 0.05 if unit_type in FLYING_UNITS else 0.0
	_model_node.position = Vector3(0, hover, lunge * 0.18)
	_model_node.scale = Vector3(1.0 - breath + lunge * 0.08, 1.0 + breath - lunge * 0.1, 1.0 - breath + lunge * 0.08)
	_model_node.rotation.z = sin(_anim_time * 12.0) * 0.12 if is_dragging else 0.0


func _face_target(delta: float) -> void:
	var dir := target.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		return
	# Turn only sideways for enemies behind the unit, so the player still sees its face
	var target_angle := clampf(atan2(dir.x, dir.z), -MAX_TURN, MAX_TURN)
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
	_play_attack()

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
			_spawn_melee_impact(enemy_node.global_position, Color(0.18, 0.92, 0.28), 0.52)
			if enemy_node.has_method("apply_slow"):
				enemy_node.apply_slow(_nature_slow_factor(), 2.0)

		UnitType.TORTOISE_KNIGHT:
			# Melee — no special, but very high HP
			_melee_hit(enemy_node, final_damage)
			_spawn_melee_impact(enemy_node.global_position, Color(0.28, 0.68, 0.22), 0.60)
			if has_nature_slow and enemy_node.has_method("apply_slow"):
				enemy_node.apply_slow(_nature_slow_factor(), 2.0)

		UnitType.MOLE_SOLDIER:
			# Ground slam: hits all enemies in the area radius for 75%
			_spawn_melee_impact(global_position, Color(0.72, 0.50, 0.18), 0.92)  # 발밑 지진 이펙트
			for e in _enemies_near(global_position, get_area_radius()):
				e.take_damage(final_damage * 0.75)
				if has_nature_slow:
					e.apply_slow(_nature_slow_factor(), 2.0)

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
				proj.set_meta("slow_factor", minf(0.35, _nature_slow_factor()))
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
			_spawn_melee_impact(enemy_node.global_position, Color(1.00, 0.72, 0.08), 0.44)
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
					proj.set_meta("slow_factor", _nature_slow_factor())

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


## 근접 공격 타격 이펙트 — 지정 위치에 구체가 빠르게 팽창 후 소멸
func _spawn_melee_impact(world_pos: Vector3, color: Color, size: float = 0.5) -> void:
	var effect := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mesh.surface_set_material(0, mat)
	effect.mesh = mesh
	effect.scale = Vector3(0.05, 0.05, 0.05)
	effect.position = world_pos + Vector3(0, 0.5, 0)
	get_tree().root.add_child(effect)
	var tw := effect.create_tween()
	tw.tween_property(effect, "scale", Vector3(size, size, size), 0.08)
	tw.tween_property(effect, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(effect.queue_free)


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
	_configure_proj_visuals(proj)
	return proj


func _configure_proj_visuals(proj: Node3D) -> void:
	if not proj.has_method("configure_visuals"):
		return
	# shape | color | scale | speed | rot_speed | emission
	match unit_type:
		UnitType.ROCK_MONKEY:
			# 큰 갈색 바위 — 느리게 텀블링
			proj.configure_visuals("sphere",
				Color(0.58, 0.46, 0.28),
				Vector3(0.50, 0.50, 0.50), 9.0,
				Vector3(0.0, 2.0, 1.5), 0.8)

		UnitType.POISON_FROG:
			# 찌그러진 산성 녹색 독액 방울
			proj.configure_visuals("sphere",
				Color(0.22, 0.92, 0.06),
				Vector3(0.28, 0.20, 0.28), 13.0,
				Vector3.ZERO, 2.5)

		UnitType.SEED_FAIRY:
			# 아주 작은 연두 씨앗 — 천천히 회전
			proj.configure_visuals("sphere",
				Color(0.80, 1.00, 0.50),
				Vector3(0.14, 0.14, 0.14), 10.0,
				Vector3(1.5, 1.5, 0.0), 1.5)

		UnitType.LIGHTNING_SQUIRREL:
			# 노란 전기 원반 — 초고속 Y 스핀
			proj.configure_visuals("disc",
				Color(1.00, 0.95, 0.02),
				Vector3(0.48, 0.48, 0.48), 26.0,
				Vector3(0.0, 9.0, 0.0), 3.5)

		UnitType.FLAME_WOODPECKER:
			# 가늘고 긴 주황-적색 불꽃 바늘 — 드릴처럼 X 스핀, 최고속
			proj.configure_visuals("needle",
				Color(1.00, 0.26, 0.00),
				Vector3(0.11, 0.42, 0.11), 30.0,
				Vector3(9.0, 0.0, 0.0), 3.0)

		UnitType.SHIELD_SPIDER:
			# 납작하고 큰 흰-회색 거미줄 덩어리 — 느린 회전
			proj.configure_visuals("sphere",
				Color(0.90, 0.90, 0.76),
				Vector3(0.38, 0.28, 0.38), 8.0,
				Vector3(0.0, 1.5, 0.0), 1.0)

		UnitType.BOMB_TOAD:
			# 크고 둥근 주황 폭탄 — 모든 축으로 구르며 느리게 날아감
			proj.configure_visuals("sphere",
				Color(1.00, 0.52, 0.00),
				Vector3(0.64, 0.64, 0.64), 7.0,
				Vector3(1.8, 2.5, 0.9), 2.5)

		UnitType.THUNDER_MOTH:
			# 보라색 번개 상자 — 빠른 Y 스핀, 관통
			proj.configure_visuals("box",
				Color(0.72, 0.14, 1.00),
				Vector3(0.14, 0.28, 0.14), 20.0,
				Vector3(0.0, 5.5, 0.0), 3.5)


func _aoe_around(center: Node3D, dmg: float, radius: float) -> void:
	for e in _enemies_near(center.global_position, radius):
		if e != center:
			e.take_damage(dmg)


func _enemies_near(pos: Vector3, radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for body in get_tree().get_nodes_in_group("Enemy"):
		var enemy := body.get_parent() as Enemy
		if enemy and not enemy.is_dead and pos.distance_to(enemy.global_position) <= radius:
			result.append(enemy)
	return result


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
	for e in _enemies_near(global_position, 2.0):
		e.apply_poison(attack_damage * 4.0, 3.0)
