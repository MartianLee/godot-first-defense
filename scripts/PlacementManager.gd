extends Node3D

@export var camera_path: NodePath
@onready var camera: Camera3D = get_node(camera_path)

@export var enemy_path_node: NodePath
@onready var enemy_path: Path3D = get_node(enemy_path_node)

# ── State ──────────────────────────────────────────────────────────────────────
var selected_unit: Unit = null        # 현재 배치 중인 유닛
var selected_unit_locked: Unit = null # 정보 패널에 표시 중인 유닛
var is_placing: bool = false          # 배치 모드 여부
var is_dragging: bool = false         # CameraController 호환용 (레거시, 미사용)

# 탭 감지 (TAP_MAX_DIST 이하로 움직이면 탭으로 인식)
const TAP_MAX_DIST: float = 20.0
var _touch_start: Dictionary = {}     # touch index → 시작 Vector2

# 드래그 배치 전용 (기존 유닛 이동)
var _drag_touch_index: int = -1       # 드래그 추적 중인 손가락 인덱스 (-1=없음)
var _drag_candidate: Unit = null      # press 직후 감지된 유닛 (드래그 시작 후보)
var _shop_mode: bool = false          # true=상점 구매(탭 배치), false=기존 유닛(드래그)

@onready var hud = get_tree().root.find_child("HUD", true, false)

# ── Process ────────────────────────────────────────────────────────────────────
func _process(_delta: float) -> void:
	if is_placing:
		return
	# PC 호버 (배치 중이 아닐 때)
	var mouse_pos := get_viewport().get_mouse_position()
	var unit := _raycast_unit(mouse_pos)
	if unit:
		if selected_unit_locked == null and hud:
			hud.show_unit_info(unit, false)
	else:
		if selected_unit_locked == null and hud:
			hud.hide_unit_info()

# ── Input ──────────────────────────────────────────────────────────────────────
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_screen_touch(event)
	elif event is InputEventScreenDrag:
		_on_screen_drag(event)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)

# 터치 press / release 처리
func _on_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touch_start[event.index] = event.position
		# 배치 중이 아닐 때 유닛 위를 누르면 드래그 후보 등록
		if not is_placing:
			var unit := _raycast_unit(event.position)
			if unit:
				_drag_candidate = unit
				_drag_touch_index = event.index
	else:
		var start := _touch_start.get(event.index, event.position) as Vector2
		_touch_start.erase(event.index)
		var is_tap := event.position.distance_to(start) <= TAP_MAX_DIST

		if event.index == _drag_touch_index:
			_drag_touch_index = -1
			_drag_candidate = null
			if is_placing and not _shop_mode:
				# 드래그 배치 중 손가락 뗌 → 현재 위치에 배치 확정
				get_viewport().set_input_as_handled()
				_finish_placement_at_current_pos()
				return
			# 드래그 없이 뗌 → 탭으로 처리
			if is_tap:
				_handle_tap(event.position)
		elif is_tap:
			_handle_tap(event.position)

# 터치 드래그 처리
func _on_screen_drag(event: InputEventScreenDrag) -> void:
	# 드래그 후보 → 드래그 배치 모드 시작
	if event.index == _drag_touch_index and _drag_candidate != null and not is_placing:
		_shop_mode = false
		start_placement(_drag_candidate)
		_drag_candidate = null

	# 드래그 배치 중: 유닛이 손가락 따라가기
	if is_placing and not _shop_mode and event.index == _drag_touch_index:
		_move_unit_to(event.position)
		get_viewport().set_input_as_handled()  # 카메라 패닝 차단

# PC 마우스 버튼 처리
func _on_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		# 배치 중이 아닐 때 유닛 클릭 → 즉시 드래그 모드
		if not is_placing:
			var unit := _raycast_unit(event.position)
			if unit:
				_shop_mode = false
				_drag_touch_index = 0  # 마우스 = index 0
				start_placement(unit)
				return
		_handle_tap(event.position)
	else:
		# 마우스 버튼 뗌
		if is_placing and not _shop_mode:
			_finish_placement_at_current_pos()
		_drag_touch_index = -1

# PC 마우스 이동 처리 (드래그 중 유닛 이동)
func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	if is_placing and not _shop_mode and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_move_unit_to(event.position)

# 유닛을 화면 좌표의 지면 위치로 이동
func _move_unit_to(screen_pos: Vector2) -> void:
	if not is_instance_valid(selected_unit):
		return
	var ground_pos := _raycast_ground(screen_pos)
	if ground_pos != Vector3.INF:
		var valid_pos := _get_valid_pos(ground_pos)
		selected_unit.global_position = Vector3(valid_pos.x, 0.8, valid_pos.z)

# ── Tap Handler ────────────────────────────────────────────────────────────────
func _handle_tap(screen_pos: Vector2) -> void:
	# 상점 모드: 지면 탭으로 배치 확정
	if is_placing and _shop_mode:
		var ground_pos := _raycast_ground(screen_pos)
		if ground_pos != Vector3.INF:
			_finish_placement(ground_pos)
		return

	# 1. 유닛을 탭했는가?
	var unit := _raycast_unit(screen_pos)
	if unit:
		if is_placing and selected_unit != null:
			if unit == selected_unit:
				# 자기 자신 탭 → 취소 (현재 위치에 고정)
				cancel_placement()
				return
			# 다른 유닛 탭 → 현재 유닛 현재 위치에 두고 종료
			_finish_placement_at_current_pos()
			return
		# 단순 탭 → 유닛 정보 패널 표시 (드래그로만 이동)
		select_unit(unit)
		return

	# 2. 지면을 탭했는가?
	var ground_pos := _raycast_ground(screen_pos)
	if ground_pos != Vector3.INF:
		deselect_unit()
		return

	# 3. 그 외 (UI 등)
	if not is_placing:
		deselect_unit()

