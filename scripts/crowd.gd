class_name Crowd extends RefCounted
## People who mind each other: whoever has to wait at a crossing takes a place of their own beside or behind the
## others, whoever walks goes round those in the way or behind them, and those who come towards each other both keep right.
## It only looks at who is within a step or two: everybody is noted in a square of two metres.

const NEAR := 0.47            # metres from middle to middle: closer than that, two people would touch
const BEHIND := 0.7           # that much room to whoever walks in front ...
const CLOSE := 0.42           # ... and when they hardly move
const RAILS := 2.6            # so far from the middle of a railway track the trains go past
const CARE := 110.0           # people further from the camera are too small for anybody to see whether they touch
const FAR := 7.0              # so far ahead they look for people who stand in the way: one way round all of them
const STEP := 0.15            # they look for room beside their way in such steps ...
const WAYS := 16              # ... and so many of them to either side
const LOOK := 0.5             # seconds between two such looks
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
var swept := PackedByteArray()        # pavement that the cars pass so closely that nobody should stand there; 2: a car would touch them
var lanes := PackedByteArray()        # where the waiting lines of the sights are: nobody steps aside into them
var walk := PackedByteArray()         # pavement without those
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
	lanes.resize(people.ok.size())
	for id: String in people.places:
		var s: Array[Vector2] = people.places[id].slots
		for i in s.size() - 1:
			var n := ceili(s[i].distance_to(s[i + 1]) / 0.15)
			for k in n + 1:
				var at := s[i].lerp(s[i + 1], k / float(n))
				for x in 3:
					for z in 3:
						var c := people.cell(at.x + (x - 1) * 0.25, at.y + (z - 1) * 0.25)
						if c >= 0: lanes[c] = 1
	walk.resize(people.ok.size())
	for c in walk.size(): walk[c] = 1 if people.ok[c] > 0 and lanes[c] == 0 else 0
	for w: Traffic.Way in ways:
		var d := 0.0
		while d < w.length:
			var at := people.traffic.at(w, d)
			d += 0.25
			for x in range(int((at.x - 1.0 - people.gx) / people.gs), int((at.x + 1.0 - people.gx) / people.gs) + 1):
				for z in range(int((at.y - 1.0 - people.gz) / people.gs), int((at.y + 1.0 - people.gz) / people.gs) + 1):
					if x < 0 or z < 0 or x >= people.gw or z >= people.gh: continue
					var c := z * people.gw + x
					var tight := Vector2(people.gx + (x + 0.5) * people.gs, people.gz + (z + 0.5) * people.gs).distance_squared_to(at) < 0.72
					swept[c] = 2 if tight or swept[c] == 2 else 1
	# nobody waits on the rails
	for d: Dictionary in Game.data.transit:
		if not d.has("line"): continue
		for z0: float in d.line.cross:
			for x in range(maxi(0, int((d.line.x - RAILS - people.gx) / people.gs)), mini(people.gw, int((d.line.x + RAILS - people.gx) / people.gs) + 1)):
				for z in range(maxi(0, int((z0 - 9.0 - people.gz) / people.gs)), mini(people.gh, int((z0 + 9.0 - people.gz) / people.gs) + 1)): swept[z * people.gw + x] = maxi(1, swept[z * people.gw + x])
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
	return c >= 0 and people.ok[c] in [1, 2] and swept[c] == 0 and lanes[c] == 0

func is_swept(at: Vector3) -> bool:
	var c := people.cell(at.x, at.z)
	return c >= 0 and swept[c] > 0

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
	p.go_in = 0.1 + e.worth[best] * 0.35 + p.own * 0.15      # those in front start first
	p.into = 0
	p.alone = false
	p.dodge = 0
	p.slow = 1
	return true

## Nobody waits where turning cars pass, or beside the kerb: a step back from the crossing then. False if they stand well.
func back(p: People.Person, i: int, mv: float) -> bool:
	if not is_swept(p.pos) and not people.off_kerb(p.pos.x, p.pos.z): return false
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
	if best == Vector2.INF: best = _safe(at)
	if best == Vector2.INF: return false
	at = at.move_toward(best, mv)
	p.pos.x = at.x
	p.pos.z = at.y
	p.from = Vector3.INF
	p.moving = true
	return true

