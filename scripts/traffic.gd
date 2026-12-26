class_name Traffic extends Node3D
## The rules are those of the German road traffic regulations (StVO), see PORTING.md: right before left, oncoming traffic
## before turning left, the roundabout goes first, red is red, keep junctions and crossings clear, people first. Lanes and turns come from data/rome.json.
## Nobody gets lost in a jam: ways are chosen by how full the streets are, whoever stands too long in front of a full
## street looks for another way, a roundabout is never filled up, and a ring of streets that all wait for each other
## moves up together (_untie). Check with city=paris full=1 run=400: "gave up" has to stay 0.

class ZRef:
	var z: Zebra
	var z_idx := 0
	var d := 0.0
	var off := INF
	var room_before := 0.0

## A lane between two junctions (a, b) or a turn inside one (node, from, to).
class Way:
	var i := 0
	var pts := PackedVector2Array()
	var cum := PackedFloat32Array()
	var length := 0.0
	var up := PackedFloat32Array()      # on pillars (tools/web/js/decks.js): how high above the ground at each point, else empty
	var zebras: Array = []          # [number of the crossing, distance]
	var z_items: Array[ZRef] = []
	var z_count := 0
	var has_tz := false
	var max_tail_reach := -INF
	var deg_b := 0
	var cars: Array[Car] = []
	var a := ""
	var b := ""
	var street := 0.0
	var ring := false
	var outer := false
	var node := ""
	var from: Way
	var to: Way
	var on: Way              # the street it goes on in where there is only a bend at its end, no junction
	var back: Way = null     # ... and the one before it, if this one begins at such a bend
	var bend := 0.0
	var stand := 0.0         # half the length of the longest car that can wait in the short street behind this turn without being in anybody's way
	var near: Dictionary[int, float] = {}   # turns in the way of this one -> how far one gets before coming close to them, see _until
	var dots := PackedVector2Array()
	var clash: Dictionary[int, float] = {}  # turns in the way of this one -> where on them a car is past it, INF: only when it has left the junction
	var beside: Dictionary[int, bool] = {}  # turns that pass it closely without getting in its way: only something as wide as a bus waits for them
	var forks: Dictionary[int, float] = {}  # turns from the same street -> how far along them the tail of a car is out of the way of this one
	var circle := -1         # which roundabout it is part of
	var halt := INF          # where cars stop at a red light, if the crossing for people with that light is not right at the corner
	var first: Array[Way] = []   # turns that have right of way over this one ...
	var signed: Array[Way] = []  # ... and where signs say who goes first
	var pace := 1.0          # how fast it is compared with an ordinary street
	var left := false        # turns left
	var front := -1.0        # how far somebody turning left may drive up to wait for a gap, -1: not known yet
	var says := 0            # what cars indicate here: 1 left, 2 right
	var fed_by: Way          # the lane the last car came from (zip merging)
	var fed: Dictionary[Way, float] = {}    # lane -> when a car came from there last
	var turns: Array[Way] = []
	var tracks: Array = []   # where it crosses the railway: [from, to, middle]
	var cost := 0.0          # how long it feels, see _cost, not older than a second ...
	var goes := 0            # ... and the number of the junction it leads to
	var beyond: Way          # with two lanes each way (tools/two_lanes.py): the one beside the middle, if this is the one at the kerb ...
	var kerb: Way            # ... and the other way round

class Car:
	var kind := ""
	var i := 0
	var half := 1.0
	var top := 5.0
	var lead_v := 0.0       # how fast what is in front of it goes
	var wakes := 0.0        # seconds it has had free road in front of it and still stands
	var calm := 0.0         # how long this driver takes to notice, and how gently they drive
	var segs: Array[Way] = []
	var si := 0
	var d := 0.0
	var v := 0.0
	var still := 0.0
	var blocked := 0.0
	var gone := 0.0
	var wait := 0.0
	var ry := INF
	var shown := 0.0
	var total := 0.0
	var done := 0.0
	var lead: Car
	var held: Array[String] = []   # junctions it has a place in
	var pos := Vector2.INF
	var high := 0.0          # above the ground, on a road on pillars
	var slope := 0.0         # ... and how steep it goes up there
	var tint := Color.WHITE
	var mesh: Node3D          # Vespas, and the bus are models of their own
	var on := true            # in the streets at all
	var loop := false         # a bus goes round and round
	var served: Buses.Stop    # the stop it is at, or has just left
	var dwell := 0.0          # how much longer it stays
	var errand := false       # sent on a way of its own by parking.gd, otherwise a car like any other
	var size := 1.0
	var racers: Racers        # three cyclists who ride as one
	var stop := 0.0
	var arrived := false
	var why := FREE           # why it may not enter the junction ahead
	var midst: Way            # turning left, it has driven into the junction already and waits there for a gap in the oncoming traffic
	var looks := 0.0         # when it asks for that gap again
	var front := 0.0          # how far along that way its front may go until then
	var by: Car               # ... and who is in the way
	var asked := 0.0          # since when it has been waiting there
	var again := 0.0          # when it looks again whether it may go: 20 times a second while it stands
	var red := false         # the last time it looked, it had a red light
	var red_at := -INF       # when that was
	var kept_out := INF      # since when it has found the street it wants to go into full
	var push := false         # may enter although the street behind is full, because everybody in it is about to move up
	var detours := 0
	var rests := false        # stands in a queue: nothing to work out until the car in front moves
	var idle := false        # stands still or is out of the picture: every second turn will do
	var last := -1.0          # when it had its last turn
	var msg := Transform3D()  # what the graphics card knows: from where to where, see glide.gd
	var told := false         # does it know anything yet?
	var has_shape := false    # is this car currently placed in shapes[kind] MultiMesh?
	var lamp_gen := -1        # matches Traffic._lamp_gen when placed in lamps MultiMesh
	var front_dir := Vector2.ZERO
	var front_dir_ok := false
	var own := randf() * 0.99
	var side := 0             # indicators: 1 left, 2 right
	var steer := 0            # how far the front wheels are turned, -7 to 7
	var brakes := false
	var lamp: Array[Node3D] = []     # the indicators of a vehicle with a model of its own
	var room := 1.0           # how big it is drawn: cars grow and shrink where they come and go

## At any moment a crossing belongs to the people on it or to a car, never to both.
class Zebra:
	var lit := false         # does it have a light?
	var in_lively := false
	var mid := Vector2.ZERO     # its middle, and the way people walk
	var across := Vector2.ZERO
	var who: Array = []         # the people on it or about to step on it
	var firm := false        # the gap for a car that has waited very long: people cannot cut it short
	var busy := false
	var ask := false
	var waits := false       # ... and nobody is on it
	var lanes: Dictionary[Way, float] = {}  # lanes and turns that lead over it -> how far along them it is
	var car := false
	var kept := 0.0      # seconds it stays with a car that does not get a say in every frame
	var turn := 0.0      # seconds people leave to the cars
	var clearing := 0.0  # ... of which it took for the last of them to get off the crossing
	var rest := 0.0
	var asking := 0.0    # seconds people have been waiting without a chance to go
	var empty := 0.0     # seconds of the gap in which no car has used it
	var clears := false  # people let those go first who would have to wait for them in the middle of a junction ...
	var given := 0.0     # ... for so many seconds by now

enum {FREE, WAIT, CLASH, ROOM, YIELD}   # WAIT ends by itself: lights, people, barriers. YIELD: somebody has right of way
const MOST_GIVEN := 6.0  # seconds that people wait at most while cars clear the junction in front of their crossing
const FULL := 0.25         # how much of all lanes may be covered with cars; more wait outside the city
const MOST_CLEARING := 6.0      # seconds people get for that
const PATIENCE := 6.0    # seconds in front of a full street before looking for another way
const CLEAR_OF := 1.4    # metres between the middles of two lanes, so that cars on them do not touch
const LOST := 300.0      # a car that has not moved for so long is taken away: a safety net, it should never happen
const TURN := 0.1        # seconds from one turn of a car to the next; the graphics card fills in the way between
const RULES := 0.05      # ... and how often the crossings are looked at
const SHADER := preload("res://shaders/car.gdshader")
var _step := 0.0         # seconds the car that is being moved has to catch up
const BOX := AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))
var people: People
var buses: Buses
var signals: Signals
var shut := Callable()               # (x, z) -> are the barriers of a level crossing down here?
var halts: Dictionary[int, Array] = {}  # part of the bus round -> stops on it
var ways: Array[Way] = []
var lanes: Dictionary[String, Way] = {}
var turns := {}
var out: Dictionary[String, Array] = {}
var zebras: Array[Zebra] = []
var cars: Array[Car] = []
var sets := {}
var holds := {}                     # junction -> [[car, turn], ...]
var roads := Roads.new()             # main roads and their signs
var into: Dictionary[String, Array] = {}     # junction -> lanes that end there
var in_ring: Dictionary[String, Array] = {}  # junction -> turns that come off a roundabout
var gates: Array[String] = []
var crossings: Array[String] = []
var deg := {}
var arrived := 0                    # trips that ended where they should, and cars that got stuck and had to be taken away
var gave_up := 0
var circles := []                   # roundabouts: {ways, cars} = its lanes and turns, and how many cars may be in it
const PACKED := 2.0      # in a stress test the streets may be so much fuller than that, bumper to bumper
var room_for := 0                   # cars the streets can take before nothing moves any more
var untie_in := 0.0
var now := 0.0
var shapes: Dictionary[String, Glide] = {}   # kind of car -> Glide
var owns: Array[Car] = []            # cars with a model of their own
var beams := MultiMesh.new()
var lamps: Glide
var beam_node := MultiMeshInstance3D.new()
var _lamp_gen := 0
var _max_driving := 0.0
var _fit_cars: Array[Car] = []
var _drain_cars: Array[Car] = []
var _drain_dists := PackedFloat32Array()
var _drain_left: Dictionary[Way, float] = {}
var _r_dist := PackedFloat32Array()
var _r_prev := PackedInt32Array()
var _r_prev_w: Array[Way] = []
var _r_todo := PackedInt32Array()
var _r_lanes: Array[Way] = []
var _r_leg: Array[Way] = []
var _car_colors_lin: Dictionary[String, Array] = {}
var _lively_list: Array[Zebra] = []
var _lively_next: Array[Zebra] = []
var _g_eye := Transform3D()
var _g_open := Vector2.ONE
var _g_aside := 0.0
var _g_far := 700.0
var _g_spare := Vector2.ZERO
var _g_edge_top := 9.0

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
			if o.has("node") or o.a != q.b or o.b == q.a or o.get("lane", "") != q.get("lane", ""): continue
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

func setup() -> void:
	var D: Dictionary = Game.data.traffic
	deg = D.deg
	for i in int(D.zebras): zebras.append(Zebra.new())
	var joined := _join(D.paths)
	for q in D.paths:
		var w := Way.new()
		w.i = ways.size()
		ways.append(w)
		w.pts = joined[w.i]
		if q.has("up"):      # one height for each point, also where the tools have made a street of fewer points
			for i in w.pts.size():
				var f: float = i * (q.up.size() - 1.0) / (w.pts.size() - 1.0)
				w.up.append(lerpf(q.up[int(f)], q.up[mini(int(f) + 1, q.up.size() - 1)], f - int(f)))
		w.cum.append(0)
		for i in range(1, w.pts.size()): w.cum.append(w.cum[-1] + w.pts[i].distance_to(w.pts[i - 1]))
		w.length = w.cum[-1]
		_find_tracks(w)
		w.zebras = q.zebras.duplicate(true)
		for k in w.zebras: k[1] = _on_the_stripes(w, k)
		w.zebras.sort_custom(func(a, b): return a[1] < b[1])   # in driving order
		if q.has("node"):
			w.node = q.node
			w.bend = q.bend
			for c in q.clash: w.clash[int(c)] = q.past[w.clash.size()] if q.has("past") else INF
		else:
			w.a = q.a; w.b = q.b; w.ring = q.ring; w.outer = q.outer; w.street = q.street
			if q.get("lane", "") == "L":
				w.kerb = lanes[w.a + ">" + w.b]      # (it comes first in the list)
				w.kerb.beyond = w
				continue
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
	for w in ways:
		if w.node == "" and int(deg.get(w.b, 0)) == 2: for o: Way in out.get(w.b, []): if o.b != w.a: w.on = o.beyond if w.kerb else o
	for w in ways: if w.on: w.on.back = w
	_find_circles()
	for i in signals.arm_of: zebras[i].lit = true
	for w in ways:
		if w.node != "" or not signals.spots.has(w.b): continue
		for k in w.zebras: if signals.arm_of.get(int(k[0])) == [w.b, signals.spots[w.b].from.get(w.a, -1)]: w.halt = k[1] - 1.7
	for j in Game.data.signals: for a in j.arms: if a.has("line") and lanes.has(a.from + ">" + j.node):      # the light stands where the corner begins, so does the line (tools/posts.py)
		var w: Way = lanes[a.from + ">" + j.node]
		w.halt = minf(w.halt, w.length - a.line)
	roads.find(lanes, deg)
	var moved := _spread()
	for w in ways:
		for i in w.clash.keys():
			if w.clash[i] > 0 and not (moved.has(w) or moved.has(ways[i])): continue
			# (the plan says so of all that keep 1.4 m apart, but cars are up to 1.7 m wide)
			w.clash[i] = _past(ways[i], w)
			if w.clash[i] == 0 and _past(w, ways[i]) == 0: w.beside[i] = true
	for w in ways: for i in w.beside: w.clash.erase(i)
	_find_right_of_way()
	roads.build(ways, lanes, deg, func(x: float, z: float) -> bool: return people.stands(x, z), mat, segments(Game.data.bus.route, true) if has_trams() else [])
	add_child(roads)
	smart = true
	if smart:
		_measure_crossings()
		_measure_exits()
		rim = 1.05
		people.kerb_gap = 1.0      # not where cars cut the corner
		if people.crowd: people.crowd.plan(ways)
	signals.add_walkers(func(x: float, z: float) -> bool: return people.stands(x, z), mat)
	for w in ways: if w.node == "" and not w.outer and not w.ring: w.pace = Roads.PACE if roads.main.has(w.a + ">" + w.b) else Roads.SLOW
	for w in ways: if w.node == "" and w.a < w.b and w.length < 6.4: signals.couple(w.a, w.b)
	through.clear()
	for w in ways:
		if w.node == "" and not w.up.is_empty() and gates.has(w.a) and gates.has(w.b):
			w.pace = OVERHEAD
			through.append(w)
	_sync_way_zebras()
	signals.watch(self)
	var all := 0.0
	for w in ways: if w.node == "": all += w.length
	room_for = int(all * FULL / 4.4)
	for n: String in deg:
		if n.begins_with("far"): gates.append(n)
		if deg[n] > 2: crossings.append(n)
	for id in Game.data.cars:
		var k: Dictionary = Game.data.cars[id]
		k.n = int(Game.data.traffic.counts.get(id, 0))
		if not k.n: continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
		mm.mesh = load(vehicle("car_" + id))
		Far.add(mm, vehicle("car_" + id))
		mm.instance_count = int(k.n)
		for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)
		sets[id] = mm
		shapes[id] = Glide.new(mm)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.custom_aabb = BOX
		node.material_override = ShaderMaterial.new()
		node.material_override.shader = SHADER
		node.material_override.set_shader_parameter("drives", 1.0)
		Sunlight.moves(node)
		add_child(node)
		for i in int(k.n):
			var c := _new_car(id, i)
			if c.loop or randf() < Daily.share(Daily.CARS) and Daily.goes(id): start(c, true)
			else: c.wait = randf() * 20
	var counts: Dictionary = Game.data.traffic.counts
	var colors := [["#55c7b0", "#d92f36"], ["#d92f36", "#ffffff"], ["#ffc629", "#2f62c9"], ["#7aa7ff", "#ffc629"], ["#ffffff", "#d92f36"], ["#f58ab0", "#ffffff"]]
	for i in mini(int(counts.get("vespa", 0)), 6): _own("vespa", "res://models/vespa%d.res" % i, 0.65 * Glide.SCALE, 6.6 + randf())
	_own("gold", "res://models/car_cinque.res", Game.data.cars.cinque.len / 2 * Glide.SCALE, 5.2)      # a player buys it with gems (scripts/decor.gd)
	for i in int(Game.data.bus.count):
		# where a city has trams, every other one of the round is one: they share its stops and its passengers
		var name := "bus" if i % 3 == 1 or not has_trams() else "tram" if i % 2 == 0 else "tram1"
		if name != "bus" and i % 4 == 2: name = "tram1"
		var c := _own("bus", vehicle(name), 2.35 * Glide.SCALE, 4.6)
		c.loop = true
		c.i = i
	if Game.city == "gastein":
		var c := Car.new()
		c.kind = "racers"; c.half = Racers.HALF; c.size = Racers.HALF; c.top = Racers.SPEED
		c.racers = Racers.new()
		c.mesh = c.racers
		add_child(c.racers)
		c.racers.setup(mat)
		c.wait = 15 + randf() * 30
		cars.append(c)
		owns.append(c)
	_make_beams()
	if Game.stress.cars: fill(Game.stress.cars)

