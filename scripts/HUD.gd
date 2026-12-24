extends CanvasLayer

@onready var health_label: Label = $Control/HealthLabel
@onready var gold_label: Label = $Control/GoldLabel
@onready var wave_label: Label = $Control/WaveLabel
@onready var top_bar_bg: Panel = $Control/TopBarBg
@onready var synergy_bg: Panel = $Control/SynergyBg

@onready var unit_info_panel: Panel = $Control/UnitInfoPanel
@onready var unit_name_label: Label = $Control/UnitInfoPanel/NameLabel
@onready var sell_button: Button = $Control/UnitInfoPanel/SellButton

@onready var start_screen: Panel = $Control/StartScreen
@onready var game_over_panel: Panel = $Control/GameOverPanel
@onready var final_wave_label: Label = $Control/GameOverPanel/FinalWaveLabel

@onready var shop_slots_container: VBoxContainer = $Control/ShopUI
@onready var reroll_button: Button = $Control/ShopUI/RerollButton
@onready var shop_bg: Panel = $Control/ShopBg
@onready var control: Control = $Control

# 상단 바
const STAGE_ICONS: Array[String] = ["nature", "volcano", "snow", "moon"]
var health_bar: ProgressBar = null
var map_icon: TextureRect = null
var _current_wave: int = 1

# 유닛 정보 패널 (key → {row, value, bonus})
var unit_stars_label: Label = null
var unit_tags_row: HBoxContainer = null
var unit_stats_box: VBoxContainer = null
var sell_label: Label = null
var stat_rows: Dictionary = {}

# 시너지 패널 (Unit.Tag 순서)
const SYNERGY_EFFECTS: Array[String] = ["슬로우", "공격", "독뎀", "연쇄", "공속", "공뎀"]
var synergy_rows: Array[Dictionary] = []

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
const SHOP_NAME_HEIGHT := 22.0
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

	# Lobby handles the pre-game flow; always start immediately
	start_screen.hide()
	get_tree().paused = false

	control.theme = UITheme.get_theme()
	_build_top_bar()
	_build_unit_info_panel()
	_build_synergy_panel()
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
	game_over_panel.move_to_front()
	_apply_safe_area()
	_layout_side_panels()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_refresh_reroll_btn()

# ── 상단 바 ───────────────────────────────────────────────────────────────────
func _build_top_bar() -> void:
	var style := UITheme.box(UITheme.BARK, UITheme.WOOD, 0, 0)
	style.border_width_bottom = 4
	style.shadow_color = Color(UITheme.INK, 0.5)
	style.shadow_size = 6
	top_bar_bg.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16.0
	row.offset_right = -16.0
	row.offset_bottom = -4.0
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar_bg.add_child(row)

	# 체력
	row.add_child(UITheme.icon("heart", 34))
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(170, 30)
	health_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(health_bar)
	health_label.reparent(health_bar, false)
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style_bar_label(health_label, 17, UITheme.CREAM)

	# 골드
	var gold_chip := PanelContainer.new()
	gold_chip.add_theme_stylebox_override("panel", UITheme.chip())
	gold_chip.custom_minimum_size = Vector2(112, 38)
	gold_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gold_chip)
	var gold_row := HBoxContainer.new()
	gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_chip.add_child(gold_row)
	gold_row.add_child(UITheme.icon("coin", 26))
	gold_label.reparent(gold_row, false)
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_bar_label(gold_label, 21, UITheme.GOLD)

	# 웨이브 (오른쪽 끝)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.add_child(UITheme.icon("skull", 30))
	wave_label.reparent(row, false)
	_style_bar_label(wave_label, 23, UITheme.CREAM)


func _style_bar_label(lbl: Label, font_size: int, color: Color) -> void:
	lbl.add_theme_font_override("font", UITheme.font(800))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", UITheme.INK)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ── 유닛 정보 패널 ─────────────────────────────────────────────────────────────
