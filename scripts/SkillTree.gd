extends Node

# ─────────────────────────────────────────────────────────────────────────────
# SkillTree — Autoload singleton for permanent meta-progression.
# Tag-based (NATURE/GUARDIAN/POISON/CHAIN/MUSIC/BEAST) + Global.
# Infinite-growth skills use "infinite: true" with exponential cost scaling.
# ─────────────────────────────────────────────────────────────────────────────

var save_path: String = "user://meta_progress.cfg"  # overridden by tests

# ─── Persistent State ─────────────────────────────────────────────────────────
var essence: int = 0
var total_spent: int = 0
var best_wave: int = 0
var node_levels: Dictionary = {}   # node_id → current level (0 = locked)
var run_history: Array = []        # last 10 runs [{wave, kills, essence, date}]
var seen_relics: Array = []        # relic_id strings discovered across all runs

# ─── Node Definitions ─────────────────────────────────────────────────────────
# Infinite skills: "infinite": true, "base_cost": int, "cost_growth": float
#   cost(level) = int(base_cost * pow(cost_growth, level))   ← 0-indexed level
# Finite skills:  "max_level": int, "costs": [int, ...]
const SKILL_NODES: Dictionary = {
	# ── Global ───────────────────────────────────────────────────────────────
	"all_atk": {
		"name": "전투 단련",
		"desc": "모든 유닛 공격력 +5%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 80, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"all_hp": {
		"name": "빠른 손놀림",
		"desc": "모든 유닛 공격속도 +5%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 80, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"start_gold": {
		"name": "풍요의 씨앗",
		"desc": "런 시작 골드 +10/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.45,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"base_max_hp": {
		"name": "오두막 증축",
		"desc": "오두막 최대 HP +1/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 120, "cost_growth": 1.50,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "global",
	},
	"extra_gold": {
		"name": "황금 숲",
		"desc": "적 처치 시 골드 +1 추가",
		"max_level": 1, "costs": [300],
		"prereqs": ["all_atk", "all_hp"], "prereq_count": 1, "tier": 2, "category": "global",
	},
	"cabin_regen": {
		"name": "오두막 재생",
		"desc": "웨이브 클리어 시\n오두막 HP +1 회복",
		"max_level": 1, "costs": [500],
		"prereqs": ["base_max_hp"], "prereq_count": 1, "tier": 2, "category": "global",
	},
	# ── Nature (자연 태그) ────────────────────────────────────────────────────
	"nature_hp": {
		"name": "자연의 민첩",
		"desc": "자연 유닛 공격속도 +6%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "nature",
	},
	"nature_atk": {
		"name": "가시 공격",
		"desc": "자연 유닛 공격력 +7%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "nature",
	},
	"nature_slow": {
		"name": "얽매는 덩굴",
		"desc": "자연 유닛 슬로우 강화\n(50% → 70% 감속)",
		"max_level": 1, "costs": [250],
		"prereqs": ["nature_hp", "nature_atk"], "prereq_count": 1, "tier": 2, "category": "nature",
	},
	# ── Guardian (수호 태그) ──────────────────────────────────────────────────
	"guardian_hp": {
		"name": "강철 맹세",
		"desc": "수호 유닛 공격력 +10%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "guardian",
	},
	"guardian_atk": {
		"name": "방패 강타",
		"desc": "수호 유닛 공격력 +6%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "guardian",
	},
	"guardian_thorns": {
		"name": "가시 역습",
		"desc": "수호 유닛 공격 시 주변 적에게\n30% 추가 광역 피해",
		"max_level": 1, "costs": [350],
		"prereqs": ["guardian_hp"], "prereq_count": 1, "tier": 2, "category": "guardian",
	},
	# ── Poison (독 태그) ──────────────────────────────────────────────────────
	"poison_atk": {
		"name": "독의 정수",
		"desc": "독 유닛 공격력 +8%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "poison",
	},
	"poison_speed": {
		"name": "맹독 속사",
		"desc": "독 유닛 공격 속도 +6%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "poison",
	},
	"poison_dot": {
		"name": "지속 독",
		"desc": "독 유닛 공격에 20% 확률로\n독 부여",
		"max_level": 1, "costs": [300],
		"prereqs": ["poison_atk"], "prereq_count": 1, "tier": 2, "category": "poison",
	},
	# ── Chain (연쇄 태그) ─────────────────────────────────────────────────────
	"chain_speed": {
		"name": "전격 연타",
		"desc": "연쇄 유닛 공격 속도 +8%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "chain",
	},
	"chain_atk": {
		"name": "연쇄 충전",
		"desc": "연쇄 유닛 공격력 +8%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "chain",
	},
	"chain_pierce": {
		"name": "관통 사격",
		"desc": "연쇄 유닛 투사체가\n적 1명 추가 관통",
		"max_level": 1, "costs": [350],
		"prereqs": ["chain_speed", "chain_atk"], "prereq_count": 1, "tier": 2, "category": "chain",
	},
	# ── Music (음악 태그) ─────────────────────────────────────────────────────
	"music_power": {
		"name": "화음의 힘",
		"desc": "음악 유닛 공격 속도 버프\n+10%p/레벨 (무한 성장)",
		"infinite": true, "base_cost": 120, "cost_growth": 1.50,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "music",
	},
	"music_range": {
		"name": "울림의 범위",
		"desc": "음악 유닛 감지 범위\n+15%/레벨 (무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.45,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "music",
	},
	"music_synergy_threshold": {
		"name": "원소의 연결",
		"desc": "시너지 발동 조건\n2개 → 1개",
		"max_level": 1, "costs": [600],
		"prereqs": ["music_power"], "prereq_count": 1, "tier": 2, "category": "music",
	},
	# ── Beast (야수 태그) ─────────────────────────────────────────────────────
	"beast_atk": {
		"name": "야수의 발톱",
		"desc": "야수 유닛 공격력 +8%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "beast",
	},
	"beast_speed": {
		"name": "야수의 민첩",
		"desc": "야수 유닛 공격 속도 +8%/레벨\n(무한 성장)",
		"infinite": true, "base_cost": 100, "cost_growth": 1.40,
		"prereqs": [], "prereq_count": 0, "tier": 1, "category": "beast",
	},
	"beast_crit": {
		"name": "맹습",
		"desc": "야수 유닛 20% 확률로\n치명타 (데미지 2배)",
		"max_level": 1, "costs": [350],
		"prereqs": ["beast_atk", "beast_speed"], "prereq_count": 1, "tier": 2, "category": "beast",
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

# ─── Cost Calculation ─────────────────────────────────────────────────────────
func get_level_cost(node_id: String) -> int:
	var def: Dictionary = SKILL_NODES.get(node_id, {})
	if def.is_empty():
		return 999999
	var cur: int = node_levels.get(node_id, 0)
	if def.get("infinite", false):
		return int(def["base_cost"] * pow(def.get("cost_growth", 1.5), cur))
	var costs: Array = def.get("costs", [])
	if cur < costs.size():
		return costs[cur]
	return 999999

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

# ─── Unlock / Upgrade ─────────────────────────────────────────────────────────
func can_unlock(node_id: String) -> bool:
	var def: Dictionary = SKILL_NODES.get(node_id, {})
	if def.is_empty():
		return false
	var cur: int = node_levels.get(node_id, 0)
	if not def.get("infinite", false) and cur >= def.get("max_level", 1):
		return false
	if not prerequisites_met(node_id):
		return false
	return essence >= get_level_cost(node_id)

func unlock_or_upgrade(node_id: String) -> bool:
	if not can_unlock(node_id):
		return false
	var cost: int = get_level_cost(node_id)
	node_levels[node_id] = node_levels.get(node_id, 0) + 1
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

# ─── Buff Getters (tag-based) ─────────────────────────────────────────────────
func get_damage_multiplier(tags: Array) -> float:
	var m := 1.0
	m += node_levels.get("all_atk", 0) * 0.05
	for tag in tags:
		match tag:
			Unit.Tag.NATURE:   m += node_levels.get("nature_atk",   0) * 0.07
			Unit.Tag.GUARDIAN: m += node_levels.get("guardian_atk", 0) * 0.06 + node_levels.get("guardian_hp", 0) * 0.10
			Unit.Tag.POISON:   m += node_levels.get("poison_atk",   0) * 0.08
			Unit.Tag.CHAIN:    m += node_levels.get("chain_atk",    0) * 0.08
			Unit.Tag.BEAST:    m += node_levels.get("beast_atk",    0) * 0.08
	return m

func get_hp_multiplier(_tags: Array) -> float:
	return 1.0  # 아군 유닛은 피해를 받지 않으므로 HP 배율 불필요

func get_attack_speed_multiplier(tags: Array) -> float:
	var m := 1.0
	m += node_levels.get("all_hp", 0) * 0.05   # all_hp → 빠른 손놀림: 전체 공격속도
	for tag in tags:
		match tag:
			Unit.Tag.NATURE: m += node_levels.get("nature_hp",    0) * 0.06   # nature_hp → 자연의 민첩
			Unit.Tag.POISON: m += node_levels.get("poison_speed", 0) * 0.06
			Unit.Tag.CHAIN:  m += node_levels.get("chain_speed",  0) * 0.08
			Unit.Tag.BEAST:  m += node_levels.get("beast_speed",  0) * 0.08
	return m

func get_range_multiplier(tags: Array) -> float:
	var m := 1.0
	for tag in tags:
		match tag:
			Unit.Tag.MUSIC: m += node_levels.get("music_range", 0) * 0.15
	return m

func get_base_hp_bonus() -> int:
	return node_levels.get("base_max_hp", 0)

func get_starting_gold_bonus() -> int:
	return node_levels.get("start_gold", 0) * 10

func get_synergy_threshold() -> int:
	return 1 if node_levels.get("music_synergy_threshold", 0) >= 1 else 2

func get_music_speed_bonus() -> float:
	return node_levels.get("music_power", 0) * 0.10

func get_pierce_count(tags: Array) -> int:
	if is_unlocked("chain_pierce"):
		for tag in tags:
			if tag == Unit.Tag.CHAIN:
				return 1
	return 0

func is_unlocked(node_id: String) -> bool:
	return node_levels.get(node_id, 0) >= 1

# ─── Essence ──────────────────────────────────────────────────────────────────
func add_essence(amount: int) -> void:
	essence += amount
	GameEvents.essence_changed.emit(essence)

# ─── Persistence ──────────────────────────────────────────────────────────────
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
	cfg.save(save_path)

func load_data() -> void:
	for node_id in SKILL_NODES:
		node_levels[node_id] = 0
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	essence     = cfg.get_value("meta", "essence",     0)
	total_spent = cfg.get_value("meta", "total_spent", 0)
	best_wave   = cfg.get_value("meta", "best_wave",   0)
	run_history = cfg.get_value("meta", "run_history", [])
	seen_relics = cfg.get_value("meta", "seen_relics", [])
	for node_id in SKILL_NODES:
		node_levels[node_id] = cfg.get_value("skill_nodes", node_id, 0)
