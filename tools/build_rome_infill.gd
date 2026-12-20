# Builds models/rome/city_infill.res from scratch/rome_infill_plan.json.
# Run with: /tmp/godot/godot --headless --path . --script tools/build_rome_infill.gd
extends SceneTree

const PLAN_PATH := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/83202a88-8cec-42c6-9792-536d4f71e7e0/scratch/rome_infill_plan.json"
const OUT_PATH := "res://models/rome/city_infill.res"

const WALLS := [
	Color("#e7ddcc"), Color("#e9d5b2"), Color("#e6b96c"), Color("#d99d59"),
	Color("#de9474"), Color("#cc7d5e"), Color("#efe4d0"), Color("#d9c6a9"),
	Color("#e2b073"), Color("#d4a47f"),
]
const ROOFS := [
	Color("#b84a32"), Color("#c6593e"), Color("#a9442e"),
	Color("#cf6c4a"), Color("#9e4736"), Color("#ba5638"),
]
const PLINTHS := [Color("#c2b39c"), Color("#cbbda6"), Color("#b8a991")]
const PLAZAS := [Color("#c9bea9"), Color("#bfb39c"), Color("#cfc4af")]
const AWNINGS := [Color("#c43a31"), Color("#2f7d55"), Color("#d49328"), Color("#a83c3c")]
const SHUTTERS := [Color("#546e55"), Color("#6b523d"), Color("#4f6659")]
const WIN_COL := Color("#3d4b5c")
const DOME_COL := Color("#839599")
const TRUNK_COL := Color("#6b4c35")

var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 20261220
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLAN_PATH))
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Warm travertine ground pads under outer neighborhoods (kept at y=0.03, below roads at ~0.12)
	for q in plan.plazas:
		var y: float = clampf(float(q.y), -0.1, 0.05) - 0.02
		var c: Color = PLAZAS[rng.randi() % PLAZAS.size()]
		_quad_up(Vector3(q.x, y, q.z), float(q.w), float(q.d), c)

	# 2. Roman palazzos, rowhouses, domes, and campanili
	for b in plan.buildings:
		_build_house(b)

	# 3. Curated Roman umbrella stone pines & slender cypresses
	for t in plan.trees:
		if t.kind == "pine":
			_build_pine(Vector3(t.x, maxf(0.0, float(t.y)), t.z), float(t.s))
		else:
			_build_cypress(Vector3(t.x, maxf(0.0, float(t.y)), t.z), float(t.s))

	st.index()
	var mesh := st.commit()
	var err := ResourceSaver.save(mesh, OUT_PATH, ResourceSaver.FLAG_COMPRESS)
	print("Saved ", OUT_PATH, " err=", err, " surfaces=", mesh.get_surface_count(), " aabb=", mesh.get_aabb())
	quit(0 if err == OK else 1)

# Clockwise front-face triangle (Godot convention) with flat face normal
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, uv := Vector2.ZERO) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.set_uv2(Vector2.ZERO)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.set_uv2(Vector2.ZERO)
	st.add_vertex(c)
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.set_uv2(Vector2.ZERO)
	st.add_vertex(b)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv := Vector2.ZERO) -> void:
	_tri(a, b, c, col, uv)
	_tri(a, c, d, col, uv)

func _quad_up(center: Vector3, w: float, d: float, col: Color) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var a := center + Vector3(-hw, 0, -hd)
	var b := center + Vector3(hw, 0, -hd)
	var c := center + Vector3(hw, 0, hd)
	var e := center + Vector3(-hw, 0, hd)
	_quad(a, b, c, e, col)

func _box(xform: Transform3D, w: float, h: float, d: float, col: Color, uv := Vector2.ZERO) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var p := [
		xform * Vector3(-hw, 0, -hd), xform * Vector3(hw, 0, -hd),
		xform * Vector3(hw, 0, hd), xform * Vector3(-hw, 0, hd),
		xform * Vector3(-hw, h, -hd), xform * Vector3(hw, h, -hd),
		xform * Vector3(hw, h, hd), xform * Vector3(-hw, h, hd),
	]
	_quad(p[0], p[4], p[5], p[1], col.darkened(0.05), uv) # -Z
	_quad(p[2], p[6], p[7], p[3], col, uv)                # +Z
	_quad(p[3], p[7], p[4], p[0], col.darkened(0.08), uv) # -X
	_quad(p[1], p[5], p[6], p[2], col.lightened(0.03), uv)# +X
	_quad(p[4], p[7], p[6], p[5], col.lightened(0.06), uv)# +Y