func _build_unit_info_panel() -> void:
	unit_info_panel.add_theme_stylebox_override("panel", UITheme.panel())
	unit_name_label.add_theme_font_override("font", UITheme.font(800))
	unit_name_label.add_theme_font_size_override("font_size", 19)
	unit_name_label.clip_text = true
	unit_name_label.offset_top = 8.0
	unit_name_label.offset_bottom = 36.0

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14.0
	box.offset_right = -14.0
	box.offset_top = 34.0
	box.offset_bottom = -62.0
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_info_panel.add_child(box)
	unit_stats_box = box

	unit_stars_label = UITheme.label("★", 18, UITheme.GOLD)
	unit_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(unit_stars_label)

	unit_tags_row = HBoxContainer.new()
	unit_tags_row.alignment = BoxContainer.ALIGNMENT_CENTER
	unit_tags_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(unit_tags_row)
	box.add_child(HSeparator.new())

	for stat in [
		["hp", "heart", "체력"], ["damage", "attack", "공격"], ["speed", "speed", "공속"],
		["range", "range", "사거리"], ["area", "area", "광역"],
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UITheme.icon(stat[1], 18))
		var caption := UITheme.label(stat[2], 14, UITheme.MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var bonus := UITheme.label("", 13, Color("a5d86a"), 700)
		row.add_child(bonus)
		var value := UITheme.label("", 15, UITheme.CREAM, 700)
		row.add_child(value)
		box.add_child(row)
		stat_rows[stat[0]] = {"row": row, "value": value, "bonus": bonus}

	UITheme.style_button(sell_button, UITheme.BERRY)
	sell_label = UITheme.add_icon_text(sell_button, "coin", "판매", 16, 22)
	sell_button.offset_left = 14.0
	sell_button.offset_right = -14.0
	sell_button.offset_top = -56.0
	sell_button.offset_bottom = -12.0


# ── 시너지 패널 ────────────────────────────────────────────────────────────────
func _build_synergy_panel() -> void:
	synergy_bg.add_theme_stylebox_override("panel", UITheme.panel())
	synergy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14.0
	box.offset_right = -14.0
	box.offset_top = 10.0
	box.offset_bottom = -10.0
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	synergy_bg.add_child(box)
	box.add_child(UITheme.label("시너지", 16, UITheme.GOLD, 800))
	for tag in UITheme.TAG_NAMES.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UITheme.icon(UITheme.TAG_ICONS[tag], 21))
		row.add_child(UITheme.label(UITheme.TAG_NAMES[tag], 14, UITheme.CREAM, 700))
		var count := UITheme.label("", 14, UITheme.MUTED)
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(count)
		var effect := UITheme.label(SYNERGY_EFFECTS[tag] + "↑", 13, UITheme.TAG_COLORS[tag], 700)
		row.add_child(effect)
		box.add_child(row)
		synergy_rows.append({"row": row, "count": count, "effect": effect})
	_on_synergy_updated({})


# ── 게임 오버 패널 ─────────────────────────────────────────────────────────────
func _build_run_result_ui():
	game_over_panel.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.8), UITheme.INK, 0, 0))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.panel(UITheme.WOOD, 28))
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(360, 0)
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	game_over_panel.get_node("Label").queue_free()
	vbox.add_child(UITheme.title("오두막이 무너졌어요", 32, Color("f2857a")))
	final_wave_label.reparent(vbox, false)
	final_wave_label.add_theme_font_override("font", UITheme.font(700))
	final_wave_label.add_theme_font_size_override("font_size", 22)
	run_stats_label = UITheme.label("", 17, UITheme.MUTED)
	run_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(run_stats_label)

	var restart_button: Button = game_over_panel.get_node("RestartButton")
	restart_button.reparent(vbox, false)
	restart_button.text = "다시 도전"
	restart_button.custom_minimum_size = Vector2(0, 56)
	restart_button.add_theme_font_size_override("font_size", 21)
	UITheme.style_button(restart_button, UITheme.LEAF)

	return_lobby_button = Button.new()
	return_lobby_button.text = "로비로 돌아가기"
	return_lobby_button.custom_minimum_size = Vector2(0, 46)
	return_lobby_button.pressed.connect(_on_return_lobby_pressed)
	vbox.add_child(return_lobby_button)

