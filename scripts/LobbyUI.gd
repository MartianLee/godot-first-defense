extends Control

# ─────────────────────────────────────────────────────────────────────────────
# LobbyUI — 4-tab lobby: 시작 / 기록 / 도감 / 성장
# ─────────────────────────────────────────────────────────────────────────────

# ── 유물 도감 데이터 (PRD §3.4, RelicManager 구현 전까지 여기서 관리) ─────────
const RELIC_DATA: Dictionary = {
	# ── 전투 유물 ────────────────────────────────────────────────────────────
	"shield_worn":      {"name": "낡은 방패",      "icon": "🛡", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 최대 HP +15%"},
	"stone_sharp":      {"name": "예리한 돌",      "icon": "🗡", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 공격력 +10%"},
	"feather_light":    {"name": "빛의 깃털",      "icon": "🪶", "rarity": 0, "cat": "전투",
		"desc": "모든 유닛 공격속도 +12%"},
	"sword_moonlight":  {"name": "달빛 검",        "icon": "🌙", "rarity": 1, "cat": "전투",
		"desc": "웨이브 시작 시 무작위 유닛 1기\n공격력 +50% (해당 웨이브)"},
	"eye_eagle":        {"name": "독수리 눈",      "icon": "👁", "rarity": 1, "cat": "전투",
		"desc": "모든 유닛 공격 사거리 +1.5"},
	"seal_leech":       {"name": "흡혈의 인장",    "icon": "💉", "rarity": 1, "cat": "전투",
		"desc": "적 처치 시 해당 유닛 최대 HP 6% 회복"},
	"rune_explosion":   {"name": "폭발 룬",        "icon": "💥", "rarity": 2, "cat": "전투",
		"desc": "공격 착탄 시 반경 1m 내 적에게\n20% 추가 광역 피해"},
	"sword_infinite":   {"name": "무한의 검",      "icon": "⚔", "rarity": 3, "cat": "전투",
		"desc": "배치 유닛 수 × 5% 공격력 증가\n(최대 +60%)"},
	# ── 경제 유물 ────────────────────────────────────────────────────────────
	"contract_trader":  {"name": "무역상의 계약",  "icon": "📜", "rarity": 0, "cat": "경제",
		"desc": "모든 유닛 구매가 -3G (최소 1G)"},
	"seal_banker":      {"name": "은행가의 인장",  "icon": "🏦", "rarity": 0, "cat": "경제",
		"desc": "매 준비 단계 시작 시 +8G"},
	"dice_luck":        {"name": "운의 주사위",    "icon": "🎲", "rarity": 0, "cat": "경제",
		"desc": "상점 리롤 비용 -2G (최소 1G)"},
	"axe_plunder":      {"name": "약탈자의 도끼",  "icon": "🪓", "rarity": 1, "cat": "경제",
		"desc": "적 처치 시 12% 확률로 +5G 추가"},
	"invest_wise":      {"name": "현명한 투자",    "icon": "📈", "rarity": 1, "cat": "경제",
		"desc": "웨이브 클리어 보너스 골드 ×2"},
	"hand_midas":       {"name": "마이다스의 손",  "icon": "✋", "rarity": 2, "cat": "경제",
		"desc": "유닛 판매 환급률 100%\n(원가 전액 환불)"},
	"heart_golden":     {"name": "황금 심장",      "icon": "💛", "rarity": 3, "cat": "경제",
		"desc": "오두막이 피해를 받을 때마다 +12G\n(고위험 고수익)"},
	# ── 시너지 유물 ──────────────────────────────────────────────────────────
	"book_nature":      {"name": "자연의 경전",    "icon": "🌿", "rarity": 1, "cat": "시너지",
		"desc": "[자연] 시너지: 처치 골드 +2\n이동속도 추가 -15%"},
	"oath_steel":       {"name": "강철 서약",      "icon": "🛡", "rarity": 1, "cat": "시너지",
		"desc": "[수호] 유닛 사망 시 주변 아군\n공격력 +25% (5초)"},
	"poison_compendium":{"name": "독 집대성",      "icon": "☠", "rarity": 1, "cat": "시너지",
		"desc": "[독] 사망 시 주변 2m 적에게\n독 스택 4 즉시 전이"},
	"resonance_chain":  {"name": "연쇄 공명",      "icon": "⚡", "rarity": 1, "cat": "시너지",
		"desc": "[연쇄] 공격 첫 타겟에게 +15% 피해"},
	"chord_sky":        {"name": "하늘의 화음",    "icon": "🎵", "rarity": 1, "cat": "시너지",
		"desc": "[음악] 시너지 활성 시 전체 아군\n최대 HP +20%"},
	"fury_beast":       {"name": "야수의 분노",    "icon": "🦁", "rarity": 1, "cat": "시너지",
		"desc": "[야수] HP 50% 이하 시 공격력 +35%"},
	# ── 특수 유물 ────────────────────────────────────────────────────────────
	"codex_old":        {"name": "오래된 도감",    "icon": "📖", "rarity": 0, "cat": "특수",
		"desc": "상점에 동일 유닛 2개 이상 등장\n확률 +30%"},
	"device_alchemy":   {"name": "연금 장치",      "icon": "⚗", "rarity": 1, "cat": "특수",
		"desc": "3합체 성공 시마다 +10G 환급"},
	"device_time":      {"name": "시간 왜곡 장치", "icon": "⏳", "rarity": 1, "cat": "특수",
		"desc": "준비 단계 시간 +8초"},
	"egg_mysterious":   {"name": "신비한 알",      "icon": "🥚", "rarity": 2, "cat": "특수",
		"desc": "매 5웨이브 클리어마다\n무작위 1성 유닛 1기 무료"},
	"mirror_clone":     {"name": "분신의 거울",    "icon": "🪞", "rarity": 2, "cat": "특수",
		"desc": "웨이브 시작 시 공격력 최고 유닛의\n환영 복사본 소환 (웨이브 종료 시 소멸)"},
	"heart_regen":      {"name": "재생의 심장",    "icon": "💚", "rarity": 2, "cat": "특수",
		"desc": "웨이브 클리어 시 오두막 HP +2 회복"},
	"crown_fate":       {"name": "운명의 왕관",    "icon": "👑", "rarity": 3, "cat": "특수",
		"desc": "보유 유물 수 × 4% 공격력 증가\n(유물 10개 = +40%)"},
}

const RARITY_COLORS: Array[Color] = [
	Color(0.75, 0.75, 0.75),   # 0 🟢 일반  — 회색
	Color(0.35, 0.60, 1.00),   # 1 🔵 비범  — 파랑
	Color(0.75, 0.35, 1.00),   # 2 🟣 희귀  — 보라
	Color(1.00, 0.78, 0.10),   # 3 🟡 전설  — 황금
]
const RARITY_NAMES: Array[String] = ["일반", "비범", "희귀", "전설"]

# ── 스킬 트리 ─────────────────────────────────────────────────────────────────
const SKILL_CATEGORIES  := ["global", "warrior", "archer", "mage", "gunner"]
const SKILL_CAT_LABELS  := {
	"global":  "🌿 전역",
	"warrior": "🐻 전사",
	"archer":  "🐰 궁수",
	"mage":    "🐱 마법사",
	"gunner":  "🦊 총잡이",
}

# ── 상태 ──────────────────────────────────────────────────────────────────────
var current_tab: int = 0          # 0=시작, 1=기록, 2=도감, 3=성장
var skill_category: String = "global"
var selected_node_id: String = ""

# ── UI 참조 ───────────────────────────────────────────────────────────────────
var essence_label: Label
var best_wave_label: Label
var tab_panels: Array[Control] = []
var tab_btns: Array[Button] = []

# 도감 상세
var codex_detail_box: VBoxContainer
var codex_tooltip_panel: PanelContainer

# 성장 탭
var skill_cat_btns: Dictionary = {}
var skill_tree_container: VBoxContainer
var skill_node_btns: Dictionary = {}
var detail_name_lbl: Label
var detail_desc_lbl: Label
var detail_level_lbl: Label
var detail_cost_lbl: Label
var unlock_btn: Button
var reset_btn: Button

# BGM
var _bgm: AudioStreamPlayer = null

# Safe Area / 뒤로가기
var _root_vbox: VBoxContainer = null
var _quit_confirm: Panel = null

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	anchor_right  = 1.0
	anchor_bottom = 1.0
	GameEvents.essence_changed.connect(_on_essence_changed)
	_build_ui()
	_refresh_header()
	_switch_tab(0)
	_start_lobby_bgm()
	_apply_safe_area()


func _start_lobby_bgm() -> void:
	var path := "res://assets/bgm/01-lobby.mp3"
	print("BGM] exists=", ResourceLoader.exists(path))
	if not ResourceLoader.exists(path):
		push_warning("BGM] lobby mp3 not found: " + path)
		return
	var res = load(path)
	print("BGM] loaded res=", res, "  type=", (res.get_class() if res else "null"))
	if res == null:
		push_warning("BGM] load() returned null")
		return
	var stream := res as AudioStreamMP3
	print("BGM] cast to AudioStreamMP3=", stream)
	if stream == null:
		push_warning("BGM] AudioStreamMP3 cast failed")
		return
	stream.loop = true
	_bgm = AudioStreamPlayer.new()
	_bgm.stream = stream
	_bgm.volume_db = -8.0
	add_child(_bgm)
	_bgm.play()
	print("BGM] lobby bgm playing, stream=", _bgm.stream, " playing=", _bgm.playing)
	# AudioServer 상태 진단
	print("BGM] bus_count=", AudioServer.get_bus_count())
	for i in AudioServer.get_bus_count():
		print("  bus[%d] name=%s  vol=%.1f dB  mute=%s  solo=%s" % [
			i,
			AudioServer.get_bus_name(i),
			AudioServer.get_bus_volume_db(i),
			AudioServer.is_bus_mute(i),
			AudioServer.is_bus_solo(i),
		])
	print("BGM] player bus=", _bgm.bus, "  player volume_db=", _bgm.volume_db)

# ═══════════════════════════════════════════════════════════════════════════════
# UI 전체 구조 빌드
# ═══════════════════════════════════════════════════════════════════════════════
func _build_ui() -> void:
	# 배경
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.08, 0.12)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	_root_vbox = root

	root.add_child(_build_header())
	root.add_child(_build_tab_bar())

	# 컨텐츠 영역
	var content := _make_panel_bg()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)

	var content_margin := MarginContainer.new()
	content_margin.set_anchors_preset(PRESET_FULL_RECT)
	content_margin.add_theme_constant_override("margin_left",   0)
	content_margin.add_theme_constant_override("margin_right",  0)
	content_margin.add_theme_constant_override("margin_top",    0)
	content_margin.add_theme_constant_override("margin_bottom", 0)
	content.add_child(content_margin)

	var stack := Control.new()
	stack.set_anchors_preset(PRESET_FULL_RECT)
	content_margin.add_child(stack)

	var panels: Array[Control] = [
		_build_start_panel(),
		_build_history_panel(),
		_build_codex_panel(),
		_build_skill_panel(),
	]
	for p in panels:
		p.set_anchors_preset(PRESET_FULL_RECT)
		stack.add_child(p)
		tab_panels.append(p)

