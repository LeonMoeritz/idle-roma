# Every light has a source: does something that shines stand where data/<city>.json has a glow (halo, light on the ground)? Prints those that hang in the air.
# cp tools/lights.gd models/_l.gd && godot --headless --path . --script res://models/_l.gd -- rome ; rm models/_l.gd
# With OUT=<file> it also writes down what to do, for tools/lights.py: a glow moves to the nearest thing that shines, or goes if there is none (the last step of tools/make_city.sh).
extends SceneTree
const FAR := 0.8         # so far from the middle of the glow something that shines has to be, metres
const NEAR := 2.6        # so far a glow may be moved
var city := ""
var plan := {}
var spot := Vector3.ZERO

## The triangles that shine of one model, sorted into fields of 2 m
func add(into: Dictionary, name: String, at := Transform3D()) -> void:
	var file := "res://models/%s/%s.res" % [city, name]
	if not ResourceLoader.exists(file): return
	var m = load(file)
	if not m is Mesh: return
	for s in m.get_surface_count():
		var a: Array = m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_TEX_UV] == null: continue
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in range(0, idx.size(), 3):
			if absf(uv[idx[t]].y) < 0.001: continue
			var p := [at * v[idx[t]], at * v[idx[t + 1]], at * v[idx[t + 2]]]
			var lo: Vector3 = p[0].min(p[1]).min(p[2]) - Vector3.ONE * NEAR; var hi: Vector3 = p[0].max(p[1]).max(p[2]) + Vector3.ONE * NEAR
			for i in range(floori(lo.x / 2), floori(hi.x / 2) + 1): for j in range(floori(lo.z / 2), floori(hi.z / 2) + 1):
				var c := Vector2i(i, j)
				if not into.has(c): into[c] = []
				into[c].append(p)

func far(into: Dictionary, q: Vector3) -> float:
	var best := 99.0
	for p in into.get(Vector2i(floori(q.x / 2), floori(q.z / 2)), []):
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		for k in 3:
			var c := Geometry3D.get_closest_point_to_segment(q, p[k], p[(k + 1) % 3])
			if q.distance_to(c) < best: best = q.distance_to(c); spot = c
		if n.length() > 1e-6:
			var hit = Geometry3D.segment_intersects_triangle(q + n.normalized() * 2, q - n.normalized() * 2, p[0], p[1], p[2])
			if hit != null and q.distance_to(hit) < best: best = q.distance_to(hit); spot = hit
	return best

func look(what: String, halos: Array, into: Dictionary) -> void:
	var bad := []; var to := {}
	for i in halos.size():
		var h: Array = halos[i]; var q := Vector3(h[0], h[1], h[2]); var d := far(into, q)
		if d > FAR and h[6] >= 0.68:       # narrower ones are fireflies
			bad.append("(%.1f, %.1f, %.1f)" % [q.x, q.y, q.z]); to[i] = [snappedf(spot.x, 0.001), snappedf(spot.y, 0.001), snappedf(spot.z, 0.001)] if d <= NEAR else []
	if not to.is_empty(): plan[what] = to
	if not bad.is_empty(): print("%s %s: %d of %d hang in the air: %s" % [city, what, bad.size(), halos.size(), " ".join(bad.slice(0, 14))])

func _init() -> void:
	for c in OS.get_cmdline_user_args():
		city = c; var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)); var town := {}
		for q in d.statics: add(town, q.name)
		for n in ["cafes", "gelato", "lamps", "bus_stops", "alley"]: add(town, n)
		for i in 40: add(town, "outer%d" % i)
		for n in ["around_ground", "outer_harbour", "pockets"]: add(town, n)
		for t in d.trees:
			for i in t.at.size() / 16:
				var a: Array = t.at.slice(i * 16, i * 16 + 16)
				add(town, t.name, Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14])))
		look("town", d.halos, town); look("cafes", d.cafes.halos, town)
		for id: String in d.get("layers", {}): look(id, d.layers[id].halos, town)
		if d.has("park"): look("park", d.park.halos, town)
		for id in d.sites: for s in range(1, 6):
			var own := {}; var q: Dictionary = d.sites[id]; var at := Transform3D(Basis(Vector3.UP, q.ry), Vector3(q.x, 0, q.z))
			add(own, "%s_%d" % [id, s], at); add(own, "%s_%d" % [id, s]); add(own, "%s_line%d" % [id, s]); add(own, id + "_desk"); add(own, "%s_%db" % [id, s])
			look("%s %d" % [id, s], q.stages[s].halos, own)
		for t in d.transit: for s in t.looks.size():
			var own := {}; add(own, "%s_%s" % [t.id, str(s - 1) if s else "site"]); look("%s %d" % [t.id, s - 1], t.looks[s].halos, own)
		print(city, " looked at: every light has a source" if plan.is_empty() else " looked at")
		if OS.has_environment("OUT"): FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify(plan))
		plan = {}
	quit()
