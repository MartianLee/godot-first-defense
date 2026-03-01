class_name EnemyMeshBuilder
# Builds procedural 3D mushroom meshes for each Enemy variant.
# Variant ints match Enemy.EnemyVariant enum:
#   0=NORMAL  1=RUNNER  2=ARMORED  3=HEALER  4=SPLITTER  5=BOSS
#
# Mushroom anatomy (in model-space, model_y_offset=0.5 raises the whole container):
#   Legs   → two short cylinders at the bottom  (y ≈ 0.0 – 0.22)
#   Stem   → a thicker cylinder connecting legs to cap  (y ≈ 0.18 – 0.42)
#   Cap    → wide flat CylinderMesh (mushroom "갓")  (y ≈ 0.38 – 0.66)
#   Eyes   → two small spheres at the front rim of the cap
#
# CylinderMesh defaults: top_radius=0.5, bottom_radius=0.5, height=2.0
#   → world radius  = 0.5 × scale.x
#   → world half-h  = 1.0 × scale.y   (since half of height=2 is 1)
#   → so bottom = pos.y − scale.y,  top = pos.y + scale.y
#
# SphereMesh default radius=0.5
#   → world radius  = 0.5 × scale.x


static func build(variant: int) -> Node3D:
	var root := Node3D.new()
	match variant:
		0: _build_normal(root)
		1: _build_runner(root)
		2: _build_armored(root)
		3: _build_healer(root)
		4: _build_splitter(root)
		5: _build_boss(root)
		_: _build_normal(root)
	return root


# ── NORMAL 졸병 ─────────────────────────────────────────────────────────────
# 둥글고 통통한 보라색 버섯. 갓 위에 연한 노란 점무늬. 눈 두 개.
static func _build_normal(r: Node3D) -> void:
	# 다리 (두 개, 약간 앞으로 기운 느낌)
	_cyl(r, Vector3(-0.18, 0.11,  0.04), Vector3(0.15, 0.11, 0.15), Color(0.74, 0.72, 0.68))
	_cyl(r, Vector3( 0.18, 0.11,  0.04), Vector3(0.15, 0.11, 0.15), Color(0.74, 0.72, 0.68))
	# 줄기
	_cyl(r, Vector3(0, 0.30, 0), Vector3(0.28, 0.12, 0.28), Color(0.78, 0.76, 0.74))
	# 버섯 갓 (넓고 납작한 디스크)
	_cyl(r, Vector3(0, 0.52, 0), Vector3(0.92, 0.14, 0.92), Color(0.36, 0.20, 0.44))
	# 갓 위 점무늬
	_sph(r, Vector3(-0.22, 0.62,  0.14), Vector3(0.08, 0.04, 0.08), Color(0.94, 0.90, 0.58))
	_sph(r, Vector3( 0.16, 0.62, -0.20), Vector3(0.07, 0.04, 0.07), Color(0.94, 0.90, 0.58))
	_sph(r, Vector3( 0.28, 0.62,  0.10), Vector3(0.05, 0.03, 0.05), Color(0.94, 0.90, 0.58))
	# 눈 (갓 앞면 테두리)
	_sph(r, Vector3(-0.17, 0.52,  0.44), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))
	_sph(r, Vector3( 0.17, 0.52,  0.44), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))


# ── RUNNER 뛰는 버섯 ────────────────────────────────────────────────────────
# 황금색 갓, 길고 가는 다리. 날렵하고 빠른 인상.
static func _build_runner(r: Node3D) -> void:
	# 길고 가는 다리 (빠른 느낌)
	_cyl(r, Vector3(-0.14, 0.15,  0.02), Vector3(0.11, 0.15, 0.11), Color(0.82, 0.80, 0.76))
	_cyl(r, Vector3( 0.14, 0.15,  0.02), Vector3(0.11, 0.15, 0.11), Color(0.82, 0.80, 0.76))
	# 줄기 (가늘고 길게)
	_cyl(r, Vector3(0, 0.36, 0), Vector3(0.20, 0.14, 0.20), Color(0.86, 0.84, 0.80))
	# 버섯 갓 (좁고 얇음 — 빠르게 보이기 위해)
	_cyl(r, Vector3(0, 0.52, 0), Vector3(0.70, 0.12, 0.70), Color(0.94, 0.82, 0.06))
	# 갓 테두리 (속도감 — 약간 더 넓은 링)
	_cyl(r, Vector3(0, 0.44, 0), Vector3(0.76, 0.05, 0.76), Color(0.80, 0.68, 0.04))
	# 눈 (가늘고 날카롭게)
	_sph(r, Vector3(-0.14, 0.52,  0.34), Vector3(0.07, 0.06, 0.07), Color(0.06, 0.04, 0.08))
	_sph(r, Vector3( 0.14, 0.52,  0.34), Vector3(0.07, 0.06, 0.07), Color(0.06, 0.04, 0.08))
	# 속도 줄기 (뒤로 흐르는 느낌, 납작한 박스)
	_box(r, Vector3(0, 0.36, -0.22), Vector3(0.06, 0.05, 0.30), Color(0.96, 0.88, 0.28))
	_box(r, Vector3(0, 0.28, -0.18), Vector3(0.04, 0.04, 0.22), Color(0.98, 0.92, 0.40))


