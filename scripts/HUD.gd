extends CanvasLayer

@onready var health_label: Label = $Control/HealthLabel
@onready var gold_label: Label = $Control/GoldLabel
@onready var wave_label: Label = $Control/WaveLabel
@onready var synergy_label: RichTextLabel = $Control/SynergyLabel
@onready var top_bar_bg: ColorRect = $Control/TopBarBg
@onready var synergy_bg: ColorRect = $Control/SynergyBg

@onready var unit_info_panel: Panel = $Control/UnitInfoPanel
@onready var unit_name_label: Label = $Control/UnitInfoPanel/NameLabel
@onready var unit_stats_label: Label = $Control/UnitInfoPanel/StatsLabel
@onready var sell_button: Button = $Control/UnitInfoPanel/SellButton

@onready var start_screen: Panel = $Control/StartScreen
@onready var game_over_panel: Panel = $Control/GameOverPanel
@onready var final_wave_label: Label = $Control/GameOverPanel/FinalWaveLabel

@onready var shop_slots_container: VBoxContainer = $Control/ShopUI
@onready var reroll_button: Button = $Control/ShopUI/RerollButton
@onready var shop_bg: ColorRect = $Control/ShopBg
@onready var control: Control = $Control

# Run-result labels (added programmatically)
var run_stats_label: Label = null
var return_lobby_button: Button = null

# 준비 단계 안내 패널 (A)
var intro_panel: Panel = null
var intro_countdown_label: Label = null
var intro_instruction_label: Label = null
var intro_hint_label: Label = null

# 웨이브 시작 배너 (B)
var wave_banner_panel: Panel = null
var wave_banner_label: Label = null

# 골드 부족 토스트 (C)
var no_gold_toast: Label = null
var no_gold_tween: Tween = null

var prep_timer: float = 0.0
var current_info_unit: Unit = null

# 미니 필 (준비 패널 3초 후 축소)
var mini_pill: PanelContainer = null
var mini_pill_countdown: Label = null
var _prep_shrink_timer: float = 0.0

# 적 수 카운터 필 (전투 중 표시)
var enemy_counter_pill: PanelContainer = null
var enemy_counter_label: Label = null

# 기지 레벨 UI
var base_level_label: Label = null
var level_up_btn: Button = null
var unit_slot_label: Label = null

# 상점 슬롯 버튼 (씬에 5개 + 기지 Lv4·5용 2개 추가 생성)
const MAX_SHOP_SLOTS: int = 7
var _slot_buttons: Array[Button] = []

# 맵 이름 / 스테이지 전환
var map_name_label: Label = null
var stage_overlay: ColorRect = null
var stage_banner_label: Label = null

# 유닛 배치 취소 버튼
var cancel_placement_btn: Button = null
var _cancel_btn_tween: Tween = null

# 유물 선택 패널
var relic_offer_panel: Panel = null
var _relic_offer_choices: Array = []

# 유물 바 (현재 보유 유물 아이콘)
var relic_bar: HBoxContainer = null
var relic_tooltip: Panel = null
var _tooltip_dismiss_tween: Tween = null

# BGM
var _bgm_battle: AudioStreamPlayer = null
var _bgm_boss: AudioStreamPlayer = null
var _current_bgm: AudioStreamPlayer = null

# Auto-pause
var _paused_by_focus_out: bool = false

func _ready():
	GameEvents.base_health_changed.connect(_update_health)
	GameEvents.game_over.connect(_show_game_over)
	GameEvents.gold_changed.connect(_update_gold)
	GameEvents.wave_started.connect(_on_wave_started)
	GameEvents.preparation_started.connect(_on_prep_started)
	GameEvents.shop_refreshed.connect(_on_shop_refreshed)
	GameEvents.synergy_updated.connect(_on_synergy_updated)
	GameEvents.run_ended.connect(_on_run_ended)
	GameEvents.not_enough_gold.connect(_on_not_enough_gold)
	GameEvents.unit_slots_full.connect(_on_unit_slots_full)
	GameEvents.base_level_changed.connect(_on_base_level_changed)
	GameEvents.wave_finished.connect(_on_wave_finished_bgm)
	GameEvents.wave_enemy_count_changed.connect(_on_wave_enemy_count_changed)
	GameEvents.stage_changing.connect(_on_stage_changing)
	GameEvents.stage_changed.connect(_on_stage_changed)
	GameEvents.placement_mode_changed.connect(_on_placement_mode_changed)
	GameEvents.relic_offer_started.connect(_on_relic_offer_started)
	GameEvents.relic_obtained.connect(_on_relic_obtained)
	GameEvents.relic_gold_shown.connect(_on_relic_gold_shown)

	game_over_panel.hide()
	unit_info_panel.hide()
	synergy_label.text = "[color=#555555][ 시너지 ]\n🌿 자연 0/2\n🛡 수호 0/2\n☠ 독 0/2\n⚡ 연쇄 0/2\n🎵 음악 0/1\n🐾 야수 0/2[/color]"

	# Lobby handles the pre-game flow; always start immediately
	start_screen.hide()
	get_tree().paused = false

	_build_run_result_ui()
	_build_intro_panel()
	_build_wave_banner()
	_build_no_gold_toast()
	_build_shop_slots()
	_build_base_level_ui()
	_build_enemy_counter()
	_build_bgm_players()
	_build_map_name_label()
	_build_stage_overlay()
	_build_cancel_placement_btn()
	_build_relic_bar()
	_build_relic_tooltip()
	_build_relic_offer_panel()
	_apply_safe_area()
	_layout_side_panels()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_refresh_reroll_btn()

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
		if intro_panel and intro_panel.visible:
			intro_countdown_label.text = "침략까지  %d 초" % secs
		if mini_pill and mini_pill.visible and mini_pill_countdown:
			mini_pill_countdown.text = "⏱  %d초" % secs
		# 3초 후 미니 필로 축소
		if _prep_shrink_timer > 0:
			_prep_shrink_timer -= delta
			if _prep_shrink_timer <= 0:
				_shrink_to_mini_pill()

	if unit_info_panel.visible and is_instance_valid(current_info_unit):
		_update_unit_info_display(current_info_unit)

func show_unit_info(unit: Unit, is_selected: bool = false):
	current_info_unit = unit
	unit_info_panel.show()
	sell_button.visible = is_selected and not unit.is_mirror_clone
	_update_unit_info_display(unit)