# ── 헤더 ──────────────────────────────────────────────────────────────────────
func _build_header() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.22)
	style.border_color = Color(0.6, 0.45, 0.1)
	style.set_border_width_all(0)
	style.border_width_bottom = 2
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   20)
	margin.add_theme_constant_override("margin_right",  20)
	margin.add_theme_constant_override("margin_top",    14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 0)
	margin.add_child(hbox)

	var title := Label.new()
	title.text = "⚔  FIRST DEFENSE"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title)

	var stats_vbox := VBoxContainer.new()
	stats_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(stats_vbox)

	essence_label = Label.new()
	essence_label.add_theme_font_size_override("font_size", 17)
	essence_label.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0))
	essence_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_vbox.add_child(essence_label)

	best_wave_label = Label.new()
	best_wave_label.add_theme_font_size_override("font_size", 15)
	best_wave_label.add_theme_color_override("font_color", Color(0.7, 0.9, 0.7))
	best_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_vbox.add_child(best_wave_label)

	return panel

# ── 탭 바 ─────────────────────────────────────────────────────────────────────
func _build_tab_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 0)
	var style_bg := StyleBoxFlat.new()
	style_bg.bg_color = Color(0.07, 0.10, 0.18)

	var labels := ["🗡  시작", "📜  기록", "🏺  도감", "🌿  성장"]
	for i in labels.size():
		var btn := Button.new()
		btn.text = labels[i]
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 52)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(_switch_tab.bind(i))
		tab_btns.append(btn)
		bar.add_child(btn)

	return bar

