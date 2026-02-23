extends Node

# Active synergies { ElementType: { "count": X, "units": [String, String] } }
var active_synergies: Dictionary = {}

func check_combination(new_unit: Unit):
	if not is_instance_valid(new_unit): return
	if new_unit.stars >= 3: 
		update_synergies() 
		return

	var all_units = get_tree().get_nodes_in_group("Unit")
	var same_units = []
	
	for unit in all_units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion(): continue
		if unit.is_dragging: continue
		
		if unit.class_type == new_unit.class_type and unit.stars == new_unit.stars:
			same_units.append(unit)
	
	if same_units.size() >= 3:
		var units_to_combine = [new_unit]
		for u in same_units:
			if u != new_unit and units_to_combine.size() < 3:
				units_to_combine.append(u)
		
		perform_combination(units_to_combine)
	else:
		update_synergies()

func perform_combination(units: Array):
	var main_unit = units[0]
	var others = units.slice(1)
	
	main_unit.upgrade_star()
	
	for other in others:
		other.queue_free()
	
	await get_tree().create_timer(0.1).timeout
	check_combination(main_unit)

func update_synergies():
	var all_units = get_tree().get_nodes_in_group("Unit")
	var element_data = {
		Unit.ElementType.FIRE:     { "count": 0, "units": [] },
		Unit.ElementType.ICE:      { "count": 0, "units": [] },
		Unit.ElementType.ELECTRIC: { "count": 0, "units": [] },
		Unit.ElementType.EARTH:    { "count": 0, "units": [] }
	}
	
	for unit in all_units:
		if is_instance_valid(unit) and not unit.is_queued_for_deletion() and not unit.is_dragging:
			element_data[unit.element_type]["count"] += 1
			# Add unit class name to the list for UI display
			var unit_desc = "%s (%d*)" % [unit.unit_name, unit.stars]
			if not element_data[unit.element_type]["units"].has(unit_desc):
				element_data[unit.element_type]["units"].append(unit_desc)
	
	active_synergies = element_data
	GameEvents.synergy_updated.emit(active_synergies)
