# What a finished city is made of near the ground, for tools/roam.py: triangles as x, z, x, z, x, z, height, kind (floats);
# kind: 1 = paving, 2 = carriageway, 3 = lawn, water and everything else that lies there, 4 = something that stands in the way.
# cp tools/roam_ground.gd models/_r.gd && OUT=/tmp/rome.bin godot --headless --path . --script res://models/_r.gd -- rome ; rm models/_r.gd*
extends SceneTree

const FEET := 0.24           # what is lower can be stepped on ...
const HEAD := 1.6            # ... and what is higher can be walked under
var out := PackedFloat32Array()

func _init() -> void:
	var city: String = OS.get_cmdline_user_args()[0]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	d.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s_streets.json" % city)), true)
	var at := "res://models/%s/" % city
	for t in load(at + "town.scn").instantiate().get_children(): _mesh(t.mesh, t.transform)
	for n: String in ["cafes", "gelato", "lamps", "lights", "bus_stops", "plots", "signals", "hotel_5"]: _model(at + n, Transform3D())
	for f in DirAccess.get_files_at(at): if f.begins_with("hall_") or f.begins_with("lab_"): _model(at + f.get_basename(), Transform3D())
	for id in d.sites:
		var s: Dictionary = d.sites[id]
		for k in ["_5", "_1", "_0", "_frame", "_closed", "_desk", "_fast"]: _model(at + id + k, Transform3D(Basis(Vector3.UP, s.ry), Vector3(s.x, 0, s.z)))
	for q in d.transit: for k in ["_5", "_0", "_site"]: _model(at + q.id + k, Transform3D(Basis(Vector3.UP, q.ry), Vector3(q.x, 0, q.z)))
	for t in d.trees:
		if t.name.begins_with("around"): continue
		for i in t.at.size() / 16: _post(t.at[i * 16 + 12], t.at[i * 16 + 14], 0.3)
	for q in d.get("parked", []): for i in q.at.size() / 16:
		var car := Transform3D(Basis(Vector3(q.at[i * 16], 0, q.at[i * 16 + 2]), Vector3.UP, Vector3(q.at[i * 16 + 8], 0, q.at[i * 16 + 10])), Vector3(q.at[i * 16 + 12], 0, q.at[i * 16 + 14]))
		var c := [Vector3(-0.8, 1, -1.45), Vector3(0.8, 1, -1.45), Vector3(0.8, 1, 1.45), Vector3(-0.8, 1, 1.45)].map(func(p): return car * p)
		_add(c[0], c[1], c[2], 4)
		_add(c[0], c[2], c[3], 4)
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	quit()

func _post(x: float, z: float, r: float) -> void:
	_add(Vector3(x - r, 1, z - r), Vector3(x + r, 1, z - r), Vector3(x + r, 1, z + r), 4)
	_add(Vector3(x - r, 1, z - r), Vector3(x + r, 1, z + r), Vector3(x - r, 1, z + r), 4)

func _add(a: Vector3, b: Vector3, c: Vector3, kind: int) -> void:
	out.append_array([a.x, a.z, b.x, b.z, c.x, c.z, (a.y + b.y + c.y) / 3.0, kind])

func _model(path: String, at: Transform3D) -> void:
	if not ResourceLoader.exists(path + ".res"): return
	var m = load(path + ".res")
	if m is Mesh: _mesh(m, at)

func _mesh(m: Mesh, at: Transform3D) -> void:
	if m == null: return
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var col = a[Mesh.ARRAY_COLOR]
		var two = a[Mesh.ARRAY_TEX_UV2]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		for t in range(0, idx.size(), 3):
			var p := at * v[idx[t]]
			var q := at * v[idx[t + 1]]
			var r := at * v[idx[t + 2]]
			var low := minf(p.y, minf(q.y, r.y))
			var high := maxf(p.y, maxf(q.y, r.y))
			if low > HEAD or high < -3.0: continue
			if high > FEET:
				_add(p, q, r, 4)
				continue
			if col == null or absf((q - p).cross(r - p).normalized().y) < 0.8: continue
			var c: Color = col[idx[t]]
			var ground: bool = two != null and floori(two[idx[t]].y / 32.0 + 0.5) in [21, 22]
			var light := c.r * 0.3 + c.g * 0.6 + c.b * 0.1
			var green := c.g > c.r * 1.05 and c.g > c.b * 1.1
			var lies := (p.y + q.y + r.y) / 3.0
			if not ground and not green and lies >= 0.03 and c.b < c.r * 1.25: continue      # lids, tiles and lines lie on top of it
			_add(p, q, r, 3 if not ground or green or lies < 0.03 else 2 if lies > 0.105 and light < 0.58 else 1)
