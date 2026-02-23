extends Control

# ─────────────────────────────────────────────────────────────────────────────
# LobbyUI — Phase 1 screen. Builds all UI programmatically.
# ─────────────────────────────────────────────────────────────────────────────

const CATEGORIES := ["global", "warrior", "archer", "mage", "gunner"]
const CATEGORY_LABELS := {
	"global":  "🌿 전역",
	"warrior": "🐻 전사",
	"archer":  "🐰 궁수",
	"mage":    "🐱 마법사",
	"gunner":  "🦊 총잡이",
}

var current_category: String = "global"
var selected_node_id: String = ""

# Dynamic UI references
var essence_label: Label
var best_wave_label: Label
var tree_container: VBoxContainer   # rebuilt each category switch
var node_buttons: Dictionary = {}   # node_id -> Button
var detail_name_label: Label
var detail_desc_label: Label
var detail_level_label: Label
var detail_cost_label: Label
var unlock_button: Button
var reset_button: Button
var tab_buttons: Dictionary = {}    # category -> Button

func _ready() -> void:
	anchor_right  = 1.0
	anchor_bottom = 1.0

	GameEvents.essence_changed.connect(_on_essence_changed)

	_build_ui()
	_refresh_top_bar()
	_switch_category("global")

# ─── UI Construction ──────────────────────────────────────────────────────────
func _build_ui() -> void:
	# ── Background ─────────────────────────────────────────────────────────────
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.08, 0.12)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# ── Hero Banner ────────────────────────────────────────────────────────────
	var hero := _build_hero_banner()
	root_vbox.add_child(hero)

	# ── Skill Tree Section ─────────────────────────────────────────────────────
	var skill_section := _build_skill_section()
	skill_section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(skill_section)

func _build_hero_banner() -> PanelContainer:
	# Outer panel with accent background
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.22)
	style.border_color = Color(0.6, 0.45, 0.1)
	style.set_border_width_all(0)
	style.border_width_bottom = 2
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   24)
	margin.add_theme_constant_override("margin_right",  24)
	margin.add_theme_constant_override("margin_top",    20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	# 게임 타이틀
	var title := Label.new()
	title.text = "⚔  FIRST DEFENSE  ⚔"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# 서브타이틀
	var subtitle := Label.new()
	subtitle.text = "요새를 지켜라"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.78, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	# 스탯 (에센스 + 최고 기록)
	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 24)
	vbox.add_child(stats_row)

	essence_label = Label.new()
	essence_label.add_theme_font_size_override("font_size", 16)
	essence_label.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0))
	stats_row.add_child(essence_label)

	best_wave_label = Label.new()
	best_wave_label.add_theme_font_size_override("font_size", 16)
	best_wave_label.add_theme_color_override("font_color", Color(0.7, 0.9, 0.7))
	stats_row.add_child(best_wave_label)

	# 게임 시작 버튼 (메인 CTA)
	var start_btn := Button.new()
	start_btn.text = "⚔   게임 시작"
	start_btn.custom_minimum_size = Vector2(320, 60)
	start_btn.add_theme_font_size_override("font_size", 24)

	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.75, 0.42, 0.05)
	btn_style.corner_radius_top_left    = 8
	btn_style.corner_radius_top_right   = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right= 8
	btn_style.set_content_margin_all(12)
	var btn_hover := btn_style.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.9, 0.55, 0.1)
	var btn_press := btn_style.duplicate() as StyleBoxFlat
	btn_press.bg_color = Color(0.6, 0.32, 0.02)
	start_btn.add_theme_stylebox_override("normal", btn_style)
	start_btn.add_theme_stylebox_override("hover",  btn_hover)
	start_btn.add_theme_stylebox_override("pressed",btn_press)
	start_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))

	start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(start_btn)

	return panel

