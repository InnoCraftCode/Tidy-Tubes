extends SceneTree
## Renders the 3D icon set (needs a window, NOT --headless): each icon is a small 3D model built
## here from primitives, lit, rendered at 1024 px and saved at 256 px with a transparent
## background into res://assets/icons3d/<kind>.png. Look.icon() draws these instead of the
## vector icon when the file exists. Run `--headless --import` afterwards.
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tools/render_icons_3d.gd [-- <sheet_dir>]
## With <sheet_dir>, also writes sheet.png there (every icon on a light and a dark band).

const RENDER := 1024
const OUT := 256
const DIR := "res://assets/icons3d"

const HONEY := Color("#FFC43D")
const HONEY_DEEP := Color("#E8A32E")
const TEAL := Color("#2A9D8F")
const RED := Color("#F0524A")
const PLUM := Color("#4A2E5A")
const CORAL := Color("#FF7A45")
const CREAM := Color("#FFF6E6")
const WOOD := Color("#B5733A")
const WOOD_LIGHT := Color("#D18A47")
const NEUTRAL := Color(0.5, 0.5, 0.5) ## models the game tints: grey keeps their shading below white

var vp: SubViewport
var stage: Node3D


func _init() -> void:
	_run.call_deferred()


func _mat(col: Color, rough := 0.42, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _gold(col := HONEY) -> StandardMaterial3D:
	return _mat(col, 0.3, 0.75)


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, mat, pos, rot)


