extends Node

func _ready() -> void:
	_setup_global_fallback_fonts()

func _setup_global_fallback_fonts() -> void:
	var fallbacks: Array = []

	# Prefer bundled Korean font for deterministic web rendering.
	var ko := _load_font_if_exists("res://assets/fonts/NotoSansKR-Regular.ttf")
	if ko:
		fallbacks.append(ko)

	# Emoji font is optional.
	var emoji := _load_font_if_exists("res://assets/fonts/NotoEmoji-Regular.ttf")
	if emoji:
		fallbacks.append(emoji)

	# Final fallback: system fonts (works even when bundled fonts are missing).
	var system := SystemFont.new()
	system.font_names = PackedStringArray([
		"Pretendard",
		"Noto Sans KR",
		"Noto Sans CJK KR",
		"Apple SD Gothic Neo",
		"Malgun Gothic",
		"NanumGothic",
		"Arial Unicode MS",
	])
	fallbacks.append(system)

	ThemeDB.fallback_font.fallbacks = fallbacks

func _load_font_if_exists(path: String) -> FontFile:
	if not FileAccess.file_exists(path):
		return null
	var f := FontFile.new()
	if f.load_dynamic_font(path) == OK:
		return f
	push_warning("Failed to load font: " + path)
	return null

signal base_damaged(amount: int)
signal base_health_changed(current: float, max_health: float)
signal game_over

signal gold_earned(amount: int)
signal gold_spent(amount: int)
signal gold_changed(current_gold: int)
signal not_enough_gold
signal unit_slots_full

signal wave_started(wave_number: int)
signal wave_finished(wave_number: int)
signal preparation_started(wave: int, duration: float, hint: String)
signal wave_enemy_count_changed(remaining: int, total: int)
signal shop_refreshed(items: Array)

signal enemy_split(path_node: Node3D, prog: float)

signal synergy_updated(active_synergies: Dictionary) # { Tag(int): { "count": int, "units": [String] } }
signal base_level_changed(level: int)               # 기지 레벨업 시 emit

# --- Meta Progression ---
signal enemy_defeated                                                    # 적 1기 처치 (통계 집계용)
signal run_ended(waves_survived: int, enemies_killed: int, essence_earned: int)
signal essence_changed(current: int)
signal base_healed(amount: int)                                          # 오두막 재생 스킬 효과

# --- Map Stage ---
signal stage_changing(stage_index: int, stage_name: String, stage_icon: String)  # 전환 시작 (페이드 아웃)
signal stage_changed(stage_index: int, stage_name: String, stage_icon: String)   # 전환 완료 (페이드 인)

# --- Unit Placement ---
signal placement_mode_changed(active: bool)   # 유닛 배치 모드 진입/종료

# --- Relic ---
signal relic_obtained(relic_id: String)       # 유물 획득 (HUD 바 갱신용)
signal relic_offer_started(choices: Array)    # 유물 선택 패널 표시 요청
signal relic_selection_done                   # 선택 완료 (WaveManager await용)
signal unit_combined                           # 3합체 완료 (device_alchemy 훅)
signal relic_gold_shown(amount: int, icon: String)  # 유물 효과로 골드 추가 시 HUD 팝업용
