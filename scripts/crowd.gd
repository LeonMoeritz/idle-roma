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
var homeless: Dictionary[int, int] = {} # crossing -> how often nobody found a place there (counted for scripts/dev/simulation.gd)
var always := false           # also those nobody sees, for scripts/dev/simulation.gd
var close := PackedByteArray()        # cells within three metres of a crossing
var near_zone := PackedByteArray()    # bit 1: close, bit 2: within near_gap + gs of a crossing
var near_gap := 0.0
var swept := PackedByteArray()        # pavement that the cars pass so closely that nobody should stand there; 2: a car would touch them
var lanes := PackedByteArray()        # where the waiting lines of the sights are: nobody steps aside into them
var walk := PackedByteArray()         # pavement without those
var ends: Array[End] = []     # two for each crossing
const WIDE := 80              # 4m cells covering [-160, 160)
const ROOM_SQ := ROOM * ROOM
const NEAR_SQ := NEAR * NEAR
const VIEW_FAR := VIEW * 1.2
var head := PackedInt32Array()        # intrusive spatial grid cell heads (-1 = empty)
var next_p := PackedInt32Array()      # intrusive next slot index per person.i
var prev_p := PackedInt32Array()      # intrusive prev slot index per person.i
var by_id: Array[People.Person] = []  # person.i -> Person (only needed for bandmates / crossing End)
var px_a := PackedFloat32Array()      # SoA hot neighbor fields synced in note() / step() / look_ahead()
var pz_a := PackedFloat32Array()
var fx_a := PackedFloat32Array()
var fz_a := PackedFloat32Array()
var now_a := PackedFloat32Array()
var dodge_a := PackedFloat32Array()
var flags_a := PackedByteArray()      # bit 1: moving, bit 2: end != null or state == "wait", bit 4: band != null
var _ok := PackedByteArray()
var _zeb := PackedByteArray()
var _gw := 0
var _gh := 0
var _gx := 0.0
var _gz := 0.0
var _inv_gs := 4.0
var _gr_line := PackedVector2Array()
var _gr_legs := PackedInt32Array()
var _gr_those := PackedVector2Array()
var _gr_bad := PackedByteArray()
var _gr_bend := PackedVector4Array()

func _init(p: People) -> void:
	people = p
	_ok = p.ok
	_zeb = p.zeb
	_gw = p.gw
	_gh = p.gh
	_gx = p.gx
	_gz = p.gz
	_inv_gs = 1.0 / p.gs
	head.resize(WIDE * WIDE)
	head.fill(-1)
	_gr_bad.resize(WAYS * 2 + 1)
	close.resize(_ok.size())
	near_zone.resize(_ok.size())
	for q: Dictionary in Game.data.crossings:
		var r: float = q.half + 3.2
		for x in range(int((q.x - r - _gx) * _inv_gs), int((q.x + r - _gx) * _inv_gs) + 1):
			for z in range(int((q.z - r - _gz) * _inv_gs), int((q.z + r - _gz) * _inv_gs) + 1):
				if x >= 0 and z >= 0 and x < _gw and z < _gh:
					var c := z * _gw + x
					close[c] = 1
					near_zone[c] = 1

func _ensure_slot(id: int) -> void:
	var old := next_p.size()
	if id < old: return
	var want := maxi(id + 1, maxi(people.mm.instance_count, old * 2))
	next_p.resize(want)
	prev_p.resize(want)
	by_id.resize(want)
	px_a.resize(want)
	pz_a.resize(want)
	fx_a.resize(want)
	fz_a.resize(want)
	now_a.resize(want)
	dodge_a.resize(want)
	flags_a.resize(want)
	for k in range(old, want):
		next_p[k] = -1
		prev_p[k] = -1

static func _by_worth(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0])

