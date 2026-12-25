class_name Parking extends Node3D
## The cars of the underground car park. They come up the ramp, wait for a gap in the traffic, drive a round through
## town and go down again. The building itself belongs to transit.gd; its lane and ramp come from data/<city>.json.
## Bad Gastein has a house above the ground instead (GARAGE in tools/web/js/gastein.js): there the cars stay in sight. They drive
## in through the hall and up the ramps, once around each deck, into a bay of their own, and later back out of it and down again.

const FLEET := [0, 1, 2, 2, 3, 3, 4]   # cars by level: closed, open, one to five stars
const SPEED := 3.6
const GAP := 2.7                       # in the house: from the middle of a car to the middle of the next one
const REACH := 0.8                     # half as long as the wheels of a car are apart, roughly
const HIDDEN := 2.9                    # how far behind the foot of the ramp a car is out of sight

class Guest:
	var c: Traffic.Car
	var node: MultiMeshInstance3D
	var state := "below"               # below, up, drive, down
	var t := 0.0
	var s := 0.0                       # way along the ramp
	var v := 0.0
	var free := false                  # on its way over the pavement
	var waits := 0.0                   # seconds it has stood in the street, waiting for a gap between the people
	var bay := -1                      # in the house: where it stands or is heading to

class Track:
	var pts: Array[Vector3] = []
	var cum := PackedFloat32Array([0.0])
	var gate := 0.0                    # where the ramp ends and the pavement begins, or the other way round
	var cusp := 0.0                    # so far it goes backwards, out of its bay
	var turn := INF                    # here it leaves its lane and crosses the other one, into its bay
	func add(p: Vector3) -> void:
		if not pts.is_empty(): cum.append(cum[-1] + p.distance_to(pts[-1]))
		pts.append(p)
	func at(d: float) -> Vector3:
		d = clampf(d, 0, cum[-1])
		var i := clampi(cum.bsearch(d, false) - 1, 0, pts.size() - 2)
		return pts[i].lerp(pts[i + 1], (d - cum[i]) / maxf(1e-4, cum[i + 1] - cum[i]))

var traffic: Traffic
var people: People
var level: Callable
var d := {}
var q := {}                            # measures of the ramp in the frame of the plot
var inv: Transform3D
var up := Track.new()
var down := Track.new()
var strip := {}                        # cells of the pavement a car sweeps over in the bend between the ramp and the street: 1, or 2 at its edge
var guests: Array[Guest] = []
var rounds: Array = []
var came := 0
var house := {}                        # measures of a car park above the ground, empty where it is below
var bays: Array = []                   # [deck, x], the first ones are open first
var ins: Array[Track] = []             # the way into each of them
var outs: Array[Track] = []
var floor_y := 0.0                     # how high the house stands on its mountain
var _drv_x0 := INF
var _drv_x1 := -INF
var _drv_z0 := INF
var _drv_z1 := -INF

