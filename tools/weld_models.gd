# Gets the models ready for the graphics card without changing how they look:
# - Corners that only differ in the way their face looks become one, so there is a third of them to work on. The triangles
#   stay the same, in an order in which the card can use a corner again that it has just worked out.
# - The camera always looks down: what is high up is drawn first and the ground last, so the card can skip what is
#   hidden instead of painting it over (that was more than half of all the pixels it worked out).
# - The last corner of each triangle belongs to that face alone and carries its normal: with it, the shader can work out the
#   colours once per face instead of once per pixel ("ready" in lowpoly.gdshaderinc). Such a corner has alpha 0, or 0.5
#   if the colour changes from corner to corner. Faces that sway or ripple have 0.75 and
#   are worked out per pixel, as is everything that never came by here (1).
# The game looks the same without it, only slower, so the result is not in the repository: the workflow that publishes the game
# runs it, before live_parts.gd. By hand, because tools/ is hidden from Godot:
# cp tools/weld_models.gd models/_w.gd && godot --headless --path . --script res://models/_w.gd [folder ...] ; rm models/_w.gd
# (The Earth is left alone: it has a shader of its own, and its alpha means something else. See tools/globe.gd.)
extends SceneTree

var before := 0
var after := 0
var count := 0
var ready := 0
var area := [0.0, 0.0]

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	var dirs := [""]
	for c in DirAccess.get_directories_at("res://models/"): dirs.append(c + "/")
	for d: String in dirs:
		if not only.is_empty() and not only.has(d.trim_suffix("/") if d else "."): continue
		for f in DirAccess.get_files_at("res://models/" + d):
			if f.begins_with("live_") or f.begins_with("lamps") or f.begins_with("pin_") or (f.begins_with("globe_") and f != "globe_plane.res") or not f.get_extension() in ["res", "scn"]: continue
			_file("res://models/" + d + f)
	print("corners: %d -> %d, triangles: %d, %d of them ready (%.0f %% of the area)" % [before, after, count, ready, 100 * area[1] / area[0]])
	quit()

func _file(path: String) -> void:
	var r = load(path)
	if r is ArrayMesh:
		var m := weld(r)
		if m: ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	elif r is PackedScene:
		var root: Node = r.instantiate()
		var some := false
		for t in root.get_children():
			if not (t is MeshInstance3D and t.mesh is ArrayMesh): continue
			var m := weld(t.mesh)
			if not m: continue
			t.mesh = m
			some = true
		if some:
			var p := PackedScene.new()
			p.pack(root)
			ResourceSaver.save(p, path, ResourceSaver.FLAG_COMPRESS)
		root.free()

## null if there is nothing to do
func weld(m: ArrayMesh) -> ArrayMesh:
	if m.has_meta("ready"): return null
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: return null
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] = v[i].snapped(Vector3.ONE / 2048)   # half a millimetre apart is the same corner (a power of two: such numbers can be packed smaller)
		before += v.size()
		var st := SurfaceTool.new()
		a[Mesh.ARRAY_NORMAL] = null
		a[Mesh.ARRAY_TANGENT] = null
		a[Mesh.ARRAY_VERTEX] = v
		st.create_from_arrays(a)
		st.deindex()
		st.index()
		st.optimize_indices_for_cache()
		var b := _faces(st.commit_to_arrays())
		after += b[Mesh.ARRAY_VERTEX].size()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		out.surface_set_name(s, m.surface_get_name(s))
		if m.surface_get_material(s): out.surface_set_material(s, m.surface_get_material(s))
	out.custom_aabb = m.custom_aabb
	out.set_meta("ready", true)
	return out

## Gives every face a last corner of its own, with its normal.
func _faces(b: Array) -> Array:
	var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = b[Mesh.ARRAY_COLOR] if b[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	if c.is_empty():
		c.resize(v.size())
		c.fill(Color.WHITE)
	var uv: PackedVector2Array = b[Mesh.ARRAY_TEX_UV] if b[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var uv2: PackedVector2Array = b[Mesh.ARRAY_TEX_UV2] if b[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var ix := _from_top(b[Mesh.ARRAY_INDEX], v)
	var no := PackedVector3Array()
	no.resize(v.size())
	var taken := PackedByteArray()   # by a face that 1 = is ready, 2 = has more than one colour, 3 = moves; 0 = by nobody
	taken.resize(v.size())
	for t in range(0, ix.size(), 3):
		var p := ix[t]
		var q := ix[t + 1]
		var r := ix[t + 2]
		var n := (v[q] - v[p]).cross(v[r] - v[p])
		var big := n.length()
		var kind := 1 if c[p] == c[q] and c[p] == c[r] else 2
		if not uv2.is_empty() and (uv2[p] != uv2[q] or uv2[p] != uv2[r]): kind = 2
		if big < 1e-7 or not uv.is_empty() and (uv[p].x != 0 or uv[p] != uv[q] or uv[p] != uv[r]): kind = 3
		count += 1
		area[0] += big
		if kind < 3:
			ready += 1
			area[1] += big
		n = n / big if big > 1e-7 else Vector3.UP
		var best := -1
		for k in 3:   # one that says the same already, or else a free one
			var i := ix[t + k]
			if taken[i] == 0:
				if best < 0: best = k
			elif taken[i] == kind and no[i].dot(n) > 0.999999:
				best = k
				break
		if best < 0:
			best = 2
			v.append(v[r])
			c.append(c[r])
			if not uv.is_empty(): uv.append(uv[r])
			if not uv2.is_empty(): uv2.append(uv2[r])
			no.append(n)
			taken.append(0)
			r = v.size() - 1
		var last := [p, q, r][best] as int
		if taken[last] == 0:
			taken[last] = kind
			no[last] = n
		ix[t] = [p, q, r][(best + 1) % 3]
		ix[t + 1] = [p, q, r][(best + 2) % 3]
		ix[t + 2] = last
	for i in v.size():
		c[i].a = [1.0, 0.0, 0.5, 0.75][taken[i]]
		if taken[i] == 0: no[i] = Vector3.UP
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_COLOR] = c
	b[Mesh.ARRAY_NORMAL] = no
	if not uv.is_empty(): b[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty(): b[Mesh.ARRAY_TEX_UV2] = uv2
	b[Mesh.ARRAY_INDEX] = ix
	return b

const BAND := 2.5   # metres

## The triangles in the same order as before, but the highest first, band by band.
func _from_top(ix: PackedInt32Array, v: PackedVector3Array) -> PackedInt32Array:
	var bands := {}
	for t in range(0, ix.size(), 3):
		var top := maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y))
		var k := -1 if top < 0.45 else floori(top / BAND)   # streets and squares come last of all
		if not bands.has(k): bands[k] = PackedInt32Array()
		bands[k].append(ix[t])
		bands[k].append(ix[t + 1])
		bands[k].append(ix[t + 2])
	var order := bands.keys()
	order.sort()
	order.reverse()
	var out := PackedInt32Array()
	for k in order: out.append_array(bands[k])
	return out
