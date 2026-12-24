class_name MapScenery
extends Node3D
## Everything that grows or lies around on a map: the forest around the field,
## small props between the paths, the burrow of the enemies and the weather.

const FIELD := 10.0                 # half the width of the playing field
const FOREST_END := Vector2(27, 25) # how far the camera can see
const TREE_SPACING := 2.5
const PATH_CLEARANCE := 1.0
const CABIN_CLEARANCE := 3.0
const UNIT_CLEARANCE := 1.3

const Kind := SceneryMeshBuilder.Kind

var props: Array[Dictionary] = []   # {kind, position, radius, height, is_burrow}
var movable: Array[Node3D] = []     # props in the field that step aside for units

var _path: Array = []
var _rng := RandomNumberGenerator.new()
var _batches: Dictionary = {}       # Vector2i(kind, part of the map) -> Array[Transform3D]


## `look` is the "scenery" entry of a stage; the same stage always looks the same.
func build(look: Dictionary, path_points: Array, random_seed: int) -> void:
	for child in get_children():
		child.queue_free()
	props.clear()
	movable.clear()
	_batches.clear()
	_path = path_points
	_rng.seed = random_seed

	_add_burrow(look.burrow)
	for kind: Kind in look.field:
		for i: int in look.field[kind]:
			_add_to_field(kind)
	_add_forest(look.trees, look.undergrowth)
	for kind: Kind in look.flora:
		for i: int in look.flora[kind]:
			_add_flora(kind)
	for key: Vector2i in _batches:
		add_child(batch(SceneryMeshBuilder.mesh(key.x), _batches[key]))
	if look.has("weather"):
		add_child(weather(look.weather))


## Many copies of one model in a single draw call.
static func batch(mesh: Mesh, transforms: Array) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node


## Snow, embers or fireflies over the whole map.
static func weather(look: Dictionary) -> CPUParticles3D:
	var spark: CPUParticles3D = (load("res://scenes/HitEffect.tscn") as PackedScene).instantiate()
	var air := CPUParticles3D.new()
	air.mesh = spark.mesh
	spark.free()
	air.amount = look.amount
	air.lifetime = 9.0
	air.preprocess = 9.0
	air.color = look.color
	air.position.y = look.from_height
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	air.emission_box_extents = Vector3(18, 1.5, 14)
	air.direction = Vector3(0.4, signf(look.rise), 0.1)
	air.spread = look.spread
	air.gravity = Vector3.ZERO
	air.initial_velocity_min = absf(look.rise) * 0.6
	air.initial_velocity_max = absf(look.rise)
	air.scale_amount_min = look.size * 0.6
	air.scale_amount_max = look.size
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	air.color_ramp = fade
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return air


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 10 == 0:
		_make_room_for_units()


func _make_room_for_units() -> void:
	var units := get_tree().get_nodes_in_group("Unit")
	for prop in movable:
		prop.visible = not units.any(func(u: Node3D) -> bool:
			return Vector2(u.global_position.x - prop.position.x, u.global_position.z - prop.position.z).length() < UNIT_CLEARANCE)


# ── Where things go ──────────────────────────────────────────────────────────

func _add_burrow(kind: Kind) -> void:
	var start: Vector3 = _path[0]
	var ahead := start.direction_to(_path[1])
	var node := SceneryMeshBuilder.build(kind)
	node.position = start - ahead * 1.1 + Vector3(0, 0, -0.35)
	node.rotation.y = ahead.x * deg_to_rad(25.0)
	add_child(node)
	_note(kind, node.position, 1.0, true)


func _add_to_field(kind: Kind) -> void:
	var size := _rng.randf_range(0.8, 1.05)
	var at := _free_spot(FIELD - 0.8, _radius(kind) * size, 2.4)
	if at.is_finite():
		var node := SceneryMeshBuilder.build(kind)
		node.transform = _turned(at, size, 0.5)
		add_child(node)
		movable.append(node)
		_note(kind, at, size)


