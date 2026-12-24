extends Node

# Active synergies: { Tag(int): { "count": int, "units": [String, ...] } }
var active_synergies: Dictionary = {}


## Units that occupy a slot: placed or held, but not temporary mirror clones.
func count_units() -> int:
	var count := 0
	for u in get_tree().get_nodes_in_group("Unit"):
		if not u.is_queued_for_deletion() and not u.is_mirror_clone:
			count += 1
	return count


func check_combination(new_unit: Unit) -> void:
	if not is_instance_valid(new_unit):
		return
	if new_unit.stars >= 3 or new_unit.is_mirror_clone:
		update_synergies()
		return

	var all_units := get_tree().get_nodes_in_group("Unit")
	var same_units: Array = []
	for unit in all_units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion():
			continue
		if unit.is_dragging or unit.is_mirror_clone:
			continue
		if unit.unit_type == new_unit.unit_type and unit.stars == new_unit.stars:
			same_units.append(unit)

	if same_units.size() >= 3:
		var units_to_combine: Array = [new_unit]
		for u in same_units:
			if u != new_unit and units_to_combine.size() < 3:
				units_to_combine.append(u)
		perform_combination(units_to_combine)
	else:
		update_synergies()


func perform_combination(units: Array) -> void:
	var main_unit = units[0]
	for other in units.slice(1):
		main_unit.invested_gold += other.invested_gold
		other.queue_free()
	main_unit.upgrade_star()
	GameEvents.unit_combined.emit()
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(main_unit): # the run may have ended meanwhile
		check_combination(main_unit)


func update_synergies() -> void:
	var all_units := get_tree().get_nodes_in_group("Unit")

	# Initialise all tag buckets
	var tag_data: Dictionary = {}
	for t in [Unit.Tag.NATURE, Unit.Tag.GUARDIAN, Unit.Tag.POISON,
			Unit.Tag.CHAIN, Unit.Tag.MUSIC, Unit.Tag.BEAST]:
		tag_data[t] = { "count": 0, "units": [] }

	# 태그별로 이미 카운트한 unit_type 추적 — 같은 종류는 1로만 계산
	var counted_types: Dictionary = {}  # tag(int) -> Array[int] of unit_type
	for t in tag_data:
		counted_types[t] = []

	for unit in all_units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion() or unit.is_dragging:
			continue
		for tag in unit.tags:
			if unit.unit_type not in counted_types[tag]:
				counted_types[tag].append(unit.unit_type)
				tag_data[tag]["count"] += 1
			var desc := "%s (%d★)" % [unit.unit_name, unit.stars]
			if not tag_data[tag]["units"].has(desc):
				tag_data[tag]["units"].append(desc)

	active_synergies = tag_data
	GameEvents.synergy_updated.emit(active_synergies)
