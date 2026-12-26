# Works out every way people walk: from the gates of the town to the sights, from sight to sight, to the bus stops, and the
# errands of the locals. Runs after tools/queues.py, because nobody walks through a waiting line.
# tools/ is hidden from Godot, so copy this file to models/_r.gd first, then:
# godot --headless --path . --script res://models/_r.gd -- <city> [city ...]
# then: python tools/queues.py join <city> [city ...]
# which adds to data/<city>.json: "ways" ("from>to" -> two or three lines of x, z, x, z, ...) and "errands" (the same, a list);
# the walks of the famous guest in "vip" are led round the waiting lines.
# With streets:<city> it finds the ways by the crossings of tools/crossings.py and adds them to data/<city>_streets.json, see tools/crossings.py.
# Names: g:<gate> t:<sight>, where people join its line, x:<sight>, its way out, s:<stop>
extends SceneTree

const DOORS := preload("res://scripts/doors.gd")

var W: int; var H: int; var S: float; var X0: float; var Z0: float
var ok: PackedByteArray
var star := AStarGrid2D.new()

func cell(x: float, z: float) -> Vector2i: return Vector2i(floori((x - X0) / S), floori((z - Z0) / S))
func mid(c: Vector2i) -> Vector2: return Vector2(X0 + (c.x + 0.5) * S, Z0 + (c.y + 0.5) * S)
func kind(c: Vector2i) -> int: return ok[c.y * W + c.x] if c.x >= 0 and c.y >= 0 and c.x < W and c.y < H else 0

func near(p: Vector2) -> Vector2i:
	var o := cell(p.x, p.y)
	var best := Vector2i(-1, -1)
	var far := 1e9
	for j in range(-24, 25):
		for i in range(-24, 25):
			var c := o + Vector2i(i, j)
			var k := kind(c)
			if k == 0 or k == 3: continue
			var d := mid(c).distance_to(p) + (0.2 if k == 1 else 0.0)
			if d < far: far = d; best = c
	return best

func open(a: Vector2, b: Vector2, least: int) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for i in n + 1:
		if kind(cell(lerpf(a.x, b.x, float(i) / maxi(1, n)), lerpf(a.y, b.y, float(i) / maxi(1, n)))) < least: return false
	return true

## The way from one place to another, straightened where nothing is in between; comfortable stretches stay comfortable.
func way(from: Vector2, to: Vector2) -> Array:
	var a := near(from)
	var b := near(to)
	if a.x < 0 or b.x < 0: return []
	var c := star.get_id_path(a, b)
	if c.is_empty(): return []
	var out := [snappedf(from.x, 0.01), snappedf(from.y, 0.01)]
	var i := 0
	while i < c.size() - 1:
		var j := i + 1
		var least := 2
		for q in range(i + 1, mini(c.size(), i + 60)):
			least = mini(least, mini(kind(c[q]), kind(c[i])))
			if open(mid(c[i]), mid(c[q]), least): j = q
			elif q - j > 8: break
		var p := mid(c[j]) if j < c.size() - 1 else to
		out.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
		i = j
	return out