func _hip_roof(xform: Transform3D, w: float, d: float, y0: float, rh: float, col: Color) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var a := xform * Vector3(-hw, y0, -hd)
	var b := xform * Vector3(hw, y0, -hd)
	var c := xform * Vector3(hw, y0, hd)
	var e := xform * Vector3(-hw, y0, hd)
	if w >= d:
		var rx := maxf(0.25, hw - hd * 0.72)
		var r0 := xform * Vector3(-rx, y0 + rh, 0)
		var r1 := xform * Vector3(rx, y0 + rh, 0)
		_quad(a, r0, r1, b, col.darkened(0.06))
		_quad(c, r1, r0, e, col.lightened(0.04))
		_tri(e, r0, a, col.darkened(0.10))
		_tri(b, r1, c, col.lightened(0.02))
	else:
		var rz := maxf(0.25, hd - hw * 0.72)
		var r0 := xform * Vector3(0, y0 + rh, -rz)
		var r1 := xform * Vector3(0, y0 + rh, rz)
		_quad(e, r1, r0, a, col.darkened(0.08))
		_quad(b, r0, r1, c, col.lightened(0.04))
		_tri(a, r0, b, col.darkened(0.05))
		_tri(c, r1, e, col.lightened(0.02))
	# Underside eaves so camera never peeks inside roof overhang
	_quad(a, b, c, e, col.darkened(0.25))

