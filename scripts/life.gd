class_name Life extends RefCounted
## What people do between two sights: sit down at a cafe or on a bench, get an ice cream from a cart, take a
## photo. The places come from tools/life.py. Whoever has walked for a while takes the next one on their way, and goes on
## from there. For tourism.gd they are on their way all the time.

const CAFE := 0
const BENCH := 1
const PHOTO := 2
const CART := 3
const LISTEN := 5             # to a musician, see scenes.gd
const STALL := 6              # of the market
const SHELTER := 7            # under the eaves of a house, while it rains
const RUN := 5.0             # metres to a shelter
const POSE := 4               # in front of somebody with a camera
const PROJECTS := {CAFE: "lights", CART: "gelato"}      # what has to be built before anybody can go there
const REACH := 2.8            # metres from their way to the place
const SHARE := {STALL: 0.2, LISTEN: 0.05}      # what they spend, compared with a ticket for the next sight; cafes and carts raise all income instead (Economy.city_mult)
const SELL := 4.0             # seconds for one ice cream
const EAT := 26.0             # and to eat it
const ICE := 128              # in what they wear, see people.gd
const CUP := 256
const BAG := 64
# in looks.r: how they hold themselves, and the movements into it and out of it, see lowpoly.gdshaderinc
const SITS := 2.0
const SHOOTS := 3.0
const POSES := 4.0
const DOWN := 5.0
const UP := 6.0
const LIFT := 7.0
const LOWER := 8.0
const REACH_OUT := 9.0
const TAKE := 10.0
const PUT_BACK := 11.0
const BEND := 15.0
const HIP := 0.42 * Glide.BODY      # of somebody of size 1

class Seat:
	var kind := 0
	var group := 0                     # the same for the chairs at one table
	var pos := Vector3.ZERO
	var ry := 0.0
	var door := Vector2.ZERO           # where they leave the pavement
	var way := PackedVector4Array()    # from there to the seat
	var y := 0.12                      # how high the ground is there
	var who: People.Person

class Cart:
	var at := Vector2.ZERO
	var line: Array[Vector2] = []      # the first place is at the cart
	var who: Array[People.Person] = []
	var sold := 0.0
	var kind := CART
	var seller: People.Person          # at a market stall: while it is open

## What somebody has set aside while they take a break.
class Rest:
	var seat: Seat
	var cart: Cart
	var back := ""                     # the state they go on with
	var from := Vector2.ZERO           # where they left their way
	var y := 0.12                      # and how high the ground is there
	var door := Vector2.ZERO           # where they went first: the place on the pavement in front of a seat, the end of a line
	var path := PackedVector4Array()   # and what is left of it
	var sway := 0
	var stage := 0                     # 0 on the way there, 1 there, 2 on the way back, 3 to the hat of a musician
	var road := PackedVector4Array()   # the way there, if it is not just a few steps
	var time := 0.0                    # how long they stay
	var acts: Array = []               # [seconds, looks.r, is that a movement?, what else], one after the other
	var feet := Vector3.ZERO           # where they stand in front of their seat

var people: People
var seats: Array[Seat] = []
var carts: Array[Cart] = []
var near := {}                # square of three metres -> the places somebody there can go to
var eating: Array = []        # [person, seconds left]
var took := [0, 0, 0, 0, 0, 0, 0, 0]      # how many took a break of each kind (for scripts/dev/simulation.gd)

func _init(p: People) -> void:
	people = p
	var d: Dictionary = Game.data.life
	for q: Array in d.seats:
		var s := Seat.new()
		s.kind = int(q[0])
		s.pos = Vector3(q[2], q[3], q[4])
		s.ry = q[5]
		s.door = Vector2(q[6], q[7])
		for i in range(8, q.size(), 2): s.way.append(Vector4(q[i], 0.12, q[i + 1], 0))
		s.group = int(q[1])
		if s.kind == BENCH: s.way.append(Vector4(s.pos.x + sin(s.ry) * 0.42, 0.12, s.pos.z + cos(s.ry) * 0.42, 0))
		seats.append(s)
		_note(s.door, s)
	for q: Array in d.carts:
		add_cart(CART, Vector2(q[0], q[1]), q[3])

