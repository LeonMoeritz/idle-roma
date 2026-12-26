# Finds faces of which only one half is there: a tool that took triangles away took half a thing. Prints them by place.
# cp tools/torn.gd models/_t.gd && godot --headless --path . --script res://models/_t.gd -- rome [paris ...]; rm models/_t.gd*
extends SceneTree

const LEAST := 0.35      # metres: shorter edges are ornaments

func _init() -> void:
	for city in OS.get_cmdline_user_args():
		var town: Node3D = load("res://models/%s/town.scn" % city).instantiate()
		var places := {}
		var all := []
		for n in town.find_children("*", "MeshInstance3D", true, false): _collect(n.mesh, n.transform, all)      # (the tiles cut things apart: all of them together)
		for t in torn(all):
			var at: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			var key := Vector2i(roundi(at.x / 3), roundi(at.z / 3))
			if not places.has(key): places[key] = [0, at]
			places[key][0] += 1
		var list := places.values()
		list.sort_custom(func(a, b): return a[0] > b[0])
		print("%s: half faces at %d places" % [city, list.size()])
		for p in list.slice(0, 14): print("  %d at (%.1f, %.1f, %.1f)" % [p[0], p[1].x, p[1].y, p[1].z])
		town.free()
	quit()

func _collect(m: Mesh, at: Transform3D, all: Array) -> void:
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for i in range(0, idx.size(), 3): all.append([at * v[idx[i]], at * v[idx[i + 1]], at * v[idx[i + 2]]])

## Upright right-angled triangles whose long side no other triangle shares.
static func torn(all: Array) -> Array:
	var out := []
	var sides := {}
	for t in all:
		for k in 3:
			var side := _side(t[k], t[(k + 1) % 3])
			sides[side] = sides.get(side, 0) + 1
	for t in all:
		for k in 3:
			var u: Vector3 = t[(k + 1) % 3] - t[k]
			var w: Vector3 = t[(k + 2) % 3] - t[k]
			if u.length() < LEAST or w.length() < LEAST or absf(u.normalized().dot(w.normalized())) > 0.02: continue
			if absf(u.cross(w).normalized().y) > 0.3 or maxf(absf(u.normalized().y), absf(w.normalized().y)) < 0.9: continue
			if sides[_side(t[(k + 1) % 3], t[(k + 2) % 3])] == 1: out.append(t)
	return out

static func _side(a: Vector3, b: Vector3) -> String:
	var p := Vector3i((a * 500).round())
	var q := Vector3i((b * 500).round())
	return "%s%s" % ([p, q] if p < q else [q, p])