func _add_flora(kind: Kind) -> void:
	var size := _rng.randf_range(0.8, 1.2)
	var at := _free_spot(FIELD + 1.0, 0.35, 0.9)
	if at.is_finite():
		_plant(kind, at, size)


## Trees in uneven rows on all sides. In front of the field they start further
## away, since they would hide it.
func _add_forest(trees: Array, undergrowth: Array) -> void:
	var z := -FOREST_END.y
	while z <= FOREST_END.y:
		var x := -FOREST_END.x + _rng.randf_range(0.0, TREE_SPACING)
		while x <= FOREST_END.x:
			var at := Vector3(x + _rng.randf_range(-0.6, 0.6), 0, z + _rng.randf_range(-0.6, 0.6))
			_add_tree(trees[_rng.randi() % trees.size()], at)
			x += TREE_SPACING
		z += TREE_SPACING * 0.85
	# A lower edge between the forest and the field
	for i in 70:
		var along := _rng.randf_range(-FIELD - 3.0, FIELD + 3.0)
		var out := FIELD + _rng.randf_range(0.9, 3.4)
		var at: Vector3 = [Vector3(along, 0, out), Vector3(along, 0, -out), Vector3(out, 0, along), Vector3(-out, 0, along)][i % 4]
		var kind: Kind = undergrowth[_rng.randi() % undergrowth.size()]
		if _is_free(at, _radius(kind), 0.7):
			_plant(kind, at, _rng.randf_range(0.8, 1.15))


func _add_tree(kind: Kind, at: Vector3) -> void:
	var size := _rng.randf_range(1.0, 1.45)
	var radius := _radius(kind) * size
	var height := _height(kind) * size
	var hides_field := absf(at.x) < FIELD + radius and at.z > 0.0 and at.z - height < FIELD - 0.5
	if hides_field or maxf(absf(at.x), absf(at.z)) < FIELD + radius:
		return
	for prop in props:
		if prop.is_burrow and prop.position.distance_to(at) < 1.6 + radius:
			return
	_plant(kind, at, size)


func _free_spot(limit: float, radius: float, spacing: float) -> Vector3:
	for attempt in 40:
		var at := Vector3(_rng.randf_range(-limit, limit), 0, _rng.randf_range(-limit, limit))
		if _is_free(at, radius, spacing):
			return at
	return Vector3.INF


func _is_free(at: Vector3, radius: float, spacing: float) -> bool:
	if at.length() < CABIN_CLEARANCE + radius:
		return false
	for i in _path.size() - 1:
		if Geometry3D.get_closest_point_to_segment(at, _path[i], _path[i + 1]).distance_to(at) < PATH_CLEARANCE + radius:
			return false
	for prop in props:
		if prop.position.distance_to(at) < spacing + (prop.radius if prop.is_burrow else 0.0):
			return false
	return true


func _plant(kind: Kind, at: Vector3, size: float) -> void:
	# One batch per part of the map, so that parts out of view are not drawn
	var part := 0 if at.x < -18.0 else 1 if at.x > 18.0 else 2 if at.z < -15.0 else 3 if at.z > 13.0 \
		else 4 if at.x < -FIELD else 5 if at.x > FIELD else 6
	var key := Vector2i(kind, part)
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(_turned(at, size, 0.6))
	_note(kind, at, size)


## Models are made to be seen from the front, so they only turn a little.
func _turned(at: Vector3, size: float, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf_range(-turn, turn)).scaled(Vector3.ONE * size), at)


func _note(kind: Kind, at: Vector3, size: float, is_burrow := false) -> void:
	props.append({"kind": kind, "position": at, "radius": _radius(kind) * size, "height": _height(kind) * size, "is_burrow": is_burrow})


func _radius(kind: Kind) -> float:
	var box := SceneryMeshBuilder.mesh(kind).get_aabb()
	return maxf(box.size.x, box.size.z) * 0.5


func _height(kind: Kind) -> float:
	return SceneryMeshBuilder.mesh(kind).get_aabb().end.y
