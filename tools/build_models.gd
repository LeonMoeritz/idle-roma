# Turns the exported raw files into Godot meshes and light maps.
# tools/ is hidden from Godot, so copy this file to models/_b.gd first, then:
# godot --headless --path . --script res://models/_b.gd [city ...]
extends SceneTree

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var only := OS.get_cmdline_user_args()
	var raw := ProjectSettings.globalize_path("res://tools/raw/")
	# what the world menu and the money of the other cities need, without loading whole cities
	var summary := {}
	for city: String in world.cities:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var c: Dictionary = d.city.duplicate()
		c.erase("goals")
		c.order = d.sites.keys()
		c.sites = {}
		for id in d.sites:
			c.sites[id] = {}
			for k in ["name", "the", "income", "time", "unlock", "hours"]:
				if d.sites[id].has(k): c.sites[id][k] = d.sites[id][k]
		summary[city] = c
	FileAccess.open("res://data/cities.json", FileAccess.WRITE).store_string(JSON.stringify(summary))
	if only.has("summary"):
		quit()
		return
	if only.is_empty() or only.has("shared"):
		for f in DirAccess.get_files_at(raw):
			if f.ends_with(".bin"): _model(raw + f, "res://models/" + f.get_basename() + ".res")
	for city: String in world.cities:
		if not only.is_empty() and not only.has(city): continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var from := raw + city + "/"
		var to := "res://models/%s/" % city
		edge = FileAccess.get_file_as_bytes(from + "edge.f32").to_float32_array()   # made by tools/outskirts.py
		hills = FileAccess.get_file_as_bytes(from + "hills.f32").to_float32_array()
		band = {"rome": 44.0}.get(city, 38.0)
		var style: Dictionary = {"rome": "#ecd3a4", "paris": "#e6dac3", "cairo": "#f0d7a6", "kyoto": "#e6e3d8"}
		paved = Color(style[city])
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
		ResourceSaver.save(Image.create_from_data(201, 201, false, Image.FORMAT_RF, hills.to_byte_array()), to + "hills.res")
		for f in DirAccess.get_files_at(from):
			if f.ends_with(".bin"): _model(from + f, to + f.get_basename() + ".res", f.begins_with("static"), f.begins_with("static") or f == "around_ground.bin")
		_lamps(from + "lamps.f32", to + "lamps.res", int(data.lamps.w), int(data.lamps.h))
		_lamps(from + "lamps_cafes.f32", to + "lamps_cafes.res", int(data.cafes.patch[2]), int(data.cafes.patch[3]))
		for id in data.sites:
			for s in range(1, data.sites[id].stages.size()):
				var p: Array = data.sites[id].stages[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [id, s], to + "lamps_%s_%d.res" % [id, s], int(p[2]), int(p[3]))
		for q in data.get("transit", []):
			for s in q.looks.size():
				var p: Array = q.looks[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [q.id, s], to + "lamps_%s_%d.res" % [q.id, s], int(p[2]), int(p[3]))
		print(city, " built")
	print("models built")
	quit()

var hills: PackedFloat32Array   # the height of the ground every 4 metres
var band: float                 # the open country is paved this far inside the border
var paved: Color

## Distance to the border of the centre in metres, > 0 outside.
var edge: PackedFloat32Array
func _out(x: float, z: float) -> float:
	var u := clampf((x + 400) / 800 * 512 - 0.25, 0, 510.99); var v := clampf((z + 400) / 800 * 512 - 0.25, 0, 510.99)
	var i := int(u); var j := int(v); u -= i; v -= j
	return lerpf(lerpf(edge[j * 512 + i], edge[j * 512 + i + 1], u), lerpf(edge[j * 512 + 512 + i], edge[j * 512 + 513 + i], u), v)

