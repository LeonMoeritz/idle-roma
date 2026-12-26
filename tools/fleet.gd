# The vehicles that only one city has, made out of the ones that all share: Shanghai's red taxi with the white roof and its electric bus.
# Run it after the shared vehicles were built anew (tools/car_parts.gd, tools/details.gd), before weld_models.gd:
# cp tools/fleet.gd models/_f.gd && godot --headless --path . --script res://models/_f.gd ; rm models/_f.gd
# Berlin's yellow trams alone: the same with `-- berlin` behind it. They need no other vehicle.
# The game takes models/<city>/car_taxi.res instead of models/car_taxi.res if it is there (Traffic.vehicle).
extends SceneTree

const RED := Color("#d3222b")
const WHITE := Color("#f3f4f2")

func _init() -> void:
	if "berlin" in OS.get_cmdline_user_args():
		_low_tram("res://models/berlin/tram.res", true)
		_low_tram("res://models/berlin/tram1.res", false)
		quit()
		return
	_taxi("res://models/car_taxi.res", "res://models/shanghai/car_taxi.res")
	_electric("res://models/bus.res", "res://models/shanghai/bus.res")
	quit()

## The triangles of a model, each as its three corners [point, normal, colour, uv, uv2]
func _open(path: String) -> Array:
	var m: ArrayMesh = load(path)
	assert(not m.has_meta("ready"), "welded already: start from the model as it was built")
	var a := m.surface_get_arrays(0)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
	var out := []
	for t in range(0, ix.size(), 3):
		out.append(range(3).map(func(k: int) -> Array:
			var i := ix[t + k]
			return [a[Mesh.ARRAY_VERTEX][i], a[Mesh.ARRAY_NORMAL][i], a[Mesh.ARRAY_COLOR][i], a[Mesh.ARRAY_TEX_UV][i], a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO]))
	return out