func _new_car(id: String, i: int) -> Car:
	var c := Car.new()
	var k: Dictionary = Game.data.cars[id]
	c.kind = id
	c.i = i
	c.half = k.len / 2 * Glide.SCALE
	c.top = k.speed * (0.9 + randf() * 0.2)
	c.calm = randf()
	cars.append(c)
	_hide(c)
	return c

## A stress test: so many cars, of each kind as large a part as usual (0 = as many as the city has). The new ones come in where cars come in,
## as soon as there is a gap; of those that are too many, each one goes when its trip is over (_send_home()).
var too_many := {}
func fill(n: int) -> void:
	var usual := 0
	for id in sets: usual += int(Game.data.cars[id].n)
	for id in sets:
		var k: Dictionary = Game.data.cars[id]
		var there := cars.reduce(func(sum, c): return sum + int(c.kind == id), 0) as int
		var want := int(k.n) if n == 0 else maxi(1, roundi(float(n) * k.n / usual))
		too_many[id] = maxi(0, there - want)
		shapes[id].grow(want)
		for i in range(there, want): _new_car(id, i).wait = randf() * 30
	lamps.grow(cars.size())

func _send_home() -> void:
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		if c.mesh or not c.segs.is_empty() or int(too_many.get(c.kind, 0)) <= 0: continue
		too_many[c.kind] -= 1
		_hide(c)
		cars.remove_at(i)

## So many cars may be under way at most: fewer at night, and never more than the streets can take.
func _allowed() -> float:
	if Game.stress.cars: return minf(Game.stress.cars, room_for * PACKED)
	return minf(fleet * (0.4 + 0.6 * minf(1.0, Game.busy() / 1.1)), room_for) * Daily.share(Daily.CARS)

var mat: ShaderMaterial
## A vehicle with a model of its own, parked out of sight until it is needed.
## A city may have vehicles of its own (tools/fleet.gd); the others drive what all share.
static func vehicle(name: String) -> String:
	var own := "res://models/%s/%s.res" % [Game.city, name]
	return own if ResourceLoader.exists(own) else "res://models/%s.res" % name

static func has_trams() -> bool: return ResourceLoader.exists("res://models/%s/tram.res" % Game.city)

func _own(kind: String, model: String, half: float, top: float) -> Car:
	var c := Car.new()
	c.kind = kind
	c.half = half
	c.size = half
	c.top = top
	c.on = false
	var m := MeshInstance3D.new()
	m.mesh = load(model)
	m.material_override = mat
	Sunlight.moves(m)
	add_child(m)
	m.visible = false
	c.mesh = m
	if smart: _add_indicators(c, 0.84 if kind == "bus" else 0.46 if kind == "gold" else 0.2, 0.75 if kind == "bus" else 0.4 if kind == "gold" else 0.62, half / Glide.SCALE)
	cars.append(c)
	owns.append(c)
	return c

## Left and right ones for a vehicle that is not painted by TINTED. They are only there while they shine.
func _add_indicators(c: Car, x: float, y: float, z: float) -> void:
	for side: float in [1, -1]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for end: float in [1, -1]: Roads.box(st, Transform3D(Basis(), Vector3(side * x, y, end * z)), Vector3(0.08, 0.13, 0.08) if x < 0.5 else Vector3(0.16, 0.24, 0.16), Color("#f08a1d"), 1.3)
		var n := MeshInstance3D.new()
		n.mesh = st.commit()
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		c.mesh.add_child(n)
		c.lamp.append(n)

## A car of the underground car park.
func add_guest(kind: String, node: Node3D, half: float, top: float) -> Car:
	var c := Car.new()
	c.kind = kind; c.half = half; c.size = half; c.top = top
	c.on = false; c.errand = true; c.mesh = node
	cars.append(c)
	owns.append(c)
	lamps.grow(cars.size())
	return c

## The cyclists set off now, if they are not on their way already.
func send_racers() -> void:
	for c in cars:
		if not c.racers or not c.segs.is_empty(): continue
		c.wait = 0
		c.racers.anytime = true

## Vespas and the buses come with their city projects.
func show_kind(kind: String, on: bool) -> void:
	for c in cars:
		if c.kind != kind or c.on == on: continue
		c.on = on
		c.mesh.visible = on
		if on: start(c, true)
		else:
			_release(c)
			c.segs = []
			c.pos = Vector2.INF
			c.told = false

func _make_beams() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for q in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			var t: float = q[0] / 5.0
			st.set_uv(Vector2(q[1] * 0.5 + 0.5, t))
			st.add_vertex(Vector3(q[1] * (0.55 + t * 1.15), 0, t * 4.4))
	beams.transform_format = MultiMesh.TRANSFORM_3D
	beams.mesh = st.commit()
	beams.instance_count = cars.size()
	lamps = Glide.new(beams)
	beam_node.multimesh = beams
	beam_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_node.custom_aabb = BOX
	beam_node.material_override = ShaderMaterial.new()
	beam_node.material_override.shader = preload("res://shaders/headlight.gdshader")
	add_child(beam_node)

# ---- trips ----
## The way that feels shortest right now (Dijkstra). Works on numbers, because a trip asks for two or three of these at once.
## bad: streets to keep out of if there is any other way; back: the street that would be a U-turn.
func _dijkstra(from: int, goal: int, bad := {}, back: Way = null) -> bool:
	var n_nodes := names.size()
	if _r_dist.size() != n_nodes:
		_r_dist.resize(n_nodes)
		_r_prev.resize(n_nodes)
		_r_prev_w.resize(n_nodes)
	_r_dist.fill(INF)
	_r_dist[from] = 0.0
	_r_todo.resize(1)
	_r_todo[0] = from
	var t_sz := 1
	var has_bad := not bad.is_empty()
	var has_back := back != null
	while t_sz > 0:
		var k := 0
		var near := _r_dist[_r_todo[0]]
		for i in range(1, t_sz):
			var x := _r_dist[_r_todo[i]]
			if x < near:
				near = x
				k = i
		var u := _r_todo[k]
		if u == goal: return true
		t_sz -= 1
		_r_todo[k] = _r_todo[t_sz]
		for w: Way in exits[u]:
			if has_back and u == from and w == back: continue
			var v := w.goes
			var d := near + w.cost
			if has_bad and bad.has(w): d += 250.0
			var old := _r_dist[v]
			if d >= old: continue
			if old == INF:
				if t_sz >= _r_todo.size(): _r_todo.append(v)
				else: _r_todo[t_sz] = v
				t_sz += 1
			_r_dist[v] = d
			_r_prev[v] = u
			_r_prev_w[v] = w
	return false

func _route_ways(from: int, goal: int, dst: Array[Way]) -> bool:
	if not _dijkstra(from, goal): return false
	if from == goal: return true
	_r_leg.clear()
	var cur := goal
	while cur != from:
		_r_leg.append(_r_prev_w[cur])
		cur = _r_prev[cur]
	for i in range(_r_leg.size() - 1, -1, -1):
		dst.append(_r_leg[i])
	return true

func route(a: String, b: String, bad := {}, back: Way = null) -> Array:
	if spots.is_empty(): _number()
	var from: int = spots[a]
	var goal: int = spots[b]
	if not _dijkstra(from, goal, bad, back): return []
	var p: Array = [b]
	while goal != from:
		goal = _r_prev[goal]
		p.append(names[goal])
	p.reverse()
	return p

var spots := {}                  # the junctions by number, for route()
var names := PackedStringArray()
var exits: Array[Array] = []
var streets: Array[Way] = []
var tolls := 0
func _number() -> void:
	streets.assign(lanes.values())
	for w in streets:
		for n in [w.a, w.b]:
			if spots.has(n): continue
			spots[n] = names.size()
			names.append(n)
			exits.append(out.get(n, []))
		w.goes = spots[w.b]
		w.deg_b = int(deg.get(w.b, 0))
		w.cost = _cost(w)

## How full the streets are: a few at a time, all of them within a second.
func _look_around() -> void:
	var n_st := streets.size()
	var cnt := mini(4, n_st)
	for i in cnt:
		tolls = (tolls + 1) % n_st
		streets[tolls].cost = _cost(streets[tolls])

func segments(ids: Array, loop := false, first: Way = null) -> Array[Way]:
	var n := ids.size()
	var way: Array[Way] = []
	var two := false
	for i in (n if loop else n - 1):
		way.append(lanes[ids[i] + ">" + ids[(i + 1) % n]])
		two = two or way[-1].beyond != null
	if two: _get_in_lane(way, loop, first)
	return _with_turns(way, loop)

## The streets of a trip and the turns between them. Empty: there is no way from one lane to the next.
func _with_turns(way: Array[Way], loop := false) -> Array[Way]:
	var s: Array[Way] = []
	for i in way.size():
		s.append(way[i])
		if (i + 1 < way.size() or loop) and deg[way[i].b] > 2:
			var t: Way = turns.get("%d>%d" % [way[i].i, way[(i + 1) % way.size()].i])
			if t == null: return [] as Array[Way]
			s.append(t)
	return s

## Everybody gets in lane in time (§ 9, 1), so the lanes are chosen from the end of the trip to its start. Where both will do it is the
## one with fewer cars, for a bus the one at the kerb. first: the lane it is in.
func _get_in_lane(way: Array[Way], loop: bool, first: Way) -> void:
	var n := way.size()
	var fine: Array[Array] = []
	for w in way: fine.append([w, w.beyond] if w.beyond else [w])
	if first: fine[0] = [first]
	for i in range((2 * n if loop else n) - 2, -1, -1):
		var to: Array = fine[(i + 1) % n]
		fine[i % n] = fine[i % n].filter(func(w: Way) -> bool: return to.any(func(o: Way) -> bool: return _leads(w, o)))
	var last: Way = null
	for i in n:
		var can: Array = fine[i].filter(func(o: Way) -> bool: return last == null or _leads(last, o))
		if can.is_empty(): return
		way[i] = can[0]
		if can.size() > 1 and not loop and (can[1].cars.size() < can[0].cars.size() or can[1].cars.size() == can[0].cars.size() and randf() < 0.5): way[i] = can[1]
		last = way[i]

func _leads(w: Way, o: Way) -> bool: return turns.has("%d>%d" % [w.i, o.i]) if deg[w.b] > 2 else w.on == o or w.on == null

## How long a street feels: the fuller, the longer.
func _cost(w: Way) -> float:
	var used := 0.0
	for o in w.cars: used += o.half * 2 + 0.9
	if w.beyond:
		for o in w.beyond.cars: used += o.half * 2 + 0.9
		used /= 2
	var f := used / maxf(4.0, w.length)
	return w.street / w.pace + w.length * 2.0 * f + (40.0 if f > 0.75 else 0.0)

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
## (§ 8), and whoever turns left lets oncoming traffic pass (§ 9). The roundabout has its own rule in may_enter().
func _find_right_of_way() -> void:
	for t in ways:
		if t.node == "" or t.from.ring: continue
		var f := t.from.pts
		var to := t.to.pts
		var a := (f[-1] - f[-2]).normalized()
		var right := Vector2(-a.y, a.x)
		var side := (to[1] - to[0]).normalized().dot(right)
		t.left = side < -0.75   # a street that only bends a little goes straight on
		if not t.to.ring: t.says = 1 if t.left else 2 if side > 0.6 else 0
	for t in ways: if t.node != "" and t.from.ring and not t.to.ring: t.says = 2     # leaves the roundabout
	for t in ways:
		if t.node == "" or t.from.ring: continue
		var a := (t.from.pts[-1] - t.from.pts[-2]).normalized()
		for w: Way in into[t.node]:
			if w == t.from or w.ring or w.a == t.from.a: continue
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

## The car this one has to let pass, if any.
func _right_of_way(c: Car, t: Way) -> Car:
	var sig_on := signals.on
	var t_node := t.node
	var list: Array[Way] = t.first if (sig_on and signals.spots.has(t_node)) else t.signed
	for u in list:
		var uf := u.from
		if uf.cars.is_empty(): continue
		if sig_on and not signals.open(t_node, uf.a): continue
		var uf_len := uf.length
		for o in uf.cars:
			if uf_len - o.d - o.half > 1.5 + o.v * 1.3 or next(o) != u: continue
			if o.v < 0.5 and (o.why == ROOM or o.why == WAIT and not o.red): continue   # it cannot go anyway (but who has just got green is about to)
			if smart and o.v < 0.5 and o.why == CLASH and _before(c, t, o, u): continue   # nor can it for another moment (§ 8, 2: nobody is held up)
			# traffic at a crawl: after a while somebody waives their right and lets this one in (§ 11.3)
			if o.v < 1.5 and now - c.asked > 15 and (now - c.red_at > 4 or now - c.asked > 40): continue      # (not at once when it gets green: then all stand. But who has missed a whole round of lights is let in)
			# everybody waits for somebody else, as when four cars arrive at once: they come to an agreement (§ 11.3)
			var x := o
			for k in 6:
				if x == null or x == c or x.why != YIELD: break
				x = x.by
			if x == c: continue
			return o
	return null

## A roundabout must never fill up, or nobody could leave it: where cars do not look for room behind the junctions, it only takes so many.
func _is_full(q: Dictionary, n: int) -> bool:
	if n < q.cars: return false
	return not smart or n >= q.cars + 3      # there whoever finds a gap goes in, as § 8 says, until there is hardly room to move

func _in_circle(i: int) -> int:
	var n := 0
	var c_ways: Array[Way] = circles[i].ways
	for w in c_ways:
		n += w.cars.size()
		if w.node == "": continue
		var hs: Variant = holds.get(w.node)
		if hs != null:
			var w_to := w.to
			for q: Array in hs:   # and those about to come in
				var tw: Way = q[1]
				if tw.to == w_to and not tw.from.ring: n += 1
	return n

## Another way to the same place, around whatever is full right now. The first streets of the old way count as blocked.
func _detour(c: Car) -> bool:
	var s := c.segs[c.si]
	var goal := c.segs[-1]
	var t := next(c)
	if s.node != "" or t == null or t.node == "" or s == goal: return false
	var bad := {t.to.kerb if t.to.kerb else t.to: true}
	var on := next(c, 3)
	if on and on.node != "" and t.to.length < c.half * 2 + 0.9: bad[on.to.kerb if on.to.kerb else on.to] = true
	var ids := route(s.b, goal.a, bad, lanes.get(s.b + ">" + s.a))
	if ids.is_empty() or (ids.size() > 1 and ids[-2] == goal.b) or (ids.size() == 1 and goal.b == s.a): return false
	ids.push_front(s.a)
	ids.append(goal.b)
	var way := segments(ids, false, s)
	if way.size() < 2 or (way[1] == t and (way.size() < 4 or way[3] == on)): return false
	c.segs = c.segs.slice(0, c.si) + way
	c.total = c.done - c.d
	for q in way: c.total += q.length
	return true

## Who has to move before this car can? null = nobody, it only waits for a light, for people, or not at all.
func _waits_for(c: Car) -> Car:
	if c.v > 0.5 or c.segs.is_empty() or not c.on: return null
	var s := c.segs[c.si]
	if s.node == "" and c.why != FREE and s.length - c.d < c.half + 1.8: return c.by if c.why != WAIT else null
	return c.lead

## Streets can wait for each other in a ring: each is full, and the first car of each wants into the next one. Nobody could
## ever move. In such a ring all of them may go at once, because each makes room for the one behind it.
func _untie() -> void:
	var known := {}
	for c in cars:
		if c.still < 3 or known.has(c): continue
		var chain := {}
		var o := c
		while o and not known.has(o) and not chain.has(o):
			chain[o] = true
			o = _waits_for(o)
		if o and chain.has(o):
			var first := o
			while true:
				if o.why == ROOM: o.push = true
				o = _waits_for(o)
				if o == first: break
		known.merge(chain)

## Shortest way from a place on one lane to a place on another, without turning on the spot or leaving town.
## from / to = {a, b, d}
var plans := {}
func plan(from: Dictionary, to: Dictionary) -> Array[Way]:
	var goal: Way = lanes[to.a + ">" + to.b]      # (who parks or loads starts and ends at the kerb; `way`: who is on the road already stays in its lane)
	var start: Way = from.get("way", lanes[from.a + ">" + from.b])
	if start == goal and to.d > from.d + 0.5: return [goal]
	var key := "%d>%d" % [start.i, goal.i]
	if plans.has(key): return plans[key]
	var dist := {}
	var prev := {}
	var todo := {}
	var grow := func(w: Way, d: float) -> void:
		for o: Way in w.turns.map(func(t: Way) -> Way: return t.to) if deg[w.b] > 2 else [w.on]:
			if o == null or o.b.begins_with("far"): continue
			if not dist.has(o) or d + o.street < dist[o]:
				dist[o] = d + o.street
				prev[o] = w
				todo[o] = true
	grow.call(start, 0.0)
	while not todo.is_empty():
		var w: Way = null
		for q: Way in todo:
			if w == null or dist[q] < dist[w]: w = q
		if w == goal: break
		todo.erase(w)
		grow.call(w, dist[w])
	var way: Array[Way] = []
	if dist.has(goal):
		way.append(goal)
		while way[0] != start or way.size() == 1: way.push_front(prev[way[0]])
	plans[key] = _with_turns(way)
	return plans[key]

