class_name Life extends RefCounted
## What people do between two sights (test city): sit down at a cafe or on a bench, get an ice cream from a cart, take a
## photo. The places come from tools/life.py. Whoever has walked for a while takes the next one on their way, and goes on
## from there. For tourism.gd they are on their way all the time.

const CAFE := 0
const BENCH := 1
const PHOTO := 2
const CART := 3
const PROJECTS := {CAFE: "lights", CART: "gelato"}      # what has to be built before anybody can go there
const REACH := 2.8            # metres from their way to the place
const SHARE := {CAFE: 0.35, CART: 0.15}                 # what they spend, compared with a ticket for the next sight
const SELL := 4.0             # seconds for one ice cream
const EAT := 26.0             # and to eat it
const ICE := 128              # in what they wear, see people.gd
const CUP := 256
const SITS := 2.0             # in looks.r: how they hold themselves, see lowpoly.gdshaderinc
const SHOOTS := 3.0
const HIP := 0.42 * 1.12      # of somebody of size 1

class Seat:
	var kind := 0
	var pos := Vector3.ZERO
	var ry := 0.0
	var door := Vector2.ZERO           # where they leave the pavement
	var way := PackedVector4Array()    # from there to the seat
	var who: People.Person

class Cart:
	var at := Vector2.ZERO
	var line: Array[Vector2] = []      # the first place is at the cart
	var who: Array[People.Person] = []
	var sold := 0.0

## What somebody has set aside while they take a break.
class Rest:
	var seat: Seat
	var cart: Cart
	var back := ""                     # the state they go on with
	var from := Vector2.ZERO           # where they left their way
	var path := PackedVector4Array()   # and what is left of it
	var sway := 0
	var stage := 0                     # 0 on the way there, 1 there, 2 on the way back

var people: People
var seats: Array[Seat] = []
var carts: Array[Cart] = []
var near := {}                # square of three metres -> the places somebody there can go to
var eating: Array = []        # [person, seconds left]
var took := [0, 0, 0, 0]      # how many took a break of each kind (for scripts/dev/simulation.gd)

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
		seats.append(s)
		_note(s.door, s)
	for q: Array in d.carts:
		var c := Cart.new()
		c.at = Vector2(q[0], q[1])
		for i in range(0, q[3].size(), 2): c.line.append(Vector2(q[3][i], q[3][i + 1]))
		carts.append(c)
		for v in c.line: _note(v, c)

