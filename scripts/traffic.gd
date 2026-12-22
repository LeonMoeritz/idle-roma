class_name Traffic extends Node3D
## Everything that drives: sends the cars on their trips and moves them. What it needs for that is in scripts/traffic/:
##   way.gd, car.gd, zebra.gd   a lane or turn, a car, a crossing: what is known about each
##   street_map.gd              all lanes and turns, and who gives way to whom
##   routes.gd                  finds the way, also round a jam
##   junctions.gd               who may drive into a junction
##   crossings.gd               cars and people at the crossings
##   car_view.gd                shows the cars and their headlights
## The rules are those of the German road traffic regulations (StVO), see PORTING.md: right before left, oncoming traffic
## before turning left, the roundabout goes first, red is red, keep junctions and crossings clear, people first. Lanes and turns come from data/rome.json.
## Nobody gets lost in a jam: ways are chosen by how full the streets are, whoever stands too long in front of a full
## street looks for another way, a roundabout is never filled up, and a ring of streets that all wait for each other
## moves up together (Junctions.untie). Check with city=test of=paris run=400: "gave up" has to stay 0.

const FULL := 0.25       # how much of all lanes may be covered with cars; more wait outside the city
const PATIENCE := 6.0    # seconds in front of a full street before looking for another way
const LOST := 300.0      # a car that has not moved for so long is taken away: a safety net, it should never happen
const TURN := 0.1        # seconds from one turn of a car to the next; the graphics card fills in the way between
const RULES := 0.05      # ... and how often the crossings are looked at

# set by main.gd
var people: People
var buses: Buses
var signals: Signals
var mat: Material
var shut := Callable()              # (x, z) -> are the barriers of a level crossing down here?

var map := StreetMap.new()
var routes := Routes.new(map)
var crossings := Crossings.new(self)
var junctions := Junctions.new(self)
var view := CarView.new(self)
var roads := Roads.new()            # main roads and their signs
var smart := false                  # the test city: cars look closer who is really in the way
var halts := {}                     # part of the bus round -> stops on it

var cars: Array[Car] = []
var owns: Array[Car] = []           # cars with a model of their own
var room_for := 0                   # cars the streets can take before nothing moves any more
var fleet := 0                      # how many cars there are, and how many of them are on a trip
var driving := 0
var arrived := 0                    # trips that ended where they should, and cars that got stuck and had to be taken away
var gave_up := 0

var now := 0.0                      # seconds since the start
var gloom := 0.0                    # how dark it is
var since := 0.0                    # seconds since the crossings were looked at
var untie_in := 0.0                 # seconds until the next look for rings of streets
var pace := TURN                    # seconds between two turns of a car now
var turn := 0.0                     # how many cars are due
var whose := 0                      # who had the last turn
var step := 0.0                     # seconds the car that is being moved has to catch up

# ---- setting up ----
func setup() -> void:
	for i in int(Game.data.traffic.zebras): crossings.zebras.append(Zebra.new())
	map.load_streets(Game.data.traffic)
	room_for = int(map.metres * FULL / 4.4)
	for i in signals.arm_of: crossings.zebras[i].lit = true
	roads.find(map.lanes, map.deg)
	map.find_right_of_way(roads)
	_put_up_signs()
	for id in Game.data.cars: _add_cars(id)
	_add_models()
	view.make_beams()

## Main roads and their signs, and lights for people: so far only in the test city.
func _put_up_signs() -> void:
	roads.build(map.lanes, map.deg, func(x: float, z: float) -> bool: return people.ground.stands(x, z), mat)
	add_child(roads)
	smart = roads.on
	if smart:
		crossings.measure()
		people.kerb_gap = 1.0      # not where cars cut the corner
		signals.add_walkers(func(x: float, z: float) -> bool: return people.ground.stands(x, z), mat)
	for w in map.ways:
		if w.node != "": continue
		if roads.on and not w.outer and not w.ring: w.pace = Roads.PACE if roads.main.has(w.a + ">" + w.b) else Roads.SLOW
		if w.a < w.b and w.length < 5.7: signals.couple(w.a, w.b)
	if smart: signals.watch(self)

