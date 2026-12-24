extends Node
## Browsers compile a shader when something is drawn with it for the first time,
## which froze the web version for a second at the start of a run, at the first
## unit and at the first attack. So everything a run can show is drawn once while
## a loading screen covers it. Character models and music are prepared then too.
##
## A shader lives as long as a material that uses it, so one of each is kept.
## Anything new with its own shader or material settings belongs in _steps().

signal progressed(done: float)

const MapManagerScript := preload("res://scripts/MapManager.gd")

var _kept: Array[Resource] = []
var _stage: Node3D = null


func _ready() -> void:
	# The other renderers compile in the background.
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	var cover := _build_cover()
	add_child(cover)
	var start := Time.get_ticks_msec()
	await prepare()
	print("WARMUP] ready after %d ms" % (Time.get_ticks_msec() - start))
	cover.queue_free()


func prepare() -> void:
	# Same resolution as in a run, because scaling has a shader of its own
	get_viewport().scaling_3d_scale = MapManagerScript.render_scale_for(get_window().size.y)
	await get_tree().process_frame   # show the cover first
	_stage = Node3D.new()
	_stage.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_stage)
	var steps := _steps()
	for i in steps.size():
		steps[i].call()
		# The step is drawn at the end of this frame, the progress in the next one.
		await get_tree().process_frame
		progressed.emit(float(i + 1) / steps.size())
		await get_tree().process_frame
	_stage.queue_free()
	_stage = null


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = []
	var main_scene: PackedScene = load("res://scenes/Main.tscn")
	_kept.append(main_scene)
	var main := main_scene.instantiate()
	for part: String in ["Camera3D", "Map", "DirectionalLight3D", "WorldEnvironment"]:
		var node := main.get_node(part)
		main.remove_child(node)
		steps.append(_show_map_part.bind(node))
	main.free()
	for unit_type: int in Unit.UnitType.values():
		steps.append(func() -> void: _show(UnitMeshBuilder.build(unit_type)))
	for variant: int in Enemy.EnemyVariant.values():
		steps.append(func() -> void: _show(EnemyMeshBuilder.build(variant)))
	for kind: int in SceneryMeshBuilder.Kind.values():
		steps.append(func() -> void: _show(SceneryMeshBuilder.build(kind)))
	steps.append(_show_scenery)
	for path: String in ["res://assets/bgm/03-battle.mp3", "res://assets/bgm/04-boss.mp3"]:
		steps.append(_decode_music.bind(path))
	steps.append_array([_show_selected_unit, _show_health_bar, _show_projectile, _show_hit_effect, _show_gold_popup] as Array[Callable])
	return steps


func _show(node: Node3D) -> void:
	_stage.add_child(node)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override:
			_kept.append(mesh.material_override)


func _show_map_part(node: Node) -> void:
	node.owner = null
	for child: Node in [node] + node.find_children("*", "", true, false):
		child.set_script(null)
	if node is Camera3D:
		node.current = true
	elif node is WorldEnvironment:
		_kept.append(node.environment)
	_stage.add_child(node)


## Batches of models have a shader variant of their own.
func _show_scenery() -> void:
	_show(MapScenery.batch(SceneryMeshBuilder.mesh(SceneryMeshBuilder.Kind.PINE), [Transform3D.IDENTITY]))
	var air := MapScenery.weather(MapManagerScript.STAGES[1].scenery.weather)
	_kept.append(air.mesh)
	air.process_mode = Node.PROCESS_MODE_ALWAYS
	_show(air)


func _show_selected_unit() -> void:
	for material: Material in [CartoonMesh.masked(CartoonMesh.toon_material()), CartoonMesh.silhouette_material(Color.YELLOW, 0.06)]:
		var unit := UnitMeshBuilder.build(Unit.UnitType.MOLE_SOLDIER)
		(unit.get_child(0) as MeshInstance3D).material_override = material
		_show(unit)


func _show_health_bar() -> void:
	var enemy: Node = (load("res://scenes/Enemy.tscn") as PackedScene).instantiate()
	var bar: MeshInstance3D = enemy.get_node("CharacterBody3D/HealthBar")
	bar.get_parent().remove_child(bar)
	enemy.free()
	bar.owner = null
	_kept.append(bar.mesh)
	bar.show()
	_show(bar)


func _show_projectile() -> void:
	var projectile: Projectile = (load("res://scenes/Projectile.tscn") as PackedScene).instantiate()
	projectile.configure_visuals("sphere", Color.WHITE, Vector3.ONE, 1.0)
	_kept.append(projectile._mesh_instance.mesh)
	_show(projectile)


func _show_hit_effect() -> void:
	var effect: CPUParticles3D = (load("res://scenes/HitEffect.tscn") as PackedScene).instantiate()
	_kept.append(effect.mesh)
	effect.process_mode = Node.PROCESS_MODE_ALWAYS   # particles only appear when they run
	_show(effect)


func _show_gold_popup() -> void:
	var enemy := Enemy.new()
	_show(enemy.make_gold_label("+0123456789"))
	enemy.free()


## The web version decodes a whole song when it is played for the first time.
func _decode_music(path: String) -> void:
	var song: AudioStreamMP3 = load(path)
	song.loop = true   # part of what is decoded
	_kept.append(song)
	if OS.has_feature("web"):
		AudioServer.register_stream_as_sample(song)


func _build_cover() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var back := ColorRect.new()
	back.color = UITheme.INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.theme = UITheme.get_theme()
	layer.add_child(back)
	var art := TextureRect.new()
	art.texture = preload("res://assets/splash/splash-1.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(art)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -220.0
	box.offset_right = 220.0
	box.offset_top = -110.0
	box.offset_bottom = -40.0
	box.add_theme_constant_override("separation", 8)
	back.add_child(box)
	box.add_child(UITheme.title("게임 준비 중…", 26, UITheme.CREAM))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 26
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UITheme.box(UITheme.GOLD, UITheme.INK, 3, 8))
	box.add_child(bar)
	progressed.connect(func(done: float) -> void: bar.value = done)
	return layer
