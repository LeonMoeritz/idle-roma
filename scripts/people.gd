class_name People extends Node3D
## Everybody in the streets. Tourists are the ones of tourism.gd, one person each: bright shirts, sun hat, camera or
## backpack. They follow their trip from sight to sight and stand in line. Locals wear plain clothes, carry a shopping bag
## at most, come out of the house doors, run their errands and never stop at a sight. In scripts/people/:
##   person.gd, sight_place.gd  what is known about a person and about a sight
##   walking_map.gd            where people may walk, and all ways (from tools/routes.gd)
##   people_view.gd            shows them
##   roses.gd                  the roses Matteo sells

signal rose_bought(seller: Person, buyer: Person)

const MAX := 330
const TURN := 0.1            # seconds from one turn of a person to the next; the graphics card fills in the way between
const PACE := 0.2            # and of a sight

# set by main.gd
var traffic: Traffic
var buses: Buses
var stage_of: Callable       # id -> look on screen
var blocked: Callable        # (x, z) -> is this the driveway of a garage in use?
var transit_level := Callable()   # id -> how far a station, airport or car park is built, as seen on screen
var rose_mat: Material
var robe_mat: Material

var ground := WalkingMap.new()
var view := PeopleView.new(self)
var places := {}             # id of a sight -> SightPlace
var hubs := {}               # station, airport and car park by the name of their gate
var gates: Array[Rect2] = [] # garage drives and level crossings, which could be closed

var list: Array[Person] = []
var free_ids: Array[int] = []
var dressed: Array[Person] = []   # carry something that is a node of its own
var vip: Person
var kerb := {}               # those on a crossing or about to use one, for traffic.gd
var kerb_gap := 0.65         # how far from a crossing people wait for the cars

var clock := 0.0             # seconds since the start
var local_in := 0.0          # until the next look whether there are enough locals
var turn := 0.0              # how many people are due ...
var at := 0                  # ... and who had the last turn
var rounds: Array[SightPlace] = []   # the same for the sights
var rota := 0.0
var next := 0

func setup() -> void:
	ground.load_city()
	var most := maxi(Game.RUSH_PEOPLE if Game.testing() else MAX, Game.stress.people + (Game.RUSH_PEOPLE - 470 if Game.testing() else 80))
	view.setup(most)
	for d in Game.data.get("transit", []):
		if d.kind != "falls": hubs[d.node] = d
		if d.kind == "parking": gates.append(Rect2(d.x, d.z, 0, 0).grow(14))
		if d.has("line"): gates.append(Rect2(d.line.x - 5, -400, 10, 800))
	for i in range(most - 1, -1, -1):
		free_ids.append(i)
	for id in Game.sites:
		var h := SightPlace.new()
		h.id = id
		h.s = Game.site(id)
		h.dir = Vector2(h.s.dir[0], h.s.dir[1])
		h.fountain = Economy.is_fountain(id)
		for p in h.s.slots: h.slots.append(Vector2(p[0], p[1]))
		places[id] = h
		rounds.append(h)
	view.setup_tickets()

## Everybody tourism.gd knows of gets a body, wherever they are by now.
func populate() -> void:
	Game.tourism.people = self
	for t in Game.tourism.all: _embody(t)
	for i in locals_now(): _send_local(randf())

func _exit_tree() -> void:
	if Game.tourism.people == self: Game.tourism.people = null

## Everybody keeps a little to the right of the ideal line, each by their own amount, wherever there is room.
## Worked out on the way, one point after the other, just before it is needed: a whole way at once took too long for one picture.
func _sway(p: Person) -> void:
	var i := p.sway
	p.sway += 1
	if i >= p.path.size() - 1:
		p.sway = Person.STRAIGHT
		return
	var at := p.path[i]
	var a := Vector2(p.path[i - 1].x, p.path[i - 1].z)
	var n := Vector2(p.path[i + 1].x, p.path[i + 1].z)
	var d := (n - a).normalized() * p.wob
	for k: float in [1.0, 0.6, 0.3]:
		var v := Vector2(at.x - d.y * k, at.z + d.x * k)
		if ground.clear(a, v) and ground.clear(v, n):
			p.path[i] = Vector4(v.x, at.y, v.y, 0)
			return

