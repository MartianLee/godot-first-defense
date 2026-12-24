extends Node

@export var unit_scene: PackedScene
@export var placement_manager_path: NodePath
@onready var placement_manager = get_node(placement_manager_path)

@export var reroll_cost: int = 5
var current_gold: int = 25

var shop_slots: Array = []

# Last purchase, kept so it can be refunded while the unit is still being placed
var _pending_unit: Unit = null
var _pending_item: Dictionary = {}
var _pending_cost: int = 0

# ── 기지 레벨 시스템 ─────────────────────────────────────────────────────────────
var base_level: int = 1

# ── 유닛 슬롯 ────────────────────────────────────────────────────────────────────
const BASE_UNIT_SLOTS: int = 8  # 초기 최대 유닛 수

func get_max_units() -> int:
	return BASE_UNIT_SLOTS + (base_level - 1) * 2  # 레벨업마다 +2

func _count_active_units() -> int:
	return UnitManager.count_units()

# 레벨업 비용: Lv1→2, Lv2→3, Lv3→4, Lv4→5
const LEVEL_UP_COSTS: Array = [12, 22, 36, 60]

# 레벨별 등장 가능 유닛 풀 (Unit.UnitType int 값 사용)
# Lv1: T1 6종 / Lv2: +T2 일부 / Lv3: +T2 전체 / Lv4: +T3-A / Lv5: 전체
const UNIT_POOL_BY_LEVEL: Dictionary = {
	1: [
		Unit.UnitType.VINE_GOLEM,
		Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY,
		Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL,
		Unit.UnitType.THORN_HEDGEHOG,
	],
	2: [
		Unit.UnitType.VINE_GOLEM,
		Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY,
		Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL,
		Unit.UnitType.THORN_HEDGEHOG,
		Unit.UnitType.TORTOISE_KNIGHT,
		Unit.UnitType.SEED_FAIRY,
		Unit.UnitType.SHIELD_SPIDER,
	],
	3: [
		Unit.UnitType.VINE_GOLEM,
		Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY,
		Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL,
		Unit.UnitType.THORN_HEDGEHOG,
		Unit.UnitType.TORTOISE_KNIGHT,
		Unit.UnitType.SEED_FAIRY,
		Unit.UnitType.SHIELD_SPIDER,
		Unit.UnitType.FLAME_WOODPECKER,
		Unit.UnitType.SONGBIRD,
		Unit.UnitType.DRUM_BEAVER,
		Unit.UnitType.THUNDER_MOTH,
	],
	4: [
		Unit.UnitType.VINE_GOLEM,
		Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY,
		Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL,
		Unit.UnitType.THORN_HEDGEHOG,
		Unit.UnitType.TORTOISE_KNIGHT,
		Unit.UnitType.SEED_FAIRY,
		Unit.UnitType.SHIELD_SPIDER,
		Unit.UnitType.FLAME_WOODPECKER,
		Unit.UnitType.SONGBIRD,
		Unit.UnitType.DRUM_BEAVER,
		Unit.UnitType.THUNDER_MOTH,
		Unit.UnitType.SPORE_MOSS,
	],
	5: [
		Unit.UnitType.VINE_GOLEM,
		Unit.UnitType.MOLE_SOLDIER,
		Unit.UnitType.ROCK_MONKEY,
		Unit.UnitType.POISON_FROG,
		Unit.UnitType.LIGHTNING_SQUIRREL,
		Unit.UnitType.THORN_HEDGEHOG,
		Unit.UnitType.TORTOISE_KNIGHT,
		Unit.UnitType.SEED_FAIRY,
		Unit.UnitType.SHIELD_SPIDER,
		Unit.UnitType.FLAME_WOODPECKER,
		Unit.UnitType.SONGBIRD,
		Unit.UnitType.DRUM_BEAVER,
		Unit.UnitType.THUNDER_MOTH,
		Unit.UnitType.SPORE_MOSS,
		Unit.UnitType.BOMB_TOAD,
	],
}


func _ready():
	GameEvents.gold_earned.connect(_on_gold_earned)
	GameEvents.gold_spent.connect(_on_gold_spent)

	# Apply SkillTree starting gold bonus
	current_gold += SkillTree.get_starting_gold_bonus()

	await get_tree().process_frame
	reroll(true)
	GameEvents.gold_changed.emit(current_gold)
	UnitManager.update_synergies() # drop synergies left over from the previous run


