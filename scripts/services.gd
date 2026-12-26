class_name Services extends Node3D
## The station of the city service on the map, its vehicle and its crew. When and why they are called is in
## game/city_service.gd (never in Rome, where the vehicle stays in front of the workshop); the models come from tools/stations.py. In the traffic the vehicle is a guest like the cars of the
## car park (parking.gd): it waits for a gap, keeps to every rule, and backs into its garage in the end.

const DOOR := -2.2           # where the vehicle stands, in the frame of the plot
const HOME := 0.35
const FRONT := 3.0           # where the pavement begins
const SPEED := 6.4
const HALF := 1.5 * Glide.SCALE            # half its length
const CREW := Vector3.ONE * 0.86          # the crew is modelled 1.65 m tall, people are 1.4 m
const WORK := 7.0            # seconds the crew needs
const PACE := 2.6            # over the pavement
const SMOKE := {"kyoto": ["#8b8790", "#a9a5ad", "#6f6b75"], "cairo": ["#ffd27a", "#ffb35c"], "paris": ["#ffe27a", "#ffffff"], "gastein": ["#ffffff", "#ffb35c"], "berlin": ["#ff5f8f", "#ffc629", "#4fb8e8"], "shanghai": ["#ffd27a", "#ff7ab8"]}
const HELP := {"kyoto": ["#8fd3f5", "#dff6ff", "#5fb4e0"], "cairo": ["#8fd3f5", "#dff6ff", "#ffffff"], "paris": ["#5a9cff", "#ffffff", "#ffc629"], "gastein": ["#f08a24", "#ffffff", "#ffc629"], "berlin": ["#f4831f", "#ffffff", "#ffd98a"], "shanghai": ["#19e3ff", "#ffffff", "#ff7ab8"]}

var main: Main
var d := {}
var tr: Transform3D
var inv: Transform3D
var body := MeshInstance3D.new()
var node := Node3D.new()     # the vehicle
var car: MeshInstance3D
var legs: Array[MeshInstance3D] = []
var crew: MeshInstance3D
var c: Traffic.Car
var lane := {}               # {a, b}, and where the vehicle gets on to it (out) and leaves it (in)
var out := Parking.Track.new()
var state := "home"          # home, out, drive, work, back, in
var look := -1
var pop := 1.0
var s := 0.0
var t := 0.0
var free := false            # on its way over the pavement
var puff := 0.0
var there := {}              # sight -> {a, b, d}, the place in the street where the vehicle stops
const HEIGHTS: Array[float] = [1.8, 4.6, 5.4, 7.0]
var trips := 0
var _drv_x0 := INF
var _drv_x1 := -INF
var _drv_z0 := INF
var _drv_z1 := -INF

func on() -> bool: return not d.is_empty()
func level() -> int: return clampi(main.preview - 1, 1, 3) if main.preview else CityService.level()

func setup(mat: Material) -> void:
	if not CityService.exists(): return
	d = Game.data.service
	tr = Transform3D(Basis(Vector3.UP, d.ry), Relief.up(Vector3(d.x, 0, d.z)))
	inv = tr.affine_inverse()
	body.transform = tr
	body.material_override = mat
	Plate.still(body)
	add_child(body)
	add_child(node)
	car = _part("service_car", main.traffic.mat, node)
	if Game.has_res("service_legs0"): for i in 2: legs.append(_part("service_legs%d" % i, mat, node))
	crew = _part("service_crew", mat, self)
	crew.visible = false
	crew.scale = CREW
	c = main.traffic.add_guest("service", node, HALF, SPEED)
	var from := tr * Vector3(DOOR, 0, FRONT + 1.6)
	lane = _spot(Vector2(from.x, from.z), HALF + 0.4)
	var w: Traffic.Way = main.traffic.lanes[lane.a + ">" + lane.b]
	lane.out = minf(lane.d + 3.4, w.length - HALF - 0.3)
	lane["in"] = maxf(lane.d - 3.4, HALF + 0.3)
	_park()
	refresh()