func hide_unit_info():
	var pm = get_tree().root.find_child("PlacementManager", true, false)
	if pm and is_instance_valid(pm.selected_unit_locked):
		return
	unit_info_panel.hide()
	current_info_unit = null

func _on_sell_button_pressed():
	if not is_instance_valid(current_info_unit):
		return
	var unit_to_sell := current_info_unit
	unit_to_sell.sell()
	var pm = get_tree().root.find_child("PlacementManager", true, false)
	if pm:
		# 상점 구매 직후 판매 시 배치 상태도 초기화
		if pm.is_placing:
			pm.end_placement()
		pm.deselect_unit()
	else:
		hide_unit_info()

func _update_unit_info_display(unit: Unit):
	var tag_names := ["자연", "수호", "독", "연쇄", "음악", "야수"]

	unit_name_label.text = "%s (%d★)" % [unit.unit_name, unit.stars]

	var tag_str := ""
	for tag in unit.tags:
		if not tag_str.is_empty():
			tag_str += " · "
		tag_str += tag_names[tag]

	var stats := "태그: %s\n" % tag_str
	stats += "\nHP: %d / %d\n" % [int(unit.current_health), int(unit.max_health)]
	stats += "공격: %.1f" % (unit.attack_damage * unit.damage_multiplier)
	if unit.damage_multiplier > 1.0:
		stats += " (+%d%%)" % [int((unit.damage_multiplier - 1.0) * 100)]
	stats += "\n속도: %.1f" % (unit.attack_speed * unit.speed_multiplier)
	if unit.speed_multiplier > 1.0:
		stats += " (+%d%%)" % [int((unit.speed_multiplier - 1.0) * 100)]
	stats += "\n사거리: %.1f" % unit.attack_range
	if unit.get_area_radius() > 0.0:
		stats += "\n광역: %.1f" % unit.get_area_radius()

	unit_stats_label.text = stats

func _on_shop_refreshed(slots: Array):
	var tag_icons := {
		Unit.Tag.NATURE: "🌿", Unit.Tag.GUARDIAN: "🛡", Unit.Tag.POISON: "☠",
		Unit.Tag.CHAIN: "⚡", Unit.Tag.MUSIC: "🎵", Unit.Tag.BEAST: "🐾"
	}
	var tag_colors := {
		Unit.Tag.NATURE:   Color(0.72, 1.0,  0.65),
		Unit.Tag.GUARDIAN: Color(0.75, 0.85, 1.0),
		Unit.Tag.POISON:   Color(0.82, 1.0,  0.78),
		Unit.Tag.CHAIN:    Color(1.0,  1.0,  0.65),
		Unit.Tag.MUSIC:    Color(1.0,  0.78, 1.0),
		Unit.Tag.BEAST:    Color(1.0,  0.85, 0.65),
	}
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	var buttons := _slot_buttons
	for i in buttons.size():
		if i < slots.size():
			var item = slots[i]
			if item.is_sold:
				buttons[i].text = "매진"
				buttons[i].disabled = true
				buttons[i].modulate = Color(0.45, 0.45, 0.45)
			else:
				var tag_str := ""
				for tag in item.tags:
					tag_str += tag_icons.get(tag, "") + " "
				buttons[i].text = "%s%s\n%d G" % [tag_str, item.name, shop_manager.get_unit_price(item)]
				buttons[i].disabled = false
				var primary_tag = item.tags[0] if not (item.tags as Array).is_empty() else Unit.Tag.BEAST
				buttons[i].modulate = tag_colors.get(primary_tag, Color.WHITE)
			buttons[i].show()
		else:
			buttons[i].hide()

func _on_synergy_updated(synergies: Dictionary):
	# Tag order matches Unit.Tag enum: NATURE=0, GUARDIAN=1, POISON=2, CHAIN=3, MUSIC=4, BEAST=5
	var icons   := ["🌿", "🛡", "☠", "⚡", "🎵", "🐾"]
	var names   := ["자연", "수호", "독", "연쇄", "음악", "야수"]
	var effects := ["+슬로우", "+공격", "+독뎀", "+연쇄", "+공속", "+공뎀"]
	var colors  := ["#88dd88", "#88aaff", "#aaee88", "#ffee55", "#ee88ff", "#ffaa55"]
	var thresh  := SkillTree.get_synergy_threshold()

	var text := "[b][ 시너지 ][/b]\n"
	for t in range(6):
		var count: int = synergies.get(t, {}).get("count", 0)
		var req := 1 if t == Unit.Tag.MUSIC else thresh
		var active := count >= req
		if active:
			text += "[color=%s]%s %s  %d/%d  ✓  %s[/color]\n" % [
				colors[t], icons[t], names[t], count, req, effects[t]
			]
		else:
			text += "[color=#555555]%s %s  %d/%d[/color]\n" % [
				icons[t], names[t], count, req
			]
	synergy_label.text = text
	_refresh_unit_slot_label()

func _update_health(current: float, max_health: float):
	health_label.text = "HP: %d / %d" % [int(current), int(max_health)]

func _update_gold(current_gold: int):
	gold_label.text = "💰 %d" % current_gold
	_refresh_level_up_btn(current_gold)
	_refresh_reroll_btn()

func _on_wave_started(wave: int):
	wave_label.text = "Wave: %d" % wave
	prep_timer = 0
	_prep_shrink_timer = 0
	if enemy_counter_pill:
		enemy_counter_pill.modulate.a = 0.0
		enemy_counter_pill.show()
		var t := create_tween()
		t.tween_property(enemy_counter_pill, "modulate:a", 1.0, 0.3)
	# 보스 웨이브(10의 배수)이면 boss BGM, 아니면 battle BGM
	if wave % 10 == 0:
		_play_bgm(_bgm_boss)
	else:
		_play_bgm(_bgm_battle)
	# 인트로 패널 + 미니 필 페이드아웃
	if intro_panel and intro_panel.visible:
		var t := create_tween()
		t.tween_property(intro_panel, "modulate:a", 0.0, 0.3)
		t.tween_callback(intro_panel.hide)
	if mini_pill and mini_pill.visible:
		var t2 := create_tween()
		t2.tween_property(mini_pill, "modulate:a", 0.0, 0.3)
		t2.tween_callback(mini_pill.hide)
	# 웨이브 시작 배너 표시
	_show_wave_banner(wave)

