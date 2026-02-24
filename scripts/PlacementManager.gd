extends Node3D

@export var camera_path: NodePath
@onready var camera: Camera3D = get_node(camera_path)

@export var enemy_path_node: NodePath
@onready var enemy_path: Path3D = get_node(enemy_path_node)

var selected_unit: Unit = null # Unit being dragged
var hovered_unit: Unit = null # Unit currently under mouse
var selected_unit_locked: Unit = null # Unit clicked/selected

var is_dragging: bool = false
const TOUCH_OFFSET_Y: float = 80.0 # Offset in pixels to show unit above finger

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
			select_unit(collider)
			selected_unit = collider
			selected_unit.is_dragging = true
			is_dragging = true
			selected_unit.global_position.y += 0.5
	else:
		# 3D 지면을 클릭했을 때만 선택 해제 (UI 버튼 클릭 시에는 해제 안 함)
		var ground_query := PhysicsRayQueryParameters3D.create(from, to)
		ground_query.collision_mask = 1 # Ground layer
		if space_state.intersect_ray(ground_query):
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
	
	# Apply touch offset
	var adjusted_pos = mouse_pos - Vector2(0, TOUCH_OFFSET_Y)
	
	var from = camera.project_ray_origin(adjusted_pos)
	var to = from + camera.project_ray_normal(adjusted_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1 # Ground layer
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var target_pos = result.position
		
		# Path avoidance logic
		if enemy_path:
			var curve = enemy_path.curve
			var closest_offset = curve.get_closest_offset(enemy_path.to_local(target_pos))
			var path_point = enemy_path.to_global(curve.sample_baked(closest_offset))
			
			var dist_to_path = target_pos.distance_to(path_point)
			var min_dist = 1.2 # Path width is ~1.4 (0.7 * 2), plus a buffer
			
			if dist_to_path < min_dist:
				# Push the unit away from the path
				var push_dir = (target_pos - path_point).normalized()
				if push_dir.length() < 0.1: # If exactly on path, push to the side
					push_dir = Vector3(1, 0, 0)
				target_pos = path_point + push_dir * min_dist
		
		selected_unit.global_position = target_pos + Vector3(0, 0.5, 0)

func drop_unit():
	if selected_unit:
		selected_unit.is_dragging = false
		selected_unit.global_position.y = 0.0
		UnitManager.check_combination(selected_unit)
		selected_unit = null
		is_dragging = false

# 드래그 중인 유닛을 안전한 위치에 자동 배치
func force_drop_current() -> void:
	if not selected_unit or not is_dragging:
		return
	selected_unit.global_position = _find_safe_position()
	drop_unit()

func _find_safe_position() -> Vector3:
	var units = get_tree().get_nodes_in_group("Unit")
	var curve = enemy_path.curve if enemy_path else null

	# 격자 형태로 후보 위치 탐색
	for z in range(-5, 6):
		for x in range(-7, 8):
			var candidate = Vector3(x * 1.5, 0.0, z * 1.5)

			# 적 경로와 너무 가까우면 제외
			if curve:
				var closest = enemy_path.to_global(
					curve.sample_baked(curve.get_closest_offset(enemy_path.to_local(candidate)))
				)
				if candidate.distance_to(closest) < 1.3:
					continue

			# 다른 유닛과 너무 가까우면 제외
			var occupied := false
			for u in units:
				if u == selected_unit:
					continue
				if u.global_position.distance_to(candidate) < 1.5:
					occupied = true
					break
			if not occupied:
				return candidate

	return Vector3(7.0, 0.0, 0.0) # 모든 칸이 꽉 찬 경우 폴백
