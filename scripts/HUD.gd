extends CanvasLayer

@onready var health_label: Label = $Control/HealthLabel
@onready var gold_label: Label = $Control/GoldLabel
@onready var wave_label: Label = $Control/WaveLabel
@onready var countdown_label: Label = $Control/CountdownLabel
@onready var synergy_label: RichTextLabel = $Control/SynergyLabel
@onready var skip_button: Button = $Control/SkipPrepButton

@onready var unit_info_panel: Panel = $Control/UnitInfoPanel
@onready var unit_name_label: Label = $Control/UnitInfoPanel/NameLabel
@onready var unit_stats_label: Label = $Control/UnitInfoPanel/StatsLabel
@onready var sell_button: Button = $Control/UnitInfoPanel/SellButton

@onready var start_screen: Panel = $Control/StartScreen
@onready var game_over_panel: Panel = $Control/GameOverPanel
@onready var final_wave_label: Label = $Control/GameOverPanel/FinalWaveLabel

@onready var shop_slots_container: HBoxContainer = $Control/ShopUI
@onready var reroll_button: Button = $Control/ShopUI/RerollButton
@onready var control: Control = $Control

# Run-result labels (added programmatically)
var run_stats_label: Label = null
var return_lobby_button: Button = null

# 준비 단계 안내 패널 (A)
var intro_panel: Panel = null
var intro_countdown_label: Label = null
var intro_instruction_label: Label = null

# 웨이브 시작 배너 (B)
var wave_banner_panel: Panel = null
var wave_banner_label: Label = null

var prep_timer: float = 0.0
var current_info_unit: Unit = null

func _ready():
	GameEvents.base_health_changed.connect(_update_health)
	GameEvents.game_over.connect(_show_game_over)
	GameEvents.gold_changed.connect(_update_gold)
	GameEvents.wave_started.connect(_on_wave_started)
	GameEvents.preparation_started.connect(_on_prep_started)
	GameEvents.shop_refreshed.connect(_on_shop_refreshed)
	GameEvents.synergy_updated.connect(_on_synergy_updated)
	GameEvents.run_ended.connect(_on_run_ended)

	game_over_panel.hide()
	countdown_label.hide()
	skip_button.hide()
	unit_info_panel.hide()
	synergy_label.text = "[color=#555555][ 시너지 ]\n🔥 화염 0/2\n❄ 빙결 0/2\n⚡ 전기 0/2\n🌿 대지 0/2[/color]"

	# Lobby handles the pre-game flow; always start immediately
	start_screen.hide()
	get_tree().paused = false

	_build_run_result_ui()
	_build_intro_panel()
	_build_wave_banner()

func _build_run_result_ui():
	run_stats_label = Label.new()
	run_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_stats_label.text = ""
	run_stats_label.anchor_left   = 0.5
	run_stats_label.anchor_right  = 0.5
	run_stats_label.anchor_top    = 0.5
	run_stats_label.anchor_bottom = 0.5
	run_stats_label.offset_left   = -200.0
	run_stats_label.offset_top    = -38.0
	run_stats_label.offset_right  = 200.0
	run_stats_label.offset_bottom = -8.0
	game_over_panel.add_child(run_stats_label)

	return_lobby_button = Button.new()
	return_lobby_button.text = "로비로 돌아가기"
	return_lobby_button.pressed.connect(_on_return_lobby_pressed)
	return_lobby_button.anchor_left   = 0.5
	return_lobby_button.anchor_right  = 0.5
	return_lobby_button.anchor_top    = 0.5
	return_lobby_button.anchor_bottom = 0.5
	return_lobby_button.offset_left   = -100.0
	return_lobby_button.offset_top    = 54.0
	return_lobby_button.offset_right  = 100.0
	return_lobby_button.offset_bottom = 98.0
	game_over_panel.add_child(return_lobby_button)

func _process(delta):
	if prep_timer > 0:
		prep_timer -= delta
		var secs := int(ceil(prep_timer))
		countdown_label.text = "Next Wave in: %d" % secs
		if intro_panel and intro_panel.visible:
			intro_countdown_label.text = "침략까지  %d 초" % secs
		if prep_timer <= 0:
			countdown_label.hide()
			skip_button.hide()

	if unit_info_panel.visible and is_instance_valid(current_info_unit):
		_update_unit_info_display(current_info_unit)