func _add_cars(id: String) -> void:
	var k: Dictionary = Game.data.cars[id]
	k.n = int(Game.data.traffic.counts.get(id, 0))
	if not k.n: return
	view.add_kind(id, k.n)
	for i in int(k.n):
		var c := Car.new()
		c.kind = id
		c.i = i
		c.half = k.len / 2
		c.top = k.speed * (0.9 + randf() * 0.2)
		cars.append(c)
		view.hide(c)
		start(c, true)

## Vespas, buses and the cyclists of Bad Gastein.
func _add_models() -> void:
	for i in mini(int(Game.data.traffic.counts.get("vespa", 0)), 6): _own("vespa", "res://models/vespa%d.res" % i, 0.65, 6.6 + randf())
	for i in int(Game.data.bus.count):
		var c := _own("bus", "res://models/bus.res", 2.35, 4.6)
		c.loop = true
		c.i = i
	if Game.files() == "gastein":
		var c := Car.new()
		c.kind = "racers"; c.half = Racers.HALF; c.size = Racers.HALF; c.top = Racers.SPEED
		c.racers = Racers.new()
		c.mesh = c.racers
		add_child(c.racers)
		c.racers.setup(mat)
		c.wait = 15 + randf() * 30
		cars.append(c)
		owns.append(c)

## A vehicle with a model of its own, parked out of sight until it is needed.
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
	cars.append(c)
	owns.append(c)
	return c

## The city is left for another one.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE: return
	map.forget()
	for c in cars:
		c.lead = null
		c.by = null

# ---- trips ----
## Begins a new trip, at its first street or, when the city is being built, anywhere along it.
func start(c: Car, anywhere := false) -> void:
	_release(c)
	if c.racers: c.racers.anytime = false
	c.segs = map.segments(Game.data.bus.route, true) if c.loop else routes.trip()
	if c.segs.is_empty():
		c.wait = 2
		return
	c.si = 0; c.d = 0.1; c.v = 0; c.still = 0; c.blocked = 0; c.gone = 0; c.ry = INF; c.shown = 0; c.done = 0.1; c.total = 0; c.detours = 0; c.why = Car.FREE; c.push = false; c.rests = false
	for s in c.segs: c.total += s.length
	if not c.mesh: c.tint = Color(Game.data.cars[c.kind].colors.pick_random()).srgb_to_linear()
	if c.loop: _spread_buses(c)
	elif anywhere: _put_anywhere(c)
	if not c.segs[c.si].has_room(c.d, c.half):
		c.segs = []
		c.wait = 1 + randf() * 2
		return
	c.segs[c.si].cars.append(c)

## Buses are spread over the whole round.
func _spread_buses(c: Car) -> void:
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
		if s.node != "" or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not s.has_room(d, c.half): continue
		c.si = i
		c.d = d
		c.shown = 1
		break

func _put_anywhere(c: Car) -> void:
	for t in 30:
		var n := c.segs.size()
		var i := 2 + randi() % (n - 4) if n > 4 and randf() < 0.75 else randi() % n
		var s := c.segs[i]
		var d := randf() * s.length
		if s.node != "" or s.ring or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not s.has_room(d, c.half): continue
		c.si = i
		c.d = d
		c.done = d
		for k in i: c.done += c.segs[k].length
		c.v = c.top * 0.7
		c.shown = 1
		break

## Its place in the street and in the junctions is free for others.
func _release(c: Car) -> void:
	junctions.release(c)
	if not c.segs.is_empty(): c.segs[c.si].cars.erase(c)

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