## cut: only what lies inside the border; the ground is cut along it, anything standing on it goes or stays as a whole.
func _model(from: String, to: String, cut := false, slopes := false) -> void:
	var v := FileAccess.get_file_as_bytes(from).to_float32_array()
	var what := FileAccess.get_file_as_bytes(from.get_basename() + ".what") if cut else PackedByteArray()   # made by tools/outskirts.py
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := not cut
	var before := 0
	var after := 0
	if cut:   # farms and fields: nothing of them reaches into the centre
		for i in range(1, v.size(), 9):
			if _out(v[i], v[i + 2]) < -11.5: any = true; break
	var land := false      # the mesh with the open country in it: the only one that reaches this far
	if cut:
		for i in range(1, v.size(), 9): land = land or absf(v[i]) > 250
	if any:
		for t in int(v[0]) / 3:
			if cut and what[t] == 0: continue
			var o := 1 + t * 27
			var a := Vector3(v[o], v[o + 1], v[o + 2])
			var n := (Vector3(v[o + 9], v[o + 10], v[o + 11]) - a).cross(Vector3(v[o + 18], v[o + 19], v[o + 20]) - a).normalized()
			var tri: Array[PackedFloat32Array] = []
			for k in 3:
				tri.append(v.slice(o + k * 9, o + k * 9 + 9))
				if land and tri[k][1] > 0.13:   # hills run out before the ring avenue
					tri[k][1] = lerpf(tri[k][1], 0.0, smoothstep(-band - 6, -band + 6, _out(tri[k][0], tri[k][2])))
			if land:
				var u := func(q: PackedFloat32Array) -> Vector3: return Vector3(q[0], q[1], q[2])
				n = (u.call(tri[1]) - u.call(tri[0])).cross(u.call(tri[2]) - u.call(tri[0])).normalized()
			var parts := [tri]
			if cut: parts = _cut(tri)
			if cut and what[t] == 2: parts = _pave(parts)
			if slopes: parts = _facet(parts)
			before += 1
			for part in parts:
				after += part.size() - 2
				for i in range(1, part.size() - 1):
					for q: PackedFloat32Array in [part[0], part[i + 1], part[i]]:   # Godot's front faces run clockwise
						st.set_normal(n)
						st.set_color(Color(q[3], q[4], q[5]))
						st.set_uv(Vector2(q[6], q[7]))
						st.set_uv2(Vector2(q[8], 0))
						st.add_vertex(Vector3(q[0], q[1], q[2]))
	if slopes: print(from.get_file(), " ", from.get_base_dir().get_file(), " triangles ", before, " -> ", after)
	st.index()
	var done := st.commit()
	if done.get_surface_count() == 0: done = ArrayMesh.new()   # all of it lay past the border
	ResourceSaver.save(done, to, ResourceSaver.FLAG_COMPRESS)

## Open country near the border becomes part of the town: paved.
func _pave(parts: Array) -> Array:
	var all := []
	for p in parts:
		var d: Array = p.map(func(q): return _out(q[0], q[2]) + band)
		for side in _split(p, d):
			if side.is_empty(): continue
			var mid := 0.0
			for q in side: mid += _out(q[0], q[2])
			if mid / side.size() > -band and not (band > 40 and (Vector2(side[0][0] - 65.6, side[0][2] + 9.6).length() < 25 or side[0][0] < -52 and side[0][2] > 72)):   # not the park and the airport of Rome
				for q in side: q[3] = paved.r; q[4] = paved.g; q[5] = paved.b
			all.append(side)
	return all

## Cuts what lies on the ground along the grid of the hills, so that every piece stays flat on them.
func _facet(parts: Array) -> Array:
	var all := []
	for p in parts:
		var low := INF
		var a := Vector2(INF, INF)
		var b := -a
		for q in p:
			low = minf(low, q[1])
			a = a.min(Vector2(q[0], q[2]))
			b = b.max(Vector2(q[0], q[2]))
		var lies: float = absf((Vector3(p[1][0], p[1][1], p[1][2]) - Vector3(p[0][0], p[0][1], p[0][2])).cross(Vector3(p[2][0], p[2][1], p[2][2]) - Vector3(p[0][0], p[0][1], p[0][2])).normalized().y)
		if (low > 0.6 or lies < 0.5) and maxf(b.x - a.x, b.y - a.y) < 3 or _level(a, b): all.append(p); continue
		# first along the large faces, then along the small ones, and only where there is still a fold in the ground
		var now := [p]
		for step: float in [16.0, 4.0]:
			for dir: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var next := []
				for r in now:
					if _flat(r): next.append(r); continue
					var lo := INF
					var hi := -INF
					for q in r:
						var s: float = dir.x * q[0] + dir.y * q[2]
						lo = minf(lo, s)
						hi = maxf(hi, s)
					var rest: Array = r
					for k in range(floori((lo + 0.002) / step) + 1, ceili((hi - 0.002) / step)):
						if rest.is_empty() or _flat(rest): break
						var two := _split(rest, rest.map(func(q): return dir.x * q[0] + dir.y * q[2] - k * step))
						if two.size() < 2: continue
						if two[0].size() > 2: next.append(two[0])
						rest = two[1]
					if rest.size() > 2: next.append(rest)
				now = next
		all.append_array(now)
	return all

## Is the ground there without any fold?
func _level(a: Vector2, b: Vector2) -> bool:
	var i0 := clampi(floori((a.x + 400) / 4), 0, 199); var i1 := clampi(floori((b.x + 400) / 4) + 1, 1, 200)
	var j0 := clampi(floori((a.y + 400) / 4), 0, 199); var j1 := clampi(floori((b.y + 400) / 4) + 1, 1, 200)
	var h := hills[j0 * 201 + i0]
	var u := hills[j0 * 201 + i0 + 1] - h
	var v := hills[j0 * 201 + 201 + i0] - h
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if absf(hills[j * 201 + i] - h - u * (i - i0) - v * (j - j0)) > 0.015: return false
	return true