func _close(all: Array, path: String, meta: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in all:
		for q: Array in t:
			st.set_normal(q[1])
			st.set_color(q[2])
			st.set_uv(q[3])
			st.set_uv2(q[4])
			st.add_vertex(q[0])
	st.index()
	var m := st.commit()
	for k: StringName in meta: m.set_meta(k, true)
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	print(path, ": ", all.size(), " triangles")

func _low(t: Array) -> float: return minf(t[0][0].y, minf(t[1][0].y, t[2][0].y))
func _high(t: Array) -> float: return maxf(t[0][0].y, maxf(t[1][0].y, t[2][0].y))

func _taxi(from: String, to: String) -> void:
	var all := _open(from)
	for t: Array in all:
		var c: Color = t[0][2]
		var stripe: bool = _low(t) > 0.37 and _high(t) < 0.59 and c.r > 0.8 and c.b < 0.25 and t[0][3].y == 0.0 and absf(t[0][0].x) > 0.6
		if t[0][4].x != 1.0 and not stripe: continue
		var roof: bool = _low(t) > 0.76 and (t[0][1].y > 0.9 or _high(t) > 1.1)      # the upper part of the body
		for q: Array in t:
			q[2] = RED if stripe or c.r > 0.9 and not roof else WHITE if roof else Color(RED * 0.5, 1)
			q[4] = Vector2.ZERO
	_close(all, to, [&"details"])

## Shanghai's electric bus, on one floor, or it would not fit under the ramps of the elevated road: the wheels of the shared one, jade
## below and white above, glass all round, batteries under a cover on the roof, a line of light along its side.
func _electric(from: String, to: String) -> void:
	const JADE := Color("#0f9c8c")
	const DARK := Color("#232a33")
	const GLASS := Color("#5f7f8d")
	var s := Shell.new()
	var body := s.plan(0.8, 2.36, 0.26)
	var up := s.plan(0.77, 2.24, 0.26)
	s.layer(s.plan(0.66, 2.2, 0.2), 0.14, s.plan(0.7, 2.24, 0.2), 0.24, DARK)
	s.layer(s.plan(0.76, 2.32, 0.26), 0.24, body, 0.36, DARK)
	s.layer(body, 0.36, body, 0.86, JADE)
	s.layer(body, 0.86, s.plan(0.795, 2.34, 0.26), 1.0, WHITE)
	s.layer(s.plan(0.795, 2.34, 0.26), 1.0, up, 1.84, GLASS, -1.5)
	s.layer(up, 1.84, s.plan(0.74, 2.16, 0.26), 2.06, WHITE)
	s.layer(s.plan(0.74, 2.16, 0.26), 2.06, s.plan(0.62, 1.98, 0.24), 2.13, WHITE, 0.0, true)
	s.layer(s.plan(0.54, 1.5, 0.2), 2.12, s.plan(0.48, 1.4, 0.2), 2.36, Color("#c3cbd2"), 0.0, true)
	for z: float in [-0.9, -0.3, 0.3, 0.9]: s.box(0.0, 2.37, z, 0.4, 0.012, 0.2, Color("#33485e"))
	for e: float in [-1.0, 1.0]:
		for z: float in [-1.75, -0.98, -0.2, 0.55, 1.3]: s.box(e * 0.782, 1.42, z, 0.02, 0.43, 0.035, DARK)
		s.box(e * 0.806, 0.93, 0.0, 0.008, 0.022, 2.0, Color("#36e6ff"), -2.6)
		s.box(e * 0.84, 1.62, 2.3, 0.05, 0.16, 0.05, DARK)
		s.box(e * 0.46, 0.62, 2.35, 0.17, 0.035, 0.03, Color("#fff4cf"), -2.8)
	for z: float in [0.8, -1.0]:      # the doors are on its right
		s.box(-0.8, 1.05, z, 0.014, 0.74, 0.36, Color("#aab4bc"))
		for e: float in [-0.175, 0.175]: s.box(-0.812, 1.05, z + e, 0.008, 0.66, 0.145, Color("#4c6876"), -0.9)
	s.box(0.0, 1.97, 2.2, 0.5, 0.075, 0.03, Color("#ffb13a"), -2.4)      # where it goes
	s.box(0.0, 0.62, -2.35, 0.6, 0.03, 0.02, Color("#ff3b30"), -2.0)
	s.box(0.0, 0.62, 2.36, 0.12, 0.05, 0.02, WHITE)
	s.all.append_array(_open(from).filter(func(t: Array) -> bool: return _high(t) < 0.8 and t[0][2].get_luminance() < 0.12 and absf(t[0][0].x) > 0.6))
	_close(s.all, to, [])

## Berlin's yellow trams, on one floor and as long as a bus. young: low, three parts with dark bellows between them, glass all round and a slanting face; else one from the seventies, with a white belt and posts between its windows.
func _low_tram(to: String, young: bool) -> void:
	var s := Shell.new()
	var yellow := Color("#f2bd1d")
	var dark := Color("#2f333b")
	var glass := Color("#6f7270")      # lit from within at night
	var cut := 0.3 if young else 0.2
	var o := s.plan(0.76, 2.32, cut)
	var up := s.plan(0.74, 2.1 if young else 2.27, cut)
	s.layer(s.plan(0.64, 2.1, 0.2), 0.08, s.plan(0.64, 2.1, 0.2), 0.3, dark)
	s.layer(s.plan(0.75, 2.3, cut), 0.24, o, 0.42, Color("#5b6068") if young else Color("#8f8b84"))
	s.layer(o, 0.42, o, 0.98, yellow)
	if young:
		s.layer(o, 0.98, up, 1.86, glass, -1.5)
		s.layer(s.plan(0.75, 2.12, cut), 1.86, s.plan(0.74, 2.08, cut), 2.12, yellow)
		s.layer(s.plan(0.74, 2.08, cut), 2.12, s.plan(0.56, 1.85, 0.24), 2.24, Color("#c9ccd0"), 0.0, true)
		for z: float in [-0.78, 0.78]: s.box(0.0, 1.22, z, 0.752, 0.98, 0.075, dark)
		for e: float in [-1.0, 1.0]:
			for z: float in [-1.5, 0.0, 1.5]:
				s.box(e * 0.755, 1.08, z, 0.012, 0.76, 0.27, Color("#4a5560"), -0.4)      # doors
				s.box(e * 0.768, 1.08, z, 0.006, 0.76, 0.012, yellow)
	else:
		s.layer(s.plan(0.768, 2.328, cut), 0.84, s.plan(0.768, 2.328, cut), 0.98, Color("#f3efe2"))
		s.layer(up, 0.98, up, 1.72, glass, -1.5)
		s.layer(o, 1.72, o, 1.98, yellow)
		s.layer(o, 1.98, s.plan(0.55, 2.05, 0.2), 2.18, Color("#b9b6ae"), 0.0, true)
		for e: float in [-1.0, 1.0]:
			for i in 7: s.box(e * 0.742, 1.35, -1.92 + i * 0.64, 0.02, 0.37, 0.05, yellow)
			for z: float in [-1.28, 0.64]: s.box(e * 0.765, 1.02, z, 0.012, 0.7, 0.25, Color("#4a5560"), -0.4)
	for z: float in [-1.25, 1.2]: s.box(0.0, 2.3 if young else 2.24, z, 0.36, 0.09, 0.36, Color("#9a9c9c"))
	for e: float in [-0.32, 0.32]:      # the arm that reaches for the wire
		s.box(e * 0.5, 2.42, 0.0, 0.025, 0.24, 0.025, Color("#4a5364"))
	s.box(0.0, 2.68, 0.0, 0.5, 0.025, 0.05, Color("#4a5364"))
	s.box(0.0, 1.99 if young else 1.85, 2.13 if young else 2.33, 0.36, 0.09, 0.02, Color("#ffc84a"), -2.0)         # where it goes
	for e: float in [-1.0, 1.0]:
		s.box(e * 0.36, 0.66, 2.32, 0.08, 0.055 if young else 0.075, 0.03, Color("#fff4cf"), -2.8)
		s.box(e * 0.36, 0.66, -2.32, 0.07, 0.06, 0.03, Color("#ff3b30"), -1.8)
	_close(s.all, to, [])

## What such a vehicle is put together from: rings with eight corners, one over the other, and boxes. glow < 0: lit from within at night.
class Shell:
	var all := []

	func plan(w: float, l: float, cut: float) -> Array: return [Vector2(-w + cut, l), Vector2(w - cut, l), Vector2(w, l - cut * 1.6), Vector2(w, -l + cut * 1.6), Vector2(w - cut, -l), Vector2(-w + cut, -l), Vector2(-w, -l + cut * 1.6), Vector2(-w, l - cut * 1.6)]
	func face(p: Array, color: Color, glow: float) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for i in range(1, p.size() - 1): all.append([p[0], p[i], p[i + 1]].map(func(v: Vector3) -> Array: return [v, n, color, Vector2(0, glow), Vector2.ZERO]))
	func layer(a: Array, y0: float, b: Array, y1: float, color: Color, glow := 0.0, top := false) -> void:
		for i in 8:
			var j := (i + 1) % 8
			face([Vector3(a[i].x, y0, a[i].y), Vector3(b[i].x, y1, b[i].y), Vector3(b[j].x, y1, b[j].y), Vector3(a[j].x, y0, a[j].y)], color, glow)
		if top: face(range(8).map(func(i: int) -> Vector3: return Vector3(b[7 - i].x, y1, b[7 - i].y)), color, 0.0)
	func box(x: float, y: float, z: float, w: float, h: float, l: float, color: Color, glow := 0.0) -> void:
		var p := [Vector2(x - w, z + l), Vector2(x + w, z + l), Vector2(x + w, z - l), Vector2(x - w, z - l)]
		for i in 4:
			var j := (i + 1) % 4
			face([Vector3(p[i].x, y - h, p[i].y), Vector3(p[i].x, y + h, p[i].y), Vector3(p[j].x, y + h, p[j].y), Vector3(p[j].x, y - h, p[j].y)], color, glow)
		face([Vector3(p[3].x, y + h, p[3].y), Vector3(p[2].x, y + h, p[2].y), Vector3(p[1].x, y + h, p[1].y), Vector3(p[0].x, y + h, p[0].y)], color, glow)