# ---- errands: parking.gd sends its cars itself ----
## A car of the underground car park.
func add_guest(kind: String, node: Node3D, half: float, top: float) -> Car:
	var c := Car.new()
	c.kind = kind; c.half = half; c.size = half; c.top = top
	c.on = false; c.errand = true; c.mesh = node
	cars.append(c)
	owns.append(c)
	view.beams.instance_count = cars.size()
	return c

## Keep a stretch of lane free for a vehicle that is about to pull out; back = how far behind its place it needs.
func claim(c: Car, a: String, b: String, d: float, back := 0.0) -> bool:
	var s: Way = map.lanes[a + ">" + b]
	var h := c.size + back / 2
	if not s.has_room(d - back / 2, h): return false
	_release(c)
	c.segs = [s]; c.si = 0; c.d = d - back / 2; c.half = h; c.v = 0; c.on = false
	s.cars.append(c)
	return true

## Sends it along these lanes, from d metres on the first to stop metres on the last.
func send(c: Car, segs: Array[Way], d: float, stop: float) -> void:
	_release(c)
	c.segs = segs; c.si = 0; c.d = d; c.stop = stop; c.half = c.size; c.v = 0; c.on = true; c.arrived = false
	c.still = 0; c.blocked = 0; c.gone = 0; c.shown = 1; c.done = d; c.total = 0; c.detours = 0; c.why = Car.FREE; c.push = false; c.rests = false
	for s in segs: c.total += s.length
	segs[0].cars.append(c)
	c.told = true                 # goes on from where it is now
	c.msg = Glide.say(c.mesh.position, c.mesh.position, c.ry, c.ry, now, 1, 1, 0, c.own)

## Is there nobody on the next m metres?
func room_ahead(c: Car, m: float) -> bool:
	for o in c.segs[c.si].cars:
		if o != c and o.d >= c.d and o.d - o.half <= c.d + c.half + m: return false
	return true

## It leaves the street, into the garage.
func let_out(c: Car) -> void:
	_release(c)
	c.segs = []
	c.on = false
	c.half = c.size
	c.pos = Vector2.INF

# ---- driving ----
## Every frame. Only a few cars get a turn in it; the graphics card moves the others on.
func update(t: float, dt: float, night: float) -> void:
	now += dt
	since += dt
	untie_in -= dt
	if untie_in < 0:
		untie_in = 1
		junctions.untie()
		_count()
	if since >= RULES - 0.001:
		crossings.look(since)
		since = 0
	routes.look_around()
	gloom = night
	view.set_dark(night > 0.03)
	# a few at a time, one after the other
	pace = clampf(cars.size() / 2200.0, TURN * Glide.calm, 0.15)      # less often when there are many
	crossings.keep = pace * 2.6
	turn = minf(turn + cars.size() * dt / pace, cars.size())
	while turn >= 1:
		turn -= 1
		whose = (whose + 1) % cars.size()
		var c := cars[whose]
		if c.idle: c.idle = false
		elif c.on: _turn(c, t)
		elif view.dark: view.lamps.take(c)
	for c in owns:
		if not c.told: continue
		if c.racers:
			c.racers.ride(t)
			continue
		c.mesh.transform = Glide.pose(c.msg, t)
		if c.v > 0.5: c.mesh.position.y += absf(sin(t * 9 + c.own * 40)) * 0.018

func _count() -> void:
	fleet = 0
	driving = 0
	for c in cars:
		if c.mesh: continue
		fleet += 1
		if not c.segs.is_empty(): driving += 1

## A car gets its turn: it drives on, or waits for its next trip.
func _turn(c: Car, t: float) -> void:
	step = minf(now - c.last, 0.35) if c.last >= 0 else 0.0
	c.last = now
	if c.segs.is_empty():
		_wait_for_trip(c)
		return
	_drive(c, step)
	if c.segs.is_empty(): return
	view.show(c, t, step)
	c.idle = c.v == 0 and c.still > 0.5 or pace < 0.11 and not c.mesh and not view.shapes[c.kind].place.has(c)