func _make_panel_bg() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12)
	panel.add_theme_stylebox_override("panel", style)
	return panel

# ══════════════════════════════════════════════════════════════════════════════
# 탭 0: 시작
# ══════════════════════════════════════════════════════════════════════════════
func _build_start_panel() -> Control:
	var panel := Control.new()

	# CenterContainer로 감싸야 vbox가 패널 정중앙에 배치됨
	# (PRESET_CENTER만 쓰면 vbox의 좌상단이 중앙에 오는 버그 발생)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	panel.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.custom_minimum_size = Vector2(360, 0)
	center.add_child(vbox)

	# 서브타이틀
	var subtitle := Label.new()
	subtitle.text = "요새를 지켜라"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.78, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	# 마지막 기록 미리보기
	var last_run_lbl := Label.new()
	last_run_lbl.name = "LastRunLabel"
	last_run_lbl.add_theme_font_size_override("font_size", 16)
	last_run_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	last_run_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	last_run_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(last_run_lbl)

	# 게임 시작 버튼
	var start_btn := Button.new()
	start_btn.text = "⚔   게임 시작"
	start_btn.custom_minimum_size = Vector2(320, 72)
	start_btn.add_theme_font_size_override("font_size", 28)

	var s := StyleBoxFlat.new()
	s.bg_color         = Color(0.75, 0.42, 0.05)
	s.corner_radius_top_left    = 10
	s.corner_radius_top_right   = 10
	s.corner_radius_bottom_left = 10
	s.corner_radius_bottom_right = 10
	s.set_content_margin_all(14)
	var sh := s.duplicate() as StyleBoxFlat; sh.bg_color = Color(0.90, 0.55, 0.10)
	var sp := s.duplicate() as StyleBoxFlat; sp.bg_color = Color(0.60, 0.32, 0.02)
	start_btn.add_theme_stylebox_override("normal",  s)
	start_btn.add_theme_stylebox_override("hover",   sh)
	start_btn.add_theme_stylebox_override("pressed", sp)
	start_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(start_btn)

	return panel