func _process(delta):
	if prep_timer > 0:
		prep_timer -= delta
		var secs := int(ceil(prep_timer))
		if intro_panel and intro_panel.visible:
			intro_countdown_label.text = "%d초" % secs
		if mini_pill and mini_pill.visible and mini_pill_countdown:
			mini_pill_countdown.text = "%d초" % secs
		# 3초 후 미니 필로 축소
		if _prep_shrink_timer > 0:
			_prep_shrink_timer -= delta
			if _prep_shrink_timer <= 0:
				_shrink_to_mini_pill()

	if unit_info_panel.visible and is_instance_valid(current_info_unit):
		_update_unit_info_display(current_info_unit)

func show_unit_info(unit: Unit, is_selected: bool = false):
	if unit != current_info_unit:
		_show_unit_tags(unit)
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
	unit_name_label.text = unit.unit_name
	unit_stars_label.text = "★".repeat(unit.stars) + "☆".repeat(3 - unit.stars)
	_set_stat("hp", "%d / %d" % [int(unit.current_health), int(unit.max_health)])
	_set_stat("damage", "%.1f" % (unit.attack_damage * unit.damage_multiplier), unit.damage_multiplier)
	_set_stat("speed", "%.1f" % (unit.attack_speed * unit.speed_multiplier), unit.speed_multiplier)
	_set_stat("range", "%.1f" % unit.attack_range)
	_set_stat("area", "%.1f" % unit.get_area_radius())
	stat_rows["area"].row.visible = unit.get_area_radius() > 0.0
	sell_label.text = "판매  +%d" % unit.get_sell_value()

func _set_stat(key: String, value: String, multiplier: float = 1.0) -> void:
	stat_rows[key].value.text = value
	stat_rows[key].bonus.text = "+%d%%" % roundi((multiplier - 1.0) * 100) if multiplier > 1.0 else ""

func _show_unit_tags(unit: Unit) -> void:
	for c in unit_tags_row.get_children():
		c.queue_free()
	for tag in unit.tags:
		unit_tags_row.add_child(UITheme.icon(UITheme.TAG_ICONS[tag], 20))
		unit_tags_row.add_child(UITheme.label(UITheme.TAG_NAMES[tag], 14, UITheme.TAG_COLORS[tag], 700))

func _on_shop_refreshed(slots: Array):
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	for i in _slot_buttons.size():
		var btn := _slot_buttons[i]
		btn.visible = i < slots.size()
		if not btn.visible:
			continue
		var item: Dictionary = slots[i]
		var accent: Color = UITheme.TAG_COLORS[item.tags[0]]
		UITheme.style_card(btn, UITheme.BARK_LIGHT.lerp(accent, 0.3), accent.darkened(0.15))
		btn.disabled = item.is_sold
		btn.get_node("Content").modulate.a = 0.3 if item.is_sold else 1.0
		(btn.get_node("%Portrait") as TextureRect).texture = UITheme.portrait(item.unit_type)
		(btn.get_node("%Name") as Label).text = item.name
		var tag_box: VBoxContainer = btn.get_node("%Tags")
		for c in tag_box.get_children():
			c.free()
		for tag in item.tags:
			tag_box.add_child(UITheme.icon(UITheme.TAG_ICONS[tag], 18))
		tag_box.reset_size()
		(btn.get_node("%Price") as Label).text = "매진" if item.is_sold else str(shop_manager.get_unit_price(item))
		btn.get_node("%Coin").visible = not item.is_sold
	_refresh_shop_prices(shop_manager.current_gold)

