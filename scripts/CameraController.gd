extends Camera3D
## Looks down on the map at 45 degrees. One finger moves the map, two fingers or
## the mouse wheel zoom.

const VIEW_HEIGHT := 17.0                  # world units on a 720 px high layout at zoom 1
const MAX_ZOOM := 2.2
const HOME := Vector2(0.0, -2.0)           # ground point (x, z) in the middle of the screen
const MAP_HALF_SIZE := 10.0
const PAN_MARGIN := 3.0                    # how far the map may be moved even when all of it is visible
const TILT := deg_to_rad(45.0)

var touch_points: Dictionary = {} # ID -> position
var start_zoom_dist: float = 0.0
var start_zoom: float = 1.0
var _zoom: float = 1.0

@onready var placement_manager = get_tree().root.find_child("PlacementManager", true, false)


func _ready() -> void:
	get_viewport().size_changed.connect(_update_view)
	_look_at(HOME)
	_update_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 2:
				start_zoom_dist = _get_touch_dist()
				start_zoom = _zoom
		else:
			touch_points.erase(event.index)

	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
		if placement_manager and placement_manager.is_grabbing_unit():
			return
		if touch_points.size() == 1:
			_handle_pan(event.relative)
		elif touch_points.size() == 2 and start_zoom_dist > 0.0:
			set_zoom(start_zoom * _get_touch_dist() / start_zoom_dist)

	elif event is InputEventMagnifyGesture:   # trackpad
		set_zoom(_zoom * event.factor)

	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom(_zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom(_zoom / 1.1)


## 1 shows the whole map.
func set_zoom(zoom: float) -> void:
	_zoom = clampf(zoom, 1.0, MAX_ZOOM)
	_update_view()


## The map keeps its size next to the panels, and other screen shapes simply show
## more of the forest around it.
func _update_view() -> void:
	size = VIEW_HEIGHT * _view_size().y / 720.0 / _zoom
	_look_at(_ground_center())


## The ground stays under the finger.
func _handle_pan(relative: Vector2) -> void:
	var units_per_pixel := size / _view_size().y
	_look_at(_ground_center() - Vector2(relative.x, relative.y / sin(TILT)) * units_per_pixel)


func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _ground_center() -> Vector2:
	return Vector2(global_position.x, global_position.z - global_position.y / tan(TILT))


func _look_at(point: Vector2) -> void:
	var view := _view_size()
	var visible_half := Vector2(size * view.x / view.y, size / sin(TILT)) * 0.5
	var reach := (Vector2.ONE * MAP_HALF_SIZE - visible_half).max(Vector2.ZERO) + Vector2.ONE * PAN_MARGIN
	point = point.clamp(HOME - reach, HOME + reach)
	global_position = Vector3(point.x, global_position.y, point.y + global_position.y / tan(TILT))


func _get_touch_dist() -> float:
	var points := touch_points.values()
	return points[0].distance_to(points[1]) if points.size() >= 2 else 0.0
