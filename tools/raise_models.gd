# Lays the city onto its mountain (tools/relief.py): "out" writes the meshes of the flat city into a folder, "in" makes meshes of what relief.py made of them.
# cp tools/raise_models.gd models/_u.gd && godot --headless --path . --script res://models/_u.gd -- out <city> <folder> ; rm models/_u.gd
# The squares of the city are cut from models/<city>/up_*.res afterwards (tools/tile_models.gd), which are thrown away then.
extends SceneTree

const MORE := ["cafes", "gelato", "lights", "bus_stops"]     # what a script shows or hides: it keeps its name

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % a[1]))
	for name: String in data.statics.map(func(q): return q.name) + ["around_ground"] + MORE:
		var path := "res://models/%s/%s.res" % [a[1], name]
		if not ResourceLoader.exists(path): continue
		if a[0] == "out":
			var m: Mesh = load(path)
			var keep := "res://tools/raw/%s/flat_%s.res" % [a[1], name]      # as it was, for when this runs again without the steps before it
			if m.has_meta("raised"): m = ResourceLoader.load(keep)
			elif name in MORE: ResourceSaver.save(m, keep, ResourceSaver.FLAG_COMPRESS)
			_out(m, "%s/%s.bin" % [a[2], name])
		else: _in("%s/%s" % [a[2], name], path if name in MORE else "res://models/%s/up_%s.res" % [a[1], name])
	quit()

func _out(m: Mesh, to: String) -> void:
	var f := PackedFloat32Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for i in ix:
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][i] if a[Mesh.ARRAY_NORMAL] != null else Vector3.UP
			var c: Color = a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE
			var u: Vector2 = a[Mesh.ARRAY_TEX_UV][i] if a[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO
			var w: Vector2 = a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO
			f.append_array([v[i].x, v[i].y, v[i].z, n.x, n.y, n.z, c.r, c.g, c.b, c.a, u.x, u.y, w.x, w.y])
	FileAccess.open(to, FileAccess.WRITE).store_buffer(f.to_byte_array())

func _in(from: String, to: String) -> void:
	var f := FileAccess.get_file_as_bytes(from + ".up").to_float32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	for i in range(0, f.size(), 14):
		v.append(Vector3(f[i], f[i + 1], f[i + 2]))
		n.append(Vector3(f[i + 3], f[i + 4], f[i + 5]))
		c.append(Color(f[i + 6], f[i + 7], f[i + 8], f[i + 9]))
		u.append(Vector2(f[i + 10], f[i + 11]))
		w.append(Vector2(f[i + 12], f[i + 13]))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = w
	a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(from + ".ix").to_int32_array()
	var m := ArrayMesh.new()
	if v.size(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.set_meta("raised", true)
	ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS)