func _note(at: Vector2, what: RefCounted) -> void:
	var k := Vector2i((at / 3).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var all: Array = near.get_or_add(k + Vector2i(x, y), [])
			if what not in all: all.append(what)

static func is_open(kind: int) -> bool: return not PROJECTS.has(kind) or Economy.has_project(PROJECTS[kind])

# ---- there and back ----
## Whoever walks through the streets and has not had a break for a while: is there something here? True if they go there.
func tempt(p: People.Person, dt: float) -> bool:
	p.fresh -= dt
	if p.fresh > 0 or p.on or p.into or p.asks or p.end or p.grow < 1 or p.hidden or p.leg <= p.porch or p.leg >= p.path.size() - 1 or p.pos.y > 0.2: return false
	p.fresh = 0.3
	var all = near.get(Vector2i(floori(p.pos.x / 3), floori(p.pos.z / 3)))
	if all == null: return false
	var at := Vector2(p.pos.x, p.pos.z)
	var best: RefCounted
	var least := REACH
	for q: RefCounted in all:
		var s := q as Seat
		var to := s.door if s else _end_of(q)
		if to == Vector2.INF or s and (s.who or s.kind == PHOTO and not (p.trip and int(p.looks.a) & 32)): continue
		if not s and (int(p.looks.a) & (64 + ICE)): continue           # no hand free
		if not is_open(s.kind if s else CART): continue
		var d := at.distance_to(to)
		if d < least and people.clear(at, to) and dry(at, to):
			least = d
			best = q
	if not best: return false
	var r := Rest.new()
	r.back = p.state
	r.from = at
	r.path = p.path.slice(p.leg)
	r.sway = p.sway - p.leg if p.sway < People.STRAIGHT else People.STRAIGHT
	r.seat = best as Seat
	r.cart = best as Cart
	p.rest = r
	p.state = "to_break"
	var to := r.seat.door if r.seat else _end_of(r.cart)
	if r.seat: r.seat.who = p
	else: r.cart.who.append(p)
	people.go(p, PackedVector4Array([Vector4(to.x, 0.12, to.y, 0)]))
	return true

## No crossing between the two
func dry(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in n + 1:
		var v := a.lerp(b, i / float(maxi(1, n)))
		if people.zebra(v.x, v.y): return false
	return true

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
		if p.t > 0: return
		_rise(p)
		return
	if people.step(p, dt): arrived(p)

func arrived(p: People.Person) -> void:
	var r := p.rest
	if p.state == "to_break":            # off the pavement now, or in line
		p.state = "break"
		if r.cart: return
		var pts := r.seat.way.duplicate()
		pts.append(Vector4(r.seat.pos.x, 0.12, r.seat.pos.z, 0))
		people.go(p, pts)
		return
	if r.stage == 2:
		_go_on(p)
		return
	r.stage = 1
	took[r.seat.kind] += 1
	p.want = r.seat.ry
	p.moving = false
	if r.seat.kind == PHOTO:
		p.t = 3.5 + randf() * 4
		p.looks.r = SHOOTS
		p.restyle = true
	else:
		p.pos = r.seat.pos
		p.pos.y -= HIP * p.size
		p.looks.r = SITS
		p.restyle = true
		p.t = 20 + randf() * 25
		if r.seat.kind == CAFE:
			p.t += 15
			p.looks.a = int(p.looks.a) | CUP
			_pay(p, CAFE)

func _rise(p: People.Person) -> void:
	var r := p.rest
	r.stage = 2
	p.looks.r = 0
	p.looks.a = int(p.looks.a) & ~CUP
	p.pos.y = 0.12
	var pts := people.reversed(r.seat.way)
	pts.append(Vector4(r.seat.door.x, 0.12, r.seat.door.y, 0))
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
	c.sold += dt
	if c.sold < SELL: return
	c.sold = 0
	c.who.pop_front()
	took[CART] += 1
	p.looks.a = int(p.looks.a) | ICE
	p.restyle = true
	eating.append([p, EAT * (0.7 + randf() * 0.6)])
	_pay(p, CART)
	_go_on(p)

## Back to where they left their way, or straight on to its next corner.
func _go_on(p: People.Person) -> void:
	var r := p.rest
	release(p)
	p.fresh = 50 + randf() * 90
	p.state = r.back
	var at := Vector2(p.pos.x, p.pos.z)
	var pts := PackedVector4Array()
	var n := Vector2(r.path[0].x, r.path[0].z)
	if not (people.clear(at, n) and dry(at, n)): pts.append(Vector4(r.from.x, 0.12, r.from.y, 0))
	var more := pts.size()
	pts.append_array(r.path)
	people.go(p, pts)
	if r.sway < People.STRAIGHT: p.sway = maxi(r.sway, 1) + more

## Their place is free again.
func release(p: People.Person) -> void:
	if not p.rest: return
	if p.rest.seat: p.rest.seat.who = null
	if p.rest.cart:
		if p.rest.cart.who.find(p) == 0: p.rest.cart.sold = 0
		p.rest.cart.who.erase(p)
	p.rest = null

func _pay(p: People.Person, kind: int) -> void:
	if p.trip: Game.tourism.treat(p.trip, SHARE[kind])

func update(dt: float) -> void:
	for i in range(eating.size() - 1, -1, -1):
		eating[i][1] -= dt
		if eating[i][1] > 0: continue
		var p: People.Person = eating[i][0]
		p.looks.a = int(p.looks.a) & ~ICE
		p.restyle = true
		eating.remove_at(i)

# ---- the benches ----
const WOOD := Color("#a9743f")
const IRON := Color("#3b3f4a")
func build(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in Game.data.life.benches:
		var at := Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.1, q[1]))
		for k in 3: Roads.box(st, at * Transform3D(Basis(), Vector3(0, 0.39, -0.16 + k * 0.17)), Vector3(1.6, 0.06, 0.13), WOOD)
		for k in 2: Roads.box(st, at * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.6 + k * 0.19, -0.29 - k * 0.035)), Vector3(1.6, 0.13, 0.05), WOOD)
		for x: float in [-0.64, 0.64]:
			Roads.box(st, at * Transform3D(Basis(), Vector3(x, 0.18, 0.13)), Vector3(0.07, 0.36, 0.07), IRON)
			Roads.box(st, at * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(x, 0.44, -0.27)), Vector3(0.07, 0.88, 0.07), IRON)
			Roads.box(st, at * Transform3D(Basis(), Vector3(x, 0.34, -0.05)), Vector3(0.07, 0.05, 0.42), IRON)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	Plate.still(m)
	people.add_child(m)