## As soon as the ways of the cars are known: where people wait.
func plan(ways: Array) -> void:
	swept.resize(_ok.size())
	lanes.resize(_ok.size())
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
	walk.resize(_ok.size())
	for c in walk.size(): walk[c] = 1 if _ok[c] > 0 and lanes[c] == 0 else 0
	near_gap = maxf(people.kerb_gap, 1.0)
	var pad := ceili(near_gap * _inv_gs) + 1
	for runs: Array in Game.data.stripes:
		for ri in range(0, runs.size(), 2):
			var start := int(runs[ri])
			var cnt := int(runs[ri + 1])
			for rk in cnt:
				var idx := start + rk
				if _zeb[idx] == 0: continue
				var cx := idx % _gw
				var cz := idx / _gw
				var x0 := maxi(0, cx - pad)
				var x1 := mini(_gw - 1, cx + pad)
				var z0 := maxi(0, cz - pad)
				var z1 := mini(_gh - 1, cz + pad)
				for zz in range(z0, z1 + 1):
					var row := zz * _gw
					for xx in range(x0, x1 + 1):
						near_zone[row + xx] |= 2
	for w: Traffic.Way in ways:
		var d := 0.0
		while d < w.length:
			var at := people.traffic.at(w, d)
			d += 0.25
			for x in range(int((at.x - 1.0 - _gx) * _inv_gs), int((at.x + 1.0 - _gx) * _inv_gs) + 1):
				for z in range(int((at.y - 1.0 - _gz) * _inv_gs), int((at.y + 1.0 - _gz) * _inv_gs) + 1):
					if x < 0 or z < 0 or x >= _gw or z >= _gh: continue
					var c := z * _gw + x
					var tight := Vector2(_gx + (x + 0.5) * people.gs, _gz + (z + 0.5) * people.gs).distance_squared_to(at) < 0.72
					swept[c] = 2 if tight or swept[c] == 2 else 1
	# nobody waits on the rails
	for d: Dictionary in Game.data.transit:
		if not d.has("line"): continue
		for z0: float in d.line.cross:
			for x in range(maxi(0, int((d.line.x - RAILS - _gx) * _inv_gs)), mini(_gw, int((d.line.x + RAILS - _gx) * _inv_gs) + 1)):
				for z in range(maxi(0, int((z0 - 9.0 - _gz) * _inv_gs)), mini(_gh, int((z0 + 9.0 - _gz) * _inv_gs) + 1)): swept[z * _gw + x] = maxi(1, swept[z * _gw + x])
	for i in Game.data.crossings.size():
		var q: Dictionary = Game.data.crossings[i]
		for si in 2:
			var side := 1.0 if si == 0 else -1.0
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
	var found: Array[Array] = []
	for row in 5:
		for k in range(-10, 11):       # far from the crossing only when it is crowded
			var x := k * 0.74 + (0.37 if row % 2 else 0.0)
			var y := e.half + 0.3 + row * 0.7
			var at := e.mid + e.out * y + e.along * x
			if not _free(at) or not people.clear(at, e.mid + e.out * (e.half + 0.2) + e.along * clampf(x, -0.7, 0.7)): continue
			if row and not (_free(at + e.out * 0.45) and _free(at + e.out * 0.8)): continue
			found.append([row * 0.8 + absf(x) * 0.75, at])
	found.sort_custom(_by_worth)
	for q: Array in found:
		e.worth.append(q[0])
		e.places.append(q[1])
	e.who.resize(found.size())

func _free(at: Vector2) -> bool:
	var i := floori((at.x - _gx) * _inv_gs)
	var j := floori((at.y - _gz) * _inv_gs)
	if i < 0 or j < 0 or i >= _gw or j >= _gh: return false
	var c := j * _gw + i
	return (_ok[c] == 1 or _ok[c] == 2) and swept[c] == 0 and lanes[c] == 0

func is_swept(at: Vector3) -> bool:
	var i := floori((at.x - _gx) * _inv_gs)
	var j := floori((at.z - _gz) * _inv_gs)
	return i >= 0 and j >= 0 and i < _gw and j < _gh and swept[j * _gw + i] > 0

# ---- waiting ----
func by_crossing(p: People.Person) -> bool:
	var i := floori((p.pos.x - _gx) * _inv_gs)
	var j := floori((p.pos.z - _gz) * _inv_gs)
	return i >= 0 and j >= 0 and i < _gw and j < _gh and close[j * _gw + i] == 1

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
	if p.square >= 0:
		dodge_a[p.i] = 0.0
		flags_a[p.i] |= 2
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
	if p.square >= 0:
		px_a[p.i] = at.x
		pz_a[p.i] = at.y
		flags_a[p.i] |= 1
	p.from = Vector3.INF
	p.moving = true
	return true

## The nearest pavement that no car passes closely.
func _safe(at: Vector2) -> Vector2:
	for si in 2:
		var strict := si == 0
		for r in range(1, 15):
			for k in 12:
				var v := at + Vector2.from_angle(TAU * k / 12) * r * 0.25
				if _free(v) and (not strict or people.clear(at, v)): return v
	return Vector2.INF