func add_cart(kind: int, at: Vector2, line: Array) -> Cart:
	var c := Cart.new()
	c.kind = kind
	c.at = at
	for i in range(0, line.size(), 2): c.line.append(Vector2(line[i], line[i + 1]))
	carts.append(c)
	for v in c.line: _note(v, c)
	return c

## Can anybody go there now?
func _serves(q: RefCounted) -> bool:
	var s := q as Seat
	if not s and q.kind == CART and Weather.wet() or s and (s.kind == SHELTER) != Weather.wet() and s.kind != CAFE: return false
	if not s: return q.seller != null and q.seller.grow >= 1 if q.kind == STALL else is_open(CART)
	return people.scenes.stages[s.group].plays if s.kind == LISTEN else is_open(s.kind)

func _note(at: Vector2, what: RefCounted) -> void:
	var k := Vector2i((at / 3).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var all: Array = near.get_or_add(k + Vector2i(x, y), [])
			if what not in all: all.append(what)

static func is_open(kind: int) -> bool:
	if kind == CART and Daily.on() and (Game.hour() < Daily.CARTS[0] or Game.hour() > Daily.CARTS[1]): return false
	return not PROJECTS.has(kind) or Economy.has_project(PROJECTS[kind])

# ---- there and back ----
## Whoever walks through the streets and has not had a break for a while: is there something here? True if they go there.
func tempt(p: People.Person, dt: float) -> bool:
	if p.trip and p.trip.guest: return false       # their clothes are not made for sitting down
	p.fresh -= dt * (Daily.share(Daily.TIRED) if p.trip else 1.0)
	if p.fresh > 0 or p.on or p.into or p.asks or p.end or p.grow < 1 or p.hidden or p.leg <= p.porch or p.leg >= p.path.size() - 1 or p.pos.y > 0.2: return false
	p.fresh = 0.3
	if p.trip and p.state == "leave" and Game.tourism.time_left(p.trip) < 0: return false      # it is late, and they want to get home
	var all = near.get(Vector2i(floori(p.pos.x / 3), floori(p.pos.z / 3)))
	if all == null: return false
	if p.band and p.band.people.size() > 1: return _together(p, all)
	var at := Vector2(p.pos.x, p.pos.z)
	var best: RefCounted
	var least := RUN if Weather.wet() else REACH
	for q: RefCounted in all:
		var s := q as Seat
		var to := s.door if s else _end_of(q)
		if to == Vector2.INF or s and (s.who or s.kind == PHOTO and not _camera(p) or s.kind == SHELTER and p.brolly >= 0): continue
		if not s and _full_hands(p) or not _serves(q): continue
		var d := at.distance_to(to)
		if d < least and people.crowd.open(at, to) and people.dry(at, to):
			least = d
			best = q
	if not best: return false
	_set_off(p, best, how_long(best))
	return true

func _camera(p: People.Person) -> bool: return p.trip != null and int(p.looks.a) & 32 != 0
func _full_hands(p: People.Person) -> bool: return int(p.looks.a) & (64 + ICE) != 0

func how_long(q: RefCounted) -> float:
	var s := q as Seat
	return 0.0 if not s else 3.0 + randf() * 3 if s.kind == PHOTO else 14.0 + randf() * 26 if s.kind == LISTEN else 20 + randf() * 25 + (10 if s.kind == CAFE else 0)

func _set_off(p: People.Person, to_: RefCounted, time: float, road := PackedVector4Array()) -> void:
	var r := Rest.new()
	r.back = p.state
	r.from = Vector2(p.pos.x, p.pos.z)
	r.y = maxf(0.12, p.pos.y) if r.back != "park" else p.pos.y
	r.path = p.path.slice(p.leg)
	r.sway = p.sway - p.leg if p.sway < People.STRAIGHT else People.STRAIGHT
	r.seat = to_ as Seat
	r.cart = to_ as Cart
	r.time = time
	p.rest = r
	p.hold = false
	p.state = "to_break"
	var to := r.seat.door if r.seat else _end_of(r.cart)
	if r.seat: r.seat.who = p
	else: r.cart.who.append(p)
	r.road = road
	r.door = to
	people.go(p, road.duplicate() if road else PackedVector4Array([Vector4(to.x, r.seat.y if r.seat else 0.12, to.y, 0)]))

## Those who belong together only stop where there is room for all of them: at one table, on one bench, in one line, or
## one of them takes a photo of the others.
func _together(p: People.Person, all: Array) -> bool:
	var b := p.band.people
	if p != b[0]: return false
	var at := Vector2(p.pos.x, p.pos.z)
	for q in b:
		if not _ready(q, p): return false
	var tried := {}
	for q: RefCounted in all:
		var to: Array = []
		var s := q as Seat
		if not s:
			if not _serves(q) or b.any(_full_hands) or q.who.size() + b.size() > q.line.size() or not range(b.size()).all(func(i): return _reach(b[i], q.line[q.who.size() + i])): continue
			for k in b: _set_off(k, q, 0.0)
			return true
		if tried.has(s.kind * 1000 + s.group) or s.kind == SHELTER and b.all(func(o): return o.brolly >= 0) or s.who or not _serves(s): continue
		if s.kind == PHOTO:
			if b.size() < 2 or not _reach(p, s.door): continue
			var shot := b.filter(_camera)
			if shot.is_empty(): continue
			to = _pose(s, b.size() - 1)
			if to.is_empty(): continue
			b = b.duplicate()
			b.erase(shot[0])
			b.push_front(shot[0])
			to.push_front(s)
		else:
			tried[s.kind * 1000 + s.group] = true
			to = seats.filter(func(o): return o.kind == s.kind and o.group == s.group and not o.who)
			if to.size() < b.size(): continue
		var fine := true
		for i in b.size(): fine = fine and _reach(b[i], to[i].door)
		if not fine: continue
		var time := how_long(s)
		for i in b.size(): _set_off(b[i], to[i], time + (1.5 if s.kind == PHOTO else 0.0))
		return true
	return false

func _reach(p: People.Person, to: Vector2) -> bool:
	var at := Vector2(p.pos.x, p.pos.z)
	return to != Vector2.INF and at.distance_to(to) < 5 and people.crowd.open(at, to) and people.dry(at, to)

## At mealtimes the cafes fill up: a free table looks for guests on the ways of others nearby, not only right beside it.
var tables := {}                    # number of the table -> its chairs
var calls := []                     # [table, the way there from where others walk]
func _invite() -> void:
	if not is_open(CAFE): return
	if tables.is_empty():
		for s in seats: if s.kind == CAFE: tables.get_or_add(s.group, []).append(s)
		for q: Array in Game.data.life.calls: calls.append([int(q[0]), people._line(q.slice(1))])
	var chairs := 0
	var taken := 0
	for t: Array in tables.values():
		chairs += t.size()
		for s: Seat in t: if s.who: taken += 1
	if taken >= chairs * (Daily.at(Daily.MEALS) if Daily.on() else 0.6): return
	var c: Array = calls.pick_random()
	var free: Array = tables[c[0]].filter(func(s): return not s.who)
	if free.is_empty(): return
	var road: PackedVector4Array = c[1]
	var at := Vector2(road[0].x, road[0].z)
	for p in people.list:
		if absf(p.pos.x - at.x) > REACH or absf(p.pos.z - at.y) > REACH or p.state not in ["walk", "leave", "errand"] or p.rest: continue
		var b: Array = p.band.people if p.band else [p]
		if b[0] != p or b.size() > free.size() or not b.all(func(q): return _ready(q, p) and _reach(q, at)): continue
		var time := how_long(free[0])
		for i in b.size(): _set_off(b[i], free[i], time, road)
		return

## On their way, with nothing else to mind right now, and near to that one?
func _ready(q: People.Person, p: People.Person) -> bool:
	return q.state == p.state and not (q.on or q.into or q.asks or q.end or q.hidden) and q.grow >= 1 and q.leg > q.porch and q.leg < q.path.size() - 1 and q.pos.y < 0.2 and q.pos.distance_to(p.pos) < 4

## So many places in rows in front of the camera, or none if there is no room.
func _pose(s: Seat, n: int) -> Array:
	var out := []
	var f := Vector2(sin(s.ry), cos(s.ry))
	for i in n:
		var row := i / 3
		var x := (i % 3 - (mini(n - row * 3, 3) - 1) / 2.0) * 0.74
		var at := s.door + f * (2.0 + row * 0.75) + f.orthogonal() * x
		if not people.stands(at.x, at.y) or not people.clear(s.door, at): return []
		var q := Seat.new()
		q.kind = POSE
		q.pos = Vector3(at.x, 0.12, at.y)
		q.ry = atan2(-f.x, -f.y)
		q.door = at
		out.append(q)
	return out

func _end_of(c: Cart) -> Vector2: return Vector2.INF if c.who.size() >= c.line.size() else c.line[c.who.size()]

## One turn of somebody who takes a break (state "break").
func turn(p: People.Person, dt: float) -> void:
	var r := p.rest
	if r.cart and r.stage < 2:
		_in_line(p, dt)
		return
	if r.stage == 1:
		p.moving = false
		p.t -= dt
		if p.t <= 0: _act(p)
		return
	if people.step(p, dt): arrived(p)

func arrived(p: People.Person) -> void:
	var r := p.rest
	if p.state == "to_break":            # off the pavement now, or in line
		p.state = "break"
		if r.cart: return
		people.go(p, r.seat.way)
		return
	if r.stage == 2:
		_go_on(p)
		return
	if r.stage == 3:                     # a coin for the musician
		p.want = r.seat.ry
		p.moving = false
		r.stage = 1
		r.acts = [[0.8, BEND, 1, ""], [0.2, 0, 0, "paid"]]
		_act(p)
		return
	r.stage = 1
	took[r.seat.kind] += 1
	p.want = r.seat.ry
	p.moving = false
	p.t = 0.0
	r.feet = p.pos
	match r.seat.kind:
		PHOTO: r.acts = [[0.5, 0, 0, ""], [0.5, LIFT, 1, ""], [r.time, SHOOTS, 0, ""], [0.5, LOWER, 1, ""]]
		POSE: r.acts = [[0.5, 0, 0, ""], [r.time + 0.8, POSES, 0, ""]]
		SHELTER: r.acts = [[0.5, 0, 0, ""], [2.0 + randf(), 1, 0, "rain"]]
		LISTEN: r.acts = [[0.3, 0, 0, ""]] if people.scenes.stages[r.seat.group].ends or not people.scenes.stages[r.seat.group].who else [[0.5, 0, 0, ""], [r.time, Scenes.LISTENS, 0, ""], [0.1, 0, 0, "tip"]]
		BENCH: r.acts = [[0.5, 0, 0, ""], [0.9, DOWN, 1, "down"], [r.time, SITS, 0, ""], [0.8, UP, 1, "up"]]
		CAFE: r.acts = [[0.5, 0, 0, ""], [0.9, DOWN, 1, "down"], [2 + randf() * 2, SITS, 0, ""], [0.6, TAKE, 1, ""], [r.time, SITS, 0, "cup"],
			[0.5, PUT_BACK, 1, "no cup"], [0.6, SITS, 0, ""], [0.8, UP, 1, "up"]]
	_act(p)

## What comes next: turn round, sit down, take the cup ... The graphics card does the movement, all of it is one message.
func _act(p: People.Person) -> void:
	var r := p.rest
	if r.acts.is_empty():
		_rise(p)
		return
	var a: Array = r.acts.pop_front()
	p.t = a[0]
	p.looks.r = a[1]
	p.act = a[0] if a[2] else 0.0
	p.restyle = true
	match a[3]:
		"down":
			p.pos = r.seat.pos
			p.pos.y -= HIP * p.size
		"up": p.pos = r.feet
		"cup":
			p.looks.a = int(p.looks.a) | CUP
		"rain": if Weather.wet(): r.acts = [[0.7 + randf() * 2, 1, 0, "rain"]]       # they wait until it stops
		"tip":
			var s := people.scenes.stages[r.seat.group]
			var at := s.at + Vector2(sin(s.ry), cos(s.ry)) * 1.15
			if s.who and not s.tip and randf() < 0.7 and Vector2(p.pos.x, p.pos.z).distance_to(at) < 1.3:
				s.tip = p
				r.stage = 3
				people.go(p, PackedVector4Array([Vector4(at.x, 0.12, at.y, 0)]))
		"paid":
			people.scenes.stages[r.seat.group].tip = null
			_pay(p, LISTEN)
		"no cup": p.looks.a = int(p.looks.a) & ~CUP

func _rise(p: People.Person) -> void:
	var r := p.rest
	r.stage = 2
	p.looks.r = 0
	p.pos.y = r.seat.y
	var pts := people.reversed(r.seat.way)
	pts.append(Vector4(r.seat.door.x, r.seat.y, r.seat.door.y, 0))
	people.go(p, pts)

## Everybody in line at a cart moves up; the first one is served.
func _in_line(p: People.Person, dt: float) -> void:
	var c := p.rest.cart
	var n := c.who.find(p)
	var at := Vector2(p.pos.x, p.pos.z)
	var d := at.distance_to(c.line[n])
	if d > 0.05:
		var to := at.move_toward(c.line[n], p.speed * 0.7 * dt)
		p.want = atan2(to.x - at.x, to.y - at.y)
		p.pos.x = to.x
		p.pos.z = to.y
		p.moving = true
		return
	p.moving = false
	var look := c.at if n == 0 else c.line[n - 1]
	p.want = atan2(look.x - at.x, look.y - at.y)
	if n: return
	if c.sold < SELL and c.sold + dt >= SELL:
		Scenes.pose(p, REACH_OUT, 0.6)
		if c.seller: Scenes.pose(c.seller, REACH_OUT, 0.6)
	c.sold += dt
	if c.sold < SELL + 0.6: return
	c.sold = 0
	p.looks.r = 0
	c.who.pop_front()
	took[c.kind] += 1
	var got := ICE if c.kind == CART else BAG
	p.looks.a = int(p.looks.a) | got
	p.restyle = true
	if c.seller: Scenes.pose(c.seller, 1.0)
	eating.append([p, EAT * (0.7 + randf() * 0.6) * (1 if got == ICE else 6), got])
	_pay(p, c.kind)
	_go_on(p)

## Back to where they left their way, or straight on to its next corner.
func _go_on(p: People.Person) -> void:
	var r := p.rest
	release(p)
	p.fresh = 50 + randf() * 90 if not p.band or p.band.people[0] == p else INF
	p.state = r.back
	var at := Vector2(p.pos.x, p.pos.z)
	var pts := PackedVector4Array()
	var n := Vector2(r.path[0].x, r.path[0].z)
	if r.road:
		pts = people.reversed(r.road)
		at = Vector2(pts[-1].x, pts[-1].z)
	if not _free(at, n):
		# the line at a cart has taken them further, and now something is in between, like the waiting line of a sight: to a later corner of their way then
		var k := 1
		while k < mini(4, r.path.size() - 1) and not _free(at, Vector2(r.path[k].x, r.path[k].z)): k += 1
		if k < mini(4, r.path.size() - 1):
			r.path = r.path.slice(k)
			if r.sway < People.STRAIGHT: r.sway = maxi(r.sway - k, 0)
		else:
			if not _free(at, r.from) and not r.road: pts.append(Vector4(r.door.x, r.seat.y if r.seat else 0.12, r.door.y, 0))
			pts.append(Vector4(r.from.x, r.y, r.from.y, 0))
	var more := pts.size()
	pts.append_array(r.path)
	people.go(p, pts)
	if r.sway < People.STRAIGHT: p.sway = maxi(r.sway, 1) + more

func _free(a: Vector2, b: Vector2) -> bool: return people.crowd.open(a, b) and people.dry(a, b)

## Their place is free again.
func release(p: People.Person) -> void:
	if not p.rest: return
	if p.rest.seat:
		p.rest.seat.who = null
		if p.rest.seat.kind == LISTEN and people.scenes.stages[p.rest.seat.group].tip == p: people.scenes.stages[p.rest.seat.group].tip = null
	if p.rest.cart:
		if p.rest.cart.who.find(p) == 0:
			p.rest.cart.sold = 0
			if p.rest.cart.seller: Scenes.pose(p.rest.cart.seller, 1.0)
		p.rest.cart.who.erase(p)
	p.rest = null

func _pay(p: People.Person, kind: int) -> void:
	if p.trip and SHARE.has(kind): Game.tourism.treat(p.trip, SHARE[kind])

## It has begun to rain: those on a bench get up, and whoever has no umbrella looks for a dry place.
func _get_wet() -> void:
	for p in people.list:
		if p.rest and p.rest.stage == 1 and p.rest.seat and p.rest.seat.kind == BENCH and p.looks.r == SITS: p.t = minf(p.t, randf() * 3)
		if p.brolly < 0: p.fresh = minf(p.fresh, randf() * 5)

var ask := 0.0
var wet := false
func update(dt: float) -> void:
	if wet != Weather.wet():
		wet = not wet
		if wet: _get_wet()
	ask += dt
	if ask > 0.25:
		ask = 0
		_invite()
	for i in range(eating.size() - 1, -1, -1):
		eating[i][1] -= dt
		if eating[i][1] > 0: continue
		var p: People.Person = eating[i][0]
		p.looks.a = int(p.looks.a) & ~int(eating[i][2])
		p.restyle = true
		eating.remove_at(i)

# ---- the benches ----
const WOOD := Color("#a9743f")
const IRON := Color("#3b3f4a")
func build(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in Game.data.life.benches:
		var at := Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3.ONE * Glide.SCALE), Vector3(q[0], 0.1, q[1]))
		for k in 3: Roads.box(st, at * Transform3D(Basis(), Vector3(0, 0.39, -0.16 + k * 0.17)), Vector3(1.6, 0.06, 0.13), WOOD)
		for k in 2: Roads.box(st, at * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.6 + k * 0.19, -0.29 - k * 0.035)), Vector3(1.6, 0.13, 0.05), WOOD)
		for x: float in [-0.64, 0.64]:
			Roads.box(st, at * Transform3D(Basis(), Vector3(x, 0.18, 0.13)), Vector3(0.07, 0.36, 0.07), IRON)
			Roads.box(st, at * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(x, 0.44, -0.27)), Vector3(0.07, 0.88, 0.07), IRON)
			Roads.box(st, at * Transform3D(Basis(), Vector3(x, 0.34, -0.05)), Vector3(0.07, 0.05, 0.42), IRON)
	var m := MeshInstance3D.new()
	m.mesh = Relief.lay(st.commit())
	m.material_override = mat
	Plate.still(m)
	people.add_child(m)