## The nearest pavement that no car passes closely.
func _safe(at: Vector2) -> Vector2:
	for strict in [true, false]:
		for r in range(1, 15):
			for k in 12:
				var v := at + Vector2.from_angle(TAU * k / 12) * r * 0.25
				if _free(v) and (not strict or people.clear(at, v)): return v
	return Vector2.INF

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
	if k >= p.path.size() or k >= p.leg + 8:
		_rejoin(p, e)
		return
	var at := Vector2(p.pos.x, p.pos.z)
	var on := Vector2(p.path[k].x, p.path[k].z)
	var x := clampf((at - e.mid).dot(e.along), -0.75, 0.75)
	for part: float in [1.0, 0.5, 0.0]:
		var a := e.mid + e.out * (e.half + 0.1) + e.along * x * part
		var b := e.mid - e.out * (e.half + 0.3) + e.along * x * part
		if not (people.clear(at, a) and people.clear(a, b) and open(b, on)): continue
		var pts := PackedVector4Array([Vector4(a.x, 0.12, a.y, 0), Vector4(b.x, 0.12, b.y, 0)])
		pts.append_array(p.path.slice(k))
		if p.sway < People.STRAIGHT: p.sway = maxi(p.sway - k, 0) + 2
		p.path = pts
		p.leg = 0
		p.porch = 0
		return
	_rejoin(p, e)

## Whoever was pushed aside while they waited goes back to the crossing first: from where they are now, the straight way to
## the next corner may lead over the road beside it, where no driver expects them.
func _rejoin(p: People.Person, e: End) -> void:
	if p.leg >= p.path.size(): return
	var at := Vector2(p.pos.x, p.pos.z)
	var on := Vector2(p.path[p.leg].x, p.path[p.leg].z)
	if open(at, on): return
	for out_: float in [0.1, 0.6]:
		for x: float in [0.0, 0.5, -0.5]:
			var a := e.mid + e.out * (e.half + out_) + e.along * x
			if not people.clear(at, a) or not open(a, on): continue
			p.path = PackedVector4Array([Vector4(a.x, 0.12, a.y, 0)]) + p.path.slice(p.leg)
			if p.sway < People.STRAIGHT: p.sway = maxi(p.sway - p.leg, 0) + 1
			p.leg = 0
			p.porch = 0
			return

## They found no place, waited further back, and go on now.
func go_on(p: People.Person, i: int) -> void:
	var e := ends[i * 2 - 2]
	if (Vector2(p.pos.x, p.pos.z) - e.mid).dot(e.out) < 0: e = ends[i * 2 - 1]
	_rejoin(p, e)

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