func setup() -> void:
	for t in Game.data.get("transit", []):
		if t.kind == "parking": d = t
	if d.is_empty(): return
	q = d.ramp
	var tr := Transform3D(Basis(Vector3.UP, d.ry), Vector3(d.x, 0, d.z))
	inv = tr.affine_inverse()
	_lay(up, tr, -1, d.out)
	_lay(down, tr, 1, d.in)
	down.pts.reverse()
	var total := down.cum[-1]
	var back := PackedFloat32Array()
	for i in range(down.cum.size() - 1, -1, -1): back.append(total - down.cum[i])
	down.cum = back
	down.gate = total - down.gate
	_sweep(up)
	_sweep(down)
	# Include both swept cells and the ramp-mouth box corners (plus max moving pad 0.15)
	var half_w: float = float(q.half) + 1.35
	var z_min: float = float(q.d) / 2.0 - 0.55
	var z_max: float = float(q.d) / 2.0 + 2.45
	var ramp_x: float = float(q.ramp)
	for sx: float in [-half_w, half_w]:
		for sz: float in [z_min, z_max]:
			var wp := tr * Vector3(ramp_x + sx, 0.0, sz)
			_drv_x0 = minf(_drv_x0, wp.x)
			_drv_x1 = maxf(_drv_x1, wp.x)
			_drv_z0 = minf(_drv_z0, wp.z)
			_drv_z1 = maxf(_drv_z1, wp.z)
	var pad_cell: float = people.gs + 0.16
	for c: int in strip:
		var cx: float = people.gx + (c % people.gw + 0.5) * people.gs
		var cz: float = people.gz + (int(c / people.gw) + 0.5) * people.gs
		_drv_x0 = minf(_drv_x0, cx - pad_cell)
		_drv_x1 = maxf(_drv_x1, cx + pad_cell)
		_drv_z0 = minf(_drv_z0, cz - pad_cell)
		_drv_z1 = maxf(_drv_z1, cz + pad_cell)
	var kinds := ["berlina", "cinque", "van"].filter(func(k): return Game.data.cars.has(k))
	if q.has("house"):
		house = q.house
		kinds = kinds.filter(func(k): return k != "van")      # too long for the bays
		floor_y = Relief.rise(d.x, d.z)
		bays = _bays()
		for b in bays:
			ins.append(_way_in(tr, b[0], b[1]))
			outs.append(_way_out(tr, b[0], b[1]))
	var car_mat := ShaderMaterial.new()
	car_mat.shader = preload("res://shaders/tinted.gdshader")
	car_mat.set_shader_parameter("drives", 1.0)
	for i in _fleet(FLEET.size() - 1):
		var g := Guest.new()
		var kind: String = kinds[i % kinds.size()]
		g.node = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()      # a set of one, so that it can be painted like the other cars
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = load(Traffic.vehicle("car_" + kind))
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, Color.WHITE)
		g.node.multimesh = mm
		g.node.material_override = car_mat
		g.c = traffic.add_guest(kind, g.node, Game.data.cars[kind].len / 2 * Glide.SCALE, Game.data.cars[kind].speed)
		Sunlight.moves(g.node)
		add_child(g.node)
		g.bay = i if house else -1
		_below(g, 1.0 + i * 5.0)
		guests.append(g)
	_round()      # finds its ways now, not while the city is on screen

## From the dark below up to the lane; side = which half of the ramp.
func _lay(w: Track, tr: Transform3D, side: float, along: float) -> void:
	var x: float = q.ramp + q.lane * side
	var foot: float = q.foot
	var top: float = q.top
	var low := 0.12 - float(q.deep)
	w.add(tr * Vector3(x, low, foot - HIDDEN))
	w.add(tr * Vector3(x, low, foot))
	w.add(tr * Vector3(x, 0.12, top))
	w.gate = w.cum[-1]
	var l: Traffic.Way = traffic.lanes[d.lane.a + ">" + d.lane.b]
	var E := traffic.at(l, along)
	var e := (traffic.at(l, along + 0.1) - traffic.at(l, along - 0.1)).normalized() * -side   # out with the traffic, in against it
	var a3 := tr * Vector3(x, 0, top)
	var b3 := tr * Vector3(x, 0, top + 2.6)
	var a := Vector2(a3.x, a3.z)
	var b := Vector2(b3.x, b3.z)
	var c := E - e * 2.4
	for i in range(1, 17):
		var t := i / 16.0
		var p := a.bezier_interpolate(b, c, E, t)
		w.add(Vector3(p.x, lerpf(0.12, 0.125, minf(1, t * 3)), p.y))

# ---- the house above the ground ----

## How many cars there are at a level. In the house each star brings a deck and a car for it.
func _fleet(l: int) -> int: return (l + 1 if l > 0 else 0) if house else FLEET[l]

## The bays for the cars that drive, all others have a car in the model: GARAGE_FREE in gastein.js.
func _bays() -> Array:
	var out := [[1, house.bays[1]], [1, house.bays[2]]]
	for f in range(2, FLEET.size()): out.append([f, house.bays[f % 3]])
	return out

## The floor cars drive on; 0 = the hall.
func _deck(f: int) -> float: return 0.12 if f == 0 else float(house.low) + (f - 1) * float(house.floor) + 0.02

