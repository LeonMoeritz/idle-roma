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
		var tree := f == "alley.res" or f.begins_with("tree") and f.substr(4, 1).is_valid_int()
		if f != "person.res" and not f.begins_with("car_") and not tree: continue
		var m: ArrayMesh = load(at + f)
		if tree:
			if FileAccess.file_exists(at + f.get_basename() + "_far.res"): DirAccess.remove_absolute(at + f.get_basename() + "_far.res")
			_tree(m, at, f)
			continue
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
				_put(out, a, best, m.surface_get_format(i))
				n += best.size() / 3
			ResourceSaver.save(out, at + f.get_basename() + want[0] + ".res", ResourceSaver.FLAG_COMPRESS)
			print(at.get_file(), f, want[0], " ", n)

## Leaving out corners makes a crown shrink. So each round part of a tree becomes a ball of twenty faces whose corners are the outermost ones
## of that part: the outline stays. Small and thin parts stay as they are.
func _tree(m: ArrayMesh, at: String, f: String) -> void:
	var out := ArrayMesh.new()
	var n := 0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var best := PackedInt32Array()
		for part: PackedInt32Array in _parts(v, index): best.append_array(_ball(v, part) if part.size() > 3 * FEW else part)
		_facets(out, a, best, m.surface_get_format(i))
		n += best.size() / 3
	ResourceSaver.save(out, at + f.get_basename() + "_dot.res", ResourceSaver.FLAG_COMPRESS)
	print(at.get_file(), f, "_dot ", n, " ", m.get_aabb().size.snappedf(0.1), " -> ", out.get_aabb().size.snappedf(0.1))

const FEW := 26

## The triangles that hang together, by the places of their corners
func _parts(v: PackedVector3Array, index: PackedInt32Array) -> Array:
	var id := {}
	var up: Array[int] = []
	var of := PackedInt32Array()
	for k in index:
		var key := Vector3i((v[k] * 1000.0).round())
		if not id.has(key):
			id[key] = up.size()
			up.append(up.size())
		of.append(id[key])
	var top := func(x: int) -> int:
		while up[x] != x: x = up[x]
		return x
	for i in range(0, of.size(), 3): for j in [1, 2]: up[top.call(of[i + j])] = top.call(of[i])
	var parts := {}
	for i in range(0, of.size(), 3): parts.get_or_add(top.call(of[i]), []).append_array([index[i], index[i + 1], index[i + 2]])
	return parts.values().map(func(q): return PackedInt32Array(q))

func _ball(v: PackedVector3Array, part: PackedInt32Array) -> PackedInt32Array:
	var box := AABB(v[part[0]], Vector3.ZERO)
	for k in part: box = box.expand(v[k])
	var mid := box.get_center()
	var size := box.size.max(Vector3.ONE * 0.01)
	var g := (1.0 + sqrt(5.0)) / 2.0
	var ways: Array[Vector3] = []
	for s: float in [-1.0, 1.0]: for q: float in [-g, g]: ways.append_array([Vector3(0, s, q), Vector3(s, q, 0), Vector3(q, 0, s)])
	var far: Array[int] = []
	for w in ways:
		var pick := part[0]
		for k in part: if ((v[k] - mid) / size).dot(w) > ((v[pick] - mid) / size).dot(w): pick = k
		far.append(pick)
	var out := PackedInt32Array()
	for i in 12: for j in range(i + 1, 12): for k in range(j + 1, 12):
		if maxf(ways[i].distance_to(ways[j]), maxf(ways[j].distance_to(ways[k]), ways[i].distance_to(ways[k]))) > 2.01: continue
		var a := v[far[i]]
		var face := (v[far[k]] - a).cross(v[far[j]] - a)
		if face.length() < 1e-5: continue
		out.append_array([far[i], far[j], far[k]] if (ways[k] - ways[i]).cross(ways[j] - ways[i]).dot(ways[i]) > 0.0 else [far[i], far[k], far[j]])
	return out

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
