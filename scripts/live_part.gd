class_name LivePart
## The triangles of a model that sway or ripple (UV.x is not 0, see lowpoly.gdshaderinc), as a model of their own: grass, flags, water.
## plate.gd draws only these while the camera stands still. tools/live_parts.gd works them out before the game is published,
## because on a phone it takes long to get a model back from the graphics card. If a model has changed since, it is done anew.

static var made := {}       # model -> its moving part, null if it has none
static var still := {}      # city -> {model: size} of those without one

## Lets go of the models of the last city, which would stay in memory for good otherwise.
static func forget() -> void: made.clear()

static func of(m: Mesh) -> Mesh:
	if not m is ArrayMesh: return null
	if not made.has(m): made[m] = _find(m)
	return made[m]

## Enough to notice that a model is not the one that was worked on; needs nothing from the graphics card.
static func size(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count(): n = n * 31 + m.surface_get_array_len(s) + m.surface_get_array_index_len(s) * 7
	return n

static func _find(m: ArrayMesh) -> Mesh:
	var uv := false
	for s in m.get_surface_count(): if m.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV: uv = true
	if not uv: return null
	var from := m.resource_path.get_slice("::", 0)
	if from == "": return null      # put together by the game itself: signs, poles
	var dir := from.get_base_dir()
	if not still.has(dir): still[dir] = load(dir + "/live_none.res").get_meta("still") if ResourceLoader.exists(dir + "/live_none.res") else {}
	if still[dir].get(m.resource_path, 0) == size(m): return null
	var at := "%s/live_%s.res" % [dir, from.get_file().get_basename()]
	if ResourceLoader.exists(at):
		var p: Array = load(at).get_meta("parts").get(m.resource_path, [0])
		if p[0] == size(m): return p[1]
	return cut(m)

static func cut(m: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var a: Array = m.surface_get_arrays(s)
		if a[Mesh.ARRAY_TEX_UV] == null: continue
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var stirs := PackedByteArray()
		stirs.resize(uv.size())
		for i in uv.size(): if uv[i].x != 0.0: stirs[i] = 1
		if stirs.find(1) < 0: continue
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(uv.size()))
		var keep := PackedInt32Array()      # the corners that are left, and what the triangles call them now
		var name := {}
		var tri := PackedInt32Array()
		for t in range(0, ix.size() - 2, 3):
			if not (stirs[ix[t]] or stirs[ix[t + 1]] or stirs[ix[t + 2]]): continue
			for k in 3:
				var c := ix[t + k]
				if not name.has(c):
					name[c] = keep.size()
					keep.append(c)
				tri.append(name[c])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		for k in Mesh.ARRAY_MAX:
			if a[k] == null or k == Mesh.ARRAY_INDEX: continue
			var each: int = a[k].size() / uv.size()
			var c = a[k].duplicate()
			c.resize(keep.size() * each)
			for i in keep.size(): for e in each: c[i * each + e] = a[k][keep[i] * each + e]
			b[k] = c
		b[Mesh.ARRAY_INDEX] = tri
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return out if out.get_surface_count() else null
