extends Camera3D

@export var pan_speed: float = 0.05
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 8.0
@export var max_zoom: float = 30.0
@export var bounds_min: Vector2 = Vector2(-20, -20) # X, Z
@export var bounds_max: Vector2 = Vector2(20, 20)

var touch_points: Dictionary = {} # ID -> position
var start_zoom_dist: float = 0.0
var start_zoom_size: float = 0.0

@onready var placement_manager = get_tree().root.find_child("PlacementManager", true, false)

func _unhandled_input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 2:
				start_zoom_dist = _get_touch_dist()
				start_zoom_size = size
		else:
			touch_points.erase(event.index)

	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
		# 유닛 드래그 중(_shop_mode=false, is_placing=true)에는 카메라 패닝 차단
		# PlacementManager가 해당 이벤트를 handled로 마킹하므로 _unhandled_input까지 오지 않음.
		# 상점 모드(is_placing=true, _shop_mode=true)에서는 카메라 패닝 허용.
		if touch_points.size() == 1:
			_handle_pan(event.relative)
		elif touch_points.size() == 2:
			_handle_zoom()

func _handle_pan(relative: Vector2):
	# Dragging on screen moves camera opposite direction to "pull" the world
	global_position.x -= relative.x * pan_speed
	global_position.z -= relative.y * pan_speed
	
	global_position.x = clamp(global_position.x, bounds_min.x, bounds_max.x)
	global_position.z = clamp(global_position.z, bounds_min.y, bounds_max.y)

func _get_touch_dist() -> float:
	var keys = touch_points.keys()
	if keys.size() >= 2:
		return touch_points[keys[0]].distance_to(touch_points[keys[1]])
	return 0.0

func _handle_zoom():
	var current_dist = _get_touch_dist()
	if start_zoom_dist == 0: return
	
	var zoom_factor = start_zoom_dist / current_dist
	size = clamp(start_zoom_size * zoom_factor, min_zoom, max_zoom)