func _refresh_start_tab() -> void:
	# 최근 기록 한 줄 미리보기
	var lbl: Label = tab_panels[0].find_child("LastRunLabel", true, false)
	if not lbl:
		return
	if SkillTree.run_history.is_empty():
		lbl.text = "아직 기록이 없습니다. 첫 번째 런을 시작하세요!"
	else:
		var r: Dictionary = SkillTree.run_history[0]
		lbl.text = "마지막 런: Wave %d 생존  |  적 %d마리  |  정수 +%d" % [r["wave"], r["kills"], r["essence"]]

# ══════════════════════════════════════════════════════════════════════════════
# 탭 1: 기록
# ══════════════════════════════════════════════════════════════════════════════
func _build_history_panel() -> Control:
	var panel := Control.new()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   20)
	margin.add_theme_constant_override("margin_right",  20)
	margin.add_theme_constant_override("margin_top",    16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "📜  지난 기록 (최근 10판)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.name = "HistoryList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	return panel

func _refresh_history_tab() -> void:
	var list: VBoxContainer = tab_panels[1].find_child("HistoryList", true, false)
	if not list:
		return
	for c in list.get_children():
		c.queue_free()

	if SkillTree.run_history.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "기록이 없습니다. 게임을 완료하면 기록이 남습니다."
		empty_lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
		empty_lbl.add_theme_font_size_override("font_size", 17)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty_lbl)
		return

	for i: int in SkillTree.run_history.size():
		var r: Dictionary = SkillTree.run_history[i]
		list.add_child(_make_history_row(i + 1, r))

func _make_history_row(rank: int, r: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.13, 0.20) if rank % 2 == 0 else Color(0.08, 0.11, 0.17)
	style.corner_radius_top_left    = 6
	style.corner_radius_top_right   = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	if rank == 1:
		style.border_color = Color(1.0, 0.78, 0.1)
		style.set_border_width_all(1)
	row.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   14)
	margin.add_theme_constant_override("margin_right",  14)
	margin.add_theme_constant_override("margin_top",    10)
	margin.add_theme_constant_override("margin_bottom", 10)
	row.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	margin.add_child(hbox)

	# 순위
	var rank_lbl := Label.new()
	rank_lbl.text = "#%d" % rank
	rank_lbl.add_theme_font_size_override("font_size", 18)
	var rank_col := Color(1.0, 0.78, 0.1) if rank == 1 else Color(0.55, 0.55, 0.55)
	rank_lbl.add_theme_color_override("font_color", rank_col)
	rank_lbl.custom_minimum_size = Vector2(40, 0)
	hbox.add_child(rank_lbl)

	# 웨이브
	var wave_lbl := Label.new()
	wave_lbl.text = "Wave %d" % r.get("wave", 0)
	wave_lbl.add_theme_font_size_override("font_size", 20)
	wave_lbl.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	wave_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(wave_lbl)

	# 적 처치
	var kills_lbl := Label.new()
	kills_lbl.text = "👾 %d" % r.get("kills", 0)
	kills_lbl.add_theme_font_size_override("font_size", 17)
	kills_lbl.add_theme_color_override("font_color", Color(0.8, 0.5, 0.5))
	kills_lbl.custom_minimum_size = Vector2(88, 0)
	kills_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(kills_lbl)

	# 정수
	var ess_lbl := Label.new()
	ess_lbl.text = "💎 +%d" % r.get("essence", 0)
	ess_lbl.add_theme_font_size_override("font_size", 17)
	ess_lbl.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0))
	ess_lbl.custom_minimum_size = Vector2(96, 0)
	ess_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(ess_lbl)

	# 날짜
	var date_lbl := Label.new()
	date_lbl.text = r.get("date", "")
	date_lbl.add_theme_font_size_override("font_size", 15)
	date_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	date_lbl.custom_minimum_size = Vector2(108, 0)
	date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(date_lbl)

	return row