## Corners [x, height, z] in the frame of the plot, with the bends cut round: r = how far before the corner a bend begins.
func _bend(w: Track, tr: Transform3D, ps: Array, r: float) -> void:
	var straight := func(i: int) -> bool: return i <= 0 or i >= ps.size() - 1 or (ps[i - 1] - ps[i]).normalized().dot((ps[i + 1] - ps[i]).normalized()) < -0.8      # goes straight on, or up
	for i in ps.size():
		var p: Vector3 = ps[i]
		if straight.call(i):
			w.add(tr * p)
			continue
		var a: Vector3 = ps[i - 1] - p
		var b: Vector3 = ps[i + 1] - p
		var from := p + a.normalized() * minf(r, a.length() * (0.95 if straight.call(i - 1) else 0.5))      # two bends share what is between them
		var to := p + b.normalized() * minf(r, b.length() * (0.95 if straight.call(i + 1) else 0.5))
		for k in 9: w.add(tr * from.lerp(p, k / 8.0).lerp(p.lerp(to, k / 8.0), k / 8.0))

## Up on the outer lane: over the pavement, around the hall to the ramps at the back, over the front of every deck.
func _way_in(tr: Transform3D, deck: int, x: float) -> Track:
	var w := Track.new()
	for p in down.pts.slice(0, -2): w.add(p)
	w.gate = down.gate
	var h := house
	var ps := [inv * w.pts[-1], Vector3(q.ramp + q.lane, _deck(0), 0.6), Vector3(h.right, _deck(0), 0.6)]
	for f in deck:
		if f > 0: ps.append(Vector3(h.right, _deck(f), h.front))
		ps.append_array([Vector3(h.right, _deck(f), h.back), Vector3(h.foot, _deck(f), h.back), Vector3(h.head, _deck(f + 1), h.back), Vector3(h.left, _deck(f + 1), h.back), Vector3(h.left, _deck(f + 1), h.front)])
	ps.append_array([Vector3(x, _deck(deck), h.front), Vector3(x, _deck(deck), h.bay)])
	w.pts.pop_back()
	w.cum.resize(w.cum.size() - 1)
	_bend(w, tr, ps, 0.9)
	w.turn = w.cum[-1] - (float(h.front) - float(h.bay)) - 1.6
	return w

## Backwards out of the bay, and down on the inner lane.
func _way_out(tr: Transform3D, deck: int, x: float) -> Track:
	var w := Track.new()
	var h := house
	var i: float = h.inner
	var l: float = h.left + i
	var r: float = h.right - i
	var z: float = h.front - i
	var b: float = h.back + i
	_bend(w, tr, [Vector3(x, _deck(deck), h.bay), Vector3(x, _deck(deck), z), Vector3(x + 1.9, _deck(deck), z)], 1.0)
	w.cusp = w.cum[-1]
	var ps := [Vector3(x + 1.9, _deck(deck), z)]
	for f in range(deck, 0, -1):
		if f < deck: ps.append(Vector3(r, _deck(f), z))
		ps.append_array([Vector3(l, _deck(f), z), Vector3(l, _deck(f), b), Vector3(h.head, _deck(f), b), Vector3(h.foot, _deck(f - 1), b), Vector3(r, _deck(f - 1), b)])
	var x0: float = q.ramp - q.lane
	ps.append_array([Vector3(r, _deck(0), -0.5), Vector3(x0, _deck(0), -0.5), Vector3(x0, _deck(0), q.top)])
	_bend(w, tr, ps, 1.1)
	w.gate = w.cum[-1]
	for p in up.pts.slice(3): w.add(p)
	return w

func _way(g: Guest, out: bool) -> Track: return (outs[g.bay] if out else ins[g.bay]) if house else (up if out else down)

func _height(g: Guest, w: Track) -> float: return w.at(g.s).y

## Nobody else is under way on the deck a bay belongs to, or about to come there: then a car may back out.
func _deck_free(g: Guest) -> bool:
	var y := _deck(bays[g.bay][0])
	for o in guests:
		if o == g or o.state != "up" and o.state != "down": continue
		var h := _height(o, _way(o, o.state == "up"))
		if h > y - float(house.floor) * 0.6 and h < y + float(house.floor) + 0.2: return false
	return true