func _build_skill_section() -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 0)

	# 스킬 트리 헤더
	var header_bg := ColorRect.new()
	header_bg.color = Color(0.1, 0.14, 0.2)
	header_bg.custom_minimum_size = Vector2(0, 36)

	var header_label := Label.new()
	header_label.text = "  🌿 스킬 트리"
	header_label.add_theme_font_size_override("font_size", 14)
	header_label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
	header_label.set_anchors_preset(PRESET_FULL_RECT)
	header_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	header_bg.add_child(header_label)
	section.add_child(header_bg)

	var sep := HSeparator.new()
	section.add_child(sep)

	# 기존 스킬 트리 콘텐츠
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left",   16)
	margin.add_theme_constant_override("margin_right",  16)
	margin.add_theme_constant_override("margin_top",    10)
	margin.add_theme_constant_override("margin_bottom", 10)
	section.add_child(margin)

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	var left := _build_left_panel()
	content.add_child(left)

	var vsep1 := VSeparator.new()
	content.add_child(vsep1)

	var center_scroll := ScrollContainer.new()
	center_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	content.add_child(center_scroll)

	tree_container = VBoxContainer.new()
	tree_container.add_theme_constant_override("separation", 16)
	tree_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_scroll.add_child(tree_container)

	var vsep2 := VSeparator.new()
	content.add_child(vsep2)

	var right := _build_right_panel()
	right.custom_minimum_size = Vector2(245, 0)
	content.add_child(right)

	return section

func _build_top_bar() -> HBoxContainer:
	# 이 함수는 더 이상 사용하지 않음 (_build_hero_banner로 대체)
	var bar := HBoxContainer.new()
	return bar

func _build_left_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(148, 0)
	panel.add_theme_constant_override("separation", 8)

	var label := Label.new()
	label.text = "카테고리"
	label.add_theme_font_size_override("font_size", 14)
	label.modulate = Color(0.7, 0.9, 0.7)
	panel.add_child(label)

	for cat in CATEGORIES:
		var btn := Button.new()
		btn.text = CATEGORY_LABELS[cat]
		btn.toggle_mode = true
		btn.pressed.connect(_switch_category.bind(cat))
		tab_buttons[cat] = btn
		panel.add_child(btn)

	return panel

