class_name Parking extends Node3D
## The cars of the underground car park. They come up the ramp, wait for a gap in the traffic, drive a round through
## town and go down again. The building itself belongs to transit.gd; its lane and ramp come from data/<city>.json.

const FLEET := [0, 1, 2, 2, 3, 3, 4]   # cars by level: closed, open, one to five stars
const SPEED := 3.6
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

class Track:
	var pts: Array[Vector3] = []
	var cum := PackedFloat32Array([0.0])
	var gate := 0.0                    # where the ramp ends and the pavement begins, or the other way round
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
	var kinds := ["berlina", "cinque", "van"].filter(func(k): return Game.data.cars.has(k))
	for i in FLEET[-1]:
		var g := Guest.new()
		var kind: String = kinds[i % kinds.size()]
		g.node = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()      # a set of one, so that it can be painted like the other cars
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = load("res://models/car_%s.res" % kind)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, Color.WHITE)
		g.node.multimesh = mm
		g.node.material_override = ShaderMaterial.new()
		g.node.material_override.shader = preload("res://shaders/tinted.gdshader")
		g.c = traffic.add_guest(kind, g.node, Game.data.cars[kind].len / 2 * Glide.SCALE, Game.data.cars[kind].speed)
		Sunlight.moves(g.node)
		add_child(g.node)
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

func _clear() -> bool:
	for o in people.list:
		if o.state != "gone" and not o.hidden and _on_drive(o.pos.x, o.pos.z, 0.15): return false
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
			if rounds.size() == 5: break
	return rounds.pick_random() if not rounds.is_empty() else [] as Array[Traffic.Way]

func _others(g: Guest, state: String) -> Array: return guests.filter(func(o): return o != g and o.state == state)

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
				if g.t > 0 or i >= FLEET[l] or not _others(g, "up").is_empty(): continue
				g.state = "up"
				g.s = 0.0
				g.v = 0.0
				g.node.visible = true
				_move(g, up, dt, true)
			"up":
				var stop := up.gate - g.c.size - 0.1   # behind the barrier until the road and the pavement are free
				if not g.free and g.s > stop - 0.6 and look and not _busy() and _clear() and traffic.claim(g.c, d.lane.a, d.lane.b, d.out, q.run): g.free = true
				_move(g, up, dt, true, INF if g.free else stop)
				if g.s < up.cum[-1]: continue
				var way := _round()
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
				var can: bool = g.c.arrived and _others(g, "down").is_empty() and not _busy() and traffic.room_ahead(g.c, 1.9)
				g.waits = g.waits + dt if can else 0.0
				if look and can and _clear():
					g.waits = 0.0
					g.state = "down"
					g.free = true
					g.s = 0.0
					g.v = 0.0
			"down":
				_move(g, down, dt, false)
				if g.free and g.s > down.gate + g.c.size:
					g.free = false
					traffic.let_out(g.c)
				if g.s >= down.cum[-1]:
					came += 1
					_below(g, (3 + randf() * 6) * (8 - l) / 3.0)

func _move(g: Guest, w: Track, dt: float, out: bool, stop := INF) -> void:
	var goal := SPEED if stop == INF else minf(SPEED, sqrt(maxf(0, stop - g.s) * 6))
	g.v += clampf(goal - g.v, -9 * dt, 3.5 * dt)
	g.s = minf(g.s + g.v * dt, w.cum[-1])
	var p := w.at(g.s)
	var a := w.at(g.s + 0.8)
	var b := w.at(g.s - 0.8)
	if g.s < 0.8: b = p - (a - p)
	if g.s > w.cum[-1] - 0.8: a = p + (p - b)
	if not out and g.s < 0.8: b = p - Vector3(sin(g.c.ry), 0, cos(g.c.ry)) * 0.8
	var f := (a - b).normalized()
	g.c.told = false      # placed from here, not by traffic.gd
	g.node.transform = Relief.lift(Transform3D(Basis.looking_at(-f).scaled(Vector3.ONE * Glide.SCALE), p))
	g.c.pos = Vector2(p.x, p.z)
	if out or g.s >= 0.8: g.c.ry = atan2(f.x, f.z)
