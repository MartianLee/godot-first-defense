extends Node

func _ready() -> void:
	_setup_emoji_font()

func _setup_emoji_font() -> void:
	var font_path := "res://assets/fonts/NotoEmoji-Regular.ttf"
	if not FileAccess.file_exists(font_path):
		push_warning("NotoEmoji-Regular.ttf not found at " + font_path)
		return
	var emoji := FontFile.new()
	if emoji.load_dynamic_font(font_path) == OK:
		ThemeDB.fallback_font.fallbacks = [emoji]

signal base_damaged(amount: int)
signal base_health_changed(current: float, max_health: float)
signal game_over

signal gold_earned(amount: int)
signal gold_spent(amount: int)
signal gold_changed(current_gold: int)

signal wave_started(wave_number: int)
signal wave_finished(wave_number: int)
signal preparation_started(wave: int, duration: float)
signal shop_refreshed(items: Array)

signal synergy_updated(active_synergies: Dictionary) # { ElementType: count }

# --- Meta Progression ---
signal enemy_defeated                                                    # 적 1기 처치 (통계 집계용)
signal run_ended(waves_survived: int, enemies_killed: int, essence_earned: int)
signal essence_changed(current: int)
signal base_healed(amount: int)                                          # 오두막 재생 스킬 효과
