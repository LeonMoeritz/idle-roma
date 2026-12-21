class_name Services extends Node3D
## City services: fire brigade, police, hospital and street cleaning. Each has a station in every city and one
## vehicle. From time to time something happens in town; the right vehicle drives there, sorts it out and comes home.
## Stations, the places where things can happen and the thief's beat come from data/<city>.json.

const CREW := {"fire": [10, 6, 4], "police": [11, 7, 5], "medic": [12, 8, -1], "clean": [13, 9, 6]}   # shirt, pants, hat
const HEAP := [[-0.3, -0.2], [0.32, -0.15], [0.02, 0.3], [0.08, -0.05], [-0.5, 0.35], [0.5, 0.42]]
const SMOKE := ["#5a5560", "#b9b4bd"]
const SPARKLE := ["#ffc629", "#fff3bd", "#ff8fc0", "#ffffff"]

class Post:
	var id := ""
	var d: Dictionary
	var c: Traffic.Car
	var station := MeshInstance3D.new()
	var look := -1
	var state := "home"      # home, alarm, out, drive, work, return, in, turn
	var t := 0.0
	var go := 0.0
	var need := 1.0
	var crew: Array = []
	var packing := false
	var home: Vector2
	var door: Vector2
	var n: Vector2

var main: Node3D
var people: People
var traffic: Traffic
var fx: Fx
var mat: Material
var posts := {}
var job := {}
var next := 22.0 + randf() * 18
var jets := []
var flames := []
var bags: Array[MeshInstance3D] = []

func setup(material: Material) -> void:
	mat = material
	for id in Game.data.services:
		var p := Post.new()
		p.id = id
		p.d = Game.data.services[id]
		p.home = Vector2(p.d.home[0], p.d.home[1])
		p.door = Vector2(p.d.door[0], p.d.door[1])
		p.n = Vector2(p.d.n[0], p.d.n[1])
		for c in traffic.cars:
			if c.service and c.kind == id: p.c = c
		p.c.mesh.visible = true
		p.station.material_override = mat
		add_child(p.station)
		posts[id] = p
		_park(p)
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = load("res://models/bag%d.res" % i)
		m.material_override = mat
		m.visible = false
		add_child(m)
		bags.append(m)
	refresh()

## Stations get bigger with the levels of their service.
func refresh() -> void:
	for id in posts:
		var p: Post = posts[id]
		var s := look(id)
		if s == p.look: continue
		p.look = s
		p.station.mesh = Game.res("station_%s_%d" % [id, s])

func look(id: String) -> int: return [0, 1, 1, 2, 3, 3][main.preview] if main.preview else Game.service_look(id)

## Which station is under a tap.
func post_at(from: Vector3, dir: Vector3) -> String:
	for id in posts:
		var d: Dictionary = posts[id].d
		var tr := Transform3D(Basis(Vector3.UP, d.ry), Game.lift(Vector3(d.x, 0, d.z))).affine_inverse()
		var w: Dictionary = Game.data.station
		if AABB(Vector3(-w.w / 2, 0, -w.d / 2), Vector3(w.w, 6, w.d)).intersects_ray(tr * from, tr.basis * dir) != null: return id
	return ""

# ---- what is going on ----
func happen(id: String, where := {}) -> bool:
	var p: Post = posts.get(id)
	if not job.is_empty() or not p or p.state != "home": return false
	var q: Dictionary = where if not where.is_empty() else (p.d.spots.pick_random() if not p.d.spots.is_empty() else {})
	if q.is_empty(): return false
	job = {"id": id, "q": q, "t": 0.0, "actors": [], "post": p, "dir": 1, "caught": false, "puff": 0.0}
	if id == "medic":
		var s := people.add("sick", Vector3(q.x, 0.12, q.z))
		if s:
			s.lie = true
			s.ry = randf() * 6
			s.want = s.ry
			job.actors.append(s)
	if id == "police":
		var a: Array = q.beat[0]
		var s := people.add("thief", Vector3(a[0], a[1], a[2]))
		if s:
			people.dress(s, 0, 7, 14, 10, -1, 5)
			s.speed = 4.4
			people.send(s, q.beat.slice(1))
			job.actors.append(s)
	if id == "clean":
		for i in bags.size():
			var m := bags[i]
			m.visible = true
			m.scale = Vector3.ONE * 0.01
			m.position = Vector3(q.x + HEAP[i][0], 0.5 if i == 3 else 0.1, q.z + HEAP[i][1])
			m.rotation.y = i * 1.7
	p.state = "alarm"
	p.t = 1.4
	return true

func _finish() -> void:
	var q: Dictionary = job.q
	var gems := Game.solved(job.id)
	var top := Vector3(q.x, q.h + 0.5 if q.get("house") else 1.6, q.z)
	main.ui.float_text(top, "+%d" % gems, "gem")
	main.ui.sound("vip")
	fx.burst(top - Vector3(0, 1, 0), 26, SPARKLE, {"speed": 4.5, "size": 0.2})
	for a in job.actors: a.state = "gone"
	for m in bags: m.visible = false
	job = {}
	next = 38 + randf() * 42

