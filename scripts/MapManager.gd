extends Node

# ── Stage Definitions ────────────────────────────────────────────────────────
# Each stage activates every 10 waves:
#   Stage 0: Wave  1-10  초원 (Grassland)
#   Stage 1: Wave 11-20  화산 지대 (Volcanic)
#   Stage 2: Wave 21-30  설원 (Snowfield)
#   Stage 3: Wave 31+    어둠의 숲 (Dark Forest)

const STAGES: Array = [
	{
		"name":        "초원",
		"icon":        "🌿",
		"path_points": [
			Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8),
			Vector3(-8, 0, 8),  Vector3(-8, 0, -7), Vector3(0, 0, 0),
		],
		"ground_color": Color(0.20, 0.50, 0.20),
		"path_color":   Color(0.70, 0.50, 0.30),
		"sky_top":      Color(0.384, 0.455, 0.549),
		"sky_horizon":  Color(0.646, 0.656, 0.671),
		"light_color":  Color(1.00, 0.97, 0.85),
		"light_energy": 1.0,
		"tree_count":   7,
		"rock_count":   2,
	},
	{
		"name":        "화산 지대",
		"icon":        "🌋",
		"path_points": [
			Vector3(8, 0, 8),   Vector3(-8, 0, 8),  Vector3(-8, 0, -8),
			Vector3(8, 0, -8),  Vector3(8, 0, 7),   Vector3(0, 0, 0),
		],
		"ground_color": Color(0.28, 0.14, 0.07),
		"path_color":   Color(0.42, 0.36, 0.32),
		"sky_top":      Color(0.55, 0.20, 0.05),
		"sky_horizon":  Color(0.72, 0.40, 0.16),
		"light_color":  Color(1.00, 0.62, 0.38),
		"light_energy": 1.3,
		"tree_count":   2,
		"rock_count":   6,
	},
	{
		"name":        "설원",
		"icon":        "❄",
		"path_points": [
			Vector3(-8, 0, 8),  Vector3(8, 0, 8),   Vector3(8, 0, 0),
			Vector3(8, 0, -8),  Vector3(-8, 0, -8), Vector3(0, 0, 0),
		],
		"ground_color": Color(0.88, 0.94, 1.00),
		"path_color":   Color(0.60, 0.78, 0.92),
		"sky_top":      Color(0.56, 0.72, 0.96),
		"sky_horizon":  Color(0.82, 0.90, 1.00),
		"light_color":  Color(0.88, 0.94, 1.00),
		"light_energy": 0.85,
		"tree_count":   5,
		"rock_count":   4,
	},
	{
		"name":        "어둠의 숲",
		"icon":        "🌑",
		"path_points": [
			Vector3(-8, 0, -8), Vector3(8, 0, -8),  Vector3(8, 0, 8),
			Vector3(-8, 0, 8),  Vector3(-8, 0, 0),  Vector3(8, 0, 0),
			Vector3(0, 0, 0),
		],
		"ground_color": Color(0.07, 0.11, 0.06),
		"path_color":   Color(0.28, 0.20, 0.12),
		"sky_top":      Color(0.04, 0.05, 0.10),
		"sky_horizon":  Color(0.12, 0.08, 0.18),
		"light_color":  Color(0.75, 0.65, 1.00),
		"light_energy": 0.60,
		"tree_count":   9,
		"rock_count":   3,
	},
]

var current_stage: int = 0
var _tree_scene: PackedScene = null
var _rock_scene: PackedScene = null

## Phones report up to 3x as many pixels as the game needs. The map is drawn at
## MAX_3D_HEIGHT rows at most and scaled up; the UI keeps the full resolution.
const MAX_3D_HEIGHT: float = 1080.0

static func render_scale_for(window_height: float) -> float:
	return minf(1.0, MAX_3D_HEIGHT / maxf(1.0, window_height))

func _limit_3d_resolution() -> void:
	get_viewport().scaling_3d_scale = render_scale_for(get_window().size.y)

func _ready() -> void:
	_limit_3d_resolution()
	get_window().size_changed.connect(_limit_3d_resolution)
	GameEvents.wave_finished.connect(_on_wave_finished)
	_tree_scene = load("res://scenes/Tree.tscn")
	_rock_scene  = load("res://scenes/Rock.tscn")
	# Wait one frame so all Main.tscn nodes are fully ready before we apply stage 0
	await get_tree().process_frame
	_apply_stage_immediate(0)

# ── Wave finished hook ────────────────────────────────────────────────────────

func _on_wave_finished(wave: int) -> void:
	if wave <= 0 or wave % 10 != 0:
		return
	var next_stage: int = mini(wave / 10, STAGES.size() - 1)
	if next_stage == current_stage:
		return
	_trigger_transition(next_stage)