## 살 수 없는 유닛은 그림을 어둡게, 가격을 붉게 표시
func _refresh_shop_prices(gold: int) -> void:
	for btn in _slot_buttons:
		var price: Label = btn.get_node("%Price")
		var affordable := price.text.to_int() <= gold
		price.add_theme_color_override("font_color", UITheme.GOLD if affordable else Color("ff9d8f"))
		btn.get_node("%Portrait").modulate = Color.WHITE if affordable else Color(0.55, 0.5, 0.5)

func _on_synergy_updated(synergies: Dictionary):
	var thresh := SkillTree.get_synergy_threshold()
	for tag in synergy_rows.size():
		var count: int = synergies.get(tag, {}).get("count", 0)
		var req := 1 if tag == Unit.Tag.MUSIC else thresh
		var active := count >= req
		synergy_rows[tag].count.text = "%d/%d" % [count, req]
		synergy_rows[tag].effect.visible = active
		synergy_rows[tag].row.modulate.a = 1.0 if active else (0.85 if count > 0 else 0.55)
	_refresh_unit_slot_label()

func _update_health(current: float, max_health: float):
	health_label.text = "%d / %d" % [int(current), int(max_health)]
	health_bar.max_value = max_health
	health_bar.value = current

func _update_gold(current_gold: int):
	gold_label.text = str(current_gold)
	_refresh_shop_prices(current_gold)
	_refresh_level_up_btn(current_gold)
	_refresh_reroll_btn()

func _on_wave_started(wave: int):
	_current_wave = wave
	wave_label.text = "웨이브 %d" % wave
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
		intro_countdown_label.text = "%d초" % int(ceil(duration))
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
	final_wave_label.text = "웨이브 %d까지 생존!" % _current_wave
	if run_stats_label:
		run_stats_label.text = "결과 집계 중..."
	_fade_out_bgm()
	get_tree().paused = true

func _on_run_ended(waves: int, kills: int, essence: int):
	if run_stats_label:
		run_stats_label.text = "처치 %d마리   ·   획득 정수 %d" % [kills, essence]
	final_wave_label.text = "웨이브 %d까지 생존!" % waves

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
	intro_panel.offset_top    = -150.0
	intro_panel.offset_bottom =  150.0
	intro_panel.add_theme_stylebox_override("panel", UITheme.panel())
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

	vbox.add_child(UITheme.title("오두막을 지켜라!", 30))
	vbox.add_child(HSeparator.new())

	# 안내 문구 (웨이브 1 전용)
	intro_instruction_label = Label.new()
	intro_instruction_label.text = "상점에서 유닛을 구매한 뒤\n적의 경로 옆 땅에 배치하세요"
	intro_instruction_label.add_theme_font_size_override("font_size", 18)
	intro_instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(intro_instruction_label)

	# 웨이브 유형 힌트 (특수 웨이브 시만 표시)
	intro_hint_label = Label.new()
	intro_hint_label.add_theme_font_size_override("font_size", 15)
	intro_hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	intro_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_hint_label.visible = false
	vbox.add_child(intro_hint_label)

	# 카운트다운
	var countdown_row := HBoxContainer.new()
	countdown_row.alignment = BoxContainer.ALIGNMENT_CENTER
	countdown_row.add_theme_constant_override("separation", 10)
	countdown_row.add_child(UITheme.icon("enemy", 32))
	countdown_row.add_child(UITheme.label("침략까지", 18, UITheme.MUTED))
	intro_countdown_label = UITheme.title("--초", 28)
	countdown_row.add_child(intro_countdown_label)
	vbox.add_child(countdown_row)

	# 스킵 버튼
	var skip_btn := Button.new()
	skip_btn.text = "준비 완료!"
	skip_btn.custom_minimum_size = Vector2(0, 54)
	skip_btn.add_theme_font_size_override("font_size", 20)
	UITheme.style_button(skip_btn, UITheme.LEAF)
	skip_btn.pressed.connect(_on_intro_skip_pressed)
	vbox.add_child(skip_btn)

	control.add_child(intro_panel)
	intro_panel.hide()
	_build_mini_pill()

