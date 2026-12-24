extends Node3D

@export var max_health: float = 20.0
var current_health: float
var is_destroyed: bool = false

func _ready():
	add_child(SceneryMeshBuilder.build(SceneryMeshBuilder.Kind.CABIN))
	max_health += SkillTree.get_base_hp_bonus()
	current_health = max_health
	GameEvents.base_damaged.connect(_on_base_damaged)
	GameEvents.base_healed.connect(_on_base_healed)
	GameEvents.base_health_changed.emit(current_health, max_health)

func _on_base_damaged(amount: int):
	current_health -= amount
	GameEvents.base_health_changed.emit(current_health, max_health)
	if current_health <= 0:
		die()

func _on_base_healed(amount: int):
	current_health = min(current_health + amount, max_health)
	GameEvents.base_health_changed.emit(current_health, max_health)

func die():
	if is_destroyed:
		return
	is_destroyed = true
	GameEvents.game_over.emit()