## Keep a stretch of lane free for a vehicle that is about to pull out; back = how far behind its place it needs.
func claim(c: Car, a: String, b: String, d: float, back := 0.0) -> bool:
	var s: Way = lanes[a + ">" + b]
	var h := c.size + back / 2
	if not room_at(s, d - back / 2, h): return false
	_release(c)
	c.segs = [s]; c.si = 0; c.d = d - back / 2; c.half = h; c.v = 0; c.on = false
	s.cars.append(c)
	return true

func send(c: Car, segs: Array[Way], d: float, stop: float) -> void:
	_release(c)
	c.segs = segs; c.si = 0; c.d = d; c.stop = stop; c.half = c.size; c.v = 0; c.on = true; c.arrived = false
	c.still = 0; c.blocked = 0; c.gone = 0; c.shown = 1; c.done = d; c.total = 0; c.detours = 0; c.why = FREE; c.push = false; c.rests = false
	for s in segs: c.total += s.length
	segs[0].cars.append(c)
	c.told = true                 # goes on from where it is now
	var at := Vector3(c.mesh.position.x, 0.125, c.mesh.position.z)      # a message knows only the flat city: with the height of the ground in it the car would jump into the air
	c.msg = Glide.say(at, at, c.ry, c.ry, now, Glide.SCALE, Glide.SCALE, 0, c.own)

func room_ahead(c: Car, m: float) -> bool:
	for o in c.segs[c.si].cars:
		if o != c and o.d >= c.d and o.d - o.half <= c.d + c.half + m: return false
	var s := c.segs[c.si]
	for t in s.turns:        # and those whose tail is still at the end of the street
		for o in t.cars: if s.length + o.d - o.half <= c.d + c.half + m: return false
	return true

func let_out(c: Car) -> void:
	_release(c)
	c.segs = []
	c.on = false
	c.half = c.size
	c.pos = Vector2.INF

## The point of a lane nearest to a spot.
func nearest(s: Way, p: Vector2) -> float:
	var best := INF
	var d := 0.0
	for i in s.pts.size() - 1:
		var a := s.pts[i]
		var u := s.pts[i + 1] - a
		var t := clampf((p - a).dot(u) / maxf(1e-6, u.length_squared()), 0, 1)
		var q := (p - a - u * t).length()
		if q < best:
			best = q
			d = s.cum[i] + (s.cum[i + 1] - s.cum[i]) * t
	return d

const OVERHEAD := 1.35      # pace on a road on pillars that runs from one end of the map to the other
var through: Array[Way] = []

## A trip runs from gate to gate, usually through some junction on the way, never turning on the spot.
func trip() -> Array[Way]:
	if spots.is_empty(): _number()
	if not through.is_empty() and randf() < 0.22: return [through.pick_random()]
	var n_gates := gates.size()
	for i in 60:
		var a: String = gates.pick_random()
		var b: String = gates.pick_random()
		if a == b and n_gates > 1: continue
		var a_id: int = spots[a]
		var b_id: int = spots[b]
		_r_lanes.clear()
		var ok := false
		if a == b:                      # a town with a single road in and out: a round through its streets
			var m_id: int = spots[crossings.pick_random()]
			var n_id: int = spots[crossings.pick_random()]
			ok = _route_ways(a_id, m_id, _r_lanes) and _route_ways(m_id, n_id, _r_lanes) and _route_ways(n_id, b_id, _r_lanes)
		elif randf() < 0.75:
			var m_id: int = spots[crossings.pick_random()]
			ok = _route_ways(a_id, m_id, _r_lanes) and _route_ways(m_id, b_id, _r_lanes)
		else:
			ok = _route_ways(a_id, b_id, _r_lanes)
		if not ok or _r_lanes.is_empty() or _r_lanes[-1].goes != b_id: continue
		var n_l := _r_lanes.size()
		var fine := true
		for j in range(1, n_l):
			if _r_lanes[j].b == _r_lanes[j - 1].a:
				fine = false
				break
		if not fine: continue
		var out_segs: Array[Way] = []
		for j in n_l:
			var w := _r_lanes[j]
			out_segs.append(w)
			if j + 1 < n_l and w.deg_b > 2:
				var next_w := _r_lanes[j + 1]
				for t_w in w.turns:
					if t_w.to == next_w:
						out_segs.append(t_w)
						break
		return out_segs
	return []

func room_at(s: Way, d: float, half: float) -> bool:
	for o in s.cars:
		if absf(o.d - d) <= o.half + half + 1.2: return false
	return true

func _release(c: Car) -> void:
	for n in c.held:
		var hs: Array = holds[n]
		for i in range(hs.size() - 1, -1, -1):
			if hs[i][0] == c: hs.remove_at(i)
	c.held.clear()
	c.midst = null
	if not c.segs.is_empty(): c.segs[c.si].cars.erase(c)

func _hits_zebra(s: Way, d0: float, d1: float) -> bool:
	for k in s.z_items:
		var z := k.d
		if d0 < z + rim and d1 > z - rim: return true
	return false

func _pick_tint(kind: String) -> Color:
	var cached: Variant = _car_colors_lin.get(kind)
	if cached == null:
		var arr: Array = []
		for hex: Variant in Game.data.cars[kind].colors:
			arr.append(Color(Color(hex).srgb_to_linear(), 0.0))
		_car_colors_lin[kind] = arr
		cached = arr
	return (cached as Array).pick_random()

func start(c: Car, anywhere := false) -> void:
	_release(c)
	c.front_dir_ok = false
	if c.racers: c.racers.anytime = false
	c.segs = segments(Game.data.bus.route, true) if c.loop else trip()
	if c.segs.is_empty():
		c.wait = 2
		return
	c.si = 0; c.d = 0.1; c.v = 0; c.still = 0; c.blocked = 0; c.gone = 0; c.ry = INF; c.shown = 0; c.done = 0.1; c.total = 0; c.detours = 0; c.why = FREE; c.push = false; c.rests = false
	for s in c.segs: c.total += s.length
	if not c.mesh: c.tint = _pick_tint(c.kind)
	if c.loop:   # spread over the whole round
		c.served = null
		c.dwell = 0
		var want: float = c.total * c.i / Game.data.bus.count
		for t in 60:
			var d := fmod(want + t * 4.0, c.total)
			var i := 0
			while d > c.segs[i].length:
				d -= c.segs[i].length
				i += 1
			var s := c.segs[i]
			if s.node != "" or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not room_at(s, d, c.half): continue
			if smart and _hits_zebra(s, d - c.half, d + c.half): continue      # (not on a crossing)
			c.si = i
			c.d = d
			c.shown = 1
			break
	elif anywhere:
		for t in 30:
			var n := c.segs.size()
			var i := 2 + randi() % (n - 4) if n > 4 and randf() < 0.75 else randi() % n
			var s := c.segs[i]
			var d := randf() * s.length
			if s.node != "" or s.ring or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not room_at(s, d, c.half): continue
			var blocked_z := false
			for k in s.z_items:
				if d - c.half < k.d + rim and d + c.half > k.d - rim - 3.5:      # (there may be people on it)
					blocked_z = true
					break
			if blocked_z: continue
			c.si = i
			c.d = d
			c.done = d
			for k in i: c.done += c.segs[k].length
			c.v = c.top * 0.7
			c.shown = 1
			break
	if not room_at(c.segs[c.si], c.d, c.half):
		c.segs = []
		c.wait = 1 + randf() * 2
		return
	c.segs[c.si].cars.append(c)

# ---- who is really in the way ----
var smart := false
var rim := 0.75          # so far from the middle of a crossing cars stand; the crossings are wider

## The plan measures along the streets as they are on the map. Rounding a bend makes a lane shorter, so where does it meet the
## middle of the crossing now?
func _on_the_stripes(w: Way, k: Array) -> float:
	var c: Dictionary = Game.data.crossings[int(k[0])]
	var along := Vector2(c.dz, -c.dx)
	var best: float = k[1]
	var off := INF
	for i in range(-20, 21):
		var d: float = clampf(k[1] + i * 0.05, 0, w.length)
		var o := absf((at(w, d) - Vector2(c.x, c.z)).dot(along))
		if o < off - 0.001:
			off = o
			best = d
	return best

## Where on a crossing each lane runs: w.zebras gets a third number, metres from its middle.
func _measure_crossings() -> void:
	var on := {}
	for w in ways:
		for k in w.zebras:
			var z := zebras[int(k[0])]
			if z.across == Vector2.ZERO: z.across = (at(w, k[1] + 0.3) - at(w, k[1] - 0.3)).normalized().orthogonal()
			on.get_or_add(z, []).append([w, k])
	for z: Zebra in on:
		var a := Vector2.INF
		var b := -Vector2.INF
		for q in on[z]:
			var p := at(q[0], q[1][1])
			a = a.min(p)
			b = b.max(p)
		z.mid = (a + b) / 2
		for q in on[z]:
			q[1].append((at(q[0], q[1][1]) - z.mid).dot(z.across))
			z.lanes[q[0]] = q[1][1]
		for w: Way in z.lanes.keys(): if w.node != "" and not z.lanes.has(w.from): z.lanes[w.from] = w.from.length + z.lanes[w]

## Behind some junctions the street is shorter than a car. Whoever waits at its end for the next junction still has their tail
## in this one: how long may the car be, so that nobody else has to stop for it?
func _measure_exits() -> void:
	for w in ways:
		if w.node == "" or w.to.ring or w.to.length > 5.0: continue
		var free := 0.0      # everything from here on lies clear of the others
		for o in into[w.node].reduce(func(all, f): return all + f.turns, []):
			if o == w or o.to == w.to: continue
			for i in ceili(w.length / 0.1):
				var p := at(w, i * 0.1)
				if i * 0.1 <= free: continue
				for j in ceili(o.length / 0.2) + 1:
					if p.distance_squared_to(at(o, minf(j * 0.2, o.length))) < CLEAR_OF * CLEAR_OF:
						free = i * 0.1
						break
		for i in w.clash: if ways[i].to != w.to and w.clash[i] != INF: free = maxf(free, w.clash[i])
		for k in w.zebras: free = maxf(free, k[1] + rim)      # nor stands with it on a crossing (§ 26, 2)
		w.stand = (w.length + w.to.length - free - 0.3) / 2

func _sync_way_zebras() -> void:
	for w in ways:
		var n := w.zebras.size()
		w.z_count = n
		w.z_items.clear()
		w.has_tz = n > 0 or not w.tracks.is_empty()
		var max_tail := -INF
		for i in n:
			var k: Array = w.zebras[i]
			var zr := ZRef.new()
			zr.z_idx = int(k[0])
			zr.z = zebras[zr.z_idx]
			zr.d = float(k[1])
			zr.off = float(k[2]) if k.size() >= 3 else INF
			var from := 0.0 if w.node != "" else -INF
			var lim := zr.d - 0.5
			for j in n:
				var o: float = float(w.zebras[j][1])
				if o < lim: from = o + rim
			zr.room_before = zr.d - rim - 0.05 - from
			w.z_items.append(zr)
			var tail := zr.d - w.length + rim
			if tail > max_tail: max_tail = tail
		for trk: Array in w.tracks:
			var tail := float(trk[0]) - w.length - 0.5
			if tail > max_tail: max_tail = tail
		w.max_tail_reach = max_tail

## Does this car have to let somebody cross (§ 26)? Only who is in its lane or will be by the time it is past:
## not who has left its lane behind, nor who has only just set foot on the far side.
func _in_way_off(z: Zebra, off: float, c: Car, near := 1.0) -> bool:
	if not z.busy: return false
	if off == INF: return true
	var time := (maxf(near, 0.0) + 1.6 + c.half * 2.0) / maxf(c.v, 2.6) + 0.1      # until it is past
	var ax := z.across.x
	var az := z.across.y
	var mx := z.mid.x
	var mz := z.mid.y
	var lo := -0.9 if smart else -1.1
	for p: People.Person in z.who:
		var to := off - ((p.pos.x - mx) * ax + (p.pos.z - mz) * az)
		var v := sin(p.want) * ax + cos(p.want) * az
		if absf(v) < 0.5: return true      # turns round, or walks along it
		to = to if v > 0.0 else -to
		if to > lo and to < 1.1 + p.speed * time: return true
	return false

func _in_way(z: Zebra, k: Array, c: Car, near := 1.0) -> bool:
	return _in_way_off(z, float(k[2]) if k.size() >= 3 else INF, c, near)

## Seconds until those on this crossing have left the lane of a car. INF if somebody stands or turns round on it.
func _free_in_off(z: Zebra, off: float) -> float:
	var sec := 0.0
	var ax := z.across.x
	var az := z.across.y
	var mx := z.mid.x
	var mz := z.mid.y
	for p: People.Person in z.who:
		var to := off - ((p.pos.x - mx) * ax + (p.pos.z - mz) * az)
		var v := sin(p.want) * ax + cos(p.want) * az
		if absf(v) < 0.5 or not p.moving: return INF
		var av := absf(v)
		to = to if v > 0.0 else -to
		if to > -0.9 and to < 4.5: sec = maxf(sec, (to + 0.9) / (p.speed * av))
	return sec

func _free_in(z: Zebra, k: Array) -> float:
	return _free_in_off(z, float(k[2]) if k.size() >= 3 else INF)

## Do cars have to stop for those who wait at this crossing (§ 26)? Not in the gap that people leave to them, and not while
## another car is driving over it: nobody can set foot on it before that one is gone, so there is time for this one as well.
func _asked(z: Zebra) -> bool:
	return z.ask and z.turn <= 0 and not z.clears and not (smart and z.car and not z.busy and z.asking < 2.5)

## Is a car on its way to this crossing that could still use the gap?
func _needed(z: Zebra) -> bool:
	for w: Way in z.lanes:
		var zd: float = z.lanes[w]
		var check_next := w.node == "" and not w.turns.is_empty() and zd >= w.length
		for c in w.cars:
			var near := zd - c.d
			if near > 0 and near < 9 and (c.v > 0.5 or near < 4) and (not check_next or z.lanes.has(next(c))): return true
	return false

## Is there a place for this car between the crossing k on its n-th way from here and the next junction, even if everybody
## there has to stop? If not, can it drive on into the junction?
func _fits_behind_d(c: Car, n: int, kd: float) -> bool:
	var q := next(c, n)
	var room: float = q.length - kd - rim
	var behind := false      # somebody who has yet to wait at the junction
	for o in q.cars:
		if o == c or o.d <= kd or _gone_soon(o, q) and (o.lead == null or o.lead.v > 2.0): continue
		room -= o.half * 2 + 0.8
		behind = true
	for i in range(n + 1, n + 4):
		q = next(c, i)
		if q == null: return true      # leaves the town
		if q.node != "": break
		room += q.length
		for o in q.cars:
			if _gone_soon(o, q): continue
			room -= o.half * 2 + 0.8
			behind = true
	if room > c.half * 2: return true
	if smart and behind: return false      # (nobody gets into the junction before those in front)
	if q.node == "" or room <= 0: return false
	if smart and q.from.ring:      # there cars drive on until somebody stands in front of them, so there must be a place as well
		for w: Way in q.from.turns:      # (up to somebody who does not get out of it)
			for o in w.cars: if w != q and o.d - o.half < _fork(w, q) and not _gone_soon(o, w.to) and room + maxf(0, o.d - o.half) < c.half * 2 + 0.8: return false
		var q_to := q.to
		room += q.length + q_to.length
		for o in q.cars: if not _gone_soon(o, q): room -= o.half * 2 + 0.8
		for o in q_to.cars: if not _gone_soon(o, q_to): room -= o.half * 2 + 0.8
		if room < c.half * 2: return false
	return may_enter(c, q)

func _fits_behind(c: Car, n: int, k: Array) -> bool:
	return _fits_behind_d(c, n, float(k[1]))

## Is there a place inside the junction to wait in front of this crossing, without standing on the one before it?
func _can_wait_d(c: Car, t: Way, kd: float) -> bool:
	return _room_before_d(t, kd) >= c.half * 2

func _can_wait(c: Car, t: Way, k: Array) -> bool:
	return _room_before_d(t, float(k[1])) >= c.half * 2

## Metres free for a car in front of this crossing.
func _room_before_d(t: Way, kd: float) -> float:
	var from := 0.0 if t.node != "" else -INF
	var lim := kd - 0.5
	for zr in t.z_items:
		var o := zr.d
		if o < lim: from = o + rim
	return kd - rim - 0.05 - from

func _room_before(t: Way, k: Array) -> float:
	return _room_before_d(t, float(k[1]))