## They look ahead, a few metres and about two seconds, at everybody who walks or stands there: who will come too close if both
## go on like this? They pick the smallest step aside that keeps them apart, rather to the right, and count on it that the others
## do what they have decided already: whoever sees it first makes room, and the other one can stay on their line. Where there is
## no room beside them they slow down and let the others pass.
const VIEW := 0.55            # seconds between two looks
const SOON := 2.2             # seconds they think ahead
const ROOM := 0.6            # metres they want to keep to somebody they do not know
const SIDES: Array[float] = [0.0, 0.2, -0.2, 0.4, -0.4, 0.65, -0.65, 0.95, -0.95, 1.25, -1.25]
var from_ := PackedFloat32Array()      # what is taken beside them: from, to, how much it matters
var to_ := PackedFloat32Array()
var much := PackedFloat32Array()
func look_ahead(p: People.Person, fx: float, fz: float, d: float) -> void:
	p.aware_in = VIEW * (0.85 + 0.3 * p.own)
	p.alone = true
	p.crowded = false
	p.slow = 1.0
	from_.clear()
	to_.clear()
	much.clear()
	var px := p.pos.x
	var pz := p.pos.z
	var mx := (px + fx * 2.3) * 0.5 + WIDE * 0.5
	var mz := (pz + fz * 2.3) * 0.5 + WIDE * 0.5
	var row := clampi(int(mz - 1.45), 0, WIDE - 1)
	var end := clampi(int(mz + 1.45), 0, WIDE - 1) + 1
	var pace := p.speed
	var behind := 1.0
	var mate := 9.0               # the one they walk side by side with: how far to the right, and how far ahead
	var mate_a := 0.0
	var against := 0              # how many come towards them: then everybody keeps to their side
	for x in range(clampi(int(mx - 1.45), 0, WIDE - 1), clampi(int(mx + 1.45), 0, WIDE - 1) + 1):
		for z in range(row, end):
			var all = squares[x * WIDE + z]
			if all == null: continue
			for q: People.Person in all:
				if q == p: continue
				if not q.moving: p.crowded = true
				var rx := q.pos.x - px
				var rz := q.pos.z - pz
				var a := rx * fx + rz * fz
				if a < -1.2: continue
				var b := rz * fx - rx * fz          # > 0: to the right
				if b > 3.5 or b < -3.5: continue
				var same := 0.0
				var va := -pace                     # how they move, seen from here
				var vb := 0.0
				if q.moving:
					same = q.fx * fx + q.fz * fz
					va += q.now * same
					vb = q.now * (q.fz * fx - q.fx * fz)
				var v := va * va + vb * vb
				var far := 1.3 + sqrt(v) * VIEW * 1.2
				if a * a + b * b < far * far: p.alone = false
				var t := clampf(-(a * va + b * vb) / v, 0, SOON) if v > 0.06 else 0.0
				var a_ := a + va * t
				var room := ROOM
				if q.band and q.band == p.band:
					room = NEAR
					if same > 0.5 and a < 1.3 and absf(b) < absf(mate):
						mate = b
						mate_a = a
						continue
				if a_ > room or a_ < -room: continue
				var b_ := b + vb * t + q.dodge * same
				if b_ > 2 or b_ < -2: continue
				var reach := sqrt(room * room - a_ * a_)
				from_.append(b_ - reach)
				to_.append(b_ + reach)
				much.append((0.5 if same > 0.5 else 1.6) / (0.4 + t))      # behind somebody they can walk just as well
				if same < -0.5: against += 1
				if b_ < reach and b_ > -reach and a > 0.3:
					if same > 0.5: behind = minf(behind, clampf(q.now * same / pace, 0.4, 1))
					elif same > -0.5 and q.moving and vb < 0 and t < 1.4: behind = minf(behind, 0.6)     # comes from the right: go behind them
	if from_.is_empty() and absf(mate) < NEAR and mate_a < NEAR and mate_a > -NEAR:
		from_.append(mate - NEAR)
		to_.append(mate + NEAR)
		much.append(0.8)
	var free := true
	for i in from_.size():
		if from_[i] < 0 and to_[i] > 0:
			free = false
			break
	if free:                      # as they walk now they pass everybody
		p.dodge = 0
		return
	var best := 0.0
	var least := 1e9
	var ours := p.dodge
	var worst := 0.0
	for o in SIDES:
		var cost := absf(o) * 0.3 + absf(o - ours) * 0.25 + (-o * minf(against * 0.35, 1.2) + 0.12 if o < 0 else 0.0)
		var hits := 0.0
		for i in from_.size():
			if o > from_[i] and o < to_[i]: hits += much[i] * minf(o - from_[i], to_[i] - o) * 2
		cost += hits
		if cost >= least: continue
		if o != 0:
			var edge := _beside(p, fx, fz, o, d)
			if edge == 2: continue
			cost += edge * 0.5
			if cost >= least: continue
		least = cost
		best = o
		worst = hits
	p.dodge = best
	if worst > 0.15: p.slow = behind
	if best * mate > 0 and absf(best) > absf(mate) - NEAR + 0.1 and mate_a < NEAR:
		# where their friend walks: one behind the other for a moment, first back, then over
		if mate_a > -0.1:
			p.slow = 0.5
			if mate_a < 0.45:
				p.dodge = 0
				p.aware_in = 0.25
		return
	if best == 0 or p.on or d < 1.2 or p.leg + 1 >= p.path.size() or p.path[p.leg].w > 0.5 or p.leg <= p.porch: return
	# and they stay in that lane: the next corner of their way moves as well
	var at := p.path[p.leg]
	var n := p.path[p.leg + 1]
	var c := Vector2(at.x - fz * best, at.z + fx * best)
	if absf(n.y - at.y) < 0.02 and _free(c) and people.zeb[people.cell(c.x, c.y)] == 0 and people.zeb[people.cell(at.x, at.z)] == 0 and open(Vector2(px, pz), c) and open(Vector2(px - fz * best, pz + fx * best), c) and open(c, Vector2(n.x, n.z)):
		p.path[p.leg] = Vector4(c.x, at.y, c.y, 0)
		p.from = Vector3.INF
		p.left.clear()