# ---- coming and going ----
## Somebody new. null when the streets are full.
func make(state: String, kind := "") -> Person:
	if free_ids.is_empty(): return null
	var p := Person.new()
	p.i = free_ids.pop_back()
	p.state = state
	p.kind = kind
	p.own = randf() * 0.99
	p.speed = 2.1 + p.own * 0.9
	p.size = (0.94 + randf() * 0.2) * (0.72 if randf() < 0.14 else 1.0)
	p.wob = 0.03 + randf() * 0.36
	var hair := 1 if randf() < 0.45 else 0
	if kind == "local": p.looks = Color(0, randi() % 6 + 6 * (randi() % 7) + 60 * (16 + randi() % 6), [0, 1, 1, 3][randi() % 4], hair + (64 if randf() < 0.35 and p.size > 0.9 else 0))
	else:   # nobody is taken for a tourist without at least two of these: sun hat, backpack, camera
		var wear: int = [2 + 4, 2 + 32, 4 + 32, 2 + 4 + 32][randi() % 4]
		p.looks = Color(0, randi() % 6 + 6 * (randi() % 7) + 60 * (randi() % 9), randi() % 6 + 12 * (randi() % 4) + 96 * (randi() % 5), hair + wear)
	list.append(p)
	return p

func drop(p: Person) -> void:
	if p.robe: p.robe.queue_free()
	dressed.erase(p)
	if p == vip: vip = null
	if p.trip and p.trip.body == p: p.trip.body = null
	if p.stop: p.stop.waiting.erase(p)
	list.erase(p)
	view.shapes.take(p)
	kerb.erase(p)
	# smallest numbers are handed out first, so the people on the map stay at the front of the list
	free_ids.insert(free_ids.bsearch_custom(p.i, func(a, b): return a > b), p.i)

## loose: from which point on they may leave the ideal line; this one and the last one stay.
func go(p: Person, pts: PackedVector4Array, loose := Person.STRAIGHT) -> void:
	p.path = pts; p.leg = 0; p.porch = 0; p.from = Vector3.INF; p.skip = 0; p.hidden = false
	p.sway = loose + 1 if loose < pts.size() else Person.STRAIGHT

func put_at(p: Person, a: Vector3) -> void:
	p.pos = a
	p.h = a.y
	p.told = false

func xyz(v: Vector4) -> Vector3: return Vector3(v.x, v.y, v.z)
func look(h: SightPlace) -> int: return stage_of.call(h.id)
func map(h: SightPlace) -> Dictionary: return h.s.stages[maxi(1, look(h))]
func visitors(id: String) -> Array: return Game.tourism.spots[id].inside if places.has(id) and Game.tourism.spots.has(id) else []

## The people on the grounds and in line: exactly those tourism.gd counts.
func shown(id: String) -> int: return Game.tourism.inside(id)
func waiting(id: String) -> int: return Game.tourism.queue_len(id)

func spot_at(h: SightPlace, i: int) -> Vector3:
	var q: Array = map(h).spots[i]
	return Vector3(q[0], q[1], q[2])

func face(p: Person, h: SightPlace) -> void:
	p.want = atan2(h.s.lookAt[0] - p.pos.x, h.s.lookAt[1] - p.pos.z) + (randf() - 0.5) * 0.7

## Of a few good places, the one with the most room around it.
func choose(h: SightPlace) -> int:
	var spots: Array = map(h).spots
	var count := spots.size()
	var full := PackedVector2Array()
	for t in visitors(h.id):
		var o: Person = t.body
		if not o or o.place != h or o.spot < 0 or o.spot >= count: continue
		var q: Array = spots[o.spot]
		full.append(Vector2(q[0], q[2]))
	var best := 0
	var most := -1.0
	for k in 7:
		var n := randi() % count
		var a := Vector2(spots[n][0], spots[n][2])
		var room := 81.0
		for b in full: room = minf(room, a.distance_squared_to(b))
		if room > most:
			most = room
			best = n
	return best

