class_name CartoonMesh
## Toolkit for the cartoon characters, in the style of the splash art: chunky
## shapes, flat colours, dot eyes and an ink outline.
##
## A character is one mesh made of "blobs" (superellipsoids: ball, rounded drum,
## rounded box, spike, leaf), with colours stored per vertex. UnitMeshBuilder and
## EnemyMeshBuilder add blobs and call finish().
##
## Model space: feet at y = 0, about 1.2 tall, facing +Z (towards the camera).
## Sizes are full width/height/depth and rotations are in degrees.

const INK := Color("2b1d14")
const WHITE := Color("fff8ea")
const BLUSH := Color("f08a7c")
const STEEL := Color("a9b6c4")
const STEEL_DARK := Color("6f7f92")
const GOLD := Color("f5c13c")
const OUTLINE_WIDTH := 0.026

static var _material: StandardMaterial3D

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()   # alpha = outline width, 0 for face details
var _indices := PackedInt32Array()
var _detail := 1.0                  # fewer triangles below 1, for things seen in large numbers


static func instance(mesh: ArrayMesh) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = mesh
	root.add_child(body)
	return root


## Copy of a body material that also marks its pixels in the stencil buffer, so
## that silhouette_material() can leave them alone.
static func masked(material: StandardMaterial3D) -> StandardMaterial3D:
	var m := material.duplicate() as StandardMaterial3D
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	m.stencil_reference = 1
	return m


## Outline drawn only outside a masked() mesh: no lines across the face.
static func silhouette_material(color: Color, width: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.grow = true
	m.grow_amount = width
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_READ
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED # drawn last, after the mask
	m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_NOT_EQUAL
	m.stencil_reference = 1
	return m


## The one material shared by every character.
static func toon_material() -> StandardMaterial3D:
	if not _material:
		var outline := ShaderMaterial.new()
		outline.shader = preload("res://scripts/outline.gdshader")
		outline.set_shader_parameter("ink", INK)
		outline.set_shader_parameter("width", OUTLINE_WIDTH)
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_material.roughness = 1.0
		_material.next_pass = outline
	return _material


## Builds the mesh from everything added so far, tilted back by `lean_angle` radians.
func finish(lean_angle: float) -> ArrayMesh:
	var lean := Transform3D(Basis(Vector3.RIGHT, lean_angle), Vector3.ZERO)
	lean.origin.y = -INF
	for v in _verts:
		lean.origin.y = maxf(lean.origin.y, -(lean.basis * v).y)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lean * _verts
	arrays[Mesh.ARRAY_NORMAL] = Transform3D(lean.basis) * _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, toon_material())
	return mesh


# ── Shapes ───────────────────────────────────────────────────────────────────
# A name ending in 2 adds the shape and its mirror image on the other side.

