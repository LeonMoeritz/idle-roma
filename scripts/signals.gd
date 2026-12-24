class_name Signals extends Node3D
## Traffic lights: a city project. Each junction shows green to one pair of streets after the other.
## Cars ask open() before they turn in; people wait at a crossing while the cars of that street have green.

const LIT := ["#ff3b30", "#ffc629", "#37d15f"]
const WIDE := 6.6           # from pavement to pavement
const DARK := ["#4a1f22", "#4a3d1c", "#1d4028"]

var on := false
var clock := 0.0
var spots := {}             # junction -> {phases, from: {street end: phase}, box: the control it belongs to}
var boxes: Array[Box] = []  # one for each junction, or for two that are too close together for a car to wait in between
var arm_of := {}            # crossing -> [junction, phase]
var posts := []             # [junction, phase, state on show, lens positions, where it stands, the street it is for]
var lens := MultiMesh.new()
var glow := MultiMesh.new()
var check := 0.0
var walkers := []           # [crossing, are people shown green?], two heads each: one on either side of the street
var look := 0.0
var traffic: Traffic
var men := [MultiMesh.new(), MultiMesh.new()]   # the red man who stands, the green man who walks

func setup() -> void:
	var y: Array = Game.data.lightY
	for j in Game.data.signals:
		var q := {"phases": int(j.phases), "from": {}}
		spots[j.node] = q
		for a in j.arms:
			q.from[a.from] = int(a.phase)
			if a.zebra >= 0: arm_of[int(a.zebra)] = [j.node, int(a.phase)]
			if a.post == null: continue
			var b := Basis(Vector3.UP, a.post[2])
			posts.append([j.node, int(a.phase), -1, y.map(func(h): return Relief.up(Vector3(a.post[0], h * Roads.SIZE, a.post[1])) + b.z * 0.17 * Roads.SIZE), b.scaled(Vector3.ONE * Roads.SIZE), a.from])
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 8
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_layer(lens, _front(ball), posts.size() * 3, m)
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/halo.gdshader")
	_layer(glow, QuadMesh.new(), posts.size(), g)
	for i in posts.size():
		for k in 3: lens.set_instance_transform(i * 3 + k, Transform3D(posts[i][4], posts[i][3][k]))
	visible = false

## The poles of the lights for cars, as in the model "lights" (tools/web), but where Game.data.signals has them now.
static func poles() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in Game.data.signals:
		for a in j.arms:
			if a.post == null: continue
			var at := Roads.stand(a.post[2], Vector3(a.post[0], 0, a.post[1]))
			Roads.pole(st, at, 2.03, 0.1, Color("#3c4656"))
			Roads.box(st, at * Transform3D(Basis(), Vector3(0, 2.66, 0)), Vector3(0.5, 1.36, 0.3), Color("#2b333f"))
			Roads.box(st, at * Transform3D(Basis(), Vector3(0, 3.37, 0)), Vector3(0.6, 0.1, 0.42), Color("#3f4a5a"))
	return st.commit()

## Lights for people, on both sides of each crossing: one below the light for the cars, one on a pole across the street.
## They show what people do anyway (see cars_first). ok: (x, z) -> is there room for a pole?
func add_walkers(ok: Callable, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var places := []
	for j in Game.data.signals:
		for a in j.arms:
			if a.zebra < 0 or a.post == null: continue
			var b := Basis(Vector3.UP, a.post[2])
			var here := Vector3(a.post[0], 0, a.post[1])
			var there := Vector3(a.twin[0], 0, a.twin[1]) if a.has("twin") else here - b.x * WIDE
			# each head looks across the street, at whoever is waiting on the other side
			var heads := [Roads.stand(a.post[2] - PI / 2, here)]
			if a.has("twin") or ok.call(there.x, there.z): heads.append(Roads.stand(a.post[2] + PI / 2, there))
			for i in heads.size():
				if i == 1: Roads.pole(st, heads[i], 2.2)
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 1.88, 0.14)), Vector3(0.36, 0.74, 0.2), Color("#2c3440"))
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 0.95, -0.1)), Vector3(0.19, 0.3, 0.13), Color("#f0b71c"))      # the button, on the side of those who wait here
				Roads.box(st, heads[i] * Transform3D(Basis(), Vector3(0, 0.93, -0.17)), Vector3(0.09, 0.09, 0.03), Color("#2c3440"))
				places.append(heads[i])
				walkers.append([int(a.zebra), -1])
	var node := MeshInstance3D.new()
	node.mesh = Relief.lay(st.commit())
	node.material_override = mat
	Plate.still(node)
	add_child(node)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	for k in 2:
		_layer(men[k], _man(k == 1), places.size(), m)
		for i in places.size(): men[k].set_instance_transform(i, Relief.lift(places[i]) * Transform3D(Basis(), Vector3(0, 1.72 if k else 2.04, 0.26)))