func _on_prep_started(wave: int, duration: float, hint: String):
	prep_timer = duration
	_prep_shrink_timer = 3.0
	if enemy_counter_pill and enemy_counter_pill.visible:
		var t := create_tween()
		t.tween_property(enemy_counter_pill, "modulate:a", 0.0, 0.3)
		t.tween_callback(enemy_counter_pill.hide)
	# 첫 준비 단계이거나 보스 웨이브 다음이면 battle BGM으로 복귀
	if not is_instance_valid(_current_bgm) or not _current_bgm.playing or _current_bgm == _bgm_boss:
		_play_bgm(_bgm_battle)
	# 미니 필 숨기고 큰 패널 표시
	if mini_pill:
		mini_pill.hide()
	if intro_panel:
		intro_instruction_label.visible = (wave == 1)
		intro_countdown_label.text = "침략까지  %d 초" % int(ceil(duration))
		if intro_hint_label:
			intro_hint_label.text = hint
			intro_hint_label.visible = not hint.is_empty()
		intro_panel.modulate.a = 0.0
		intro_panel.show()
		var t := create_tween()
		t.tween_property(intro_panel, "modulate:a", 1.0, 0.5)

func _show_game_over():
	# 유물 선택 패널이 열려 있으면 닫기
	if relic_offer_panel and relic_offer_panel.visible:
		relic_offer_panel.hide()
		get_tree().paused = false
	game_over_panel.show()
	final_wave_label.text = "Wave %s 까지 생존!" % wave_label.text.split(": ")[1]
	if run_stats_label:
		run_stats_label.text = "결과 집계 중..."
	_fade_out_bgm()
	get_tree().paused = true

func _on_run_ended(waves: int, kills: int, essence: int):
	if run_stats_label:
		run_stats_label.text = "처치: %d마리  |  획득 정수: 💎%d" % [kills, essence]
	final_wave_label.text = "Wave %d 까지 생존!" % waves

func _on_return_lobby_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")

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
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	# 안내 문구 (웨이브 1 전용)
	intro_instruction_label = Label.new()
	intro_instruction_label.text = "상점에서 유닛을 구매한 뒤\n적의 경로 옆 땅에 배치하세요"
	intro_instruction_label.add_theme_font_size_override("font_size", 18)
	intro_instruction_label.add_theme_color_override("font_color", Color(0.82, 0.9, 1.0))
	intro_instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(intro_instruction_label)

	# 경고
	var warn := Label.new()
	warn.text = "⚠  적군 접근 중..."
	warn.add_theme_font_size_override("font_size", 16)
	warn.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(warn)

	# 웨이브 유형 힌트 (특수 웨이브 시만 표시)
	intro_hint_label = Label.new()
	intro_hint_label.add_theme_font_size_override("font_size", 15)
	intro_hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	intro_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_hint_label.visible = false
	vbox.add_child(intro_hint_label)

	# 카운트다운
	intro_countdown_label = Label.new()
	intro_countdown_label.text = "침략까지  -- 초"
	intro_countdown_label.add_theme_font_size_override("font_size", 26)
	intro_countdown_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45))
	intro_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(intro_countdown_label)

	# 스킵 버튼
	var skip_btn := Button.new()
	skip_btn.text = "준비 완료!"
	skip_btn.custom_minimum_size = Vector2(0, 50)
	skip_btn.add_theme_font_size_override("font_size", 18)
	skip_btn.pressed.connect(_on_intro_skip_pressed)
	vbox.add_child(skip_btn)

	control.add_child(intro_panel)
	intro_panel.hide()
	_build_mini_pill()

func _build_mini_pill() -> void:
	mini_pill = PanelContainer.new()
	mini_pill.mouse_filter = Control.MOUSE_FILTER_PASS

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.14, 0.90)
	style.border_color = Color(0.65, 0.5, 0.1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(20)
	mini_pill.add_theme_stylebox_override("panel", style)

	# 상단 중앙의 오른쪽 절반 (map_name_label과 겹치지 않도록)
	mini_pill.anchor_left   = 0.5
	mini_pill.anchor_right  = 0.5
	mini_pill.anchor_top    = 0.0
	mini_pill.anchor_bottom = 0.0
	mini_pill.offset_left   =  10.0
	mini_pill.offset_right  =  200.0
	mini_pill.offset_top    =  8.0
	mini_pill.offset_bottom =  52.0

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   12)
	margin.add_theme_constant_override("margin_right",  12)
	margin.add_theme_constant_override("margin_top",    4)
	margin.add_theme_constant_override("margin_bottom", 4)
	mini_pill.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)

	mini_pill_countdown = Label.new()
	mini_pill_countdown.text = "⏱  --초"
	mini_pill_countdown.add_theme_font_size_override("font_size", 17)
	mini_pill_countdown.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	hbox.add_child(mini_pill_countdown)

	var sep := VSeparator.new()
	sep.custom_minimum_size = Vector2(1, 20)
	hbox.add_child(sep)

	var skip_btn := Button.new()
	skip_btn.text = "완료"
	skip_btn.flat = true
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	skip_btn.pressed.connect(_on_intro_skip_pressed)
	hbox.add_child(skip_btn)

	control.add_child(mini_pill)
	mini_pill.hide()

func _shrink_to_mini_pill() -> void:
	if not intro_panel or not mini_pill:
		return
	# 큰 패널 페이드아웃
	var t := create_tween()
	t.tween_property(intro_panel, "modulate:a", 0.0, 0.35)\
		.set_ease(Tween.EASE_IN)
	t.tween_callback(intro_panel.hide)
	# 미니 필 페이드인
	mini_pill.modulate.a = 0.0
	mini_pill.show()
	var t2 := create_tween()
	t2.tween_interval(0.2)
	t2.tween_property(mini_pill, "modulate:a", 1.0, 0.3)

func _on_intro_skip_pressed() -> void:
	_prep_shrink_timer = 0
	if intro_panel:
		intro_panel.hide()
	if mini_pill:
		mini_pill.hide()
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.skip_preparation()