func _on_gold_earned(amount: int):
	current_gold += amount
	GameEvents.gold_changed.emit(current_gold)


func _on_gold_spent(amount: int):
	current_gold -= amount
	GameEvents.gold_changed.emit(current_gold)


func get_reroll_price() -> int:
	return max(1, reroll_cost - RelicManager.get_reroll_discount())


func get_unit_price(item: Dictionary) -> int:
	return max(1, item.cost - RelicManager.get_buy_discount())


func reroll(is_free: bool = false):
	var effective_cost: int = get_reroll_price()
	if is_free or current_gold >= effective_cost:
		if not is_free:
			GameEvents.gold_spent.emit(effective_cost)
		generate_shop_items()
	else:
		GameEvents.not_enough_gold.emit()


func generate_shop_items():
	shop_slots.clear()
	var pool: Array = UNIT_POOL_BY_LEVEL.get(base_level, UNIT_POOL_BY_LEVEL[1])
	var slot_count: int = _get_slot_count()
	var last_type: Unit.UnitType = pool[0]
	for i in range(slot_count):
		var unit_type: Unit.UnitType
		# codex_old: 30% chance to repeat previous slot's type (easier to find duplicates)
		if i > 0 and RelicManager.has("codex_old") and randf() < 0.30:
			unit_type = last_type
		else:
			unit_type = pool[randi() % pool.size()]
		last_type = unit_type
		var data: Dictionary = Unit.UNIT_DATA[unit_type]
		shop_slots.append({
			"unit_type": unit_type,
			"name": data["name"],
			"tags": (data["tags"] as Array).duplicate(),
			"cost": data["cost"],
			"is_sold": false
		})
	GameEvents.shop_refreshed.emit(shop_slots)


func _get_slot_count() -> int:
	if base_level >= 5:
		return 7
	elif base_level >= 4:
		return 6
	return 5


func buy_unit_from_slot(slot_index: int):
	if slot_index < 0 or slot_index >= shop_slots.size():
		return
	var item = shop_slots[slot_index]
	if item.is_sold:
		return
	if _count_active_units() >= get_max_units():
		GameEvents.unit_slots_full.emit()
		return
	var effective_cost: int = get_unit_price(item)
	if current_gold >= effective_cost:
		# 기존에 드래그 중인 유닛이 있으면 먼저 안전한 위치에 배치
		placement_manager.force_drop_current()
		var new_unit = unit_scene.instantiate()
		new_unit.unit_type = item.unit_type as Unit.UnitType
		new_unit.invested_gold = effective_cost
		get_tree().current_scene.add_child(new_unit)
		_pending_unit = new_unit
		_pending_item = item
		_pending_cost = effective_cost
		item.is_sold = true
		GameEvents.shop_refreshed.emit(shop_slots)
		GameEvents.gold_spent.emit(effective_cost)
		# 버튼 UP 이벤트가 처리된 뒤 드래그 시작 (즉시 drop_unit 방지)
		call_deferred("_start_unit_drag", new_unit)
	else:
		GameEvents.not_enough_gold.emit()


## Refund a unit that was bought but not placed yet.
func cancel_purchase(unit: Unit) -> void:
	if unit != _pending_unit:
		return
	_pending_unit = null
	_pending_item.is_sold = false
	unit.queue_free()
	GameEvents.gold_earned.emit(_pending_cost)
	GameEvents.shop_refreshed.emit(shop_slots)
	UnitManager.update_synergies()


func upgrade_base() -> bool:
	if base_level >= 5:
		return false
	var cost: int = LEVEL_UP_COSTS[base_level - 1]
	if current_gold < cost:
		GameEvents.not_enough_gold.emit()
		return false
	GameEvents.gold_spent.emit(cost)
	base_level += 1
	GameEvents.base_level_changed.emit(base_level)
	return true


func _start_unit_drag(unit: Unit) -> void:
	if is_instance_valid(unit) and placement_manager:
		placement_manager.begin_placement_from_shop(unit)
