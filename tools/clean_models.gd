# Takes out triangles nobody can see: those without area (all corners on one line) and exact copies of another
# triangle. Where two triangles lie exactly on each other with other colours they flicker (the graphics card picks
# either, pixel by pixel): the one added last stays, as it was put there on purpose over the other.
# tools/ is hidden from Godot, so: cp tools/clean_models.gd models/_c.gd && godot --headless --path . --script res://models/_c.gd ; rm models/_c.gd
extends SceneTree

func _init() -> void:
	var files := []
	for f in DirAccess.get_files_at("res://models/"): if f.ends_with(".res"): files.append("res://models/" + f)
	for c in DirAccess.get_directories_at("res://models/"):
		for f in DirAccess.get_files_at("res://models/%s/" % c):
			if f.ends_with(".res") and not f.begins_with("lamps"): files.append("res://models/%s/%s" % [c, f])
	var gone := 0
	var flicker := 0
	for path in files:
		var m = load(path)
		if not (m is ArrayMesh) or m.get_surface_count() != 1: continue
		var r := clean(m, path.ends_with("person.res"))
		if r.flicker.size() > 0:
			flicker += r.flicker.size()
			print("no more flicker: ", path, " ", r.flicker.size(), " e.g. ", r.flicker[0])
		if r.removed == 0: continue
		gone += r.removed
		ResourceSaver.save(r.mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles out" % [path, r.removed])
	print("removed %d triangles, %d of them flickered against another" % [gone, flicker])
	quit()

# `parts`: the model has parts that take turns (UV2.x: short hair or long hair), so only what is double within one of them goes
static func clean(m: ArrayMesh, parts := false) -> Dictionary:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var col = a[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var keep := PackedInt32Array()
	var last := {}       # shape -> the last triangle with it
	var shapes := []     # per triangle: its shape, or "" without area
	for t in range(0, idx.size(), 3):
		var p := [v[idx[t]], v[idx[t + 1]], v[idx[t + 2]]]
		if (p[1] - p[0]).cross(p[2] - p[0]).length() < 1e-7:
			shapes.append("")
			continue
		var k := p.map(func(q): return q.snapped(Vector3.ONE * 0.0005))
		k.sort()
		shapes.append(str(k) + (str(int(a[Mesh.ARRAY_TEX_UV2][idx[t]].x + 0.5)) if parts else ""))
		last[shapes[-1]] = t
	var flicker := []
	for t in range(0, idx.size(), 3):
		var shape: String = shapes[t / 3]
		if shape == "": continue
		if last[shape] != t:
			if col == null or col[idx[t]] != col[idx[last[shape]]] or col[idx[t + 1]] != col[idx[last[shape] + 1]] or col[idx[t + 2]] != col[idx[last[shape] + 2]]:
				flicker.append(v[idx[t]])
			continue
		keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	var removed := (idx.size() - keep.size()) / 3
	if removed == 0: return {"removed": 0, "flicker": flicker}
	a[Mesh.ARRAY_INDEX] = keep
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return {"removed": removed, "flicker": flicker, "mesh": out}