## A straight way over pavement that does not cut through a waiting line? The same as People.clear, with one look at each cell.
func open(a: Vector2, b: Vector2) -> bool:
	if walk.is_empty(): return people.clear(a, b)
	if people.cell(a.x, a.y) < 0 or people.cell(b.x, b.y) < 0: return false
	var n := maxi(1, ceili(a.distance_to(b) / 0.1))
	var x := (a.x - people.gx) / people.gs
	var z := (a.y - people.gz) / people.gs
	var dx := (b.x - a.x) / people.gs / n
	var dz := (b.y - a.y) / people.gs / n
	var w := people.gw
	for i in n + 1:
		if walk[int(z + dz * i) * w + int(x + dx * i)] == 0: return false
	return true

## Can they walk o metres further to the right, now and for the next step or two? 0: yes, 1: only close to the cars, 2: no
func _beside(p: People.Person, fx: float, fz: float, o: float, d: float) -> int:
	var worst := 0
	for far: float in [0.3, minf(d, 1.5)]:
		var c := people.cell(p.pos.x + fx * far - fz * o, p.pos.z + fz * far + fx * o)
		if c < 0 or people.ok[c] == 0 or lanes[c] or not p.on and people.zeb[c]: return 2
		if swept[c] and not p.on:
			if swept[c] == 2: return 2
			worst = 1
	return worst

## Somebody wants to go mv metres towards (fx, fz); mv = 0: just stands there. Moves them aside if need be (then p.from
## is INF), but only where the way on to the next corner stays free, and says how far they get. Whoever is too close is pushed away a little, so that no knot of people can last.
func step(p: People.Person, fx: float, fz: float, mv: float, dt: float, to := Vector2.INF) -> float:
	p.fx = fx
	p.fz = fz
	p.veer = 0
	if p.alone and p.dodge == 0 and p.aware_in > 0 and mv > 0:
		p.jam = 0
		return mv
	var squeeze := p.jam < 0
	if squeeze: p.jam = minf(0, p.jam + dt)
	var stuck := false
	var px := p.pos.x
	var pz := p.pos.z
	var mx := (px + fx * 0.6 + WIDE) * 0.5
	var mz := (pz + fz * 0.6 + WIDE) * 0.5
	var x0 := maxi(int(mx - 0.45), 0)
	var x1 := mini(int(mx + 0.45), WIDE - 1)
	var z0 := maxi(int(mz - 0.45), 0)
	var z1 := mini(int(mz + 0.45), WIDE - 1)
	var sx := 0.0
	var sz := 0.0
	var side := 0.0
	var close_b := 9.0            # how far beside their line the nearest of those is
	var pace := p.slow
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var all = squares[x * WIDE + z]
			if all == null: continue
			for q: People.Person in all:
				if q == p: continue
				var rx := q.pos.x - px
				var rz := q.pos.z - pz
				var r := rx * rx + rz * rz
				if r > 2.0: continue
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
				if squeeze or b > NEAR or b < -NEAR or mv == 0: continue
				var same := q.fx * fx + q.fz * fz if q.moving else 0.0
				if q.band and q.band == p.band and same > 0.5 and b < 0.5 and b > -0.5 and a < 0.8 and a > -0.8:
					# too narrow for two side by side: one behind the other until there is room again
					if q.file <= 0 and (p.file > 0 or p.band.people.find(p) > p.band.people.find(q)):
						p.file = 5.0
						pace = minf(pace, 0.6)
				if a < -0.1: continue
				if a < 0.1:
					if same > 0.5 and p.i > q.i and r < NEAR: pace = minf(pace, 0.45)     # abreast and too close: one of them falls back
					continue
				if same > 0.5:       # behind them, a step away
					if a < BEHIND + 0.3 and (a > absf(b) or p.i > q.i):
						if rx * q.fx + rz * q.fz < 0 and p.i < q.i: continue      # each in front of the other, where two ways meet: one of them goes first
						pace = minf(pace, clampf(q.now * same / p.speed + a - CLOSE - q.now * 0.13, 0.15, 1))
						if pace < 0.3 and a < 0.6: stuck = true
					continue
				# round them: to the right if they come from the front, else where it is shorter
				var s := 1.0 if b <= 0 or same < -0.4 and b < 0.2 else -1.0
				side += s * (1 - absf(b) / NEAR + 0.3)
				if absf(b) < absf(close_b): close_b = b
				if a < 0.45 and absf(b) < 0.3: stuck = true
				pace = minf(pace, 0.85 if a > NEAR else 0.55 if absf(b) > 0.3 or a > 0.45 else 0.2)
	var planned := 0.0
	if p.dodge != 0:             # they have made up their mind already
		side = 0
		var o := clampf(p.dodge, -0.55 * p.speed * dt, 0.55 * p.speed * dt)
		var c := people.cell(px - fz * o, pz + fx * o)
		if c >= 0 and people.ok[c] and (p.on or not people.zeb[c] and swept[c] < 2) and open(Vector2(px - fz * o, pz + fx * o), to):
			sx -= fz * o
			sz += fx * o
			planned = o
			p.dodge -= o
			if absf(p.dodge) < 0.02: p.dodge = 0
			if mv > 0: p.veer = atan2(o, mv) * -0.7
		else: p.dodge = 0
	if sx == 0 and sz == 0 and side == 0:
		if not squeeze: p.jam = 0
		return mv * pace
	side = clampf(side, -1, 1) * p.speed * 0.8 * dt
	if absf(side) > 0.01 and not _may(p, px - fz * side * 2, pz + fx * side * 2, Vector2.INF):      # no room there: to the other side, but not right into somebody they would have passed
		side = -side if absf(close_b) < 0.15 or side * close_b < 0 and absf(close_b) < 0.3 and p.jam > 0.3 else 0.0
	sx -= fz * side
	sz += fx * side
	var most := p.speed * 0.9 * dt
	var l := sqrt(sx * sx + sz * sz)
	if l > most:
		sx *= most / l
		sz *= most / l
	if planned != 0:             # that step is on the pavement; is it still with the push of the others?
		var c := people.cell(px + sx, pz + sz)
		if c < 0 or not p.on and (people.zeb[c] or swept[c] == 2) or not open(Vector2(px + sx, pz + sz), to):
			sx = -fz * planned
			sz = fx * planned
	elif not _may(p, px + sx, pz + sz, to):
		if _may(p, px + sx, pz, to): sz = 0
		elif _may(p, px, pz + sz, to): sx = 0
		else:
			sx = 0
			sz = 0
	if p.on:                     # nobody is pushed back onto a lane they have left: drivers have seen them go
		var e := ends[p.on * 2 - 2]
		var out := e.out if (Vector2(px, pz) - e.mid).dot(e.out) > 0 else -e.out
		var back_ := out.x * sx + out.y * sz
		if back_ < 0 and out.x * fx + out.y * fz > 0:
			sx -= out.x * back_
			sz -= out.y * back_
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

