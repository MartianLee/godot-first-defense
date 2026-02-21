extends Node

@export var unit_scene: PackedScene
@export var placement_manager_path: NodePath
@onready var placement_manager = get_node(placement_manager_path)

@export var reroll_cost: int = 2
var current_gold: int = 50

# List of currently available units in shop slots
# Each item: { "type": ClassType, "cost": int, "name": String, "is_sold": bool }
var shop_slots: Array = []

func _ready():
	GameEvents.gold_earned.connect(_on_gold_earned)
	GameEvents.gold_spent.connect(_on_gold_spent)
	
	# Delay initial shop generation to ensure UI is ready
	await get_tree().process_frame
	reroll(true) # Free initial reroll
	GameEvents.gold_changed.emit(current_gold)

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
		var element = randi() % 4 # 0: Fire, 1: Ice, 2: Electric, 3: Earth
		var cost = 0
		var u_name = ""
		
		match type:
			0: cost = 15; u_name = "Warrior"
			1: cost = 20; u_name = "Archer"
			2: cost = 30; u_name = "Mage"
			3: cost = 25; u_name = "Gunner"
			
		shop_slots.append({
			"type": type,
			"element": element,
			"cost": cost,
			"name": u_name,
			"is_sold": false
		})
	
	GameEvents.shop_refreshed.emit(shop_slots)

func buy_unit_from_slot(slot_index: int):
	if slot_index < 0 or slot_index >= shop_slots.size(): return
	
	var item = shop_slots[slot_index]
	if item.is_sold: return
	
	if current_gold >= item.cost:
		var new_unit = unit_scene.instantiate()
		new_unit.class_type = item.type as Unit.ClassType
		new_unit.element_type = item.element as Unit.ElementType
		get_tree().root.add_child(new_unit)
		
		# Start dragging immediately
		placement_manager.selected_unit = new_unit
		placement_manager.is_dragging = true
		new_unit.is_dragging = true
		
		# Mark as sold
		item.is_sold = true
		GameEvents.shop_refreshed.emit(shop_slots)
		
		GameEvents.gold_spent.emit(item.cost)
	else:
		print("Not enough gold!")