# ── Transition logic ──────────────────────────────────────────────────────────

func _trigger_transition(next_stage: int) -> void:
	var data: Dictionary = STAGES[next_stage]
	# Signal HUD to start fade-to-black (0.35 s)
	GameEvents.stage_changing.emit(next_stage, data["name"], data["icon"])
	# Wait for screen to go black before swapping the map
	await get_tree().create_timer(0.45).timeout
	_apply_stage_immediate(next_stage)
	current_stage = next_stage
	# Signal HUD to fade back in
	GameEvents.stage_changed.emit(next_stage, data["name"], data["icon"])

func _apply_stage_immediate(stage_idx: int) -> void:
	var data: Dictionary = STAGES[stage_idx]
	_update_path(data["path_points"])
	_update_ground_color(data["ground_color"])
	_update_path_color(data["path_color"])
	_update_sky(data["sky_top"], data["sky_horizon"])
	_update_light(data["light_color"], data["light_energy"])
	_rebuild_decorations(data["tree_count"], data["rock_count"], data["path_points"])
	_move_units_off_path()

# ── Scene updaters ────────────────────────────────────────────────────────────

func _update_path(points: Array) -> void:
	var path_node: Path3D = get_tree().root.find_child("EnemyPath", true, false) as Path3D
	if not path_node:
		return
	var curve := Curve3D.new()
	for p: Vector3 in points:
		curve.add_point(p)
	path_node.curve = curve

## Units keep their spot between stages, so some may end up on the new path.
func _move_units_off_path() -> void:
	var placement_manager = get_tree().root.find_child("PlacementManager", true, false)
	if placement_manager:
		placement_manager.move_units_off_path()

func _update_ground_color(color: Color) -> void:
	var ground: CSGBox3D = get_tree().root.find_child("Ground", true, false) as CSGBox3D
	if not ground or not ground.material:
		return
	(ground.material as StandardMaterial3D).albedo_color = color

func _update_path_color(color: Color) -> void:
	var path_visual = get_tree().root.find_child("PathVisual", true, false)
	if not path_visual:
		return
	var mat := path_visual.get("material") as StandardMaterial3D
	if mat:
		mat.albedo_color = color

func _update_sky(top: Color, horizon: Color) -> void:
	var we: WorldEnvironment = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if not we or not we.environment or not we.environment.sky:
		return
	var sky_mat := we.environment.sky.sky_material as ProceduralSkyMaterial
	if not sky_mat:
		return
	sky_mat.sky_top_color      = top
	sky_mat.sky_horizon_color  = horizon
	sky_mat.ground_horizon_color = horizon

func _update_light(color: Color, energy: float) -> void:
	var light: DirectionalLight3D = get_tree().root.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	if not light:
		return
	# The web build uses the Compatibility renderer, which draws the same lights
	# much brighter. This factor was measured to match the ground colours.
	var renderer_scale := 0.6 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
	light.light_color  = color
	light.light_energy = energy * renderer_scale
	var world: WorldEnvironment = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world:
		world.environment.background_energy_multiplier = renderer_scale

func _rebuild_decorations(tree_count: int, rock_count: int, path_points: Array) -> void:
	var decorations: Node3D = get_tree().root.find_child("Decorations", true, false) as Node3D
	if not decorations:
		return
	# Clear existing decorations
	for child in decorations.get_children():
		child.queue_free()
	if not _tree_scene or not _rock_scene:
		return
	# Spawn new decorations at random positions that don't overlap the path
	var placed: Array = []
	for _i in tree_count:
		var pos := _random_clear_pos(placed, path_points)
		if pos == Vector3.ZERO:
			continue
		var t: Node3D = _tree_scene.instantiate() as Node3D
		t.position = pos
		t.rotation_degrees.y = randf_range(0.0, 360.0)
		decorations.add_child(t)
		placed.append(pos)
	for _i in rock_count:
		var pos := _random_clear_pos(placed, path_points)
		if pos == Vector3.ZERO:
			continue
		var r: Node3D = _rock_scene.instantiate() as Node3D
		r.position = pos
		r.rotation_degrees.y = randf_range(0.0, 360.0)
		decorations.add_child(r)
		placed.append(pos)

func _random_clear_pos(placed: Array, path_points: Array) -> Vector3:
	for _try in 50:
		var x := randf_range(-9.0, 9.0)
		var z := randf_range(-9.0, 9.0)
		var pos := Vector3(x, 0.0, z)
		var ok := true
		# Keep away from path waypoints
		for pp: Vector3 in path_points:
			if pos.distance_to(pp) < 2.2:
				ok = false
				break
		# Keep away from already-placed decorations
		if ok:
			for p: Vector3 in placed:
				if pos.distance_to(p) < 2.5:
					ok = false
					break
		if ok:
			return pos
	return Vector3.ZERO