## The half of a ball that looks out of its housing: there are hundreds of lights, and the back of each is hidden.
func _front(ball: SphereMesh) -> Mesh:
	var a := ball.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, ix.size(), 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		if (q - p).cross(r - p).length() < 1e-6 or p.z + q.z + r.z < 0: continue
		for k in 3: st.add_vertex(v[ix[t + k]])
	st.index()
	return st.commit()

func _man(walks: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := [[0, 0.1, 0.07, 0.07, 0], [0, 0.02, 0.08, 0.12, 0]]   # head, body: x, y, width, height, lean
	parts += [[-0.04, -0.09, 0.045, 0.14, -0.45], [0.04, -0.09, 0.045, 0.14, 0.45], [0, 0.03, 0.2, 0.035, 0.5]] if walks else [[-0.024, -0.09, 0.04, 0.14, 0], [0.024, -0.09, 0.04, 0.14, 0], [0, 0.055, 0.24, 0.035, 0]]
	for p in parts: Roads.box(st, Transform3D(Basis(Vector3.BACK, p[4]), Vector3(p[0], p[1], 0)), Vector3(p[2], p[3], 0.02), Color.WHITE)
	return st.commit()

func _layer(mm: MultiMesh, mesh: Mesh, n: int, m: Material) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))
	add_child(node)

func show_all(yes: bool) -> void:
	on = yes
	visible = yes

# ---- lights as in a real city ----
# After the German guidelines (RiLSA): all junctions share one cycle, so that green waves can run along the main roads. In it
# the main road has its green at a fixed time; the other streets get theirs only when a car or a button asks for it, and what
# they do not use goes back to the main road. Nobody waits for nothing: when no more cars come, green ends as soon as somebody
# else asks for it, whatever time it is in the cycle. In between come yellow, red for all until the junction is clear, and red with
# yellow. Everything in this little world moves about twice as fast as in a real one, and so the times are half as long.
const CYCLE := 28.0
const COMING := 5.0         # green on the main road goes on while a car gets to the line in so many seconds, so that a platoon stays together,
const GAP := 2.0            # and in the other streets in so many
const ASK := 3.0            # a red light notices a car so many seconds before it gets there
const AMBER := 2.0          # yellow
const CLEAR := 0.8          # red for all: a moment later people have green; with yellow and READY long enough for whoever has just set foot on the crossing
const READY := 0.5          # red with yellow. People have green already, so that who turns sees them on the road
const LATE := 5.0            # ... and so much longer at most for whoever is between two junctions with one control
const BETWEEN := AMBER + CLEAR + READY
const MORE := 3.0           # seconds of green more for a street that is jammed
const EXTRA := 7.0          # ... and for a car that has waited too long already
const LEAST := 5.0          # seconds of green at least
const WAVE := 5.0           # metres per second: the speed the green waves run at

## stages: what has green together, one after the other: [junction, phase], ... Two junctions with no room to wait in between are
## one with a single control, as in a real city: in each of their stages the bit of street in between has green on the way through,
## and whoever would drive towards it has red as long as the second light is red.
class Box:
	var stages: Array[Array] = []
	var at := 0              # the stage now, the one before and the one to come
	var was := 0
	var next := 0
	var step := 2            # 2 green, 1 yellow, 0 red for all, 3 red with yellow
	var t := 0.0             # seconds in this step
	var since: Array[float] = []       # when each stage had green last
	var begin: Array[float] = []       # the green of each stage in the cycle
	var end: Array[float] = []
	var shift := 0.0         # when the cycle starts here
	var inner := []          # two junctions: [junction, phase, the bit of street that leads there from the other one]
	var late := 0.0          # seconds that red for all has waited for somebody in between
	var hold := -99.0        # when people beside the cars got red early, in seconds of this green (see _decide)
	func has(i: int, node: String, phase: int) -> bool: return [node, phase] in stages[i]
	## What gets green with this stage that does not have it now?
	func news(i: int) -> Array: return stages[i].filter(func(e): return not e in stages[at])
	## When does this phase have its green in the cycle? (the main road always in the first stage)
	func green(node: String, phase: int) -> Array:
		for i in stages.size(): if has(i, node, phase): return [begin[i], end[i]]
		return [0.0, 0.0]

