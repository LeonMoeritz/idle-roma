# Lets the walled river of the town run on behind the ring avenue, at the same level, until the haze hides it: cuts the channel out of
# the ground around the city. The quays and bridges are made by tools/outskirts.py (Quays), the water is scripts/river.gd, as far as
# `ends` in extras.river says. Run after build_models.gd and before tile_models.gd; doing it twice changes nothing.
# tools/ is hidden from Godot, so:
# cp tools/river_bed.gd models/_q.gd && godot --headless --path . --script res://models/_q.gd [city ...] ; rm models/_q.gd*
extends SceneTree

const CITIES := ["rome", "paris", "cairo", "kyoto", "berlin", "hongkong"]
const STEP := 2.0         # length of a piece of quay, as in tools/outskirts.py

var r: Dictionary
var out := {}

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for city: String in CITIES:
		if only.is_empty() or only.has(city): _city(city)
	quit()

func mid(z: float) -> float: return r.x + r.amp * sin((z + r.phase) * r.freq)

func add(v: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2) -> void:
	out.v.append(v); out.n.append(n); out.c.append(c); out.uv.append(uv); out.uv2.append(uv2)

## The part of a flat shape on one side of the line from a to b.
func half_of(shape: PackedVector2Array, a: Vector2, b: Vector2, side: float) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for i in shape.size():
		var p := shape[i]
		var q := shape[(i + 1) % shape.size()]
		var s := (b - a).cross(p - a) * side
		var t := (b - a).cross(q - a) * side
		if s >= 0: kept.append(p)
		if (s > 0 and t < 0) or (s < 0 and t > 0): kept.append(p.lerp(q, s / (s - t)))
	return kept

func fan(shape: PackedVector2Array, y: float, c: Color, uv: Vector2, uv2: Vector2) -> void:
	for i in range(1, shape.size() - 1):
		var turn := (shape[i] - shape[0]).cross(shape[i + 1] - shape[0])
		if absf(turn) < 1e-5: continue
		for p: Vector2 in ([shape[0], shape[i], shape[i + 1]] if turn > 0 else [shape[0], shape[i + 1], shape[i]]): add(Vector3(p.x, y, p.y), Vector3.UP, c, uv, uv2)

func _city(city: String) -> void:
	r = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)).extras.river
	out = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array()}
	var path := "res://models/%s/around_ground.res" % city
	var a: Array = load(path).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var w: float = r.half
	for t in range(0, idx.size(), 3):
		var i := [idx[t], idx[t + 1], idx[t + 2]]
		var p: Array = i.map(func(k): return v[k])
		var c: Color = a[Mesh.ARRAY_COLOR][i[0]]
		var low := minf(p[0].y, minf(p[1].y, p[2].y))
		var flat := maxf(p[0].y, maxf(p[1].y, p[2].y)) - low < 0.01
		var off: Array = p.map(func(q): return absf(q.x - mid(q.z)))
		if flat and low > -0.2 and low < 0.05 and off.min() < w + 15:
			if _cut(p, a[Mesh.ARRAY_COLOR][i[0]], a[Mesh.ARRAY_TEX_UV][i[0]], a[Mesh.ARRAY_TEX_UV2][i[0]] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO, w): continue
		for k in 3: add(p[k], a[Mesh.ARRAY_NORMAL][i[k]], a[Mesh.ARRAY_COLOR][i[k]], a[Mesh.ARRAY_TEX_UV][i[k]], a[Mesh.ARRAY_TEX_UV2][i[k]] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out.v
	arrays[Mesh.ARRAY_NORMAL] = out.n
	arrays[Mesh.ARRAY_COLOR] = out.c
	arrays[Mesh.ARRAY_TEX_UV] = out.uv
	if a[Mesh.ARRAY_TEX_UV2] != null: arrays[Mesh.ARRAY_TEX_UV2] = out.uv2
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.index()
	ResourceSaver.save(st.commit(), path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %d before" % [city, out.v.size() / 3, idx.size() / 3])

## Leaves the river out of a flat triangle. False if it does not touch it.
func _cut(p: Array, c: Color, uv: Vector2, uv2: Vector2, w: float) -> bool:
	var shape := PackedVector2Array(p.map(func(q): return Vector2(q.x, q.z)))
	var z0 := minf(shape[0].y, minf(shape[1].y, shape[2].y))
	var z1 := maxf(shape[0].y, maxf(shape[1].y, shape[2].y))
	var parts := []
	var touched := false
	var z := floorf(z0 / STEP) * STEP
	while z < z1:
		var s := half_of(half_of(shape, Vector2(0, z), Vector2(1, z), 1.0), Vector2(0, z + STEP), Vector2(1, z + STEP), -1.0)
		var left := [Vector2(mid(z) - w, z), Vector2(mid(z + STEP) - w, z + STEP)]
		var right := [Vector2(mid(z) + w, z), Vector2(mid(z + STEP) + w, z + STEP)]
		var water := half_of(half_of(s, left[0], left[1], -1.0), right[0], right[1], 1.0)
		var area := 0.0
		for i in range(1, water.size() - 1): area += absf((water[i] - water[0]).cross(water[i + 1] - water[0]))
		if area > 1e-3:
			touched = true
			parts.append(half_of(s, left[0], left[1], 1.0))
			parts.append(half_of(s, right[0], right[1], -1.0))
		else: parts.append(s)
		z += STEP
	if touched: for s: PackedVector2Array in parts: fan(s, p[0].y, c, uv, uv2)
	return touched