## Weights of the ground; seed > 0 makes some stretches less liked, so not everybody takes the same side of the street.
func lay(sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 7919 + 5
	var taste := PackedFloat32Array()
	for i in 4096: taste.append(1.5 if sd and r.randf() < 0.5 else 1.0)
	for j in H:
		for i in W:
			var k := ok[j * W + i]
			var id := Vector2i(i, j)
			if k == 0:
				if sd == 0: star.set_point_solid(id)
				continue
			star.set_point_weight_scale(id, (2.4 if k == 3 else 1.5 if k == 1 else 1.0) * taste[((j / 36) * 61 + i / 36) % 4096])

func _init() -> void:
	for city in OS.get_cmdline_user_args():
		if city.begins_with("streets:"): _streets(city.substr(8))
		else: _city(city)
	quit()

func _make_star() -> void:
	star = AStarGrid2D.new()
	star.region = Rect2i(0, 0, W, H)
	star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	star.update()

func _city(city: String) -> void:
	var file := "res://data/%s.json" % city
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	W = int(D.grid.W); H = int(D.grid.H); S = D.grid.S; X0 = D.grid.X0; Z0 = D.grid.Z0
	ok = FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % city).slice(0, W * H)
	_make_star()
	for d in D.transit:   # the ways of the station, the airport and the car park start in front of their doors, never across the road
		if d.kind == "falls": continue
		var c := near(DOORS.front(d))
		if c.x >= 0: D.starts[d.node] = [[snappedf(mid(c).x, 0.001), snappedf(mid(c).y, 0.001)]]
	var at := {}
	for id in D.sites:
		at["t:" + id] = v(D.sites[id].tail)
		at["x:" + id] = v(D.sites[id].stages[1].exit)
	for s in D.bus.stops:
		at["s:" + s.id] = v(s.stand)
		if s.hub != null and not D.starts.has(s.hub): D.starts[s.hub] = [s.stand]
	var want := []
	for a in D.sites:
		for b in D.sites:
			if a != b: want.append(["x:" + a, "t:" + b])
			if a < b: want.append(["t:" + a, "t:" + b])
		for g in D.starts:
			want.append(["g:" + g, "t:" + a])
			want.append(["g:" + g, "x:" + a])
		if at.has("s:" + a):
			want.append(["s:" + a, "t:" + a])
			want.append(["s:" + a, "x:" + a])
	for s in D.bus.stops: if s.hub != null and D.starts.has(s.hub): want.append(["g:" + s.hub, "s:" + s.id])
	# the stations of the loop: from the lift of each one to the sights and gates round it (scripts/metro.gd)
	var line: Dictionary = D.extras.get("metro", {})
	var open_ := {}
	for k in line.get("stops", []).size():
		var m := "s:m%d" % k
		var foot := lift_foot(line, k)
		if open_.is_empty(): open_ = _reached(near(v(D.starts.values()[0][0])))
		at[m] = Vector2.INF
		for j in range(-30, 31): for i in range(-30, 31):
			var c := cell(foot.x, foot.y) + Vector2i(i, j)
			if open_.has(c) and mid(c).distance_to(foot) < at[m].distance_to(foot): at[m] = mid(c)
		print("station ", k, ": ", snappedf(at[m].distance_to(foot), 0.1), " m from the lift to the pavement")
		if at[m].distance_to(foot) > 4: continue
		for a in D.sites:
			if at["t:" + a].distance_to(at[m]) > STATION: continue
			want.append([m, "t:" + a])
			want.append([m, "x:" + a])
		for g in D.starts: if v(D.starts[g][0]).distance_to(at[m]) < STATION: want.append(["g:" + g, m])
	var ways := {}
	var errands := []
	var none := []
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for k in 2:
		lay(k)
		for q in want:
			var from: Vector2 = v(D.starts[q[0].substr(2)][k % D.starts[q[0].substr(2)].size()]) if q[0].begins_with("g:") else at[q[0]]
			var w := way(from, at[q[1]])
			var key: String = q[0] + ">" + q[1]
			if w.is_empty(): none.append(key)
			else: ways.get_or_add(key, []).append(w)
		# from door to door, and now and then out of town
		var gates: Array = D.starts.keys().filter(func(g): return g.begins_with("gate"))
		for i in clampi(D.doors.size() / 4, 26, 90):
			var a := v(D.doors[r.randi() % D.doors.size()])
			var b := v(D.doors[r.randi() % D.doors.size()]) if i % 3 else v(D.starts[gates[r.randi() % gates.size()]][k])
			if a.distance_to(b) < 25: continue
			var w := way(a, b)
			if not w.is_empty(): errands.append(w)
	# the famous guest's walks were made before the waiting lines: lead them round where a line is in the way now
	lay(0)
	for walk in D.vip.walks: for i in walk.size(): walk[i] = _around(walk[i], D.sites)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://tools/raw/%s/ways.json" % city), FileAccess.WRITE)
	f.store_string(JSON.stringify({"ways": ways, "errands": errands, "starts": D.starts, "vip": D.vip}, "", false))
	print(city, " ways ", ways.size(), " errands ", errands.size(), " missing ", none)

