# Puts a new park (tools/park.js) into the still models of Rome in the place of the old one, whichever that is. Then run tools/tile_models.gd.
# tools/ is hidden from Godot, so:
# cp tools/park_swap.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd ; rm models/_p.gd*
extends SceneTree

const MIDDLE := Vector2(66, -9)          # `park` in romePlan()
const ALL := Vector2(15.5, 13.5)         # nothing of it reaches further ...
const POND := Vector2(6.0, 4.0)          # ... and here is nothing else
const LAWN := Color("#93c84d")           # the flat lawn under the first park, part of the ground

func _init() -> void:
	var raw := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/raw/rome/park.bin")).to_float32_array()
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/rome.json")).statics:
		var path := "res://models/rome/%s.res" % q.name
		if not ResourceLoader.exists(path): continue
		var m: ArrayMesh = load(path)
		if m.get_surface_count() == 0: continue
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var n := idx.size() / 3
		if q.cast:       # what stands there was added in one go: the row of triangles around those of the pond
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
	var at: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rome.json")).park.patch      # the light of its lamps
	var img := Image.create_from_data(int(at[2]), int(at[3]), false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/raw/rome/lamps_park.f32")))
	img.convert(Image.FORMAT_RGBH)
	ResourceSaver.save(img, "res://models/rome/lamps_park.res", ResourceSaver.FLAG_COMPRESS)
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