# ══════════════════════════════════════════════════════════════════════════════
# 탭 2: 도감
# ══════════════════════════════════════════════════════════════════════════════
func _build_codex_panel() -> Control:
	var panel := Control.new()

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 0)
	panel.add_child(hbox)

	# ── 왼쪽: 유물 그리드 ───────────────────────────────────────────────────
	var left_margin := MarginContainer.new()
	left_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_margin.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	left_margin.add_theme_constant_override("margin_left",   14)
	left_margin.add_theme_constant_override("margin_right",  8)
	left_margin.add_theme_constant_override("margin_top",    14)
	left_margin.add_theme_constant_override("margin_bottom", 14)
	hbox.add_child(left_margin)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_vbox)

	var title := Label.new()
	title.text = "🏺  유물 도감  (%d/%d)" % [SkillTree.seen_relics.size(), RELIC_DATA.size()]
	title.name = "CodexTitle"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	left_vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "RelicGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	# ── 오른쪽: 상세 패널 ───────────────────────────────────────────────────
	var vsep := VSeparator.new()
	hbox.add_child(vsep)

	var right_margin := MarginContainer.new()
	right_margin.custom_minimum_size = Vector2(210, 0)
	right_margin.add_theme_constant_override("margin_left",   12)
	right_margin.add_theme_constant_override("margin_right",  14)
	right_margin.add_theme_constant_override("margin_top",    14)
	right_margin.add_theme_constant_override("margin_bottom", 14)
	hbox.add_child(right_margin)

	codex_detail_box = VBoxContainer.new()
	codex_detail_box.name = "CodexDetail"
	codex_detail_box.add_theme_constant_override("separation", 10)
	right_margin.add_child(codex_detail_box)

	_build_codex_detail_placeholder()

	return panel

func _build_codex_detail_placeholder() -> void:
	for c in codex_detail_box.get_children():
		c.queue_free()
	var hint := Label.new()
	hint.text = "유물을 탭하면\n상세 정보를 볼 수 있습니다."
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	codex_detail_box.add_child(hint)

func _refresh_codex_tab() -> void:
	# 제목 발견 수 갱신
	var title_lbl: Label = tab_panels[2].find_child("CodexTitle", true, false)
	if title_lbl:
		title_lbl.text = "🏺  유물 도감  (%d/%d)" % [SkillTree.seen_relics.size(), RELIC_DATA.size()]

	var grid: GridContainer = tab_panels[2].find_child("RelicGrid", true, false)
	if not grid:
		return
	for c in grid.get_children():
		c.queue_free()

	# 카테고리 순서대로 표시
	var order := ["전투", "경제", "시너지", "특수"]
	var sorted_ids: Array = []
	for cat in order:
		for relic_id in RELIC_DATA:
			if RELIC_DATA[relic_id]["cat"] == cat:
				sorted_ids.append(relic_id)

	for relic_id in sorted_ids:
		grid.add_child(_make_relic_card(relic_id))

func _make_relic_card(relic_id: String) -> Button:
	var def: Dictionary = RELIC_DATA[relic_id]
	var seen: bool = relic_id in SkillTree.seen_relics
	var rarity: int = def["rarity"]

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(70, 78)
	btn.toggle_mode = true

	var style := StyleBoxFlat.new()
	if seen:
		style.bg_color = Color(0.10, 0.13, 0.20)
		style.border_color = RARITY_COLORS[rarity]
		style.set_border_width_all(2)
	else:
		style.bg_color = Color(0.07, 0.07, 0.10)
		style.border_color = Color(0.20, 0.20, 0.22)
		style.set_border_width_all(1)
	style.corner_radius_top_left    = 6
	style.corner_radius_top_right   = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("normal", style)
	var style_h := style.duplicate() as StyleBoxFlat
	style_h.bg_color = style.bg_color.lightened(0.08)
	btn.add_theme_stylebox_override("hover",   style_h)
	btn.add_theme_stylebox_override("pressed", style_h)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	btn.add_child(vbox)

	var icon_lbl := Label.new()
	icon_lbl.text = def["icon"] if seen else "？"
	icon_lbl.add_theme_font_size_override("font_size", 28)
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.modulate = Color(1, 1, 1, 1) if seen else Color(0.3, 0.3, 0.3)
	vbox.add_child(icon_lbl)

	var name_lbl := Label.new()
	name_lbl.text = def["name"] if seen else "???"
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color",
		RARITY_COLORS[rarity] if seen else Color(0.30, 0.30, 0.30))
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.custom_minimum_size = Vector2(66, 0)
	vbox.add_child(name_lbl)

	btn.pressed.connect(_on_relic_card_pressed.bind(relic_id))
	return btn