## The same walk (a list of [x, y, z]), with a way round wherever it would cut across a waiting line.
func _around(walk: Array, sites: Dictionary) -> Array:
	var out := [walk[0]]
	var i := 1
	while i < walk.size():
		var a := Vector2(out[-1][0], out[-1][2])
		if _cuts(a, Vector2(walk[i][0], walk[i][2]), sites):
			i = mini(i + 1, walk.size() - 1)   # not back to a point behind the line, on to the one after it
			var w := way(a, Vector2(walk[i][0], walk[i][2]))
			for k in range(2, w.size() - 2, 2): out.append([w[k], walk[i][1], w[k + 1]])
		out.append(walk[i])
		i += 1
	return out

func _cuts(a: Vector2, b: Vector2, sites: Dictionary) -> bool:
	for id in sites:
		var s: Array = sites[id].slots
		for i in range(1, s.size()):
			if Geometry2D.segment_intersects_segment(a, b, v(s[i - 1]), v(s[i])) != null: return true
	return false

func v(a: Array) -> Vector2: return Vector2(a[0], a[1])

## The ground people can walk to from here; a carriageway is crossed only at a crossing.
func _reached(from: Vector2i) -> Dictionary:
	var out := {}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if out.has(c) or kind(c) == 0: continue
		out[c] = true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: todo.append(c + d)
	return out

const STATION := 55.0      # nobody walks further than this to a station

## Where the lift of a station stands (buildMetro() in tools/web/js/metro.js: so far to the side, 4.05 back along the line)
func lift_foot(line: Dictionary, k: int) -> Vector2:
	var n: int = line.pts.size() / 2
	var p := func(i: int) -> Vector2: return Vector2(line.pts[(i % n) * 2], line.pts[(i % n) * 2 + 1])
	var i := int(line.stops[k][0])
	var u: Vector2 = (p.call(i + 1) - p.call(i)).normalized()
	return p.call(i) + Vector2(u.y, -u.x) * line.stops[k][2] * line.stops[k][1] - u * 4.05

# ---- the ways by the new crossings ----
## Its crossings are planned by tools/crossings.py, which writes data/<city>_streets.json. Here people learn their new ways.
func _streets(city: String) -> void:
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	var file := "res://data/%s_streets.json" % city
	var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	W = int(D.grid.W); H = int(D.grid.H); S = D.grid.S; X0 = D.grid.X0; Z0 = D.grid.Z0
	ok = FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % city).slice(0, W * H)
	_fill(T.cells, 0)
	_fill(T.paved, 1)
	for q in T.stripes: _fill(q, 3)
	_make_star()
	lay(0)
	var ways := {}
	var none := []
	for key in D.ways:
		ways[key] = D.ways[key].map(_again)
		if [] in ways[key]: none.append(key)
	var errands: Array = D.errands.map(_again)
	for tour in D.vip.walks:
		for walk: Array in tour:
			for i in range(walk.size() - 1, 0, -1):
				var a := Vector2(walk[i - 1][0], walk[i - 1][2])
				var b := Vector2(walk[i][0], walk[i][2])
				if near(a).distance_to(cell(a.x, a.y)) > 3 or near(b).distance_to(cell(b.x, b.y)) > 3 or open(a, b, 1): continue   # on the grounds of a sight there is no map
				var w := way(a, b)
				for k in range(w.size() - 4, 0, -2): walk.insert(i, [w[k], walk[i - 1][1], w[k + 1]])
	T.ways = ways
	T.errands = errands.filter(func(w): return not w.is_empty())
	T.vip = D.vip
	_bridge(D, T, ways)
	var f := FileAccess.open(ProjectSettings.globalize_path(file), FileAccess.WRITE)
	f.store_string(JSON.stringify(T, "", false))
	print("no way: ", none, ", errands without a way: ", errands.count([]))