func _build_mini_pill() -> void:
	mini_pill = _make_top_pill(UITheme.GOLD.darkened(0.3))
	mini_pill.mouse_filter = Control.MOUSE_FILTER_PASS
	var hbox: HBoxContainer = mini_pill.get_child(0)
	hbox.add_child(UITheme.icon("timer", 24))
	mini_pill_countdown = UITheme.label("--초", 18, UITheme.GOLD, 800)
	mini_pill_countdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(mini_pill_countdown)

	var skip_btn := Button.new()
	skip_btn.text = "시작"
	skip_btn.custom_minimum_size = Vector2(66, 34)
	skip_btn.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(skip_btn, UITheme.LEAF)
	skip_btn.pressed.connect(_on_intro_skip_pressed)
	hbox.add_child(skip_btn)

	control.add_child(mini_pill)
	mini_pill.hide()


## 상단 중앙의 오른쪽 절반에 놓이는 알약형 표시 (map_name_label과 겹치지 않는 위치)
func _make_top_pill(border: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UITheme.chip(border))
	pill.anchor_left  = 0.5
	pill.anchor_right = 0.5
	pill.offset_left   = 10.0
	pill.offset_right  = 190.0
	pill.offset_top    = 8.0
	pill.offset_bottom = 52.0
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hbox)
	return pill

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
	enemy_counter_pill = _make_top_pill(UITheme.BERRY)
	enemy_counter_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hbox: HBoxContainer = enemy_counter_pill.get_child(0)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(UITheme.icon("enemy", 28))
	enemy_counter_label = UITheme.label("0 / 0", 19, UITheme.CREAM, 800)
	hbox.add_child(enemy_counter_label)
	control.add_child(enemy_counter_pill)
	enemy_counter_pill.hide()

func _on_wave_enemy_count_changed(remaining: int, total: int) -> void:
	if not enemy_counter_label:
		return
	enemy_counter_label.text = "%d / %d" % [remaining, total]


# ── 웨이브 시작 배너 (B) ───────────────────────────────────────────────────────
func _build_wave_banner() -> void:
	wave_banner_panel = Panel.new()
	wave_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UITheme.box(Color(UITheme.BERRY.darkened(0.35), 0.93), UITheme.GOLD, 0, 0)
	style.border_width_top = 4
	style.border_width_bottom = 4
	wave_banner_panel.add_theme_stylebox_override("panel", style)

	wave_banner_label = UITheme.title("", 42)
	wave_banner_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	wave_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_banner_panel.add_child(wave_banner_label)

	control.add_child(wave_banner_panel)
	wave_banner_panel.hide()

func _show_wave_banner(wave: int) -> void:
	if not wave_banner_panel:
		return
	var vp_size := get_viewport().get_visible_rect().size
	wave_banner_panel.size    = Vector2(vp_size.x, 88)
	wave_banner_panel.position = Vector2(-vp_size.x, vp_size.y * 0.5 - 44)
	wave_banner_label.text    = "웨이브 %d   침략 시작!" % wave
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
	no_gold_toast = UITheme.title("골드가 부족해요", 24, Color("ff9d8f"))
	no_gold_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no_gold_toast.modulate.a = 0.0
	# 상단 바 바로 아래 중앙에 표시
	no_gold_toast.anchor_left   = 0.5
	no_gold_toast.anchor_right  = 0.5
	no_gold_toast.offset_left   = -200.0
	no_gold_toast.offset_right  = 200.0
	no_gold_toast.offset_top    = 76.0
	no_gold_toast.offset_bottom = 112.0
	control.add_child(no_gold_toast)