func ball(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_blob(pos, size, color, rot, 1.0, 1.0)

func ball2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	ball(pos, size, color, rot)
	ball(_mirror(pos), size, color, _mirror_rot(rot))

## Ball without an outline, for face details and spots.
func mark(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_blob(pos, size, Color(color, 0.0), rot, 1.0, 1.0)

func mark2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	mark(pos, size, color, rot)
	mark(_mirror(pos), size, color, _mirror_rot(rot))

## Upright cylinder with soft edges. taper = top width relative to the bottom.
func drum(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, taper := 1.0) -> void:
	_blob(pos, size, color, rot, 0.35, 1.0, taper)

func drum2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	drum(pos, size, color, rot)
	drum(_mirror(pos), size, color, _mirror_rot(rot))

func cube(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, taper := 1.0) -> void:
	_blob(pos, size, color, rot, 0.35, 0.4, taper)

func cube2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	cube(pos, size, color, rot)
	cube(_mirror(pos), size, color, _mirror_rot(rot))

func spike(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_blob(pos, size, color, rot, 0.6, 1.0, 0.06)

func spike2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	spike(pos, size, color, rot)
	spike(_mirror(pos), size, color, _mirror_rot(rot))

## Flat shape with pointed ends, longest along its Z (or Y) size.
func leaf_shape(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_blob(pos, size, color, rot, 1.2, 1.45)

func leaf2(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	leaf_shape(pos, size, color, rot)
	leaf_shape(_mirror(pos), size, color, _mirror_rot(rot))

## Two dot eyes with a highlight.
func eyes(x: float, y: float, z: float, size: float) -> void:
	mark2(Vector3(x, y, z), Vector3(size * 1.3, size * 1.6, size), INK)
	for side: float in [-1.0, 1.0]:
		mark(Vector3(x * side + size * 0.2, y + size * 0.42, z + size * 0.36), Vector3.ONE * size * 0.45, WHITE)

## Straight rod between two points; taper as in drum (default: a sharp tip).
func stick(from: Vector3, to: Vector3, width: float, color: Color, taper := 0.06) -> void:
	var along := to - from
	var turn := Basis(Quaternion(Vector3.UP, along.normalized()))
	_blob((from + to) * 0.5, Vector3(width, along.length(), width), color, turn.get_euler() * 180.0 / PI, 0.6, 1.0, taper)

func limb(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	stick(from, to, width, color, 0.8)
	ball(to, Vector3.ONE * width * 1.05, color)

## Rounded tube through the given points.
func tail(points: Array[Vector3], start_width: float, end_width: float, color: Color) -> void:
	for i in points.size() - 1:
		limb(points[i], points[i + 1], lerpf(start_width, end_width, float(i) / points.size()), color)

static func _mirror(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)

static func _mirror_rot(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


## Superellipsoid. bulge_v / bulge_h shape the side view and the top view:
## 1 = round, towards 0 = boxy, above 1 = pointed.
func _blob(pos: Vector3, size: Vector3, color: Color, rot: Vector3, bulge_v: float, bulge_h: float, taper := 1.0) -> void:
	# Just enough triangles to look round at the size it has on screen
	var width_max := maxf(size.x, size.z)
	var rings := 5 if width_max < 0.2 else 10 if size.y > 0.6 else 8 if size.y > 0.35 else 6
	var segments := 18 if width_max > 0.6 else 14 if width_max > 0.35 else 10 if width_max > 0.15 else 7
	if _detail < 1.0:
		rings = maxi(4, roundi(rings * _detail * 0.8))
		segments = maxi(6, roundi(segments * _detail))
	var basis := Basis.from_euler(rot * PI / 180.0)
	var points := PackedVector3Array()
	points.append(Vector3(0, -0.5, 0))
	for r in range(1, rings):
		var v := lerpf(-PI / 2, PI / 2, float(r) / rings)
		var y := _pow(sin(v), bulge_v)
		var width := _pow(cos(v), bulge_v) * lerpf(1.0, taper, (y + 1.0) * 0.5)
		for s in segments:
			var h := TAU * s / segments
			points.append(Vector3(width * _pow(cos(h), bulge_h), y, width * _pow(sin(h), bulge_h)) * 0.5)
	points.append(Vector3(0, 0.5, 0))
	for i in points.size():
		points[i] = basis * (points[i] * size)

	var faces := PackedInt32Array()
	var top := points.size() - 1
	for s in segments:
		var next := (s + 1) % segments
		faces.append_array([0, 1 + next, 1 + s])
		for r in rings - 2:
			var low := 1 + r * segments
			var high := low + segments
			faces.append_array([low + s, low + next, high + s, low + next, high + next, high + s])
		faces.append_array([top - segments + s, top - segments + next, top])

	# Smooth normals from the face directions keep the outline free of gaps.
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for f in range(0, faces.size(), 3):
		var a := points[faces[f]]
		var n := (points[faces[f + 2]] - a).cross(points[faces[f + 1]] - a)
		for k in 3:
			normals[faces[f + k]] += n

	var first := _verts.size()
	for i in points.size():
		_verts.append(points[i] + pos)
		_normals.append(normals[i].normalized())
		_colors.append(color)
	for i in faces:
		_indices.append(first + i)


static func _pow(x: float, exponent: float) -> float:
	return signf(x) * pow(absf(x), exponent)