func _wait_for_trip(c: Car) -> void:
	c.wait -= step
	if c.wait > 0: return
	if c.racers and gloom > 0.2 and not c.racers.anytime:   # they only train by daylight
		c.wait = 10
		return
	if not c.mesh and (driving >= fleet * (0.4 + 0.6 * minf(1, Game.busy() / 1.1)) or driving >= room_for): c.wait = 2 + randf() * 3   # fewer cars at night
	else:
		start(c)
		if not c.mesh: driving += 1

# What a car finds out while it looks ahead, see _drive().
var _gap := 0.0          # metres to whatever it has to stop for
var _patient := false    # ... which is a crossing, not another car
var _claims := false     # it is on a crossing, or too close to stop

## One turn of a car: how far can it go, how fast, and where is it then?
func _drive(c: Car, dt: float) -> void:
	if c.rests and _still_rests(c, dt): return
	var lane := c.segs[c.si]
	var ends_here := c.errand and c.si == c.segs.size() - 1
	_gap = gap_ahead(c)
	_patient = false
	_claims = false
	var limit := _speed_limit(c, lane)
	if ends_here: limit = minf(limit, sqrt(maxf(0, c.stop - c.d) * 9) + 0.12)   # roll up to the spot
	if c.loop: limit = minf(limit, _to_stop(c, dt))
	_look_at_crossings(c, dt)
	_change_speed(c, limit, dt)
	_lose_patience(c)
	_move(c, ends_here, dt)
	if c.gone > 0 and _vanish(c, dt): return
	if c.v == 0 and c.still > 0.5 and c.gone == 0 and c.shown >= 1 and c.told: return   # stands where it stood
	_place(c, dt)

## In a queue nothing changes until the car in front moves.
func _still_rests(c: Car, dt: float) -> bool:
	var l := c.lead
	if l and l.v < 0.05 and not l.segs.is_empty() and l.segs[l.si] == c.segs[c.si] and l.d > c.d:
		c.still += dt
		return true
	c.rests = false
	return false

## How fast it may go here. In front of a junction it also asks whether it may enter; if not, it has to stop there.
func _speed_limit(c: Car, lane: Way) -> float:
	var limit := c.top * (1.6 if lane.outer else lane.pace)
	if lane.node != "": return minf(limit, 3.1 if lane.bend > 0.5 else 4.6)
	var ahead := c.next()
	if ahead and ahead.node != "":
		var left := lane.length - c.d
		if ahead.bend > 0.5 and left < 4: limit = minf(limit, 3 + left * 0.5)
		if left < c.half + 1 + c.v * c.v / 9 and not junctions.may_enter(c, ahead): _gap = minf(_gap, left - c.half + 0.7)
	return limit

## Crossings and railways on the next ten metres, and on the lane behind it as long as its rear is there.
func _look_at_crossings(c: Car, dt: float) -> void:
	var base := -c.d       # from the car to the start of the n-th lane
	for n in range(-1, 3):
		if base >= 10: break
		var q := c.next(n)
		if not q:
			if n < 0: continue
			break
		var from := -c.d - q.length if n < 0 else base
		_mind_trains(c, q, n, from)
		_mind_people(c, q, from, dt)
		if n >= 0: base += q.length

## A level crossing: wait at the barrier, and never stop on the rails.
func _mind_trains(c: Car, q: Way, n: int, from: float) -> void:
	for k in q.tracks:
		var near: float = from + k[0] - c.half - 0.5
		if near < 0 or near > 10: continue
		var room: float = from + k[1] + c.half + 0.6
		var down: bool = shut.call(k[2].x, k[2].y) and near > c.v * c.v / 30 - 0.2
		if down and near < 1: c.still = 0       # patient, as long as the train takes
		if down or _gap < room or _no_room(c, q, k, n):
			if near + 0.6 < _gap:
				_gap = near + 0.6
				_patient = true