## How far a car may go in the house, because of the others.
func _limit(g: Guest, w: Track, out: bool) -> float:
	var stop := INF
	var y := _height(g, w)
	for o in guests:
		if o == g or o.state != g.state: continue
		if out:                        # all go the same way in the end: who has less of it left is in front
			var mine := w.cum[-1] - maxf(g.s, w.cusp)
			var ow := _way(o, true)
			var its := ow.cum[-1] - maxf(o.s, ow.cusp)
			if its < mine: stop = minf(stop, w.cum[-1] - its - GAP)
		elif o.s > g.s: stop = minf(stop, o.s - GAP)
	if not out and g.s < w.turn:       # over the lane down only when nobody comes
		for o in guests:
			if o.state == "up" and absf(_height(o, _way(o, true)) - _deck(bays[g.bay][0])) < 0.9:
				stop = minf(stop, w.turn)
			if o.state == "up" and o.s < _way(o, true).cusp + 0.5 and absf(_height(o, _way(o, true)) - y) < 0.4:      # nor past somebody who is backing out
				var p := inv * w.at(g.s)
				if p.z > 0 and p.x < bays[o.bay][1]: stop = minf(stop, g.s + maxf(0, bays[o.bay][1] - 2.4 - p.x))
	return stop

## For pictures: does it drive along the front of this deck, about in the middle?
func in_front(g: Guest, deck: int) -> bool:
	var p := inv * _way(g, g.state == "up").at(g.s)
	return absf(p.y - _deck(deck)) < 0.1 and p.z > 1 and absf(p.x + 1.5) < 1.2

## For the simulation: pairs of cars that touch each other in the house. Three circles for each car.
func touching() -> Array:
	var out := []
	for i in guests.size(): for j in i:
		var a := guests[i]
		var b := guests[j]
		if not house or a.state == "drive" or b.state == "drive" or not a.node.visible or not b.node.visible: continue
		var hit := false
		for m in [-0.62, 0.0, 0.62]: for n in [-0.62, 0.0, 0.62]:
			var p := a.node.transform * Vector3(0, 0, m / Glide.SCALE)
			hit = hit or p.distance_to(b.node.transform * Vector3(0, 0, n / Glide.SCALE)) < 0.8
		if hit: out.append([a, b])
	return out

func _sweep(w: Track) -> void:
	var from := 0.0
	while from < w.cum[-1]:
		var p := w.at(from)
		from += 0.25
		if p.y < 0.1: continue
		for x in range(-6, 7):
			for z in range(-6, 7):
				var off := Vector2(x, z) * 0.25
				var c := people.cell(p.x + off.x, p.z + off.y)
				if off.length() > 1.4 or c < 0 or people.ok[c] == 0 or people.zeb[c]: continue
				strip[c] = 1 if off.length() < 1.15 else mini(2, strip.get(c, 2))
				if people.crowd: people.crowd.swept[c] = maxi(1, people.crowd.swept[c])      # nobody waits there for anything

func _below(g: Guest, rest: float) -> void:
	traffic.let_out(g.c)
	g.state = "below"
	g.t = rest
	g.free = false
	g.node.visible = false
	if house:                          # it stands in its bay, in sight as soon as there is that deck (update())
		g.s = 0.0
		g.v = 0.0
		_place(g, outs[g.bay])
	if house and g.node.has_meta("painted"): return
	g.node.set_meta("painted", true)
	g.c.tint = Color(Color(Game.data.cars[g.c.kind].colors.pick_random()).srgb_to_linear(), 0)
	g.node.multimesh.set_instance_custom_data(0, g.c.tint)

## Is this spot on the drive across the pavement?
func _on_drive(x: float, z: float, pad := 0.0) -> bool:
	var on: int = strip.get(people.cell(x, z), 0)
	if on == 1 or on == 2 and pad > 0: return true
	var p := inv * Vector3(x, 0, z)
	return absf(p.x - q.ramp) < q.half + 1.2 + pad and p.z > q.d / 2 - 0.4 - pad and p.z < q.d / 2 + 2.3

## Walkers wait beside the drive while a car crosses the pavement, and let one in that has held up the traffic for a moment.
const ASKS := 2.0
func blocked(x: float, z: float) -> bool:
	if not _on_drive(x, z): return false
	for g in guests: if g.free or g.waits > ASKS: return true
	return false