# ── Placement API ──────────────────────────────────────────────────────────────

## 유닛 배치 모드 시작 (드래그 or 상점 구매 시 호출)
func start_placement(unit: Unit) -> void:
	if selected_unit_locked and is_instance_valid(selected_unit_locked):
		selected_unit_locked.set_selected(false)
	selected_unit = unit
	selected_unit_locked = unit
	unit.is_dragging = true
	unit.global_position.y = 0.8     # 들어올려 배치 중임을 시각적으로 표시
	is_placing = true
	is_dragging = true
	unit.set_selected(true)
	if hud:
		hud.show_unit_info(unit, true)
	GameEvents.placement_mode_changed.emit(true)

## 현재 위치에 배치 확정 (드래그 완료 or 강제 드롭)
func _finish_placement_at_current_pos() -> void:
	if not selected_unit:
		return
	var pos := selected_unit.global_position
	pos.y = 0.0
	selected_unit.global_position = pos
	selected_unit.is_dragging = false
	var placed := selected_unit
	selected_unit = null
	is_placing = false
	is_dragging = false
	_shop_mode = false
	_drag_touch_index = -1
	GameEvents.placement_mode_changed.emit(false)
	UnitManager.check_combination(placed)

## 지정 위치에 배치 확정 (상점 모드 탭 배치)
func _finish_placement(world_pos: Vector3) -> void:
	if not selected_unit:
		return
	selected_unit.global_position = _get_valid_pos(world_pos)
	selected_unit.global_position.y = 0.0
	selected_unit.is_dragging = false
	var placed := selected_unit
	selected_unit = null
	is_placing = false
	is_dragging = false
	_shop_mode = false
	_drag_touch_index = -1
	GameEvents.placement_mode_changed.emit(false)
	UnitManager.check_combination(placed)

## 배치 취소 — 현재 위치에 고정 후 선택 해제
func cancel_placement() -> void:
	_finish_placement_at_current_pos()
	deselect_unit()

## ShopManager에서 구매 직후 호출 — 탭 배치 모드로 진입
func begin_placement_from_shop(unit: Unit) -> void:
	if is_placing and selected_unit != null:
		_finish_placement_at_current_pos()
	unit.global_position = _find_safe_position()
	_shop_mode = true
	start_placement(unit)
	# 상점 모드에서는 카메라 패닝 허용 (is_dragging = false)
	is_dragging = false

## ShopManager 호환용
func force_drop_current() -> void:
	if is_placing and selected_unit:
		_finish_placement_at_current_pos()

# ── Info Panel ─────────────────────────────────────────────────────────────────
func select_unit(unit: Unit) -> void:
	if selected_unit_locked and is_instance_valid(selected_unit_locked):
		selected_unit_locked.set_selected(false)
	selected_unit_locked = unit
	selected_unit_locked.set_selected(true)
	if hud:
		hud.show_unit_info(selected_unit_locked, true)

func deselect_unit() -> void:
	if selected_unit_locked and is_instance_valid(selected_unit_locked):
		selected_unit_locked.set_selected(false)
	selected_unit_locked = null
	if hud:
		hud.hide_unit_info()

# ── Raycasts ───────────────────────────────────────────────────────────────────
func _raycast_unit(screen_pos: Vector2) -> Unit:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 1000
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 2
	var r := space.intersect_ray(q)
	if r and r.collider is Unit:
		return r.collider as Unit
	return null

func _raycast_ground(screen_pos: Vector2) -> Vector3:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 1000
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var r := space.intersect_ray(q)
	return r.position if r else Vector3.INF

## 탭 위치를 적 경로와 겹치지 않는 유효 배치 위치로 보정
func _get_valid_pos(pos: Vector3) -> Vector3:
	pos.y = 0.0
	if not enemy_path:
		return pos
	var curve := enemy_path.curve
	var closest_off := curve.get_closest_offset(enemy_path.to_local(pos))
	var path_pt := enemy_path.to_global(curve.sample_baked(closest_off))
	if pos.distance_to(path_pt) < 1.2:
		var push := (pos - path_pt).normalized()
		if push.length() < 0.1:
			push = Vector3(1, 0, 0)
		pos = path_pt + push * 1.2
		pos.y = 0.0
	return pos

## 경로·기존 유닛과 겹치지 않는 빈 자리 탐색
func _find_safe_position() -> Vector3:
	var units := get_tree().get_nodes_in_group("Unit")
	var curve := enemy_path.curve if enemy_path else null
	for z in range(-5, 6):
		for x in range(-7, 8):
			var candidate := Vector3(x * 1.5, 0.0, z * 1.5)
			if curve:
				var closest := enemy_path.to_global(
					curve.sample_baked(curve.get_closest_offset(enemy_path.to_local(candidate)))
				)
				if candidate.distance_to(closest) < 1.3:
					continue
			var occupied := false
			for u in units:
				if u == selected_unit:
					continue
				if u.global_position.distance_to(candidate) < 1.5:
					occupied = true
					break
			if not occupied:
				return candidate
	return Vector3(7.0, 0.0, 0.0)
