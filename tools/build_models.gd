# Turns the exported raw files into Godot meshes and light maps.
# tools/ is hidden from Godot, so copy this file to models/_b.gd first, then:
# godot --headless --path . --script res://models/_b.gd [city ...]
# Copy tools/clean_models.gd to models/_c.gd as well: every mesh is cleaned on the way. Then run tools/tile_models.gd.
extends SceneTree

func _init() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var only := OS.get_cmdline_user_args()
	var raw := ProjectSettings.globalize_path("res://tools/raw/")
	# what the world menu and the money of the other cities need, without loading whole cities
	var summary := {}
	for city: String in world.cities:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var c: Dictionary = d.city.duplicate()
		c.erase("goals")
		var parks := "res://data/%s_parks.json" % city      # a sight that is the hotel of its city is none in the game (scripts/game/hotel.gd)
		if FileAccess.file_exists(parks): d.sites.erase(JSON.parse_string(FileAccess.get_file_as_string(parks)).get("hotel", {}).get("site", ""))
		c.order = d.sites.keys()
		c.sites = {}
		for id in d.sites:
			c.sites[id] = {}
			for k in ["name", "the", "income", "time", "unlock", "hours"]:
				if d.sites[id].has(k): c.sites[id][k] = d.sites[id][k]
		summary[city] = c
	FileAccess.open("res://data/cities.json", FileAccess.WRITE).store_string(JSON.stringify(summary))
	if only.has("summary"):
		quit()
		return
	if only.is_empty() or only.has("shared"):
		for f in DirAccess.get_files_at(raw):
			if f.ends_with(".bin"): _model(raw + f, "res://models/" + f.get_basename() + ".res")
	if only.has("lines"):   # just what tools/queues.py and tools/pockets.py make; needs nothing from the web exporter
		for city: String in world.cities:
			for f in DirAccess.get_files_at(raw + city + "/"):
				if f.ends_with(".bin") and (f.contains("_line") or f.ends_with("_desk.bin") or f.ends_with("_fast.bin") or f in ["pockets.bin", "islands.bin"]): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
		quit()
		return
	if only.has("outer"):   # just the houses around the town, from exportOuter() in tools/export.js
		for city: String in world.cities:
			if not only.has(city): continue
			for f in DirAccess.get_files_at(raw + city + "/"):
				if f.begins_with("outer") and f.ends_with(".bin"): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
		quit()
		return
	if only.has("service"):   # just what tools/stations.py makes
		for city: String in world.cities:
			for f in DirAccess.get_files_at(raw + city + "/"):
				if f.begins_with("service_") and f.ends_with(".bin"): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
		quit()
		return
	if only.has("halls"):   # just what tools/halls.py makes: the town halls and the houses of the specialists
		for city: String in world.cities:
			for f in DirAccess.get_files_at(raw + city + "/"):
				if (f.begins_with("hall_") or f.begins_with("lab_")) and f.ends_with(".bin"): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
		quit()
		return
	if only.has("hotel"):   # just what tools/hotels.py makes, with its light
		for city: String in world.cities:
			var made := "res://data/%s_hotel.json" % city
			if not FileAccess.file_exists(made) or not FileAccess.file_exists(raw + city + "/hotel_1.bin"): continue
			var stages: Array = JSON.parse_string(FileAccess.get_file_as_string(made)).stages
			for s in stages.size():
				_model(raw + city + "/hotel_%d.bin" % s, "res://models/%s/hotel_%d.res" % [city, s])
				if s: _lamps(raw + city + "/lamps_hotel_%d.f32" % s, "res://models/%s/lamps_hotel_%d.res" % [city, s], int(stages[s].patch[2]), int(stages[s].patch[3]))
		quit()
		return
	var towns := false
	for a in only:   # town:<city>: just the houses and what else stands still in town, from exportTown() in tools/export.js
		if not a.begins_with("town:"): continue
		towns = true
		_town(a.trim_prefix("town:"), raw)
	if towns:
		quit()
		return
	if only.has("boats"):   # just what exportBoats() in tools/export.js makes
		for city in only: for i in 3:
			if FileAccess.file_exists(raw + city + "/boat%d.bin" % i): _model(raw + city + "/boat%d.bin" % i, "res://models/%s/boat%d.res" % [city, i])
		quit()
		return
	if only.has("trains"):   # just what exportTrains() in tools/export.js makes
		for city: String in world.cities: if only.has(city): _trains(city, raw + city + "/")
		quit()
		return
	if only.has("sights"):   # just what exportSights() in tools/export.js makes: the looks of the attractions and their light
		for city: String in world.cities:
			if not only.has(city): continue
			var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city)).sites
			var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raw + city + "/sights.json"))
			for id: String in made:
				if id == "hubs":
					for h: String in made.hubs:
						for part in ["site", "0", "1", "2", "3", "4", "5"]: _model(raw + city + "/%s_%s.bin" % [h, part], "res://models/%s/%s_%s.res" % [city, h, part])
						if h == "airport": for f in ["plane0", "plane1", "plane2", "push"]: _model(raw + city + "/%s.bin" % f, "res://models/%s/%s.res" % [city, f])
					continue
				if id == "parking":
					for s in made.parking.looks.size():
						var part := "parking_%s" % ("site" if s == 0 else str(s - 1))
						_model(raw + city + "/" + part + ".bin", "res://models/%s/%s.res" % [city, part])
						var q: Array = made.parking.looks[s].patch
						_lamps(raw + city + "/lamps_parking_%d.f32" % s, "res://models/%s/lamps_parking_%d.res" % [city, s], int(q[2]), int(q[3]))
					continue
				for s in sites[id].stages.size():
					var name := "%s_%d" % [id, s]
					for f in DirAccess.get_files_at(raw + city + "/"):
						if f == name + ".bin" or (f.begins_with(name + "_") and f.ends_with(".bin")): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
					if s == 0: continue
					var p: Array = sites[id].stages[s].patch
					_lamps(raw + city + "/lamps_%s.f32" % name, "res://models/%s/lamps_%s.res" % [city, name], int(p[2]), int(p[3]))
			print(city, " sights built")
		quit()
		return
	if only.has("around"):   # just what `python3 tools/outskirts.py again <city>` makes: the town around the centre
		for city: String in world.cities:
			if not only.has(city): continue
			for f in DirAccess.get_files_at(raw + city + "/"):
				if f.ends_with(".bin") and (f.begins_with("around_") or f.begins_with("barrier_")): _model(raw + city + "/" + f, "res://models/%s/%s.res" % [city, f.get_basename()])
			print(city, " around built")
		quit()
		return
	for city: String in world.cities:
		if not only.is_empty() and not only.has(city): continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
		var from := raw + city + "/"
		var to := "res://models/%s/" % city
		edge = FileAccess.get_file_as_bytes(from + "edge.f32").to_float32_array()   # made by tools/outskirts.py
		band = {"rome": 44.0}.get(city, 38.0)
		var style: Dictionary = {"rome": "#ecd3a4", "paris": "#e6dac3", "cairo": "#f0d7a6", "kyoto": "#e6e3d8", "gastein": "#86c257", "berlin": "#b8b0a2", "shanghai": "#a9adb5"}
		paved = Color(style[city])
		river = data.extras.river
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
		for f in DirAccess.get_files_at(from):
			if f.ends_with(".bin"): _model(from + f, to + f.get_basename() + ".res", f.begins_with("static"))
		_lamps(from + "lamps.f32", to + "lamps.res", int(data.lamps.w), int(data.lamps.h))
		_lamps(from + "lamps_cafes.f32", to + "lamps_cafes.res", int(data.cafes.patch[2]), int(data.cafes.patch[3]))
		for id: String in data.get("layers", {}): _lamps(from + "lamps_%s.f32" % id, to + "lamps_%s.res" % id, int(data.layers[id].patch[2]), int(data.layers[id].patch[3]))
		if data.has("park"): _lamps(from + "lamps_park.f32", to + "lamps_park.res", int(data.park.patch[2]), int(data.park.patch[3]))
		for id in data.sites:
			for s in range(1, data.sites[id].stages.size()):
				var p: Array = data.sites[id].stages[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [id, s], to + "lamps_%s_%d.res" % [id, s], int(p[2]), int(p[3]))
		for q in data.get("transit", []):
			for s in q.looks.size():
				var p: Array = q.looks[s].patch
				_lamps(from + "lamps_%s_%d.f32" % [q.id, s], to + "lamps_%s_%d.res" % [q.id, s], int(p[2]), int(p[3]))
		_trains(city, from)
		print(city, " built")
	print("models built")
	quit()