func _build_house(b: Dictionary) -> void:
	var x := float(b.x)
	var z := float(b.z)
	var y := clampf(float(b.y), -0.2, 1.5)
	var w := float(b.w)
	var d := float(b.d)
	var h := float(b.h)
	var ry := float(b.ry)
	var base_xf := Transform3D(Basis(Vector3.UP, ry), Vector3(x, y - 0.5, z))
	var wall_col: Color = WALLS[rng.randi() % WALLS.size()]
	var roof_col: Color = ROOFS[rng.randi() % ROOFS.size()]
	var plinth_col: Color = PLINTHS[rng.randi() % PLINTHS.size()]
	var shut_col: Color = SHUTTERS[rng.randi() % SHUTTERS.size()]
	var has_shutters := rng.randf() < 0.62
	var has_awning := rng.randf() < 0.42

	# 0. Local travertine sidewalk apron (sits cleanly above outer grass at ~0.07, clear of all roads)
	var apron_top := maxf(0.09, y + 0.08)
	var apron_xf := Transform3D(Basis(Vector3.UP, ry), Vector3(x, apron_top - 0.60, z))
	var apron_col: Color = PLAZAS[rng.randi() % PLAZAS.size()]
	_box(apron_xf, w + 1.8, 0.60, d + 1.8, apron_col)
	# 1. Foundation + stone plinth base
	_box(base_xf, w + 0.14, 1.45, d + 0.14, plinth_col)
	# 2. Main plastered facade
	var wall_xf := Transform3D(Basis(Vector3.UP, ry), Vector3(x, y + 0.95, z))
	var body_h := maxf(2.2, h - 0.95)
	_box(wall_xf, w, body_h, d, wall_col)
	# 3. Cornice ledge under roof
	var corn_xf := Transform3D(Basis(Vector3.UP, ry), Vector3(x, y + h - 0.22, z))
	_box(corn_xf, w + 0.36, 0.28, d + 0.36, plinth_col.lightened(0.12))
	# 4. Terracotta hipped roof with overhanging eaves
	var rh := clampf(minf(w, d) * rng.randf_range(0.24, 0.34), 1.05, 2.25)
	var roof_xf := Transform3D(Basis(Vector3.UP, ry), Vector3(x, y + h + 0.06, z))
	_hip_roof(roof_xf, w + 0.44, d + 0.44, 0.0, rh, roof_col)

	# 5. Chimneys
	if rng.randf() < 0.58:
		var cx := rng.randf_range(-w * 0.26, w * 0.26)
		var cz := rng.randf_range(-d * 0.24, d * 0.24)
		var ch_xf := roof_xf * Transform3D(Basis(), Vector3(cx, rh * 0.35, cz))
		_box(ch_xf, 0.48, rh * 0.65 + 0.72, 0.48, roof_col.darkened(0.12))
		_box(ch_xf * Transform3D(Basis(), Vector3(0, rh * 0.65 + 0.68, 0)), 0.62, 0.14, 0.62, plinth_col)

	# 6. Night-glowing windows on all 4 facades (UV.y in -0.18..-0.88 lights up amber in lowpoly.gdshaderinc!)
	var floors := maxi(1, int(floor((body_h - 0.3) / 1.95)))
	var cols_x := maxi(1, int(floor((w - 0.9) / 1.55)))
	var cols_z := maxi(1, int(floor((d - 0.9) / 1.55)))
	for fl in floors:
		var wy := 0.5 + fl * ((body_h - 0.8) / maxf(1.0, float(floors)))
		# +Z and -Z faces
		for side in [-1.0, 1.0]:
			for ix in cols_x:
				var wx := (ix - (cols_x - 1) * 0.5) * minf(1.6, (w - 1.1) / maxf(1.0, float(cols_x)))
				var glow_uv := Vector2(0.0, -rng.randf_range(0.18, 0.88))
				var wf := wall_xf * Transform3D(Basis(), Vector3(wx, wy, side * (d * 0.5 + 0.03)))
				var p0 := wf * Vector3(-0.27, 0.0, 0.0)
				var p1 := wf * Vector3(0.27, 0.0, 0.0)
				var p2 := wf * Vector3(0.27, 0.78, 0.0)
				var p3 := wf * Vector3(-0.27, 0.78, 0.0)
				if side > 0.0: _quad(p0, p3, p2, p1, WIN_COL, glow_uv)
				else: _quad(p1, p2, p3, p0, WIN_COL, glow_uv)
				if has_shutters:
					for sx in [-0.36, 0.36]:
						var s0 := wf * Vector3(sx - 0.08, 0.0, side * 0.01)
						var s1 := wf * Vector3(sx + 0.08, 0.0, side * 0.01)
						var s2 := wf * Vector3(sx + 0.08, 0.78, side * 0.01)
						var s3 := wf * Vector3(sx - 0.08, 0.78, side * 0.01)
						if side > 0.0: _quad(s0, s3, s2, s1, shut_col)
						else: _quad(s1, s2, s3, s0, shut_col)
		# +X and -X faces
		for side in [-1.0, 1.0]:
			for iz in cols_z:
				var wz := (iz - (cols_z - 1) * 0.5) * minf(1.6, (d - 1.1) / maxf(1.0, float(cols_z)))
				var glow_uv := Vector2(0.0, -rng.randf_range(0.18, 0.88))
				var wf := wall_xf * Transform3D(Basis(), Vector3(side * (w * 0.5 + 0.03), wy, wz))
				var p0 := wf * Vector3(0.0, 0.0, -0.27)
				var p1 := wf * Vector3(0.0, 0.0, 0.27)
				var p2 := wf * Vector3(0.0, 0.78, 0.27)
				var p3 := wf * Vector3(0.0, 0.78, -0.27)
				if side > 0.0: _quad(p1, p2, p3, p0, WIN_COL, glow_uv)
				else: _quad(p0, p3, p2, p1, WIN_COL, glow_uv)

	# 7. Ground-floor café/shop awning for authentic street life
	if has_awning:
		var aw_col: Color = AWNINGS[rng.randi() % AWNINGS.size()]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var aw_w := minf(w * 0.65, 3.6)
		var aw_d := 0.88
		var a0 := wall_xf * Vector3(-aw_w * 0.5, 0.92, side * (d * 0.5 + 0.02))
		var a1 := wall_xf * Vector3(aw_w * 0.5, 0.92, side * (d * 0.5 + 0.02))
		var a2 := wall_xf * Vector3(aw_w * 0.5, 0.48, side * (d * 0.5 + aw_d))
		var a3 := wall_xf * Vector3(-aw_w * 0.5, 0.48, side * (d * 0.5 + aw_d))
		if side > 0.0: _quad(a0, a3, a2, a1, aw_col)
		else: _quad(a1, a2, a3, a0, aw_col)

	# 8. Occasional Baroque Roman dome or slender bell tower (campanile) for skyline magic!
	if b.get("dome", false):
		_build_dome(roof_xf * Transform3D(Basis(), Vector3(0, rh * 0.3, 0)), minf(w, d) * 0.34, plinth_col.lightened(0.08))
	elif b.get("tower", false):
		var tx := w * 0.25 if rng.randf() < 0.5 else -w * 0.25
		var tz := d * 0.22 if rng.randf() < 0.5 else -d * 0.22
		var tw_xf := roof_xf * Transform3D(Basis(), Vector3(tx, -0.2, tz))
		_box(tw_xf, 1.8, 6.2, 1.8, wall_col.darkened(0.04))
		_box(tw_xf * Transform3D(Basis(), Vector3(0, 6.0, 0)), 2.15, 0.28, 2.15, plinth_col.lightened(0.1))
		_hip_roof(tw_xf, 2.25, 2.25, 6.26, 2.1, roof_col)