func leave(p: People.Person) -> void:
	if not p.end: return
	p.end.who[p.nr] = null
	p.end = null
	if p.square >= 0:
		if p.state == "wait": flags_a[p.i] |= 2
		else: flags_a[p.i] &= ~2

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
	var target := e.places[p.nr]
	var tx := target.x - p.pos.x
	var tz := target.y - p.pos.z
	var d := sqrt(tx * tx + tz * tz)
	if d < 0.05:
		p.moving = false
		p.want = atan2(-e.out.x, -e.out.y) + (p.own - 0.5) * 0.7
		return true
	var inv_d := 1.0 / d
	var fx := tx * inv_d
	var fz := tz * inv_d
	var mv := minf(d, step(p, fx, fz, p.speed * dt, dt, target))
	p.pos.x += fx * mv
	p.pos.z += fz * mv
	p.want = atan2(fx, fz)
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
	for pi in 3:
		var part := 1.0 if pi == 0 else (0.5 if pi == 1 else 0.0)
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
	for oi in 2:
		var out_ := 0.1 if oi == 0 else 0.6
		for xi in 3:
			var x := 0.0 if xi == 0 else (0.5 if xi == 1 else -0.5)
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
	return clampi(int(x * 0.25 + 40.0), 0, WIDE - 1) * WIDE + clampi(int(z * 0.25 + 40.0), 0, WIDE - 1)

func _unlink(id: int, sq: int) -> void:
	var pr := prev_p[id]
	var nx := next_p[id]
	if pr >= 0: next_p[pr] = nx
	else: head[sq] = nx
	if nx >= 0: prev_p[nx] = pr
	prev_p[id] = -1
	next_p[id] = -1

func note(p: People.Person) -> void:
	var pos := p.pos
	var st := p.state
	var key := -1 if not p.minds or p.hidden or pos.y > 0.3 or st == "gone" or st == "ride" else clampi(int(pos.x * 0.25 + 40.0), 0, WIDE - 1) * WIDE + clampi(int(pos.z * 0.25 + 40.0), 0, WIDE - 1)
	var id := p.i
	if id >= next_p.size(): _ensure_slot(id)
	var old_sq := p.square
	if key != old_sq:
		if old_sq >= 0: _unlink(id, old_sq)
		p.square = key
		if key < 0:
			by_id[id] = null
			return
		by_id[id] = p
		var h := head[key]
		prev_p[id] = -1
		next_p[id] = h
		if h >= 0: prev_p[h] = id
		head[key] = id
	elif key < 0:
		return
	px_a[id] = pos.x
	pz_a[id] = pos.z
	fx_a[id] = p.fx
	fz_a[id] = p.fz
	now_a[id] = p.now
	dodge_a[id] = p.dodge
	var fl := 0
	if p.moving: fl |= 1
	if p.end != null or st == "wait": fl |= 2
	if p.band != null: fl |= 4
	flags_a[id] = fl

