class_name Crowd extends RefCounted
## People who mind each other (test city): whoever has to wait at a crossing takes a place of their own beside or behind the
## others, whoever walks goes round those in the way or behind them, and those who come towards each other both keep right.
## It only looks at who is within a step or two: everybody is noted in a square of two metres.

const NEAR := 0.62            # metres from middle to middle: closer than that, two people would touch
const BEHIND := 0.9           # that much room to whoever walks in front
const CARE := 150.0           # people further from the camera are too small for anybody to see whether they touch
const SEE := 1.5              # so far ahead somebody looks
const PATIENCE := 0.8         # seconds of standing in each other's way until they squeeze past ...
const SQUEEZE := 0.5          # ... and so long that takes

## One end of a crossing, with its waiting places: the best first.
class End:
	var i := 0                # number of the crossing + 1, as everywhere in people.gd
	var mid := Vector2.ZERO   # of the crossing
	var out := Vector2.ZERO   # from there to this side
	var along := Vector2.ZERO
	var half := 0.0
	var places: Array[Vector2] = []
	var worth := PackedFloat32Array()
	var who: Array[People.Person] = []

var people: People
var homeless := {}            # crossing -> how often nobody found a place there (counted for scripts/dev/simulation.gd)
var always := false           # also those nobody sees, for scripts/dev/simulation.gd
var close := PackedByteArray()        # cells within three metres of a crossing
var swept := PackedByteArray()        # pavement that the cars pass so closely that nobody should stand there
var ends: Array[End] = []     # two for each crossing
var squares := []             # who is where, in squares of two metres
const WIDE := 160

func _init(p: People) -> void:
	people = p
	squares.resize(WIDE * WIDE)
	close.resize(p.ok.size())
	for q in Game.data.crossings:
		var r: float = q.half + 3.2
		for x in range(int((q.x - r - p.gx) / p.gs), int((q.x + r - p.gx) / p.gs) + 1):
			for z in range(int((q.z - r - p.gz) / p.gs), int((q.z + r - p.gz) / p.gs) + 1):
				if x >= 0 and z >= 0 and x < p.gw and z < p.gh: close[z * p.gw + x] = 1

## As soon as the ways of the cars are known: where people wait.
func plan(ways: Array) -> void:
	swept.resize(people.ok.size())
	for w: Traffic.Way in ways:
		var d := 0.0
		while d < w.length:
			var at := people.traffic.at(w, d)
			d += 0.25
			for x in range(int((at.x - 1.0 - people.gx) / people.gs), int((at.x + 1.0 - people.gx) / people.gs) + 1):
				for z in range(int((at.y - 1.0 - people.gz) / people.gs), int((at.y + 1.0 - people.gz) / people.gs) + 1):
					if x >= 0 and z >= 0 and x < people.gw and z < people.gh: swept[z * people.gw + x] = 1
	for i in Game.data.crossings.size():
		var q: Dictionary = Game.data.crossings[i]
		for side: float in [1, -1]:
			var e := End.new()
			e.i = i + 1
			e.mid = Vector2(q.x, q.z)
			e.out = Vector2(q.dx, q.dz) * side
			e.along = Vector2(q.dx, q.dz).orthogonal()
			e.half = q.half
			_find_places(e)
			ends.append(e)

## In rows along the kerb. From the second row on there has to be room behind, or nobody could walk past.
func _find_places(e: End) -> void:
	var found := []
	for row in 5:
		for k in range(-10, 11):       # far from the crossing only when it is crowded
			var x := k * 0.74 + (0.37 if row % 2 else 0.0)
			var y := e.half + 0.3 + row * 0.7
			var at := e.mid + e.out * y + e.along * x
			if not _free(at) or not people.clear(at, e.mid + e.out * (e.half + 0.2) + e.along * clampf(x, -0.7, 0.7)): continue
			if row and not (_free(at + e.out * 0.45) and _free(at + e.out * 0.8)): continue
			found.append([row * 0.8 + absf(x) * 0.75, at])
	found.sort_custom(func(a, b): return a[0] < b[0])
	for q in found:
		e.worth.append(q[0])
		e.places.append(q[1])
	e.who.resize(found.size())

func _free(at: Vector2) -> bool:
	var c := people.cell(at.x, at.y)
	return c >= 0 and people.ok[c] in [1, 2] and swept[c] == 0

func is_swept(at: Vector3) -> bool:
	var c := people.cell(at.x, at.z)
	return c >= 0 and swept[c] == 1

# ---- waiting ----
func by_crossing(p: People.Person) -> bool:
	var c := people.cell(p.pos.x, p.pos.z)
	return c >= 0 and close[c] == 1