## Is anybody coming who could use a green light? Not who cannot go anyway because the street behind is full, or the place there
## is somebody else's. ending: green is about to be over. Who comes and will find the street behind full does not keep it green then, or they
## would stop at a green light, and that would turn yellow a moment later: as in a real city it is yellow before they are there.
func queue(node: String, phase: int, ahead := 1.1, ending := false) -> bool:
	var spot_from: Dictionary = signals.spots[node].from
	for w: Way in into.get(node, []):
		if int(spot_from.get(w.a, 0)) != phase: continue
		if smart:      # nor those behind them
			var first: Car = null
			for c in w.cars: if first == null or c.d > first.d: first = c
			if first and first.why == ROOM and first.v < 0.3 and first.still > 2 and not _has_place(first): continue
			if ending and first and _shut_out(first, node): continue
			if first == null and w.back and w.length < BIT:
				for c in w.back.cars: if w.back.length - c.d + minf(w.halt, w.length) - c.half <= 1.5 + c.v * ahead: return true
		var stop_d := minf(w.halt, w.length)
		for c in w.cars:
			if stop_d - c.d - c.half > 1.5 + c.v * ahead: continue
			if not smart and c.why == ROOM and c.v < 0.3 and c.still > 2: continue
			return true
	return false

## Has the first car of one of this phase's streets stood there for so long, and there is room for it behind the junction, or will be in a moment?
func overdue(node: String, phase: int, secs: float) -> bool:
	var spot_from: Dictionary = signals.spots[node].from
	for w: Way in into.get(node, []):
		if int(spot_from.get(w.a, 0)) != phase: continue
		var c := _head(w)
		if c and c.still > secs and minf(w.halt, w.length) - c.d - c.half < 1.5 and (c.why != ROOM or _has_place(c) or _soon_empty(c)): return true
	return false

## Will this car, which comes up to the junction, find no place behind it, and nobody there who is about to leave?
func _shut_out(c: Car, node: String) -> bool:
	var t := next(c)
	if t == null or t.node != node or node in c.held or t.to.ring or t.to.length < c.half * 2 + 0.9: return false
	return not _has_place(c) and not _soon_empty(c)

## Does the queue behind the junction, which leaves no room for this car, have green itself right now? (a bus needs more room than the
## cars from the other streets, which fill every gap before it: it never got off with a green of five seconds)
func _soon_empty(c: Car) -> bool:
	var t := next(c)
	return t != null and t.node != "" and signals.spots.has(t.to.b) and signals.open(t.to.b, t.to.a)

## Is one of this phase's streets so full that somebody at the junction before it cannot go on? (as sensors for tailbacks tell in a real city)
func spills(node: String, phase: int, reach := 13.0) -> bool:
	var spot_from: Dictionary = signals.spots[node].from
	for w: Way in into.get(node, []):
		if int(spot_from.get(w.a, 0)) != phase or w.length > reach or w.cars.is_empty(): continue
		for u: Way in into.get(w.a, []):
			var c := _head(u)
			if c and c.why == ROOM and c.still > 1 and next(c) and next(c).to == w: return true
		var hs: Variant = holds.get(w.a)
		if hs != null:
			for q: Array in hs:      # or stands in that junction already, as with a light right behind a roundabout
				if q[1].to == w and q[0].still > 1 and q[0].segs[q[0].si] == q[1]: return true
	return false

## People at a red light of this phase's street: they need another phase.
func people_wait(node: String, phase: int) -> bool:
	var arm_of := signals.arm_of
	for p: People.Person in people.kerb:
		if not p.asks: continue
		var a: Variant = arm_of.get(p.asks - 1)
		if a != null and a[0] == node and a[1] == phase: return true
	return false

# ---- driving ----
func at(s: Way, d: float) -> Vector2:
	d = clampf(d, 0.0, s.length)
	var cum := s.cum
	var pts := s.pts
	var i := clampi(cum.bsearch(d, false) - 1, 0, pts.size() - 2)
	var l := cum[i + 1] - cum[i]
	return pts[i].lerp(pts[i + 1], (d - cum[i]) / l if l > 0.0 else 0.0)

## How high above the ground
func high(s: Way, d: float) -> float:
	if s.up.is_empty(): return 0.0
	d = clampf(d, 0.0, s.length)
	var cum := s.cum
	var up := s.up
	var i := clampi(cum.bsearch(d, false) - 1, 0, up.size() - 2)
	var l := cum[i + 1] - cum[i]
	return lerpf(up[i], up[i + 1], (d - cum[i]) / l if l > 0.0 else 0.0)

func ahead(c: Car, f: float) -> Vector2:
	var segs := c.segs
	var nsegs := segs.size()
	var i := c.si
	var d := c.d + f
	var s := segs[i]
	while d > s.length and (c.loop or i < nsegs - 1):
		d -= s.length
		i = (i + 1) % nsegs
		s = segs[i]
	return at(s, d)

func _ahead_and_dir(c: Car, f: float) -> Vector2:
	var segs := c.segs
	var nsegs := segs.size()
	var i := c.si
	var d := c.d + f
	var s := segs[i]
	while d > s.length and (c.loop or i < nsegs - 1):
		d -= s.length
		i = (i + 1) % nsegs
		s = segs[i]
	var sl := s.length
	var dc := clampf(d, 0.0, sl)
	var pts := s.pts
	var cum := s.cum
	var np2 := pts.size() - 2
	var seg_idx := clampi(cum.bsearch(dc, false) - 1, 0, np2)
	var l := cum[seg_idx + 1] - cum[seg_idx]
	var p0 := pts[seg_idx].lerp(pts[seg_idx + 1], (dc - cum[seg_idx]) / l if l > 0.0 else 0.0)
	var d2 := d + 0.35
	var p1: Vector2
	if d2 <= sl:
		var dc2 := maxf(d2, 0.0)
		var si2 := seg_idx
		while si2 < np2 and cum[si2 + 1] < dc2: si2 += 1
		var l2 := cum[si2 + 1] - cum[si2]
		p1 = pts[si2].lerp(pts[si2 + 1], (dc2 - cum[si2]) / l2 if l2 > 0.0 else 0.0)
	else:
		var i2 := i
		var s2 := s
		while d2 > s2.length and (c.loop or i2 < nsegs - 1):
			d2 -= s2.length
			i2 = (i2 + 1) % nsegs
			s2 = segs[i2]
		p1 = at(s2, d2)
	c.front_dir = p1 - p0
	c.front_dir_ok = true
	return p0

func behind(c: Car, f: float) -> Vector2:
	var segs := c.segs
	var nsegs := segs.size()
	var i := c.si
	var d := c.d - f
	while d < 0 and (c.loop or i > 0):
		i = posmod(i - 1, nsegs)
		d += segs[i].length
	var s := segs[i]
	if d >= 0: return at(s, d)
	var a0 := at(s, 0.0)
	return a0 + (a0 - at(s, 0.4)).normalized() * -d

func next(c: Car, n := 1) -> Way:
	var segs := c.segs
	var sz := segs.size()
	if c.loop: return segs[posmod(c.si + n, sz)]
	var idx := c.si + n
	return segs[idx] if idx >= 0 and idx < sz else null

## Does this crossing belong to the cars right now?
func taken(i: int) -> bool:
	var z := zebras[i - 1]
	return z.car or z.clears or z.turn > 0 or signals.cars_first(i - 1)

func gap_ahead(c: Car) -> float:
	var best := 99.0
	var segs := c.segs
	var nsegs := segs.size()
	var si := c.si
	var cd := c.d
	var ch := c.half
	var cur := segs[si]
	var s := cur
	var base := -cd
	c.lead = null
	c.lead_v = 0.0
	if cur.cars.size() > 1:
		for o in cur.cars:
			if o == c or o.d <= cd: continue
			var g := o.d - cd - o.half - ch
			if g < best:
				best = g
				c.lead = o
				c.lead_v = o.v
	var is_loop := c.loop
	for n in range(1, 5):
		base += s.length
		if base > 11.0 or best < 99.0: break      # (nobody is nearer than whoever it has found already)
		var q_idx := posmod(si + n, nsegs) if is_loop else si + n
		if q_idx >= nsegs: break
		var q := segs[q_idx]
		if not q.cars.is_empty():
			for o in q.cars:
				if o == c: continue
				var g := o.d + base - o.half - ch
				if g < best:
					best = g
					c.lead = o
					c.lead_v = o.v
		if q.node != "" and s.turns.size() > 1:
			var ring_pad := 0.4 if smart and s.ring else 0.0
			var q_forks := q.forks
			for m in s.turns:
				if m == q or m.cars.is_empty(): continue
				var far: float = q_forks[m.i] if (smart and not m.from.ring and q_forks.has(m.i)) else _fork(m, q)
				for o in m.cars:
					var g := o.d + base - o.half - ch - ring_pad      # (out of a roundabout it bends: corners stick out)
					if o.d - o.half < far and g < best:
						best = g
						c.lead_v = o.v if smart else 0.0
		s = q
	# inside a junction paths fan out, so look at what is physically in front as well
	if cur.node != "" and c.pos != Vector2.INF:
		var cry := c.ry
		var fx := sin(cry)
		var fz := cos(cry)
		var cpx := c.pos.x
		var cpz := c.pos.y
		var c_high := c.high
		if smart and cur.from.turns.size() > 1:
			var cur_forks := cur.forks
			for m: Way in cur.from.turns:      # whoever turns off in front of it, until their tail is out of the way
				if m == cur or m.cars.is_empty(): continue
				var far: float = cur_forks[m.i] if (not m.from.ring and cur_forks.has(m.i)) else _fork(m, cur)
				for o in m.cars:
					var g := o.d - cd - o.half - ch
					if o.d > cd and o.d - o.half < far and g < best:
						best = g
						c.lead_v = o.v
		var hs: Variant = holds.get(cur.node)
		if hs != null:
			var cur_to := cur.to
			var mine := cur.length - cd
			for h: Array in hs:   # everybody in the junction, and nobody else, has a place there
				var o: Car = h[0]
				if o == c or o.segs.is_empty() or o.pos == Vector2.INF: continue
				var hw: Way = h[1]
				if smart and hw != cur and hw.to == cur_to and o.segs[o.si] == hw:      # into the same street: like a zip
					var its := hw.length - o.d
					var zg := mine - its - ch - o.half
					if its < mine and zg < best:
						best = zg
						c.lead_v = o.v
				if absf(o.high - c_high) > 1.5: continue      # it drives on another level
				var qx := o.pos.x - cpx
				var qz := o.pos.y - cpz
				var along := qx * fx + qz * fz
				if along > 0.3 and along < ch + o.half + 2.0 and absf(qx * fz - qz * fx) < 1.25:
					var cd_ry := cos(o.ry - cry)
					if cd_ry > -0.2:
						var g := along - ch - o.half
						if g < best:
							best = g
							c.lead_v = o.v * maxf(0.0, cd_ry) if smart else 0.0
	return best

## A car that has waited for people for a moment gets its turn; after that people come first again for a while.
func let_go(c: Car, zs: Array, dt: float) -> void:
	c.blocked += dt
	if c.blocked <= 1.2: return
	var long := c.why != FREE and now - c.asked > 30   # the crowd never ends: people leave a gap after all
	# people who have a green light are not asked to wait for a car that turns (StVO § 9, 3)
	if signals.on and not long:
		for z: Zebra in zs:
			if z.lit: return
	for z: Zebra in zs:
		if z.rest > 0 and z.turn <= 0 and not long: return
	var gap_t := 4.5 if smart else 3.0
	var rest_t := 9.5 if smart else 6.0
	for z: Zebra in zs:
		if z.turn <= 0:
			z.empty = 0.0
			z.clearing = 0.0
			z.turn = gap_t      # long enough for more than one car
			_wake_z(z)
			z.firm = long
			z.rest = rest_t      # counts from the start of the gap: after it the crossing is theirs for a while
	c.blocked = 0

func _let_go_one(c: Car, z: Zebra, dt: float) -> void:
	c.blocked += dt
	if c.blocked <= 1.2: return
	var long := c.why != FREE and now - c.asked > 30
	if signals.on and not long and z.lit: return
	if z.rest > 0 and z.turn <= 0 and not long: return
	if z.turn <= 0:
		z.empty = 0.0
		z.clearing = 0.0
		z.turn = 4.5 if smart else 3.0
		_wake_z(z)
		z.firm = long
		z.rest = 9.5 if smart else 6.0
	c.blocked = 0

func _let_go_way(c: Car, w: Way, dt: float) -> void:
	var n := w.z_count
	if n == 1:
		_let_go_one(c, w.z_items[0].z, dt)
		return
	c.blocked += dt
	if c.blocked <= 1.2: return
	var long := c.why != FREE and now - c.asked > 30
	if signals.on and not long:
		for zr in w.z_items:
			if zr.z.lit: return
	for zr in w.z_items:
		var z := zr.z
		if z.rest > 0 and z.turn <= 0 and not long: return
	var gap_t := 4.5 if smart else 3.0
	var rest_t := 9.5 if smart else 6.0
	for zr in w.z_items:
		var z := zr.z
		if z.turn <= 0:
			z.empty = 0.0
			z.clearing = 0.0
			z.turn = gap_t
			_wake_z(z)
			z.firm = long
			z.rest = rest_t
	c.blocked = 0

## Remembers why a car has to wait, and for whom.
func _no(c: Car, why: int, by: Car = null) -> bool:
	if why == ROOM and c.kept_out == INF: c.kept_out = now
	c.why = why
	c.by = by
	return false

## The car that stands at the end of a lane, about to turn.
func _head(w: Way) -> Car:
	var q: Car = null
	var stop_d := minf(w.halt, w.length) if smart else w.length
	var has_z := smart and w.z_count > 0
	var last_z := w.z_items[w.z_count - 1].d if has_z else 0.0
	for o in w.cars:
		if q and o.d < q.d: continue
		var line := stop_d
		if has_z and w.length - last_z - rim < o.half * 2 and o.d < last_z:      # a bus that does not fit in behind the crossing waits in front of it
			line = minf(line, last_z - rim)
		if line - o.d < o.half + 1.8: q = o
	if q == null and w.back and w.length < BIT:      # (most of whoever waits at the end of so short a street is still in the one before the bend)
		var b_len := w.back.length
		var stop_w := minf(w.halt, w.length)
		for o in w.back.cars:
			if (q == null or o.d > q.d) and b_len - o.d + stop_w < o.half + 1.8: q = o
	return q

func _last(w: Way) -> Car:
	var q: Car = null
	for o in w.cars: if q == null or o.d < q.d: q = o
	return q

func _may_go(c: Car, t: Way) -> bool:
	if smart and c.still > 0 and c.why != FREE and now < c.again: return false
	c.again = now + 0.04
	return may_enter(c, t)