## Who stands still right beside it waits for the car: if the car waited for them as well, nobody would ever go.
func _clear() -> bool:
	var x0 := _drv_x0
	var x1 := _drv_x1
	var z0 := _drv_z0
	var z1 := _drv_z1
	var cr := people.crowd
	if cr != null and cr.always:
		var wide := Crowd.WIDE
		var cx0 := clampi(floori((x0 + 160.0) * 0.25), 0, wide - 1)
		var cx1 := clampi(floori((x1 + 160.0) * 0.25), 0, wide - 1)
		var cz0 := clampi(floori((z0 + 160.0) * 0.25), 0, wide - 1)
		var cz1 := clampi(floori((z1 + 160.0) * 0.25), 0, wide - 1)
		for gx in range(cx0, cx1 + 1):
			var base := gx * wide
			for gz in range(cz0, cz1 + 1):
				var id := cr.head[base + gz]
				while id >= 0:
					var px := cr.px_a[id]
					var pz := cr.pz_a[id]
					if px >= x0 and px <= x1 and pz >= z0 and pz <= z1:
						var o := cr.by_id[id]
						if o.state != "gone" and not o.hidden and _on_drive(px, pz, 0.15 if o.moving else 0.0): return false
					id = cr.next_p[id]
		return true
	for o in people.list:
		var p3 := o.pos
		if p3.x < x0 or p3.x > x1 or p3.z < z0 or p3.z > z1: continue
		if o.state != "gone" and not o.hidden and _on_drive(p3.x, p3.z, 0.15 if o.moving else 0.0): return false
	return true

## A round through some other street and back to the ramp.
func _round() -> Array[Traffic.Way]:
	var from := {"a": d.lane.a, "b": d.lane.b, "d": d.out}
	if rounds.is_empty():
		var all := traffic.lanes.values().filter(func(w): return not w.ring and not w.outer and not w.a.begins_with("far") and not w.b.begins_with("far") and w.a != d.lane.a and w.b != d.lane.a)
		all.shuffle()
		for w: Traffic.Way in all:
			var a := traffic.plan(from, {"a": w.a, "b": w.b, "d": 1.0})
			var b := traffic.plan({"a": w.a, "b": w.b, "d": 1.0}, {"a": d.lane.a, "b": d.lane.b, "d": d.in})
			if a.is_empty() or b.is_empty(): continue
			var way := a.duplicate()
			way.append_array(b.slice(1))
			rounds.append(way)
			if rounds.size() == 5 and not house: break
		if house:      # soon back again, so that there is always somebody on the decks
			var long := func(way: Array) -> float: return way.reduce(func(sum: float, s: Traffic.Way) -> float: return sum + s.length, 0.0)
			rounds.sort_custom(func(a, b): return long.call(a) < long.call(b))
			rounds = rounds.slice(0, 5)
	return rounds.pick_random() if not rounds.is_empty() else [] as Array[Traffic.Way]

func _count_others(g: Guest, state: String) -> int:
	var n := 0
	for o in guests:
		if o != g and o.state == state: n += 1
	return n

func _has_other(g: Guest, state: String) -> bool:
	for o in guests:
		if o != g and o.state == state: return true
	return false

func _down_clear(g: Guest) -> bool:
	var limit := down.gate + 6.0
	for o in guests:
		if o != g and o.state == "down" and not (house and o.s > limit): return false
	return true

## Is somebody on the drive already?
func _busy() -> bool:
	for g in guests: if g.free: return true
	return false

