# The vehicles that only one city has, made out of the ones that all share: Hong Kong's red taxi with the white roof and its bus with two floors.
# Its trams with two floors are built here from nothing.
# Run it after the shared vehicles were built anew (tools/car_parts.gd, tools/details.gd), before weld_models.gd:
# cp tools/fleet.gd models/_f.gd && godot --headless --path . --script res://models/_f.gd ; rm models/_f.gd
# The game takes models/<city>/car_taxi.res instead of models/car_taxi.res if it is there (Traffic.vehicle).
extends SceneTree

const RED := Color("#d3222b")
const WHITE := Color("#f3f4f2")

func _init() -> void:
	_taxi("res://models/car_taxi.res", "res://models/hongkong/car_taxi.res")
	_double("res://models/bus.res", "res://models/hongkong/bus.res")
	_tram("res://models/hongkong/tram.res", Color("#1e7a52"), Color("#f2ead2"), Color("#f2ead2"))
	_tram("res://models/hongkong/tram1.res", Color("#c8322f"), Color("#ffcf4a"), Color("#f6f1e2"))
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

func _double(from: String, to: String) -> void:
	const UP := 1.12
	var all := []
	for t: Array in _open(from):
		if _low(t) > 1.0 and _high(t) < 1.97:      # the windows, once more on the upper floor
			all.append(t)
			var twin := t.duplicate(true)
			for q: Array in twin: q[0].y += UP
			all.append(twin)
		elif _low(t) > 1.9:                        # the roof goes up, and the band of the lower one stays between the floors
			if _high(t) < 2.28: all.append(t.duplicate(true))
			for q: Array in t: q[0].y += UP
			all.append(t)
		else: all.append(t)
	_close(all, to, [])

## A tram as they run through Central since 1904: narrow and tall, both ends drawn in, windows all round on both floors. It looks towards +z and is as long as a bus.
func _tram(to: String, body: Color, band: Color, frame: Color) -> void:
	var all := []
	var plan := func(w: float, l: float, cut: float) -> Array: return [Vector2(-w + cut, l), Vector2(w - cut, l), Vector2(w, l - cut * 1.6), Vector2(w, -l + cut * 1.6), Vector2(w - cut, -l), Vector2(-w + cut, -l), Vector2(-w, -l + cut * 1.6), Vector2(-w, l - cut * 1.6)]
	var face := func(p: Array, color: Color, glow: float) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for i in range(1, p.size() - 1): all.append([p[0], p[i], p[i + 1]].map(func(v: Vector3) -> Array: return [v, n, color, Vector2(0, glow), Vector2.ZERO]))
	var layer := func(a: Array, y0: float, b: Array, y1: float, color: Color, glow := 0.0, top := false) -> void:
		for i in 8:
			var j := (i + 1) % 8
			face.call([Vector3(a[i].x, y0, a[i].y), Vector3(b[i].x, y1, b[i].y), Vector3(b[j].x, y1, b[j].y), Vector3(a[j].x, y0, a[j].y)], color, glow)
		if top: face.call(range(8).map(func(i: int) -> Vector3: return Vector3(b[7 - i].x, y1, b[7 - i].y)), color, 0.0)
	var box := func(x: float, y: float, z: float, w: float, h: float, l: float, color: Color, glow := 0.0) -> void:
		var p := [Vector2(x - w, z + l), Vector2(x + w, z + l), Vector2(x + w, z - l), Vector2(x - w, z - l)]
		for i in 4:
			var j := (i + 1) % 4
			face.call([Vector3(p[i].x, y - h, p[i].y), Vector3(p[i].x, y + h, p[i].y), Vector3(p[j].x, y + h, p[j].y), Vector3(p[j].x, y - h, p[j].y)], color, glow)
		face.call([Vector3(p[3].x, y + h, p[3].y), Vector3(p[2].x, y + h, p[2].y), Vector3(p[1].x, y + h, p[1].y), Vector3(p[0].x, y + h, p[0].y)], color, glow)
	var o: Array = plan.call(0.74, 2.3, 0.26)
	var inn: Array = plan.call(0.7, 2.25, 0.25)
	var glass := Color("#bdb596")      # lit from within at night
	layer.call(plan.call(0.6, 2.0, 0.2), 0.08, plan.call(0.6, 2.0, 0.2), 0.36, Color("#2f333b"))
	layer.call(o, 0.34, o, 1.12, body)
	layer.call(plan.call(0.75, 2.31, 0.26), 0.98, plan.call(0.75, 2.31, 0.26), 1.08, band)
	layer.call(inn, 1.12, inn, 1.86, glass, -1.55)
	layer.call(o, 1.86, o, 2.32, body)
	layer.call(plan.call(0.75, 2.31, 0.26), 1.96, plan.call(0.75, 2.31, 0.26), 2.2, band)
	layer.call(inn, 2.32, inn, 2.98, glass, -1.7)
	layer.call(o, 2.98, o, 3.12, body)
	layer.call(plan.call(0.78, 2.34, 0.27), 3.12, plan.call(0.5, 2.0, 0.2), 3.34, frame, 0.0, true)
	for f: Array in [[1.49, 0.37], [2.65, 0.33]]:      # posts between the windows
		for i in 6:
			for e: float in [-1.0, 1.0]: box.call(e * 0.71, f[0], -1.75 + i * 0.7, 0.035, f[1], 0.05, frame)
		for e: float in [-1.0, 1.0]: for z: float in [-2.26, 2.26]: box.call(e * 0.46, f[0], z, 0.05, f[1], 0.04, frame)
	for z: float in [-1.15, 1.15]: box.call(0.0, 3.42, z, 0.2, 0.1, 0.34, Color("#9aa3ad"))
	box.call(0.0, 3.62, 0.0, 0.03, 0.3, 0.03, Color("#4a5364"))
	box.call(0.0, 3.92, 0.0, 0.5, 0.025, 0.05, Color("#4a5364"))
	box.call(0.0, 2.08, 2.32, 0.34, 0.12, 0.02, Color("#ffe9a8"), -2.0)         # where it goes
	for e: float in [-1.0, 1.0]:
		box.call(e * 0.3, 0.66, 2.31, 0.09, 0.08, 0.03, Color("#fff4cf"), -2.8)
		box.call(e * 0.3, 0.66, -2.31, 0.07, 0.07, 0.03, Color("#ff3b30"), -1.8)
		box.call(e * 0.745, 1.0, -1.72, 0.015, 0.62, 0.3, Color("#3c4a55"), -0.4)      # doors
	_close(all, to, [])
