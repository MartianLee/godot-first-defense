extends Node
## Renders the shop portrait of every unit from its game model. Run it again
## after changing a character in UnitMeshBuilder.gd:
##   godot --path . res://tools/render_portraits.tscn
##   godot --headless --path . --import

const RENDER_SIZE := 1024
const SIZE := 256
const MARGIN := 6        # transparent pixels around the character
const TURN := deg_to_rad(18.0)
const CAMERA_PITCH := deg_to_rad(-24.0)


func _ready() -> void:
	# The light and colours of the real game
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	var light: DirectionalLight3D = main.get_node("DirectionalLight3D").duplicate()
	var env: Environment = main.get_node("WorldEnvironment").environment.duplicate()
	main.free()
	env.background_mode = Environment.BG_CLEAR_COLOR   # a sky would hide the transparency
	env.glow_enabled = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55

	var viewport := SubViewport.new()
	viewport.size = Vector2i(RENDER_SIZE, RENDER_SIZE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	light.shadow_enabled = false
	viewport.add_child(light)
	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.6
	camera.basis = Basis(Vector3.RIGHT, CAMERA_PITCH)
	camera.position = Vector3(0, 0.65, 0) + camera.basis.z * 5.0
	viewport.add_child(camera)

	for unit_type: int in Unit.UnitType.values():
		var model := UnitMeshBuilder.build(unit_type)
		model.rotation.y = TURN
		viewport.add_child(model)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := UITheme.portrait_path(unit_type)
		_fit(viewport.get_texture().get_image()).save_png(path)
		print(path)
		model.free()
	get_tree().quit()


## Centres the character in a square.
func _fit(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	assert(used.size.x < RENDER_SIZE and used.size.y < RENDER_SIZE, "The character does not fit into the picture")
	var character := img.get_region(used)
	var scale := float(SIZE - MARGIN * 2) / maxi(used.size.x, used.size.y)
	character.resize(roundi(used.size.x * scale), roundi(used.size.y * scale), Image.INTERPOLATE_LANCZOS)
	var out := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	out.blit_rect(character, Rect2i(Vector2i.ZERO, character.get_size()),
		(Vector2i(SIZE, SIZE) - character.get_size()) / 2)
	return out
