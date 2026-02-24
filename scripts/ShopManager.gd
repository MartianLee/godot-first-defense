extends Node

@export var unit_scene: PackedScene
@export var placement_manager_path: NodePath
@onready var placement_manager = get_node(placement_manager_path)

@export var reroll_cost: int = 5
var current_gold: int = 50

var shop_slots: Array = []

func _ready():
	GameEvents.gold_earned.connect(_on_gold_earned)
	GameEvents.gold_spent.connect(_on_gold_spent)

	# Apply SkillTree starting gold bonus
	current_gold += SkillTree.get_starting_gold_bonus()

	await get_tree().process_frame
	reroll(true)
	GameEvents.gold_changed.emit(current_gold)

	# SkillTree: 응급 보급 — spawn a free random 1-star unit
	if SkillTree.is_unlocked("global_emergency_supply"):
		_spawn_free_starter_unit()

func _on_gold_earned(amount: int):
	current_gold += amount
	GameEvents.gold_changed.emit(current_gold)

func _on_gold_spent(amount: int):
	current_gold -= amount
	GameEvents.gold_changed.emit(current_gold)

func reroll(is_free: bool = false):
	if is_free or current_gold >= reroll_cost:
		if not is_free:
			GameEvents.gold_spent.emit(reroll_cost)
		generate_shop_items()
	else:
		print("Not enough gold for reroll!")

func generate_shop_items():
	shop_slots.clear()
	for i in range(5):
		var type = randi() % 4
		var element = randi() % 4
		var cost = 0
		var u_name = ""
		match type:
			0: cost = 15; u_name = "Warrior"
			1: cost = 20; u_name = "Archer"
			2: cost = 30; u_name = "Mage"
			3: cost = 25; u_name = "Gunner"
		shop_slots.append({
			"type": type, "element": element,
			"cost": cost, "name": u_name, "is_sold": false
		})
	GameEvents.shop_refreshed.emit(shop_slots)

func buy_unit_from_slot(slot_index: int):
	if slot_index < 0 or slot_index >= shop_slots.size():
		return
	var item = shop_slots[slot_index]
	if item.is_sold:
		return
	if current_gold >= item.cost:
		# 기존에 드래그 중인 유닛이 있으면 먼저 안전한 위치에 배치
		placement_manager.force_drop_current()
		var new_unit = unit_scene.instantiate()
		new_unit.class_type = item.type as Unit.ClassType
		new_unit.element_type = item.element as Unit.ElementType
		get_tree().root.add_child(new_unit)
		item.is_sold = true
		GameEvents.shop_refreshed.emit(shop_slots)
		GameEvents.gold_spent.emit(item.cost)
		# 버튼 UP 이벤트가 처리된 뒤 드래그 시작 (즉시 drop_unit 방지)
		call_deferred("_start_unit_drag", new_unit)
	else:
		print("Not enough gold!")

func _start_unit_drag(unit: Unit) -> void:
	if is_instance_valid(unit) and placement_manager:
		placement_manager.selected_unit = unit
		placement_manager.is_dragging = true
		unit.is_dragging = true

func _spawn_free_starter_unit():
	if not unit_scene:
		return
	var new_unit = unit_scene.instantiate()
	new_unit.class_type = (randi() % 4) as Unit.ClassType
	new_unit.element_type = (randi() % 4) as Unit.ElementType
	get_tree().root.add_child(new_unit)
	# Place it on the field at a safe position
	new_unit.global_position = Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