# ── 적 수 카운터 필 ────────────────────────────────────────────────────────────
func _build_enemy_counter() -> void:
	enemy_counter_pill = PanelContainer.new()
	enemy_counter_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.04, 0.04, 0.88)
	style.border_color = Color(0.9, 0.35, 0.2)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	enemy_counter_pill.add_theme_stylebox_override("panel", style)

	# 상단 중앙의 오른쪽 절반 (mini_pill과 같은 위치, 전투 중에만 표시)
	enemy_counter_pill.anchor_left   = 0.5
	enemy_counter_pill.anchor_right  = 0.5
	enemy_counter_pill.anchor_top    = 0.0
	enemy_counter_pill.anchor_bottom = 0.0
	enemy_counter_pill.offset_left   =  10.0
	enemy_counter_pill.offset_right  =  200.0
	enemy_counter_pill.offset_top    =  8.0
	enemy_counter_pill.offset_bottom =  52.0

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   14)
	margin.add_theme_constant_override("margin_right",  14)
	margin.add_theme_constant_override("margin_top",    4)
	margin.add_theme_constant_override("margin_bottom", 4)
	enemy_counter_pill.add_child(margin)

	enemy_counter_label = Label.new()
	enemy_counter_label.text = "🐛  0 / 0"
	enemy_counter_label.add_theme_font_size_override("font_size", 17)
	enemy_counter_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.55))
	enemy_counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margin.add_child(enemy_counter_label)

	control.add_child(enemy_counter_pill)
	enemy_counter_pill.hide()


func _on_wave_enemy_count_changed(remaining: int, total: int) -> void:
	if not enemy_counter_label:
		return
	enemy_counter_label.text = "🐛  %d / %d" % [remaining, total]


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
	wave_banner_label.add_theme_font_size_override("font_size", 38)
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

# ── 골드 부족 토스트 (C) ────────────────────────────────────────────────────────
func _build_no_gold_toast() -> void:
	no_gold_toast = Label.new()
	no_gold_toast.text = "💰 Gold 부족!"
	no_gold_toast.add_theme_font_size_override("font_size", 21)
	no_gold_toast.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	no_gold_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	no_gold_toast.add_theme_constant_override("shadow_offset_x", 1)
	no_gold_toast.add_theme_constant_override("shadow_offset_y", 1)
	no_gold_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no_gold_toast.modulate.a = 0.0
	# 상점(오른쪽 패널) 상단 근처에 표시
	no_gold_toast.anchor_left   = 1.0
	no_gold_toast.anchor_right  = 1.0
	no_gold_toast.anchor_top    = 0.0
	no_gold_toast.anchor_bottom = 0.0
	no_gold_toast.offset_left   = -155.0
	no_gold_toast.offset_right  = -10.0
	no_gold_toast.offset_top    = 30.0
	no_gold_toast.offset_bottom = 58.0
	no_gold_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.add_child(no_gold_toast)

func _on_not_enough_gold() -> void:
	if not no_gold_toast:
		return
	if no_gold_tween:
		no_gold_tween.kill()
	no_gold_toast.text = "💰 Gold 부족!"
	no_gold_toast.modulate.a = 1.0
	no_gold_tween = create_tween()
	no_gold_tween.tween_interval(0.8)
	no_gold_tween.tween_property(no_gold_toast, "modulate:a", 0.0, 0.4)

# 유물 효과로 골드 추가 시 골드 표시 옆에 짧은 팝업 (예: "+1🌿")
func _on_relic_gold_shown(amount: int, icon: String) -> void:
	var lbl := Label.new()
	lbl.text = "+%d%s" % [amount, icon]
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.40, 0.90, 0.40))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 골드 레이블(offset_left≈210, top≈10) 바로 아래에서 시작해 위로 올라가며 페이드
	lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lbl.offset_left  = 215.0
	lbl.offset_top   = 50.0
	lbl.offset_right = 310.0
	lbl.offset_bottom = 74.0
	control.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "offset_top",    lbl.offset_top    - 36.0, 0.9)
	tw.parallel().tween_property(lbl, "offset_bottom", lbl.offset_bottom - 36.0, 0.9)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(lbl.queue_free)

# start_screen button — kept for editor compatibility but no longer shown
func _on_start_button_pressed():
	start_screen.hide()
	get_tree().paused = false
	var wave_manager = get_tree().root.find_child("WaveManager", true, false)
	if wave_manager:
		wave_manager.start_game()

# ── 기지 레벨 UI ──────────────────────────────────────────────────────────────
func _build_shop_slots() -> void:
	shop_slots_container.add_theme_constant_override("separation", 5)
	reroll_button.custom_minimum_size.y = 44
	for child in shop_slots_container.get_children():
		if child.name.begins_with("Slot"):
			_slot_buttons.append(child)
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	for i in range(_slot_buttons.size(), MAX_SHOP_SLOTS):
		var btn := Button.new()
		btn.name = "Slot%d" % (i + 1)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(shop_manager.buy_unit_from_slot.bind(i))
		btn.hide()
		shop_slots_container.add_child(btn)
		_slot_buttons.append(btn)
	for btn in _slot_buttons:
		btn.custom_minimum_size.y = 60 # 7칸이 모두 들어가는 높이


func _build_base_level_ui() -> void:
	# 상점 패널 맨 위: [기지 레벨 | 유닛 수] / [레벨업]
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	base_level_label = Label.new()
	base_level_label.text = "🏰 Lv.1"
	base_level_label.add_theme_font_size_override("font_size", 15)
	base_level_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.5))
	base_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(base_level_label)

	unit_slot_label = Label.new()
	unit_slot_label.text = "유닛: 0/8"
	unit_slot_label.add_theme_font_size_override("font_size", 14)
	unit_slot_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	unit_slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(unit_slot_label)

	level_up_btn = Button.new()
	level_up_btn.text = "레벨업"
	level_up_btn.add_theme_font_size_override("font_size", 15)
	level_up_btn.custom_minimum_size = Vector2(0, 44)
	level_up_btn.pressed.connect(_on_level_up_pressed)

	shop_slots_container.add_child(row)
	shop_slots_container.move_child(row, 0)
	shop_slots_container.add_child(level_up_btn)
	shop_slots_container.move_child(level_up_btn, 1)


func _on_level_up_pressed() -> void:
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if shop_manager:
		shop_manager.upgrade_base()


func _on_base_level_changed(level: int) -> void:
	if base_level_label:
		base_level_label.text = "🏰 Lv.%d" % level
	_refresh_level_up_btn_from_shop(level)
	_refresh_unit_slot_label()


func _refresh_level_up_btn(current_gold: int) -> void:
	if not level_up_btn:
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if not shop_manager:
		return
	var lv: int = shop_manager.base_level
	_update_level_up_btn_state(lv, current_gold)


func _refresh_level_up_btn_from_shop(level: int) -> void:
	if not level_up_btn:
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	var gold: int = shop_manager.current_gold if shop_manager else 0
	_update_level_up_btn_state(level, gold)


