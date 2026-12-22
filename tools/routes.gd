# Works out every way people walk: from the gates of the town to the sights, from sight to sight, to the bus stops, and the
# errands of the locals. Runs after tools/queues.py, because nobody walks through a waiting line.
# tools/ is hidden from Godot, so copy this file to models/_r.gd first, then:
# godot --headless --path . --script res://models/_r.gd -- <city> [city ...]
# then: python tools/queues.py join <city> [city ...]
# which adds to data/<city>.json: "ways" ("from>to" -> two or three lines of x, z, x, z, ...) and "errands" (the same, a list);
# the walks of the famous guest in "vip" are led round the waiting lines.
# With test:<city> it writes data/<city>_test.json instead: what is different in the test city, with fewer crossings (_thin_out).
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
		if city.begins_with("test:"): _test_city(city.substr(5))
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
		for i in 26:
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

# ---- the test city ----
const ROUND := 80.0     # metres people may have to walk to another crossing where one is taken away

const TIP := 1.05        # metres between people and the middle of a car that turns

## Fewer crossings: one for each stretch of street instead of one at each end, and none where the next is just round the corner.
func _test_city(city: String) -> void:
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % city))
	W = int(D.grid.W); H = int(D.grid.H); S = D.grid.S; X0 = D.grid.X0; Z0 = D.grid.Z0
	var raw := FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % city)
	ok = raw.slice(0, W * H)
	var zeb := raw.slice(W * H)
	var cells := {}
	for i in zeb.size(): if zeb[i]: cells.get_or_add(int(zeb[i]), []).append(i)
	# nobody stands on the tip of a corner that cars cut
	var tips := []
	for q in D.traffic.paths:
		if not q.has("node"): continue
		var line := []       # the turn with the streets before and after it, a point every 0.2 m
		for w in [D.traffic.paths[int(q.from)], q, D.traffic.paths[int(q.to)]]:
			for i in range(1, w.pts.size()):
				var n := maxi(1, roundi(v(w.pts[i - 1]).distance_to(v(w.pts[i])) / 0.2))
				for k in n: line.append(v(w.pts[i - 1]).lerp(v(w.pts[i]), float(k) / n))
		for i in range(6, line.size() - 6):
			var p: Vector2 = (line[i - 6] + line[i + 6]) / 2    # both axles follow the lane, the middle cuts the corner
			if line[i].distance_to(p) < 0.04: continue
			for y in range(-6, 7):
				for x in range(-6, 7):
					var c := cell(p.x, p.y) + Vector2i(x, y)
					if kind(c) == 0 or zeb[c.y * W + c.x] or mid(c).distance_to(p) > TIP: continue
					ok[c.y * W + c.x] = 0
					tips.append(c.y * W + c.x)
	tips.sort()
	print("cells on tips: ", tips.size())
	var used := {}
	for z in cells: used[z] = 0
	var all := []
	for k in D.ways: all.append_array(D.ways[k])
	all.append_array(D.errands)
	for w in all:
		var seen := {}
		for i in range(2, w.size(), 2):
			var a := Vector2(w[i - 2], w[i - 1])
			var b := Vector2(w[i], w[i + 1])
			var n := maxi(1, ceili(a.distance_to(b) / 0.2))
			for k in n:
				var c := cell(lerpf(a.x, b.x, float(k) / n), lerpf(a.y, b.y, float(k) / n))
				if c.x >= 0 and c.y >= 0 and c.x < W and c.y < H and zeb[c.y * W + c.x]: seen[int(zeb[c.y * W + c.x])] = true
		for z in seen: used[z] += 1
	# take them away one by one, the least used first, as long as the way round is short
	_make_star()
	lay(0)
	var gone := []
	var order := cells.keys()
	order.sort_custom(func(a, b): return used[a] < used[b])
	for z: int in order:
		var ends := _ends(cells[z])
		for i in cells[z]: star.set_point_solid(Vector2i(i % W, i / W))
		var c := star.get_id_path(ends[0], ends[1]) if ends.size() == 2 else ([] as Array[Vector2i])
		var l := 0.0
		for i in range(1, c.size()): l += Vector2(c[i]).distance_to(Vector2(c[i - 1])) * S
		if not c.is_empty() and l < ROUND:
			gone.append(z - 1)
			for i in cells[z]: ok[i] = 0
		else:
			for i in cells[z]: if ok[i]: star.set_point_solid(Vector2i(i % W, i / W), false)
	print(city, ": ", cells.size(), " crossings, ", gone.size(), " taken away, unused ones: ", used.values().count(0))
	var ways := {}
	var none := 0
	for key in D.ways:
		ways[key] = []
		for k in D.ways[key].size():
			ways[key].append(_again(D.ways[key][k]))
			if ways[key][-1].is_empty(): none += 1
	var errands: Array = D.errands.map(_again)
	for tour in D.vip.walks:
		for walk: Array in tour:
			var i := walk.size() - 1
			while i > 0:
				var a := Vector2(walk[i - 1][0], walk[i - 1][2])
				var b := Vector2(walk[i][0], walk[i][2])
				if _over(a, b, zeb, gone):
					var w := way(a, b)
					for k in range(w.size() - 4, 0, -2): walk.insert(i, [w[k], walk[i - 1][1], w[k + 1]])
				i -= 1
	var runs := []        # the cells of the crossings that are gone: first one, how many
	var bare := []        # the middle of each: there the stripes come off (Roads.strip)
	for z in gone:
		var c := Vector2.ZERO
		for i: int in cells[z + 1]: c += mid(Vector2i(i % W, i / W)) / cells[z + 1].size()
		bare.append_array([snappedf(c.x, 0.01), snappedf(c.y, 0.01)])
		for i: int in cells[z + 1]:
			if runs.size() and runs[-1] + runs[-2] == i: runs[-1] += 1
			else: runs.append_array([i, 1])
	for i: int in tips:
		if runs[-1] + runs[-2] == i: runs[-1] += 1
		else: runs.append_array([i, 1])
	gone.sort()
	var f := FileAccess.open(ProjectSettings.globalize_path("res://data/%s_test.json" % city), FileAccess.WRITE)
	f.store_string(JSON.stringify({"gone": gone, "bare": bare, "cells": runs, "ways": ways, "errands": errands, "vip": D.vip}, "", false))
	print("no way: ", none, ", errands without a way: ", errands.count([]))