var look_in := 0.0
func update(dt: float) -> void:
	if d.is_empty(): return
	var l: int = level.call(d.id)
	look_in -= dt
	var look := look_in <= 0   # is the pavement free? Nobody has to know that in every single frame
	if look: look_in = 0.15
	for i in guests.size():
		var g := guests[i]
		match g.state:
			"below":
				g.t -= dt
				if house: g.node.visible = bays[g.bay][0] <= l
				if g.t > 0 or i >= _fleet(l): continue
				if house and _count_others(g, "drive") + _count_others(g, "up") > l / 2 + 1: continue      # some always stay
				if not _deck_free(g) if house else _has_other(g, "up"): continue
				g.state = "up"
				g.s = 0.0
				g.v = 0.0
				g.node.visible = true
				_move(g, _way(g, true), dt, true)
			"up":
				var w := _way(g, true)
				var stop := w.gate - g.c.size - 0.1   # behind the barrier until the road and the pavement are free
				if not g.free and g.s > stop - 0.6 and look and not _busy() and _clear() and traffic.claim(g.c, d.lane.a, d.lane.b, d.out, q.run): g.free = true
				if g.free: stop = INF
				if house: stop = minf(stop, _limit(g, w, true))
				_move(g, w, dt, true, stop)
				if g.s < w.cum[-1]: continue
				var way := _round()
				if house: _choose(g, l)
				if way.is_empty():
					_below(g, 20)
					continue
				g.free = false
				g.state = "drive"
				traffic.send(g.c, way, d.out, d.in)
				g.c.v = g.v
			"drive":
				if g.c.segs.is_empty():        # it was stuck for too long and has left the streets
					_below(g, 8)
					continue
				var can: bool = g.c.arrived and _down_clear(g) and not _busy() and traffic.room_ahead(g.c, 1.9)
				g.waits = g.waits + dt if can else 0.0
				if look and can and _clear():
					g.waits = 0.0
					g.state = "down"
					g.free = true
					g.s = 0.0
					g.v = 0.0
			"down":
				var w := _way(g, false)
				_move(g, w, dt, false, _limit(g, w, false) if house else INF)
				if g.free and g.s > w.gate + g.c.size:
					g.free = false
					traffic.let_out(g.c)
				if g.s >= w.cum[-1] - (0.02 if house else 0.0):
					came += 1
					_below(g, 4 + randf() * 8 if house else (3 + randf() * 6) * (8 - l) / 3.0)

## On its way out it already knows where it will stand next: any bay that nobody has.
func _choose(g: Guest, l: int) -> void:
	var some: Array[int] = []
	for b in bays.size():
		if bays[b][0] > l: continue
		var taken := false
		for o in guests:
			if o != g and o.bay == b:
				taken = true
				break
		if not taken: some.append(b)
	if not some.is_empty(): g.bay = some.pick_random()

func _move(g: Guest, w: Track, dt: float, out: bool, stop := INF) -> void:
	if g.s < w.cusp: stop = minf(stop, w.cusp)              # it has to stand still before it goes forwards
	var goal := SPEED if stop == INF else minf(SPEED, sqrt(maxf(0, stop - g.s) * 6))
	if g.s < w.cusp: goal = clampf(goal, 0.25, 1.4)
	elif house and not out: goal = minf(goal, maxf(0.25, sqrt((w.cum[-1] - g.s) * 4)))      # it comes to a halt in its bay
	g.v += clampf(goal - g.v, -9 * dt, 3.5 * dt)
	var was := g.s
	g.s = minf(g.s + g.v * dt, w.cum[-1])
	if was < w.cusp and g.s >= w.cusp:
		g.s = w.cusp
		g.v = 0.0
	_place(g, w, out)

func _place(g: Guest, w: Track, out := true) -> void:
	var p := w.at(g.s)
	var back := g.s < w.cusp           # tail first: only the way up to where it turns counts, and after that only the rest
	var a := w.at(minf(g.s + REACH, w.cusp) if back else g.s + REACH)
	var b := w.at(g.s - REACH if back else maxf(g.s - REACH, w.cusp))
	if back:
		var c := a
		a = b
		b = c
	if g.s < REACH and not back and w.cusp == 0: b = p - (a - p)
	if g.s > w.cum[-1] - REACH: a = p + (p - b)
	if not out and g.s < REACH: b = p - Vector3(sin(g.c.ry), 0, cos(g.c.ry)) * REACH
	var f := (a - b).normalized()
	g.c.told = false      # placed from here, not by traffic.gd
	var t := Transform3D(Basis.looking_at(-f).scaled(Vector3.ONE * Glide.SCALE), p)
	var at := inv * p
	if house and absf(at.x) < q.w / 2 and absf(at.z) < q.top: t.origin.y += floor_y      # the decks are level, whatever the hill does
	else: t = Relief.ride(t)
	g.node.transform = t
	g.c.pos = Vector2(p.x, p.z) if not house or p.y < 0.5 and at.z > 1.8 else Vector2.INF      # nobody on the ground minds a car on a deck, nor one at the back of the hall
	if out or g.s >= REACH: g.c.ry = atan2(f.x, f.z)