func _update_level_up_btn_state(level: int, gold: int) -> void:
	if level >= 5:
		level_up_btn.text = "최고 레벨"
		level_up_btn.disabled = true
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	var cost: int = shop_manager.LEVEL_UP_COSTS[level - 1]
	level_up_btn.text = "레벨업  [%dG]" % cost
	level_up_btn.disabled = gold < cost


func _refresh_unit_slot_label() -> void:
	if not unit_slot_label or not is_inside_tree(): # synergy updates can arrive during a scene change
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if not shop_manager:
		return
	var max_u: int = shop_manager.get_max_units()
	var cur_u: int = UnitManager.count_units()
	unit_slot_label.text = "유닛: %d/%d" % [cur_u, max_u]
	if cur_u >= max_u:
		unit_slot_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	else:
		unit_slot_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))


func _on_unit_slots_full() -> void:
	if not no_gold_toast:
		return
	if no_gold_tween:
		no_gold_tween.kill()
	no_gold_toast.text = "🔒 유닛 슬롯 가득!"
	no_gold_toast.modulate.a = 1.0
	no_gold_tween = create_tween()
	no_gold_tween.tween_interval(0.8)
	no_gold_tween.tween_property(no_gold_toast, "modulate:a", 0.0, 0.4)


# ── BGM ───────────────────────────────────────────────────────────────────────
func _build_bgm_players() -> void:
	_bgm_battle = _make_bgm_player("res://assets/bgm/03-battle.mp3")
	_bgm_boss   = _make_bgm_player("res://assets/bgm/04-boss.mp3")


func _make_bgm_player(path: String) -> AudioStreamPlayer:
	print("BGM] making player for: ", path, "  exists=", ResourceLoader.exists(path))
	if not ResourceLoader.exists(path):
		push_warning("BGM] file not found: " + path)
		return null
	var res = load(path)
	print("BGM] loaded=", res, "  type=", (res.get_class() if res else "null"))
	if res == null:
		push_warning("BGM] load() returned null: " + path)
		return null
	var stream := res as AudioStreamMP3
	if stream == null:
		push_warning("BGM] AudioStreamMP3 cast failed: " + path)
		return null
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = stream
	player.volume_db = -8.0
	player.autoplay = false
	add_child(player)
	print("BGM] player created ok: ", path)
	return player


func _play_bgm(next: AudioStreamPlayer) -> void:
	if not is_instance_valid(next):
		return
	if _current_bgm == next and next.playing:
		return
	# 현재 BGM 페이드아웃
	if is_instance_valid(_current_bgm) and _current_bgm.playing:
		var prev := _current_bgm
		var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_property(prev, "volume_db", -40.0, 0.7)
		t.tween_callback(prev.stop)
		t.tween_callback(func(): prev.volume_db = -8.0)
	# 새 BGM 페이드인
	_current_bgm = next
	next.volume_db = -40.0
	next.play()
	var t2 := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t2.tween_property(next, "volume_db", -8.0, 0.7)


func _fade_out_bgm() -> void:
	if not is_instance_valid(_current_bgm) or not _current_bgm.playing:
		return
	var player := _current_bgm
	_current_bgm = null
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(player, "volume_db", -40.0, 1.5)
	t.tween_callback(player.stop)
	t.tween_callback(func(): player.volume_db = -8.0)


func _on_wave_finished_bgm(_wave: int) -> void:
	# 보스 웨이브 종료 후 battle BGM 복귀는 _on_prep_started에서 처리
	pass

# ── Safe Area ─────────────────────────────────────────────────────────────────
func _apply_safe_area() -> void:
	var screen_size := Vector2(DisplayServer.screen_get_size())
	if screen_size.x == 0 or screen_size.y == 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport().get_visible_rect().size
	var sx := vp_size.x / screen_size.x
	var sy := vp_size.y / screen_size.y
	# $Control 를 safe area 안쪽으로 축소하여 모든 UI 자식이 노치 밖에 배치됨
	control.offset_left   = 0.0
	control.offset_top    =  safe.position.y * sy
	control.offset_right  = 0.0
	control.offset_bottom = -(screen_size.y - safe.end.y) * sy

func _on_viewport_resized() -> void:
	_layout_side_panels()

func _layout_side_panels() -> void:
	_layout_shop_panel()
	_layout_left_panels()

func _layout_shop_panel() -> void:
	if not is_instance_valid(shop_bg) or not is_instance_valid(shop_slots_container):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0:
		return

	# Keep the right shop panel stable across font metric / browser differences.
	var top_bar_bottom := top_bar_bg.offset_bottom if is_instance_valid(top_bar_bg) else 64.0
	var panel_width: float = clamp(vp.x * 0.16, 150.0, 220.0)
	var right_margin: float = 8.0
	var panel_top: float = top_bar_bottom + 8.0

	shop_bg.anchor_left = 1.0
	shop_bg.anchor_right = 1.0
	shop_bg.anchor_top = 0.0
	shop_bg.anchor_bottom = 1.0
	shop_bg.offset_left = -panel_width - right_margin
	shop_bg.offset_right = -right_margin
	shop_bg.offset_top = panel_top
	shop_bg.offset_bottom = -10.0

	shop_slots_container.anchor_left = 1.0
	shop_slots_container.anchor_right = 1.0
	shop_slots_container.anchor_top = 0.0
	shop_slots_container.anchor_bottom = 1.0
	shop_slots_container.offset_left = -panel_width + 6.0
	shop_slots_container.offset_right = -right_margin - 2.0
	shop_slots_container.offset_top = panel_top + 8.0
	shop_slots_container.offset_bottom = -10.0
	shop_slots_container.clip_contents = true

	for c in shop_slots_container.get_children():
		if c is Button:
			c.clip_text = true
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _layout_left_panels() -> void:
	if not is_instance_valid(unit_info_panel) or not is_instance_valid(synergy_bg):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.y <= 0:
		return
	var top_bar_bottom := top_bar_bg.offset_bottom if is_instance_valid(top_bar_bg) else 64.0

	# Keep the selected-unit panel always below the top bar.
	var panel_top: float = top_bar_bottom + 84.0
	var panel_height: float = 300.0 # fits the longest stat text
	unit_info_panel.offset_top = panel_top
	unit_info_panel.offset_bottom = panel_top + panel_height

	# Keep the synergy panel docked at the lower-left and avoid overlap on short viewports.
	var synergy_height: float = 224.0
	synergy_bg.offset_top = -synergy_height - 12.0
	synergy_bg.offset_bottom = -12.0

	# synergy_bg is anchored to the bottom, so convert its offset to a top-based one.
	var synergy_top: float = control.size.y + synergy_bg.offset_top
	unit_info_panel.offset_bottom = minf(unit_info_panel.offset_bottom, synergy_top - 10.0)

