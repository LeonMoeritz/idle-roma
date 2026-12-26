# The last step for the tiles of a city (tools/tile_models.gd, crowns.gd and hotels.gd have to be through): what looks the same is stored once,
# what stands high is drawn first, and each tile gets lists of its triangles without its small parts. Doing it twice changes nothing.
# cp tools/small_parts.gd models/_l.gd && godot --headless --path . --script res://models/_l.gd [city ...] ; rm models/_l.gd
extends SceneTree

func _init() -> void:
	for city: String in OS.get_cmdline_user_args():
		var path := "res://models/%s/town.scn" % city
		var root: Node = load(path).instantiate()
		var had := 0
		var has := 0
		var all := 0
		var few := 0
		for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := ArrayMesh.new()
			for s in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(s)
				had += a[Mesh.ARRAY_VERTEX].size()
				var b := _once(a)
				b.size = _sizes(b.v, b.idx, b.uv)
				_top_first(b)
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				for k: int in PARTS: arrays[k] = b[PARTS[k]]
				arrays[Mesh.ARRAY_INDEX] = b.idx
				var lists := _without_small(b)
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lists)
				mesh.surface_set_material(s, n.mesh.surface_get_material(s))
				has += b.v.size()
				all += b.size.size()
				few += lists.values()[-1].size() / 3 if lists.size() else b.size.size()
			n.mesh = mesh
		var scene := PackedScene.new()
		scene.pack(root)
		ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d corners instead of %d, %d triangles, %d without small parts" % [city, has, had, all, few])
		root.free()
	quit()

const PARTS := {Mesh.ARRAY_VERTEX: "v", Mesh.ARRAY_NORMAL: "n", Mesh.ARRAY_COLOR: "c", Mesh.ARRAY_TEX_UV: "uv", Mesh.ARRAY_TEX_UV2: "uv2"}

## The lists of a surface with every corner that looks the same stored once
func _once(a: Array) -> Dictionary:
	var b := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "idx": PackedInt32Array()}
	var seen := {}
	for i: int in a[Mesh.ARRAY_INDEX]:
		var one := PARTS.keys().map(func(k): return a[k][i])
		if not seen.has(one):
			seen[one] = b.v.size()
			for k in 5: b[PARTS.values()[k]].append(one[k])
		b.idx.append(seen[one])
	return b

## One looks at the city from above, so what stands higher hides what lies lower: drawn first, it spares the graphics card the hidden pixels. Small parts
## come last: then the lists without them (_without_small) are the same one, only shorter, and cost next to nothing to load.
func _top_first(b: Dictionary) -> void:
	var order := []
	for t in b.size.size(): order.append([-1000 * SMALL.filter(func(m): return b.size[t] >= m).size() - floorf(maxf(b.v[b.idx[t * 3]].y, maxf(b.v[b.idx[t * 3 + 1]].y, b.v[b.idx[t * 3 + 2]].y))), t])
	order.sort_custom(func(p, q): return p[0] < q[0] or p[0] == q[0] and p[1] < q[1])
	var to := {}
	var was := {}
	for k: String in ["v", "n", "c", "uv", "uv2"]:
		was[k] = b[k]
		b[k] = was[k].duplicate()
	var idx := PackedInt32Array()
	var size := PackedFloat32Array()
	for o in order:
		size.append(b.size[o[1]])
		for k in 3:
			var i: int = b.idx[o[1] * 3 + k]
			if not to.has(i):
				for q: String in was: b[q][to.size()] = was[q][i]
				to[i] = to.size()
			idx.append(to[i])
	b.idx = idx
	b.size = size

const SMALL := [0.2, 0.4, 0.75]      # metres

## Lists of triangles without the parts that are smaller than so many metres. The engine takes one as soon as that is less than a pixel (Viewport.mesh_lod_threshold).
func _without_small(b: Dictionary) -> Dictionary:
	var lists := {}
	var had: int = b.size.size()
	for s: float in SMALL:
		var idx := PackedInt32Array()
		for t in b.size.size(): if b.size[t] >= s: idx.append_array([b.idx[t * 3], b.idx[t * 3 + 1], b.idx[t * 3 + 2]])
		if idx.size() / 3 < had * 0.96 and idx.size():
			lists[s] = idx
			had = idx.size() / 3
	return lists

## How large the part is that each triangle belongs to: all that hangs together by its corners. Lamps, window glass and whatever is only painted onto a wall or the ground always stay.
func _sizes(v: PackedVector3Array, idx: PackedInt32Array, uv: Variant) -> PackedFloat32Array:
	var spot := {}
	var up := PackedInt32Array()
	var at := PackedInt32Array()
	for p in v:
		var k := Vector3i((p * 500.0).round())
		if not spot.has(k):
			spot[k] = up.size()
			up.append(up.size())
		at.append(spot[k])
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in range(0, idx.size(), 3):
		var r: int = root.call(at[idx[t]])
		up[root.call(at[idx[t + 1]])] = r
		up[root.call(at[idx[t + 2]])] = r
	var box := {}
	var lit := {}
	for i in v.size():
		var r: int = root.call(at[i])
		box[r] = box[r].expand(v[i]) if box.has(r) else AABB(v[i], Vector3.ZERO)
		if uv[i].y != 0.0: lit[r] = true
	var out := PackedFloat32Array()
	for t in range(0, idx.size(), 3):
		var r: int = root.call(at[idx[t]])
		var e: Vector3 = box[r].size
		var most := maxf(e.x, maxf(e.y, e.z))
		var least := minf(e.x, minf(e.y, e.z))
		out.append(INF if lit.has(r) or least < 0.03 else maxf(e.x + e.y + e.z - most - least, most * 0.35))
	return out