## Stop in front of a crossing when people are on it or have been waiting, and when there is no room behind it.
func _mind_people(c: Car, q: Way, from: float, dt: float) -> void:
	for k in q.zebras:
		var z := crossings.zebras[int(k[0])]
		var mid: float = from + k[1]
		var near := mid - c.half - 0.75
		var brake := c.v * c.v / 30 + c.v * 0.15
		if mid + c.half + 0.75 < 0: continue
		if near < 0:
			crossings.claim(z)
			_claims = true
			continue
		if near > 8: break
		var there := crossings.in_way(z, k, c, near) if smart else z.busy
		if q.node != "" and not there and not (smart and crossings.can_wait(c, q, k)): continue
		var hold: bool = there or (z.ask and near > brake + 0.3)
		var jam: bool = q.node == "" and c.lead != null and c.lead.v < 1.5 and _gap < near + 2 + c.half * 2
		if smart:
			# whoever stands right in front of it lets people go as well (§ 26, 1), but not in the _gap they leave to the cars
			hold = there or z.ask and z.turn <= 0 and (near > brake + 0.3 or c.v < 0.4)
			# nobody drives onto it who might have to stop on it in a jam (§ 26, 2)
			if z.ask and q.node == "" and c.lead != null and c.lead.v < 3.5 and _gap + c.lead.v * c.lead.v / 30 < near + 2 + c.half * 2: jam = true
		if hold or jam:
			if near + 0.62 < _gap:
				_gap = near + 0.62
				_patient = hold
			if hold and c.v < 0.4: crossings.let_go(c, [z], dt)
		elif near < brake + 0.4: crossings.claim(z)

func _change_speed(c: Car, limit: float, dt: float) -> void:
	var goal := minf(limit, sqrt(maxf(0, _gap - 0.7) * 11))
	c.v += clampf(goal - c.v, -15 * dt, 4.2 * dt)
	c.rests = c.v < 0.01 and _gap < 0.75 and c.still > 0.3 and not _patient and not _claims and c.held.is_empty() and c.segs[c.si].node == "" \
		and not c.loop and not c.errand and c.gone == 0 and c.shown >= 1 and c.lead != null and c.lead.v < 0.01
	if _gap < 0.3 and _patient: c.v = 0
	if c.v > 1: c.blocked = 0
	c.still = c.still + dt if c.v < 0.08 else 0.0

## Whoever stands too long in front of a full street looks for another way.
func _lose_patience(c: Car) -> void:
	if c.why != Car.FREE and c.still > (PATIENCE if c.why == Car.ROOM else PATIENCE * 5) * (1 + c.detours) and not c.loop and c.detours < 8:
		c.detours += 1
		if routes.detour(c): c.why = Car.FREE
	if c.still > LOST and c.gone == 0:
		c.gone = 0.01
		gave_up += 1

## On along its lane and into the next ones.
func _move(c: Car, ends_here: bool, dt: float) -> void:
	c.d += c.v * dt
	c.done += c.v * dt
	var lane := c.segs[c.si]
	if ends_here and c.d >= c.stop - 0.03:
		c.d = c.stop
		c.v = 0
		c.on = false
		c.arrived = true
	while c.d >= lane.length:
		if not c.loop and c.si == c.segs.size() - 1:
			c.gone = 1
			arrived += 1
			break
		lane.cars.erase(c)
		c.d -= lane.length
		c.why = Car.FREE
		c.by = null
		c.push = false
		c.si = (c.si + 1) % c.segs.size() if c.loop else c.si + 1
		lane = c.segs[c.si]
		lane.cars.append(c)
	if not c.held.is_empty() and lane.node == "" and c.d > c.half + 0.2: junctions.leave(c)

## The trip is over: it shrinks. true = there is nothing left of it.
func _vanish(c: Car, dt: float) -> bool:
	c.gone += dt * 3
	if c.gone < 1: return false
	_release(c)
	c.segs = []
	c.pos = Vector2.INF
	c.wait = randf_range(Racers.PAUSE.x, Racers.PAUSE.y) if c.racers else 0.5 + randf() * 3
	if not c.mesh: driving -= 1
	view.hide(c)
	return true