func _build_right_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 8)

	var header := Label.new()
	header.text = "노드 상세"
	header.add_theme_font_size_override("font_size", 13)
	header.modulate = Color(0.7, 0.9, 0.7)
	panel.add_child(header)

	detail_name_label = Label.new()
	detail_name_label.add_theme_font_size_override("font_size", 16)
	detail_name_label.text = "—"
	detail_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(detail_name_label)

	detail_desc_label = Label.new()
	detail_desc_label.add_theme_font_size_override("font_size", 13)
	detail_desc_label.text = ""
	detail_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_desc_label.modulate = Color(0.85, 0.85, 0.85)
	panel.add_child(detail_desc_label)

	var sep := HSeparator.new()
	panel.add_child(sep)

	detail_level_label = Label.new()
	detail_level_label.text = ""
	panel.add_child(detail_level_label)

	detail_cost_label = Label.new()
	detail_cost_label.text = ""
	detail_cost_label.modulate = Color(1.0, 0.85, 0.3)
	panel.add_child(detail_cost_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(spacer)

	unlock_button = Button.new()
	unlock_button.text = "해금 / 강화"
	unlock_button.disabled = true
	unlock_button.pressed.connect(_on_unlock_pressed)
	panel.add_child(unlock_button)

	reset_button = Button.new()
	reset_button.text = "초기화 (비용: 0 💎)"
	reset_button.disabled = true
	reset_button.modulate = Color(1.0, 0.5, 0.5)
	reset_button.pressed.connect(_on_reset_pressed)
	panel.add_child(reset_button)

	return panel

# ─── Tree Rendering ───────────────────────────────────────────────────────────
func _switch_category(cat: String) -> void:
	current_category = cat
	for c in tab_buttons:
		tab_buttons[c].button_pressed = (c == cat)
	_rebuild_tree()
	selected_node_id = ""
	_update_detail_panel("")

func _rebuild_tree() -> void:
	for child in tree_container.get_children():
		child.queue_free()
	node_buttons.clear()

	# Collect nodes for this category, sorted by tier
	var nodes_by_tier: Dictionary = {}
	for node_id in SkillTree.SKILL_NODES:
		var def: Dictionary = SkillTree.SKILL_NODES[node_id]
		if def["category"] != current_category:
			continue
		var tier: int = def["tier"]
		if not nodes_by_tier.has(tier):
			nodes_by_tier[tier] = []
		nodes_by_tier[tier].append(node_id)

	var tiers := nodes_by_tier.keys()
	tiers.sort()

	for tier in tiers:
		var tier_label := Label.new()
		tier_label.text = "Tier %d" % tier
		tier_label.add_theme_font_size_override("font_size", 13)
		tier_label.modulate = Color(0.6, 0.8, 0.6)
		tree_container.add_child(tier_label)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		tree_container.add_child(row)

		for node_id in nodes_by_tier[tier]:
			var btn := _make_node_button(node_id)
			row.add_child(btn)
			node_buttons[node_id] = btn

func _make_node_button(node_id: String) -> Button:
	var def: Dictionary = SkillTree.SKILL_NODES[node_id]
	var cur_level: int  = SkillTree.node_levels.get(node_id, 0)
	var max_level: int  = def["max_level"]

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(122, 82)
	btn.text = "%s\nLv %d / %d" % [def["name"], cur_level, max_level]
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.toggle_mode = true
	btn.pressed.connect(_on_node_button_pressed.bind(node_id))

	_style_node_button(btn, node_id)
	return btn

func _style_node_button(btn: Button, node_id: String) -> void:
	var cur_level: int = SkillTree.node_levels.get(node_id, 0)
	var def: Dictionary = SkillTree.SKILL_NODES[node_id]
	var max_level: int  = def["max_level"]

	if cur_level >= max_level:
		btn.modulate = Color(1.0, 0.84, 0.0)    # Gold — maxed
	elif SkillTree.can_unlock(node_id):
		btn.modulate = Color(0.4, 1.0, 0.4)      # Green — ready to unlock
	elif SkillTree.prerequisites_met(node_id):
		btn.modulate = Color(1.0, 0.65, 0.2)     # Orange — prereq ok, no essence
	else:
		btn.modulate = Color(0.5, 0.5, 0.5)      # Gray — locked

# ─── Node Detail Panel ────────────────────────────────────────────────────────
func _on_node_button_pressed(node_id: String) -> void:
	# Deselect previous
	if selected_node_id != "" and node_buttons.has(selected_node_id):
		node_buttons[selected_node_id].button_pressed = false
	selected_node_id = node_id
	_update_detail_panel(node_id)

func _update_detail_panel(node_id: String) -> void:
	if node_id == "":
		detail_name_label.text = "—"
		detail_desc_label.text = ""
		detail_level_label.text = ""
		detail_cost_label.text = ""
		unlock_button.disabled = true
		return

	var def: Dictionary = SkillTree.SKILL_NODES[node_id]
	var cur: int = SkillTree.node_levels.get(node_id, 0)
	var max_l: int = def["max_level"]

	detail_name_label.text = def["name"]
	detail_desc_label.text = def["desc"]
	detail_level_label.text = "레벨: %d / %d" % [cur, max_l]

	if cur >= max_l:
		detail_cost_label.text = "✓ 최대 레벨"
		unlock_button.disabled = true
	elif not SkillTree.prerequisites_met(node_id):
		detail_cost_label.text = "선행 조건 미충족"
		unlock_button.disabled = true
	else:
		var cost: int = def["costs"][cur]
		detail_cost_label.text = "비용: 💎 %d  (보유: %d)" % [cost, SkillTree.essence]
		unlock_button.disabled = not SkillTree.can_unlock(node_id)

	# Reset button
	var reset_cost := SkillTree.get_reset_cost()
	reset_button.text = "전체 초기화 (💎 %d)" % reset_cost
	reset_button.disabled = not SkillTree.can_reset()

# ─── Actions ──────────────────────────────────────────────────────────────────
func _on_unlock_pressed() -> void:
	if selected_node_id == "":
		return
	if SkillTree.unlock_or_upgrade(selected_node_id):
		_refresh_tree_buttons()
		_refresh_top_bar()
		_update_detail_panel(selected_node_id)

func _on_reset_pressed() -> void:
	SkillTree.reset_all()
	_rebuild_tree()
	_refresh_top_bar()
	selected_node_id = ""
	_update_detail_panel("")

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

# ─── Refresh Helpers ──────────────────────────────────────────────────────────
func _refresh_top_bar() -> void:
	essence_label.text   = "💎 %d" % SkillTree.essence
	best_wave_label.text = "최고 기록: Wave %d" % SkillTree.best_wave

func _refresh_tree_buttons() -> void:
	for node_id in node_buttons:
		var btn: Button = node_buttons[node_id]
		var def: Dictionary = SkillTree.SKILL_NODES[node_id]
		var cur: int = SkillTree.node_levels.get(node_id, 0)
		btn.text = "%s\nLv %d / %d" % [def["name"], cur, def["max_level"]]
		btn.button_pressed = (node_id == selected_node_id)
		_style_node_button(btn, node_id)

func _on_essence_changed(_amount: int) -> void:
	_refresh_top_bar()
	_refresh_tree_buttons()
	if selected_node_id != "":
		_update_detail_panel(selected_node_id)