func _decide(q: Box, dt: float) -> void:
	q.t += dt
	if q.step != 2:
		if q.step == 0 and q.late < LATE and q.inner.any(func(e): return _leaves(q, e)):      # red for all lasts until the bit of street between two junctions is empty, too
			q.late += dt
			q.t = 0.0
			return
		if q.t < [CLEAR, AMBER, 0, READY][q.step]: return
		q.t -= [CLEAR, AMBER, 0, READY][q.step]
		q.step = [3, 0, 2, 2][q.step]
		if q.step != 3: return
		q.was = q.at
		q.at = q.next
		return
	if q.t < LEAST: return
	# who has waited for a whole red light and still has to let people or oncoming cars pass gets off with this green, not the next one
	var overdue := _any(q, q.at, traffic.overdue.bind(CYCLE * 0.6))
	# people who cross the street they turn into have had their green as well: theirs ends a little before that of the cars, as in a
	# real city, or a dense stream of people never lets one car go. If the green lasts, people get theirs once more after that
	if overdue and q.t - q.hold > EXTRA + LEAST: q.hold = q.t
	elif not overdue and q.t - q.hold > 1.5: q.hold = minf(q.hold, q.t - EXTRA)      # the car is off: no red for everybody
	if q.t < LEAST + EXTRA and overdue: return
	# who asks for another stage? A car is seen a moment before it gets to the line, so that it need not stop if nobody else comes.
	var next := -1
	var button := q.stages[q.at].filter(func(e): return traffic.people_wait(e[0], e[1]))      # what people wait for to turn red
	for i in range(1, q.stages.size()):      # whoever has had red for longest comes first
		var p: int = (q.at + i) % q.stages.size()
		if next >= 0 and q.since[p] >= q.since[next]: continue
		if button.any(func(e): return not e in q.stages[p]) or q.news(p).any(func(e): return traffic.queue(e[0], e[1], ASK)): next = p
	# a short street that is full comes before them, or the junction before it gets stuck, but nobody misses a whole round for it
	for p in q.stages.size():
		if p != q.at and (next < 0 or p == next or clock - q.since[next] < CYCLE * 0.5) and q.news(p).any(func(e): return traffic.spills(e[0], e[1])) and not _any(q, q.at, traffic.spills):
			_change(q, p)
			return
	var used := _any(q, q.at, traffic.queue.bind(COMING if q.at == 0 else GAP, true))
	if next < 0:
		if q.at != 0 and not used: _change(q, 0)
		return
	# green goes on while cars keep coming, in the time of this stage; when it is the turn of another one, or after a gap, it ends
	var u := fposmod(clock - q.shift, CYCLE)
	if used and u >= q.begin[q.at] and u < q.end[q.at]: return
	# a street that is jammed right back to the junction before it gets a little more, at the cost of the next ones
	if used and u >= q.end[q.at] and u < q.end[q.at] + MORE and q.t < MORE + 8 and _any(q, q.at, traffic.spills.bind(40.0)): return
	if used and q.at != 0 and q.t < q.end[q.at] - q.begin[q.at] and not _any(q, 0, traffic.queue.bind(ASK)): return
	_change(q, next)

## Two junctions with one control: whoever is between them came in at green and does not stop at the second light, they clear both.
## Is it the end of green for this second light, with somebody still on their way to it?
func _leaves(q: Box, e: Array) -> bool:
	return q.step < 2 and q.has(q.at, e[0], e[1]) and not q.has(q.next, e[0], e[1]) and (e[2].cars.any(func(c): return c.dwell <= 0) or traffic.holds.get(e[2].a, []).any(func(h): return h[1].to == e[2]))

func _any(q: Box, stage: int, asks: Callable) -> bool:
	for e in q.stages[stage]: if asks.call(e[0], e[1]): return true
	return false

func _change(q: Box, to: int) -> void:
	q.since[q.at] = clock
	q.next = to
	q.step = 1
	q.t = 0.0
	q.late = 0.0
	q.hold = -99.0

