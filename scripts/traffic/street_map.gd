class_name StreetMap extends RefCounted
## All lanes, turns and roundabouts of the city, read once from data/<city>.json. Nothing moves in here.

var ways: Array[Way] = []           # lanes and turns, as numbered in the file
var lanes := {}                     # "a>b" -> the lane from junction a to b
var turns := {}                     # "i>j" -> the turn from lane number i into j
var out := {}                       # junction -> lanes that begin there
var into := {}                      # junction -> lanes that end there
var in_ring := {}                   # junction -> turns that come off a roundabout
var deg := {}                       # junction -> how many streets meet there
var gates: Array[String] = []       # where cars come from and go to
var forks: Array[String] = []       # junctions with more than two streets
var circles := []                   # roundabouts: {ways, cars} = its lanes and turns, and how many cars may be in it
var metres := 0.0                   # of all lanes together

func load_streets(D: Dictionary) -> void:
	deg = D.deg
	var joined := _join(D.paths)
	for q in D.paths:
		var w := Way.new()
		w.i = ways.size()
		ways.append(w)
		w.pts = joined[w.i]
		w.cum.append(0)
		for i in range(1, w.pts.size()): w.cum.append(w.cum[-1] + w.pts[i].distance_to(w.pts[i - 1]))
		w.length = w.cum[-1]
		_find_tracks(w)
		w.zebras = q.zebras.filter(func(z): return not Crossings.is_gone(int(z[0])))
		w.zebras.sort_custom(func(a, b): return a[1] < b[1])   # in driving order
		if q.has("node"):
			w.node = q.node
			w.bend = q.bend
			for c in q.clash: w.clash[int(c)] = true
		else:
			w.a = q.a; w.b = q.b; w.ring = q.ring; w.outer = q.outer; w.street = q.street
			lanes[w.a + ">" + w.b] = w
			if not out.has(w.a): out[w.a] = []
			out[w.a].append(w)
	for w in ways:
		if w.node == "": continue
		w.from = ways[int(D.paths[w.i].from)]
		w.to = ways[int(D.paths[w.i].to)]
		w.from.turns.append(w)
		if not into.has(w.node): into[w.node] = []
		if not w.from in into[w.node]: into[w.node].append(w.from)
		turns["%d>%d" % [w.from.i, w.to.i]] = w
		if w.from.ring: in_ring.get_or_add(w.node, []).append(w)
	_find_circles()
	for w in ways: if w.node == "": metres += w.length
	for n: String in deg:
		if n.begins_with("far"): gates.append(n)
		if deg[n] > 2: forks.append(n)

## Where two streets meet in a bend, the lane on the inside ends behind the start of the next one and the lane on the
## outside before it. Both are bent to a point in the middle, so that nobody has to jump or turn back.
func _join(paths: Array) -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	for q in paths:
		var line := PackedVector2Array()
		for p in q.pts: line.append(Vector2(p[0], p[1]))
		all.append(line)
	for i in paths.size():
		var q: Dictionary = paths[i]
		if q.has("node") or int(deg.get(q.b, 0)) != 2: continue
		for j in paths.size():
			var o: Dictionary = paths[j]
			if o.has("node") or o.a != q.b or o.b == q.a: continue
			var last := all[i][-1]
			var first := all[j][0]
			var mid := (last + first) / 2
			for k in all[i].size(): all[i][k] += (mid - last) * (1 - smoothstep(0, 5, all[i][k].distance_to(last)))
			for k in all[j].size(): all[j][k] += (mid - first) * (1 - smoothstep(0, 5, all[j][k].distance_to(first)))
			var n := mini(6, mini(all[i].size(), all[j].size()) - 1)   # and the bend itself gets round
			var from := all[i].size() - 1 - n
			var bend := all[i].slice(from) + all[j].slice(1, n + 1)
			for pass_ in 10:
				var old := bend.duplicate()
				for k in range(1, bend.size() - 1): bend[k] = (old[k - 1] + old[k] * 2 + old[k + 1]) / 4
			for k in n + 1:
				all[i][from + k] = bend[k]
				all[j][k] = bend[n + k]
	return all

func _find_tracks(w: Way) -> void:
	for d in Game.data.get("transit", []):
		if not d.has("line"): continue
		var on := -1
		for i in w.pts.size():
			var near: bool = absf(w.pts[i].x - d.line.x) < 3.8
			if near and on < 0: on = i
			if on >= 0 and (not near or i == w.pts.size() - 1):
				w.tracks.append([w.cum[on], w.cum[i], w.pts[(on + i) / 2]])
				on = -1

## Roundabouts, and how many cars each can take without grinding to a halt.
func _find_circles() -> void:
	for w in ways:
		if not w.ring or w.circle >= 0: continue
		var q := {"ways": [] as Array[Way], "cars": 0}
		var l := 0.0
		var at_ := w
		while at_ and at_.circle < 0:
			at_.circle = circles.size()
			q.ways.append(at_)
			l += at_.length
			var on: Way = null
			for t in at_.turns:
				if not t.to.ring: continue
				t.circle = circles.size()
				q.ways.append(t)
				l += t.length
				on = t.to
			at_ = on
		q.cars = maxi(2, int(l / 7.0))
		circles.append(q)

## Who gives way to whom: whoever is on the main road goes first where there are signs (see roads.gd), otherwise as in the German road traffic regulations (StVO): right before left
## (§ 8), and whoever turns left lets oncoming traffic pass (§ 9). The roundabout has its own rule in Junctions.may_enter().
func find_right_of_way(roads: Roads) -> void:
	for t in ways:
		if t.node == "" or t.from.ring: continue
		var f := t.from.pts
		var to := t.to.pts
		var a := (f[-1] - f[-2]).normalized()
		var right := Vector2(-a.y, a.x)
		t.left = (to[1] - to[0]).normalized().dot(right) < -0.75   # a street that only bends a little goes straight on
	for t in ways:
		if t.node == "" or t.from.ring: continue
		var a := (t.from.pts[-1] - t.from.pts[-2]).normalized()
		for w: Way in into[t.node]:
			if w == t.from or w.ring: continue
			var b := (w.pts[-1] - w.pts[-2]).normalized()
			for u in w.turns:
				if not t.clash.has(u.i): continue
				var mine := roads.has_priority(t.node, t.from.a)
				var theirs := roads.has_priority(t.node, w.a)
				if theirs and not mine: t.signed.append(u)
				if a.dot(b) < -0.7:
					if not t.left or u.left: continue
				elif b.dot(Vector2(-a.y, a.x)) >= 0: continue
				t.first.append(u)
				if mine == theirs: t.signed.append(u)   # both on the main road, or both off it: as without signs

## The lanes from junction to junction, with the turns between them.
func segments(ids: Array, loop := false) -> Array[Way]:
	var s: Array[Way] = []
	var n := ids.size()
	for i in (n if loop else n - 1):
		var w: Way = lanes[ids[i] + ">" + ids[(i + 1) % n]]
		s.append(w)
		var nx: String = ids[(i + 2) % n] if loop or i + 2 < n else ""
		if nx != "" and deg[ids[(i + 1) % n]] > 2:
			s.append(turns["%d>%d" % [w.i, lanes[ids[(i + 1) % n] + ">" + nx].i]])
	return s

## Lanes, turns and cars know each other, and what refers to itself in a circle would stay in memory for good.
func forget() -> void:
	for w in ways:
		w.from = null; w.to = null; w.fed_by = null
		w.turns.clear(); w.first.clear(); w.signed.clear(); w.cars.clear()
