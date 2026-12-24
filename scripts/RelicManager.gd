extends Node
## RelicManager — run-scoped relic inventory + all passive/active effect handling.
## Autoload singleton. Resets on run_ended.

# ── Relic Catalogue ──────────────────────────────────────────────────────────
const RELIC_DATA: Dictionary = {
	# ── 전투 유물 ────────────────────────────────────────────────────────────
	"shield_worn":      {"name": "공격의 부적",    "icon": "🪬", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 공격속도 +10%"},
	"stone_sharp":      {"name": "예리한 돌",      "icon": "🗡", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 공격력 +10%"},
	"feather_light":    {"name": "빛의 깃털",      "icon": "🪶", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 공격속도 +12%"},
	"sword_moonlight":  {"name": "달빛 검",        "icon": "🌙", "rarity": 1, "cat": "전투",
		"desc": "웨이브 시작 시 무작위 유닛 1기\n공격력 +50% (해당 웨이브)"},
	"eye_eagle":        {"name": "독수리 눈",      "icon": "👁", "rarity": 1, "cat": "전투",
		"desc": "모든 유닛 공격 사거리 +1.5"},
	"seal_leech":       {"name": "처치의 기록",    "icon": "📋", "rarity": 1, "cat": "전투",
		"desc": "적 처치 시 5% 확률로 +2G 추가"},
	"rune_explosion":   {"name": "폭발 룬",        "icon": "💥", "rarity": 2, "cat": "전투",
		"desc": "공격 착탄 시 반경 1m 내 적에게\n20% 추가 광역 피해"},
	"sword_infinite":   {"name": "무한의 검",      "icon": "⚔", "rarity": 3, "cat": "전투",
		"desc": "배치 유닛 수 × 5% 공격력 증가\n(최대 +60%)"},
	# ── 경제 유물 ────────────────────────────────────────────────────────────
	"contract_trader":  {"name": "무역상의 계약",  "icon": "📜", "rarity": 0, "cat": "경제",
		"desc": "모든 유닛 구매가 -3G (최소 1G)"},
	"seal_banker":      {"name": "은행가의 인장",  "icon": "🏦", "rarity": 0, "cat": "경제",
		"desc": "매 준비 단계 시작 시 +8G"},
	"dice_luck":        {"name": "운의 주사위",    "icon": "🎲", "rarity": 0, "cat": "경제",
		"desc": "상점 리롤 비용 -2G (최소 1G)"},
	"axe_plunder":      {"name": "약탈자의 도끼",  "icon": "🪓", "rarity": 1, "cat": "경제",
		"desc": "적 처치 시 12% 확률로 +5G 추가"},
	"invest_wise":      {"name": "현명한 투자",    "icon": "📈", "rarity": 1, "cat": "경제",
		"desc": "웨이브 클리어 보너스 골드 ×2"},
	"hand_midas":       {"name": "마이다스의 손",  "icon": "✋", "rarity": 2, "cat": "경제",
		"desc": "유닛 판매 환급률 100%\n(원가 전액 환불)"},
	"heart_golden":     {"name": "황금 심장",      "icon": "💛", "rarity": 3, "cat": "경제",
		"desc": "오두막이 피해를 받을 때마다 +12G\n(고위험 고수익)"},
	# ── 시너지 유물 ──────────────────────────────────────────────────────────
	"book_nature":      {"name": "자연의 경전",    "icon": "🌿", "rarity": 1, "cat": "시너지",
		"desc": "[자연] 시너지 활성 시 적 처치마다 +1G\n이동속도 추가 -15%"},
	"oath_steel":       {"name": "강철 서약",      "icon": "🛡", "rarity": 1, "cat": "시너지",
		"desc": "[수호] 유닛 사망 시 주변 아군\n공격력 +25% (5초)"},
	"poison_compendium":{"name": "독 집대성",      "icon": "☠", "rarity": 1, "cat": "시너지",
		"desc": "[독] 사망 시 주변 2m 적에게\n독 스택 즉시 전이"},
	"resonance_chain":  {"name": "연쇄 공명",      "icon": "⚡", "rarity": 1, "cat": "시너지",
		"desc": "[연쇄] 공격 첫 타겟에게 +15% 피해"},
	"chord_sky":        {"name": "하늘의 화음",    "icon": "🎵", "rarity": 1, "cat": "시너지",
		"desc": "[음악] 시너지 활성 시 전체 아군\n공격속도 +20%"},
	"fury_beast":       {"name": "야수의 분노",    "icon": "🦁", "rarity": 1, "cat": "시너지",
		"desc": "[야수] HP 50% 이하 시 공격력 +35%"},
	# ── 특수 유물 ────────────────────────────────────────────────────────────
	"codex_old":        {"name": "오래된 도감",    "icon": "📖", "rarity": 0, "cat": "특수",
		"desc": "상점에 동일 유닛 2개 이상 등장\n확률 +30%"},
	"device_alchemy":   {"name": "연금 장치",      "icon": "⚗", "rarity": 1, "cat": "특수",
		"desc": "3합체 성공 시마다 +10G 환급"},
	"device_time":      {"name": "시간 왜곡 장치", "icon": "⏳", "rarity": 1, "cat": "특수",
		"desc": "준비 단계 시간 +8초"},
	"egg_mysterious":   {"name": "신비한 알",      "icon": "🥚", "rarity": 2, "cat": "특수",
		"desc": "매 5웨이브 클리어마다\n무작위 1성 유닛 1기 무료"},
	"mirror_clone":     {"name": "분신의 거울",    "icon": "🪞", "rarity": 2, "cat": "특수",
		"desc": "웨이브 시작 시 공격력 최고 유닛의\n환영 복사본 소환 (웨이브 종료 시 소멸)"},
	"heart_regen":      {"name": "재생의 심장",    "icon": "💚", "rarity": 2, "cat": "특수",
		"desc": "웨이브 클리어 시 오두막 HP +2 회복"},
	"crown_fate":       {"name": "운명의 왕관",    "icon": "👑", "rarity": 3, "cat": "특수",
		"desc": "보유 유물 수 × 4% 공격력 증가\n(유물 10개 = +40%)"},
}

const RARITY_COLORS: Array[Color] = [
	Color(0.75, 0.75, 0.75),   # 0 일반  — 회색
	Color(0.35, 0.60, 1.00),   # 1 비범  — 파랑
	Color(0.75, 0.35, 1.00),   # 2 희귀  — 보라
	Color(1.00, 0.78, 0.10),   # 3 전설  — 황금
]
const RARITY_NAMES: Array[String] = ["일반", "비범", "희귀", "전설"]
const RARITY_WEIGHTS: Array[int]  = [60, 30, 8, 2]

# ── Run State ────────────────────────────────────────────────────────────────
var owned_relics: Array[String] = []
var _moonlight_unit: Unit = null   # sword_moonlight buff target
var _oath_steel_timer: float = 0.0
var _oath_steel_units: Array = []  # units receiving oath_steel buff
var _mirror_units: Array = []      # clones for mirror_clone

# ── Lifecycle ────────────────────────────────────────────────────────────────
func _ready() -> void:
	GameEvents.run_ended.connect(_on_run_ended)
	GameEvents.wave_started.connect(_on_wave_started)
	GameEvents.wave_finished.connect(_on_wave_finished)
	GameEvents.preparation_started.connect(_on_prep_started)
	GameEvents.base_damaged.connect(_on_base_damaged)
	GameEvents.enemy_defeated.connect(_on_enemy_defeated)
	GameEvents.unit_combined.connect(_on_unit_combined)


func _process(delta: float) -> void:
	if _oath_steel_timer > 0:
		_oath_steel_timer -= delta
		if _oath_steel_timer <= 0:
			for u in _oath_steel_units:
				if is_instance_valid(u):
					u.clear_damage_buff("oath_steel")
			_oath_steel_units.clear()

# ── Public API ────────────────────────────────────────────────────────────────
func has(id: String) -> bool:
	return id in owned_relics


func count() -> int:
	return owned_relics.size()


func add_relic(id: String) -> void:
	if id in owned_relics:
		return
	owned_relics.append(id)
	SkillTree.add_seen_relic(id)
	GameEvents.relic_obtained.emit(id)
	GameEvents.relic_selection_done.emit()

# ── Passive Getters (applied at unit spawn/upgrade) ──────────────────────────
func get_hp_mult() -> float:
	return 1.0  # 아군 유닛은 피해를 받지 않으므로 HP 배율 불필요


func get_attack_damage_mult() -> float:
	var m := 1.0
	if has("stone_sharp"):
		m *= 1.10
	return m


func get_speed_mult() -> float:
	var m := 1.0
	if has("feather_light"):
		m *= 1.12
	if has("shield_worn"):
		m *= 1.10
	if has("chord_sky"):
		var music_count: int = int((UnitManager.active_synergies.get(Unit.Tag.MUSIC, {}) as Dictionary).get("count", 0))
		if music_count >= 1:
			m *= 1.20
	return m


func get_range_bonus() -> float:
	var b := 0.0
	if has("eye_eagle"):
		b += 1.5
	return b


# ── Economy Getters ───────────────────────────────────────────────────────────
func get_buy_discount() -> int:
	var d := 0
	if has("contract_trader"):
		d += 3
	return d


func get_reroll_discount() -> int:
	var d := 0
	if has("dice_luck"):
		d += 2
	return d


func get_sell_refund_rate() -> float:
	if has("hand_midas"):
		return 1.0
	return 0.7


func get_prep_time_bonus() -> float:
	var b := 0.0
	if has("device_time"):
		b += 8.0
	return b

# ── Wave Event Handlers ───────────────────────────────────────────────────────
func _on_wave_started(wave: int) -> void:
	# sword_moonlight: random unit gets +50% damage for this wave
	if has("sword_moonlight"):
		if is_instance_valid(_moonlight_unit):
			_moonlight_unit.clear_damage_buff("moonlight")
			_moonlight_unit = null
		var units := get_tree().get_nodes_in_group("Unit")
		if not units.is_empty():
			_moonlight_unit = units[randi() % units.size()] as Unit
			if is_instance_valid(_moonlight_unit):
				_moonlight_unit.set_damage_buff("moonlight", 1.5)

	# mirror_clone: clean up previous clones on new wave start (already done by wave end)
	# book_nature: enemy_defeated handles per-kill gold, nothing to do here


func _on_wave_finished(wave: int) -> void:
	# sword_moonlight: remove buff at wave end
	if is_instance_valid(_moonlight_unit):
		_moonlight_unit.clear_damage_buff("moonlight")
		_moonlight_unit = null

	# heart_regen: +2 HP on wave clear
	if has("heart_regen"):
		GameEvents.base_healed.emit(2)

	# mirror_clone: remove clones
	for clone in _mirror_units:
		if is_instance_valid(clone):
			clone.queue_free()
	_mirror_units.clear()

	# egg_mysterious: every 5 waves, spawn free random 1-star unit
	if has("egg_mysterious") and wave % 5 == 0:
		_spawn_free_unit()


func _on_prep_started(_wave: int, _duration: float, _hint: String) -> void:
	# seal_banker: +8G at prep start
	if has("seal_banker"):
		GameEvents.gold_earned.emit(8)

	# mirror_clone: spawn a clone of the unit with highest attack
	if has("mirror_clone"):
		_spawn_mirror_clone()


func _on_base_damaged(_amount: int) -> void:
	# heart_golden: +12G when base takes damage
	if has("heart_golden"):
		GameEvents.gold_earned.emit(12)


func _on_enemy_defeated() -> void:
	# axe_plunder: 12% chance +5G
	if has("axe_plunder") and randf() < 0.12:
		GameEvents.gold_earned.emit(5)

	# seal_leech → 처치의 기록: 5% 확률로 +2G
	if has("seal_leech") and randf() < 0.05:
		GameEvents.gold_earned.emit(2)

	# book_nature: if NATURE synergy active, +1G per kill
	if has("book_nature"):
		var nature_count: int = int((UnitManager.active_synergies.get(Unit.Tag.NATURE, {}) as Dictionary).get("count", 0))
		if nature_count >= SkillTree.get_synergy_threshold():
			GameEvents.gold_earned.emit(1)
			GameEvents.relic_gold_shown.emit(1, "🌿")


func _on_unit_combined() -> void:
	# device_alchemy: +10G on 3-merge
	if has("device_alchemy"):
		GameEvents.gold_earned.emit(10)

# ── Triggered Effects (called by Unit.gd) ────────────────────────────────────
func trigger_oath_steel(origin_pos: Vector3) -> void:
	var all_units := get_tree().get_nodes_in_group("Unit")
	for u in all_units:
		if is_instance_valid(u) and not u.is_dragging:
			if origin_pos.distance_to(u.global_position) <= 5.0:
				u.set_damage_buff("oath_steel", 1.25)
				if u not in _oath_steel_units:
					_oath_steel_units.append(u)
				_oath_steel_timer = 5.0

# ── Offer Generation ─────────────────────────────────────────────────────────
func generate_offer(count: int = 3) -> void:
	var available: Array = []
	for id in RELIC_DATA:
		if id not in owned_relics:
			available.append(id)

	if available.is_empty():
		GameEvents.relic_selection_done.emit()
		return

	var choices: Array = []
	var pool: Array = available.duplicate()
	for _i in min(count, pool.size()):
		var weights: Array = []
		for id in pool:
			weights.append(RARITY_WEIGHTS[RELIC_DATA[id]["rarity"]])
		var chosen: String = _weighted_pick(pool, weights)
		choices.append(chosen)
		pool.erase(chosen)

	GameEvents.relic_offer_started.emit(choices)


func _weighted_pick(items: Array, weights: Array) -> String:
	var total: int = 0
	for w in weights:
		total += w
	var roll: int = randi() % max(1, total)
	var cumulative: int = 0
	for i in items.size():
		cumulative += weights[i]
		if roll < cumulative:
			return items[i]
	return items[-1]

# ── Helpers ──────────────────────────────────────────────────────────────────
func _spawn_free_unit() -> void:
	var unit_scene: PackedScene = load("res://scenes/Unit.tscn")
	if not unit_scene:
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if shop_manager and UnitManager.count_units() >= shop_manager.get_max_units():
		return
	var new_unit: Unit = unit_scene.instantiate() as Unit
	var t1_pool := [
		Unit.UnitType.VINE_GOLEM, Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY, Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL, Unit.UnitType.THORN_HEDGEHOG,
	]
	new_unit.unit_type = t1_pool[randi() % t1_pool.size()]
	get_tree().current_scene.add_child(new_unit)
	var placement_manager = get_tree().root.find_child("PlacementManager", true, false)
	if placement_manager:
		new_unit.global_position = placement_manager.find_safe_position(Vector3.ZERO, new_unit)
	UnitManager.check_combination(new_unit)


func _spawn_mirror_clone() -> void:
	var unit_scene: PackedScene = load("res://scenes/Unit.tscn")
	if not unit_scene:
		return
	var all_units := get_tree().get_nodes_in_group("Unit")
	if all_units.is_empty():
		return
	# Find unit with highest attack damage
	var best: Unit = null
	var best_dmg := -1.0
	for u in all_units:
		if is_instance_valid(u) and not u.is_dragging and not u.is_mirror_clone:
			if u.attack_damage > best_dmg:
				best_dmg = u.attack_damage
				best = u
	if not is_instance_valid(best):
		return
	var clone: Unit = unit_scene.instantiate() as Unit
	clone.unit_type = best.unit_type
	clone.stars = best.stars
	clone.is_mirror_clone = true
	get_tree().current_scene.add_child(clone)
	clone.global_position = best.global_position + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
	_mirror_units.append(clone)


func _on_run_ended(_waves: int, _kills: int, _essence: int) -> void:
	owned_relics.clear()
	_moonlight_unit = null
	_oath_steel_units.clear()
	_oath_steel_timer = 0.0
	for clone in _mirror_units:
		if is_instance_valid(clone):
			clone.queue_free()
	_mirror_units.clear()