# ── 앱 수명주기 / 뒤로가기 ────────────────────────────────────────────────────
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			# 앱이 백그라운드로 갈 때 일시정지
			if not get_tree().paused:
				get_tree().paused = true
				_paused_by_focus_out = true
			# BGM 일시정지 (fade 아닌 instant pause)
			if is_instance_valid(_current_bgm) and _current_bgm.playing:
				_current_bgm.stream_paused = true

		NOTIFICATION_WM_WINDOW_FOCUS_IN:
			# 포그라운드 복귀 시 재개 (게임오버 패널이 없을 때만)
			if _paused_by_focus_out:
				_paused_by_focus_out = false
				if game_over_panel and not game_over_panel.visible:
					get_tree().paused = false
			# BGM 재개
			if is_instance_valid(_current_bgm) and not get_tree().paused:
				_current_bgm.stream_paused = false

		NOTIFICATION_WM_GO_BACK_REQUEST:
			# 전투 중 뒤로가기 — 무시 (게임오버 패널에서는 로비 버튼으로 이동)
			pass

# ── 맵 이름 라벨 (상단 바 중앙) ────────────────────────────────────────────────
func _build_map_name_label() -> void:
	map_name_label = Label.new()
	map_name_label.anchor_left   = 0.5
	map_name_label.anchor_right  = 0.5
	map_name_label.anchor_top    = 0.0
	map_name_label.anchor_bottom = 0.0
	map_name_label.offset_left   = -260.0
	map_name_label.offset_right  =  -10.0
	map_name_label.offset_top    =  10.0
	map_name_label.offset_bottom =  54.0
	map_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_name_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	map_name_label.add_theme_font_size_override("font_size", 20)
	map_name_label.add_theme_color_override("font_color", Color(0.82, 1.0, 0.72))
	map_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_name_label.text = "🌿  초원"
	control.add_child(map_name_label)

# ── 스테이지 전환 오버레이 ──────────────────────────────────────────────────────
func _build_stage_overlay() -> void:
	# 전체화면 검정 페이드
	stage_overlay = ColorRect.new()
	stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	stage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(stage_overlay)

	# 스테이지 이름 배너 (전환 중 표시)
	stage_banner_label = Label.new()
	stage_banner_label.anchor_left   = 0.5
	stage_banner_label.anchor_right  = 0.5
	stage_banner_label.anchor_top    = 0.5
	stage_banner_label.anchor_bottom = 0.5
	stage_banner_label.offset_left   = -220.0
	stage_banner_label.offset_right  =  220.0
	stage_banner_label.offset_top    = -36.0
	stage_banner_label.offset_bottom =  36.0
	stage_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_banner_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	stage_banner_label.add_theme_font_size_override("font_size", 34)
	stage_banner_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	stage_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_banner_label.modulate.a = 0.0
	control.add_child(stage_banner_label)

func _on_stage_changing(stage_idx: int, stage_name: String, stage_icon: String) -> void:
	stage_banner_label.text = "%s  %s" % [stage_icon, stage_name]
	var t := create_tween()
	t.tween_property(stage_overlay, "color:a", 0.92, 0.35)
	t.parallel().tween_property(stage_banner_label, "modulate:a", 1.0, 0.30)

func _on_stage_changed(stage_idx: int, stage_name: String, stage_icon: String) -> void:
	if map_name_label:
		map_name_label.text = "%s  %s" % [stage_icon, stage_name]
	# 잠깐 배너 노출 후 페이드아웃
	var t := create_tween()
	t.tween_interval(0.20)
	t.tween_property(stage_overlay, "color:a", 0.0, 0.40)
	t.parallel().tween_property(stage_banner_label, "modulate:a", 0.0, 0.25)

# ── 유닛 배치 취소 버튼 ────────────────────────────────────────────────────────
func _build_cancel_placement_btn() -> void:
	cancel_placement_btn = Button.new()
	cancel_placement_btn.text = "✕  배치 취소"
	cancel_placement_btn.add_theme_font_size_override("font_size", 22)
	cancel_placement_btn.custom_minimum_size = Vector2(200, 64)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.55, 0.08, 0.06, 0.92)
	style.border_color = Color(1.0, 0.4, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	cancel_placement_btn.add_theme_stylebox_override("normal", style)
	var style_h := style.duplicate() as StyleBoxFlat
	style_h.bg_color = Color(0.72, 0.12, 0.08, 0.95)
	cancel_placement_btn.add_theme_stylebox_override("hover",   style_h)
	cancel_placement_btn.add_theme_stylebox_override("pressed", style_h)
	cancel_placement_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.85))

	# 화면 하단 중앙
	cancel_placement_btn.anchor_left   = 0.5
	cancel_placement_btn.anchor_right  = 0.5
	cancel_placement_btn.anchor_top    = 1.0
	cancel_placement_btn.anchor_bottom = 1.0
	cancel_placement_btn.offset_left   = -100.0
	cancel_placement_btn.offset_right  =  100.0
	cancel_placement_btn.offset_top    = -130.0
	cancel_placement_btn.offset_bottom =  -66.0

	cancel_placement_btn.pressed.connect(_on_cancel_placement_pressed)
	control.add_child(cancel_placement_btn)
	cancel_placement_btn.hide()

func _on_placement_mode_changed(active: bool) -> void:
	_refresh_unit_slot_label()
	if cancel_placement_btn:
		# 이전 페이드아웃이 새로 띄운 버튼을 숨기지 않도록 먼저 중단
		if _cancel_btn_tween:
			_cancel_btn_tween.kill()
		_cancel_btn_tween = create_tween()
		if active:
			cancel_placement_btn.modulate.a = 0.0
			cancel_placement_btn.show()
			_cancel_btn_tween.tween_property(cancel_placement_btn, "modulate:a", 1.0, 0.18)
		else:
			_cancel_btn_tween.tween_property(cancel_placement_btn, "modulate:a", 0.0, 0.15)
			_cancel_btn_tween.tween_callback(cancel_placement_btn.hide)

func _on_cancel_placement_pressed() -> void:
	var pm = get_tree().root.find_child("PlacementManager", true, false)
	if pm:
		pm.cancel_placement()