func _on_not_enough_gold() -> void:
	if not no_gold_toast:
		return
	if no_gold_tween:
		no_gold_tween.kill()
	no_gold_toast.text = "골드가 부족해요"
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
	# 골드 표시 바로 아래에서 시작해 위로 올라가며 페이드
	lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lbl.offset_left  = 270.0
	lbl.offset_top   = 50.0
	lbl.offset_right = 365.0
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
	shop_bg.add_theme_stylebox_override("panel", UITheme.panel())
	shop_slots_container.add_theme_constant_override("separation", 6)
	for child in shop_slots_container.get_children():
		if child.name.begins_with("Slot"):
			_slot_buttons.append(child)
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	for i in range(_slot_buttons.size(), MAX_SHOP_SLOTS):
		var btn := Button.new()
		btn.name = "Slot%d" % (i + 1)
		btn.pressed.connect(shop_manager.buy_unit_from_slot.bind(i))
		btn.hide()
		shop_slots_container.add_child(btn)
		_slot_buttons.append(btn)
	for btn in _slot_buttons:
		btn.custom_minimum_size.y = 64 # 7칸이 모두 들어가는 높이. 칸이 적으면 카드가 커진다
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_build_slot_content(btn)


## 상점 카드: 캐릭터 그림 위에 태그(왼쪽)와 가격(오른쪽), 아래 띠에 이름
func _build_slot_content(btn: Button) -> void:
	var content := Control.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)

	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_top = 1.0
	portrait.offset_bottom = -6.0 # 발은 이름 띠에 가려진다
	content.add_child(portrait)

	var strip := Panel.new()
	var strip_style := UITheme.box(Color(UITheme.INK, 0.82), UITheme.INK, 0, 0)
	strip_style.corner_radius_bottom_left = 8
	strip_style.corner_radius_bottom_right = 8
	strip.add_theme_stylebox_override("panel", strip_style)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -SHOP_NAME_HEIGHT
	content.add_child(strip)
	var name_lbl := UITheme.label("", 15, UITheme.CREAM, 700)
	name_lbl.name = "Name"
	name_lbl.clip_text = true
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	strip.add_child(name_lbl)

	var tag_box := VBoxContainer.new()
	tag_box.name = "Tags"
	tag_box.position = Vector2(4, 3)
	tag_box.add_theme_constant_override("separation", 1)
	tag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(tag_box)

	var price_row := HBoxContainer.new()
	price_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	price_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	price_row.offset_right = -6.0
	price_row.offset_top = 1.0
	price_row.add_theme_constant_override("separation", 2)
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(price_row)
	var coin := UITheme.icon("coin", 18)
	coin.name = "Coin"
	price_row.add_child(coin)
	var price := UITheme.label("", 18, UITheme.GOLD, 800)
	price.name = "Price"
	price.add_theme_color_override("font_outline_color", UITheme.INK)
	price.add_theme_constant_override("outline_size", 6)
	price_row.add_child(price)

	for n: Node in [portrait, name_lbl, tag_box, coin, price]:
		n.owner = btn
		n.unique_name_in_owner = true

func _build_base_level_ui() -> void:
	# 상점 패널 맨 위: [기지 레벨 | 유닛 수] / [레벨업 | 리롤]
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UITheme.icon("cabin", 24))
	base_level_label = UITheme.label("Lv.1", 17, UITheme.GOLD, 800)
	base_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(base_level_label)
	row.add_child(UITheme.icon("units", 22))
	unit_slot_label = UITheme.label("0/8", 16, UITheme.CREAM, 700)
	row.add_child(unit_slot_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	level_up_btn = Button.new()
	level_up_btn.pressed.connect(_on_level_up_pressed)
	UITheme.style_button(level_up_btn, UITheme.LEAF)
	actions.add_child(level_up_btn)
	reroll_button.reparent(actions, false)
	for btn: Button in [level_up_btn, reroll_button]:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 58)
		btn.add_theme_font_size_override("font_size", 15)
		btn.add_theme_constant_override("line_spacing", -2)
		btn.clip_text = true

	shop_slots_container.add_child(row)
	shop_slots_container.move_child(row, 0)
	shop_slots_container.add_child(actions)
	shop_slots_container.move_child(actions, 1)