func _part(model: String, mat: Material, to: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Game.res(model)
	m.material_override = mat
	Sunlight.moves(m)
	to.add_child(m)
	return m

## The nearest place on any lane, not too close to its ends or to a crossing if there is a choice.
func _spot(p: Vector2, ends: float, zebras := 0.0) -> Dictionary:
	var best := {}
	var least := INF
	for k: String in main.traffic.lanes:
		var w: Traffic.Way = main.traffic.lanes[k]
		if w.ring or w.outer or w.length < 2 * ends + 1 or w.a.begins_with("far") or w.b.begins_with("far") or w.a.begins_with("gate") and zebras > 0 or w.b.begins_with("gate") and zebras > 0: continue
		var at := ends
		while at < w.length - ends:
			var far := main.traffic.at(w, at).distance_to(p)
			for z in w.zebras: if zebras > 0 and absf(z[1] - at) < zebras: far += 12
			if far < least:
				least = far
				best = {"a": w.a, "b": w.b, "d": at}
			at += 0.5
	return best

## Where the vehicle stops for a sight, and is there a way there and back?
func _stop(id: String) -> Dictionary:
	if not there.has(id):
		var h: Dictionary = Game.site(id)
		var p := Vector2(h.slots[0][0], h.slots[0][1]) if h.has("slots") else Vector2(h.x, h.z)
		there[id] = _spot(p, 4.0, 4.5)
	return there[id]

func _home_spot() -> Dictionary: return {"a": lane.a, "b": lane.b, "d": lane["in"]}

## A new level, or another look for checking.
func refresh() -> void:
	if not on() or look == level(): return
	if look >= 0: pop = -0.6
	look = level()
	body.mesh = Game.res("service_%d" % look)
	node.visible = look > 0
	if body.is_visible_in_tree(): main.sunlight.stale = true

func _park() -> void:
	main.traffic.let_out(c)
	state = "home"
	waits = 0.0
	free = false
	t = 1.5
	node.transform = tr * Transform3D(Basis.from_scale(Vector3.ONE * Glide.SCALE), Vector3(DOOR, 0.16, HOME))
	crew.visible = false
	if Game.has_res("service_car_snow"): car.mesh = Game.res("service_car_snow" if int(Game.year) % 4 == 3 else "service_car")

## From the garage over the pavement into the lane; the way back is the same backwards, to another place of the lane.
func _lay(along: float, side: float) -> void:
	out = Parking.Track.new()
	var w: Traffic.Way = main.traffic.lanes[lane.a + ">" + lane.b]
	var E := main.traffic.at(w, along)
	var e := (main.traffic.at(w, along + 0.1) - main.traffic.at(w, along - 0.1)).normalized() * side
	var a := tr * Vector3(DOOR, 0, HOME)
	var b := tr * Vector3(DOOR, 0, HOME + 4.6)
	for i in 21:
		var u := i / 20.0
		var p := Vector2(a.x, a.z).bezier_interpolate(Vector2(b.x, b.z), E - e * 2.2, E, u)
		out.add(Vector3(p.x, lerpf(0.16, 0.125, u), p.y))
	_drv_x0 = INF
	_drv_x1 = -INF
	_drv_z0 = INF
	_drv_z1 = -INF
	for sx: float in [DOOR - 1.3, DOOR + 1.3]:
		for sz: float in [FRONT - 0.55, FRONT + 2.4]:
			var wp := tr * Vector3(sx, 0.0, sz)
			_drv_x0 = minf(_drv_x0, wp.x)
			_drv_x1 = maxf(_drv_x1, wp.x)
			_drv_z0 = minf(_drv_z0, wp.z)
			_drv_z1 = maxf(_drv_z1, wp.z)
	for q: Vector3 in out.pts:
		_drv_x0 = minf(_drv_x0, q.x - 1.31)
		_drv_x1 = maxf(_drv_x1, q.x + 1.31)
		_drv_z0 = minf(_drv_z0, q.z - 1.31)
		_drv_z1 = maxf(_drv_z1, q.z + 1.31)

func _on_drive(x: float, z: float, pad := 0.0) -> bool:
	var p := inv * Vector3(x, 0, z)
	if absf(p.x - DOOR) < 1.15 + pad and p.z > FRONT - 0.4 - pad and p.z < FRONT + 2.4: return true
	if out and p.z > FRONT:               # ... and the rest of its way into the lane: a crossing may begin right there
		var r2 := (1.15 + pad) * (1.15 + pad)
		for q: Vector3 in out.pts:
			var dx := q.x - x
			var dz := q.z - z
			if dx * dx + dz * dz < r2: return true
	return false

## Walkers wait beside the drive while the vehicle crosses the pavement, or has waited in the street for a gap between them.
func blocked(x: float, z: float) -> bool: return (free or waits > Parking.ASKS) and _on_drive(x, z)
var waits := 0.0

func _clear() -> bool:
	var x0 := _drv_x0
	var x1 := _drv_x1
	var z0 := _drv_z0
	var z1 := _drv_z1
	var cr := main.people.crowd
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
						if o.state != "gone" and not o.hidden and _on_drive(px, pz, 0.15): return false
					id = cr.next_p[id]
		return true
	for o in main.people.list:
		var p3 := o.pos
		if p3.x < x0 or p3.x > x1 or p3.z < z0 or p3.z > z1: continue
		if o.state != "gone" and not o.hidden and _on_drive(p3.x, p3.z, 0.15): return false
	return true

func update(dt: float) -> void:
	if not on(): return
	if pop < 1:
		if body.is_visible_in_tree() and not main.sunlight.stale: main.sunlight.stale = true
		pop = minf(1, pop + dt * 2.2)
		var p := maxf(0, pop)
		var w := sin(p * PI * 3) * (1 - p) * 0.12
		body.transform = tr * Transform3D(Basis.from_scale(Vector3(1 - w * 0.5, (1 + w) * (0.05 + (pop + 0.6) / 0.6 * 0.95 if pop < 0 else 1.0), 1 - w * 0.5)), Vector3.ZERO)
	if look < 1: return
	_trouble(dt)
	t -= dt
	match state:
		"home":
			var is_sent: bool = CityService.job.get("state", "") == "sent"
			if not is_sent: waits = 0.0
			if not is_sent or t > 0: return
			t = 0.3
			if _go({"a": lane.a, "b": lane.b, "d": lane.out}, _stop(CityService.job.site)).is_empty(): return
			_lay(lane.out, 1)
			if not _clear(): waits = waits + t if waits < 10 else 0.0       # after a moment people let it out, but not for ever
			elif main.traffic.claim(c, lane.a, lane.b, lane.out, 1.6):
				waits = 0.0
				state = "out"
				free = true
				s = 0.0
		"out":
			_slide(dt, false)
			if s < out.cum[-1]: return
			free = false
			var to := _stop(CityService.job.site) if not CityService.job.is_empty() else _home_spot()
			main.traffic.send(c, _go({"a": lane.a, "b": lane.b, "d": lane.out}, to), lane.out, to.d)
			state = "drive"
		"drive":
			if c.segs.is_empty(): _arrive_on_foot()     # it was stuck for too long and has left the streets
			elif CityService.job.is_empty(): _return()
			elif c.arrived:
				state = "work"
				t = WORK
				_step_out()
		"work":
			crew.position.y = Relief.rise(crew.position.x, crew.position.z) + 0.12 + absf(sin(t * 5.0)) * 0.1
			if t > 0: return
			crew.visible = false
			CityService.solve()
			_return()
		"back":
			if c.segs.is_empty(): _park()
			elif c.arrived and t <= 0:
				t = 0.15
				waits += t
				_lay(lane["in"], -1)
				if _clear() and main.traffic.room_ahead(c, 1.2):
					waits = 0.0
					state = "in"
					free = true
					s = 0.0
		"in":
			_slide(dt, true)
			if s >= out.cum[-1]:
				trips += 1
				_park()

func _arrive_on_foot() -> void:
	CityService.solve()
	_park()

func _go(from: Dictionary, to: Dictionary) -> Array[Traffic.Way]: return main.traffic.plan(from, to) if not to.is_empty() else [] as Array[Traffic.Way]

func _return() -> void:
	var at := {"a": c.segs[c.si].a, "b": c.segs[c.si].b, "d": c.d, "way": c.segs[c.si]}
	if c.segs[c.si].node != "":           # on a crossing: decide in the next street
		return
	var way := _go(at, _home_spot())
	if way.is_empty():
		_park()
		return
	state = "back"
	waits = 0.0
	t = 0.0
	main.traffic.send(c, way, at.d, lane["in"])

func _slide(dt: float, inward: bool) -> void:
	s = minf(s + PACE * dt, out.cum[-1])
	var at := out.cum[-1] - s if inward else s
	var p := out.at(at)
	var f := out.at(at + 0.4) - out.at(at - 0.4)
	f.y = 0
	c.told = false                        # placed from here, not by traffic.gd
	c.pos = Vector2(p.x, p.z)
	c.ry = atan2(f.x, f.z)
	node.transform = Relief.ride(Transform3D(Basis(Vector3.UP, c.ry).scaled(Vector3.ONE * Glide.SCALE), p))
	if inward and out.cum[-1] - at > 4.0 and not c.segs.is_empty(): main.traffic.let_out(c)

## The crew gets off on the side of the pavement and looks at the sight.
func _step_out() -> void:
	var h: Dictionary = Game.site(CityService.job.site)
	var side := Vector2(-cos(c.ry), sin(c.ry))        # the right-hand side of the vehicle
	var p := c.pos + side * 1.9
	crew.position = Relief.up(Vector3(p.x, 0.12, p.y))
	crew.rotation.y = atan2(h.x - p.x, h.z - p.y)
	crew.visible = true

## Smoke, dust or sweat where something is wrong; water, plaster or medals once the crew is at it.
func _trouble(dt: float) -> void:
	puff -= dt
	if puff > 0 or CityService.job.is_empty(): return
	puff = 0.35
	var h: Dictionary = Game.site(CityService.job.site)
	var k := Game.city
	var at := Vector3(h.x, 1.2, h.z)
	if state == "work":
		at = Vector3(crew.position.x, 1.3, crew.position.z)
		var to := (Vector3(h.x, 1.6, h.z) - at).limit_length(5.0)
		for i in 5: main.fx.throw(at, at + to + Vector3(randf() - 0.5, randf() - 0.2, randf() - 0.5) * 1.2, HELP[k][i % HELP[k].size()], 0.7, 0.17)
	else: main.fx.burst(at, 5, SMOKE[k], {"w": 1.6, "speed": 1.2, "up": 1.6, "spread": 0.3, "life": 2.2, "size": 0.5 if k == "kyoto" else 0.24, "g": -0.5, "puff": k == "kyoto"})

func show_legs(clock: float) -> void:
	if legs.is_empty(): return
	var a := int(clock * 5) % 2 if c.v > 0.3 or free else 0
	legs[0].visible = a == 0
	legs[1].visible = a == 1

func place_at(from: Vector3, dir: Vector3) -> bool:
	return on() and AABB(Vector3(-4.2, 0, -3), Vector3(8.4, 5, 6)).intersects_ray(inv * (from - Vector3.UP * Ground.at(tr.origin.x, tr.origin.z)), inv.basis * dir) != null

func height() -> float: return HEIGHTS[maxi(0, look)]