## A tourist sets off: to the line of the next sight, or home. Further ways are sometimes done by bus.
func send(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p:
		p = make("new")
		if not p: return          # the streets are full: this one gets there unseen
		_join(p, t)
	var fresh := p.state == "new"
	var to := "g:" + t.gate if t.state == "leave" else "t:" + t.goal
	var pts := PackedVector4Array()
	if p.state == "queue" and p.slot >= 0:           # out of the line, back past the others
		for n in range(_line_at(p), p.place.slots.size()): pts.append(Vector4(p.place.slots[n].x, 0.12, p.place.slots[n].y, 0))
	p.slot = -1
	p.spot = -1
	p.place = places.get(t.goal)
	var porch := 0
	if fresh and t.here.begins_with("g:"):           # they come out of the door
		pts = Doors.way_out(hubs.get(t.here.substr(2), {}), _hub_look(t.here.substr(2)))
		porch = pts.size()
	if not _by_bus(p, t, to, pts):
		var n := pts.size()
		pts.append_array(ground.way(t.here, to))
		p.state = t.state
		go(p, pts, n)
	p.porch = porch
	if fresh and not p.path.is_empty(): put_at(p, xyz(p.path[0]))

## This body belongs to that tourist.
func _join(p: Person, t: Tourism.Tourist) -> void:
	p.trip = t
	t.body = p

## Do they take the bus? Then this is the way to its stop.
func _by_bus(p: Person, t: Tourism.Tourist, to: String, pts: PackedVector4Array) -> bool:
	if not buses.on or randf() < 0.45 or Game.tourism.far(t.here, to) < Tourism.BUS_FROM: return false
	var a := buses.near(t.here)
	var b := buses.near(to)
	if not a or not b or a == b or not buses._used(a) or not buses._used(b): return false
	var w := ground.way(t.here, "s:" + a.id)
	if w.is_empty() or ground.way("s:" + b.id, to).is_empty(): return false
	var spot := buses.join(a, p)
	if spot == Vector4.INF: return false
	p.next = b
	w.append(spot)
	var n := pts.size()
	pts.append_array(w)
	p.state = "to_stop"
	go(p, pts, n)
	return true

## How far the station, airport or car park behind this gate is built.
func _hub_look(gate: String) -> int: return transit_level.call(hubs[gate].id) if hubs.has(gate) and transit_level.is_valid() else 0

## Back where they came from: in through the door, if there is one. False when they are at the edge of town.
func _walk_in(p: Person) -> bool:
	var gate: String = p.trip.gate
	if not hubs.has(gate): return false
	var pts := Doors.way_in(hubs[gate], _hub_look(gate))
	if pts.is_empty(): return false
	p.state = "go_home"
	go(p, pts)
	return true

## The bus has brought them to their stop, or they have waited long enough and walk after all (steps = the way out of the bus).
func from_bus(p: Person, steps: PackedVector4Array, wait := 0.0) -> void:
	var t: Tourism.Tourist = p.trip
	var to := "g:" + t.gate if t.state == "leave" else "t:" + t.goal
	var pts := steps.duplicate()
	var w := ground.way("s:" + p.next.id, to)
	if w.is_empty():         # no bus came: the stop only knows the way to its own sight, so back there and on from there
		w = ground.way("s:" + p.next.id, t.here)
		w.append_array(ground.way(t.here, to))
	pts.append_array(w)
	p.next = null
	p.state = t.state
	go(p, pts, steps.size())
	if steps.is_empty(): return
	p.porch = steps.size()
	put_at(p, xyz(pts[0]))
	p.hidden = true          # they get up inside the bus one after the other
	p.show = 0
	p.skip = 0.3 + wait

## A tourist gets in line.
func line_up(t: Tourism.Tourist) -> void:
	if not t.body: return
	t.body.state = "queue"
	t.body.slot = -1

## The place in line somebody is at or has just walked past; one more than there are while they are still at its open end.
func _line_at(p: Person) -> int: return p.place.slots.size() if p.slot < 0 else p.slot + p.path.size() - p.leg

## The way along the line from there to place n, never across the ropes.
func _up_line(p: Person, n: int) -> PackedVector4Array:
	var pts := PackedVector4Array()
	for k in range(_line_at(p) - 1, n - 1, -1): pts.append(Vector4(p.place.slots[k].x, 0.15, p.place.slots[k].y, 0))
	return pts

## The ticket is sold, or there is none to buy: on to a good view.
func go_in(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	var h: SightPlace = places[t.goal]
	p.place = h
	var pts := _up_line(p, 0) if p.state == "queue" and p.slot >= 0 else PackedVector4Array()
	p.slot = -1
	p.state = "enter"
	p.spot = choose(h)
	pts.append_array(ground.points(map(h).enter[p.spot]))
	go(p, pts)

func go_out(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	p.state = "out"
	p.hop = 0
	go(p, ground.points(map(p.place).leave[p.spot]))

## The tourist has left the city.
func home(t: Tourism.Tourist) -> void:
	if t.body: t.body.state = "gone"
	t.body = null

## Puts a tourist where the trip has got to.
func _embody(t: Tourism.Tourist) -> void:
	var p := make(t.state)
	if not p: return
	_join(p, t)
	if t.state == "out": t.state = "visit"
	match t.state:
		"visit":
			_seat(p, places[t.goal])
			t.ready = true
		"queue":
			p.place = places[t.goal]
			p.state = "queue"
			p.slot = Game.tourism.spots[t.goal].queue.find(t)
			var q: Vector2 = p.place.slots[mini(p.slot, p.place.slots.size() - 1)]
			put_at(p, Vector3(q.x, 0.15, q.y))
			_turn_in_line(p)
			t.ready = true
		_:
			p.state = "new"
			send(t)
			if p.state == t.state: _skip_ahead(p, randf() * 0.9)

## On the grounds of a sight already.
func _seat(p: Person, h: SightPlace) -> void:
	p.state = "look"
	p.hop = 0
	p.place = h
	p.spot = choose(h)
	go(p, PackedVector4Array())
	put_at(p, spot_at(h, p.spot))
	face(p, h)
	p.ry = p.want

## Somewhere along the way already.
func _skip_ahead(p: Person, part: float) -> void:
	var n := int(p.path.size() * part)
	if n < 1 or n >= p.path.size(): return
	if p.sway < Person.STRAIGHT:
		p.sway = maxi(p.sway, n)
		_sway(p)
	var loose := p.sway < Person.STRAIGHT
	var porch := maxi(0, p.porch - n)
	put_at(p, xyz(p.path[n]))
	go(p, p.path.slice(n), porch if loose else Person.STRAIGHT)
	p.porch = porch

## Everybody moves up; whoever is new comes in at the open end and walks all along the ropes to the last one waiting.
func _run_line(h: SightPlace) -> void:
	var line: Array = Game.tourism.spots[h.id].queue
	for n in line.size():
		var t: Tourism.Tourist = line[n]
		var p: Person = t.body
		if not p or p.slot == n: continue
		var pts := _up_line(p, n)
		p.slot = n
		t.ready = false
		go(p, pts)

func _turn_in_line(p: Person) -> void:
	var h := p.place
	if p.slot > 0:
		var d := h.slots[mini(p.slot, h.slots.size() - 1) - 1] - h.slots[mini(p.slot, h.slots.size() - 1)]
		p.want = atan2(d.x, d.y)
	else: p.want = atan2(-h.dir.x, -h.dir.y)

# ---- the locals ----
func locals_now() -> int:
	if Game.testing(): return Game.RUSH_PEOPLE - 470
	return roundi((14 + 22 * minf(1.5, Game.busy())) * (0.6 if Game.has_seasons() else 1.0))

## Out of one door and in at another, or out of town; part = how far they are already.
func _send_local(part := 0.0) -> void:
	var errands: Array = Game.data.errands
	if errands.is_empty(): return
	var p := make("errand", "local")
	if not p: return
	var w := ground.line(errands.pick_random())
	if randf() < 0.5: w = ground.reversed(w)
	put_at(p, xyz(w[0]))
	go(p, w, 0)
	_skip_ahead(p, part)

## Somebody at the water who can toss a coin now.
func tosser(id: String) -> Person:
	var all: Array = visitors(id).map(func(t): return t.body).filter(func(p): return p and p.state == "look" and not p.moving and p.cheer <= 0)
	return all.pick_random() if not all.is_empty() else null

## Is there a garage drive or a level crossing nearby that could be closed?
func _gates(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for r in gates: if r.has_point(q): return true
	return false

## One step along the way; true when there.
func step(p: Person, dt: float) -> bool:
	if p.skip > 0:   # behind a wall, on the way to a seat
		p.moving = false
		p.skip -= dt
		if p.skip > 0: return false
		put_at(p, xyz(p.path[p.leg]))
		p.hidden = false
		p.leg += 1
		p.from = Vector3.INF
		return p.leg >= p.path.size()
	if p.leg >= p.path.size():
		p.moving = false
		return true
	while p.sway <= p.leg + 1: _sway(p)
	var tgt := p.path[p.leg]
	if p.from == Vector3.INF:
		p.from = p.pos
		p.whole = maxf(0.001, Vector2(tgt.x - p.pos.x, tgt.z - p.pos.z).length())
	var dx := tgt.x - p.pos.x
	var dz := tgt.z - p.pos.z
	var d := sqrt(dx * dx + dz * dz)
	var mv := p.speed * dt
	# wait in front of a garage while its vehicle comes out or goes in
	var low := p.pos.y < 0.2
	if low and _gates(p.pos) and d > 0.01 and p.kind != "vip" and blocked.call(p.pos.x + dx / d * 0.6, p.pos.z + dz / d * 0.6) and not blocked.call(p.pos.x, p.pos.z):
		p.moving = false
		return false
	# At the kerb: wait while the crossing belongs to the cars. Whoever has waited for a moment asks to cross.
	if low:
		var i := 0
		if d < kerb_gap and p.leg + 1 < p.path.size():
			var n := p.path[p.leg + 1]
			var f := (kerb_gap - d) / maxf(0.001, Vector2(n.x - tgt.x, n.z - tgt.z).length())
			i = ground.zebra(tgt.x + (n.x - tgt.x) * f, tgt.z + (n.z - tgt.z) * f)
		else:
			var f := kerb_gap / maxf(0.001, d)
			i = ground.zebra(p.pos.x + dx * f, p.pos.z + dz * f)
		p.into = i if i and not ground.zebra(p.pos.x, p.pos.z) else 0
		if p.into and traffic.crossings.taken(i):
			p.into = 0
			p.moving = false
			p.held += dt
			p.asks = i if p.held > 0.5 else 0
			return false
	p.held = 0
	p.asks = 0
	if d <= mv:
		p.pos = xyz(tgt)
		p.leg += 1
		p.from = Vector3.INF
		if tgt.w > 0.5 and p.leg < p.path.size():
			var n := p.path[p.leg]
			p.hidden = true
			p.skip = 0.6 + Vector2(n.x - p.pos.x, n.z - p.pos.z).length() / p.speed * 0.6
			return false
		var rest := dt - d / p.speed      # on along the next part with what is left of this turn
		return step(p, rest) if rest > 0.005 and p.leg < p.path.size() else p.leg >= p.path.size()
	p.pos = Vector3(p.pos.x + dx / d * mv, p.from.y + (tgt.y - p.from.y) * minf(1, 1 - (d - mv) / p.whole), p.pos.z + dz / d * mv)
	p.want = atan2(dx, dz)
	p.moving = true
	return false

# ---- everybody gets a turn ----
func update(t: float, dt: float) -> void:
	clock += dt
	local_in -= dt
	if local_in <= 0:
		local_in = 0.4
		var n := 0
		for p in list: if p.kind == "local": n += 1
		if n < locals_now(): _send_local()
	rota += rounds.size() * dt / PACE
	while rota >= 1:
		rota -= 1
		next = (next + 1) % rounds.size()
		var h := rounds[next]
		if look(h): _run_place(h, clock - h.last)
		h.last = clock
	# a few at a time, one after the other
	var pace := clampf(list.size() / 5000.0, TURN * Glide.calm, 0.2)   # less often in a big crowd
	turn = minf(turn + list.size() * dt / pace, list.size())
	while turn >= 1:
		turn -= 1
		at -= 1
		if at < 0 or at >= list.size(): at = list.size() - 1
		var p := list[at]
		if p.idle: p.idle = false
		else:
			_turn(p, t)
			p.idle = not p.near and (p.calm or pace < 0.11 and not view.shapes.place.has(p))   # never at a crossing, and nobody may take too long a step
	for p in dressed: if is_instance_valid(p.robe): p.robe.transform = view.pose(p, t)
	view.draw_tickets(t)

func _turn(p: Person, t: float) -> void:
	var gone := minf(clock - p.last, 0.4) if p.last >= 0 else 0.0
	p.last = clock
	p.grow += gone * 3
	_think(p, t, gone)
	if p.state == "gone":
		p.out -= gone * 3
		p.grow = p.out
		if p.out <= 0:
			drop(p)
			return
	if p.moving or p.on: p.on = ground.zebra(p.pos.x, p.pos.z) if p.pos.y < 0.2 and not p.hidden else 0
	if p.on or p.into or p.asks:
		p.near = true
		kerb[p] = true
		if p.on or p.into: traffic.crossings.wake((p.on if p.on else p.into) - 1).busy = true
	elif p.near:
		p.near = false
		kerb.erase(p)
	view.show(p, t, gone)

# ---- at the sights ----
## The line moves up, the guide comes and goes.
func _run_place(h: SightPlace, dt: float) -> void:
	var open := Game.is_open(h.id)
	h.open = open
	_run_line(h)
	if open and Game.guides.has(h.id) and not h.guide:
		var g := make("guide")
		if g:
			g.place = h
			g.size = 1.12
			g.looks = Color(0, 2 + 6 * (randi() % 7), 4, 2 if h.fountain else 2 + 8)   # red shirt, straw hat; a flag for guides, not for the fountain keeper
			put_at(g, Vector3(h.s.post[0], 0.15, h.s.post[1]))
			g.want = atan2(h.dir.x, h.dir.y)
			if Economy.sells(h.id):   # Matteo: dressed in black, a bunch of roses in his hand
				dress(g, 1, 7, 14, 10)
				g.robe = _carry(Roses.bunch(7, true))
			h.guide = g
	if h.guide and (not open or not Game.guides.has(h.id)):
		h.guide.state = "gone"
		h.guide = null
	if h.guide and Economy.sells(h.id): _sell(h, dt)

## Every now and then a visitor who walks past the rose seller stops and buys one.
func _sell(h: SightPlace, dt: float) -> void:
	var g := h.guide
	h.rose_in -= dt
	if h.rose_in > 0: return
	g.want = atan2(h.dir.x, h.dir.y)
	for p in list:
		if not p.trip or p.robe or p.grow < 1 or p.state not in ["walk", "enter", "look", "out", "leave"]: continue
		if Vector2(p.pos.x - g.pos.x, p.pos.z - g.pos.z).length() > 3.4: continue
		p.buy = 2.2
		p.want = atan2(g.pos.x - p.pos.x, g.pos.z - p.pos.z)
		g.want = p.want + PI
		h.rose_in = 25 + randf() * 15
		rose_bought.emit(g, p)
		return

func give_rose(p: Person) -> void:
	if p.state != "gone" and not p.robe and p in list: p.robe = _carry(Roses.bunch(1, false))

func _carry(m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = rose_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ZERO
	add_child(n)
	return n

## What this person does with their turn.
func _think(p: Person, t: float, dt: float) -> void:
	if p.buy > 0:
		p.buy -= dt
		p.moving = false
		if p.buy <= 0 and p.place: p.want = INF
		return
	match p.state:
		"look":
			p.moving = false
			p.cheer -= dt
			p.hop = maxf(0, sin(t * 7 + p.i) * (0.22 if p.cheer > 0 else 0.0))
		"guide", "gone": pass
		"wait":
			p.moving = false
			p.t -= dt
			if p.t < 0:                       # no bus for so long: on foot, then
				p.stop.waiting.erase(p)
				p.next = p.stop
				p.stop = null
				from_bus(p, PackedVector4Array())
		"ride":
			p.t -= dt
			if p.t < -50:                     # the bus is stuck somewhere: they get off and walk the rest
				p.next.riders.erase(p)
				from_bus(p, PackedVector4Array([Vector4(p.next.stand.x, 0.12, p.next.stand.y, 0)]))
		"board":
			p.t -= dt
			if p.t > 0: p.moving = false      # after those in front, and after whoever gets off
			elif step(p, dt): _there(p)
		_:
			if step(p, dt): _there(p)

## The end of the way.
func _there(p: Person) -> void:
	match p.state:
		"walk": Game.tourism.arrived(p.trip)
		"leave": if not _walk_in(p): Game.tourism.arrived(p.trip)
		"go_home":
			p.show = 0                        # indoors: nothing is left to fade away
			p.hidden = true
			Game.tourism.arrived(p.trip)
		"queue":
			if p.slot >= 0 and not p.trip.ready:
				_turn_in_line(p)
				Game.tourism.in_line(p.trip)
		"enter":
			p.state = "look"
			p.trip.ready = true
			face(p, p.place)
		"out": Game.tourism.outside(p.trip, p.place.id)
		"to_stop":
			p.state = "wait"
			p.t = 100
			var d := p.stop.door - p.stop.stand
			p.want = atan2(d.x, d.y) + (randf() - 0.5) * 1.2
		"board":                              # on the bus: out of sight until it gets there
			p.state = "ride"
			p.hidden = true
			p.t = Game.tourism.far("t:" + p.stop.id if p.stop.hub == "" else "g:" + p.stop.hub, "t:" + p.next.id if p.next.hub == "" else "g:" + p.next.hub) / 7.0
			p.stop = null
			p.next.riders.append(p)
		_: p.state = "gone"

## After a new look the old viewpoints may be inside walls.
func reseat(id: String) -> void:
	for t in visitors(id):
		var p: Person = t.body
		if not p: continue
		if t.state == "out":
			t.state = "visit"
			t.t = 1 + randf() * 3
		_seat(p, places[id])
		t.ready = true
		p.grow = 0
		p.show = 1

# ---- people who are not here to sightsee ----
## Clothes by number: skin, hair, shirt, pants, hat (-1 none), pack (-1 none), more = 16 for a VIP in robes.
func dress(p: Person, skin: int, hair: int, shirt: int, pants: int, hat := -1, pack := -1, more := 0) -> void:
	p.looks = Color(0, skin + 6 * hair + 60 * shirt, pants + 12 * maxi(0, hat) + 96 * maxi(0, pack), more + (2 if hat >= 0 else 0) + (4 if pack >= 0 else 0))

## The city's famous guest strolls from one gate to another through the middle of town.
func spawn_vip() -> void:
	var walks: Array = Game.data.vip.walks
	if vip or walks.is_empty(): return
	var w: Array = walks.pick_random()
	var p := make("stroll", "vip")
	if not p: return
	p.size = 1.45
	p.speed = 1.7
	dress(p, 0, 8, 0, 11, -1, -1, 16)
	var pts := ground.points(w[0])
	var b := ground.points(w[1])
	b.reverse()
	put_at(p, xyz(pts[0]))
	pts = pts.slice(1)
	pts.append_array(b.slice(1))
	p.wob = 0.15
	go(p, pts, 0)
	p.robe = MeshInstance3D.new()
	p.robe.mesh = Game.res("toga")
	p.robe.material_override = robe_mat
	Sunlight.moves(p.robe)
	add_child(p.robe)
	vip = p

## The visitors of a sight jump for joy.
func cheer(id: String, sec: float) -> void:
	for t in visitors(id): if t.body: t.body.cheer = sec

## Everybody anew, as after starting over.
func clear_all() -> void:
	if buses: buses.reset()
	while not list.is_empty(): drop(list[0])
	for id in places: places[id].guide = null
	populate()