# ── ARMORED 철갑 버섯 ────────────────────────────────────────────────────────
# 회색 철갑. 크고 무거운 갓에 세 개의 가시. 빨간 눈.
static func _build_armored(r: Node3D) -> void:
	# 굵은 다리 (묵직한 느낌)
	_cyl(r, Vector3(-0.20, 0.12,  0.02), Vector3(0.17, 0.12, 0.17), Color(0.58, 0.60, 0.64))
	_cyl(r, Vector3( 0.20, 0.12,  0.02), Vector3(0.17, 0.12, 0.17), Color(0.58, 0.60, 0.64))
	# 두꺼운 줄기
	_cyl(r, Vector3(0, 0.32, 0), Vector3(0.32, 0.14, 0.32), Color(0.62, 0.64, 0.68))
	# 버섯 갓 (크고 두꺼운 철갑)
	_cyl(r, Vector3(0, 0.54, 0), Vector3(1.06, 0.18, 1.06), Color(0.50, 0.52, 0.58))
	# 갓 테두리 링 (더 어두운 색으로 장갑 티)
	_cyl(r, Vector3(0, 0.39, 0), Vector3(1.12, 0.07, 1.12), Color(0.38, 0.40, 0.46))
	# 세 가시 (뿔)
	_cone(r, Vector3(-0.34, 0.90, 0),    Vector3(0.11, 0.34, 0.11), Color(0.32, 0.34, 0.40))
	_cone(r, Vector3( 0.34, 0.90, 0),    Vector3(0.11, 0.34, 0.11), Color(0.32, 0.34, 0.40))
	_cone(r, Vector3(0,    0.86, 0.26),  Vector3(0.10, 0.28, 0.10), Color(0.32, 0.34, 0.40))
	# 빨간 눈 (위협적인 느낌)
	_sph(r, Vector3(-0.16, 0.52,  0.50), Vector3(0.09, 0.09, 0.09), Color(0.82, 0.10, 0.08))
	_sph(r, Vector3( 0.16, 0.52,  0.50), Vector3(0.09, 0.09, 0.09), Color(0.82, 0.10, 0.08))


# ── HEALER 치유 버섯 ─────────────────────────────────────────────────────────
# 밝은 초록색. 갓 위에 흰 십자 문양. 온화한 인상.
static func _build_healer(r: Node3D) -> void:
	# 다리
	_cyl(r, Vector3(-0.16, 0.11,  0.02), Vector3(0.13, 0.11, 0.13), Color(0.72, 0.84, 0.70))
	_cyl(r, Vector3( 0.16, 0.11,  0.02), Vector3(0.13, 0.11, 0.13), Color(0.72, 0.84, 0.70))
	# 줄기
	_cyl(r, Vector3(0, 0.30, 0), Vector3(0.26, 0.12, 0.26), Color(0.76, 0.88, 0.74))
	# 버섯 갓 (밝은 초록)
	_cyl(r, Vector3(0, 0.50, 0), Vector3(0.88, 0.14, 0.88), Color(0.22, 0.72, 0.30))
	# 갓 위 돔 (살짝 솟은 형태)
	_sph(r, Vector3(0, 0.58, 0), Vector3(0.62, 0.16, 0.62), Color(0.28, 0.78, 0.36))
	# 흰 십자 (갓 위에 — 쿼터뷰에서 잘 보임)
	_box(r, Vector3(0, 0.68,  0), Vector3(0.08, 0.28, 0.08), Color(0.95, 0.98, 0.95))
	_box(r, Vector3(0, 0.68,  0), Vector3(0.28, 0.08, 0.08), Color(0.95, 0.98, 0.95))
	# 눈 (온화한 검은 눈)
	_sph(r, Vector3(-0.15, 0.50,  0.42), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))
	_sph(r, Vector3( 0.15, 0.50,  0.42), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))