# ── 유물 바 (보유 유물 아이콘 행) ───────────────────────────────────────────────
func _build_relic_bar() -> void:
	var container := PanelContainer.new()
	container.name = "RelicBarContainer"
	container.mouse_filter = Control.MOUSE_FILTER_PASS
	# 왼쪽 상단 (top-bar 아래), 높이 80px, 맵 넘침 방지로 너비 제한
	container.anchor_left   = 0.0
	container.anchor_right  = 0.0
	container.anchor_top    = 0.0
	container.anchor_bottom = 0.0
	container.offset_left   = 6.0
	container.offset_right  = 300.0
	container.offset_top    = 68.0
	container.offset_bottom = 148.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.10, 0.90)
	style.border_color = Color(1.0, 0.78, 0.1, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	container.add_theme_stylebox_override("panel", style)
	container.modulate.a = 0.0  # 유물 없으면 숨김
	container.hide()            # 투명해도 클릭을 막으므로 함께 숨김

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   8)
	margin.add_theme_constant_override("margin_right",  8)
	margin.add_theme_constant_override("margin_top",    6)
	margin.add_theme_constant_override("margin_bottom", 6)
	container.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode   = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	relic_bar = HBoxContainer.new()
	relic_bar.add_theme_constant_override("separation", 6)
	scroll.add_child(relic_bar)

	control.add_child(container)
	relic_bar.set_meta("container", container)


func _refresh_reroll_btn() -> void:
	if not is_instance_valid(reroll_button):
		return
	var shop = get_tree().root.find_child("ShopManager", true, false)
	if not shop:
		return
	reroll_button.text = "리롤  [%dG]" % shop.get_reroll_price()


func _on_relic_obtained(relic_id: String) -> void:
	_refresh_reroll_btn()
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if shop_manager:
		_on_shop_refreshed(shop_manager.shop_slots) # 할인 유물 반영
	if not relic_bar:
		return
	var def: Dictionary = RelicManager.RELIC_DATA.get(relic_id, {})
	if def.is_empty():
		return
	var rarity: int = def.get("rarity", 0)
	var rarity_color: Color = RelicManager.RARITY_COLORS[rarity]

	# 아이콘 버튼 (터치 가능)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(68, 68)
	btn.focus_mode = Control.FOCUS_NONE

	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.10, 0.18, 0.95)
	s.border_color = rarity_color
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", s)
	var s_h := s.duplicate() as StyleBoxFlat
	s_h.bg_color = Color(0.16, 0.20, 0.32, 0.98)
	btn.add_theme_stylebox_override("hover",   s_h)
	btn.add_theme_stylebox_override("pressed", s_h)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 0)
	btn.add_child(vbox)

	var icon_lbl := Label.new()
	icon_lbl.text = def["icon"]
	icon_lbl.add_theme_font_size_override("font_size", 34)
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon_lbl)

	btn.pressed.connect(_on_relic_icon_pressed.bind(relic_id))
	relic_bar.add_child(btn)

	# 획득 애니메이션 (살짝 팝)
	btn.scale = Vector2(0.6, 0.6)
	var pop := create_tween()
	pop.tween_property(btn, "scale", Vector2(1.15, 1.15), 0.12).set_ease(Tween.EASE_OUT)
	pop.tween_property(btn, "scale", Vector2(1.0,  1.0),  0.10).set_ease(Tween.EASE_IN)

	# 컨테이너 페이드인 (처음 유물 획득 시)
	var container: Node = relic_bar.get_meta("container")
	if container and container.modulate.a < 1.0:
		container.show()
		var t := create_tween()
		t.tween_property(container, "modulate:a", 1.0, 0.3)


func _on_relic_icon_pressed(relic_id: String) -> void:
	_show_relic_tooltip(relic_id)


# ── 유물 툴팁 팝업 ─────────────────────────────────────────────────────────────
func _build_relic_tooltip() -> void:
	relic_tooltip = Panel.new()
	relic_tooltip.mouse_filter = Control.MOUSE_FILTER_STOP
	# 왼쪽 하단 바 바로 위에 고정
	relic_tooltip.anchor_left   = 0.0
	relic_tooltip.anchor_right  = 0.0
	relic_tooltip.anchor_top    = 1.0
	relic_tooltip.anchor_bottom = 1.0
	relic_tooltip.offset_left   = 6.0
	relic_tooltip.offset_right  = 340.0
	relic_tooltip.offset_top    = -280.0
	relic_tooltip.offset_bottom = -106.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.16, 0.97)
	style.border_color = Color(1.0, 0.78, 0.1)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	relic_tooltip.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   16)
	margin.add_theme_constant_override("margin_right",  16)
	margin.add_theme_constant_override("margin_top",    14)
	margin.add_theme_constant_override("margin_bottom", 14)
	relic_tooltip.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	margin.add_child(hbox)

	# 왼쪽: 아이콘
	var icon_lbl := Label.new()
	icon_lbl.name = "TooltipIcon"
	icon_lbl.add_theme_font_size_override("font_size", 52)
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(icon_lbl)

	# 오른쪽: 텍스트
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	var rarity_lbl := Label.new()
	rarity_lbl.name = "TooltipRarity"
	rarity_lbl.add_theme_font_size_override("font_size", 14)
	vbox.add_child(rarity_lbl)

	var name_lbl := Label.new()
	name_lbl.name = "TooltipName"
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.name = "TooltipDesc"
	desc_lbl.add_theme_font_size_override("font_size", 15)
	desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.84, 0.88))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc_lbl)

	# 닫기 힌트
	var hint_lbl := Label.new()
	hint_lbl.text = "탭하면 닫힘"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.40, 0.40, 0.45))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint_lbl.offset_left   = -100.0
	hint_lbl.offset_top    = -24.0
	hint_lbl.offset_right  = -10.0
	hint_lbl.offset_bottom = -8.0
	relic_tooltip.add_child(hint_lbl)

	relic_tooltip.gui_input.connect(_on_tooltip_input)
	control.add_child(relic_tooltip)
	relic_tooltip.hide()