## Room to turn in: nobody on a clashing path or on a crossing, space to leave the junction, and the roundabout goes first.
func may_enter(c: Car, t: Way) -> bool:
	var t_node := t.node
	if not holds.has(t_node): holds[t_node] = []
	var h: Array = holds[t_node]
	for q: Array in h:
		if q[0] == c: return true
	var inside := c.midst == t
	if c.why == FREE:
		c.asked = now
		c.kept_out = INF
	# keep the junction clear: there must be a place for this car behind it even if everybody there has to stop
	var t_to := t.to
	var t_from := t.from
	var size := c.half * 2.0 + 0.9
	var short := not t_to.ring and t_to.length < size and not t_to.on
	var need := size
	var coming: Car = null
	for q: Array in h:
		var o: Car = q[0]
		if q[1].to == t_to and o.segs[o.si] != t_to:
			coming = o
			need += o.half * 2.0 + 0.9
	if smart and t_from.ring:
		# who is in a roundabout moves up to whoever is in front, on the way round as well as out of it, but nobody stops with their
		# tail where others drive in and out (§ 11.1)
		if not t_to.ring and not c.push:
			var o := _no_place_behind(c, t_to)
			if o: return _no(c, ROOM, o)
	elif t_to.ring:
		if not c.push:
			for o in t_to.cars:
				if o.d - o.half < size and o.v < 2: return _no(c, ROOM, o)
			if not t_from.ring and _is_full(circles[t_to.circle], _in_circle(t_to.circle)): return _no(c, WAIT)
			if not t_from.ring:
				var o := _jam_at_exit(c, t)
				if o: return _no(c, ROOM, o)
	elif short:
		# (§ 11.1: with room for one car only, the one in front must be sure to leave it, or both junctions block each other)
		if smart:
			var blocked_s := coming != null and not _gone_soon(coming, t_to)
			if not blocked_s:
				for o in t_to.cars:
					if not _gone_soon(o, t_to):
						blocked_s = true
						break
			if blocked_s: return _no(c, ROOM, coming if coming else _last(t_to))
		elif coming or not t_to.cars.is_empty(): return _no(c, ROOM, coming if coming else _last(t_to))
	elif not c.push:
		var end := _end(t_to, c)
		for o in t_to.cars: if o.d < end and not _moves_on(o, t_to): need += o.half * 2.0 + 0.9
		var over := end + _beyond(t_to) + 0.9 - need
		if smart and over >= 0 and not _fits(c, t, h): over = -size
		elif smart and over < 0 and _sees_room(c, t_to, h): over = 0
		if over < 0 and not _drains(t_to, h, over): return _no(c, ROOM, coming if coming else _last(t_to))
		var first: Car = null if inside else _zip(t)      # who waits in the junction already is in the way of all the others there: it goes first
		if first: return _no(c, ROOM, first)
	if smart and not inside and not t_to.ring and not t_from.ring and not c.push and _would_stop_in(c, t, h):
		if c.v < 0.4: _let_go_one(c, t_to.z_items[0].z, _step)
		return _no(c, WAIT)
	if not t_to.tracks.is_empty() and t_to.tracks[0][0] < c.half * 2.0 + 1.4:   # the barrier right behind the junction
		var k: Array = t_to.tracks[0]
		if shut.call(k[2].x, k[2].y): return _no(c, WAIT)
		for o in t_to.cars: if o.d - o.half < k[1] + c.half * 2.0 + 0.9: return _no(c, ROOM, o)
	# red is red (§ 37). Who had to let oncoming traffic pass while it was green clears the junction when the lights change.
	if signals.on and not inside and not signals.open(t_node, t_from.a):
		var to_line := _to_line(c, t)
		var makes := smart and _makes_it(c, t_node, t_from.a, to_line - c.half - t_from.length + minf(t_from.halt, t_from.length))
		var clears := t.left and (c.why == YIELD or c.why == CLASH) and signals.clearing(t_node, t_from.a) and (not smart or to_line - c.half < 1.5)
		if not makes and not clears:
			c.red = true
			c.red_at = now
			return _no(c, WAIT)
	c.red = false
	if not t.clash.is_empty() or not t.beside.is_empty():
		for q: Array in h:
			var qw: Way = q[1]
			var qi := qw.i
			var qo: Car = q[0]
			if qo.midst == qw and _is_oncoming(qw, t): continue
			if t.beside.has(qi) and maxf(c.half, qo.half) > 2 and not _is_past(qo, qw, 0): return _no(c, CLASH, qo)
			if t.clash.has(qi) and not _is_past(qo, qw, t.clash[qi]) and not (smart and _will_be_past(c, t, qo, qw)): return _no(c, CLASH, qo) or not inside and _moves_up(c, t, h)
	if t.z_count > 0:
		var ch2 := c.half * 2.0
		for zr in t.z_items:
			var z := zr.z
			var zd := zr.d
			var ask_z := z.ask and _asked(z)
			var z_hit := z.busy or ask_z
			if smart and z_hit:      # somebody waits in front of it already, and there is no room for two
				var room := zr.room_before - ch2
				var any_in_t := false
				for o: Array in h:
					if o[1] != t: continue
					var oc: Car = o[0]
					var os := oc.segs[oc.si]
					if os == t_to: continue
					any_in_t = true
					if (oc.d if os == t else 0.0) < zd: room -= oc.half * 2.0 + 0.8
				if room < 0 and any_in_t: return _no(c, WAIT)
			if smart and (zr.room_before >= ch2 or (not (z.busy and _in_way_off(z, zr.off, c)) and not ask_z)): continue   # whoever turns waits right in front of the crossing (§ 9.3)
			if z_hit:
				if c.v < 0.4: _let_go_way(c, t, _step)
				return _no(c, WAIT)
	if smart and t_to.ring and not t_from.ring:
		var o := _in_the_ring(c, t)
		if o: return _no(c, YIELD, o)
	elif not t_from.ring:
		var ir: Variant = in_ring.get(t_node)
		if ir != null:
			for u: Way in ir:
				if not t.clash.has(u.i): continue
				var ufl := u.from.length
				for o in u.from.cars:
					if ufl - o.d < 3.6 and o.v > 0.3 and next(o) == u: return _no(c, WAIT)
		var o := _right_of_way(c, t)
		if o: return _no(c, YIELD, o) or not inside and _moves_up(c, t, h)
	var waits: Car = null if inside else _let_in(c, t)
	if waits: return _no(c, YIELD, waits)
	# a street too short to wait in: only go when the way through the junction behind it is free as well
	var on := next(c, 2 if c.segs[c.si] == t else 4 if next(c, 2) == t else 3)
	# (the same for a bus that fits neither in front of the crossing there nor behind it: it would block this one)
	if (short and c.half > t.stand or smart and not t_to.ring and c.half * 2.0 > _longest(t_to)) and not (smart and t_from.ring) and on and on.node != "" and on != t and not may_enter(c, on): return false
	_hold(c, t, h)
	t_to.fed_by = t_from
	if smart: t_to.fed[t_from] = now
	c.why = FREE
	c.by = null
	c.push = false
	if t.z_count > 0:
		var ch2_c := c.half * 2.0
		for zr in t.z_items:
			if not smart or zr.room_before < ch2_c: _claim(zr.z)
	return true

func _hold(c: Car, t: Way, h: Array) -> void:
	h.append([c, t])
	if not t.node in c.held: c.held.append(t.node)

## Do these two come from opposite sides while the lights are green for both?
func _is_oncoming(w: Way, t: Way) -> bool:
	var a := w.from.pts
	var b := t.from.pts
	return (a[-1] - a[-2]).normalized().dot((b[-1] - b[-2]).normalized()) < -0.7

## Whoever turns left does not wait behind the line for a gap in the oncoming traffic, but drives up to where that passes (§ 9.3). Those
## who follow come closer, and get past if there is room; when the lights change, it clears the junction (§ 11.3).
func _moves_up(c: Car, t: Way, h: Array) -> bool:
	if not smart or not t.left or c.half > 1.4 or not signals.on or not signals.open(t.node, t.from.a) or t.to.ring or t.from.ring: return false
	for q: Array in h:
		if q[1] == t and q[0].midst == t: return false
		if t.clash.has(q[1].i) and not _is_past(q[0], q[1], t.clash[q[1].i]) and not _is_oncoming(t, q[1]): return false
	if t.front < 0:
		t.front = t.length
		for w: Way in into[t.node]: for u in w.turns: if t.clash.has(u.i) and _is_oncoming(t, u): t.front = minf(t.front, _until(t, u) - 0.1)
		for zr in t.z_items: t.front = minf(t.front, zr.d - rim - 0.1)
	if t.front < 1.0 or t.front >= t.length: return false
	c.midst = t
	c.front = t.front
	_hold(c, t, h)
	return true

const CLEARS := 6.0        # after so long in the middle it goes on up to the bumper of the one in front: it is in everybody's way (§ 11.3)

## Is there a gap now? It asks as if it stood at the line still.
func _turns_now(c: Car) -> bool:
	if now < c.looks: return false
	c.looks = now + 0.1
	var t := c.midst
	var h: Array = holds[t.node]
	for i in h.size():
		if h[i][0] == c and h[i][1] == t:
			h.remove_at(i)
			c.held.erase(t.node)
			break
	if c.still > CLEARS: c.push = true
	if may_enter(c, t):
		c.midst = null
		return true
	_hold(c, t, h)
	return false

## Traffic that never ends: somebody who could go first holds back for whoever has waited in front of the junction for so long, if
## they can still stop (§ 11.3). Who does this car let in?
const GIVE_UP := 20.0
const WAVE := 6.0         # so many seconds they hold back; if nothing comes of it, everybody drives on and tries again later
var waved := {}           # junction -> [who is let in, since when]
func _let_in(c: Car, t: Way) -> Car:
	var t_node := t.node
	if not smart or (signals.on and signals.spots.has(t_node)): return null
	var w_entry: Variant = waved.get(t_node)
	if w_entry != null and now - float(w_entry[1]) > WAVE * 2.0:
		waved.erase(t_node)
		w_entry = null
	if w_entry == null:
		var first: Car = null
		for w: Way in into[t_node]:
			if w.cars.is_empty() and (w.back == null or w.length >= BIT or w.back.cars.is_empty()): continue
			var o := _head(w)
			if o == null or o.v > 0.3 or o.why == FREE or now - o.asked < GIVE_UP or (first != null and first.asked <= o.asked): continue
			var u := next(o)
			if u and u.node == t_node and (o.why != ROOM or u.to.ring): first = o
		if first == null: return null
		w_entry = [first, now]
		waved[t_node] = w_entry
	var q: Car = w_entry[0]
	if q == c or now - float(w_entry[1]) > WAVE or now - c.asked > GIVE_UP: return null
	var its := next(q)
	if its == null or its.node != t_node or q.segs[q.si] != its.from or not its.clash.has(t.i): return null
	return q if _to_line(c, t) - c.half > c.v * c.v / 10.0 else null

## Streets into a full one take turns like a zip (§ 7.4): the last car came from here, now it is the turn of another street. With
## three of them, of the one whose last car is longest ago, or two would take turns for ever. The car that goes before those of t.
func _zip(t: Way) -> Car:
	var t_to := t.to
	var t_from := t.from
	var t_node := t.node
	var smart_ := smart
	if not smart_ and t_to.fed_by != t_from: return null
	var fed := t_to.fed
	var mine: float = fed.get(t_from, -1.0)
	for w: Way in into[t_node]:
		if w == t_from or (smart_ and fed.get(w, -1.0) >= mine): continue
		var o := _head(w)
		if o:
			var no := next(o)
			if no and no.to == t_to and _has_turn(o, t_node, w): return o
		elif smart_ and w.length < CLOSE_TWIN and w.a != t_from.a:      # nobody stops in there: whoever comes through it waits at the junction before it
			var in_wa: Variant = into.get(w.a)
			if in_wa == null: continue
			for u: Way in in_wa:
				o = _head(u)
				if o == null: continue
				var no := next(o)
				if no == null or no.to != w: continue
				var no3 := next(o, 3)
				if no3 and no3.to == t_to and _has_turn(o, w.a, u): return o
	return null

## (who has seen a whole round of lights keeps their turn while they have red or let somebody pass, or the others would fill every gap)
func _has_turn(o: Car, node: String, w: Way) -> bool:
	if o.why == ROOM and ((not signals.on or signals.open(node, w.a)) or now - o.asked > 25): return true
	return smart and (o.why == WAIT or o.why == YIELD or o.why == CLASH) and now - o.kept_out > 20

## Metres free behind the end of a street that only goes round a bend there, as at the city gates. The place behind a junction
## does not end at a bend.
func _beyond(w: Way) -> float:
	if w.on == null: return 0.0
	var free := w.on.length
	for o in w.on.cars: if o.v < 2.0 or o.lead and o.lead.v < 2.0: free = minf(free, o.d - o.half)
	return maxf(free, 0.0)

## Has a car that found the next street full got a place there by now?
func _has_place(c: Car) -> bool:
	var t := next(c)
	if t == null or t.node == "" or t.to.ring or t.to.length < c.half * 2 + 0.9 and not t.to.on: return false
	var h: Array = holds.get(t.node, [])
	var need := c.half * 2
	for q: Array in h: if q[1].to == t.to and q[0].segs[q[0].si] != t.to: need += q[0].half * 2 + 0.9
	var end := _end(t.to, c)
	for o in t.to.cars: if o.d < end and not _moves_on(o, t.to): need += o.half * 2 + 0.9
	return (need <= end + _beyond(t.to) or smart and _sees_room(c, t.to, h)) and _fits(c, t, h) and _zip(t) == null

## Are there people on the first crossing behind the junction, or about to step on it, and is the bit of street in front of it taken?
## Then this car would have to wait for them in the junction, in everybody's way (§ 11.1).
func _would_stop_in(c: Car, t: Way, h: Array) -> bool:
	var t_to := t.to
	if t_to.z_count == 0: return false
	var z0 := t_to.z_items[0]
	var z := z0.z
	var asked := z.ask and _asked(z)
	if not z.busy and not asked: return false
	var kd := z0.d
	var room := kd - rim - c.half * 2.0
	var stands := false
	for o in t_to.cars:
		if o.d - o.half > kd: continue
		room -= o.half * 2.0 + 0.8
		stands = stands or o.v < 0.3
	for q: Array in h:
		if q[1].to == t_to and q[0].segs[q[0].si] != t_to: room -= q[0].half * 2.0 + 0.8
	if room >= 0: return false
	return stands or asked or _free_in_off(z, z0.off) > (t.length + kd) / 5.0      # (or they are off it before this car gets there)

## How long may a car be to find a place in this street clear of its crossings?
func _longest(w: Way) -> float:
	var n := w.z_count
	if n == 0: return INF
	var zi := w.z_items
	var most := zi[0].d - rim
	for i in n:
		var prev := zi[i].d
		var nxt := zi[i + 1].d - rim if i + 1 < n else w.length
		most = maxf(most, nxt - prev - rim)
	return most

## Where the first car in this street has to stop: at the line of the red light, which may be a good way in front of the junction. (Who is
## longer than all that is meant by the whole street, or they would never get in.)
func _end(w: Way, c: Car) -> float:
	if not signals.on or w.halt >= w.length or w.halt <= c.half * 2: return w.length
	# (at a green light nobody stops at the line, as long as everybody drives)
	if signals.open(w.b, w.a) and signals.green_left(w.b) >= SURE:
		for o in w.cars:
			if o.v <= 1.0: return w.halt
		return w.length
	return w.halt

## Nobody stops on a crossing, so a street with one has room for fewer cars than its length says: those behind it, and those in
## front of it. Is there a place for one more, if everybody there who is not about to leave has to stop?
func _fits(c: Car, t: Way, h: Array) -> bool:
	var w := t.to
	var zc := w.z_count
	if zc == 0: return true
	if c.half * 2 > _longest(w): return true         # something as long as a bus fits nowhere without its tail on a crossing
	if _sees_room(c, w, h): return true
	var k := zc - 1
	var end := _end(w, c)
	var there := _fit_cars
	there.clear()
	for o in w.cars:
		if o.d < end and not _moves_on(o, w): there.append(o)      # (who is over the line of the red light takes no place in front of it)
	var n_w := there.size()
	for i in range(1, n_w):
		var cur := there[i]
		var cur_d := cur.d
		var j := i - 1
		while j >= 0 and there[j].d < cur_d:
			there[j + 1] = there[j]
			j -= 1
		there[j + 1] = cur
	for q: Array in h:
		if q[1].to == w and q[0].segs[q[0].si] != w: there.append(q[0])
	if there.is_empty(): return true
	there.append(c)
	var zi := w.z_items
	while k >= 0 and zi[k].d > end: k -= 1
	var free := end - (zi[k].d + rim if k >= 0 else 0.0) + 0.9
	for o in there:
		var size := o.half * 2.0 + 0.9
		while free < size:
			if k < 0: return false
			end = zi[k].d - rim
			k -= 1
			free = end - (zi[k].d + rim if k >= 0 else 0.0) + 0.9
		free -= size
	return true

## Everybody in this street stands, and nobody else is about to come: then one can see how much room there is behind them.
func _sees_room(c: Car, w: Way, h: Array) -> bool:
	if w.cars.is_empty(): return false
	for o in w.cars:
		if o.v > 0.05: return false
	for q: Array in h:
		if q[1].to == w and q[0].segs[q[0].si] != w: return false
	var last := _last(w)
	var tail := last.d - last.half
	var from := 0.0
	for zr in w.z_items:
		if zr.d - rim < tail: from = zr.d + rim
	return tail - from > c.half * 2 + 0.62

## The light has turned yellow: does this car get over the line before it is red, so many metres away, just by driving on? Then it
## does, as everybody would, instead of braking hard (§ 37: who can still stop in front of the line without that, and would be late, stops).
func _makes_it(c: Car, node: String, from: String, far: float) -> bool:
	var rest := signals.yellow_left(node, from)
	return rest > 0.2 and c.v > 1.5 and far / minf(c.v, 3.5) < rest - 0.4      # (it slows down for the junction)

## Metres from the middle of a car to the end of the street in front of t, also while it is still a junction or two before that.
func _to_line(c: Car, t: Way) -> float:
	var far := -c.d
	var segs := c.segs
	var sz := segs.size()
	var si := c.si
	if segs[si] == t: return far
	var is_loop := c.loop
	for n in 5:
		var idx := (si + n) % sz if is_loop else si + n
		if idx >= sz: break
		var s := segs[idx]
		far += s.length
		if s == t.from: return far
	return t.from.length - c.d

## Whoever is in the roundabout and comes past goes first, whether they drive or stand (§ 8, 1a). Is there somebody who would
## be there before this car has driven in?
func _in_the_ring(c: Car, t: Way) -> Car:
	var ir: Variant = in_ring.get(t.node)
	if ir == null: return null
	var w_entry: Variant = waved.get(t.node)
	var let: bool = w_entry != null and w_entry[0] == c and now - float(w_entry[1]) <= WAVE      # those who come later will hold back for this car as well, see _let_in
	var to_l := _to_line(c, t) - c.half
	for u: Way in ir:
		if not t.clash.has(u.i): continue
		var in_ := _time(c, to_l + _until(t, u)) + 0.6
		var uf := u.from
		var ufl := uf.length
		for o in uf.cars:
			if o.why == YIELD and o.by == c: continue      # (it lets this one in)
			if o.why == ROOM and o.still > 0.5: continue      # (they wait for a place in the street they want to leave by, and let others in)
			var no := next(o)
			if no != u: continue
			if let and not t.node in o.held and ufl - o.d - o.half > o.v * o.v / 10.0: continue
			if (ufl - o.d - o.half) / maxf(o.v, 2.5) < in_: return o
		var hs: Variant = holds.get(uf.a)
		if hs != null:
			for q: Array in hs:      # those about to come into this part of it
				var tw: Way = q[1]
				if tw.to != uf: continue
				var o: Car = q[0]
				var os := o.segs[o.si]
				if os == uf: continue
				if next(o, 2 if os == tw else 3) != u: continue
				if let and not t.node in o.held: continue
				var far: float = ufl - o.half + tw.length + (-o.d if os == tw else tw.from.length - o.d)
				if far / maxf(o.v, 2.5) < in_: return o
	return null

