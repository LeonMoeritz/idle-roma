# The vehicles that only one city has, made out of the ones that all share: Hong Kong's red taxi with the white roof and its bus with two floors.
# Run it after the shared vehicles were built anew (tools/car_parts.gd, tools/details.gd), before weld_models.gd:
# cp tools/fleet.gd models/_f.gd && godot --headless --path . --script res://models/_f.gd ; rm models/_f.gd
# The game takes models/<city>/car_taxi.res instead of models/car_taxi.res if it is there (Traffic.vehicle).
extends SceneTree

const RED := Color("#d3222b")
const WHITE := Color("#f3f4f2")

func _init() -> void:
	_taxi("res://models/car_taxi.res", "res://models/hongkong/car_taxi.res")
	_double("res://models/bus.res", "res://models/hongkong/bus.res")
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
