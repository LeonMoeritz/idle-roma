extends SceneTree
## Makes the coarser people, cars and trees that are drawn when the camera is far away (scripts/far.gd): the same corners, fewer triangles.
## godot --headless --path . -s tools/far_models.gd [-- <city>]      after a change of models/person.res, models/car_*.res, or the trees of a city (make_city.sh does it)

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty(): _folder("res://models/")
	for city in only if only else DirAccess.get_directories_at("res://models"): _folder("res://models/%s/" % city)
	quit()

func _folder(at: String) -> void:
	for f in DirAccess.get_files_at(at):
		if not f.ends_with(".res") or f.ends_with("_far.res") or f.ends_with("_dot.res"): continue
		var tree := f == "alley.res" or f.begins_with("tree")
		if f != "person.res" and not f.begins_with("car_") and not tree: continue
		var m: ArrayMesh = load(at + f)
		var im := ImporterMesh.new()
		for i in m.get_surface_count(): im.add_surface(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(i), [], {}, null, "", m.surface_get_format(i))
		im.generate_lods(60, 60, [])
		for want: Array in [["_far", 0.48], ["_dot", 0.18]]:
			var out := ArrayMesh.new()
			var n := 0
			for i in m.get_surface_count():
				var a := m.surface_get_arrays(i)
				var all: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[0].size())
				var best: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(all))
				for l in im.get_surface_lod_count(i):
					var q := im.get_surface_lod_indices(i, l)
					if absf(q.size() - all * want[1]) < absf(best.size() - all * want[1]): best = q
				if tree: _facets(out, a, best, m.surface_get_format(i))
				else: _put(out, a, best, m.surface_get_format(i))
				n += best.size() / 3
			ResourceSaver.save(out, at + f.get_basename() + want[0] + ".res", ResourceSaver.FLAG_COMPRESS)
			print(at.get_file(), f, want[0], " ", n)

## Every triangle flat, with corners of its own, as in the finest one: a crown of facets stays one.
func _facets(out: ArrayMesh, a: Array, index: PackedInt32Array, format: int) -> void:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var n: int = a[0].size()
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX: continue
		var each: int = a[k].size() / n
		var to = a[k].duplicate()
		to.resize(index.size() * each)
		for i in index.size():
			var from := index[i - i % 3] if k == Mesh.ARRAY_COLOR else index[i]
			for j in each: to[i * each + j] = a[k][from * each + j]
		b[k] = to
	for i in range(0, index.size(), 3):
		var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
		var up := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		if up.dot(b[Mesh.ARRAY_NORMAL][i] + b[Mesh.ARRAY_NORMAL][i + 1] + b[Mesh.ARRAY_NORMAL][i + 2]) < 0.0: up = -up
		for j in 3: b[Mesh.ARRAY_NORMAL][i + j] = up
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, format & ~Mesh.ARRAY_FORMAT_INDEX)

## Only the corners that are still in use.
func _put(out: ArrayMesh, a: Array, index: PackedInt32Array, format: int) -> void:
	var at := {}
	var keep := []
	var fresh := PackedInt32Array()
	for i in index:
		if not at.has(i):
			at[i] = keep.size()
			keep.append(i)
		fresh.append(at[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var n: int = a[0].size()
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX: continue
		var each: int = a[k].size() / n
		var to = a[k].duplicate()
		to.resize(keep.size() * each)
		for i in keep.size(): for j in each: to[i * each + j] = a[k][keep[i] * each + j]
		b[k] = to
	b[Mesh.ARRAY_INDEX] = fresh
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, format & ~Mesh.ARRAY_FORMAT_INDEX)
