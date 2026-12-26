# Takes the houses off the plot of the hotel (data/<city>_hotel.json, tools/hotels.py), of the town hall and of the house of the
# specialist (data/halls.json, tools/halls.py): out of models/<city>/plots.res, and the very same
# triangles out of the tiles in town.scn, so whatever has been corrected in those by hand stays. Doing it twice changes nothing.
# tools/ is hidden from Godot, so: cp tools/hotels.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd -- [city ...] ; rm models/_p.gd*
extends SceneTree

const HALF := Vector2(5.0, 4.0)      # half the plot, with its eaves, as in tools/clear_plot.gd

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var only := OS.get_cmdline_user_args()
	var halls: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/halls.json"))
	for city: String in world.cities:
		if not only.is_empty() and not only.has(city): continue
		var plots_of: Array = halls.get(city, {}).values()
		var file := "res://data/%s_hotel.json" % city
		if FileAccess.file_exists(file): plots_of.append(JSON.parse_string(FileAccess.get_file_as_string(file)))
		var invs := plots_of.map(func(d): return Transform3D(Basis(Vector3.UP, d.ry), Vector3(d.x, 0, d.z)).affine_inverse())
		var on_plot := func(m: Vector3, more := 0.0) -> bool: return invs.any(func(inv: Transform3D) -> bool:
			var p := inv * m
			return absf(p.x) <= HALF.x + more and absf(p.z) <= HALF.y + more)
		var over_street := func(m: Vector3) -> bool: return invs.any(func(inv: Transform3D) -> bool:
			var p := inv * m
			return absf(p.x) <= HALF.x - 0.5 and p.z > 0 and p.z <= HALF.y + 2.4)
		var gone := {}
		var path := "res://models/%s/plots.res" % city
		var old := _pieces(load(path), on_plot, over_street)
		var plots := _without(load(path), func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			if not old.has(_key(a, b, c)): return false
			gone[_key(a, b, c)] = true
			return true)
		if gone.is_empty():
			print(city, ": nothing stands there")
			continue
		ResourceSaver.save(plots, path, ResourceSaver.FLAG_COMPRESS)
		var town: Node3D = load("res://models/%s/town.scn" % city).instantiate()
		var n := _clear(town, func(a: Vector3, b: Vector3, c: Vector3) -> bool: return gone.has(_key(a, b, c)))
		if n == 0:      # Bad Gastein: its houses in the tiles are others than those in plots.res. Whatever stands on the plot goes, piece by piece
			for t: MeshInstance3D in town.get_children():
				var pieces := _pieces(t.mesh, on_plot)
				if pieces.is_empty(): continue
				n += pieces.size()
				t.mesh = _without(t.mesh, func(a: Vector3, b: Vector3, c: Vector3) -> bool: return pieces.has(_key(a, b, c)))
		var scene := PackedScene.new()
		scene.pack(town)
		ResourceSaver.save(scene, "res://models/%s/town.scn" % city, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles of the old houses, %d of them in the tiles" % [city, gone.size(), n])
		town.free()
	quit()

func _clear(town: Node3D, drop: Callable) -> int:
	var n := [0]
	for t: MeshInstance3D in town.get_children():
		var had: int = n[0]
		var mesh := _without(t.mesh, func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			var hit: bool = drop.call(a, b, c)
			n[0] += int(hit)
			return hit)
		if n[0] > had: t.mesh = mesh
	return n[0]

## The triangles of everything that hangs together, has its middle on a plot and is no larger than a house; before: also of what hung on that house over the street.
func _pieces(m: ArrayMesh, on_plot: Callable, before := Callable()) -> Dictionary:
	var up := {}      # corner -> corner of the same piece, up to the one all of them end at
	var top := func(p: Vector3i) -> Vector3i:
		while up[p] != p:
			up[p] = up[up[p]]
			p = up[p]
		return p
	var all := []
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 3):
			var q := [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]]
			if not on_plot.call((q[0] + q[1] + q[2]) / 3.0, 5.0): continue
			var k := q.map(func(p): return Vector3i((p * 200).round()))
			for p in k: if not up.has(p): up[p] = p
			for i in [1, 2]: up[top.call(k[i])] = top.call(k[0])
			all.append([q, k[0]])
	var box := {}
	for t in all:
		var id: Vector3i = top.call(t[1])
		var b: AABB = box.get(id, AABB(t[0][0], Vector3.ZERO))
		for p in t[0]: b = b.expand(p)
		box[id] = b
	var out := {}
	for t in all:
		var b: AABB = box[top.call(t[1])]
		var at := b.get_center()
		var wide := maxf(b.size.x, b.size.z)
		if on_plot.call(at) and wide < 13.0 or not before.is_null() and (wide < 3.6 and b.position.y > 1.5 and before.call(at) or wide >= 13.0 and on_plot.call((t[0][0] + t[0][1] + t[0][2]) / 3.0)): out[_key(t[0][0], t[0][1], t[0][2])] = true
	return out

func _key(a: Vector3, b: Vector3, c: Vector3) -> String:
	var q := [Vector3i((a * 500).round()), Vector3i((b * 500).round()), Vector3i((c * 500).round())]
	q.sort()
	return str(q)

func _without(m: ArrayMesh, drop: Callable) -> ArrayMesh:
	var done := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for t in range(0, all.size(), 3):
			if not drop.call(v[all[t]], v[all[t + 1]], v[all[t + 2]]): keep.append_array(all.slice(t, t + 3))
		if keep.is_empty(): continue
		if keep.size() < all.size():      # corners nobody uses any more go as well
			var to := {}
			var used := PackedInt32Array()
			for i in keep.size():
				if not to.has(keep[i]):
					to[keep[i]] = used.size()
					used.append(keep[i])
				keep[i] = to[keep[i]]
			for k in a.size():
				if a[k] == null or k == Mesh.ARRAY_INDEX: continue
				var each: int = a[k].size() / v.size()
				var some = a[k].duplicate()
				some.resize(used.size() * each)
				for i in used.size(): for e in each: some[i * each + e] = a[k][used[i] * each + e]
				a[k] = some
			a[Mesh.ARRAY_INDEX] = keep
		done.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return done
