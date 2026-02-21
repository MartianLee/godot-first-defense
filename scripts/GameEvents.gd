extends Node

signal base_damaged(amount: int)
signal base_health_changed(current: float, max_health: float)
signal game_over

signal gold_earned(amount: int)
signal gold_spent(amount: int)
signal gold_changed(current_gold: int)

signal wave_started(wave_number: int)
signal wave_finished(wave_number: int)
signal preparation_started(duration: float)
signal shop_refreshed(items: Array)

signal synergy_updated(active_synergies: Dictionary) # { ElementType: count }
 # Array of unit data