func forget(p: People.Person) -> void:
	leave(p)
	var old_sq := p.square
	if old_sq >= 0:
		var id := p.i
		_unlink(id, old_sq)
		by_id[id] = null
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
	var alone := true
	p.crowded = false
	p.slow = 1.0
	from_.clear()
	to_.clear()
	much.clear()
	var px := p.pos.x
	var pz := p.pos.z
	var mx := (px + fx * 2.3) * 0.25 + 40.0
	var mz := (pz + fz * 2.3) * 0.25 + 40.0
	var x0 := clampi(int(mx - 0.725), 0, WIDE - 1)
	var x1 := clampi(int(mx + 0.725), 0, WIDE - 1) + 1
	var row := clampi(int(mz - 0.725), 0, WIDE - 1)
	var end := clampi(int(mz + 0.725), 0, WIDE - 1) + 1
	var pace := p.speed
	var p_i := p.i
	var p_band := p.band
	var behind := 1.0
	var mate := 9.0               # the one they walk side by side with: how far to the right, and how far ahead
	var mate_a := 0.0
	var against := 0              # how many come towards them: then everybody keeps to their side
	for x in range(x0, x1):
		var col := x * WIDE
		for z in range(row, end):
			var qi := head[col + z]
			while qi >= 0:
				var q_idx := qi
				qi = next_p[qi]
				if q_idx == p_i: continue
				var qf := flags_a[q_idx]
				var q_mov := (qf & 1) != 0
				if not q_mov: p.crowded = true
				var rx := px_a[q_idx] - px
				var rz := pz_a[q_idx] - pz
				var a := rx * fx + rz * fz
				if a < -1.2: continue
				var b := rz * fx - rx * fz          # > 0: to the right
				if b > 3.5 or b < -3.5: continue
				var same := 0.0
				var va := -pace                     # how they move, seen from here
				var vb := 0.0
				var qnow := 0.0
				if q_mov:
					qnow = now_a[q_idx]
					var qfx := fx_a[q_idx]
					var qfz := fz_a[q_idx]
					same = qfx * fx + qfz * fz
					va += qnow * same
					vb = qnow * (qfz * fx - qfx * fz)
				var v := va * va + vb * vb
				if alone:
					var far := 1.3 + sqrt(v) * VIEW_FAR
					if a * a + b * b < far * far: alone = false
				var t := clampf(-(a * va + b * vb) / v, 0.0, SOON) if v > 0.06 else 0.0
				var a_ := a + va * t
				var room := ROOM
				var room_sq := ROOM_SQ
				if p_band != null and (qf & 4) != 0 and by_id[q_idx].band == p_band:
					room = NEAR
					room_sq = NEAR_SQ
					if same > 0.5 and a < 1.3 and absf(b) < absf(mate):
						mate = b
						mate_a = a
						continue
				if a_ > room or a_ < -room: continue
				var b_ := b + vb * t + dodge_a[q_idx] * same
				if b_ > 2.0 or b_ < -2.0: continue
				var reach := sqrt(room_sq - a_ * a_)
				from_.append(b_ - reach)
				to_.append(b_ + reach)
				much.append((0.5 if same > 0.5 else 1.6) / (0.4 + t))      # behind somebody they can walk just as well
				if same < -0.5: against += 1
				if b_ < reach and b_ > -reach and a > 0.3:
					if same > 0.5: behind = minf(behind, clampf(qnow * same / pace, 0.4, 1.0))
					elif same > -0.5 and q_mov and vb < 0.0 and t < 1.4: behind = minf(behind, 0.6)     # comes from the right: go behind them
	p.alone = alone
	if from_.is_empty() and absf(mate) < NEAR and mate_a < NEAR and mate_a > -NEAR:
		from_.append(mate - NEAR)
		to_.append(mate + NEAR)
		much.append(0.8)
	var n_from := from_.size()
	var free := true
	for i in n_from:
		if from_[i] < 0.0 and to_[i] > 0.0:
			free = false
			break
	if free:                      # as they walk now they pass everybody
		p.dodge = 0.0
		if p.square >= 0: dodge_a[p_i] = 0.0
		return
	var best := 0.0
	var least := 1e9
	var ours := p.dodge
	var worst := 0.0
	var against_w := minf(against * 0.35, 1.2)
	var p_on := p.on != 0
	var gw := _gw
	var gh := _gh
	var gx := _gx
	var gz := _gz
	var inv_gs := _inv_gs
	var d2 := minf(d, 1.5)
	for o: float in SIDES:
		var cost := absf(o) * 0.3 + absf(o - ours) * 0.25 + (-o * against_w + 0.12 if o < 0.0 else 0.0)
		if cost >= least: continue
		var hits := 0.0
		for i in n_from:
			var fi := from_[i]
			var ti := to_[i]
			if o > fi and o < ti:
				hits += much[i] * minf(o - fi, ti - o) * 2.0
				if cost + hits >= least: break
		cost += hits
		if cost >= least: continue
		if o != 0.0:
			var edge := 0
			var bx0 := floori((px + fx * 0.3 - fz * o - gx) * inv_gs)
			var bz0 := floori((pz + fz * 0.3 + fx * o - gz) * inv_gs)
			if bx0 < 0 or bz0 < 0 or bx0 >= gw or bz0 >= gh:
				edge = 2
			else:
				var c0 := bz0 * gw + bx0
				if _ok[c0] == 0 or lanes[c0] != 0 or (not p_on and _zeb[c0] != 0):
					edge = 2
				elif swept[c0] != 0 and not p_on:
					if swept[c0] == 2: edge = 2
					else: edge = 1
			if edge < 2:
				var bx1 := floori((px + fx * d2 - fz * o - gx) * inv_gs)
				var bz1 := floori((pz + fz * d2 + fx * o - gz) * inv_gs)
				if bx1 < 0 or bz1 < 0 or bx1 >= gw or bz1 >= gh:
					edge = 2
				else:
					var c1 := bz1 * gw + bx1
					if _ok[c1] == 0 or lanes[c1] != 0 or (not p_on and _zeb[c1] != 0):
						edge = 2
					elif swept[c1] != 0 and not p_on:
						if swept[c1] == 2: edge = 2
						elif edge < 1: edge = 1
			if edge == 2: continue
			cost += edge * 0.5
			if cost >= least: continue
		least = cost
		best = o
		worst = hits
	p.dodge = best
	if worst > 0.15: p.slow = behind
	if best * mate > 0.0 and absf(best) > absf(mate) - NEAR + 0.1 and mate_a < NEAR:
		# where their friend walks: one behind the other for a moment, first back, then over
		if mate_a > -0.1:
			p.slow = 0.5
			if mate_a < 0.45:
				p.dodge = 0.0
				p.aware_in = 0.25
		if p.square >= 0: dodge_a[p_i] = p.dodge
		return
	if p.square >= 0: dodge_a[p_i] = best
	if best == 0.0 or p_on or d < 1.2 or p.leg + 1 >= p.path.size() or p.path[p.leg].w > 0.5 or p.leg <= p.porch: return
	# and they stay in that lane: the next corner of their way moves as well
	var at := p.path[p.leg]
	var n := p.path[p.leg + 1]
	if absf(n.y - at.y) >= 0.02: return
	var cx := at.x - fz * best
	var cz := at.z + fx * best
	var ci := floori((cx - gx) * inv_gs)
	var cj := floori((cz - gz) * inv_gs)
	if ci < 0 or cj < 0 or ci >= gw or cj >= gh: return
	var cc := cj * gw + ci
	if (_ok[cc] != 1 and _ok[cc] != 2) or swept[cc] != 0 or lanes[cc] != 0 or _zeb[cc] != 0: return
	var ai := floori((at.x - gx) * inv_gs)
	var aj := floori((at.z - gz) * inv_gs)
	if ai < 0 or aj < 0 or ai >= gw or aj >= gh or _zeb[aj * gw + ai] != 0: return
	var c := Vector2(cx, cz)
	if open(Vector2(px, pz), c) and open(Vector2(px - fz * best, pz + fx * best), c) and open(c, Vector2(n.x, n.z)):
		p.path[p.leg] = Vector4(cx, at.y, cz, 0)
		p.from = Vector3.INF
		p.left.clear()

