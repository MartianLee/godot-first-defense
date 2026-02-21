extends Node3D

@export var camera_path: NodePath
@onready var camera: Camera3D = get_node(camera_path)

var selected_unit: Unit = null
var is_dragging: bool = false

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				attempt_select_unit(event.position)
			else:
				drop_unit()
	
	if event is InputEventMouseMotion and is_dragging:
		drag_unit(event.position)

func attempt_select_unit(mouse_pos: Vector2):
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 2 # Unit layer (layer 2)
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var collider = result.collider
		if collider is Unit:
			selected_unit = collider
			selected_unit.is_dragging = true
			is_dragging = true
			# Visual feedback: elevate unit slightly
			selected_unit.global_position.y += 0.5
			print("Selected unit: ", selected_unit.unit_name)

func drag_unit(mouse_pos: Vector2):
	if not selected_unit: return
	
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1 # Ground layer (layer 1)
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# Move unit to the ground position, keeping it elevated while dragging
		selected_unit.global_position = result.position + Vector3(0, 0.5, 0)

func drop_unit():
	if selected_unit:
		selected_unit.is_dragging = false
		# Snap back to ground
		selected_unit.global_position.y = 0.0
		print("Dropped unit at: ", selected_unit.global_position)
		
		# TRIGGER COMBINATION CHECK
		UnitManager.check_combination(selected_unit)
		
		selected_unit = null
		is_dragging = false
