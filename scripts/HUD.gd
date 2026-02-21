extends CanvasLayer

@onready var health_label: Label = $Control/HealthLabel
@onready var gold_label: Label = $Control/GoldLabel
@onready var wave_label: Label = $Control/WaveLabel
@onready var countdown_label: Label = $Control/CountdownLabel
@onready var synergy_label: Label = $Control/SynergyLabel
@onready var skip_button: Button = $Control/SkipPrepButton

@onready var unit_info_panel: Panel = $Control/UnitInfoPanel
@onready var unit_name_label: Label = $Control/UnitInfoPanel/NameLabel
@onready var unit_stats_label: Label = $Control/UnitInfoPanel/StatsLabel
@onready var sell_button: Button = $Control/UnitInfoPanel/SellButton

@onready var start_screen: Panel = $Control/StartScreen
@onready var game_over_panel: Panel = $Control/GameOverPanel
@onready var final_wave_label: Label = $Control/GameOverPanel/FinalWaveLabel

@onready var shop_slots_container: HBoxContainer = $Control/ShopUI
@onready var reroll_button: Button = $Control/RerollButton

var prep_timer: float = 0.0
var is_dev_mode: bool = false
var current_info_unit: Unit = null

func _ready():
	is_dev_mode = OS.is_debug_build()
	
	GameEvents.base_health_changed.connect(_update_health)
	GameEvents.game_over.connect(_show_game_over)
	GameEvents.gold_changed.connect(_update_gold)
	GameEvents.wave_started.connect(_on_wave_started)
	GameEvents.preparation_started.connect(_on_prep_started)
	GameEvents.shop_refreshed.connect(_on_shop_refreshed)
	GameEvents.synergy_updated.connect(_on_synergy_updated)
	
	game_over_panel.hide()
	countdown_label.hide()
	skip_button.hide()
	unit_info_panel.hide()
	synergy_label.text = ""
	
	if is_dev_mode:
		start_screen.hide()
		get_tree().paused = false
	else:
		start_screen.show()
		get_tree().paused = true 

func _process(delta):
	if prep_timer > 0:
		prep_timer -= delta
		countdown_label.text = "Next Wave in: %d" % ceil(prep_timer)
		if prep_timer <= 0:
			countdown_label.hide()
			skip_button.hide()
	
	if unit_info_panel.visible and is_instance_valid(current_info_unit):
		_update_unit_info_display(current_info_unit)

func show_unit_info(unit: Unit, is_selected: bool = false):
	current_info_unit = unit
	unit_info_panel.show()
	sell_button.visible = is_selected # Only show sell button if explicitly selected
	_update_unit_info_display(unit)

func hide_unit_info():
	# Don't hide if a unit is currently selected (clicked)
	var pm = get_tree().root.find_child("PlacementManager", true, false)
	if pm and pm.selected_unit_locked != null:
		return
		
	unit_info_panel.hide()
	current_info_unit = null

func _on_sell_button_pressed():
	if is_instance_valid(current_info_unit):
		current_info_unit.sell()
		hide_unit_info()
		# Clear selection in placement manager
		var pm = get_tree().root.find_child("PlacementManager", true, false)
		if pm: pm.deselect_unit()

func _update_unit_info_display(unit: Unit):
	var element_names = ["FIRE", "ICE", "ELECTRIC", "EARTH"]
	var class_names = ["Warrior", "Archer", "Mage", "Gunner"]
	
	unit_name_label.text = "%s (%d*)" % [unit.unit_name, unit.stars]
	
	var stats = "Class: %s\n" % class_names[unit.class_type]
	stats += "Element: %s\n" % element_names[unit.element_type]
	stats += "\nHP: %d / %d\n" % [int(unit.current_health), int(unit.max_health)]
	stats += "Damage: %.1f" % (unit.attack_damage * unit.damage_multiplier)
	if unit.damage_multiplier > 1.0:
		stats += " (+%d%%)" % [int((unit.damage_multiplier - 1.0) * 100)]
	
	stats += "\nSpeed: %.1f" % (unit.attack_speed * unit.speed_multiplier)
	if unit.speed_multiplier > 1.0:
		stats += " (+%d%%)" % [int((unit.speed_multiplier - 1.0) * 100)]
		
	stats += "\nRange: %.1f" % unit.attack_range
	
	unit_stats_label.text = stats

func _on_start_button_pressed():
	start_screen.hide()
	get_tree().paused = false

func _on_restart_button_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_skip_prep_pressed():
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.skip_preparation()

func _on_shop_refreshed(slots: Array):
	var buttons = shop_slots_container.get_children()
	for i in range(buttons.size()):
		if i < slots.size():
			var item = slots[i]
			if item.is_sold:
				buttons[i].text = "SOLD"
				buttons[i].disabled = true
			else:
				var element_names = ["FIRE", "ICE", "ELEC", "EARTH"]
				buttons[i].text = "%s\n%s\n(%d G)" % [item.name, element_names[item.element], item.cost]
				buttons[i].disabled = false
			buttons[i].show()
		else:
			buttons[i].hide()

func _on_synergy_updated(synergies: Dictionary):
	var text = "Active Synergies:\n"
	var has_any = false
	
	var element_names = ["FIRE", "ICE", "ELECTRIC", "EARTH"]
	var effect_descs = ["+30% Attack Damage", "Slow Enemies", "+30% Attack Speed", "+30% Max Health"]
	
	for element in range(4):
		var data = synergies[element]
		if data["count"] >= 2:
			text += "\n[ %s (%d) ] %s\n" % [element_names[element], data["count"], effect_descs[element]]
			text += "   └ %s\n" % ", ".join(data["units"])
			has_any = true
		
	synergy_label.text = text if has_any else ""

func _update_health(current: float, max_health: float):
	health_label.text = "Base HP: %d / %d" % [int(current), int(max_health)]

func _update_gold(current_gold: int):
	gold_label.text = "Gold: %d" % current_gold

func _on_wave_started(wave: int):
	wave_label.text = "Wave: %d" % wave
	countdown_label.hide()
	skip_button.hide()
	prep_timer = 0

func _on_prep_started(duration: float):
	prep_timer = duration
	countdown_label.show()
	skip_button.show()

func _show_game_over():
	game_over_panel.show()
	final_wave_label.text = "You survived until Wave %s" % wave_label.text.split(": ")[1]
	get_tree().paused = true
