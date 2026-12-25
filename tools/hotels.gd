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
		var gone := {}
		var path := "res://models/%s/plots.res" % city
		var plots := _without(load(path), func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			var m := (a + b + c) / 3.0
			if not invs.any(func(inv: Transform3D) -> bool:
				var p := inv * m
				return absf(p.x) <= HALF.x and absf(p.z) <= HALF.y): return false
			gone[_key(a, b, c)] = true
			return true)
		if gone.is_empty():
			print(city, ": nothing stands there")
			continue
		ResourceSaver.save(plots, path, ResourceSaver.FLAG_COMPRESS)
		var town: Node3D = load("res://models/%s/town.scn" % city).instantiate()
		var n := [0]
		for t: MeshInstance3D in town.get_children():
			var had: int = n[0]
			var mesh := _without(t.mesh, func(a: Vector3, b: Vector3, c: Vector3) -> bool:
				var hit := gone.has(_key(a, b, c))
				n[0] += int(hit)
				return hit)
			if n[0] > had: t.mesh = mesh
		var scene := PackedScene.new()
		scene.pack(town)
		ResourceSaver.save(scene, "res://models/%s/town.scn" % city, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles of the old houses, %d of them in the tiles" % [city, gone.size(), n[0]])
		town.free()
	quit()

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