func show_unit_info(unit: Unit, is_selected: bool = false):
	current_info_unit = unit
	unit_info_panel.show()
	sell_button.visible = is_selected
	_update_unit_info_display(unit)

func hide_unit_info():
	var pm = get_tree().root.find_child("PlacementManager", true, false)
	if pm and pm.selected_unit_locked != null:
		return
	unit_info_panel.hide()
	current_info_unit = null

func _on_sell_button_pressed():
	if is_instance_valid(current_info_unit):
		current_info_unit.sell()
		hide_unit_info()
		var pm = get_tree().root.find_child("PlacementManager", true, false)
		if pm:
			pm.deselect_unit()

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

func _on_shop_refreshed(slots: Array):
	var class_icons    := ["🐻", "🐰", "🐱", "🦊"]
	var element_labels := ["🔥", "❄", "⚡", "🌿"]
	var element_colors := [
		Color(1.0, 0.75, 0.75),  # FIRE
		Color(0.75, 0.88, 1.0),  # ICE
		Color(1.0, 1.0,  0.65),  # ELECTRIC
		Color(0.75, 1.0, 0.75),  # EARTH
	]
	var buttons = shop_slots_container.get_children()
	for i in range(1, buttons.size()):
		var slot_idx = i - 1
		if slot_idx < slots.size():
			var item = slots[slot_idx]
			if item.is_sold:
				buttons[i].text = "매진"
				buttons[i].disabled = true
				buttons[i].modulate = Color(0.45, 0.45, 0.45)
			else:
				var icon: String = class_icons[item.type]
				var el_label: String = element_labels[item.element]
				buttons[i].text = "%s %s\n%s\n%d G" % [icon, item.name, el_label, item.cost]
				buttons[i].disabled = false
				buttons[i].modulate = element_colors[item.element]
			buttons[i].show()
		else:
			buttons[i].hide()

func _on_synergy_updated(synergies: Dictionary):
	var icons    := ["🔥", "❄", "⚡", "🌿"]
	var names    := ["화염", "빙결", "전기", "대지"]
	var effects  := ["+30% 공격", "슬로우", "+30% 속도", "+30% 체력"]
	var colors   := ["#ff7777", "#88ccff", "#ffee55", "#88dd88"]
	var thresh   := SkillTree.get_synergy_threshold()

	var text := "[b][ 시너지 ][/b]\n"
	for el in range(4):
		var count: int = synergies[el]["count"]
		var active := count >= thresh
		if active:
			text += "[color=%s]%s %s  %d/%d  ✓  %s[/color]\n" % [
				colors[el], icons[el], names[el], count, thresh, effects[el]
			]
		else:
			text += "[color=#555555]%s %s  %d/%d[/color]\n" % [
				icons[el], names[el], count, thresh
			]
	synergy_label.text = text

func _update_health(current: float, max_health: float):
	health_label.text = "HP: %d / %d" % [int(current), int(max_health)]

func _update_gold(current_gold: int):
	gold_label.text = "💰 %d" % current_gold

func _on_wave_started(wave: int):
	wave_label.text = "Wave: %d" % wave
	countdown_label.hide()
	skip_button.hide()
	prep_timer = 0
	# 인트로 패널 페이드아웃
	if intro_panel and intro_panel.visible:
		var t := create_tween()
		t.tween_property(intro_panel, "modulate:a", 0.0, 0.3)
		t.tween_callback(intro_panel.hide)
	# 웨이브 시작 배너 표시
	_show_wave_banner(wave)

func _on_prep_started(wave: int, duration: float):
	prep_timer = duration
	countdown_label.show()
	skip_button.show()
	# 준비 안내 패널 표시
	if intro_panel:
		intro_instruction_label.visible = (wave == 1)
		intro_countdown_label.text = "침략까지  %d 초" % int(ceil(duration))
		intro_panel.modulate.a = 0.0
		intro_panel.show()
		var t := create_tween()
		t.tween_property(intro_panel, "modulate:a", 1.0, 0.5)

func _show_game_over():
	game_over_panel.show()
	final_wave_label.text = "Wave %s 까지 생존!" % wave_label.text.split(": ")[1]
	if run_stats_label:
		run_stats_label.text = "결과 집계 중..."
	get_tree().paused = true