func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var m := 1 - t
	return m * m * m * a + 3 * m * m * t * b + 3 * m * t * t * c + t * t * t * d

## Between garage and lane. Walkers stop in front of the driveway (see blocked()).
func _driveway(p: Post, t: float, inward: bool) -> void:
	var l: Traffic.Way = traffic.lanes[p.d.lane.a + ">" + p.d.lane.b]
	var at: float = p.d.back if inward else p.d.out
	var E := traffic.at(l, at)
	var e := (traffic.at(l, at + 0.1) - traffic.at(l, at - 0.1)).normalized()
	var far := p.home + p.n * 4.4
	var K := E - e * 2.1 * (-1 if inward else 1)
	var v := 1 - t if inward else t
	var a := _bez(p.home, far, K, E, v)
	var b := _bez(p.home, far, K, E, minf(1, v + 0.02))
	var c := _bez(p.home, far, K, E, maxf(0, v - 0.02))
	var ry := atan2(b.x - c.x, b.y - c.y) + (PI if inward else 0.0)
	p.c.mesh.transform = Transform3D(Basis(Vector3.UP, ry), Vector3(a.x, 0.125, a.y))
	p.c.pos = a
	p.c.ry = ry

func _in_drive(p: Post, x: float, z: float, pad := 0.0) -> bool:
	var d := Vector2(x, z) - p.door
	var o := absf(d.x * p.n.y - d.y * p.n.x)
	var f := d.dot(p.n)
	return o < 1.25 + pad and f > -0.5 and f < 3.6

## Is this point of the pavement in front of a garage that is being used right now?
func blocked(x: float, z: float) -> bool:
	for id in posts:
		var p: Post = posts[id]
		if p.state in ["out", "in"] and _in_drive(p, x, z): return true
	return false

func _park(p: Post) -> void:
	p.c.mesh.transform = Transform3D(Basis(Vector3.UP, p.d.face), Vector3(p.home.x, 0.16, p.home.y))

func _crew(id: String, at: Vector2) -> People.Person:
	var w := people.add("crew", Vector3(at.x, 0.12, at.y))
	if not w: return null
	var k: Array = CREW[id]
	people.dress(w, randi() % 6, randi() % 7, k[0], k[1], k[2])
	w.speed = 2.6
	w.from0 = at
	return w

func update(t: float, dt: float) -> void:
	jets.clear()
	flames.clear()
	if job.is_empty():
		next -= dt
		if next <= 0 and Game.w.seen and not happen(posts.keys().pick_random()): next = 5
	else:
		_run_job(dt)
	for id in posts: _run_post(posts[id], t, dt)

func _run_job(dt: float) -> void:
	job.t += dt
	var q: Dictionary = job.q
	var p: Post = job.post
	var work := minf(1, p.t / p.need) if p.state == "work" else 1.0 if p.state in ["return", "home", "in", "turn"] else 0.0
	if job.id == "fire":
		var f := minf(1, job.t / 4) * (1 - smoothstep(0.25, 1, work))
		if f > 0.04:
			var big := [3.4, 2.4, 2.7, 2.0]
			for i in q.roof.size(): flames.append([q.roof[i][0], q.roof[i][1] - 0.15, q.roof[i][2], big[i] * (0.3 + f * 0.7)])
			job.puff -= dt
			if job.puff <= 0:
				job.puff = 0.16
				fx.burst(Vector3(q.x, q.h + 1.2, q.z), 1, [SMOKE[0] if f > 0.5 else SMOKE[1]], {"w": 1.4, "speed": 2.2, "up": 1.5, "spread": 0.3, "life": 2.2, "size": 0.7, "g": -0.8, "puff": true})
		if p.state == "work":
			var c := p.c.pos
			var H: float = q.h - 1.7
			var dx: float = q.x - c.x
			var dz: float = q.z - c.y
			var up := maxf(1.2, H + 1.6)
			var vy := sqrt(18 * up)
			var u := (vy + sqrt(maxf(0.1, vy * vy - 18 * H))) / 9
			for e in [-0.25, 0.25]: jets.append([c.x + e, 1.7, c.y, dx / u + e, dz / u - e, up, 22, u * 1.03])
	if job.id == "police" and not job.actors.is_empty():
		var a: People.Person = job.actors[0]
		if p.state != "work" and people.arrived(a):   # the thief runs up and down the pavement
			job.dir *= -1
			var beat: Array = q.beat
			var back := beat.slice(0, -1)
			back.reverse()
			people.send(a, beat.slice(1) if job.dir > 0 else back)
		if p.state == "work" and not job.caught:
			job.caught = true
			people.send(a, [])
			a.cheer = 0
	if job.id == "clean":
		for i in bags.size():
			var left := clampf(bags.size() - i - work * (bags.size() + 0.4), 0, 1) if p.state == "work" else minf(1, job.t * 2 - i * 0.2)
			bags[i].scale = Vector3.ONE * maxf(0.01, left * 1.25)