## The crossing ahead belongs to the cars: find a place. False if there is none, then they stop where they are.
func claim(p: People.Person, i: int) -> bool:
	var at := Vector2(p.pos.x, p.pos.z)
	var e := ends[i * 2 - 2]
	if (at - e.mid).dot(e.out) < 0: e = ends[i * 2 - 1]
	if (at - e.mid).dot(e.out) < e.half - 0.2: return false
	var best := -1
	var least := 1e9
	for k in e.places.size():
		if e.who[k]: continue
		var c := e.worth[k] + at.distance_to(e.places[k]) * 0.5
		if c < least and people.clear(at, e.places[k]):
			least = c
			best = k
	if best < 0 or least > 9:
		if always: homeless[i] = homeless.get(i, 0) + 1
		return false
	e.who[best] = p
	p.end = e
	p.nr = best
	p.go_in = 0.1 + e.worth[best] * 0.35 + p.own * 0.3      # those in front start first
	p.into = 0
	return true

## Nobody waits where turning cars pass: a step back from the crossing then. False if they stand well.
func back(p: People.Person, i: int, mv: float) -> bool:
	if not is_swept(p.pos): return false
	var at := Vector2(p.pos.x, p.pos.z)
	var e := ends[i * 2 - 2]
	if (at - e.mid).dot(e.out) < 0: e = ends[i * 2 - 1]
	var best := Vector2.INF
	var least := 1e9
	for to in e.places:             # towards the nearest waiting place, taken or not
		var d := at.distance_squared_to(to)
		if d < least and people.clear(at, to):
			least = d
			best = to
	if best == Vector2.INF: return false
	at = at.move_toward(best, mv)
	p.pos.x = at.x
	p.pos.z = at.y
	p.from = Vector3.INF
	p.moving = true
	return true

func leave(p: People.Person) -> void:
	if not p.end: return
	p.end.who[p.nr] = null
	p.end = null

## One turn of somebody who has a place. False when they go on.
func wait(p: People.Person, dt: float) -> bool:
	var e := p.end
	if people.traffic.taken(e.i): p.go_in = maxf(p.go_in, 0.1 + e.worth[p.nr] * 0.35)
	else:
		p.go_in -= dt
		if p.go_in <= 0:
			leave(p)
			_cross(p, e)
			p.held = 0
			p.asks = 0
			return false
	p.held += dt
	p.asks = e.i if p.held > 0.5 else 0
	var to := e.places[p.nr] - Vector2(p.pos.x, p.pos.z)
	var d := to.length()
	if d < 0.05:
		p.moving = false
		p.want = atan2(-e.out.x, -e.out.y) + (p.own - 0.5) * 0.7
		return true
	var f := to / d
	var mv := minf(d, step(p, f.x, f.y, p.speed * dt, dt, e.places[p.nr]))
	p.pos.x += f.x * mv
	p.pos.z += f.y * mv
	p.want = atan2(f.x, f.y)
	p.moving = mv > 0.01
	return true

## Straight over from where they stood, side by side with the others, and on from there along the way they had.
func _cross(p: People.Person, e: End) -> void:
	p.from = Vector3.INF
	var k := p.leg
	while k < p.path.size() and k < p.leg + 8:
		if (Vector2(p.path[k].x, p.path[k].z) - e.mid).dot(e.out) < 0.3 - e.half: break
		k += 1
	if k >= p.path.size() or k >= p.leg + 8: return
	var at := Vector2(p.pos.x, p.pos.z)
	var on := Vector2(p.path[k].x, p.path[k].z)
	var x := clampf((at - e.mid).dot(e.along), -0.75, 0.75)
	for part: float in [1.0, 0.5, 0.0]:
		var a := e.mid + e.out * (e.half + 0.1) + e.along * x * part
		var b := e.mid - e.out * (e.half + 0.3) + e.along * x * part
		if not (people.clear(at, a) and people.clear(a, b) and people.clear(b, on)): continue
		var pts := PackedVector4Array([Vector4(a.x, 0.12, a.y, 0), Vector4(b.x, 0.12, b.y, 0)])
		pts.append_array(p.path.slice(k))
		if p.sway < People.STRAIGHT: p.sway = maxi(p.sway - k, 0) + 2
		p.path = pts
		p.leg = 0
		p.porch = 0
		return

# ---- walking ----
func _square(x: float, z: float) -> int:
	return clampi(int(x * 0.5 + WIDE / 2.0), 0, WIDE - 1) * WIDE + clampi(int(z * 0.5 + WIDE / 2.0), 0, WIDE - 1)

func note(p: People.Person) -> void:
	var key := -1 if not p.minds or p.hidden or p.state == "gone" or p.state == "ride" or p.pos.y > 0.3 else _square(p.pos.x, p.pos.z)
	if key == p.square: return
	if p.square >= 0: squares[p.square].erase(p)
	p.square = key
	if key < 0: return
	if squares[key] == null: squares[key] = [p]
	else: squares[key].append(p)

func forget(p: People.Person) -> void:
	leave(p)
	if p.square >= 0: squares[p.square].erase(p)
	p.square = -1