# ── SPLITTER 분열 버섯 ────────────────────────────────────────────────────────
# 분홍/자홍색. 갓 위에 두 개의 봉오리(미래의 분열체 암시). 균열선 표시.
static func _build_splitter(r: Node3D) -> void:
	# 다리
	_cyl(r, Vector3(-0.16, 0.11,  0.02), Vector3(0.13, 0.11, 0.13), Color(0.82, 0.72, 0.78))
	_cyl(r, Vector3( 0.16, 0.11,  0.02), Vector3(0.13, 0.11, 0.13), Color(0.82, 0.72, 0.78))
	# 줄기
	_cyl(r, Vector3(0, 0.30, 0), Vector3(0.26, 0.12, 0.26), Color(0.86, 0.76, 0.82))
	# 메인 버섯 갓 (분홍)
	_cyl(r, Vector3(0, 0.50, 0), Vector3(0.88, 0.14, 0.88), Color(0.90, 0.38, 0.70))
	# 균열선 (갓 위에 어두운 세로 선 — 쪼개질 것임을 암시)
	_box(r, Vector3(0, 0.62, 0), Vector3(0.05, 0.10, 0.92), Color(0.28, 0.08, 0.20))
	# 두 개의 봉오리 (분열체 예고)
	_cyl(r, Vector3(-0.30, 0.70, 0), Vector3(0.30, 0.10, 0.30), Color(0.82, 0.30, 0.62))
	_cyl(r, Vector3( 0.30, 0.70, 0), Vector3(0.30, 0.10, 0.30), Color(0.82, 0.30, 0.62))
	# 눈
	_sph(r, Vector3(-0.15, 0.50,  0.42), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))
	_sph(r, Vector3( 0.15, 0.50,  0.42), Vector3(0.08, 0.08, 0.08), Color(0.06, 0.04, 0.08))


# ── BOSS 대장 버섯 ────────────────────────────────────────────────────────────
# 전체적으로 크고 위압감 있음. 짙은 붉은색. 크고 굵은 가시 3개. 빛나는 눈.
static func _build_boss(r: Node3D) -> void:
	# 굵고 무거운 다리
	_cyl(r, Vector3(-0.24, 0.15,  0.02), Vector3(0.21, 0.15, 0.21), Color(0.22, 0.08, 0.06))
	_cyl(r, Vector3( 0.24, 0.15,  0.02), Vector3(0.21, 0.15, 0.21), Color(0.22, 0.08, 0.06))
	# 두꺼운 줄기
	_cyl(r, Vector3(0, 0.40, 0), Vector3(0.40, 0.16, 0.40), Color(0.28, 0.10, 0.08))
	# 거대한 버섯 갓
	_cyl(r, Vector3(0, 0.66, 0), Vector3(1.34, 0.20, 1.34), Color(0.54, 0.06, 0.06))
	# 갓 위 돔 (풍성한 느낌)
	_sph(r, Vector3(0, 0.78, 0), Vector3(0.98, 0.24, 0.98), Color(0.60, 0.08, 0.08))
	# 세 개의 굵은 가시
	_cone(r, Vector3(-0.46, 1.10, 0),    Vector3(0.15, 0.46, 0.15), Color(0.30, 0.06, 0.06))
	_cone(r, Vector3( 0.46, 1.10, 0),    Vector3(0.15, 0.46, 0.15), Color(0.30, 0.06, 0.06))
	_cone(r, Vector3(0,    1.06, 0.34),  Vector3(0.13, 0.38, 0.13), Color(0.30, 0.06, 0.06))
	# 빨간 눈 (크고 위협적)
	_sph(r, Vector3(-0.24, 0.64,  0.62), Vector3(0.12, 0.12, 0.12), Color(0.88, 0.10, 0.08))
	_sph(r, Vector3( 0.24, 0.64,  0.62), Vector3(0.12, 0.12, 0.12), Color(0.88, 0.10, 0.08))
	# 황금색 동공 (눈 앞에 작게)
	_sph(r, Vector3(-0.24, 0.64,  0.68), Vector3(0.06, 0.06, 0.06), Color(1.00, 0.62, 0.08))
	_sph(r, Vector3( 0.24, 0.64,  0.68), Vector3(0.06, 0.06, 0.06), Color(1.00, 0.62, 0.08))
	# 눈썹 (위협적인 V자)
	_box(r, Vector3(-0.24, 0.76, 0.58), Vector3(0.20, 0.07, 0.07), Color(0.18, 0.06, 0.04))
	_box(r, Vector3( 0.24, 0.76, 0.58), Vector3(0.20, 0.07, 0.07), Color(0.18, 0.06, 0.04))


# ── Helpers ──────────────────────────────────────────────────────────────────

static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return m

static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, sc: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh   = mesh
	mi.position = pos
	mi.scale    = sc
	mi.material_override = _mat(color)
	parent.add_child(mi)

static func _sph(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, SphereMesh.new(), pos, sc, color)

static func _cyl(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, CylinderMesh.new(), pos, sc, color)

static func _box(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	_mi(parent, BoxMesh.new(), pos, sc, color)

static func _cone(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	_mi(parent, m, pos, sc, color)