## Does a crowd stand in the way, at a bus stop, a kerb, a cart? Then they go round all of it, in one bend that begins in
## time and never leaves the pavement. True if they have a new way.
func go_round(p: People.Person) -> bool:
	# the way ahead, a point every half metre, up to the next crossing: whoever waits there gets out of the way in time
	var line := PackedVector2Array([Vector2(p.pos.x, p.pos.z)])
	var legs := PackedInt32Array([p.leg])
	var at := line[0]
	var low := at
	var high := at
	var leg := p.leg
	var mine := 0
	while line.size() * 0.5 <= FAR and leg < p.path.size():
		var to := Vector2(p.path[leg].x, p.path[leg].z)
		var d := at.distance_to(to)
		if d < 0.5:
			if p.path[leg].w > 0.5: break
			leg += 1
			if d > 0.01 and leg < p.path.size():      # on round the corner, so that the points stay half a metre apart
				var n := Vector2(p.path[leg].x, p.path[leg].z)
				at = to.move_toward(n, 0.5 - d)
			else: continue
		else: at = at.move_toward(to, 0.5)
		var c := people.cell(at.x, at.y)
		if c < 0: break
		if people.zeb[c]:
			mine = people.zeb[c]
			break
		line.append(at)
		legs.append(leg)
		low = low.min(at)
		high = high.max(at)
	var n := line.size()
	if n < 5: return false
	# who stands near it: how far along, how far to the right
	var those := PackedVector2Array()
	var first := 1e9
	for x in range(clampi(int((low.x - 1) * 0.5 + WIDE / 2.0), 0, WIDE - 1), clampi(int((high.x + 1) * 0.5 + WIDE / 2.0), 0, WIDE - 1) + 1):
		for z in range(clampi(int((low.y - 1) * 0.5 + WIDE / 2.0), 0, WIDE - 1), clampi(int((high.y + 1) * 0.5 + WIDE / 2.0), 0, WIDE - 1) + 1):
			var all = squares[x * WIDE + z]
			if all == null: continue
			for q: People.Person in all:
				if q.moving or q == p or q.end and q.end.i == mine: continue
				var o := Vector2(q.pos.x, q.pos.z)
				var k := 0
				var r := 1e9
				for i in n:
					var e := line[i].distance_squared_to(o)
					if e < r: r = e; k = i
				if r > 9: continue
				var f := (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)]).normalized()
				var v := o - line[k]
				var s := Vector2(k * 0.5 + v.dot(f), f.cross(v))
				if s.x < 0.3: continue
				those.append(s)
				if absf(s.y) < NEAR - 0.04: first = minf(first, s.x)
	if first > 1e8: return false
	# all who stand close to one another are one crowd
	var a := first
	var b := first
	var more := true
	while more:
		more = false
		for s in those:
			if absf(s.y) < 1.6 and s.x > a - 1.5 and s.x < b + 1.5 and (s.x < a or s.x > b):
				a = minf(a, s.x)
				b = maxf(b, s.x)
				more = true
	var i0 := maxi(1, floori((a - 0.7) * 2))
	var i1 := ceili((b + 0.6) * 2)
	if i1 > n - 2:
		if first > 2 or n * 0.5 < FAR: return false       # they see its end later, or want to go there
		i1 = n - 2
	if i1 < i0: return false
	# how far to the left and right is there pavement all along? 1: only where cars pass closely, 2: none
	var bad := PackedByteArray()
	bad.resize(WAYS * 2 + 1)
	for i in range(i0, i1 + 1):
		var r := (line[i + 1] - line[i - 1]).normalized().orthogonal() * -STEP
		for side: int in [1, -1]:
			for k in range(0 if side > 0 else 1, WAYS + 1):
				var n_ := WAYS + k * side
				if bad[n_] == 2: break
				var c := people.cell(line[i].x + r.x * k * side, line[i].y + r.y * k * side)
				if c < 0 or people.ok[c] == 0 or people.zeb[c] or lanes[c]:
					for m in range(k, WAYS + 1): bad[WAYS + m * side] = 2
					break
				if swept[c]: bad[n_] = swept[c]
	for how in 4:
		var room := NEAR + 0.08 if how % 2 == 0 else NEAR - 0.1
		for k in range(1, WAYS + 1):
			for side: int in [1, -1]:
				if bad[WAYS + k * side] > (1 if how > 1 else 0): continue
				var o := side * k * STEP
				var ok := true
				for s in those:
					if s.x > i0 * 0.5 - 0.5 and s.x < i1 * 0.5 + 0.5 and absf(s.y - o) < room:
						ok = false
						break
				if not ok: continue
				var bend := PackedVector4Array()
				for i in range(i0, i1 + 1):
					var v := line[i] + (line[i + 1] - line[i - 1]).normalized().orthogonal() * -o
					if i > i0 and v.distance_squared_to(Vector2(bend[-1].x, bend[-1].z)) < 0.04: continue
					bend.append(Vector4(v.x, 0.12, v.y, 0))
				if not open(line[0], Vector2(bend[0].x, bend[0].z)) or not open(Vector2(bend[-1].x, bend[-1].z), line[i1 + 1]): continue
				var on := legs[i1 + 1]
				bend.append(Vector4(line[i1 + 1].x, 0.12, line[i1 + 1].y, 0))
				var many := bend.size()
				bend.append_array(p.path.slice(on))
				if p.sway < People.STRAIGHT: p.sway = maxi(p.sway - on, 1) + many
				p.path = bend
				p.leg = 0
				p.porch = 0
				p.from = Vector3.INF
				rounds += 1
				return true
	p.look_in = 1.0
	no_way += 1
	return false

var rounds := 0              # how many went round a crowd, and how many found no way (for scripts/dev/simulation.gd)
var no_way := 0

## May they step aside to there? Not onto the road.
func _may(p: People.Person, x: float, z: float, to: Vector2) -> bool:
	var c := people.cell(x, z)
	if c < 0 or people.ok[c] == 0 or not p.on and (people.zeb[c] or swept[c] == 2 or swept[c] and not is_swept(p.pos)): return false
	return walk[c] == 1 if to == Vector2.INF else open(Vector2(x, z), to)

## Near enough to a corner of the way to go for the next one? If all had to touch the same point, they would get in each other's way.
func passes(p: People.Person, d: float) -> bool:
	if d > 0.9 or p.leg + 1 >= p.path.size() or p.path[p.leg].w > 0.5: return false
	var n := p.path[p.leg + 1]
	return absf(n.y - p.pos.y) < 0.02 and open(Vector2(p.pos.x, p.pos.z), Vector2(n.x, n.z))