## Somebody wants to go mv metres towards (fx, fz); mv = 0: just stands there. Moves them aside if need be (then p.from
## is INF), but only where the way on to the next corner stays free, and says how far they get. Whoever is too close is pushed away a little, so that no knot of people can last.
func step(p: People.Person, fx: float, fz: float, mv: float, dt: float, to := Vector2.INF) -> float:
	p.fx = fx
	p.fz = fz
	var squeeze := p.jam < 0
	if squeeze: p.jam = minf(0, p.jam + dt)
	var stuck := false
	var px := p.pos.x
	var pz := p.pos.z
	var mx := px + fx * 0.6
	var mz := pz + fz * 0.6
	var x0 := clampi(int((mx - 0.9) * 0.5 + WIDE / 2.0), 0, WIDE - 1)
	var x1 := clampi(int((mx + 0.9) * 0.5 + WIDE / 2.0), 0, WIDE - 1)
	var z0 := clampi(int((mz - 0.9) * 0.5 + WIDE / 2.0), 0, WIDE - 1)
	var z1 := clampi(int((mz + 0.9) * 0.5 + WIDE / 2.0), 0, WIDE - 1)
	var sx := 0.0
	var sz := 0.0
	var side := 0.0
	var pace := 1.0
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var all = squares[x * WIDE + z]
			if all == null: continue
			for q: People.Person in all:
				if q == p: continue
				var rx := q.pos.x - px
				var rz := q.pos.z - pz
				var r := rx * rx + rz * rz
				if r > SEE * SEE: continue
				var a := rx * fx + rz * fz
				var b := rz * fx - rx * fz          # > 0: to the right
				if r < NEAR * NEAR:
					r = sqrt(r)
					var push := (NEAR - r) * (1.0 if q.end or q.state == "wait" else 0.5)
					if r > 0.02:
						sx -= rx / r * push
						sz -= rz / r * push
					else:
						var way := 1.0 if p.i < q.i else -1.0
						sx -= fz * way * push
						sz += fx * way * push
				if squeeze or a < -0.1 or b > NEAR or b < -NEAR or mv == 0: continue
				var same := q.fx * fx + q.fz * fz if q.moving else 0.0
				if a < 0.1:
					if same > 0.5 and p.i > q.i and r < NEAR: pace = minf(pace, 0.45)     # abreast and too close: one of them falls back
					continue
				if same > 0.5:       # behind them, a step away
					if a < BEHIND + 0.3 and (a > absf(b) or p.i > q.i): pace = minf(pace, clampf(q.speed * same / p.speed + (a - BEHIND) * 1.5, 0.15, 1))
					continue
				# round them: to the right if they come from the front, else where it is shorter
				var s := 1.0 if b <= 0 or same < -0.4 and b < 0.2 else -1.0
				side += s * (1 - absf(b) / NEAR + 0.3)
				if a < 0.45 and absf(b) < 0.3: stuck = true
				pace = minf(pace, 0.85 if a > NEAR else 0.55 if absf(b) > 0.3 or a > 0.45 else 0.2)
	if sx == 0 and sz == 0 and side == 0:
		if not squeeze: p.jam = 0
		return mv * pace
	side = clampf(side, -1, 1) * p.speed * 0.8 * dt
	if absf(side) > 0.01 and not _may(p, px - fz * side * 2, pz + fx * side * 2, Vector2.INF): side = -side      # no room there
	sx -= fz * side
	sz += fx * side
	var most := p.speed * 0.9 * dt
	var l := sqrt(sx * sx + sz * sz)
	if l > most:
		sx *= most / l
		sz *= most / l
	if not _may(p, px + sx, pz + sz, to):
		if _may(p, px + sx, pz, to): sz = 0
		elif _may(p, px, pz + sz, to): sx = 0
		else:
			sx = 0
			sz = 0
	if absf(sx) + absf(sz) > 0.004:
		p.pos.x += sx
		p.pos.z += sz
		p.from = Vector3.INF
	if squeeze: return mv
	if not stuck: p.jam = maxf(0, p.jam - dt * 0.5)
	else:
		p.jam += dt
		if p.jam > PATIENCE: p.jam = -SQUEEZE
	return mv * pace

## May they step aside to there? Not onto the road.
func _may(p: People.Person, x: float, z: float, to: Vector2) -> bool:
	var c := people.cell(x, z)
	if c < 0 or people.ok[c] == 0 or not p.on and (people.zeb[c] or swept[c]): return false
	return to == Vector2.INF or people.clear(Vector2(x, z), to)

## Near enough to a corner of the way to go for the next one? If all had to touch the same point, they would get in each other's way.
func passes(p: People.Person, d: float) -> bool:
	if d > 0.9 or p.leg + 1 >= p.path.size() or p.path[p.leg].w > 0.5: return false
	var n := p.path[p.leg + 1]
	return absf(n.y - p.pos.y) < 0.02 and people.clear(Vector2(p.pos.x, p.pos.z), Vector2(n.x, n.z))
