extends Node3D

@export var camera_path: NodePath
@onready var camera: Camera3D = get_node(camera_path)

var selected_unit: Unit = null # Unit being dragged
var hovered_unit: Unit = null # Unit currently under mouse
var selected_unit_locked: Unit = null # Unit clicked/selected

var is_dragging: bool = false

@onready var hud = get_tree().root.find_child("HUD", true, false)

func _process(_delta):
	check_hover()

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				attempt_select_or_drag(event.position)
			else:
				if is_dragging:
					drop_unit()
	
	if event is InputEventMouseMotion and is_dragging:
		drag_unit(event.position)

func check_hover():
	if is_dragging: return
	
	var mouse_pos = get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 2 # Unit layer
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var unit = result.collider
		if unit is Unit:
			if hovered_unit != unit:
				hovered_unit = unit
				if selected_unit_locked == null:
					if hud: hud.show_unit_info(hovered_unit, false)
	else:
		if hovered_unit != null:
			hovered_unit = null
			if selected_unit_locked == null:
				if hud: hud.hide_unit_info()

func attempt_select_or_drag(mouse_pos: Vector2):
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 2 # Unit layer
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var collider = result.collider
		if collider is Unit:
			# Double click or hold logic could differentiate drag vs select
			# For now: Select it (show outline)
			select_unit(collider)
			
			# Also start dragging
			selected_unit = collider
			selected_unit.is_dragging = true
			is_dragging = true
			selected_unit.global_position.y += 0.5
	else:
		# Clicked ground or empty space: Deselect
		deselect_unit()

func select_unit(unit: Unit):
	if selected_unit_locked and is_instance_valid(selected_unit_locked):
		selected_unit_locked.set_selected(false)
	
	selected_unit_locked = unit
	selected_unit_locked.set_selected(true)
	if hud: hud.show_unit_info(selected_unit_locked, true)

func deselect_unit():
	if selected_unit_locked and is_instance_valid(selected_unit_locked):
		selected_unit_locked.set_selected(false)
	selected_unit_locked = null
	if hud: hud.hide_unit_info()

func drag_unit(mouse_pos: Vector2):
	if not selected_unit: return
	
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1 # Ground layer
	
	var result = space_state.intersect_ray(query)
	
	if result:
		selected_unit.global_position = result.position + Vector3(0, 0.5, 0)

func drop_unit():
	if selected_unit:
		selected_unit.is_dragging = false
		selected_unit.global_position.y = 0.0
		UnitManager.check_combination(selected_unit)
		selected_unit = null
		is_dragging = false