const EMPTY := 2             # with so few cars in the roundabout one of them may wait in it for a jammed exit: the next green clears it. A second one would block it
const LET_GO_ON := 8.0      # metres of a queue that will be gone from in front of a green light until somebody has come round the roundabout
## Who could not leave the roundabout again does not drive into it (§ 11.1): two that lie close together would block each other for
## good. Is the street they want to leave by jammed, and full once everybody has come who is in the roundabout and wants to go there, too?
func _jam_exit_hits(o: Car, w: Way) -> int:
	var segs := o.segs
	var sz := segs.size()
	var si := o.si
	var is_loop := o.loop
	var hits := 0
	for n in 24:
		var idx := (si + n) % sz if is_loop else si + n
		if idx >= sz: break
		var y := segs[idx]
		if y == w: hits += 1
		if n > 1 and y.node == "" and not y.ring: break
	return hits

func _jam_at_exit(c: Car, t: Way) -> Car:
	var x: Way = null
	var start_n := 4 if next(c, 2) == t else 3
	for n in range(start_n, 24, 2):
		x = next(c, n)
		if x == null or x.node == "" or not x.to.ring: break
	if x == null or x.node == "" or not x.from.ring: return null
	var w := x.to
	var jam: Car = null
	var end := _end(w, c)
	var free := end - c.half * 2.0
	if signals.on and signals.spots.has(w.b) and signals.open(w.b, w.a): free += minf(LET_GO_ON, w.length)      # that queue is moving off right now
	var w_short := w.length < CLOSE
	for o in w.cars:
		if o.d >= end: continue
		free -= o.half * 2.0 + 0.9
		if (o.v < 1.0 or w_short) and (jam == null or o.d < jam.d): jam = o      # (a short one is full before anybody gets there)
	if jam == null: return null
	var behind := false      # does anybody wait for it in the roundabout already?
	var ch2 := c.half * 2.0
	for zr in w.z_items:
		if zr.d - rim < ch2: free -= zr.d + rim      # nobody stops on a crossing, nor with their tail in the roundabout in front of it
	var c_ways: Array[Way] = circles[t.to.circle].ways
	for u in c_ways:
		for o in u.cars:
			var hits := _jam_exit_hits(o, w)
			if hits > 0:
				free -= (o.half * 2.0 + 0.9) * hits
				behind = true
		if u.node == "":
			var hs: Variant = holds.get(u.a)
			if hs != null:
				for q: Array in hs:      # and those about to come in
					var tw: Way = q[1]
					var o: Car = q[0]
					if tw.to == u and not tw.from.ring and o.segs[o.si] == tw.from:
						var hits := _jam_exit_hits(o, w)
						if hits > 0:
							free -= (o.half * 2.0 + 0.9) * hits
							behind = true
	if signals.on and not behind and _in_circle(t.to.circle) <= EMPTY: return null
	if free >= 0: return null
	# (whoever has stood here for so long while others kept filling that street goes as well, as soon as everybody in the roundabout drives)
	if now - c.asked > GIVE_UP:
		var all_moving := true
		for u in c_ways:
			for o in u.cars:
				if o.v <= 0.3:
					all_moving = false
					break
			if not all_moving: break
		if all_moving: return null
	return jam

## Is there no place for all of this car in the street it wants to leave the roundabout by, once everybody in front of it has closed up
## behind those who stand there? Then the last of them.
func _no_place_behind(c: Car, w: Way) -> Car:
	var there := _fit_cars
	there.clear()
	for o in w.cars:
		if o != c: there.append(o)
	var n_w := there.size()
	for i in range(1, n_w):
		var cur := there[i]
		var cur_d := cur.d
		var j := i - 1
		while j >= 0 and there[j].d < cur_d:
			there[j + 1] = there[j]
			j -= 1
		there[j + 1] = cur
	var hs: Variant = holds.get(w.a)
	if hs != null:
		for q: Array in hs:
			if q[1].to == w and q[0] != c and q[0].segs[q[0].si] != w: there.append(q[0])      # and those on their way into it
	var tail := INF
	var last: Car = null
	for o in there:
		var stands := o.v < 0.3 and o.still > 0.5
		if stands and o.segs[o.si] == w: tail = o.d - o.half - 0.7
		elif tail < INF: tail -= o.half * 2.0 + 0.7
		if tail < INF: last = o
	if last == null: return null
	var ch2 := c.half * 2.0
	for zr in w.z_items:
		var z := zr.d
		if tail > z - rim and z - rim < ch2: tail -= z + rim
	return last if tail < ch2 - (1.2 if signals.on else 0.0) else null      # (with lights that queue is sure to move on with the next green)

## Has this car, which turns along w, left the part of it that lies in the way of somebody else? d: where that part ends.
func _is_past(o: Car, w: Way, d: float) -> bool:
	if d == INF: return false
	var s := o.segs[o.si]
	if smart and s != w and s != w.to and next(o, -2) == w: return w.length + w.to.length + o.d - o.half > d + 0.2      # in the next junction already
	return (o.d if s == w else w.length + o.d if s == w.to else -9.0) - o.half > d + 0.2

## Is this car, at the end of a street or on its way there, sure to leave it, because the next junction is already its own?
func _moves_on(o: Car, w: Way) -> bool:
	return smart and o.v > 1.0 and w.b in o.held

## The same for whoever looks for a place behind a crossing: they must not trust somebody who has a jam ahead.
func _gone_soon(o: Car, w: Way) -> bool:
	if not _moves_on(o, w): return false
	if w.ring:      # (there everybody has the next junction, but may have to stop in it)
		var t := next(o)
		if t != null and t.from != w: t = next(o, 2)
		if t == null or t.to.ring: return false
		var t_to := t.to
		if t_to.length < 5 and not t_to.cars.is_empty(): return false
		for x in t_to.cars:
			if x.v < 1.5: return false
	return o.lead == null or o.lead.v > 1.0

## The street behind the junction is full for the moment, but it moves: will enough of those in it, and of those about to come
## in, be gone by the time one gets there? Only who drives counts, from the front on, who may go on, and finds room there
## itself, so that a jam never reaches the junction. room: what is missing (< 0).
const CLOSE := 24.0          # metres between two junctions that can block each other
const BIT := 5.0             # a street so short that somebody waiting at its end does not fit into it
const CLOSE_TWIN := 5.0      # ... so close that they are one junction, see Signals.Box
const SURE := 3.0            # seconds of green that whoever counts on a queue to move needs at least, or they get stuck in the junction
const CLOSE_LIT := 9.0      # ... with lights, where every queue moves on sooner or later
func _drains(w: Way, h: Array, room: float) -> bool:
	if not smart or w.length < ((3.5 if signals.spots.has(w.b) else CLOSE_LIT) if signals.on else CLOSE): return false
	var d_cars := _drain_cars
	d_cars.clear()
	_drain_dists.clear()
	var wl := w.length
	for x in w.cars:
		d_cars.append(x)
		_drain_dists.append(wl - x.d)
	for q: Array in h:
		var qw: Way = q[1]
		var qo: Car = q[0]
		if qw.to != w or qo.segs[qo.si] == w: continue
		d_cars.append(qo)
		_drain_dists.append(wl + (qw.length - qo.d if qo.segs[qo.si] == qw else qw.length + 3.0))
	var n_all := d_cars.size()
	for i in range(1, n_all):
		var cur_c := d_cars[i]
		var cur_d := _drain_dists[i]
		var j := i - 1
		while j >= 0 and _drain_dists[j] > cur_d:
			d_cars[j + 1] = d_cars[j]
			_drain_dists[j + 1] = _drain_dists[j]
			j -= 1
		d_cars[j + 1] = cur_c
		_drain_dists[j + 1] = cur_d
	var left := _drain_left
	left.clear()
	var sig_on := signals.on
	var stop_d := minf(w.halt, wl)
	for idx in n_all:
		var o := d_cars[idx]
		if o.v < 1.2 or o.loop: return false
		var size := o.half * 2.0 + 0.9
		var t: Way = null
		for n in range(1, 4):
			var x := next(o, n)
			if x and x.from == w: t = x
		if t:
			# (it is enough if each of them gets over its line, at yellow if need be. That a light two junctions on will soon change is no reason to stop at a green one)
			if sig_on and signals.lasts(t.node, w.a) < maxf(0.0, _drain_dists[idx] - o.half - wl + stop_d) / maxf(o.v, 2.6): return false
			var t_to := t.to
			if not left.has(t_to):
				var free := t_to.length + 0.9
				for x in t_to.cars: free -= x.half * 2.0 + 0.9
				var th: Variant = holds.get(t.node)
				if th != null:
					for x: Array in th:
						if x[1].to == t_to and x[0] != o and x[0].segs[x[0].si] != t_to: free -= x[0].half * 2.0 + 0.9
				left[t_to] = free
			var rem := left[t_to] - size
			left[t_to] = rem
			if rem < 0: return false
		elif o.errand: return false      # (else it leaves the town here)
		room += size
		if room >= 0: return true
	return false

## Seconds until a car has gone so far, if it sets off now and turns.
func _time(c: Car, far: float) -> float:
	const PULL := 2.4
	const TOP := 3.1
	if far <= 0: return 0.0
	var v := minf(c.v, TOP)
	var wakes := 0.1 + c.calm * 0.25 if c.v < 0.05 else 0.0      # who stands needs a moment to set off
	var until := (TOP * TOP - v * v) / (2 * PULL)
	return wakes + ((sqrt(v * v + 2 * PULL * far) - v) / PULL if far < until else (TOP - v) / PULL + (far - until) / TOP)

## How far along t one gets before coming close to u.
func _until(t: Way, u: Way) -> float:
	if not t.near.has(u.i):
		for w: Way in [t, u]:
			if w.dots.is_empty(): for i in ceili(w.length / 0.3) + 1: w.dots.append(at(w, minf(i * 0.3, w.length)))
		var far := t.length
		for i in t.dots.size():
			for p in u.dots:
				if p.distance_squared_to(t.dots[i]) < 2.9:
					far = minf(far, maxf(0, i * 0.3 - 0.3))
					break
			if far < t.length: break
		t.near[u.i] = far
	return t.near[u.i]

## Seconds until this car, on its way through the junction along w, is out of the way of t. INF if that is not sure, because
## there are people or a slow car in front of it.
func _clears(o: Car, w: Way, t: Way) -> float:
	var d: float = t.clash.get(w.i, INF)
	if d == INF or o.v < 1.0: return INF
	var s := o.segs[o.si]
	var on := o.d if s == w else w.length + o.d if s == w.to else o.d - s.length if s == w.from else -INF
	if o.lead and o.lead.v < 1.5: return INF
	for k in w.zebras:
		var near: float = k[1] - rim - on - o.half
		if near < -0.3: continue      # it is on it already
		var z := zebras[int(k[0])]
		if _in_way(z, k, o, near) or _asked(z) and near > 1.0: return INF
	var far := maxf(0, d + 0.2 + o.half - on)
	if o.brakes: return far / minf(o.v, 3.1)
	# it speeds up gently, on a straight way through to more than in a bend, but no faster than whoever is right in front of it
	var top := maxf(o.v, 3.1 if w.bend > 0.5 else 4.6)
	if o.lead and o.lead_v < top and o.pos.distance_squared_to(o.lead.pos) < 36: top = maxf(o.v, o.lead_v)
	const PULL := 1.2
	var until := (top * top - o.v * o.v) / (2 * PULL)
	return (sqrt(o.v * o.v + 2 * PULL * far) - o.v) / PULL if far < until else (top - o.v) / PULL + (far - until) / top

## Nobody waits until a junction is empty: they set off when the other car will be out of the way by the time they get there.
## Into the same street they line up behind each other while they turn (see gap_ahead).
func _will_be_past(c: Car, t: Way, o: Car, w: Way) -> bool:
	if w.to == t.to and o.v > 1.5 and not o.brakes and not (o.lead and o.lead.v < 1.5):
		var s := o.segs[o.si]
		var its := w.length - o.d if s == w else -o.d if s == w.to else INF
		if _to_line(c, t) + t.length - its > c.half + o.half + 1.2: return true
	return _time(c, _to_line(c, t) - c.half + _until(t, w)) > _clears(o, w, t) + 0.3

var _slow := false        # is the one that _watch found hardly moving?

## Metres to the spot where somebody who drove into the junction earlier is still in the way: drivers do not only look at the
## line, they also brake on their way through if the other car takes longer than it seemed (§ 1).
func _watch(c: Car, s: Way, nx: Way, far: float) -> float:
	_slow = false
	var t := s if s.node != "" else nx
	if t == null: return 99.0
	var all: Array = holds.get(t.node, [])
	if all.is_empty() or all[0][0] == c or not t.node in c.held: return 99.0      # nobody was there before it
	var front := (c.d if s == t else -far) + c.half
	var gap := 99.0
	for q in all:
		if q[0] == c: return gap      # (those after it look out for this one)
		var w: Way = q[1]
		if w.to == t.to or not t.clash.has(w.i) or _is_past(q[0], w, t.clash[w.i]) or q[0].midst == w and _is_oncoming(w, t): continue
		var room := _until(t, w) - front
		if room > -0.4:
			gap = minf(gap, maxf(0, room) + 0.6)
			if q[0].v < 1.5: _slow = true
	return gap

## Two turns from the same street: how far along m the tail of a car has to be until somebody on q gets past it.
func _fork(m: Way, q: Way) -> float:
	if not smart or m.from.ring: return 2.4
	if not q.forks.has(m.i):
		_past(m, q)      # (makes the dots)
		var far := 0.0
		for i in m.dots.size():      # as far as they stay close from the start on
			var close := false
			for p in q.dots: if p.distance_squared_to(m.dots[i]) < 2.25: close = true
			if not close: break
			far = i * 0.3
		q.forks[m.i] = maxf(2.4, far)
	return q.forks[m.i]

## How far along u a car has to be to be out of the way of t, 0: they pass each other with room to spare.
## Turns that only pass each other side by side get as much room as two cars need: whoever turns left goes a little deeper
## into the junction, whoever turns right keeps closer to the corner. Tells which turns are not where they were.
func _spread() -> Dictionary:
	var moved := {}
	var pairs := []
	for u in ways: for i in u.clash:
		var v := ways[i]
		if i > u.i and u.node == v.node and u.from != v.from and u.to != v.to: pairs.append([u, v, -1, -1])
	var was := {}
	for u in ways:
		if u.node == "": continue
		var line := PackedVector2Array()
		var n := ceili(u.length / 0.25)
		for i in n + 1: line.append(at(u, u.length * i / n))
		u.dots = line
		was[u] = line.duplicate()
	pairs = pairs.filter(func(q):      # (a quick look first, there are hundreds)
		var best := INF
		for i in range(0, q[0].dots.size(), 3): for j in range(0, q[1].dots.size(), 3): best = minf(best, q[0].dots[i].distance_squared_to(q[1].dots[j]))
		return best > 1.0 and best < 4.8)
	for pass_ in 10:
		for q in pairs:
			var a: Way = q[0]
			var b: Way = q[1]
			var best := INF
			var x := 0
			var y := 0
			var near: int = 99 if q[2] < 0 else 3      # (they do not move far from one pass to the next)
			for i in range(maxi(0, q[2] - near), mini(a.dots.size(), q[2] + near + 1)): for j in range(maxi(0, q[3] - near), mini(b.dots.size(), q[3] + near + 1)):
				var d := a.dots[i].distance_squared_to(b.dots[j])
				if d < best: best = d; x = i; y = j
			best = sqrt(best)
			q[2] = x
			q[3] = y
			if best < 1.0 or best >= 1.68: continue      # one crosses the other, or there is room
			var way := (a.dots[x] - b.dots[y]) / best * (1.7 - best)
			_shift(a, x, way * 0.6, was[a])
			_shift(b, y, -way * 0.6, was[b])
			moved[a] = true
			moved[b] = true
	for u in ways:
		if u.node == "": continue
		if moved.has(u):
			var spots := u.zebras.map(func(k): return at(u, k[1]))
			u.pts = u.dots
			u.cum = PackedFloat32Array([0])
			for i in range(1, u.pts.size()): u.cum.append(u.cum[-1] + u.pts[i].distance_to(u.pts[i - 1]))
			u.length = u.cum[-1]
			for k in spots.size():
				var at_ := 0
				for i in u.pts.size(): if u.pts[i].distance_squared_to(spots[k]) < u.pts[at_].distance_squared_to(spots[k]): at_ = i
				u.zebras[k][1] = u.cum[at_]
		u.dots = PackedVector2Array()
	return moved