## A straight way over pavement that does not cut through a waiting line? Exact 2D grid DDA traversal (visits every crossed cell once).
func open(a: Vector2, b: Vector2) -> bool:
	if walk.is_empty(): return people.clear(a, b)
	var gw := _gw
	var gh := _gh
	var ax := (a.x - _gx) * _inv_gs
	var az := (a.y - _gz) * _inv_gs
	var bx := (b.x - _gx) * _inv_gs
	var bz := (b.y - _gz) * _inv_gs
	if ax < 0.0 or az < 0.0 or ax >= gw or az >= gh or bx < 0.0 or bz < 0.0 or bx >= gw or bz >= gh: return false
	var ix := int(ax)
	var iz := int(az)
	if walk[iz * gw + ix] == 0: return false
	var ex := int(bx)
	var ez := int(bz)
	if walk[ez * gw + ex] == 0: return false
	if ix == ex and iz == ez: return true
	var rdx := bx - ax
	var rdz := bz - az
	var step_x := 1 if rdx > 0.0 else (-1 if rdx < 0.0 else 0)
	var step_z := 1 if rdz > 0.0 else (-1 if rdz < 0.0 else 0)
	var t_dx := absf(1.0 / rdx) if rdx != 0.0 else 1e30
	var t_dz := absf(1.0 / rdz) if rdz != 0.0 else 1e30
	var tx := ((ix + 1) - ax) * t_dx if rdx > 0.0 else ((ax - ix) * t_dx if rdx < 0.0 else 1e30)
	var tz := ((iz + 1) - az) * t_dz if rdz > 0.0 else ((az - iz) * t_dz if rdz < 0.0 else 1e30)
	var steps_left := absi(ex - ix) + absi(ez - iz)
	for _k in steps_left:
		if ix != ex and (iz == ez or tx < tz):
			ix += step_x
			tx += t_dx
		else:
			iz += step_z
			tz += t_dz
		if walk[iz * gw + ix] == 0: return false
	return true

## Can they walk o metres further to the right, now and for the next step or two? 0: yes, 1: only close to the cars, 2: no
func _beside(p: People.Person, fx: float, fz: float, o: float, d: float) -> int:
	var worst := 0
	var d2 := minf(d, 1.5)
	var p_on := p.on != 0
	for k in 2:
		var far := 0.3 if k == 0 else d2
		var i := floori((p.pos.x + fx * far - fz * o - _gx) * _inv_gs)
		var j := floori((p.pos.z + fz * far + fx * o - _gz) * _inv_gs)
		if i < 0 or j < 0 or i >= _gw or j >= _gh: return 2
		var c := j * _gw + i
		if _ok[c] == 0 or lanes[c] != 0 or (not p_on and _zeb[c] != 0): return 2
		if swept[c] != 0 and not p_on:
			if swept[c] == 2: return 2
			worst = 1
	return worst