func watch(t: Traffic) -> void:
	traffic = t
	for node: String in spots:
		var s: Dictionary = spots[node]
		if s.has("box"): continue
		var q := Box.new()
		var arms = t.roads.arms.get(node)
		var main: int = s.from.get(arms[0], 0) if arms else 0
		if s.has("pair"):
			var o: Dictionary = spots[s.pair]
			arms = arms if arms else t.roads.arms.get(s.pair)
			var here: int = s.from[s.pair]      # the way through
			var there: int = o.from[node]
			var to_there := _towards(node, s.pair)
			var to_here := _towards(s.pair, node)
			q.stages.append([[node, here], [s.pair, there]] + to_there + to_here)
			for p in int(o.phases): if p != there: q.stages.append([[node, here], [s.pair, p]])
			for p in int(s.phases): if p != here: q.stages.append([[node, p], [s.pair, there]])
			o.box = q
			q.inner = [[node, here, traffic.lanes[s.pair + ">" + node]], [s.pair, there, traffic.lanes[node + ">" + s.pair]]]
		else: for i in int(s.phases): q.stages.append([[node, (main + i) % int(s.phases)]])
		s.box = q
		boxes.append(q)
		var n := q.stages.size()
		var green := CYCLE - n * BETWEEN
		var most := green * (0.58 if n == 2 else 0.44) if arms else green / n
		var at := 0.0
		for i in n:
			q.begin.append(at)
			at += most if i == 0 else (green - most) / (n - 1)
			q.end.append(at)
			at += BETWEEN
			q.since.append(clock)
	_plan_waves()

## Streets that lead to one junction of a pair from outside and have green together with the bit of street in between get a phase of
## their own: they may only go when the other junction lets them through as well. (People at them still go by the old one, or they
## would step in front of cars that come through from the other side.)
func _towards(node: String, pair: String) -> Array:
	var s: Dictionary = spots[node]
	var outer: Array = s.from.keys().filter(func(a): return a != pair and s.from[a] == s.from[pair])
	if outer.is_empty(): return []
	for a in outer: s.from[a] = int(s.phases)
	for p in posts: if p[0] == node and p[5] in outer: p[1] = int(s.phases)
	return [[node, int(s.phases)]]

## When the cycle of each junction starts: so that as many cars as possible find green on the next light of a main road, too.
func _plan_waves() -> void:
	var links := {}             # control -> [[other one, green here: begin, end, green there: begin, end, seconds, weight], ...]
	for q in boxes: links[q] = []
	var order: Array[Box] = []
	for chain: Array in traffic.roads.chains:
		for way: Array in [chain, chain.duplicate()]:
			if way != chain: way.reverse()
			var last: Box = null
			var from := []
			var far := 0.0
			for i in way.size():
				if i: far += traffic.lanes[way[i - 1] + ">" + way[i]].length + 6
				var node: String = way[i]
				if not spots.has(node): continue
				var q: Box = spots[node].box
				if not q in order: order.append(q)
				var main: int = q.stages[0].filter(func(e): return e[0] == node)[0][1]
				var green := q.green(node, spots[node].from.get(way[i - 1], main) if i else main)
				if last and last != q:
					var time := far / WAVE
					var weight := 1.0 if way == chain else 0.7        # both ways at once only works by halves: one of them comes first
					links[q].append([last, from[0], from[1], green[0], green[1], time, weight])
					links[last].append([q, green[0], green[1], from[0], from[1], -time, weight])
				last = q
				from = green
				far = 0.0
	for turn in 5:
		for q in order:
			var best := -1.0
			var shift := q.shift
			for s in int(CYCLE):
				var sum := 0.0
				for l in links[q]:
					if turn == 0 and order.find(l[0]) > order.find(q): continue
					sum += l[6] * _overlap(l[0].shift + l[1] + l[5], l[2] - l[1], s + l[3], l[4] - l[3])
				if sum > best + 0.01:
					best = sum
					shift = s
			q.shift = shift
	for q in boxes: if not q in order: q.shift = randf() * CYCLE       # not on a main road

## Seconds that two times of green have in common, each of which comes back in every cycle.
func _overlap(a: float, long_a: float, b: float, long_b: float) -> float:
	var d := fposmod(b - a, CYCLE)
	return maxf(0, minf(long_a, d + long_b) - d) + maxf(0, minf(long_a, d - CYCLE + long_b))