## Where that is in the city, and which way it points. Both axles follow the lane, so a long bus swings round a bend
## instead of spinning on the spot.
func _place(c: Car, dt: float) -> void:
	var axle := maxf(1.0, c.half * 0.7)
	var front := c.ahead(axle)
	var back := c.behind(axle)
	c.pos = (front + back) / 2
	var f := front - back
	if f.length_squared() > 1e-8:
		var ry := atan2(f.x, f.y)
		c.ry = ry if c.ry == INF or (c.si == 0 and c.d <= 0.55) else c.ry + angle_difference(c.ry, ry) * minf(1, dt * 16)
	c.shown = minf(1, c.shown + dt * 2.5)
	c.room = clampf(1 - c.gone if c.gone > 0 else 1.0 if c.loop or c.errand else minf(c.shown, (c.total - c.done) / 1.6), 0.001, 1)

## Metres to the next car on its way (99 = nobody near), which becomes c.lead.
func gap_ahead(c: Car) -> float:
	var best := 99.0
	var s := c.segs[c.si]
	var base := -c.d
	c.lead = null
	for o in s.cars:
		if o == c or o.d <= c.d: continue
		var g := o.d - c.d - o.half - c.half
		if g < best:
			best = g
			c.lead = o
	for n in range(1, 5):
		base += s.length
		if base > 11: break
		var q := c.next(n)
		if not q: break
		for o in q.cars:
			if o == c: continue
			var g := o.d + base - o.half - c.half
			if g < best:
				best = g
				c.lead = o
		if q.node != "":
			for m in s.turns:
				if m == q: continue
				for o in m.cars:
					if o.d - o.half < 2.4: best = minf(best, o.d + base - o.half - c.half)
		s = q
	# inside a junction paths fan out, so look at what is physically in front as well
	if c.segs[c.si].node != "" and c.pos != Vector2.INF:
		var f := Vector2(sin(c.ry), cos(c.ry))
		for h in junctions.holds.get(c.segs[c.si].node, []):   # everybody in the junction, and nobody else, has a place there
			var o: Car = h[0]
			if o == c or o.segs.is_empty() or o.pos == Vector2.INF: continue
			var q := o.pos - c.pos
			var along := q.dot(f)
			if along > 0.3 and along < c.half + o.half + 2 and absf(q.cross(f)) < 1.25 and cos(o.ry - c.ry) > -0.2:
				best = minf(best, along - c.half - o.half)
	return best

## Would this car have to stop on the rails, because the street behind them is full or its junction is closed?
func _no_room(c: Car, q: Way, k: Array, n: int) -> bool:
	var size := c.half * 2 + 0.9
	var room: float = q.length - k[1]
	if room < size:                                 # straight into the junction
		var t := c.next(n + 1)
		return t != null and t.node != "" and not junctions.may_enter(c, t)
	for o in q.cars:
		if o != c and (n > 0 or o.d > c.d): room -= o.half * 2 + 0.9
	return room < size

## How fast a bus may go because of the next stop.
func _to_stop(c: Car, dt: float) -> float:
	if c.dwell > 0:
		c.dwell -= dt
		if c.dwell <= 0 and c.served and not buses.ready(c.served): c.dwell = 0.1   # nobody is left in the door
		c.still = 0
		c.v = 0
		return 0.0
	if c.served and c.served.si != c.si: c.served = null
	for s: Buses.Stop in halts.get(c.si, []):
		if s == c.served or s.d < c.d - 0.3 or not buses.wanted(s): continue
		if c.d >= s.d - 0.08:
			c.served = s
			c.dwell = buses.pull_up(s, Transform3D(Basis(Vector3.UP, c.ry), Vector3(c.pos.x, 0, c.pos.y)))
			return 0.0
		return sqrt((s.d - c.d) * 7) + 0.12
	return INF
