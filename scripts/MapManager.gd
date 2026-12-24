extends Node

# ── Stage Definitions ────────────────────────────────────────────────────────
# Each stage activates every 10 waves:
#   Stage 0: Wave  1-10  초원 (Grassland)
#   Stage 1: Wave 11-20  화산 지대 (Volcanic)
#   Stage 2: Wave 21-30  설원 (Snowfield)
#   Stage 3: Wave 31+    어둠의 숲 (Dark Forest)

const Kind := SceneryMeshBuilder.Kind

## "ground" fills the parameters of ground.gdshader, "scenery" goes to MapScenery.
const STAGES: Array = [
	{
		"name": "초원",
		"icon": "🌿",
		"path_points": [
			Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8),
			Vector3(-8, 0, 8),  Vector3(-8, 0, -7), Vector3(0, 0, 0),
		],
		"ground": {
			"grass": Color("8cc152"), "grass_shade": Color("7cb548"), "stroke": Color("5b9a3c"), "outside": Color("4f8a3e"),
			"path": Color("e3c287"), "path_shade": Color("d3ab6d"), "path_edge": Color("a07c4a"),
		},
		"light_color": Color("fff6e0"), "light_energy": 1.0,
		"shade_color": Color("e6f0ff"), "shade_energy": 1.0,
		"scenery": {
			"burrow": Kind.BURROW,
			"trees": [Kind.PINE, Kind.PINE, Kind.LEAFY_TREE],
			"undergrowth": [Kind.BUSH, Kind.BUSH, Kind.ROCK],
			"field": {Kind.ROCK: 3, Kind.BUSH: 3, Kind.STUMP: 3},
			"flora": {Kind.FLOWERS: 9, Kind.DAISIES: 10, Kind.TOADSTOOL: 6},
		},
	},
	{
		"name": "화산 지대",
		"icon": "🌋",
		"path_points": [
			Vector3(8, 0, 8),   Vector3(-8, 0, 8),  Vector3(-8, 0, -8),
			Vector3(8, 0, -8),  Vector3(8, 0, 7),   Vector3(0, 0, 0),
		],
		"ground": {
			"grass": Color("7d6462"), "grass_shade": Color("6e5756"), "stroke": Color("54403f"), "outside": Color("463636"),
			"path": Color("c2a08a"), "path_shade": Color("ad8973"), "path_edge": Color("5e453e"),
			"glow": Color("ff7a2a"), "cracks": 0.03,
		},
		"light_color": Color("ffe6d0"), "light_energy": 1.0,
		"shade_color": Color("ffdccc"), "shade_energy": 1.0,
		"scenery": {
			"burrow": Kind.BURROW_ASH,
			"trees": [Kind.BURNT_TREE, Kind.BURNT_TREE, Kind.LAVA_ROCK],
			"undergrowth": [Kind.LAVA_ROCK, Kind.LAVA_ROCK, Kind.BURNT_STUMP],
			"field": {Kind.LAVA_ROCK: 5, Kind.BURNT_STUMP: 4},
			"flora": {Kind.ASH_PLANT: 18},
			"weather": {"amount": 40, "color": Color("ffa54a"), "size": 0.45, "rise": 0.9, "spread": 25.0, "from_height": 1.0},
		},
	},
	{
		"name": "설원",
		"icon": "❄",
		"path_points": [
			Vector3(-8, 0, 8),  Vector3(8, 0, 8),   Vector3(8, 0, 0),
			Vector3(8, 0, -8),  Vector3(-8, 0, -8), Vector3(0, 0, 0),
		],
		"ground": {
			"grass": Color("dbe7f2"), "grass_shade": Color("cbdaea"), "stroke": Color("a9c0d8"), "outside": Color("b4c9de"),
			"path": Color("a9bdd4"), "path_shade": Color("98aec8"), "path_edge": Color("7a92b2"),
		},
		"light_color": Color("fffaf0"), "light_energy": 0.95,
		"shade_color": Color("dbe9ff"), "shade_energy": 1.0,
		"scenery": {
			"burrow": Kind.BURROW_SNOW,
			"trees": [Kind.SNOWY_PINE],
			"undergrowth": [Kind.SNOWY_BUSH, Kind.SNOWY_BUSH, Kind.ICE],
			"field": {Kind.ICE: 4, Kind.SNOWY_BUSH: 3, Kind.SNOWMAN: 2},
			"flora": {},
			"weather": {"amount": 90, "color": Color("ffffff"), "size": 0.6, "rise": -1.3, "spread": 15.0, "from_height": 9.0},
		},
	},
	{
		"name": "어둠의 숲",
		"icon": "🌑",
		"path_points": [
			Vector3(-8, 0, -8), Vector3(8, 0, -8),  Vector3(8, 0, 8),
			Vector3(-8, 0, 8),  Vector3(-8, 0, 0),  Vector3(8, 0, 0),
			Vector3(0, 0, 0),
		],
		"ground": {
			"grass": Color("4a7472"), "grass_shade": Color("406766"), "stroke": Color("2f5152"), "outside": Color("2a4448"),
			"path": Color("a08cb0"), "path_shade": Color("8b789e"), "path_edge": Color("4f4168"),
		},
		"light_color": Color("e4deff"), "light_energy": 0.85,
		"shade_color": Color("c4ccff"), "shade_energy": 0.95,
		"scenery": {
			"burrow": Kind.BURROW_NIGHT,
			"trees": [Kind.NIGHT_PINE, Kind.NIGHT_PINE, Kind.TWISTED_TREE],
			"undergrowth": [Kind.NIGHT_BUSH, Kind.NIGHT_ROCK, Kind.GLOWING_MUSHROOMS],
			"field": {Kind.NIGHT_ROCK: 4, Kind.NIGHT_BUSH: 3},
			"flora": {Kind.GLOWING_MUSHROOMS: 16},
			"weather": {"amount": 36, "color": Color("9ffff0"), "size": 0.5, "rise": 0.3, "spread": 90.0, "from_height": 1.4},
		},
	},
]