func _cyl(parent: Node3D, radius: float, height: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 96
	return _mesh(parent, c, mat, pos, rot)


## A disc facing the camera (its axis along Z).
func _disc(parent: Node3D, radius: float, thick: float, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	return _cyl(parent, radius, thick, mat, pos, Vector3(90, 0, 0))


func _ball(parent: Node3D, radius: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return _mesh(parent, s, mat, pos)


func _torus(parent: Node3D, inner: float, outer: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 96
	t.ring_segments = 32
	return _mesh(parent, t, mat, pos, rot)


## A thin rod from a to b.
func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := _cyl(parent, radius, a.distance_to(b), mat, (a + b) / 2.0)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.UP).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## A flat outline (in XY) given a thickness, centred on z.
func _extrude(parent: Node3D, pts: PackedVector2Array, depth: float, mat: Material, pos := Vector3.ZERO) -> CSGPolygon3D:
	var p := CSGPolygon3D.new()
	p.polygon = pts
	p.mode = CSGPolygon3D.MODE_DEPTH
	p.depth = depth
	p.material = mat
	p.position = pos + Vector3(0, 0, depth / 2.0)
	parent.add_child(p)
	return p


func _star_pts(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := PI / 2.0 - i * PI / 5.0
		pts.append(Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.47))
	return pts


func _round_pts(w: float, h: float, rad: float, centre := Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [Vector2(w / 2 - rad, h / 2 - rad), Vector2(w / 2 - rad, -h / 2 + rad), Vector2(-w / 2 + rad, -h / 2 + rad), Vector2(-w / 2 + rad, h / 2 - rad)]
	for k in 4:
		for m in 9:
			var a := PI / 2.0 - k * PI / 2.0 - m * PI / 16.0
			pts.append(centre + corners[k] + Vector2(cos(a), sin(a)) * rad)
	return pts


# ---------------------------------------------------------------- the models
func _coin() -> Node3D:
	var n := Node3D.new()
	_disc(n, 0.95, 0.2, _gold())
	_torus(n, 0.78, 0.95, _gold(), Vector3(0, 0, 0.1), Vector3(90, 0, 0))
	_disc(n, 0.8, 0.22, _gold(HONEY_DEEP))
	_extrude(n, _star_pts(0.46), 0.07, _gold(), Vector3(0, 0, 0.1))
	n.rotation_degrees = Vector3(10, -26, 0)
	return n


func _star() -> Node3D:
	var n := Node3D.new()
	_extrude(n, _star_pts(1.02), 0.34, _gold(HONEY_DEEP))
	_extrude(n, _star_pts(0.8), 0.1, _gold(), Vector3(0, 0, 0.17))
	n.rotation_degrees = Vector3(8, -22, 0)
	return n


func _chest(gold: bool) -> Node3D:
	var n := Node3D.new()
	var body := _gold(HONEY_DEEP) if gold else _mat(WOOD, 0.6)
	var lid := _gold(HONEY) if gold else _mat(WOOD_LIGHT, 0.55)
	var band := _mat(PLUM, 0.35) if gold else _gold()
	_box(n, Vector3(1.5, 0.75, 1.0), body, Vector3(0, -0.3, 0))
	_cyl(n, 0.5, 1.5, lid, Vector3(0, 0.075, 0), Vector3(0, 0, 90))
	_box(n, Vector3(1.56, 0.11, 1.06), band, Vector3(0, 0.06, 0))
	_box(n, Vector3(1.56, 0.1, 1.06), band, Vector3(0, -0.64, 0))
	for x in [-0.5, 0.5]:
		_box(n, Vector3(0.15, 0.78, 1.05), band, Vector3(x, -0.3, 0))
		_cyl(n, 0.525, 0.15, band, Vector3(x, 0.075, 0), Vector3(0, 0, 90))
	if gold:
		_box(n, Vector3(0.3, 0.34, 0.08), _mat(PLUM, 0.35), Vector3(0, 0.0, 0.53))
		_ball(n, 0.13, _mat(RED, 0.12, 0.2), Vector3(0, 0.0, 0.58))
	else:
		_box(n, Vector3(0.28, 0.34, 0.1), _gold(), Vector3(0, 0.0, 0.53))
		_disc(n, 0.05, 0.04, _mat(Color("#3B2F2F")), Vector3(0, -0.03, 0.585))
	n.rotation_degrees = Vector3(20, -30, 0)
	n.scale = Vector3.ONE * 0.95
	return n


func _calendar() -> Node3D:
	var n := Node3D.new()
	_extrude(n, _round_pts(1.6, 1.6, 0.22), 0.2, _mat(Color.WHITE, 0.5))
	_extrude(n, _round_pts(1.6, 0.56, 0.22, Vector2(0, 0.52)), 0.24, _mat(RED, 0.4))
	_box(n, Vector3(1.6, 0.3, 0.24), _mat(RED, 0.4), Vector3(0, 0.39, 0))
	for x in [-0.4, 0.4]:
		_torus(n, 0.09, 0.15, _mat(Color("#E8E8EE"), 0.25, 0.8), Vector3(x, 0.8, 0.04), Vector3(0, 0, 90))
	for k in 6:
		var at := Vector3(-0.44 + (k % 3) * 0.44, -0.08 - (0.4 if k >= 3 else 0.0), 0.11)
		_disc(n, 0.13, 0.06, _mat(HONEY_DEEP if k == 4 else Color("#B9AFA6"), 0.4), at)
	n.rotation_degrees = Vector3(8, -22, 0)
	return n


func _bag() -> Node3D:
	var n := Node3D.new()
	_torus(n, 0.3, 0.4, _mat(Color.WHITE, 0.45), Vector3(0, 0.42, 0), Vector3(90, 0, 0))
	_extrude(n, _round_pts(1.5, 1.3, 0.2, Vector2(0, -0.22)), 0.6, _mat(CORAL, 0.38))
	_box(n, Vector3(1.52, 0.16, 0.62), _mat(CORAL.darkened(0.18), 0.4), Vector3(0, 0.22, 0))
	_extrude(n, _star_pts(0.34), 0.07, _mat(CREAM, 0.4), Vector3(0, -0.36, 0.3))
	n.rotation_degrees = Vector3(8, -26, 0)
	return n


func _book() -> Node3D:
	var n := Node3D.new()
	for side in [-1.0, 1.0]:
		_box(n, Vector3(0.86, 1.36, 0.07), _mat(TEAL, 0.45), Vector3(side * 0.4, 0, -0.05), Vector3(0, -side * 16.0, 0))
		_box(n, Vector3(0.78, 1.24, 0.12), _mat(Color.WHITE, 0.6), Vector3(side * 0.39, 0, 0.03), Vector3(0, -side * 16.0, 0))
		for k in 3:
			_box(n, Vector3(0.5, 0.045, 0.02), _mat(Color("#B9AFA6"), 0.6), Vector3(side * 0.4, 0.3 - k * 0.24, 0.1), Vector3(0, -side * 16.0, 0))
	_box(n, Vector3(0.14, 0.62, 0.03), _mat(RED, 0.35), Vector3(0.56, 0.42, 0.16), Vector3(0, -16, 0))
	n.rotation_degrees = Vector3(24, -8, 0)
	n.scale = Vector3.ONE * 1.12
	return n


func _target() -> Node3D:
	var n := Node3D.new()
	_disc(n, 0.95, 0.12, _mat(RED, 0.35))
	_disc(n, 0.7, 0.17, _mat(Color.WHITE, 0.4))
	_disc(n, 0.45, 0.22, _mat(RED, 0.35))
	_disc(n, 0.18, 0.27, _mat(Color.WHITE, 0.4))
	var tip := Vector3(0, 0, 0.13)
	var tail := Vector3(0.5, 0.55, 0.85)
	_rod(n, tip, tail, 0.04, _mat(PLUM, 0.3))
	for k in 3: # the fletching
		var f := _box(n, Vector3(0.24, 0.3, 0.02), _mat(HONEY, 0.4), tail - (tail - tip).normalized() * 0.12)
		f.basis = Basis((tail - tip).normalized(), k * TAU / 3.0) * Basis.looking_at(Vector3(1, -1, 0), tail - tip)
	n.rotation_degrees = Vector3(8, -22, 0)
	return n


func _tapestry() -> Node3D:
	var n := Node3D.new()
	var wood := _mat(WOOD, 0.5)
	_rod(n, Vector3(-0.98, 0.82, 0), Vector3(0.98, 0.82, 0), 0.075, wood)
	_ball(n, 0.13, wood, Vector3(-0.98, 0.82, 0))
	_ball(n, 0.13, wood, Vector3(0.98, 0.82, 0))
	_box(n, Vector3(1.56, 1.56, 0.1), _mat(CREAM, 0.8), Vector3(0, 0.02, 0))
	for k in 9:
		var col := RED if k == 4 else (TEAL if k % 2 == 0 else HONEY)
		@warning_ignore("integer_division")
		_box(n, Vector3(0.44, 0.44, 0.08), _mat(col, 0.7), Vector3(-0.49 + (k % 3) * 0.49, 0.51 - (k / 3) * 0.49, 0.07))
	for k in 6:
		_cyl(n, 0.045, 0.26, _mat(HONEY, 0.6), Vector3(-0.65 + k * 0.26, -0.88, 0))
	n.rotation_degrees = Vector3(6, -22, 0)
	n.scale = Vector3.ONE * 0.95
	return n


## A rounded, pillowy box (a superellipsoid): soft edges that catch the light.
func _pillow(parent: Node3D, size: Vector3, e: float, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 160
	s.rings = 80
	var arrays := s.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var half := size / 2.0
	var n := 2.0 / e
	for i in verts.size():
		var p := verts[i].normalized()
		var q := Vector3(signf(p.x) * pow(absf(p.x), e), signf(p.y) * pow(absf(p.y), e), signf(p.z) * pow(absf(p.z), e))
		verts[i] = q * half
		var g := Vector3(signf(q.x) * pow(absf(q.x), n - 1.0) / half.x, signf(q.y) * pow(absf(q.y), n - 1.0) / half.y, signf(q.z) * pow(absf(q.z), n - 1.0) / half.z)
		normals[i] = g.normalized() if g.length() > 0.0 else p
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh(parent, mesh, mat, pos)


func _cone(parent: Node3D, radius: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 64
	return _mesh(parent, c, mat, pos)


const WHEEL := ["#FFD166", "#2A9D8F", "#FF8FA3", "#6C9FE0", "#F4A261", "#9B8BD1", "#7FD8BE", "#E76F51"]


## Face-on, so the game can turn it; the pointer stays a 2D shape on top.
func _wheel() -> Node3D:
	var n := Node3D.new()
	for k in 8:
		var pts := PackedVector2Array([Vector2.ZERO])
		for m in 9:
			var a := -(k * TAU / 8.0 + (TAU / 8.0) * m / 8.0)
			pts.append(Vector2(cos(a), sin(a)) * 1.2)
		_extrude(n, pts, 0.2, _mat(Color(WHEEL[k]), 0.4))
	_torus(n, 1.12, 1.3, _gold(), Vector3(0, 0, 0.08), Vector3(90, 0, 0))
	for k in 8:
		var a := k * TAU / 8.0
		_ball(n, 0.055, _mat(Color.WHITE, 0.3), Vector3(cos(a) * 1.21, sin(a) * 1.21, 0.17))
	_disc(n, 0.3, 0.3, _gold(HONEY_DEEP))
	_ball(n, 0.22, _gold(), Vector3(0, 0, 0.14))
	return n


## The watch without its hand (the game draws the turning hand).
func _stopwatch() -> Node3D:
	var n := Node3D.new()
	_cyl(n, 0.16, 0.34, _mat(PLUM, 0.3), Vector3(0, 1.08, 0))
	_cyl(n, 0.26, 0.14, _mat(PLUM.lightened(0.15), 0.3), Vector3(0, 1.26, 0))
	_disc(n, 0.98, 0.3, _mat(PLUM, 0.3))
	_torus(n, 0.82, 0.98, _mat(PLUM.lightened(0.12), 0.25), Vector3(0, 0, 0.15), Vector3(90, 0, 0))
	_disc(n, 0.82, 0.34, _mat(HONEY, 0.35))
	for k in 12:
		var a := k * TAU / 12.0
		_disc(n, 0.035 if k % 3 else 0.06, 0.36, _mat(PLUM, 0.4), Vector3(cos(a) * 0.68, sin(a) * 0.68, 0))
	_ball(n, 0.1, _mat(PLUM, 0.25), Vector3(0, 0, 0.16))
	n.position = Vector3(0, -0.15, 0)
	return n


## Neutral white: the game tints it with the tile style. Seen a little from above its lower edge.
func _tile() -> Node3D:
	var n := Node3D.new()
	_pillow(n, Vector3(2.1, 2.1, 0.9), 0.22, _mat(NEUTRAL, 0.32))
	n.rotation_degrees = Vector3(-13, 0, 0)
	return n


## A level button for the map: a dome on a rim, white so the game can tint it.
func _node() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 0.3)
	_disc(n, 1.0, 0.34, white)
	_pillow(n, Vector3(1.9, 1.9, 0.62), 0.8, white, Vector3(0, 0, 0.14))
	n.rotation_degrees = Vector3(-16, 0, 0)
	return n


func _tree_top() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 0.75)
	for b in [[0.0, 0.0, 0.0, 0.8], [-0.55, -0.2, 0.25, 0.55], [0.55, -0.22, 0.2, 0.55], [-0.2, 0.45, 0.2, 0.55], [0.35, 0.38, 0.1, 0.5], [0.0, -0.1, 0.6, 0.5]]:
		_ball(n, b[3], white, Vector3(b[0], b[1], b[2]))
	return n


func _pine_top() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 0.75)
	for k in 3:
		_cone(n, 0.95 - k * 0.22, 0.95, white, Vector3(0, -0.6 + k * 0.58, 0))
	n.rotation_degrees = Vector3(16, 0, 0)
	return n


func _bush() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 0.75)
	for b in [[-0.6, -0.1, 0.0, 0.55], [0.0, 0.08, 0.1, 0.65], [0.62, -0.12, 0.0, 0.52], [-0.25, -0.2, 0.4, 0.4], [0.3, -0.22, 0.4, 0.38]]:
		_ball(n, b[3], white, Vector3(b[0], b[1], b[2]))
	return n


func _rock() -> Node3D:
	var n := Node3D.new()
	var grey := _mat(Color("#7E848B"), 0.85)
	_pillow(n, Vector3(1.9, 1.25, 1.3), 0.6, grey)
	_pillow(n, Vector3(0.9, 0.7, 0.8), 0.6, _mat(Color("#8F959C"), 0.85), Vector3(0.6, -0.25, 0.5))
	n.rotation_degrees = Vector3(14, -24, 6)
	return n


func _haystack() -> Node3D:
	var n := Node3D.new()
	var hay := _mat(Color("#E3B94F"), 0.9)
	_cyl(n, 0.85, 0.7, hay, Vector3(0, -0.4, 0))
	var dome := _ball(n, 0.85, hay, Vector3(0, -0.05, 0))
	dome.scale = Vector3(1, 0.95, 1)
	for k in 2:
		_torus(n, 0.82, 0.89, _mat(Color("#B98A2E"), 0.8), Vector3(0, -0.55 + k * 0.32, 0))
	n.rotation_degrees = Vector3(14, 0, 0)
	return n


func _taper(parent: Node3D, bottom: float, top: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 96
	return _mesh(parent, c, mat, pos)


## The map house in three layers that share one framing (none is cropped): "body" (walls, door,
## chimney, windows), "roof" (grey, tinted by the game) and "lit" (the windows alone, glowing).
func _house(layer: String) -> Node3D:
	var n := Node3D.new()
	if layer == "body":
		_box(n, Vector3(1.6, 1.0, 1.2), _mat(Color("#FFF3DC"), 0.8), Vector3(0, -0.43, 0))
		_box(n, Vector3(1.66, 0.2, 1.26), _mat(Color("#E0CDA6"), 0.8), Vector3(0, -0.83, 0))
		_box(n, Vector3(0.34, 0.56, 0.06), _mat(WOOD, 0.7), Vector3(0, -0.65, 0.61))
		_box(n, Vector3(0.24, 0.6, 0.24), _mat(Color("#A0522D"), 0.8), Vector3(0.5, 0.62, -0.3))
	if layer == "roof":
		_extrude(n, PackedVector2Array([Vector2(-1.05, 0.02), Vector2(1.05, 0.02), Vector2(0, 0.98)]), 1.5, _mat(NEUTRAL, 0.7))
	if layer != "roof":
		var glass := _mat(Color("#9FD3F2"), 0.2)
		if layer == "lit":
			glass = StandardMaterial3D.new()
			glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glass.albedo_color = Color("#FFD66B")
		for x in [-0.5, 0.5]:
			_box(n, Vector3(0.3, 0.3, 0.05), glass, Vector3(x, -0.38, 0.61))
	n.rotation_degrees = Vector3(12, -24, 0)
	return n


func _windmill() -> Node3D:
	var n := Node3D.new()
	_taper(n, 0.63, 0.4, 1.83, _mat(Color("#F2E6D0"), 0.8), Vector3(0, -0.285, 0))
	_cone(n, 0.52, 0.62, _mat(Color("#C0504D"), 0.6), Vector3(0, 0.94, 0))
	_box(n, Vector3(0.34, 0.5, 0.1), _mat(WOOD, 0.7), Vector3(0, -0.95, 0.6))
	_box(n, Vector3(0.22, 0.22, 0.06), _mat(Color("#9FD3F2"), 0.2), Vector3(0, -0.1, 0.5))
	n.rotation_degrees = Vector3(10, 0, 0)
	return n


func _lighthouse() -> Node3D:
	var n := Node3D.new()
	for k in 4:
		_taper(n, 0.45 - k * 0.05, 0.4 - k * 0.05, 0.45, _mat(Color("#E2493B") if k % 2 == 0 else Color("#F4F1EA"), 0.6), Vector3(0, -1.075 + k * 0.45, 0))
	_cyl(n, 0.38, 0.07, _mat(PLUM, 0.6), Vector3(0, 0.53, 0))
	_cyl(n, 0.26, 0.36, _mat(Color("#BFE6FF"), 0.15), Vector3(0, 0.74, 0))
	_cone(n, 0.37, 0.36, _mat(Color("#3B2F4A"), 0.5), Vector3(0, 1.1, 0))
	n.rotation_degrees = Vector3(10, 0, 0)
	return n


func _cloud() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 1.0)
	for k in 5:
		var b := _ball(n, 0.72 - absf(k - 2) * 0.15, white, Vector3(-1.12 + k * 0.56, 0.12 - absf(k - 2) * 0.12, 0))
		b.scale = Vector3(1, 1, 0.7)
	var base := _ball(n, 1.0, white, Vector3(0, -0.28, 0))
	base.scale = Vector3(1.62, 0.34, 0.6)
	n.scale = Vector3.ONE * 0.88
	return n


func _fountain() -> Node3D:
	var n := Node3D.new()
	var stone := _mat(Color("#948F80"), 0.85)
	_cyl(n, 1.0, 0.34, stone, Vector3.ZERO)
	_cyl(n, 0.86, 0.36, _mat(Color("#3F86B0"), 0.45), Vector3.ZERO)
	_cyl(n, 0.16, 0.7, stone, Vector3(0, 0.3, 0))
	_cyl(n, 0.34, 0.08, stone, Vector3(0, 0.62, 0))
	_ball(n, 0.14, stone, Vector3(0, 0.74, 0))
	n.rotation_degrees = Vector3(58, 0, 0)
	return n


const ICON_WHITE := Color(0.8, 0.8, 0.8) ## reads as white once lit


## A ring sector from a0 to a1 (radians) with an arrow head at the a0 end, pointing away from the arc.
func _arrow_arc(parent: Node3D, r: float, half: float, a0: float, a1: float, mat: Material) -> void:
	var pts := PackedVector2Array()
	var steps := 40
	for i in steps + 1:
		var a := lerpf(a0, a1, i / float(steps))
		pts.append(Vector2(cos(a), sin(a)) * (r + half))
	for i in steps + 1:
		var a := lerpf(a1, a0, i / float(steps))
		pts.append(Vector2(cos(a), sin(a)) * (r - half))
	_extrude(parent, pts, 0.22, mat)
	var radial := Vector2(cos(a0), sin(a0))
	var tangent := Vector2(-radial.y, radial.x) * (1.0 if a0 > a1 else -1.0)
	var p := radial * r
	_extrude(parent, PackedVector2Array([p + tangent * half * 3.2, p + radial * half * 2.6, p - radial * half * 2.6]), 0.22, mat)


func _icon_undo() -> Node3D:
	var n := Node3D.new()
	_arrow_arc(n, 0.72, 0.15, deg_to_rad(150), deg_to_rad(-95), _mat(ICON_WHITE, 0.35))
	n.rotation_degrees = Vector3(8, -14, 0)
	return n


func _icon_restart() -> Node3D:
	var n := Node3D.new()
	_arrow_arc(n, 0.72, 0.15, deg_to_rad(55), deg_to_rad(55 - 305), _mat(ICON_WHITE, 0.35))
	n.scale.x = -1.0
	n.rotation_degrees = Vector3(8, -14, 0)
	return n


func _icon_gear() -> Node3D:
	var n := Node3D.new()
	var pts := PackedVector2Array()
	for k in 8:
		for q in [[-0.26, 0.74], [-0.15, 1.0], [0.15, 1.0], [0.26, 0.74]]:
			var a: float = k * TAU / 8.0 + q[0]
			pts.append(Vector2(cos(a), sin(a)) * q[1])
	_extrude(n, pts, 0.26, _mat(ICON_WHITE, 0.35))
	_disc(n, 0.3, 0.3, _mat(PLUM, 0.5))
	n.rotation_degrees = Vector3(8, -14, 0)
	return n


func _icon_home() -> Node3D:
	var n := Node3D.new()
	var white := _mat(ICON_WHITE, 0.35)
	_box(n, Vector3(1.25, 0.85, 0.5), white, Vector3(0, -0.5, 0))
	_extrude(n, PackedVector2Array([Vector2(-1.0, -0.12), Vector2(1.0, -0.12), Vector2(0, 0.85)]), 0.58, white)
	_box(n, Vector3(0.34, 0.5, 0.06), _mat(PLUM, 0.5), Vector3(0, -0.68, 0.26))
	n.rotation_degrees = Vector3(8, -16, 0)
	return n


func _icon_back() -> Node3D:
	var n := Node3D.new()
	_extrude(n, PackedVector2Array([Vector2(-0.7, 0), Vector2(0.2, 0.9), Vector2(0.6, 0.5), Vector2(0.1, 0), Vector2(0.6, -0.5), Vector2(0.2, -0.9)]), 0.26, _mat(ICON_WHITE, 0.35))
	n.rotation_degrees = Vector3(6, 14, 0)
	return n


func _icon_bulb() -> Node3D:
	var n := Node3D.new()
	var ink := _mat(Color("#3B2447"), 0.5)
	_ball(n, 0.62, _mat(Color(0.7, 0.68, 0.6), 0.2), Vector3(0, 0.2, 0))
	_cyl(n, 0.3, 0.36, ink, Vector3(0, -0.52, 0))
	_cyl(n, 0.19, 0.14, ink, Vector3(0, -0.76, 0))
	for k in 5:
		var a := deg_to_rad(20 + k * 35)
		var d := Vector3(cos(a), sin(a), 0)
		_rod(n, Vector3(0, 0.2, 0) + d * 0.85, Vector3(0, 0.2, 0) + d * 1.1, 0.055, ink)
	n.position.y = -0.1
	return n


## The bar of the loom: the game stretches its middle and keeps its round ends.
func _beam() -> Node3D:
	var n := Node3D.new()
	var wood := _mat(Color("#8A5529"), 0.6)
	_cyl(n, 0.14, 2.7, wood, Vector3.ZERO, Vector3(0, 0, 90))
	for x in [-1.35, 1.35]:
		_ball(n, 0.19, _mat(Color("#6E421F"), 0.5), Vector3(x, 0, 0))
	return n


func _yarn() -> Node3D:
	var n := Node3D.new()
	_ball(n, 0.9, _mat(Color("#6A4F92"), 0.85), Vector3.ZERO)
	var strand := _mat(Color("#8E74B8"), 0.85)
	for k in 5:
		_torus(n, 0.84, 0.93, strand, Vector3.ZERO, Vector3(20 + k * 34, k * 47, k * 25))
	return n


## A grey ball of yarn: rendered small, the backdrop draws it large and tinted, so it reads as out of focus.
func _yarn_soft() -> Node3D:
	var n := Node3D.new()
	_ball(n, 0.9, _mat(NEUTRAL, 0.9), Vector3.ZERO)
	var strand := _mat(Color(0.6, 0.6, 0.6), 0.9)
	for k in 5:
		_torus(n, 0.84, 0.93, strand, Vector3.ZERO, Vector3(20 + k * 34, k * 47, k * 25))
	return n


func _tuft() -> Node3D:
	var n := Node3D.new()
	var white := _mat(NEUTRAL, 0.8)
	for k in 5:
		var blade := _cone(n, 0.16, 1.5 - absf(k - 2) * 0.28, white, Vector3((k - 2) * 0.2, 0, 0))
		blade.rotation_degrees.z = -(k - 2) * 17.0
		blade.position.y = (1.5 - absf(k - 2) * 0.28) * 0.5 - 0.7
		blade.scale.z = 0.5
	return n


# ---------------------------------------------------------------- more map props
func _fence() -> Node3D:
	var n := Node3D.new()
	for k in 4:
		_box(n, Vector3(0.15, 0.62, 0.15), _mat(Color("#A8854F"), 0.8), Vector3(-0.9 + k * 0.6, 0, 0))
	for y in [0.13, -0.13]:
		_box(n, Vector3(2.05, 0.11, 0.08), _mat(Color("#8F6C3C"), 0.8), Vector3(0, y, 0.09))
	n.rotation_degrees = Vector3(12, -18, 0)
	return n


func _lamp() -> Node3D:
	var n := Node3D.new()
	var iron := _mat(Color("#3C3C46"), 0.5)
	_cyl(n, 0.05, 1.9, iron, Vector3(0, -0.2, 0))
	_cyl(n, 0.15, 0.1, iron, Vector3(0, -1.15, 0))
	_ball(n, 0.24, _mat(Color(0.64, 0.62, 0.54), 0.3), Vector3(0, 0.85, 0))
	_cone(n, 0.22, 0.16, iron, Vector3(0, 1.12, 0))
	return n


## Two layers sharing one framing: "a" the canopy (grey, tinted), "b" the pole and its knob.
func _umbrella(layer: String) -> Node3D:
	var n := Node3D.new()
	if layer == "a":
		_cone(n, 1.1, 0.55, _mat(NEUTRAL, 0.7), Vector3(0, 0.5, 0))
	else:
		_cyl(n, 0.045, 1.7, _mat(WOOD, 0.7), Vector3(0, -0.35, 0))
		_ball(n, 0.09, _mat(ICON_WHITE, 0.4), Vector3(0, 0.82, 0))
	n.rotation_degrees = Vector3(14, 0, 0)
	return n


func _palm() -> Node3D:
	var n := Node3D.new()
	var top := Vector3(0.15, 0.5, 0)
	_rod(n, Vector3(0, -1.2, 0), top, 0.09, _mat(Color("#7A5230"), 0.8))
	var green := _mat(Color("#2E7A40"), 0.7)
	for k in 6:
		var a := k * TAU / 6.0
		var leaf := _ball(n, 0.5, green, top + Vector3(cos(a), -0.12, sin(a)) * 0.55)
		leaf.rotation_degrees = Vector3(0, -rad_to_deg(a), -20)
		leaf.scale = Vector3(1.25, 0.16, 0.42)
	_ball(n, 0.13, _mat(Color("#5A3B1E"), 0.7), top + Vector3(0, -0.08, 0.1))
	n.rotation_degrees = Vector3(20, 0, 0)
	return n


func _bench() -> Node3D:
	var n := Node3D.new()
	var wood := _mat(Color("#8F6337"), 0.75)
	_box(n, Vector3(1.8, 0.1, 0.5), wood, Vector3(0, 0, 0))
	_box(n, Vector3(1.8, 0.36, 0.08), _mat(Color("#7A5230"), 0.75), Vector3(0, 0.36, -0.22))
	for x in [-0.75, 0.75]:
		for z in [-0.18, 0.18]:
			_box(n, Vector3(0.1, 0.4, 0.1), _mat(Color("#4E3620"), 0.75), Vector3(x, -0.24, z))
	n.rotation_degrees = Vector3(16, -20, 0)
	return n


func _log() -> Node3D:
	var n := Node3D.new()
	_cyl(n, 0.3, 1.9, _mat(Color("#6E4826"), 0.85), Vector3.ZERO, Vector3(0, 0, 90))
	_cyl(n, 0.27, 0.03, _mat(Color("#B88A55"), 0.8), Vector3(0.95, 0, 0), Vector3(0, 0, 90))
	_cyl(n, 0.14, 0.035, _mat(Color("#96693A"), 0.8), Vector3(0.955, 0, 0), Vector3(0, 0, 90))
	n.rotation_degrees = Vector3(10, -28, 0)
	return n


func _mushrooms() -> Node3D:
	var n := Node3D.new()
	for k in 3:
		var at := Vector3(-0.6 + k * 0.6, (k % 2) * -0.1, (k % 2) * 0.3)
		var r := 0.3 + (k % 2) * 0.1
		_cyl(n, 0.1, 0.4, _mat(Color("#BDB5A2"), 0.7), at + Vector3(0, -0.25, 0))
		var cap := _ball(n, r, _mat(Color("#C43A30"), 0.4), at)
		cap.scale.y = 0.7
		for d in [Vector3(-0.4, 0.55, 0.5), Vector3(0.35, 0.5, 0.6), Vector3(0, 0.3, 0.9)]:
			_ball(n, r * 0.16, _mat(ICON_WHITE, 0.5), at + d * r * Vector3(1, 0.7, 1))
	n.rotation_degrees = Vector3(14, 0, 0)
	return n


## Petals only, seen from above (grey, tinted); the game adds the yellow heart.
func _flower() -> Node3D:
	var n := Node3D.new()
	for k in 5:
		var a := k * TAU / 5.0 + PI / 2.0
		var petal := _ball(n, 0.42, _mat(NEUTRAL, 0.6), Vector3(cos(a), sin(a), 0) * 0.52)
		petal.scale.z = 0.4
	return n


func _boat() -> Node3D:
	var n := Node3D.new()
	_extrude(n, PackedVector2Array([Vector2(-0.85, 0), Vector2(0.85, 0), Vector2(0.5, -0.42), Vector2(-0.5, -0.42)]), 0.5, _mat(Color("#B23A30"), 0.5))
	_box(n, Vector3(1.74, 0.07, 0.56), _mat(Color("#8F6337"), 0.7), Vector3(0, 0.02, 0))
	_cyl(n, 0.035, 1.5, _mat(Color("#5A3B1E"), 0.7), Vector3(0, 0.75, 0))
	_extrude(n, PackedVector2Array([Vector2(0.07, 0.15), Vector2(0.07, 1.45), Vector2(0.85, 0.25)]), 0.04, _mat(ICON_WHITE, 0.6))
	_extrude(n, PackedVector2Array([Vector2(-0.07, 0.2), Vector2(-0.07, 1.2), Vector2(-0.6, 0.25)]), 0.04, _mat(Color("#D9534F"), 0.6))
	n.rotation_degrees = Vector3(10, -22, 0)
	return n


## Seen from above, its length along X: the game turns it to follow the road.
func _bridge() -> Node3D:
	var n := Node3D.new()
	for k in 8:
		_box(n, Vector3(0.27, 0.09, 1.3), _mat(Color("#9A7044") if k % 2 == 0 else Color("#86603A"), 0.8), Vector3(-1.05 + k * 0.3, 0, 0))
	for z in [-0.68, 0.68]:
		_cyl(n, 0.07, 2.5, _mat(Color("#5F4023"), 0.7), Vector3(0, 0.14, z), Vector3(0, 0, 90))
	n.rotation_degrees = Vector3(72, 0, 0)
	return n


func _well() -> Node3D:
	var n := Node3D.new()
	_cyl(n, 0.55, 0.55, _mat(Color("#7F858B"), 0.85), Vector3(0, -0.7, 0))
	_cyl(n, 0.42, 0.57, _mat(Color("#2F6E96"), 0.3), Vector3(0, -0.7, 0))
	for x in [-0.45, 0.45]:
		_box(n, Vector3(0.09, 1.0, 0.09), _mat(Color("#6E4826"), 0.8), Vector3(x, 0, 0))
	_extrude(n, PackedVector2Array([Vector2(-0.75, 0.45), Vector2(0.75, 0.45), Vector2(0, 0.95)]), 0.9, _mat(Color("#A8483C"), 0.6))
	n.rotation_degrees = Vector3(16, -24, 0)
	return n


func _duck() -> Node3D:
	var n := Node3D.new()
	var white := _mat(ICON_WHITE, 0.5)
	var body := _ball(n, 0.5, white, Vector3.ZERO)
	body.scale = Vector3(1.25, 0.8, 0.9)
	_ball(n, 0.28, white, Vector3(0.5, 0.45, 0))
	var beak := _cone(n, 0.1, 0.26, _mat(Color("#E0862A"), 0.5), Vector3(0.86, 0.42, 0))
	beak.rotation_degrees.z = -90
	_ball(n, 0.04, _mat(Color("#2A1B30"), 0.4), Vector3(0.62, 0.55, 0.2))
	var tail := _cone(n, 0.16, 0.3, white, Vector3(-0.62, 0.15, 0))
	tail.rotation_degrees.z = 50
	n.rotation_degrees = Vector3(12, -12, 0)
	return n


# ---------------------------------------------------------------- the big wheel and Purl
## The rim of the big wheel, face-on, its middle empty: the game draws the prize slices under it.
func _wheel_rim() -> Node3D:
	var n := Node3D.new()
	_torus(n, 1.28, 1.5, _gold(), Vector3.ZERO, Vector3(90, 0, 0))
	for k in 24:
		var a := k * TAU / 24.0
		_ball(n, 0.06, _mat(Color(0.72, 0.7, 0.62), 0.3), Vector3(cos(a), sin(a), 0) * 1.39 + Vector3(0, 0, 0.1))
	return n


func _wheel_hub() -> Node3D:
	var n := Node3D.new()
	_disc(n, 1.2, 0.3, _gold())
	var dome := _ball(n, 1.0, _gold(HONEY_DEEP), Vector3(0, 0, 0.1))
	dome.scale.z = 0.4
	_extrude(n, _star_pts(0.6), 0.12, _mat(ICON_WHITE, 0.3), Vector3(0, 0, 0.42))
	return n


func _wheel_pointer() -> Node3D:
	var n := Node3D.new()
	var red := _mat(Color("#C83A32"), 0.35)
	_extrude(n, PackedVector2Array([Vector2(0, -1.2), Vector2(-0.55, 0.45), Vector2(0.55, 0.45)]), 0.4, red)
	_ball(n, 0.6, red, Vector3(0, 0.55, 0))
	_ball(n, 0.24, _mat(ICON_WHITE, 0.3), Vector3(0, 0.55, 0.5))
	return n


## Purl's body: a grey ball of wound yarn, tinted by the equipped style. The face stays drawn.
func _purl_body() -> Node3D:
	var n := Node3D.new()
	_ball(n, 1.3, _mat(NEUTRAL, 0.8), Vector3.ZERO)
	var strand := _mat(Color(0.43, 0.43, 0.43), 0.8)
	for k in 6:
		_torus(n, 1.24, 1.325, strand, Vector3.ZERO, Vector3(64 + k * 9, -30 + k * 14, 8 + k * 21))
	return n


# ---------------------------------------------------------------- rendering
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	vp = SubViewport.new()
	vp.size = Vector2i(RENDER, RENDER)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.position = Vector3(0, 0, 6.4)
	stage.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 32, 0)
	key.light_energy = 0.42
	key.shadow_enabled = true
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8, -65, 0)
	fill.light_energy = 0.14
	stage.add_child(fill)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#BFD9F2")
	sky_mat.sky_horizon_color = Color("#FFF4E0")
	sky_mat.ground_horizon_color = Color("#F3DFC0")
	sky_mat.ground_bottom_color = Color("#B98A5A")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.2
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	# kind -> [model, saved size in px, crop to the model (sprites) or keep the square (icons)]
	var icons := {
		"coin": [_coin, 256, false], "star": [_star, 256, false], "chest": [_chest.bind(false), 256, false],
		"chest_gold": [_chest.bind(true), 256, false], "calendar": [_calendar, 256, false],
		"tapestry": [_tapestry, 256, false], "book": [_book, 256, false], "bag": [_bag, 256, false],
		"target": [_target, 256, false], "wheel": [_wheel, 320, true], "stopwatch": [_stopwatch, 256, true],
		"tile": [_tile, 512, true], "node": [_node, 384, true], "tree_top": [_tree_top, 320, true],
		"pine_top": [_pine_top, 320, true], "bush": [_bush, 256, true], "rock": [_rock, 256, true],
		"haystack": [_haystack, 256, true], "house_body": [_house.bind("body"), 256, false],
		"house_roof": [_house.bind("roof"), 256, false], "house_lit": [_house.bind("lit"), 256, false],
		"windmill": [_windmill, 384, true], "lighthouse": [_lighthouse, 384, true], "cloud": [_cloud, 512, true],
		"fountain": [_fountain, 256, true], "undo": [_icon_undo, 256, false], "restart": [_icon_restart, 256, false],
		"gear": [_icon_gear, 256, false], "home": [_icon_home, 256, false], "back": [_icon_back, 256, false],
		"bulb": [_icon_bulb, 256, false], "beam": [_beam, 768, true], "yarn": [_yarn, 192, true],
		"yarn_soft": [_yarn_soft, 72, true], "tuft": [_tuft, 128, true],
		"fence": [_fence, 192, true], "lamp": [_lamp, 256, true], "umbrella_a": [_umbrella.bind("a"), 256, false],
		"umbrella_b": [_umbrella.bind("b"), 256, false], "palm": [_palm, 256, true], "bench": [_bench, 192, true],
		"log": [_log, 192, true], "mushrooms": [_mushrooms, 192, true], "flower": [_flower, 96, true],
		"boat": [_boat, 160, true], "bridge": [_bridge, 384, true], "well": [_well, 160, true], "duck": [_duck, 128, true],
		"wheel_rim": [_wheel_rim, 768, true], "wheel_hub": [_wheel_hub, 256, true], "wheel_pointer": [_wheel_pointer, 160, true],
		"purl_body": [_purl_body, 320, true],
	}
	var done := {}
	for kind in icons:
		var model: Node3D = icons[kind][0].call()
		if kind in ["undo", "restart", "gear", "home", "back", "bulb"]:
			model.scale *= 1.28
		stage.add_child(model)
		for i in 6: # CSG shapes build their mesh a frame late
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		img.resize(icons[kind][1], icons[kind][1], Image.INTERPOLATE_LANCZOS)
		if icons[kind][2]:
			img = img.get_region(img.get_used_rect())
		img.save_png(ProjectSettings.globalize_path(DIR.path_join(kind + ".png")))
		var thumb: Image = img.duplicate()
		thumb.resize(OUT * img.get_width() / maxi(img.get_width(), img.get_height()), OUT * img.get_height() / maxi(img.get_width(), img.get_height()), Image.INTERPOLATE_LANCZOS)
		done[kind] = thumb
		print("Rendered ", kind)
		stage.remove_child(model)
		model.free()

	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var cols := 6
		@warning_ignore("integer_division")
		var rows := (done.size() + cols - 1) / cols
		var sheet := Image.create(cols * OUT, rows * OUT, false, Image.FORMAT_RGBA8)
		sheet.fill(Color("#8FCF6E"))
		sheet.fill_rect(Rect2i(0, 0, cols * OUT, OUT), Color("#FBF1DE"))
		sheet.fill_rect(Rect2i(0, OUT, cols * OUT, OUT), Color("#2F1B3B"))
		var i := 0
		for kind in done:
			var im: Image = done[kind]
			@warning_ignore("integer_division")
			sheet.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i((i % cols) * OUT, (i / cols) * OUT))
			i += 1
		DirAccess.make_dir_recursive_absolute(args[0])
		sheet.save_png(args[0].path_join("sheet.png"))
	quit()