func _on_run_ended(waves: int, kills: int, essence: int):
	if run_stats_label:
		run_stats_label.text = "처치: %d마리  |  획득 정수: 💎%d" % [kills, essence]
	final_wave_label.text = "Wave %d 까지 생존!" % waves

func _on_return_lobby_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")

func _on_skip_prep_pressed():
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.skip_preparation()

# ── 준비 단계 안내 패널 (A) ────────────────────────────────────────────────────
func _build_intro_panel() -> void:
	intro_panel = Panel.new()
	intro_panel.anchor_left   = 0.5
	intro_panel.anchor_right  = 0.5
	intro_panel.anchor_top    = 0.5
	intro_panel.anchor_bottom = 0.5
	intro_panel.offset_left   = -210.0
	intro_panel.offset_right  =  210.0
	intro_panel.offset_top    = -145.0
	intro_panel.offset_bottom =  135.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.14, 0.93)
	style.border_color = Color(0.65, 0.5, 0.1)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	intro_panel.add_theme_stylebox_override("panel", style)
	intro_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   22)
	margin.add_theme_constant_override("margin_right",  22)
	margin.add_theme_constant_override("margin_top",    18)
	margin.add_theme_constant_override("margin_bottom", 14)
	intro_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	# 타이틀
	var title := Label.new()
	title.text = "⚔  요새를 지켜라!"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	# 안내 문구 (웨이브 1 전용)
	intro_instruction_label = Label.new()
	intro_instruction_label.text = "상점에서 유닛을 구매한 뒤\n적의 경로 옆 땅에 배치하세요"
	intro_instruction_label.add_theme_font_size_override("font_size", 15)
	intro_instruction_label.add_theme_color_override("font_color", Color(0.82, 0.9, 1.0))
	intro_instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(intro_instruction_label)

	# 경고
	var warn := Label.new()
	warn.text = "⚠  적군 접근 중..."
	warn.add_theme_font_size_override("font_size", 14)
	warn.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(warn)

	# 카운트다운
	intro_countdown_label = Label.new()
	intro_countdown_label.text = "침략까지  -- 초"
	intro_countdown_label.add_theme_font_size_override("font_size", 22)
	intro_countdown_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45))
	intro_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(intro_countdown_label)

	# 스킵 버튼
	var skip_btn := Button.new()
	skip_btn.text = "준비 완료!"
	skip_btn.custom_minimum_size = Vector2(0, 40)
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.pressed.connect(_on_intro_skip_pressed)
	vbox.add_child(skip_btn)

	control.add_child(intro_panel)
	intro_panel.hide()

func _on_intro_skip_pressed() -> void:
	intro_panel.hide()
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.skip_preparation()

# ── 웨이브 시작 배너 (B) ───────────────────────────────────────────────────────
func _build_wave_banner() -> void:
	wave_banner_panel = Panel.new()
	wave_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.55, 0.08, 0.04, 0.92)
	style.border_color = Color(1.0, 0.5, 0.2)
	style.border_width_top    = 2
	style.border_width_bottom = 2
	wave_banner_panel.add_theme_stylebox_override("panel", style)

	wave_banner_label = Label.new()
	wave_banner_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	wave_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_banner_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	wave_banner_label.add_theme_font_size_override("font_size", 34)
	wave_banner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.3))
	wave_banner_panel.add_child(wave_banner_label)

	control.add_child(wave_banner_panel)
	wave_banner_panel.hide()

func _show_wave_banner(wave: int) -> void:
	if not wave_banner_panel:
		return
	var vp_size := get_viewport().get_visible_rect().size
	wave_banner_panel.size    = Vector2(vp_size.x, 88)
	wave_banner_panel.position = Vector2(-vp_size.x, vp_size.y * 0.5 - 44)
	wave_banner_label.text    = "⚠   WAVE %d   침략 시작!" % wave
	wave_banner_panel.modulate.a = 1.0
	wave_banner_panel.show()

	var tween := create_tween()
	tween.tween_property(wave_banner_panel, "position:x", 0.0, 0.28)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_interval(1.4)
	tween.tween_property(wave_banner_panel, "modulate:a", 0.0, 0.45)
	tween.tween_callback(wave_banner_panel.hide)

func _on_restart_button_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

# start_screen button — kept for editor compatibility but no longer shown
func _on_start_button_pressed():
	start_screen.hide()
	get_tree().paused = false
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.start_game()