func _build_dome(xf: Transform3D, rad: float, drum_col: Color) -> void:
	var segs := 10
	var drum_h := rad * 0.9
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var c0 := Vector3(cos(a0) * rad, 0, sin(a0) * rad)
		var c1 := Vector3(cos(a1) * rad, 0, sin(a1) * rad)
		_quad(xf * c0, xf * (c0 + Vector3.UP * drum_h), xf * (c1 + Vector3.UP * drum_h), xf * c1, drum_col)
		# dome rings (3 latitudes)
		for ring in 3:
			var t0 := float(ring) / 3.0 * (PI * 0.48)
			var t1 := float(ring + 1) / 3.0 * (PI * 0.48)
			var p0 := Vector3(cos(a0) * rad * cos(t0), drum_h + rad * 1.15 * sin(t0), sin(a0) * rad * cos(t0))
			var p1 := Vector3(cos(a1) * rad * cos(t0), drum_h + rad * 1.15 * sin(t0), sin(a1) * rad * cos(t0))
			var p2 := Vector3(cos(a1) * rad * cos(t1), drum_h + rad * 1.15 * sin(t1), sin(a1) * rad * cos(t1))
			var p3 := Vector3(cos(a0) * rad * cos(t1), drum_h + rad * 1.15 * sin(t1), sin(a0) * rad * cos(t1))
			_quad(xf * p0, xf * p3, xf * p2, xf * p1, DOME_COL.lightened(ring * 0.04))
	# tiny stone lantern
	_box(xf * Transform3D(Basis(), Vector3(0, drum_h + rad * 1.08, 0)), rad * 0.34, rad * 0.55, rad * 0.34, drum_col)

func _build_pine(pos: Vector3, sc: float) -> void:
	var xf := Transform3D(Basis().scaled(Vector3.ONE * sc), pos)
	_box(xf, 0.34, 4.2, 0.34, TRUNK_COL)
	var green := Color("#4f703d") if rng.randf() < 0.5 else Color("#5b7c46")
	var segs := 8
	var r := 2.05
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector3(cos(a0) * r, 4.05, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 4.05, sin(a1) * r)
		var top := Vector3(0, 5.15, 0)
		var bot := Vector3(0, 3.65, 0)
		_tri(xf * p0, xf * top, xf * p1, green.lightened(0.05 if i % 2 == 0 else -0.02))
		_tri(xf * p1, xf * bot, xf * p0, green.darkened(0.18))

func _build_cypress(pos: Vector3, sc: float) -> void:
	var xf := Transform3D(Basis().scaled(Vector3.ONE * sc), pos)
	_box(xf, 0.24, 1.0, 0.24, TRUNK_COL)
	var green := Color("#3d5c33") if rng.randf() < 0.5 else Color("#47693a")
	var segs := 7
	var r := 0.72
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var b0 := Vector3(cos(a0) * r * 0.75, 0.9, sin(a0) * r * 0.75)
		var b1 := Vector3(cos(a1) * r * 0.75, 0.9, sin(a1) * r * 0.75)
		var m0 := Vector3(cos(a0) * r, 2.5, sin(a0) * r)
		var m1 := Vector3(cos(a1) * r, 2.5, sin(a1) * r)
		var top := Vector3(0, 5.6, 0)
		_quad(xf * b0, xf * m0, xf * m1, xf * b1, green.darkened(0.06 if i % 2 == 0 else 0.0))
		_tri(xf * m0, xf * top, xf * m1, green.lightened(0.04 if i % 2 == 0 else -0.02))
