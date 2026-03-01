extends Node

# ─────────────────────────────────────────────────────────────────────────────
# SkillTree — Autoload singleton for permanent meta-progression.
# Loaded before any scene. All run instances read buffs from here.
# ─────────────────────────────────────────────────────────────────────────────

const SAVE_PATH := "user://meta_progress.cfg"

# ─── Persistent State ─────────────────────────────────────────────────────────
var essence: int = 0
var total_spent: int = 0
var best_wave: int = 0
var node_levels: Dictionary = {}   # node_id → current level (0 = locked)
var run_history: Array = []        # last 10 runs [{wave, kills, essence, date}]
var seen_relics: Array = []        # relic_id strings discovered across all runs

# ─── Node Definitions ─────────────────────────────────────────────────────────
# Fields: name, desc, max_level, costs (Array), prereqs (Array[String]),
#         prereq_count (int — how many prereqs must be >= 1), tier, category
const SKILL_NODES: Dictionary = {
	# ── Global Tier 1 ───────────────────────────────────────────────────────
	"global_warrior_training": {
		"name": "전사 훈련",
		"desc": "모든 유닛 공격력\n+5% / +10% / +15%",
		"max_level": 3, "costs": [80, 160, 250],
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"global_forest_protection": {
		"name": "숲의 가호",
		"desc": "모든 유닛 최대 HP\n+10% / +20% / +30%",
		"max_level": 3, "costs": [80, 160, 250],
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"global_cabin_health": {
		"name": "생명의 오두막",
		"desc": "오두막 최대 HP\n+3 / +6 / +10",
		"max_level": 3, "costs": [80, 160, 250],
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	# ── Global Tier 2 ───────────────────────────────────────────────────────
	"global_ambush": {
		"name": "전략적 매복",
		"desc": "런 시작 시 추가 골드\n+15 / +30 / +50",
		"max_level": 3, "costs": [200, 320, 480],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 2, "category": "global",
	},
	"global_golden_forest": {
		"name": "황금 숲",
		"desc": "적 처치 시\n골드 +1 추가 획득",
		"max_level": 1, "costs": [300],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 2, "category": "global",
	},
	"global_emergency_supply": {
		"name": "응급 보급",
		"desc": "런 시작 시\n무작위 1성 유닛 1기 무료",
		"max_level": 1, "costs": [400],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 2, "category": "global",
	},
	# ── Global Tier 3 ───────────────────────────────────────────────────────
	"global_cabin_regen": {
		"name": "오두막 재생",
		"desc": "웨이브 클리어 시\n오두막 HP 1 회복",
		"max_level": 1, "costs": [600],
		"prereqs": ["global_ambush", "global_golden_forest", "global_emergency_supply"],
		"prereq_count": 1, "tier": 3, "category": "global",
	},
	"global_elemental_link": {
		"name": "원소의 연결",
		"desc": "시너지 발동 조건\n2개 → 1개",
		"max_level": 1, "costs": [800],
		"prereqs": ["global_ambush", "global_golden_forest", "global_emergency_supply"],
		"prereq_count": 2, "tier": 3, "category": "global",
	},
	# ── Warrior Tier 1 ──────────────────────────────────────────────────────
	"warrior_steel_will": {
		"name": "강철 의지",
		"desc": "전사 최대 HP\n+15% / +30%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "warrior",
	},
	"warrior_berserker": {
		"name": "광전사의 분노",
		"desc": "전사 공격력\n+15% / +30%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "warrior",
	},
	# ── Warrior Tier 2 ──────────────────────────────────────────────────────
	"warrior_aoe_strike": {
		"name": "광역 강타",
		"desc": "전사 공격 시 인접 적\n1명에게 50% 추가 데미지",
		"max_level": 1, "costs": [400],
		"prereqs": ["warrior_steel_will", "warrior_berserker"],
		"prereq_count": 1, "tier": 2, "category": "warrior",
	},
	# ── Archer Tier 1 ───────────────────────────────────────────────────────
	"archer_hawks_eye": {
		"name": "매의 눈",
		"desc": "궁수 사거리\n+20% / +40%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "archer",
	},
	"archer_rapid_fire": {
		"name": "연속사",
		"desc": "궁수 공격 속도\n+15% / +30%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "archer",
	},
	# ── Archer Tier 2 ───────────────────────────────────────────────────────
	"archer_poison_arrow": {
		"name": "독화살",
		"desc": "궁수 공격에 20% 확률로\n독 부여 (2초간 추가 데미지)",
		"max_level": 1, "costs": [320],
		"prereqs": ["archer_hawks_eye", "archer_rapid_fire"],
		"prereq_count": 1, "tier": 2, "category": "archer",
	},
	"archer_pierce": {
		"name": "꿰뚫는 화살",
		"desc": "궁수 투사체가\n적 1명을 추가 관통",
		"max_level": 1, "costs": [400],
		"prereqs": ["archer_hawks_eye", "archer_rapid_fire"],
		"prereq_count": 1, "tier": 2, "category": "archer",
	},
	# ── Mage Tier 1 ─────────────────────────────────────────────────────────
	"mage_concentration": {
		"name": "마법 집중",
		"desc": "마법사 공격력\n+20% / +40%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "mage",
	},
	"mage_amplification": {
		"name": "원소 증폭",
		"desc": "마법사 감지 범위\n+20% / +40%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "mage",
	},
	# ── Mage Tier 2 ─────────────────────────────────────────────────────────
	"mage_mana_flow": {
		"name": "마나 흐름",
		"desc": "마법사 공격 속도\n+20%",
		"max_level": 1, "costs": [320],
		"prereqs": ["mage_concentration", "mage_amplification"],
		"prereq_count": 1, "tier": 2, "category": "mage",
	},
	"mage_elemental_burst": {
		"name": "원소 폭발",
		"desc": "마법사 10회 공격마다\n다음 공격이 2배 데미지",
		"max_level": 1, "costs": [400],
		"prereqs": ["mage_concentration", "mage_amplification"],
		"prereq_count": 1, "tier": 2, "category": "mage",
	},
	# ── Gunner Tier 1 ───────────────────────────────────────────────────────
	"gunner_fast_mag": {
		"name": "고속 탄창",
		"desc": "총잡이 공격 속도\n+15% / +30%",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "gunner",
	},
	"gunner_piercing_bullet": {
		"name": "관통 탄환",
		"desc": "총잡이 투사체가\n적 1 / 2명을 추가 관통",
		"max_level": 2, "costs": [100, 200],
		"prereqs": ["global_warrior_training", "global_forest_protection", "global_cabin_health"],
		"prereq_count": 1, "tier": 1, "category": "gunner",
	},
	# ── Gunner Tier 2 ───────────────────────────────────────────────────────
	"gunner_critical": {
		"name": "조준 사격",
		"desc": "총잡이 치명타 확률 15%\n치명타 시 데미지 2배",
		"max_level": 1, "costs": [320],
		"prereqs": ["gunner_fast_mag", "gunner_piercing_bullet"],
		"prereq_count": 1, "tier": 2, "category": "gunner",
	},
	"gunner_barrage": {
		"name": "포격 지원",
		"desc": "총잡이 5회 공격마다\n범위 추가 타격 발동",
		"max_level": 1, "costs": [400],
		"prereqs": ["gunner_fast_mag", "gunner_piercing_bullet"],
		"prereq_count": 1, "tier": 2, "category": "gunner",
	},
}

# ─── Lifecycle ────────────────────────────────────────────────────────────────
func _ready() -> void:
	load_data()
	GameEvents.run_ended.connect(_on_run_ended)

func _on_run_ended(waves: int, kills: int, earned: int) -> void:
	add_essence(earned)
	if waves > best_wave:
		best_wave = waves
	var entry := {
		"wave": waves,
		"kills": kills,
		"essence": earned,
		"date": Time.get_date_string_from_system(),
	}
	run_history.push_front(entry)
	if run_history.size() > 10:
		run_history.resize(10)
	save()

func add_seen_relic(relic_id: String) -> void:
	if relic_id not in seen_relics:
		seen_relics.append(relic_id)
		save()

# ─── Prerequisite Check ───────────────────────────────────────────────────────
func prerequisites_met(node_id: String) -> bool:
	var def: Dictionary = SKILL_NODES.get(node_id, {})
	var prereqs: Array = def.get("prereqs", [])
	var needed: int = def.get("prereq_count", 0)
	if needed == 0:
		return true
	var count := 0
	for p in prereqs:
		if node_levels.get(p, 0) >= 1:
			count += 1
	return count >= needed

# ─── Unlock / Upgrade ────────────────────────────────────────────────────────
func can_unlock(node_id: String) -> bool:
	var def: Dictionary = SKILL_NODES.get(node_id, {})
	if def.is_empty():
		return false
	var cur: int = node_levels.get(node_id, 0)
	if cur >= def.get("max_level", 1):
		return false
	if not prerequisites_met(node_id):
		return false
	return essence >= def["costs"][cur]

func unlock_or_upgrade(node_id: String) -> bool:
	if not can_unlock(node_id):
		return false
	var def: Dictionary = SKILL_NODES[node_id]
	var cur: int = node_levels.get(node_id, 0)
	var cost: int = def["costs"][cur]
	node_levels[node_id] = cur + 1
	essence -= cost
	total_spent += cost
	GameEvents.essence_changed.emit(essence)
	save()
	return true

# ─── Reset ────────────────────────────────────────────────────────────────────
func get_reset_cost() -> int:
	return int(total_spent * 0.1)

func can_reset() -> bool:
	return total_spent > 0 and essence >= get_reset_cost()

func reset_all() -> void:
	if not can_reset():
		return
	var fee := get_reset_cost()
	essence += total_spent
	essence -= fee
	total_spent = 0
	for key in node_levels:
		node_levels[key] = 0
	GameEvents.essence_changed.emit(essence)
	save()

# ─── Buff Getters ─────────────────────────────────────────────────────────────
func get_damage_multiplier(class_type: int) -> float:
	var m := 1.0
	m += node_levels.get("global_warrior_training", 0) * 0.05
	match class_type:
		0: m += node_levels.get("warrior_berserker", 0) * 0.15   # WARRIOR
		2: m += node_levels.get("mage_concentration", 0) * 0.20  # MAGE
	return m

func get_hp_multiplier(class_type: int) -> float:
	var m := 1.0
	m += node_levels.get("global_forest_protection", 0) * 0.10
	match class_type:
		0: m += node_levels.get("warrior_steel_will", 0) * 0.15  # WARRIOR
	return m

func get_attack_speed_multiplier(class_type: int) -> float:
	var m := 1.0
	match class_type:
		1: m += node_levels.get("archer_rapid_fire", 0) * 0.15   # ARCHER
		2: m += node_levels.get("mage_mana_flow", 0) * 0.20      # MAGE
		3: m += node_levels.get("gunner_fast_mag", 0) * 0.15     # GUNNER
	return m

func get_range_multiplier(class_type: int) -> float:
	var m := 1.0
	match class_type:
		1: m += node_levels.get("archer_hawks_eye", 0) * 0.20    # ARCHER
		2: m += node_levels.get("mage_amplification", 0) * 0.20  # MAGE
	return m

func get_base_hp_bonus() -> int:
	var lvl: int = node_levels.get("global_cabin_health", 0)
	var table: Array[int] = [0, 3, 6, 10]
	return table[lvl]

func get_starting_gold_bonus() -> int:
	var lvl: int = node_levels.get("global_ambush", 0)
	var table: Array[int] = [0, 15, 30, 50]
	return table[lvl]

func get_synergy_threshold() -> int:
	return 1 if node_levels.get("global_elemental_link", 0) >= 1 else 2

func get_pierce_count(class_type: int) -> int:
	match class_type:
		1: return 1 if is_unlocked("archer_pierce") else 0        # ARCHER
		3: return node_levels.get("gunner_piercing_bullet", 0)    # GUNNER
	return 0

func is_unlocked(node_id: String) -> bool:
	return node_levels.get(node_id, 0) >= 1

# ─── Essence ─────────────────────────────────────────────────────────────────
func add_essence(amount: int) -> void:
	essence += amount
	GameEvents.essence_changed.emit(essence)

# ─── Persistence ─────────────────────────────────────────────────────────────
func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "essence",     essence)
	cfg.set_value("meta", "total_spent", total_spent)
	cfg.set_value("meta", "best_wave",   best_wave)
	cfg.set_value("meta", "run_history", run_history)
	cfg.set_value("meta", "seen_relics", seen_relics)
	for node_id in node_levels:
		if node_levels[node_id] > 0:
			cfg.set_value("skill_nodes", node_id, node_levels[node_id])
	cfg.save(SAVE_PATH)

func load_data() -> void:
	for node_id in SKILL_NODES:
		node_levels[node_id] = 0
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	essence     = cfg.get_value("meta", "essence",     0)
	total_spent = cfg.get_value("meta", "total_spent", 0)
	best_wave   = cfg.get_value("meta", "best_wave",   0)
	run_history = cfg.get_value("meta", "run_history", [])
	seen_relics = cfg.get_value("meta", "seen_relics", [])
	for node_id in SKILL_NODES:
		node_levels[node_id] = cfg.get_value("skill_nodes", node_id, 0)