## The trains of a city, and what scripts/rail.gd has to know about them (tools/web/js/trains.js)
func _trains(city: String, from: String) -> void:
	for f in DirAccess.get_files_at(from): if f.begins_with("train_") and f.ends_with(".bin"): _model(from + f, "res://models/%s/%s.res" % [city, f.get_basename()])
	var path := "res://data/trains.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	all[city] = JSON.parse_string(FileAccess.get_file_as_string(from + "trains.json"))
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(JSON.stringify(all))
	print(city, " trains built")

## Only meshes with houses in them. Some of what the web version has stands too close to the border and is gone since tools/outskirts.py:
## a new house is only built where one stands already, and of the rest only what is there now comes back.
func _town(city: String, raw: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	for q in data.statics:
		var from := "%s%s/%s" % [raw, city, q.name]
		if q.name == "plots" and FileAccess.file_exists(from + ".bin"): _model(from + ".bin", "res://models/%s/plots.res" % city)
		if not FileAccess.file_exists(from + ".homes"): continue
		var homes := FileAccess.get_file_as_bytes(from + ".homes").to_float32_array()
		if homes.is_empty(): continue
		var to := "res://models/%s/%s.res" % [city, q.name]
		var old: PackedVector3Array = load(to).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var corners := {}
		var high := {}
		for v in old:
			corners[Vector3i((v * 200).round())] = true
			if v.y > 1.8: high[Vector2i(floori(v.x), floori(v.z))] = true
		var raw_ := FileAccess.get_file_as_bytes(from + ".bin").to_float32_array()
		var keep := PackedByteArray()
		keep.resize(int(raw_[0]) / 3)
		keep.fill(2)
		var gone := 0
		for i in range(0, homes.size(), 4):
			var near := 0
			for x in [-1, 0, 1]: for z in [-1, 0, 1]: near += int(high.has(Vector2i(floori(homes[i + 2]) + x, floori(homes[i + 3]) + z)))
			for t in range(int(homes[i]), int(homes[i + 1])): keep[t] = 1 if near > 0 else 0
			gone += int(near == 0)
		var out := PackedFloat32Array([0])
		var lost := 0
		for t in keep.size():
			var o := 1 + t * 27
			if keep[t] == 2: keep[t] = int(corners.has(Vector3i((Vector3(raw_[o], raw_[o + 1], raw_[o + 2]) * 200).round())) or corners.has(Vector3i((Vector3(raw_[o + 9], raw_[o + 10], raw_[o + 11]) * 200).round())))
			if keep[t]: out.append_array(raw_.slice(o, o + 27))
			else: lost += 1
		out[0] = (out.size() - 1) / 9
		var f := FileAccess.open(from + ".some", FileAccess.WRITE)
		f.store_buffer(out.to_byte_array())
		f.close()
		_model(from + ".some", to)
		print("%s %s: %d houses, %d of them past the border, %d of %d triangles left out" % [city, q.name, homes.size() / 4, gone, lost, keep.size()])

const PANE := 1048576.0        # from here on the ninth number of a corner says where on a painted face it lies, see Kit.shape in tools/web/js/kit.js

## Metres from the middle of the face, and 32 times its kind (shaders/panes.gdshaderinc).
func _uv2(tag: float) -> Vector2:
	if tag < PANE: return Vector2(tag, 0)
	var q := int(tag)
	if q >> 20 >= 16 and q >> 20 < 20: return Vector2(((q >> 11) & 511) * (0.02 if q & 4 else -0.02), ((q >> 3) & 255) * (0.04 if q & 2 else -0.04) + 32.0 * (q >> 20))
	return Vector2(((q >> 11) & 511) * (0.02 if q & 2 else -0.02), ((q >> 2) & 511) * (0.02 if q & 1 else -0.02) + 32.0 * (q >> 20))

var band: float                 # the open country is paved this far inside the border
var paved: Color
var river: Dictionary

## Distance to the border of the centre in metres, > 0 outside.
var edge: PackedFloat32Array
func _out(x: float, z: float) -> float:
	var u := clampf((x + 400) / 800 * 512 - 0.25, 0, 510.99); var v := clampf((z + 400) / 800 * 512 - 0.25, 0, 510.99)
	var i := int(u); var j := int(v); u -= i; v -= j
	return lerpf(lerpf(edge[j * 512 + i], edge[j * 512 + i + 1], u), lerpf(edge[j * 512 + 512 + i], edge[j * 512 + 513 + i], u), v)

## cut: only what lies inside the border; the ground is cut along it, anything standing on it goes or stays as a whole.
func _model(from: String, to: String, cut := false) -> void:
	var v := FileAccess.get_file_as_bytes(from).to_float32_array()
	var what := FileAccess.get_file_as_bytes(from.get_basename() + ".what") if cut else PackedByteArray()   # made by tools/outskirts.py
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := not cut
	if cut:   # farms and fields: nothing of them reaches into the centre
		for i in range(1, v.size(), 9):
			if _out(v[i], v[i + 2]) < -11.5: any = true; break
	var land := false      # the mesh with the open country in it: the only one that reaches this far
	if cut:
		for i in range(1, v.size(), 9): land = land or absf(v[i]) > 250
	if any:
		for t in int(v[0]) / 3:
			if cut and what[t] == 0: continue
			var o := 1 + t * 27
			var a := Vector3(v[o], v[o + 1], v[o + 2])
			var n := (Vector3(v[o + 9], v[o + 10], v[o + 11]) - a).cross(Vector3(v[o + 18], v[o + 19], v[o + 20]) - a).normalized()
			var tri: Array[PackedFloat32Array] = []
			for k in 3:
				tri.append(v.slice(o + k * 9, o + k * 9 + 9))
				if land and tri[k][1] > 0.13:   # mounds in the open country run out before the houses
					tri[k][1] = lerpf(tri[k][1], 0.0, smoothstep(-band - 6, -band + 6, _out(tri[k][0], tri[k][2])))
			if land:
				var u := func(q: PackedFloat32Array) -> Vector3: return Vector3(q[0], q[1], q[2])
				n = (u.call(tri[1]) - u.call(tri[0])).cross(u.call(tri[2]) - u.call(tri[0])).normalized()
			var parts := [tri]
			if cut and what[t] != 3: parts = _cut(tri)      # 3: a viaduct runs on over the border
			if cut and what[t] == 2: parts = _pave(parts)
			elif cut and band > 40 and maxf(tri[0][1], maxf(tri[1][1], tri[2][1])) < 0.02 and absf(tri[0][3] - paved.r) + absf(tri[0][4] - paved.g) + absf(tri[0][5] - paved.b) < 0.08: parts = _mown(parts)
			for part in parts:
				var up := n
				if cut and band > 40 and what[t] == 2 and part.all(func(q): return q[1] == 0.0): up = Vector3.UP * signf(n.y)
				for i in range(1, part.size() - 1):
					for q: PackedFloat32Array in [part[0], part[i + 1], part[i]]:   # Godot's front faces run clockwise
						st.set_normal(up)
						st.set_color(Color(q[3], q[4], q[5]))
						st.set_uv(Vector2(q[6], q[7]))
						st.set_uv2(_uv2(q[8]))
						st.add_vertex(Vector3(q[0], q[1], q[2]))
	st.index()
	var done := st.commit()
	if done.get_surface_count() == 0: done = ArrayMesh.new()   # all of it lay past the border
	else:   # triangles without area and exact copies are invisible work (tools/clean_models.gd)
		var r: Dictionary = load("res://models/_c.gd").clean(done)
		if r.removed: done = r.mesh
	ResourceSaver.save(done, to, ResourceSaver.FLAG_COMPRESS)

## Open country near the border becomes part of the town: paved.
func _pave(parts: Array) -> Array:
	var all := []
	for p in parts:
		var d: Array = p.map(func(q): return _out(q[0], q[2]) + band)
		for side in _split(p, d):
			if side.is_empty(): continue
			var mid := 0.0
			for q in side: mid += _out(q[0], q[2])
			if mid / side.size() > -band and not (band > 40 and Vector2(side[0][0] - 65.6, side[0][2] + 9.6).length() < 25):   # not the park of Rome
				for piece in ([side] if band < 40 else _meadow(side)):
					if band > 40 and _lawn(piece) > 0:   # nor its airport
						all.append(piece)
						continue
					if paved.g < paved.r * 1.2 and piece[0][8] >= 21 * PANE and piece[0][8] < 22 * PANE:      # a lawn laid by tools/town_ground.py; paved, it would leave a green line round it
						all.append(piece)
						continue
					if piece[0][8] >= 22 * PANE and piece[0][8] < 23 * PANE:      # a trodden path of Bad Gastein: tread() in tools/outskirts.py
						all.append(piece)
						continue
					for q in piece:
						q[3] = paved.r; q[4] = paved.g; q[5] = paved.b
						if band > 40 and q[1] < 0.13 and absf(q[0] - river.x - river.amp * sin((q[2] + river.phase) * river.freq)) > river.half + 0.5: q[1] = 0.0   # small waves and the old river bank of the open country look like cracks in the paving
					all.append(piece)
			else: all.append(side)
	return all

## The meadow of Rome's airport: how far inside its round corners, < 0 outside.
func _in_meadow(q: PackedFloat32Array) -> float:
	const ROUND := 7.0
	var x := absf(q[0] + 161.0) - 60.0 + ROUND      # west of the terminal's front
	var z := absf(q[2] - 6.0) - 47.0 + ROUND
	return ROUND - Vector2(maxf(x, 0), maxf(z, 0)).length() - minf(maxf(x, z), 0)

func _lawn(p: Array) -> float: return p.reduce(func(sum, q): return sum + _in_meadow(q), 0.0)

## Cut along the edge of the meadow, small enough to follow its corner.
func _meadow(p: Array) -> Array:
	var d := p.map(_in_meadow)
	var size := 0.0
	for i in p.size(): size = maxf(size, Vector2(p[i][0] - p[(i + 1) % p.size()][0], p[i][2] - p[(i + 1) % p.size()][2]).length())
	if d.min() > size or d.max() < -size: return [p]
	if size < 2.5: return _split(p, d).filter(func(q): return q.size() > 2)
	var all := []
	for i in range(1, p.size() - 1):
		var t := [p[0], p[i], p[i + 1]]
		var m := []
		for k in 3:
			var q: PackedFloat32Array = t[k].duplicate()
			for c in 3: q[c] = (t[k][c] + t[(k + 1) % 3][c]) / 2
			m.append(q)
		for q in [[t[0], m[0], m[2]], [m[0], t[1], m[1]], [m[2], m[1], t[2]], [m[0], m[1], m[2]]]: all.append_array(_meadow(q.map(func(c): return c.duplicate())))
	return all

## The paving of the town stops at the meadow.
func _mown(parts: Array) -> Array:
	var all := []
	for p in parts:
		if p.is_empty(): continue
		for piece in _meadow(p):
			if _lawn(piece) > 0:
				for q in piece: q[3] = 0.576; q[4] = 0.773; q[5] = 0.325
			all.append(piece)
	return all

## Both halves of a flat piece; d = on which side its corners are.
func _split(p: Array, d: Array) -> Array:
	if d.min() >= -0.0005: return [p]
	if d.max() <= 0.0005: return [p]
	var one: Array[PackedFloat32Array] = []
	var two: Array[PackedFloat32Array] = []
	for i in p.size():
		var j := (i + 1) % p.size()
		if d[i] <= 0: one.append(p[i].duplicate())
		if d[i] >= 0: two.append(p[i].duplicate())
		if (d[i] < 0 and d[j] > 0) or (d[i] > 0 and d[j] < 0):
			var k: float = d[i] / (d[i] - d[j])
			var q: PackedFloat32Array = p[i].duplicate()
			for c in 3: q[c] = lerpf(p[i][c], p[j][c], k)
			one.append(q)
			two.append(q.duplicate())
	return [one, two]

## What is left of a triangle inside the border. Large ones close to it are split first, so they follow the curve.
func _cut(tri: Array[PackedFloat32Array]) -> Array:
	var d := tri.map(func(q): return _out(q[0], q[2]))
	var most: float = d.max()
	var size := 0.0
	for i in 3: size = maxf(size, Vector2(tri[i][0], tri[i][2]).distance_to(Vector2(tri[(i + 1) % 3][0], tri[(i + 1) % 3][2])))
	if most < 0 and most < -size * 0.6: return [tri]
	if minf(tri[0][1], minf(tri[1][1], tri[2][1])) >= 0.6: return [] if d.min() >= 0 else [tri]
	if d.min() > size * 1.5: return []
	if size > 2.5:
		var m: Array[PackedFloat32Array] = []
		for i in 3:
			var p := tri[i].duplicate()
			for c in 3: p[c] = (tri[i][c] + tri[(i + 1) % 3][c]) / 2
			m.append(p)
		var all := []
		for q in [[tri[0], m[0], m[2]], [m[0], tri[1], m[1]], [m[2], m[1], tri[2]], [m[0], m[1], m[2]]]:
			var t: Array[PackedFloat32Array] = []
			t.assign(q)
			all.append_array(_cut(t))
		return all
	if d.min() >= 0: return []
	return [_clip(tri, d)] if most > 0 else [tri]

func _clip(tri: Array[PackedFloat32Array], d: Array) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i in 3:
		var j := (i + 1) % 3
		if d[i] < 0: out.append(tri[i])
		if (d[i] < 0) != (d[j] < 0):
			var p := tri[i].duplicate()
			var k: float = d[i] / (d[i] - d[j])
			for c in 3: p[c] = lerpf(tri[i][c], tri[j][c], k)
			out.append(p)
	return out

func _lamps(from: String, to: String, w: int, h: int) -> void:
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes(from))
	img.convert(Image.FORMAT_RGBH)
	ResourceSaver.save(img, to, ResourceSaver.FLAG_COMPRESS)