func _show_relic_tooltip(relic_id: String) -> void:
	var def: Dictionary = RelicManager.RELIC_DATA.get(relic_id, {})
	if def.is_empty() or not relic_tooltip:
		return

	var rarity: int = def.get("rarity", 0)
	var rarity_color: Color = RelicManager.RARITY_COLORS[rarity]

	# 스타일 테두리 색상을 희귀도에 맞게 업데이트
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.16, 0.97)
	style.border_color = rarity_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	relic_tooltip.add_theme_stylebox_override("panel", style)

	relic_tooltip.find_child("TooltipIcon",   true, false).text = def.get("icon", "?")
	var rarity_lbl: Label = relic_tooltip.find_child("TooltipRarity", true, false)
	rarity_lbl.text = "● %s" % RelicManager.RARITY_NAMES[rarity]
	rarity_lbl.add_theme_color_override("font_color", rarity_color)
	relic_tooltip.find_child("TooltipName",   true, false).text = def.get("name", "")
	relic_tooltip.find_child("TooltipDesc",   true, false).text = def.get("desc", "")

	# 기존 자동 닫기 취소 후 재시작
	if _tooltip_dismiss_tween:
		_tooltip_dismiss_tween.kill()

	relic_tooltip.modulate.a = 0.0
	relic_tooltip.show()
	var t := create_tween()
	t.tween_property(relic_tooltip, "modulate:a", 1.0, 0.18)

	# 4초 후 자동 닫기
	_tooltip_dismiss_tween = create_tween()
	_tooltip_dismiss_tween.tween_interval(4.0)
	_tooltip_dismiss_tween.tween_callback(_close_relic_tooltip)


func _close_relic_tooltip() -> void:
	if not relic_tooltip or not relic_tooltip.visible:
		return
	var t := create_tween()
	t.tween_property(relic_tooltip, "modulate:a", 0.0, 0.15)
	t.tween_callback(relic_tooltip.hide)


func _on_tooltip_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _tooltip_dismiss_tween:
			_tooltip_dismiss_tween.kill()
		_close_relic_tooltip()
	elif event is InputEventMouseButton and event.pressed:
		if _tooltip_dismiss_tween:
			_tooltip_dismiss_tween.kill()
		_close_relic_tooltip()

# ── 유물 선택 패널 ──────────────────────────────────────────────────────────────
func _build_relic_offer_panel() -> void:
	relic_offer_panel = Panel.new()
	relic_offer_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	relic_offer_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.0, 0.0, 0.0, 0.82)
	relic_offer_panel.add_theme_stylebox_override("panel", bg_style)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	relic_offer_panel.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.custom_minimum_size = Vector2(700, 0)
	center.add_child(vbox)

	# 제목
	var title := Label.new()
	title.text = "✨  유물 선택"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "웨이브 클리어! 유물 하나를 선택하세요."
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.75, 0.80, 0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	# 카드 행 (동적으로 채워짐)
	var card_row := HBoxContainer.new()
	card_row.name = "RelicCardRow"
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 16)
	vbox.add_child(card_row)

	# 건너뛰기 버튼
	var skip_btn := Button.new()
	skip_btn.text = "건너뛰기"
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
	skip_btn.custom_minimum_size = Vector2(140, 44)
	skip_btn.pressed.connect(_on_relic_skip_pressed)
	vbox.add_child(skip_btn)

	control.add_child(relic_offer_panel)
	relic_offer_panel.hide()


func _on_relic_offer_started(choices: Array) -> void:
	if not relic_offer_panel:
		return
	_relic_offer_choices = choices
	# 카드 행 초기화
	var card_row: HBoxContainer = relic_offer_panel.find_child("RelicCardRow", true, false)
	if not card_row:
		return
	for c in card_row.get_children():
		c.queue_free()

	for relic_id in choices:
		card_row.add_child(_make_relic_offer_card(relic_id))

	relic_offer_panel.modulate.a = 0.0
	relic_offer_panel.show()
	var t := create_tween()
	t.tween_property(relic_offer_panel, "modulate:a", 1.0, 0.3)
	get_tree().paused = true


func _make_relic_offer_card(relic_id: String) -> Button:
	var def: Dictionary = RelicManager.RELIC_DATA.get(relic_id, {})
	var rarity: int = def.get("rarity", 0)
	var rarity_color: Color = RelicManager.RARITY_COLORS[rarity]

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(195, 240)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.16, 0.97)
	style.border_color = rarity_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", style)
	var style_h := style.duplicate() as StyleBoxFlat
	style_h.bg_color = Color(0.13, 0.17, 0.28, 0.98)
	btn.add_theme_stylebox_override("hover",   style_h)
	btn.add_theme_stylebox_override("pressed", style_h)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	btn.add_child(vbox)

	# 희귀도 배지
	var rarity_lbl := Label.new()
	rarity_lbl.text = "● %s" % RelicManager.RARITY_NAMES[rarity]
	rarity_lbl.add_theme_font_size_override("font_size", 14)
	rarity_lbl.add_theme_color_override("font_color", rarity_color)
	rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(rarity_lbl)

	# 아이콘
	var icon_lbl := Label.new()
	icon_lbl.text = def.get("icon", "?")
	icon_lbl.add_theme_font_size_override("font_size", 52)
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# 이모지 지원을 위한 시스템 폰트 설정 (iOS 등 대응)
	var emoji_font := SystemFont.new()
	emoji_font.font_names = PackedStringArray(["Apple Color Emoji", "Noto Color Emoji", "Segoe UI Emoji", "Emoji"])
	icon_lbl.add_theme_font_override("font", emoji_font)
	
	vbox.add_child(icon_lbl)

	# 이름
	var name_lbl := Label.new()
	name_lbl.text = def.get("name", relic_id)
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", rarity_color)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.custom_minimum_size = Vector2(180, 0)
	vbox.add_child(name_lbl)

	# 카테고리
	var cat_lbl := Label.new()
	cat_lbl.text = def.get("cat", "") + " 유물"
	cat_lbl.add_theme_font_size_override("font_size", 13)
	cat_lbl.add_theme_color_override("font_color", Color(0.50, 0.50, 0.55))
	cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(cat_lbl)

	vbox.add_child(HSeparator.new())

	# 설명
	var desc_lbl := Label.new()
	desc_lbl.text = def.get("desc", "")
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.90))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(180, 0)
	vbox.add_child(desc_lbl)

	btn.pressed.connect(_on_relic_card_selected.bind(relic_id))
	return btn


func _on_relic_card_selected(relic_id: String) -> void:
	get_tree().paused = false
	RelicManager.add_relic(relic_id)  # add_relic emits relic_selection_done internally
	_hide_relic_offer_panel()


func _on_relic_skip_pressed() -> void:
	get_tree().paused = false
	GameEvents.relic_selection_done.emit()
	_hide_relic_offer_panel()


func _hide_relic_offer_panel() -> void:
	if not relic_offer_panel:
		return
	var t := create_tween()
	t.tween_property(relic_offer_panel, "modulate:a", 0.0, 0.2)
	t.tween_callback(relic_offer_panel.hide)