## Bends a turn so that its dot number i moves by this much. Both ends stay where they are, and to the kerb there is not much room.
func _shift(u: Way, i: int, by: Vector2, was: PackedVector2Array) -> void:
	var n := u.dots.size() - 1
	var right := (was[1] - was[0]).cross(was[n] - was[n - 1]) > 0.1
	for k in range(1, n):
		var far := absf(k - i) * 0.25 / 3.0
		if far < 1: u.dots[k] = was[k] + (u.dots[k] + by * pow(cos(far * PI / 2), 2) * smoothstep(0, 1.2, minf(k, n - k) * 0.25) - was[k]).limit_length(0.15 if right else 0.45)

func _past(u: Way, t: Way) -> float:
	for w: Way in [t, u]:
		if w.dots.is_empty(): for i in ceili(w.length / 0.3) + 1: w.dots.append(at(w, minf(i * 0.3, w.length)))
	for i in range(u.dots.size() - 1, -1, -1):
		for p in t.dots: if p.distance_squared_to(u.dots[i]) < 2.56: return i * 0.3 + 0.01
	return 0.0

## Whoever has right of way, but has to wait for somebody else first: is there time to go before them?
func _before(c: Car, t: Way, o: Car, u: Way) -> bool:
	var by := o.by
	var out_: float = u.clash.get(t.i, INF)
	if by == null or by == c or out_ == INF or by.segs.is_empty(): return false
	for q in holds.get(t.node, []):
		if q[0] == by and u.clash.has(q[1].i) and by.v > 0.0:
			var wait := maxf(0, u.clash[q[1].i] + 0.2 + by.half - (by.d if by.segs[by.si] == q[1] else q[1].length + by.d if by.segs[by.si] == q[1].to else 0.0)) / 3.5
			return _time(c, t.from.length - c.d + c.half + out_) < wait + _time(o, _until(u, t))
	return false

## This crossing belongs to the car that is being moved, at least until that car is moved again.
var _keep := 0.0
var pace := TURN         # seconds between two turns now
func _wake_z(z: Zebra) -> void:
	if not z.in_lively:
		z.in_lively = true
		_lively_list.append(z)

func _claim(z: Zebra) -> void:
	z.car = true
	_wake_z(z)
	z.kept = maxf(z.kept, _keep)

var since := 0.0        # ... the crossings were looked at
var turn := 0.0         # whose turn it is
var whose := 0
var fleet := 0
var driving := 0
var dark := false
var gloom := 0.0             # how dark it is
func update(t: float, dt: float, night: float) -> void:
	now += dt
	since += dt
	untie_in -= dt
	if untie_in < 0:
		untie_in = 1
		_untie()
		if too_many: _send_home()
		fleet = 0
		driving = 0
		for c in cars:
			if c.mesh: continue
			fleet += 1
			if not c.segs.is_empty(): driving += 1
	if since >= RULES - 0.001:
		_look_at_crossings(since)
		since = 0
	_look_around()
	gloom = night
	if dark != (night > 0.03):
		dark = not dark
		lamps.clear()
		_lamp_gen += 1
	beam_node.visible = dark
	_g_eye = Glide.eye
	_g_open = Glide.open
	_g_aside = Glide.aside
	_g_far = Glide.far
	_g_spare = Glide.spare
	_g_edge_top = Glide.EDGE + Ground.top
	_max_driving = _allowed()
	# a few at a time, one after the other
	var n_cars := cars.size()
	pace = 0.15 if Glide.dist > Glide.OFF else clampf(n_cars / 2200.0, TURN * Glide.calm, 0.15)      # less often when there are many
	_keep = pace * 2.6
	turn = minf(turn + n_cars * dt / pace, n_cars)
	while turn >= 1:
		turn -= 1
		whose = (whose + 1) % n_cars
		var c := cars[whose]
		if c.idle: c.idle = false
		elif c.on: _turn(c, t)
		elif dark and c.lamp_gen == _lamp_gen:
			lamps.take(c)
			c.lamp_gen = -1
	for c in owns:
		if not c.told: continue
		if c.racers:
			c.racers.ride(t)
			continue
		var x := c.msg
		var u := clampf((t - x.basis.z.z) * 1000.0 / maxf(1.0, floorf(x.origin.z)), 0.0, 1.0)
		var ox := x.origin.x
		var oy := x.origin.y
		var turned := Basis(Vector3.UP, lerpf(x.basis.z.x, x.basis.z.y, u))
		var sz := 0.0
		if ox < 5.0 and ox >= -5.0 and oy < 5.0 and oy >= -5.0:
			sz = lerpf(ox, oy, u)
		else:
			var fx_s := floorf(ox / 10.0 + 0.5)
			var fy_s := floorf(oy / 10.0 + 0.5)
			var slope := lerpf(fx_s, fy_s, u) * Glide.TILT
			if slope != 0.0: turned = turned * Basis(Vector3.RIGHT, -atan(slope))
			sz = lerpf(ox - 10.0 * fx_s, oy - 10.0 * fy_s, u)
		c.mesh.transform = Relief.ride(Transform3D(turned.scaled(Vector3.ONE * sz), x.basis.x.lerp(x.basis.y, u)), maxf(0.35, c.size * 0.65))
		var l_sz := c.lamp.size()
		if l_sz > 0:
			var blink := fmod(t * 1.5 + c.own, 1.0) < 0.5
			for i in l_sz: c.lamp[i].visible = (c.side == i + 1 and blink)
		if c.v > 0.5: c.mesh.position.y += absf(sin(t * 9.0 + c.own * 40.0)) * 0.018

## Only the crossings where something is going on need a look; the others stay as they are.
func wake(i: int) -> Zebra:
	var z := zebras[i]
	if not z.in_lively:
		z.in_lively = true
		_lively_list.append(z)
	return z

func _look_at_crossings(dt: float) -> void:
	var on := _lively_list
	_lively_list = _lively_next
	_lively_next = on
	_lively_list.clear()
	var smart_ := smart
	for z in on:
		z.in_lively = false
		# the gap starts when the last of those who were on their way is across: in a crowd that alone takes as long as the gap
		var still := z.turn > 0 and z.busy and not z.car and z.clearing < MOST_CLEARING
		if still: z.clearing += dt
		z.busy = false
		z.who.clear()
		z.ask = false
		z.kept -= dt
		z.car = z.kept > 0
		if not still: z.rest -= dt
		if z.turn > 0 and not still:
			z.turn -= dt
			z.empty = 0.0 if z.car else z.empty + dt
			if smart_ and z.empty > 0.8 and not z.firm and not _needed(z):      # people go on at once
				z.rest = maxf(0.0, z.rest - z.turn)
				z.turn = 0
		z.asking = z.asking + dt if z.waits else 0.0
		if z.clears: z.given += dt
		elif z.busy or not z.waits: z.given = 0.0
		z.clears = false
		z.waits = false
		if z.car or z.rest > 0 or z.turn > 0:
			z.in_lively = true
			_lively_list.append(z)
	# a car in a junction keeps the crossings on its way until it has passed them
	for n in holds:
		var hs: Array = holds[n]
		for q: Array in hs:
			var c: Car = q[0]
			var w: Way = q[1]
			var s := c.segs[c.si]
			var w_to := w.to
			var gone := c.d if s == w else w.length + c.d if s == w_to else -9.0
			if w.z_count > 0:
				var ch := c.half
				var c_still := c.still < 1.5
				for zr in w.z_items:
					var zd := zr.d
					if smart_ and gone + ch < zd - rim - 0.85 and zr.room_before >= ch * 2.0: continue
					if gone - ch < zd + rim and (c_still or gone + ch > zd - rim):
						if not zr.z.in_lively:
							zr.z.in_lively = true
							_lively_list.append(zr.z)
						zr.z.car = true
			if smart_ and not w_to.ring and w_to.z_count > 0 and (s == w or (s == w_to and c.d <= c.half)):
				var z0_r := w_to.z_items[0]
				var z0 := z0_r.z
				if z0.given <= MOST_GIVEN:
					var z0_d := z0_r.d
					var room := z0_d - rim - c.half * 2.0
					for o in w_to.cars:
						if o != c and o.d < z0_d and (s != w_to or o.d > c.d): room -= o.half * 2.0 + 0.8
					if s == w:
						for o in s.cars:
							if o.d > c.d: room -= o.half * 2.0 + 0.8
					if room < 0:
						if not z0.in_lively:
							z0.in_lively = true
							_lively_list.append(z0)
						z0.clears = true
	var sig_on := signals.on
	if sig_on: signals.refresh_cars_first()
	var cf := signals.cars_first_buf
	for p: People.Person in people.kerb:
		var here := p.on if p.on else p.into
		if here:
			var z := wake(here - 1)
			z.busy = true
			if smart_: z.who.append(p)
		var asks := p.asks
		if asks and (not sig_on or cf[asks - 1] == 0):
			var z := wake(asks - 1)
			z.ask = true
			z.waits = not z.busy
			if sig_on and p.held > 9 and not (z.firm and z.turn > 0):   # red for the cars, and still no chance to cross: no more turning cars for a moment
				z.turn = 0
				z.rest = 4

## Cars that turn into a street with a crossing a few metres on: do some of them have no place in front of it? They clear the junction
## first (§ 11.1), then people go. Whoever has not driven in yet waits at the line, see _would_stop_in.
func _look_behind_junctions() -> void:
	for n in holds:
		for q: Array in holds[n]:
			var c: Car = q[0]
			var w: Way = q[1].to
			if w.ring or w.z_count == 0: continue
			var s := c.segs[c.si]
			if s != q[1] and (s != w or c.d > c.half): continue
			var z0_r := w.z_items[0]
			if z0_r.z.given > MOST_GIVEN: continue
			var z0_d := z0_r.d
			var room := z0_d - rim - c.half * 2.0
			for o in w.cars: if o != c and o.d < z0_d and (s != w or o.d > c.d): room -= o.half * 2.0 + 0.8
			if s == q[1]: for o in s.cars: if o.d > c.d: room -= o.half * 2.0 + 0.8
			if room < 0: wake(z0_r.z_idx).clears = true

func _turn(c: Car, t: float) -> void:
	_step = minf(now - c.last, 0.35) if c.last >= 0 else 0.0
	c.last = now
	if c.segs.is_empty():
		c.wait -= _step
		if c.wait > 0: return
		if c.racers and gloom > 0.2 and not c.racers.anytime:   # they only train by daylight
			c.wait = 10
			return
		if not c.mesh and not c.loop and (driving >= _max_driving or not (Game.stress.cars or Daily.goes(c.kind))): c.wait = 2 + randf() * 3
		else:
			start(c)
			if not c.mesh: driving += 1
		return
	_drive(c, t, _step)
	if c.segs.is_empty(): return
	_show(c, t, _step)
	c.idle = c.v == 0 and c.still > 0.5 or pace < 0.11 and not c.mesh and not c.has_shape

## Tell the graphics card where this car will be at its next turn.
func _show(c: Car, t: float, dt: float) -> void:
	if c.pos == Vector2.INF: return
	var to := Vector3(c.pos.x, 0.125 + c.high, c.pos.y)
	var x := c.msg
	var size := c.room * Glide.SCALE if c.slope == 0.0 else Glide.tilted(c.room * Glide.SCALE, c.slope)
	var news := not c.told or x.basis.y != to or not is_equal_approx(x.origin.y, size)
	var q := _g_eye * to
	var seen := q.z < _g_edge_top and -q.z < _g_far and absf(q.x + _g_aside * q.z) < _g_spare.x - q.z * _g_open.x and absf(q.y) < _g_spare.y - q.z * _g_open.y
	if smart and seen: news = _signs(c, x, t) or news
	if news:
		var sec := clampf(dt, TURN, 0.35) * 1.2      # a little longer than it takes, so that no car ever stops in between
		if not c.told:
			c.msg = Transform3D(to, to, Vector3(c.ry, c.ry, t), Vector3(size, size, floorf(sec * 1000.0) + c.own))
		else:
			var u := clampf((t - x.basis.z.z) * 1000.0 / maxf(1.0, floorf(x.origin.z)), 0.0, 1.0)
			var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
			var ox := x.origin.x
			var oy := x.origin.y
			var sz0: float
			if c.slope == 0.0 and ox < 5.0 and ox >= -5.0 and oy < 5.0 and oy >= -5.0:
				sz0 = lerpf(ox, oy, u)
			else:
				var fx_s := floorf(ox / 10.0 + 0.5)
				var fy_s := floorf(oy / 10.0 + 0.5)
				sz0 = Glide.tilted(lerpf(ox - 10.0 * fx_s, oy - 10.0 * fy_s, u), lerpf(fx_s, fy_s, u) * Glide.TILT)
			c.msg = Transform3D(x.basis.x.lerp(x.basis.y, u), to, Vector3(yaw, yaw + angle_difference(yaw, c.ry), t), Vector3(sz0, size, floorf(sec * 1000.0) + c.own))
		c.told = true
	if c.racers:
		if seen and (news or not c.racers.visible): c.racers.place(c, self, c.v * dt, t, clampf(dt, TURN, 0.35) * 1.2)
		c.racers.visible = seen
	elif c.mesh is MultiMeshInstance3D:       # a guest of the car park: a set of one
		if news and smart: c.mesh.multimesh.set_instance_custom_data(0, c.tint)
	elif not c.mesh:
		var g: Glide = shapes[c.kind]
		if not seen:
			if c.has_shape:
				g.take(c)
				c.has_shape = false
		elif news or not c.has_shape:
			g.put(c, c.msg, c.tint)
			c.has_shape = true
	if not dark: return
	if not seen or c.gone > 0 or c.shown < 0.5 or (c.mesh and not c.mesh.visible):
		if c.lamp_gen == _lamp_gen:
			lamps.take(c)
			c.lamp_gen = -1
	elif news or c.lamp_gen != _lamp_gen:
		var front := c.size if c.mesh else c.half
		var m := c.msg
		m.origin.x = Glide.tilted(front - 0.1, c.slope)
		m.origin.y = 0.42 if front < 0.6 or c.racers else 0.76
		lamps.put(c, m)
		c.lamp_gen = _lamp_gen

## Indicators, brake lights and the front wheels, all in the one number that the shader reads (TINTED in lowpoly.gdshaderinc).
## Does it differ from what the graphics card knows?
func _signs(c: Car, x: Transform3D, t: float) -> bool:
	c.side = _indicates(c)
	if not c.lamp.is_empty() or c.racers: return false
	var wheel := c.steer
	if c.v > 0.05:
		var f: Vector2
		if c.front_dir_ok: f = c.front_dir
		else:
			var axle := maxf(0.7, c.half * 0.7)
			f = ahead(c, axle + 0.35) - ahead(c, axle)      # that way the lane goes under the front axle
		if f.length_squared() > 1e-6: wheel = clampi(roundi(angle_difference(c.ry, atan2(f.x, f.y)) * 1.5 / 0.09), -7, 7)
	var code := 1 + c.side * 450 + (225 if c.brakes else 0) + ((c.steer if c.told else wheel) + 7) * 15 + wheel + 7
	c.steer = wheel
	if code == int(c.tint.a): return false
	c.tint.a = code
	return true

## Whoever turns says so in time (§ 9, 1), as does who leaves a roundabout, but not who drives into one (§ 8, 1a), and who pulls out (§ 10).
func _indicates(c: Car) -> int:
	if c.segs.is_empty(): return 0
	var s := c.segs[c.si]
	if c.loop and c.dwell > 0: return 1 if c.dwell < 1.5 else 2      # a bus at its stop
	var turn_ := s
	if s.node == "":
		if s.length - c.d > 7 + c.v: return 0
		turn_ = next(c)
		if turn_ == null or turn_.node == "": return 0
	elif c.d > s.length * 0.75: return 0
	return turn_.says

## Would this car have to stop on the rails, because the street behind them is full or its junction is closed?
func _no_room(c: Car, q: Way, k: Array, n: int) -> bool:
	var size := c.half * 2 + 0.9
	var room: float = q.length - k[1]
	if room < size:                                 # straight into the junction
		var t := next(c, n + 1)
		return t != null and t.node != "" and not may_enter(c, t)
	for o in q.cars:
		if o != c and (n > 0 or o.d > c.d): room -= o.half * 2 + 0.9
	return room < size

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

func _give_back_way(c: Car, t: Way) -> void:
	if t == null or t.node == "" or not t.node in c.held: return
	if c.midst == t: c.midst = null
	var h: Array = holds[t.node]
	var still_held := false
	for i in range(h.size() - 1, -1, -1):
		if h[i][0] == c:
			if h[i][1] == t: h.remove_at(i)
			else: still_held = true
	if not still_held: c.held.erase(t.node)

## Has to stand in front of a junction that is its own already, because of people for instance: then it is anybody's again.
func _give_back(c: Car) -> void:
	_give_back_way(c, next(c))
	_give_back_way(c, next(c, 2))
	_give_back_way(c, next(c, 3))

## Is it on a crossing already, and would still stand on it if it stopped at the line now?
func _would_block(c: Car, s: Way) -> bool:
	var front := c.d + c.half
	var tail := s.length - c.half * 2.0
	for zr in s.z_items:
		var z := zr.d
		if front > z - rim and tail < z + rim - 0.1: return true
	return false