func _on_relic_card_pressed(relic_id: String) -> void:
	for c in codex_detail_box.get_children():
		c.queue_free()

	var def: Dictionary = RELIC_DATA[relic_id]
	var seen: bool = relic_id in SkillTree.seen_relics
	var rarity: int = def["rarity"]

	# 희귀도 배지
	var rarity_lbl := Label.new()
	rarity_lbl.text = "● " + RARITY_NAMES[rarity]
	rarity_lbl.add_theme_font_size_override("font_size", 15)
	rarity_lbl.add_theme_color_override("font_color", RARITY_COLORS[rarity])
	codex_detail_box.add_child(rarity_lbl)

	# 아이콘 + 카테고리
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 8)
	codex_detail_box.add_child(cat_row)

	var icon_lbl := Label.new()
	icon_lbl.text = def["icon"] if seen else "？"
	icon_lbl.add_theme_font_size_override("font_size", 44)
	cat_row.add_child(icon_lbl)

	var cat_vbox := VBoxContainer.new()
	cat_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cat_row.add_child(cat_vbox)

	var name_lbl := Label.new()
	name_lbl.text = def["name"] if seen else "???"
	name_lbl.add_theme_font_size_override("font_size", 19)
	name_lbl.add_theme_color_override("font_color",
		RARITY_COLORS[rarity] if seen else Color(0.45, 0.45, 0.45))
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cat_vbox.add_child(name_lbl)

	var cat_lbl := Label.new()
	cat_lbl.text = def["cat"] + " 유물"
	cat_lbl.add_theme_font_size_override("font_size", 14)
	cat_lbl.add_theme_color_override("font_color", Color(0.50, 0.50, 0.50))
	cat_vbox.add_child(cat_lbl)

	var sep := HSeparator.new()
	codex_detail_box.add_child(sep)

	var desc_lbl := Label.new()
	if seen:
		desc_lbl.text = def["desc"]
		desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
	else:
		desc_lbl.text = "아직 발견하지 못한 유물입니다.\n게임을 플레이하며 획득해 보세요."
		desc_lbl.add_theme_color_override("font_color", Color(0.40, 0.40, 0.45))
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	codex_detail_box.add_child(desc_lbl)

