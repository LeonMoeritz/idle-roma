# Puts a new park (tools/park.js) into the still models of Rome or Paris in the place of the old one, whichever that is. Then run tools/tile_models.gd.
# The gardens tools/pockets.py has laid out around the old park are cut along the edge of the new lawn.
# tools/ is hidden from Godot, so:
# cp tools/park_swap.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd -- rome ; rm models/_p.gd*
extends SceneTree

const MIDDLES := {"rome": Vector2(84, -55), "paris": Vector2(-61.3, 14)}         # `park` in romePlan() and parisPlan()
const ALL := Vector2(15.5, 13.5)         # nothing of it reaches further ...
const POND := Vector2(6.0, 4.0)          # ... and here is nothing else
const LAWN := Color("#93c84d")           # the flat lawn under the first park, part of the ground

var MIDDLE: Vector2

func _init() -> void:
	var city: String = (OS.get_cmdline_user_args() + PackedStringArray(["rome"]))[0]
	MIDDLE = MIDDLES[city]
	var raw := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/raw/%s/park.bin" % city)).to_float32_array()
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)).statics:
		var path := "res://models/%s/%s.res" % [city, q.name]
		if not ResourceLoader.exists(path): continue
		var m: ArrayMesh = load(path)
		if m.get_surface_count() == 0: continue
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var n := idx.size() / 3
		if q.name == "pockets":
			var rim := PackedVector2Array(JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://tools/raw/%s/park_rim.json" % city))).map(func(p): return Vector2(p[0], p[1])))
			_make_room(a, idx, rim, path)
		elif q.cast:     # what stands there was added in one go: the row of triangles around those of the pond
			var first := -1
			var last := -1
			for t in n: if _in(v, idx, t, POND):
				if first < 0: first = t
				last = t
			if first < 0: continue
			while first > 0 and _in(v, idx, first - 1, ALL): first -= 1
			while last < n - 1 and _in(v, idx, last + 1, ALL): last += 1
			_save(a, idx.slice(0, first * 3), raw, idx.slice(last * 3 + 3), path)
			print("%s: %d triangles of the park out, %d in" % [q.name, last - first + 1, int(raw[0]) / 3])
		else:
			var keep := PackedInt32Array()
			for t in n:
				var c: Color = a[Mesh.ARRAY_COLOR][idx[t * 3]]
				if not (_in(v, idx, t, ALL) and absf(v[idx[t * 3]].y - 0.023) < 0.003 and absf(c.r - LAWN.r) + absf(c.g - LAWN.g) + absf(c.b - LAWN.b) < 0.03): keep.append_array(idx.slice(t * 3, t * 3 + 3))
			if keep.size() < idx.size():
				_save(a, keep, PackedFloat32Array([0]), PackedInt32Array(), path)
				print("%s: %d triangles of the old lawn out" % [q.name, n - keep.size() / 3])
	var at: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)).park.patch      # the light of its lamps
	var img := Image.create_from_data(int(at[2]), int(at[3]), false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/raw/%s/lamps_park.f32" % city)))
	img.convert(Image.FORMAT_RGBH)
	ResourceSaver.save(img, "res://models/%s/lamps_park.res" % city, ResourceSaver.FLAG_COMPRESS)
	quit()

func _in(v: PackedVector3Array, idx: PackedInt32Array, t: int, r: Vector2) -> bool:
	var p := (v[idx[t * 3]] + v[idx[t * 3 + 1]] + v[idx[t * 3 + 2]]) / 3.0
	return ((Vector2(p.x, p.z) - MIDDLE) / r).length() < 1.0

func _save(a: Array, before: PackedInt32Array, raw: PackedFloat32Array, after: PackedInt32Array, path: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var old := func(list: PackedInt32Array) -> void:
		for i in list:
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.set_color(a[Mesh.ARRAY_COLOR][i])
			st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
			st.set_uv2(a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO)
			st.add_vertex(a[Mesh.ARRAY_VERTEX][i])
	old.call(before)
	for t in int(raw[0]) / 3:
		var p := []
		for k in 3: p.append(raw.slice(1 + t * 27 + k * 9, 10 + t * 27 + k * 9))
		var at := p.map(func(q): return Vector3(q[0], q[1], q[2]))
		var turned: Vector3 = (at[1] - at[0]).cross(at[2] - at[0])
		if turned.length() < 1e-7: continue
		for k in [0, 2, 1]:      # Godot's front faces run clockwise
			st.set_normal(turned.normalized())
			st.set_color(Color(p[k][3], p[k][4], p[k][5]))
			st.set_uv(Vector2(p[k][6], p[k][7]))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(at[k])
	old.call(after)
	st.index()
	ResourceSaver.save(st.commit(), path, ResourceSaver.FLAG_COMPRESS)

## What lies flat is cut along the rim; what stands there goes as a whole if its middle is inside.
func _make_room(a: Array, idx: PackedInt32Array, rim: PackedVector2Array, path: String) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := idx.size() / 3
	var near: Array[int] = []
	for t in n: if _in(v, idx, t, ALL * 1.3): near.append(t)
	var root := {}         # corners that touch belong to one thing
	var find := func(k: Vector3i) -> Vector3i:
		while root[k] != k: k = root[k]
		return k
	var at := func(i: int) -> Vector3i: return Vector3i((v[i] * 500).round())
	for t in near:
		for k in 3:
			var c: Vector3i = at.call(idx[t * 3 + k])
			if not root.has(c): root[c] = c
		for k in 2:
			var p: Vector3i = find.call(at.call(idx[t * 3 + k]))
			var q: Vector3i = find.call(at.call(idx[t * 3 + k + 1]))
			root[p] = q
	var box := {}
	for t in near:
		var r: Vector3i = find.call(at.call(idx[t * 3]))
		for k in 3: box[r] = box[r].expand(v[idx[t * 3 + k]]) if box.has(r) else AABB(v[idx[t * 3 + k]], Vector3.ZERO)
	var gone := {}
	var cut := PackedFloat32Array([0])
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for t in near:
		var b: AABB = box[find.call(at.call(idx[t * 3]))]
		var tri: Array[Vector3] = [v[idx[t * 3]], v[idx[t * 3 + 1]], v[idx[t * 3 + 2]]]
		var flat := PackedVector2Array(tri.map(func(p): return Vector2(p.x, p.z)))
		if b.end.y > 0.45 or b.size.x + b.size.z < 1.6:
			var mid := b.get_center()
			if Geometry2D.is_point_in_polygon(Vector2(mid.x, mid.z), rim): gone[t] = true
			continue
		var plane := Plane(tri[0], tri[1], tri[2])
		if absf(plane.normal.y) < 0.05:      # the side of a kerb
			if tri.all(func(p): return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), rim)): gone[t] = true
			continue
		if Geometry2D.intersect_polygons(flat, rim).is_empty(): continue
		gone[t] = true
		for part in Geometry2D.clip_polygons(flat, rim):
			var list := Geometry2D.triangulate_polygon(part)
			for k in range(0, list.size(), 3):
				var p := [part[list[k]], part[list[k + 1]], part[list[k + 2]]].map(func(w): return plane.intersects_ray(Vector3(w.x, 50, w.y), Vector3.DOWN))
				if p.has(null): continue
				if (p[1] - p[0]).cross(p[2] - p[0]).y < 0: p = [p[0], p[2], p[1]]      # looks up
				for w: Vector3 in p:
					cut.append_array([w.x, w.y, w.z, c[idx[t * 3]].r, c[idx[t * 3]].g, c[idx[t * 3]].b, uv[idx[t * 3]].x, uv[idx[t * 3]].y, 0])
					cut[0] += 1
	if gone.is_empty(): return
	var keep := PackedInt32Array()
	for t in n: if not gone.has(t): keep.append_array(idx.slice(t * 3, t * 3 + 3))
	_save(a, keep, cut, PackedInt32Array(), path)
	print("pockets: %d triangles made room, %d along the edge are new" % [gone.size(), int(cut[0]) / 3])