func _drive(c: Car, t: float, dt: float) -> void:
	var segs := c.segs
	var sz := segs.size()
	var si := c.si
	var is_loop := c.loop
	var s := segs[si]
	if c.rests:
		var l := c.lead
		if l and l.v < 0.05 and l.d > c.d and not l.segs.is_empty() and l.segs[l.si] == s:      # (still there: it may have parked meanwhile)
			c.still += dt
			return
		c.rests = false
	var sig_on := signals.on
	var ch := c.half
	var ch2 := ch * 2.0
	var left := s.length - c.d
	var nx_i := (si + 1) % sz if is_loop else si + 1
	var nx: Way = segs[nx_i] if nx_i < sz else null
	var bend := s.node == "" and nx != null and nx.node == ""      # the junction is behind a bend, as at the city gates: some streets from there are only two metres long
	var line := s
	if bend:
		line = nx
		left += nx.length
		var nx2_i := (si + 2) % sz if is_loop else si + 2
		nx = segs[nx2_i] if nx2_i < sz else null
	if smart and s.node == "" and not c.held.is_empty():
		# (yellow or red: whoever can still brake in front of the line does so, § 37)
		# (who would not be there before it is red brakes a bit harder, as at the city gates, where they come in fast)
		var brakes := sig_on and nx != null and nx.node in c.held and not signals.open(nx.node, line.a) \
			and not _makes_it(c, nx.node, line.a, left - ch - line.length + minf(line.halt, line.length)) \
			and left - ch > minf(0.25, c.v * 0.3) + c.v * c.v / (10.0 if (left - ch) * 2 / (c.v + 4.6) > signals.yellow_left(nx.node, line.a) else 6.0) \
			and not (c.v > 1 and _would_block(c, s)) and line.length - left + ch < line.halt + 1      # (past the line it clears the junction)
		if brakes or (c.still > 0.5 or is_loop and c.dwell > 0) and c.wakes == 0 and c.midst == null: _give_back(c)
	var vmax := c.top * (1.6 if s.outer else s.pace)
	var gap := gap_ahead(c)
	var open_ := gap
	var reason := false
	var roll := INF
	if s.node != "":
		vmax = minf(vmax, 3.1 if s.bend > 0.5 else 4.6)
		# (the next junction is right behind this one: on the metre in between it is too late to look)
		var on: Way = null
		if smart and nx != null and nx.node == "" and not nx.ring:
			var on_i := (si + 2) % sz if is_loop else si + 2
			if on_i < sz: on = segs[on_i]
		if on and on.node != "" and not on.node in c.held:
			var far := left + nx.length - ch
			if s.z_count > 0:
				for zr in s.z_items:      # (nor on the crossing at the end of this one with its tail, § 26, 2: then in front of that)
					var zd := zr.d
					var near := zd - c.d - ch - rim
					if near > -0.7 and left + nx.length - ch2 < zd - c.d + rim and zr.room_before >= ch2: far = minf(far, near)
			if far < 1 + c.v * c.v / 6 and not _may_go(c, on): gap = minf(gap, far + 0.7)
	elif nx and nx.node != "":
		if smart: vmax = minf(vmax, sqrt((9.6 if nx.bend > 0.5 else 21.0) + left * 7))      # slows down in time for the junction
		elif nx.bend > 0.5 and left < 4: vmax = minf(vmax, 3 + left * 0.5)
		if left < ch + 1 + c.v * c.v / (6 if smart else 9) and not (smart and is_loop and c.dwell > 0) and not _may_go(c, nx):
			gap = minf(gap, left - ch + 0.7)
			if smart and c.why == CLASH and c.v > 0.5:       # the same for a car that is about to leave the junction
				for q: Array in holds[nx.node]:
					if q[0] != c.by: continue
					var sec := _clears(q[0], q[1], nx)
					if sec < 3: roll = maxf(0.7, (left - ch) / maxf(0.1, sec))
	if smart and bend and s.outer and not line.outer: vmax = minf(vmax, sqrt(pow(c.top * line.pace, 2) + (s.length - c.d) * 7))      # comes into the town
	var stop := _watch(c, s, nx, left) if smart and not c.held.is_empty() else 99.0      # behind somebody who takes long to get out of the way
	gap = minf(gap, stop)
	if c.midst and not _turns_now(c): gap = minf(gap, (-c.d if s == c.midst else left) + c.front - ch + 0.7)
	var last := c.errand and si == sz - 1
	if last: vmax = minf(vmax, sqrt(maxf(0, c.stop - c.d) * 9) + 0.12)   # roll up to the spot
	if is_loop: vmax = minf(vmax, _to_stop(c, dt))
	# Crossings: stop in front of one when people are on it or have been waiting, and when there is no room behind it.
	var base := -c.d
	var claims := false
	var brake := c.v * c.v / (14.0 if smart else 30.0) + c.v * 0.15
	for n in range(-1, 3):
		if base >= 10.0: break
		var q: Way
		if is_loop:
			q = segs[posmod(si + n, sz)]
		else:
			var qi := si + n
			if qi < 0: continue
			if qi >= sz: break
			q = segs[qi]
		if not q.has_tz:
			if n >= 0: base += q.length
			continue
		if n < 0 and c.d > q.max_tail_reach + ch: continue
		var from := -c.d - q.length if n < 0 else base
		if not q.tracks.is_empty():
			for k: Array in q.tracks:                          # a level crossing: wait at the barrier, and never stop on the rails
				var near: float = from + k[0] - ch - 0.5
				if near < 0 or near > 10: continue
				var room: float = from + k[1] + ch + 0.6
				var down: bool = shut.call(k[2].x, k[2].y) and near > c.v * c.v / 30.0 - 0.2
				if down and near < 1: c.still = 0       # patient, as long as the train takes
				if down or gap < room or _no_room(c, q, k, n):
					if near + 0.6 < gap:
						gap = near + 0.6
						reason = true
		if q.z_count > 0:
			var q_is_lane := q.node == ""
			for zr in q.z_items:
				var kd := zr.d
				var mid := from + kd
				if mid + ch + rim < 0: continue
				var near := mid - ch - rim
				var z := zr.z
				if near < 0:
					_claim(z)
					claims = true
					continue
				if near > 8.0: break
				var there := (z.busy and _in_way_off(z, zr.off, c, near)) if smart else z.busy
				if not q_is_lane and not there and not (smart and zr.room_before >= ch2): continue
				var hold: bool = there or (z.ask and near > brake + 0.3)
				var jam: bool = q_is_lane and c.lead != null and c.lead.v < 1.5 and gap < near + 2.0 + ch2
				if smart:
					# whoever stands right in front of it lets people go as well (§ 26, 1), but not in the gap they leave to the cars
					hold = there or (z.ask and _asked(z) and (near > brake + 0.3 or c.v < 0.4))
					# the light: people have green when it is red
					if sig_on and q.halt < q.length and kd > q.halt and kd < q.halt + 2.0 and near > brake and not signals.open(q.b, q.a): jam = true
					# nobody drives onto it who might have to stop on it in a jam (§ 26, 2)
					if q_is_lane and c.lead != null and c.lead.v < (3.5 if z.ask else 2.5) and gap + c.lead.v * c.lead.v / 10.0 < near + 2.7 + ch2: jam = true
					# (the same at the end of a turn, if there is room to wait in front of it)
					if not q_is_lane and near > 0.1 and c.lead != null and c.lead.v < 1.0 and gap < near + 2.1 + ch2 and zr.room_before >= ch2: jam = true
					# (nor who would have to stop on it for a slow car in the junction)
					if near > 0.1 and stop < near + 2.1 + ch2 and _slow and (q_is_lane or zr.room_before >= ch2): jam = true
					# nor who does not fit in between it and the next junction, unless that one is free for them
					if not jam and not hold and vmax > 0.3 and q_is_lane and near < 1.0 + c.v * c.v / 6.0: jam = not _fits_behind_d(c, n, kd)
				if hold or jam:
					# half a metre from the stripes, where there is room for it
					var back := clampf(zr.room_before - ch2, 0.0, 0.4) if smart and near > 0.1 else 0.0
					if near + 0.62 - back < gap:
						gap = near + 0.62 - back
						# whoever sees that it will be free in a moment rolls up to it slowly instead of stopping
						if there and smart and c.v > 0.5: roll = maxf(0.7, (near - back) / maxf(0.1, _free_in_off(z, zr.off)))
						reason = hold
					if hold and c.v < 0.4: _let_go_one(c, z, dt)
				elif near < brake + 0.4: _claim(z)
		if n >= 0: base += q.length
	var goal := minf(vmax, sqrt(maxf(0, gap - 0.7) * 11))
	var pull := 4.2
	if smart:
		# As people drive (after the "intelligent driver model"): the distance grows with the speed, about a second behind
		# whoever is in front and closer when that one moves on, brakes are used gently, the faster the car the slower it
		# gains speed, and at a green light everybody needs a moment before they follow.
		var v := c.lead_v if gap == open_ else 0.0
		var ease := 3.5 if gap == open_ else 6.0      # softer behind a car than in front of a line, whose place is known from afar
		goal = minf(vmax, sqrt(maxf(0, gap - 0.7) * ease + v * v * 0.8 * clampf((gap - 0.4) / 0.8, 0, 1)))
		if roll < goal: goal = maxf(roll, minf(goal, c.v - 3.5 * dt))      # gently
		pull = (3.4 - c.calm) * (1.1 - c.v / (vmax + 0.5))
		if c.v < 0.05:
			c.wakes = c.wakes + dt if goal > 0.3 else 0.0
			if c.wakes < 0.1 + c.calm * 0.25: goal = 0.0
	c.brakes = goal < c.v - 0.05 or c.v < 0.1
	var more := goal - c.v
	if smart and more > 0: more *= minf(1, 3.5 * dt)      # comes up to it evenly, or everybody who follows would change between gas and brake
	c.v += clampf(more, -15 * dt, maxf(0.3, pull) * dt)
	c.rests = c.v < 0.01 and gap < 0.75 and c.still > 0.3 and not reason and not claims and c.held.is_empty() and s.node == "" \
		and not is_loop and not c.errand and c.gone == 0 and c.shown >= 1 and c.lead != null and c.lead.v < 0.01
	if gap < 0.3 and reason: c.v = 0
	if c.v > 1: c.blocked = 0
	c.still = c.still + dt if c.v < 0.08 else 0.0
	if c.why != FREE and c.midst == null and c.still > (PATIENCE if c.why == ROOM else PATIENCE * 5) * (1 + c.detours) and not is_loop and c.detours < 8:
		c.detours += 1
		if _detour(c): c.why = FREE
	if c.still > LOST and c.gone == 0:
		c.gone = 0.01
		gave_up += 1
	c.d += c.v * dt
	c.done += c.v * dt
	var cur := s
	if last and c.d >= c.stop - 0.03:
		c.d = c.stop
		c.v = 0
		c.on = false
		c.arrived = true
	while c.d >= cur.length:
		if not is_loop and si == sz - 1:
			c.gone = 1
			arrived += 1
			break
		cur.cars.erase(c)
		c.d -= cur.length
		c.why = FREE
		c.by = null
		c.push = false
		si = (si + 1) % sz if is_loop else si + 1
		c.si = si
		cur = segs[si]
		cur.cars.append(c)
	# (a street may be shorter than the car: it has left the junction before it even if its front is in the next one)
	var before: Way = null
	if smart and cur.node != "" and c.held.size() > 1:
		before = segs[posmod(si - 1, sz)] if is_loop else (segs[si - 1] if si > 0 else null)
	if not c.held.is_empty() and (cur.node == "" and c.d > ch + 0.2 or before != null and before.length + c.d > ch + 0.2):
		var k0: Way
		var k1: Way
		var k2: Way
		var k3: Way = null
		if cur.node == "":
			k0 = segs[(si + 1) % sz] if is_loop else (segs[si + 1] if si + 1 < sz else null)
			k1 = segs[(si + 2) % sz] if is_loop else (segs[si + 2] if si + 2 < sz else null)
			k2 = segs[(si + 3) % sz] if is_loop else (segs[si + 3] if si + 3 < sz else null)
			k3 = segs[(si + 4) % sz] if is_loop else (segs[si + 4] if si + 4 < sz else null)
		else:
			k0 = cur
			k1 = segs[(si + 2) % sz] if is_loop else (segs[si + 2] if si + 2 < sz else null)
			k2 = segs[(si + 4) % sz] if is_loop else (segs[si + 4] if si + 4 < sz else null)
		for j in range(c.held.size() - 1, -1, -1):
			var h: Array = holds[c.held[j]]
			var mine := false
			for i in range(h.size() - 1, -1, -1):
				if h[i][0] != c: continue
				var hw: Way = h[i][1]
				if hw == k0 or hw == k1 or hw == k2 or hw == k3: mine = true
				else: h.remove_at(i)
			if not mine: c.held.remove_at(j)
	if c.gone > 0:
		c.gone += dt * 3
		if c.gone >= 1:
			_release(c)
			c.segs = []
			c.pos = Vector2.INF
			c.wait = randf_range(Racers.PAUSE.x, Racers.PAUSE.y) if c.racers else 0.5 + randf() * 3
			if not c.mesh: driving -= 1
			_hide(c)
			return
	if c.v == 0 and c.still > 0.5 and c.gone == 0 and c.shown >= 1 and c.told:
		c.front_dir_ok = false
		return   # stands where it stood
	# both axles follow the lane, so a long bus swings round a bend instead of spinning on the spot
	var axle := maxf(0.7, ch * 0.7)
	var df := c.d + axle
	var db := c.d - axle
	var want_dir := smart and c.v > 0.05 and c.lamp.is_empty() and c.racers == null
	var front: Vector2
	var back: Vector2
	if db >= 0.0 and df + (0.35 if want_dir else 0.0) <= cur.length:
		var cum := cur.cum
		var pts := cur.pts
		var np2 := pts.size() - 2
		var fi := clampi(cum.bsearch(df, false) - 1, 0, np2)
		var fl := cum[fi + 1] - cum[fi]
		front = pts[fi].lerp(pts[fi + 1], (df - cum[fi]) / fl if fl > 0.0 else 0.0)
		if want_dir:
			var df2 := df + 0.35
			var f2i := fi
			while f2i < np2 and cum[f2i + 1] < df2: f2i += 1
			var fl2 := cum[f2i + 1] - cum[f2i]
			c.front_dir = pts[f2i].lerp(pts[f2i + 1], (df2 - cum[f2i]) / fl2 if fl2 > 0.0 else 0.0) - front
			c.front_dir_ok = true
		else:
			c.front_dir_ok = false
		var bi := fi
		while bi > 0 and cum[bi] > db: bi -= 1
		var bl := cum[bi + 1] - cum[bi]
		back = pts[bi].lerp(pts[bi + 1], (db - cum[bi]) / bl if bl > 0.0 else 0.0)
	else:
		front = _ahead_and_dir(c, axle) if want_dir else ahead(c, axle)
		if not want_dir: c.front_dir_ok = false
		back = behind(c, axle)
	c.pos = (front + back) * 0.5
	c.high = 0.0
	c.slope = 0.0
	if not cur.up.is_empty():      # a road on pillars begins and ends level, so that the street before it and behind it need not be asked
		var a := high(cur, df)
		var b := high(cur, db)
		c.high = (a + b) * 0.5
		c.slope = (a - b) / (2.0 * axle)
	var f := front - back
	if f.length_squared() > 1e-8:
		var ry := atan2(f.x, f.y)
		c.ry = ry if c.ry == INF or (si == 0 and c.d <= 0.55) else c.ry + angle_difference(c.ry, ry) * minf(1, dt * 16)
	c.shown = minf(1, c.shown + dt * 2.5)
	c.room = clampf(1 - c.gone if c.gone > 0 else 1.0 if is_loop or c.errand else minf(c.shown, (c.total - c.done) / 1.6), 0.001, 1)

## How fast a bus may go because of the next stop.
func _to_stop(c: Car, dt: float) -> float:
	if c.dwell > 0:
		c.dwell -= dt
		if c.dwell <= 0 and c.served and not buses.ready(c.served): c.dwell = 0.1   # nobody is left in the door
		c.still = 0
		c.v = 0
		return 0.0
	if c.served and c.served.si != c.si: c.served = null
	var hs: Variant = halts.get(c.si)
	if hs != null:
		for s: Buses.Stop in hs:
			if s == c.served or s.d < c.d - 0.3 or not buses.wanted(s): continue
			if c.d >= s.d - 0.08:
				c.served = s
				c.dwell = buses.pull_up(s, Transform3D(Basis(Vector3.UP, c.ry), Vector3(c.pos.x, 0, c.pos.y)), c)
				return 0.0
			return sqrt((s.d - c.d) * 7) + 0.12
	return INF

func _hide(c: Car) -> void:
	c.told = false
	c.front_dir_ok = false
	if lamps and c.lamp_gen == _lamp_gen:
		lamps.take(c)
		c.lamp_gen = -1
	if c.racers: c.racers.visible = false
	elif c.mesh: c.mesh.scale = Vector3.ONE * 0.001
	elif c.has_shape:
		shapes[c.kind].take(c)
		c.has_shape = false