func _run_post(p: Post, t: float, dt: float) -> void:
	var id := p.id
	var c := p.c
	var busy := p.state != "home"
	var flash := int(t * 5) % 2
	for i in 2: c.lamps[i].visible = busy and p.state not in ["return", "in"] and i == flash
	c.top = 7.6 * (1 + 0.06 * (Game.service(id) - 1))
	p.t += -dt if p.state == "alarm" else dt
	if p.state == "alarm" and p.t <= 0 and traffic.claim(c, p.d.lane.a, p.d.lane.b, p.d.out, p.d.run):
		p.state = "out"
		p.t = 0
		p.go = 0
	if p.state in ["out", "in"]:
		if p.go == 0 and (p.state == "out" or traffic.room_ahead(c, p.d.run)):
			var clear := true
			for o in people.list:
				if o.state != "gone" and not o.hidden and _in_drive(p, o.pos.x, o.pos.z, 0.1): clear = false
			if clear: p.go = 0.001
		if p.go > 0: p.go = minf(1, p.go + dt / 1.5)
		var k := p.go
		_driveway(p, k * k * (3 - 2 * k), p.state == "in")
		if p.go >= 1:
			if p.state == "out":
				var way := traffic.plan({"a": p.d.lane.a, "b": p.d.lane.b, "d": p.d.out}, job.q.k)
				if way.is_empty():   # no way there after all: call it off
					traffic.let_out(c)
					_park(p)
					p.state = "home"
					for a in job.actors: a.state = "gone"
					for m in bags: m.visible = false
					job = {}
					next = 10
					return
				p.state = "drive"
				traffic.send(c, way, p.d.out, job.q.k.d)
			else:
				traffic.let_out(c)
				p.state = "turn"
				p.t = 0
	if p.state == "drive" and c.arrived: _start_work(p)
	if p.state == "work":
		for w in p.crew:
			if w.state != "gone" and not w.moving and w.goal != Vector2.INF and not w.back: w.want = atan2(w.goal.x - w.pos.x, w.goal.y - w.pos.z)
		if p.t > p.need * 0.72 and not p.packing:
			p.packing = true
			for w in p.crew:
				w.back = true
				people.send(w, [[w.from0.x, 0.12, w.from0.y]])
			if not job.actors.is_empty() and id != "fire":   # the thief is taken along, the sick visitor helped to the ambulance
				var a: People.Person = job.actors[0]
				a.lie = false
				a.speed = 2.4
				var to: Vector2 = p.crew[0].from0 if not p.crew.is_empty() else Vector2(a.pos.x, a.pos.z)
				people.send(a, [[to.x, 0.12, to.y]])
		if p.t >= p.need:
			var done := true
			for w in p.crew + ([] if id == "fire" else job.actors):
				if not people.arrived(w): done = false
			if done or p.t > p.need + 5:
				p.packing = false
				for w in p.crew: w.state = "gone"
				p.crew = []
				var q: Dictionary = job.q
				_finish()
				p.state = "return"
				traffic.send(c, traffic.plan(q.k, {"a": p.d.lane.a, "b": p.d.lane.b, "d": p.d.back}), c.d, p.d.back)
	if p.state == "return" and c.arrived:
		p.state = "in"
		p.go = 0
	if p.state == "turn":   # out of sight for a moment, then parked the right way round
		var k := p.t / 0.5
		c.mesh.scale = Vector3.ONE * maxf(0.01, 1 - k if k < 1 else minf(1, k - 1))
		if k >= 1: _park(p)
		if k >= 2:
			c.mesh.scale = Vector3.ONE
			p.state = "home"

func _start_work(p: Post) -> void:
	var id := p.id
	var c := p.c
	var q: Dictionary = job.q
	p.state = "work"
	p.t = 0
	p.need = 8.5 * pow(0.93, Game.service(id) - 1)
	p.crew = []
	var kerb := Vector2(q.kerb[0], q.kerb[1])
	var k := maxf(0.001, kerb.distance_to(c.pos))
	var from := c.pos + (kerb - c.pos) / k * 1.25
	for i in (2 if id == "fire" else 1):
		var w := _crew(id, from)
		if not w: continue
		var a: People.Person = job.actors[0] if not job.actors.is_empty() else null
		var to: Vector2
		if id == "fire":
			var s := 0.8 if i else -0.8
			to = Vector2(kerb.x + s * (kerb.y - c.pos.y) / k, kerb.y - s * (kerb.x - c.pos.x) / k)
		elif id == "police" and a: to = Vector2(a.pos.x + (from.x - a.pos.x) * 0.15, a.pos.z + (from.y - a.pos.z) * 0.15)
		else: to = Vector2(q.x - q.v[0] * 0.85, q.z - q.v[1] * 0.85)
		people.send(w, [[to.x, 0.12, to.y]])
		w.goal = Vector2(a.pos.x, a.pos.z) if a else Vector2(q.x, q.z)
		p.crew.append(w)

## Everybody in the street has been sent away: forget the running incident.
func reset() -> void:
	for m in bags: m.visible = false
	job = {}
	next = 15 + randf() * 15
	for id in posts:
		var p: Post = posts[id]
		traffic.let_out(p.c)
		p.state = "home"
		p.packing = false
		p.crew = []
		p.c.mesh.scale = Vector3.ONE
		p.c.mesh.visible = true
		_park(p)
