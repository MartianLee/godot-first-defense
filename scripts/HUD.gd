extends CanvasLayer

@onready var health_label: Label = $Control/HealthLabel
@onready var gold_label: Label = $Control/GoldLabel
@onready var wave_label: Label = $Control/WaveLabel
@onready var countdown_label: Label = $Control/CountdownLabel

@onready var start_screen: Panel = $Control/StartScreen
@onready var game_over_panel: Panel = $Control/GameOverPanel
@onready var final_wave_label: Label = $Control/GameOverPanel/FinalWaveLabel

@onready var shop_slots_container: HBoxContainer = $Control/ShopUI
@onready var reroll_button: Button = $Control/RerollButton

var prep_timer: float = 0.0
var is_dev_mode: bool = false

func _ready():
	# Dev mode check: if running from editor/debug, hide start screen
	is_dev_mode = OS.is_debug_build()
	
	GameEvents.base_health_changed.connect(_update_health)
	GameEvents.game_over.connect(_show_game_over)
	GameEvents.gold_changed.connect(_update_gold)
	GameEvents.wave_started.connect(_on_wave_started)
	GameEvents.preparation_started.connect(_on_prep_started)
	GameEvents.shop_refreshed.connect(_on_shop_refreshed)
	
	game_over_panel.hide()
	countdown_label.hide()
	
	if is_dev_mode:
		start_screen.hide()
		get_tree().paused = false
	else:
		start_screen.show()
		get_tree().paused = true # Pause game until start is pressed

func _process(delta):
	if prep_timer > 0:
		prep_timer -= delta
		countdown_label.text = "Next Wave in: %d" % ceil(prep_timer)
		if prep_timer <= 0:
			countdown_label.hide()

func _on_start_button_pressed():
	start_screen.hide()
	get_tree().paused = false
	print("Game Started!")

func _on_restart_button_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_shop_refreshed(slots: Array):
	var buttons = shop_slots_container.get_children()
	for i in range(buttons.size()):
		if i < slots.size():
			var item = slots[i]
			if item.is_sold:
				buttons[i].text = "SOLD"
				buttons[i].disabled = true
			else:
				buttons[i].text = "%s\n(%d G)" % [item.name, item.cost]
				buttons[i].disabled = false
			buttons[i].show()
		else:
			buttons[i].hide()

func _update_health(current: float, max_health: float):
	health_label.text = "Base HP: %d / %d" % [int(current), int(max_health)]

func _update_gold(current_gold: int):
	gold_label.text = "Gold: %d" % current_gold

func _on_wave_started(wave: int):
	wave_label.text = "Wave: %d" % wave
	countdown_label.hide()
	prep_timer = 0

func _on_prep_started(duration: float):
	prep_timer = duration
	countdown_label.show()

func _show_game_over():
	game_over_panel.show()
	final_wave_label.text = "You survived until Wave %s" % wave_label.text.split(": ")[1]
	get_tree().paused = true