## Over the round footbridge: strolls from door to door ("climbs"), and the ways between places it is no long way round for ("over"), as x, y, z, x, y, z, ...
func _bridge(D: Dictionary, T: Dictionary, ways: Dictionary) -> void:
	var g: Dictionary = D.extras.get("ring", {})
	if g.is_empty(): return
	var ups: Array = g.ups
	var foot := func(k: int) -> Vector2: return Vector2(ups[k][0][0], ups[k][0][2])
	for k in ups.size(): print("stairs ", k, " end ", snappedf(mid(near(foot.call(k))).distance_to(foot.call(k)), 0.1), " m from the pavement")
	var over := func(from: Vector2, a: int, b: int, to: Vector2) -> Array:
		var one := way(from, foot.call(a))
		var two := way(foot.call(b), to)
		if one.is_empty() or two.is_empty(): return []
		var out := []
		for i in range(0, one.size() - 2, 2): out.append_array([one[i], 0.12, one[i + 1]])
		for p in ups[a]: out.append_array(p)
		var u := atan2(ups[a][-1][2] - g.z, ups[a][-1][0] - g.x)
		var turn := wrapf(atan2(ups[b][-1][2] - g.z, ups[b][-1][0] - g.x) - u, -PI, PI)
		var n := ceili(absf(turn) / 0.14)
		for i in range(1, n): out.append_array([snappedf(g.x + cos(u + turn * i / n) * g.r, 0.01), g.y, snappedf(g.z + sin(u + turn * i / n) * g.r, 0.01)])
		for i in range(ups[b].size() - 1, -1, -1): out.append_array(ups[b][i])
		for i in range(2, two.size(), 2): out.append_array([two[i], 0.12, two[i + 1]])
		return out
	var long := func(w: Array, each: int) -> float:
		var l := 0.0
		for i in range(each, w.size(), each): l += Vector2(w[i] - w[i - each], w[i + each - 1] - w[i - 1]).length()
		return l
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var doors: Array = D.doors.duplicate()
	doors.sort_custom(func(p, q): return v(p).distance_to(Vector2(g.x, g.z)) < v(q).distance_to(Vector2(g.x, g.z)))
	doors = doors.slice(0, 8)
	T.climbs = []
	T.over = {}
	for a in ups.size(): for b in ups.size(): if a != b:
		for i in 4:
			var w: Array = over.call(v(doors[r.randi() % doors.size()]), a, b, v(doors[r.randi() % doors.size()]))
			if not w.is_empty(): T.climbs.append(w)
	for key: String in ways:
		var w: Array = ways[key][0]
		if w.is_empty() or not range(0, w.size(), 2).any(func(i): return Vector2(w[i] - g.x, w[i + 1] - g.z).length() < 26): continue
		var best := []
		for a in ups.size(): for b in ups.size(): if a != b:
			var o: Array = over.call(Vector2(w[0], w[1]), a, b, Vector2(w[-2], w[-1]))
			if not o.is_empty() and (best.is_empty() or long.call(o, 3) < long.call(best, 3)): best = o
		if not best.is_empty() and long.call(best, 3) < long.call(w, 2) * 1.2: T.over[key] = best
	print("over the footbridge: ", T.climbs.size(), " strolls, ", T.over.size(), " ways")

func _fill(runs: Array, what: int) -> void:
	for i in range(0, runs.size(), 2):
		for k in int(runs[i + 1]): ok[int(runs[i]) + k] = what

## The same way as before, by the crossings that are left.
func _again(w: Array) -> Array:
	var a := Vector2(w[0], w[1])
	var b := Vector2(w[-2], w[-1])
	for i in range(2, w.size(), 2):
		if not open(Vector2(w[i - 2], w[i - 1]), Vector2(w[i], w[i + 1]), 1): return way(a, b)
	return w