## Somebody wants to go mv metres towards (fx, fz); mv = 0: just stands there. Moves them aside if need be (then p.from
## is INF), but only where the way on to the next corner stays free, and says how far they get. Whoever is too close is pushed away a little, so that no knot of people can last.
func step(p: People.Person, fx: float, fz: float, mv: float, dt: float, to := Vector2.INF) -> float:
	p.fx = fx
	p.fz = fz
	p.veer = 0.0
	var p_i := p.i
	var in_grid := p.square >= 0
	if in_grid:
		fx_a[p_i] = fx
		fz_a[p_i] = fz
	if p.alone and p.dodge == 0.0 and p.aware_in > 0.0 and mv > 0.0:
		p.jam = 0.0
		return mv
	var squeeze := p.jam < 0.0
	if squeeze: p.jam = minf(0.0, p.jam + dt)
	var stuck := false
	var px := p.pos.x
	var pz := p.pos.z
	var mx := (px + fx * 0.6) * 0.25 + 40.0
	var mz := (pz + fz * 0.6) * 0.25 + 40.0
	var x0 := maxi(int(mx - 0.225), 0)
	var x1 := mini(int(mx + 0.225), WIDE - 1) + 1
	var z0 := maxi(int(mz - 0.225), 0)
	var z1 := mini(int(mz + 0.225), WIDE - 1) + 1
	var sx := 0.0
	var sz := 0.0
	var side := 0.0
	var close_b := 9.0            # how far beside their line the nearest of those is
	var pace := p.slow
	var p_band := p.band
	var p_speed := p.speed
	var check_ahead := not squeeze and mv != 0.0
	for x in range(x0, x1):
		var col := x * WIDE
		for z in range(z0, z1):
			var qi := head[col + z]
			while qi >= 0:
				var q_idx := qi
				qi = next_p[qi]
				if q_idx == p_i: continue
				var rx := px_a[q_idx] - px
				var rz := pz_a[q_idx] - pz
				var r := rx * rx + rz * rz
				if r > 2.0: continue
				var a := rx * fx + rz * fz
				var b := rz * fx - rx * fz          # > 0: to the right
				var qf := flags_a[q_idx]
				if r < NEAR_SQ:
					r = sqrt(r)
					var push := (NEAR - r) * (1.0 if (qf & 2) != 0 else 0.5)
					if r > 0.02:
						var inv_r := push / r
						sx -= rx * inv_r
						sz -= rz * inv_r
					else:
						var way := 1.0 if p_i < q_idx else -1.0
						sx -= fz * way * push
						sz += fx * way * push
				if not check_ahead or b > NEAR or b < -NEAR: continue
				var q_mov := (qf & 1) != 0
				var qfx := 0.0
				var qfz := 0.0
				var same := 0.0
				if q_mov:
					qfx = fx_a[q_idx]
					qfz = fz_a[q_idx]
					same = qfx * fx + qfz * fz
				if p_band != null and (qf & 4) != 0 and same > 0.5 and b < 0.5 and b > -0.5 and a < 0.8 and a > -0.8:
					var q := by_id[q_idx]
					if q.band == p_band and q.file <= 0.0 and (p.file > 0.0 or p_band.people.find(p) > p_band.people.find(q)):
						p.file = 5.0
						pace = minf(pace, 0.6)
				if a < -0.1: continue
				if a < 0.1:
					if same > 0.5 and p_i > q_idx and r < NEAR: pace = minf(pace, 0.45)     # abreast and too close: one of them falls back
					continue
				if same > 0.5:       # behind them, a step away
					if a < BEHIND + 0.3 and (a > absf(b) or p_i > q_idx):
						if rx * qfx + rz * qfz < 0.0 and p_i < q_idx: continue      # each in front of the other, where two ways meet: one of them goes first
						var qnow := now_a[q_idx]
						pace = minf(pace, clampf(qnow * same / p_speed + a - CLOSE - qnow * 0.13, 0.15, 1.0))
						if pace < 0.3 and a < 0.6: stuck = true
					continue
				# round them: to the right if they come from the front, else where it is shorter
				var s := 1.0 if b <= 0.0 or (same < -0.4 and b < 0.2) else -1.0
				side += s * (1.0 - absf(b) / NEAR + 0.3)
				if absf(b) < absf(close_b): close_b = b
				if a < 0.45 and absf(b) < 0.3: stuck = true
				pace = minf(pace, 0.85 if a > NEAR else (0.55 if absf(b) > 0.3 or a > 0.45 else 0.2))
	var planned := 0.0
	var p_on := p.on != 0
	var gw := _gw
	var gh := _gh
	var gx := _gx
	var gz := _gz
	var inv_gs := _inv_gs
	if p.dodge != 0.0:             # they have made up their mind already
		side = 0.0
		var lim := 0.55 * p_speed * dt
		var o := clampf(p.dodge, -lim, lim)
		var ox := px - fz * o
		var oz := pz + fx * o
		var oi := floori((ox - gx) * inv_gs)
		var oj := floori((oz - gz) * inv_gs)
		if oi >= 0 and oj >= 0 and oi < gw and oj < gh:
			var oc := oj * gw + oi
			if _ok[oc] != 0 and (p_on or (_zeb[oc] == 0 and swept[oc] < 2)) and open(Vector2(ox, oz), to):
				sx -= fz * o
				sz += fx * o
				planned = o
				p.dodge -= o
				if absf(p.dodge) < 0.02: p.dodge = 0.0
				if mv > 0.0: p.veer = atan2(o, mv) * -0.7
			else: p.dodge = 0.0
		else: p.dodge = 0.0
		if in_grid: dodge_a[p_i] = p.dodge
	if sx == 0.0 and sz == 0.0 and side == 0.0:
		if not squeeze: p.jam = 0.0
		return mv * pace
	side = clampf(side, -1.0, 1.0) * p_speed * 0.8 * dt
	if absf(side) > 0.01 and not _may(p, px - fz * side * 2.0, pz + fx * side * 2.0, Vector2.INF):      # no room there: to the other side, but not right into somebody they would have passed
		side = -side if absf(close_b) < 0.15 or (side * close_b < 0.0 and absf(close_b) < 0.3 and p.jam > 0.3) else 0.0
	sx -= fz * side
	sz += fx * side
	var most := p_speed * 0.9 * dt
	var l_sq := sx * sx + sz * sz
	if l_sq > most * most:
		var scale := most / sqrt(l_sq)
		sx *= scale
		sz *= scale
	if planned != 0.0:             # that step is on the pavement; is it still with the push of the others?
		var ni := floori((px + sx - gx) * inv_gs)
		var nj := floori((pz + sz - gz) * inv_gs)
		var nc := -1 if ni < 0 or nj < 0 or ni >= gw or nj >= gh else nj * gw + ni
		if nc < 0 or (not p_on and (_zeb[nc] != 0 or swept[nc] == 2)) or not open(Vector2(px + sx, pz + sz), to):
			sx = -fz * planned
			sz = fx * planned
	elif not _may(p, px + sx, pz + sz, to):
		if _may(p, px + sx, pz, to): sz = 0.0
		elif _may(p, px, pz + sz, to): sx = 0.0
		else:
			sx = 0.0
			sz = 0.0
	if p_on:                     # nobody is pushed back onto a lane they have left: drivers have seen them go
		var e := ends[p.on * 2 - 2]
		var out := e.out if (Vector2(px, pz) - e.mid).dot(e.out) > 0.0 else -e.out
		var back_ := out.x * sx + out.y * sz
		if back_ < 0.0 and out.x * fx + out.y * fz > 0.0:
			sx -= out.x * back_
			sz -= out.y * back_
	if absf(sx) + absf(sz) > 0.004:
		var nx := px + sx
		var nz := pz + sz
		p.pos.x = nx
		p.pos.z = nz
		if in_grid:
			px_a[p_i] = nx
			pz_a[p_i] = nz
		p.from = Vector3.INF
	if squeeze: return mv
	if not stuck: p.jam = maxf(0.0, p.jam - dt * 0.5)
	else:
		p.jam += dt
		if p.jam > PATIENCE: p.jam = -SQUEEZE
	return mv * pace