# ══════════════════════════════════════════════════════════════════════════════
# 탭 3: 성장 (스킬 트리)
# ══════════════════════════════════════════════════════════════════════════════
func _build_skill_panel() -> Control:
	var panel := Control.new()

	var content := HBoxContainer.new()
	content.set_anchors_preset(PRESET_FULL_RECT)
	content.add_theme_constant_override("separation", 0)
	panel.add_child(content)

	# 여백 포함 마진
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   14)
	margin.add_theme_constant_override("margin_right",  14)
	margin.add_theme_constant_override("margin_top",    10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var inner := HBoxContainer.new()
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	margin.add_child(inner)

	inner.add_child(_build_skill_left_panel())
	inner.add_child(VSeparator.new())

	var center_scroll := ScrollContainer.new()
	center_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	inner.add_child(center_scroll)

	skill_tree_container = VBoxContainer.new()
	skill_tree_container.add_theme_constant_override("separation", 14)
	skill_tree_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_scroll.add_child(skill_tree_container)

	inner.add_child(VSeparator.new())
	var right := _build_skill_right_panel()
	right.custom_minimum_size = Vector2(240, 0)
	inner.add_child(right)

	return panel

func _build_skill_left_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(140, 0)
	panel.add_theme_constant_override("separation", 8)

	var label := Label.new()
	label.text = "카테고리"
	label.add_theme_font_size_override("font_size", 16)
	label.modulate = Color(0.7, 0.9, 0.7)
	panel.add_child(label)

	for cat in SKILL_CATEGORIES:
		var btn := Button.new()
		btn.text = SKILL_CAT_LABELS[cat]
		btn.toggle_mode = true
		btn.pressed.connect(_switch_skill_category.bind(cat))
		skill_cat_btns[cat] = btn
		panel.add_child(btn)

	return panel

func _build_skill_right_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 8)

	var header := Label.new()
	header.text = "노드 상세"
	header.add_theme_font_size_override("font_size", 15)
	header.modulate = Color(0.7, 0.9, 0.7)
	panel.add_child(header)

	detail_name_lbl = Label.new()
	detail_name_lbl.add_theme_font_size_override("font_size", 18)
	detail_name_lbl.text = "—"
	detail_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(detail_name_lbl)

	detail_desc_lbl = Label.new()
	detail_desc_lbl.add_theme_font_size_override("font_size", 15)
	detail_desc_lbl.text = ""
	detail_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_desc_lbl.modulate = Color(0.85, 0.85, 0.85)
	panel.add_child(detail_desc_lbl)

	panel.add_child(HSeparator.new())

	detail_level_lbl = Label.new()
	detail_level_lbl.text = ""
	panel.add_child(detail_level_lbl)

	detail_cost_lbl = Label.new()
	detail_cost_lbl.text = ""
	detail_cost_lbl.modulate = Color(1.0, 0.85, 0.3)
	panel.add_child(detail_cost_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(spacer)

	unlock_btn = Button.new()
	unlock_btn.text = "해금 / 강화"
	unlock_btn.disabled = true
	unlock_btn.pressed.connect(_on_unlock_pressed)
	panel.add_child(unlock_btn)

	reset_btn = Button.new()
	reset_btn.text = "초기화 (비용: 0 💎)"
	reset_btn.disabled = true
	reset_btn.modulate = Color(1.0, 0.5, 0.5)
	reset_btn.pressed.connect(_on_reset_pressed)
	panel.add_child(reset_btn)

	return panel

# ─── 스킬 트리 렌더링 ─────────────────────────────────────────────────────────
func _switch_skill_category(cat: String) -> void:
	skill_category = cat
	for c in skill_cat_btns:
		skill_cat_btns[c].button_pressed = (c == cat)
	_rebuild_skill_tree()
	selected_node_id = ""
	_update_skill_detail("")

func _rebuild_skill_tree() -> void:
	for child in skill_tree_container.get_children():
		child.queue_free()
	skill_node_btns.clear()

	var by_tier: Dictionary = {}
	for node_id in SkillTree.SKILL_NODES:
		var def: Dictionary = SkillTree.SKILL_NODES[node_id]
		if def["category"] != skill_category:
			continue
		var tier: int = def["tier"]
		if not by_tier.has(tier):
			by_tier[tier] = []
		by_tier[tier].append(node_id)

	var tiers := by_tier.keys()
	tiers.sort()

	for tier in tiers:
		var lbl := Label.new()
		lbl.text = "Tier %d" % tier
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.modulate = Color(0.6, 0.8, 0.6)
		skill_tree_container.add_child(lbl)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		skill_tree_container.add_child(row)

		for node_id in by_tier[tier]:
			var btn := _make_skill_node_btn(node_id)
			row.add_child(btn)
			skill_node_btns[node_id] = btn

func _make_skill_node_btn(node_id: String) -> Button:
	var def: Dictionary = SkillTree.SKILL_NODES[node_id]
	var cur: int = SkillTree.node_levels.get(node_id, 0)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(130, 90)
	btn.text = "%s\nLv %d / %d" % [def["name"], cur, def["max_level"]]
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.toggle_mode = true
	btn.pressed.connect(_on_skill_node_pressed.bind(node_id))
	_style_skill_node_btn(btn, node_id)
	return btn

func _style_skill_node_btn(btn: Button, node_id: String) -> void:
	var cur: int = SkillTree.node_levels.get(node_id, 0)
	var max_l: int = SkillTree.SKILL_NODES[node_id]["max_level"]
	if cur >= max_l:
		btn.modulate = Color(1.0, 0.84, 0.0)
	elif SkillTree.can_unlock(node_id):
		btn.modulate = Color(0.4, 1.0, 0.4)
	elif SkillTree.prerequisites_met(node_id):
		btn.modulate = Color(1.0, 0.65, 0.2)
	else:
		btn.modulate = Color(0.5, 0.5, 0.5)

func _on_skill_node_pressed(node_id: String) -> void:
	if selected_node_id != "" and skill_node_btns.has(selected_node_id):
		skill_node_btns[selected_node_id].button_pressed = false
	selected_node_id = node_id
	_update_skill_detail(node_id)

func _update_skill_detail(node_id: String) -> void:
	if node_id == "":
		detail_name_lbl.text = "—"
		detail_desc_lbl.text = ""
		detail_level_lbl.text = ""
		detail_cost_lbl.text = ""
		unlock_btn.disabled = true
		_refresh_reset_btn()
		return

	var def: Dictionary = SkillTree.SKILL_NODES[node_id]
	var cur: int = SkillTree.node_levels.get(node_id, 0)
	var max_l: int = def["max_level"]

	detail_name_lbl.text = def["name"]
	detail_desc_lbl.text = def["desc"]
	detail_level_lbl.text = "레벨: %d / %d" % [cur, max_l]

	if cur >= max_l:
		detail_cost_lbl.text = "✓ 최대 레벨"
		unlock_btn.disabled = true
	elif not SkillTree.prerequisites_met(node_id):
		detail_cost_lbl.text = "선행 조건 미충족"
		unlock_btn.disabled = true
	else:
		var cost: int = def["costs"][cur]
		detail_cost_lbl.text = "비용: 💎 %d  (보유: %d)" % [cost, SkillTree.essence]
		unlock_btn.disabled = not SkillTree.can_unlock(node_id)

	_refresh_reset_btn()

func _refresh_reset_btn() -> void:
	var cost := SkillTree.get_reset_cost()
	reset_btn.text = "전체 초기화 (💎 %d)" % cost
	reset_btn.disabled = not SkillTree.can_reset()

func _on_unlock_pressed() -> void:
	if selected_node_id == "":
		return
	if SkillTree.unlock_or_upgrade(selected_node_id):
		_refresh_skill_tree_buttons()
		_refresh_header()
		_update_skill_detail(selected_node_id)

func _on_reset_pressed() -> void:
	SkillTree.reset_all()
	_rebuild_skill_tree()
	_refresh_header()
	selected_node_id = ""
	_update_skill_detail("")

func _refresh_skill_tree_buttons() -> void:
	for node_id in skill_node_btns:
		var btn: Button = skill_node_btns[node_id]
		var def: Dictionary = SkillTree.SKILL_NODES[node_id]
		var cur: int = SkillTree.node_levels.get(node_id, 0)
		btn.text = "%s\nLv %d / %d" % [def["name"], cur, def["max_level"]]
		btn.button_pressed = (node_id == selected_node_id)
		_style_skill_node_btn(btn, node_id)

# ══════════════════════════════════════════════════════════════════════════════
# 탭 전환
# ══════════════════════════════════════════════════════════════════════════════
func _switch_tab(idx: int) -> void:
	current_tab = idx
	for i in tab_panels.size():
		tab_panels[i].visible = (i == idx)
	for i in tab_btns.size():
		tab_btns[i].button_pressed = (i == idx)

	match idx:
		0: _refresh_start_tab()
		1: _refresh_history_tab()
		2: _refresh_codex_tab()
		3:
			_switch_skill_category(skill_category)
			_update_skill_detail(selected_node_id)

# ══════════════════════════════════════════════════════════════════════════════
# 이벤트 / 액션
# ══════════════════════════════════════════════════════════════════════════════
func _on_start_pressed() -> void:
	if is_instance_valid(_bgm) and _bgm.playing:
		var t := create_tween()
		t.tween_property(_bgm, "volume_db", -40.0, 0.6)
		t.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/Main.tscn"))
	else:
		get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_essence_changed(_amount: int) -> void:
	_refresh_header()
	if current_tab == 3:
		_refresh_skill_tree_buttons()
		if selected_node_id != "":
			_update_skill_detail(selected_node_id)

func _refresh_header() -> void:
	essence_label.text    = "💎 %d" % SkillTree.essence
	best_wave_label.text  = "최고 기록: Wave %d" % SkillTree.best_wave

# ── Safe Area ─────────────────────────────────────────────────────────────────
func _apply_safe_area() -> void:
	if not _root_vbox or not is_inside_tree():
		return
	var screen_size := Vector2(DisplayServer.screen_get_size())
	if screen_size.x == 0 or screen_size.y == 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport().get_visible_rect().size
	var sx := vp_size.x / screen_size.x
	var sy := vp_size.y / screen_size.y
	# root VBoxContainer를 safe area 안쪽으로 축소 (bg ColorRect는 전체 화면 유지)
	_root_vbox.offset_left   =  safe.position.x * sx
	_root_vbox.offset_top    =  safe.position.y * sy
	_root_vbox.offset_right  = -(screen_size.x - safe.end.x) * sx
	_root_vbox.offset_bottom = -(screen_size.y - safe.end.y) * sy

# ── 앱 수명주기 / 뒤로가기 ────────────────────────────────────────────────────
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_show_quit_confirm()

func _show_quit_confirm() -> void:
	# 이미 열려 있으면 재사용
	if is_instance_valid(_quit_confirm) and _quit_confirm.visible:
		return
	if is_instance_valid(_quit_confirm):
		_quit_confirm.show()
		return
	_quit_confirm = _build_quit_confirm()
	add_child(_quit_confirm)

func _build_quit_confirm() -> Panel:
	var overlay := Panel.new()
	overlay.set_anchors_preset(PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0, 0, 0, 0.65)
	overlay.add_theme_stylebox_override("panel", bg_style)

	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	overlay.add_child(center)

	var box := PanelContainer.new()
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.08, 0.12, 0.22)
	box_style.border_color = Color(0.6, 0.45, 0.1)
	box_style.set_border_width_all(2)
	box_style.set_corner_radius_all(12)
	box.add_theme_stylebox_override("panel", box_style)
	center.add_child(box)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   28)
	margin.add_theme_constant_override("margin_right",  28)
	margin.add_theme_constant_override("margin_top",    24)
	margin.add_theme_constant_override("margin_bottom", 24)
	box.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "게임을 종료하시겠습니까?"
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

	var yes_btn := Button.new()
	yes_btn.text = "종료"
	yes_btn.custom_minimum_size = Vector2(120, 52)
	yes_btn.add_theme_font_size_override("font_size", 18)
	yes_btn.pressed.connect(func(): get_tree().quit())
	hbox.add_child(yes_btn)

	var no_btn := Button.new()
	no_btn.text = "취소"
	no_btn.custom_minimum_size = Vector2(120, 52)
	no_btn.add_theme_font_size_override("font_size", 18)
	no_btn.pressed.connect(func(): overlay.hide())
	hbox.add_child(no_btn)

	return overlay