func _on_level_up_pressed() -> void:
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if shop_manager:
		shop_manager.upgrade_base()


func _on_base_level_changed(level: int) -> void:
	if base_level_label:
		base_level_label.text = "Lv.%d" % level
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
		level_up_btn.text = "최고\n레벨"
		level_up_btn.disabled = true
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	var cost: int = shop_manager.LEVEL_UP_COSTS[level - 1]
	level_up_btn.text = "레벨업\n%dG" % cost
	level_up_btn.disabled = gold < cost


func _refresh_unit_slot_label() -> void:
	if not unit_slot_label or not is_inside_tree(): # synergy updates can arrive during a scene change
		return
	var shop_manager = get_tree().root.find_child("ShopManager", true, false)
	if not shop_manager:
		return
	var max_u: int = shop_manager.get_max_units()
	var cur_u: int = UnitManager.count_units()
	unit_slot_label.text = "%d/%d" % [cur_u, max_u]
	if cur_u >= max_u:
		unit_slot_label.add_theme_color_override("font_color", Color("f2857a"))
	else:
		unit_slot_label.add_theme_color_override("font_color", UITheme.CREAM)


func _on_unit_slots_full() -> void:
	if not no_gold_toast:
		return
	if no_gold_tween:
		no_gold_tween.kill()
	no_gold_toast.text = "유닛 자리가 가득 찼어요"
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
	# 데스크톱에서는 화면 전체 기준 값이라 창 위쪽에 빈 띠가 생긴다
	if not OS.has_feature("mobile"):
		return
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
	shop_slots_container.offset_left = shop_bg.offset_left + 10.0
	shop_slots_container.offset_right = shop_bg.offset_right - 10.0
	shop_slots_container.offset_top = panel_top + 9.0
	shop_slots_container.offset_bottom = -18.0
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
	var synergy_height: float = 214.0
	synergy_bg.offset_top = -synergy_height - 12.0
	synergy_bg.offset_bottom = -12.0

	# synergy_bg is anchored to the bottom, so convert its offset to a top-based one.
	var synergy_top: float = control.size.y + synergy_bg.offset_top
	unit_info_panel.offset_bottom = minf(unit_info_panel.offset_bottom, synergy_top - 10.0)

# ── 앱 수명주기 / 뒤로가기 ────────────────────────────────────────────────────
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			# 앱이 백그라운드로 갈 때 일시정지 (AI가 플레이할 때는 계속 진행)
			if not get_tree().paused and not AgentPlayer.active:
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
	var row := HBoxContainer.new()
	row.anchor_left   = 0.5
	row.anchor_right  = 0.5
	row.offset_left   = -190.0
	row.offset_right  =  -10.0
	row.offset_top    =  8.0
	row.offset_bottom =  52.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_icon = UITheme.icon(STAGE_ICONS[0], 28)
	row.add_child(map_icon)
	map_name_label = UITheme.label("초원", 20, UITheme.CREAM, 800)
	row.add_child(map_name_label)
	control.add_child(row)

# ── 스테이지 전환 오버레이 ──────────────────────────────────────────────────────
func _build_stage_overlay() -> void:
	# 전체화면 검정 페이드
	stage_overlay = ColorRect.new()
	stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	stage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(stage_overlay)

	# 스테이지 이름 배너 (전환 중 표시)
	stage_banner_label = UITheme.title("", 44)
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
	stage_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_banner_label.modulate.a = 0.0
	control.add_child(stage_banner_label)

func _on_stage_changing(stage_idx: int, stage_name: String, stage_icon: String) -> void:
	stage_banner_label.text = stage_name
	var t := create_tween()
	t.tween_property(stage_overlay, "color:a", 0.92, 0.35)
	t.parallel().tween_property(stage_banner_label, "modulate:a", 1.0, 0.30)