## Does a crowd stand in the way, at a bus stop, a kerb, a cart? Then they go round all of it, in one bend that begins in
## time and never leaves the pavement. True if they have a new way.
func go_round(p: People.Person) -> bool:
	# the way ahead, a point every half metre, up to the next crossing: whoever waits there gets out of the way in time
	var line := _gr_line
	var legs := _gr_legs
	line.clear()
	legs.clear()
	var at := Vector2(p.pos.x, p.pos.z)
	line.append(at)
	legs.append(p.leg)
	var low := at
	var high := at
	var leg := p.leg
	var mine := 0
	var gw := _gw
	var gh := _gh
	var gx := _gx
	var gz := _gz
	var inv_gs := _inv_gs
	var path := p.path
	var path_sz := path.size()
	while line.size() * 0.5 <= FAR and leg < path_sz:
		var pt := path[leg]
		var to := Vector2(pt.x, pt.z)
		var d := at.distance_to(to)
		if d < 0.5:
			if pt.w > 0.5: break
			leg += 1
			if d > 0.01 and leg < path_sz:      # on round the corner, so that the points stay half a metre apart
				var np := path[leg]
				at = to.move_toward(Vector2(np.x, np.z), 0.5 - d)
			else: continue
		else: at = at.move_toward(to, 0.5)
		var ci := floori((at.x - gx) * inv_gs)
		var cj := floori((at.y - gz) * inv_gs)
		if ci < 0 or cj < 0 or ci >= gw or cj >= gh: break
		var zb := _zeb[cj * gw + ci]
		if zb != 0:
			mine = zb
			break
		line.append(at)
		legs.append(leg)
		low = low.min(at)
		high = high.max(at)
	var n := line.size()
	if n < 5: return false
	# who stands near it: how far along, how far to the right
	var those := _gr_those
	those.clear()
	var first := 1e9
	var p_i := p.i
	var x0 := clampi(int((low.x - 1.0) * 0.25 + 40.0), 0, WIDE - 1)
	var x1 := clampi(int((high.x + 1.0) * 0.25 + 40.0), 0, WIDE - 1) + 1
	var z0 := clampi(int((low.y - 1.0) * 0.25 + 40.0), 0, WIDE - 1)
	var z1 := clampi(int((high.y + 1.0) * 0.25 + 40.0), 0, WIDE - 1) + 1
	for x in range(x0, x1):
		var col := x * WIDE
		for z in range(z0, z1):
			var qi := head[col + z]
			while qi >= 0:
				var q_idx := qi
				qi = next_p[qi]
				var qf := flags_a[q_idx]
				if (qf & 1) != 0 or q_idx == p_i: continue
				if (qf & 2) != 0:
					var qe := by_id[q_idx].end
					if qe != null and qe.i == mine: continue
				var ox := px_a[q_idx]
				var oz := pz_a[q_idx]
				var o := Vector2(ox, oz)
				var k := 0
				var r := 1e9
				for i in n:
					var e := line[i].distance_squared_to(o)
					if e < r:
						r = e
						k = i
				if r > 9.0: continue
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
	var i0 := maxi(1, floori((a - 0.7) * 2.0))
	var i1 := ceili((b + 0.6) * 2.0)
	if i1 > n - 2:
		if first > 2.0 or n * 0.5 < FAR: return false       # they see its end later, or want to go there
		i1 = n - 2
	if i1 < i0: return false
	# how far to the left and right is there pavement all along? 1: only where cars pass closely, 2: none
	var bad := _gr_bad
	bad.fill(0)
	for i in range(i0, i1 + 1):
		var r := (line[i + 1] - line[i - 1]).normalized().orthogonal() * -STEP
		var li := line[i]
		for si in 2:
			var side := 1 if si == 0 else -1
			for k in range(0 if side > 0 else 1, WAYS + 1):
				var n_ := WAYS + k * side
				if bad[n_] == 2: break
				var ci := floori((li.x + r.x * k * side - gx) * inv_gs)
				var cj := floori((li.y + r.y * k * side - gz) * inv_gs)
				if ci < 0 or cj < 0 or ci >= gw or cj >= gh:
					for m in range(k, WAYS + 1): bad[WAYS + m * side] = 2
					break
				var c := cj * gw + ci
				if _ok[c] == 0 or _zeb[c] != 0 or lanes[c] != 0:
					for m in range(k, WAYS + 1): bad[WAYS + m * side] = 2
					break
				if swept[c] != 0: bad[n_] = swept[c]
	var bend := _gr_bend
	for how in 4:
		var room := NEAR + 0.08 if how % 2 == 0 else NEAR - 0.1
		var allow := 1 if how > 1 else 0
		for k in range(1, WAYS + 1):
			for si in 2:
				var side := 1 if si == 0 else -1
				if bad[WAYS + k * side] > allow: continue
				var o := side * k * STEP
				var ok := true
				for s in those:
					if s.x > i0 * 0.5 - 0.5 and s.x < i1 * 0.5 + 0.5 and absf(s.y - o) < room:
						ok = false
						break
				if not ok: continue
				bend.clear()
				for i in range(i0, i1 + 1):
					var v := line[i] + (line[i + 1] - line[i - 1]).normalized().orthogonal() * -o
					if i > i0 and v.distance_squared_to(Vector2(bend[-1].x, bend[-1].z)) < 0.04: continue
					bend.append(Vector4(v.x, 0.12, v.y, 0))
				if not open(line[0], Vector2(bend[0].x, bend[0].z)) or not open(Vector2(bend[-1].x, bend[-1].z), line[i1 + 1]): continue
				var on := legs[i1 + 1]
				bend.append(Vector4(line[i1 + 1].x, 0.12, line[i1 + 1].y, 0))
				var many := bend.size()
				var new_path := bend.duplicate()
				new_path.append_array(path.slice(on))
				if p.sway < People.STRAIGHT: p.sway = maxi(p.sway - on, 1) + many
				p.path = new_path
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
	var i := floori((x - _gx) * _inv_gs)
	var j := floori((z - _gz) * _inv_gs)
	if i < 0 or j < 0 or i >= _gw or j >= _gh: return false
	var c := j * _gw + i
	if _ok[c] == 0 or (p.on == 0 and (_zeb[c] != 0 or swept[c] == 2 or (swept[c] != 0 and not is_swept(p.pos)))): return false
	return walk[c] == 1 if to == Vector2.INF else open(Vector2(x, z), to)

## Near enough to a corner of the way to go for the next one? If all had to touch the same point, they would get in each other's way.
func passes(p: People.Person, d: float) -> bool:
	if d > 0.9 or p.leg + 1 >= p.path.size() or p.path[p.leg].w > 0.5: return false
	var n := p.path[p.leg + 1]
	return absf(n.y - p.pos.y) < 0.02 and open(Vector2(p.pos.x, p.pos.z), Vector2(n.x, n.z))
