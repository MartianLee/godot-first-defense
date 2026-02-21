extends Node3D

@export var max_health: float = 20.0
var current_health: float

func _ready():
	current_health = max_health
	GameEvents.base_damaged.connect(_on_base_damaged)
	# Initial UI update
	GameEvents.base_health_changed.emit(current_health, max_health)

func _on_base_damaged(amount: int):
	current_health -= amount
	print("Base Health: ", current_health)
	GameEvents.base_health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		die()

func die():
	print("GAME OVER!")
	GameEvents.game_over.emit()
	# For now, just print. We can add UI later.