func _on_stage_changed(stage_idx: int, stage_name: String, stage_icon: String) -> void:
	if map_name_label:
		map_name_label.text = stage_name
		map_icon.texture = UITheme.texture(STAGE_ICONS[stage_idx])
	# 잠깐 배너 노출 후 페이드아웃
	var t := create_tween()
	t.tween_interval(0.20)
	t.tween_property(stage_overlay, "color:a", 0.0, 0.40)
	t.parallel().tween_property(stage_banner_label, "modulate:a", 0.0, 0.25)

# ── 유닛 배치 취소 버튼 ────────────────────────────────────────────────────────
func _build_cancel_placement_btn() -> void:
	cancel_placement_btn = Button.new()
	cancel_placement_btn.text = "배치 취소"
	cancel_placement_btn.add_theme_font_size_override("font_size", 22)
	cancel_placement_btn.custom_minimum_size = Vector2(200, 64)

	UITheme.style_button(cancel_placement_btn, UITheme.BERRY)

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
	container.offset_left   = 12.0
	container.offset_right  = 300.0
	container.offset_top    = 72.0
	container.offset_bottom = 144.0

	container.add_theme_stylebox_override("panel", UITheme.panel())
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
	reroll_button.text = "리롤\n%dG" % shop.get_reroll_price()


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
	btn.custom_minimum_size = Vector2(54, 54)
	btn.focus_mode = Control.FOCUS_NONE

	UITheme.style_card(btn, UITheme.BARK_LIGHT, rarity_color)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 0)
	btn.add_child(vbox)

	var icon_lbl := Label.new()
	icon_lbl.text = def["icon"]
	icon_lbl.add_theme_font_size_override("font_size", 28)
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
	# 유물 바 바로 아래, 왼쪽 패널들을 가리지 않는 위치
	relic_tooltip.anchor_left   = 0.0
	relic_tooltip.anchor_right  = 0.0
	relic_tooltip.anchor_top    = 0.0
	relic_tooltip.anchor_bottom = 0.0
	relic_tooltip.offset_left   = 218.0
	relic_tooltip.offset_right  = 578.0
	relic_tooltip.offset_top    = 152.0
	relic_tooltip.offset_bottom = 302.0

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
	hint_lbl.add_theme_color_override("font_color", UITheme.MUTED)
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
	relic_tooltip.add_theme_stylebox_override("panel", UITheme.panel(rarity_color))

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
	bg_style.bg_color = Color(UITheme.INK, 0.82)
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
	vbox.add_child(UITheme.title("유물 선택", 36))

	var sub := Label.new()
	sub.text = "웨이브 클리어! 유물 하나를 선택하세요."
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", UITheme.CREAM)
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
	skip_btn.custom_minimum_size = Vector2(180, 48)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
	btn.custom_minimum_size = Vector2(216, 262)

	UITheme.style_card(btn, UITheme.BARK.lerp(rarity_color, 0.08), rarity_color, 3)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.offset_left = 14.0
	vbox.offset_right = -14.0
	vbox.offset_top = 16.0
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	name_lbl.add_theme_font_override("font", UITheme.font(800))
	name_lbl.add_theme_font_size_override("font_size", 19)
	name_lbl.add_theme_color_override("font_color", UITheme.CREAM)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.custom_minimum_size = Vector2(180, 0)
	vbox.add_child(name_lbl)

	# 카테고리
	var cat_lbl := Label.new()
	cat_lbl.text = def.get("cat", "") + " 유물"
	cat_lbl.add_theme_font_size_override("font_size", 13)
	cat_lbl.add_theme_color_override("font_color", UITheme.MUTED)
	cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(cat_lbl)

	vbox.add_child(HSeparator.new())

	# 설명
	var desc_lbl := Label.new()
	desc_lbl.text = def.get("desc", "")
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", UITheme.CREAM)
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
