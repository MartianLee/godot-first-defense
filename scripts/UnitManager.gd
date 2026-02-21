extends Node

func check_combination(new_unit: Unit):
	if not is_instance_valid(new_unit): return
	if new_unit.stars >= 3: return # Max level reached

	var all_units = get_tree().get_nodes_in_group("Unit")
	var same_units = []
	
	for unit in all_units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion(): continue
		if unit.is_dragging: continue
		
		if unit.class_type == new_unit.class_type and unit.stars == new_unit.stars:
			same_units.append(unit)
	
	if same_units.size() >= 3:
		# Use first 3 found, prioritizing the new_unit
		var units_to_combine = [new_unit]
		for u in same_units:
			if u != new_unit and units_to_combine.size() < 3:
				units_to_combine.append(u)
		
		perform_combination(units_to_combine)

func perform_combination(units: Array):
	var main_unit = units[0]
	var others = units.slice(1)
	
	# Upgrade the main unit
	main_unit.upgrade_star()
	
	# Remove the others
	for other in others:
		other.queue_free()
	
	# After combining into a 2-star, check if we can now make a 3-star!
	# (Use a short timer to let the others queue_free properly)
	await get_tree().create_timer(0.1).timeout
	check_combination(main_unit)