## The same way as before, by the crossings that are left.
func _again(w: Array) -> Array:
	var a := Vector2(w[0], w[1])
	var b := Vector2(w[-2], w[-1])
	for i in range(2, w.size(), 2):
		if not open(Vector2(w[i - 2], w[i - 1]), Vector2(w[i], w[i + 1]), 1): return way(a, b)
	return w

func _over(a: Vector2, b: Vector2, zeb: PackedByteArray, gone: Array) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.2))
	for k in n + 1:
		var c := cell(lerpf(a.x, b.x, float(k) / n), lerpf(a.y, b.y, float(k) / n))
		if zeb[c.y * W + c.x] and int(zeb[c.y * W + c.x]) - 1 in gone: return true
	return false

## The pavement on either side of a crossing.
func _ends(list: Array) -> Array:
	var mine := {}
	var c := Vector2.ZERO
	for i in list:
		mine[i] = true
		c += Vector2(i % W, i / W) / list.size()
	var a := Vector2.ZERO
	var edge := []
	for i in list:
		for d in [1, -1, W, -W]:
			if ok[i + d] and not mine.has(i + d): edge.append(Vector2i((i + d) % W, (i + d) / W))
	if edge.is_empty(): return []
	a = Vector2(edge[0]) - c
	var one: Array = edge.filter(func(e): return (Vector2(e) - c).dot(a) > 0)
	var two: Array = edge.filter(func(e): return (Vector2(e) - c).dot(a) < 0)
	return [one[one.size() / 2], two[two.size() / 2]] if two.size() else []