## 0 red, 1 yellow, 2 green, 3 red with yellow. What has green in the next stage as well keeps it all the time.
func state(node: String, phase: int) -> int:
	var q: Box = spots[node].box
	if not q.has(q.at, node, phase): return 0       # (at is the next one from red with yellow on)
	if q.step == 2 or q.has(q.was if q.step == 3 else q.next, node, phase): return 2
	if q.step == 0 and q.late < LATE and q.inner.any(func(e): return e[0] == node and e[1] == phase and _leaves(q, e)): return 1
	return q.step

## May a car that comes from this street turn into the junction?
func open(node: String, from: String) -> bool:
	if not on or not spots.has(node): return true
	var now := state(node, spots[node].from.get(from, 0))
	return now == 2 or now == 1 and spots[node].get("pair", "") == from

## Two junctions so close together that a bus does not fit in between get one control, see Box.
func couple(a: String, b: String) -> void:
	if not spots.has(a) or not spots.has(b) or spots[a].has("pair") or spots[b].has("pair"): return
	spots[a].pair = b
	spots[b].pair = a

## Yellow after green: whoever stands in the junction may clear it.
func clearing(node: String, from: String) -> bool:
	if not on or not spots.has(node) or state(node, spots[node].from.get(from, 0)) != 1: return false
	return spots[node].box.t < AMBER - 0.4      # in time for its front to be over the line before it is red

## Seconds until yellow turns to red for the cars of this street.
func yellow_left(node: String, from: String) -> float:
	return AMBER if spots[node].get("pair", "") == from else maxf(0, AMBER - spots[node].box.t) if state(node, spots[node].from.get(from, 0)) == 1 else 0.0

## Seconds in which cars from this street are sure to get over their line: while it is green, and nearly to the end of yellow.
func lasts(node: String, from: String) -> float:
	if not on or not spots.has(node): return INF
	if not open(node, from): return yellow_left(node, from) - 0.3
	return green_left(node) + AMBER - 0.3

## Seconds for which the green light here is sure to last.
func green_left(node: String) -> float:
	if not on or not spots.has(node): return INF
	var q: Box = spots[node].box
	if q.step != 2: return LEAST if q.step == 3 else 0.0
	var u := fposmod(clock - q.shift, CYCLE)
	return maxf(LEAST - q.t, q.end[q.at] - u if u >= q.begin[q.at] else 0.0)

## Do people have to wait here because the cars of this street have green, or are about to?
func cars_first(crossing: int) -> bool:
	if not on or not arm_of.has(crossing): return false
	var a: Array = arm_of[crossing]
	var q: Box = spots[a[0]].box
	# cars red, people green: all the time, until the cars are about to get green again
	return q.has(q.at, a[0], a[1]) or q.step < 2 and q.has(q.next, a[0], a[1]) or q.step == 2 and q.t - q.hold < EXTRA

func update(dt: float) -> void:
	clock += dt
	check -= dt
	if not on: return
	look += dt
	if look >= 0.2:
		for q in boxes: _decide(q, look)
		look = 0.0
	if check > 0: return
	check = 0.1
	for i in walkers.size():
		var w: Array = walkers[i]
		var go := 0 if cars_first(w[0]) else 1
		if go == w[1]: continue
		w[1] = go
		men[0].set_instance_color(i, Color(DARK[0] if go else LIT[0]))
		men[1].set_instance_color(i, Color(LIT[2] if go else DARK[2]))
	for i in posts.size():
		var p: Array = posts[i]
		var s := state(p[0], p[1])
		if s == p[2]: continue
		p[2] = s
		for k in 3: lens.set_instance_color(i * 3 + k, Color(LIT[k] if k == s or s == 3 and k < 2 else DARK[k]))
		s %= 3
		var c := Color(LIT[s]).srgb_to_linear()
		glow.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * Roads.SIZE), p[3][s]))
		glow.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.9))

## How good the waves are: share of the green of one light that arrives in green at the next (for scripts/dev/simulation.gd).
func waves() -> String:
	var got := 0.0
	var all := 0.0
	for chain: Array in traffic.roads.chains:
		var last: Box = null
		var far := 0.0
		for i in chain.size():
			if i: far += traffic.lanes[chain[i - 1] + ">" + chain[i]].length + 6
			if not spots.has(chain[i]): continue
			var q: Box = spots[chain[i]].box
			if last and last != q:
				got += _overlap(last.shift + far / WAVE, last.end[0], q.shift, q.end[0])
				all += last.end[0]
			last = q
			far = 0.0
	return "%d %% of the green on main roads runs on to the next light" % (100 * got / maxf(1, all))