## Does the ground under this piece have no fold? Only the faces it really touches count.
func _flat(p: Array) -> bool:
	var a := Vector2(INF, INF)
	var b := -a
	for q in p:
		a = a.min(Vector2(q[0], q[2]))
		b = b.max(Vector2(q[0], q[2]))
	a += Vector2(0.002, 0.002)
	b -= Vector2(0.002, 0.002)
	if _level(a, b): return true
	if b.x - a.x > 16 or b.y - a.y > 16: return false
	# all of it in the same half of the same square, large or small?
	for s: float in [16.0, 4.0]:
		var c: Vector2 = (a / s).floor()
		if (b / s).floor() != c: continue
		var lo := INF
		var hi := -INF
		for q in p:
			var t: float = (q[0] + q[2]) / s - c.x - c.y
			lo = minf(lo, t)
			hi = maxf(hi, t)
		if lo < 0.999 and hi > 1.001: continue
		if s == 4.0: return true
		# a large half: is it really one face?
		var i := int(c.x) * 4 + 100
		var j := int(c.y) * 4 + 100
		if i < 0 or j < 0 or i > 196 or j > 196: return true
		var first := hi <= 1.001
		var o := hills[j * 201 + i] if first else hills[(j + 4) * 201 + i + 4]
		var u := (hills[j * 201 + i + 4] if first else hills[(j + 4) * 201 + i]) - o
		var v := (hills[(j + 4) * 201 + i] if first else hills[j * 201 + i + 4]) - o
		var ok := true
		for y in 5:
			for x in 5 - y:
				var n := hills[(j + y) * 201 + i + x] if first else hills[(j + 4 - y) * 201 + i + 4 - x]
				if absf(n - o - u * x / 4.0 - v * y / 4.0) > 0.012: ok = false
		if ok: return true
	return false

## Both halves of a flat piece; d = on which side its corners are.
func _split(p: Array, d: Array) -> Array:
	if d.min() >= -0.0005: return [p]
	if d.max() <= 0.0005: return [p]
	var one: Array[PackedFloat32Array] = []
	var two: Array[PackedFloat32Array] = []
	for i in p.size():
		var j := (i + 1) % p.size()
		if d[i] <= 0: one.append(p[i].duplicate())
		if d[i] >= 0: two.append(p[i].duplicate())
		if (d[i] < 0 and d[j] > 0) or (d[i] > 0 and d[j] < 0):
			var k: float = d[i] / (d[i] - d[j])
			var q: PackedFloat32Array = p[i].duplicate()
			for c in 3: q[c] = lerpf(p[i][c], p[j][c], k)
			one.append(q)
			two.append(q.duplicate())
	return [one, two]

## What is left of a triangle inside the border. Large ones close to it are split first, so they follow the curve.
func _cut(tri: Array[PackedFloat32Array]) -> Array:
	var d := tri.map(func(q): return _out(q[0], q[2]))
	var most: float = d.max()
	var size := 0.0
	for i in 3: size = maxf(size, Vector2(tri[i][0], tri[i][2]).distance_to(Vector2(tri[(i + 1) % 3][0], tri[(i + 1) % 3][2])))
	if most < 0 and most < -size * 0.6: return [tri]
	if minf(tri[0][1], minf(tri[1][1], tri[2][1])) >= 0.6: return [] if d.min() >= 0 else [tri]
	if d.min() > size * 1.5: return []
	if size > 2.5:
		var m: Array[PackedFloat32Array] = []
		for i in 3:
			var p := tri[i].duplicate()
			for c in 3: p[c] = (tri[i][c] + tri[(i + 1) % 3][c]) / 2
			m.append(p)
		var all := []
		for q in [[tri[0], m[0], m[2]], [m[0], tri[1], m[1]], [m[2], m[1], tri[2]], [m[0], m[1], m[2]]]:
			var t: Array[PackedFloat32Array] = []
			t.assign(q)
			all.append_array(_cut(t))
		return all
	if d.min() >= 0: return []
	return [_clip(tri, d)] if most > 0 else [tri]

func _clip(tri: Array[PackedFloat32Array], d: Array) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i in 3:
		var j := (i + 1) % 3
		if d[i] < 0: out.append(tri[i])
		if (d[i] < 0) != (d[j] < 0):
			var p := tri[i].duplicate()
			var k: float = d[i] / (d[i] - d[j])
			for c in 3: p[c] = lerpf(tri[i][c], tri[j][c], k)
			out.append(p)
	return out

func _lamps(from: String, to: String, w: int, h: int) -> void:
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes(from))
	img.convert(Image.FORMAT_RGBH)
	ResourceSaver.save(img, to, ResourceSaver.FLAG_COMPRESS)