var current_stage: int = 0

## Together they show a sunlit colour as it was chosen, and shade a bit darker.
const SUNLIGHT := 0.54
const SHADE := 0.6

const MAX_PATH_POINTS := 8 # as in ground.gdshader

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
	_update_ground(data["ground"], data["path_points"])
	_update_light(data)
	var scenery: MapScenery = get_tree().root.find_child("Decorations", true, false)
	if scenery:
		scenery.build(data["scenery"], data["path_points"], stage_idx + 1)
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

func _update_ground(look: Dictionary, points: Array) -> void:
	var surface: MeshInstance3D = get_tree().root.find_child("Surface", true, false)
	if not surface:
		return
	var material: ShaderMaterial = surface.material_override
	var painted := PackedVector2Array()
	painted.resize(MAX_PATH_POINTS)
	for i in points.size():
		painted[i] = Vector2(points[i].x, points[i].z)
	material.set_shader_parameter("path_points", painted)
	material.set_shader_parameter("path_count", points.size())
	material.set_shader_parameter("cracks", 0.0)
	for key: String in look:
		material.set_shader_parameter(key, look[key])

func _update_light(data: Dictionary) -> void:
	var light: DirectionalLight3D = get_tree().root.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	var world: WorldEnvironment = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if not light or not world:
		return
	# The web build uses the Compatibility renderer, which draws the same lights
	# much brighter. This factor was measured to match the ground colours.
	var renderer_scale := 0.5 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
	light.light_color = data["light_color"]
	light.light_energy = data["light_energy"] * SUNLIGHT * renderer_scale
	world.environment.ambient_light_color = data["shade_color"]
	world.environment.ambient_light_energy = data["shade_energy"] * SHADE * renderer_scale
	world.environment.background_color = data["ground"]["outside"]
