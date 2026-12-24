class_name Transit extends Node3D
## The main station, the airport and the underground car park: their buildings, the trains and the plane that come and go
## (the cars of the car park are in parking.gd).
## Everything is described in data/<city>.json under "transit"; cities without that list simply have none.

const TRACKS := [0.0, -5.0, 5.0]   # the platforms, in the order they come into use
const FAR := -230.0                # where trains appear and vanish, down the line
const STOP := -0.8                 # where the first car halts
const RUNWAY := 27.0               # all in the airport's own frame
const STAND := Vector2(-31, 10.6)

class Place:
	var id := ""
	var d: Dictionary
	var node := Node3D.new()        # stands in the middle of the plot
	var mat := ShaderMaterial.new() # its own, so it can grow out of the ground
	var body := MeshInstance3D.new()
	var look := -2
	var pop := 1.0
	var flow: Node3D                # what moves on the water
	var tr: Transform3D             # from the building's own frame to the city

## A train that runs through the whole town, on a line with a tunnel at each end.
class Through:
	var node: MeshInstance3D
	var x := 0.0
	var dir := 1.0                  # 1 = towards +z
	var t := 0.0                    # seconds since it set off inside the mountain; below zero = still waiting
	var dwell := 0.0                # how long it stands at the platform, 0 = runs through
	var trip: Tourism.Trip          # those who get off here

class Barrier:
	var arm: MeshInstance3D
	var z := 0.0                    # the crossing it belongs to
	var side := 1.0
	var up := 1.0
	var turn := 0.0                 # which way the arm points: 0 = towards +z

class Train:
	var node: MeshInstance3D
	var x := 0.0
	var state := "gone"             # gone, in, wait, out
	var t := 0.0
	var trip: Tourism.Trip          # those who get off here

var main: Main
var mat: ShaderMaterial
var places := {}
var trains: Array[Train] = []
var planes: Array[MeshInstance3D] = []
var plane: MeshInstance3D
var phase := 0
var trip: Tourism.Trip             # those who get off the plane
var stairs: MeshInstance3D         # at its door while it stands there
var clock := 0.0
var rest := 4.0
var line := {}                     # the line through the town, empty in cities with a terminus
var runs: Array[Through] = []
var crossing := {}                 # where the tracks of a terminus cross the ring avenue: "from" and "to" metres behind the station, "gates"
var barriers: Array[Barrier] = []
var growing := false               # one of the buildings, right now
var closed := {}                   # crossing -> a train is near

const PACE := 12.0
const BRAKE := 2.4
const LONG := 15.4

func setup(material: ShaderMaterial) -> void:
	mat = material
	for d in Game.data.get("transit", []):
		var p := Place.new()
		p.id = d.id
		p.d = d
		p.tr = Transform3D(Basis(Vector3.UP, d.ry), Vector3(d.x, 0, d.z))
		p.node.position = Vector3(d.cx, Relief.rise(d.x, d.z), d.cz)
		p.body.position = -Vector3(d.cx, 0, d.cz)
		p.mat.shader = mat.shader
		p.body.material_override = p.mat
		Plate.still(p.body)
		p.node.add_child(p.body)
		add_child(p.node)
		places[p.id] = p
		if d.has("flow"):
			p.flow = Node3D.new()
			p.flow.transform = Relief.lift(p.tr)
			add_child(p.flow)
		if d.has("line"): _lay_line(d)
		elif d.kind == "train":
			for i in TRACKS.size():
				var q := Train.new()
				q.node = _part("train")
				q.x = TRACKS[i]
				q.t = 1.0 + i * 5.0
				trains.append(q)
			crossing = Game.data.around.get("rails", {})
			_lay_crossing()
		elif d.kind == "plane":
			for i in 3: planes.append(_part("plane%d" % i))
	for id in places: if places[id].d.kind in ["train", "plane"]: main.people.carriers.append(places[id].d.kind)
	refresh()

# ---- the tourists on board ----
const FLOOR := 0.69                # as high as a platform

## The ways from the doors of a train over the platform beside it into the building, in the frame of the station; x and z = the middle of the train,
## at = where along it the doors are, over = how far to the side the platform is walked on, wall = where the building begins.
func _off_train(p: Place, doors: Array[Vector3], over: Vector3, wall: Vector3) -> Array[PackedVector4Array]:
	var out: Array[PackedVector4Array] = []
	for at in doors:
		var beside := Vector3(at.x if over.x == INF else over.x, FLOOR, at.z if over.z == INF else over.z)
		var last := Vector3(beside.x if over.x != INF else wall.x, FLOOR, beside.z if over.z != INF else wall.z)
		out.append(_ways(p, [at, beside, last, wall]))
	return out

## The last point is behind the wall: from there on they are indoors, until they come out of the front door (scripts/doors.gd).
func _ways(p: Place, pts: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in pts.size():
		var v: Vector3 = p.tr * (pts[i] as Vector3)
		out.append(Vector4(v.x, pts[i].y, v.z, 1.0 if i == pts.size() - 1 else 0.0))
	return out

func _busy(q: Tourism.Trip) -> bool: return q != null and main.people.alighting(q)

## Three doors in each train, one in the middle of every car
func _arrive_terminus(p: Place, q: Train, i: int) -> void:
	var side := (1.0 if randf() < 0.5 else -1.0) if q.x == 0 else -signf(q.x)
	var doors: Array[Vector3] = []
	for k in 3: doors.append(Vector3(q.x + side * 0.7, FLOOR, STOP - 2.4 - 5.1 * k))
	var beside := q.x + side * 1.75
	q.trip = Game.tourism.arrive("train", "train%d" % i, _off_train(p, doors, Vector3(beside, 0, INF), Vector3(beside, FLOOR, 0.8)))

## The line through the town: the platform lies between the track and the house
func _arrive_line(p: Place, q: Through) -> void:
	var track: float = (p.tr.affine_inverse() * Vector3(q.x, 0, line.stop)).z
	var doors: Array[Vector3] = []
	for k in [-1, 0, 1]: doors.append(Vector3(k * 5.1, FLOOR, track + 1.45))
	q.trip = Game.tourism.arrive("train", "train", _off_train(p, doors, Vector3(INF, 0, track + 2.6), Vector3(Doors._middle(p.d, p.look), FLOOR, 6.3)))

## Down the stairs, across the apron and in at the back of the terminal; it grows with its stars (W in buildAirport(), tools/web/js/transit.js)
const TERMINAL := [12, 17, 22, 27, 32, 35]
const HATCH := Vector3(0.65, 1.0, -1.9)       # the door of the plane, seen from its stand
func _arrive_plane(p: Place) -> void:
	var door := Vector3(STAND.x, 0, STAND.y) + HATCH
	var into := Vector3(-TERMINAL[clampi(p.look, 1, 6) - 1] / 2.0 + 2.0, 0.17, 3.6)
	var ways: Array[PackedVector4Array] = [_ways(p, [door, door + Vector3(1.7, 0.17 - HATCH.y, 0), Vector3(into.x - 2.5, 0.17, 5.6), Vector3(into.x, 0.17, 5.4), into])]
	trip = Game.tourism.arrive("plane", "plane", ways)
	if not stairs: _make_stairs()
	stairs.transform = p.tr * Transform3D(Basis(), door)

func _make_stairs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5: main.people._block(st, Vector3(0.1 + i * 0.34, -0.09 - i * 0.17, 0), Vector3(0.36, 0.1, 0.8), Color("#dfe6ec"))
	for z in [-0.42, 0.42]:
		for i in 5: main.people._block(st, Vector3(0.1 + i * 0.34, 0.12 - i * 0.17, z), Vector3(0.35, 0.36, 0.05), Color("#f4f7f9") if i % 2 else Color("#e9eef2"))
	for x in [0.35, 1.2]: main.people._block(st, Vector3(x, -0.5 - x * 0.25, 0), Vector3(0.12, 0.75 - x * 0.45, 0.6), Color("#4a5566"))
	st.generate_normals()
	stairs = MeshInstance3D.new()
	stairs.mesh = st.commit()
	stairs.material_override = mat
	Sunlight.moves(stairs)
	add_child(stairs)

func _part(model: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Game.res(model)
	m.material_override = mat
	m.visible = false
	Sunlight.moves(m)
	add_child(m)
	return m

## Which model it has, see Economy.transit_look(): 0 = the empty site, 1 = open without a star, 6 = five stars.
func level(id: String) -> int: return main.preview + 1 if main.preview else Economy.transit_look(id)

func refresh(id := "") -> void:
	for k in places:
		var p: Place = places[k]
		var l := level(k)
		if p.look == l: continue
		p.look = l
		p.body.mesh = _on_slope(p, Game.res("%s_%s" % [k, "site" if l == 0 else str(l - 1)]))
		main.sunlight.stale = true
		if p.flow: main.extras.set_spin(k, p.flow, p.d.flow[l], l)
		elif k == id: p.pop = -0.6     # a mountain does not grow out of the ground

## The car park in the mountain is level, but the pavement before it climbs: its forecourt and paving go up with the ground.
## Everything flat in front of the building (GARAGE in tools/web/js/gastein.js: its front is at 2.7).
func _on_slope(p: Place, m: Mesh) -> Mesh:
	if not Relief.on or not m or not p.d.get("ramp", {}).has("house"): return m
	var base := Relief.rise(p.d.x, p.d.z)
	var inv := p.tr.affine_inverse()
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): if v[i].y < 0.16 and (inv * v[i]).z > 2.71: v[i].y += Relief.rise(v[i].x, v[i].z) - base
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out

## Spray where the water falls into the pool.
func sprays() -> Array:
	var out := []
	for id in places:
		if places[id].flow: out.append_array(places[id].d.sprays[places[id].look])
	return out

func height(id: String) -> float: return places[id].d.tall[places[id].look]

## Which of them is under a tap.
func place_at(from: Vector3, dir: Vector3) -> String:
	for id in places:
		var p: Place = places[id]
		var inv := Transform3D(Basis(Vector3.UP, p.d.ry), p.node.position + Vector3.UP * Ground.at(p.node.position.x, p.node.position.z)).affine_inverse()
		if AABB(Vector3(-p.d.w / 2, 0, -p.d.d / 2), Vector3(p.d.w, maxf(5, height(id)) if p.d.kind == "parking" else 5.0, p.d.d)).intersects_ray(inv * from, inv.basis * dir) != null: return id
	return ""

func update(dt: float) -> void:
	growing = false
	for id in places:
		var p: Place = places[id]
		if p.pop < 1:
			growing = true
			p.pop = minf(1, p.pop + dt * 2.2)
			var w := Main.wobble(p.pop)
			p.mat.set_shader_parameter("squash", Vector4(w.x, w.y, p.d.cx, p.d.cz))
		if p.d.has("line"): _run_line(p, dt)
		elif p.d.kind == "train": _run_trains(p, dt)
		elif p.d.kind == "plane": _fly(p, dt)

func _lay_line(d: Dictionary) -> void:
	line = d.line
	for i in line.tracks.size():
		var q := Through.new()
		q.node = _part("train")
		q.x = line.x + line.tracks[i]
		q.t = -2.0
		runs.append(q)
	for c in line.cross: closed[c] = false
	for g in line.gates:
		var b := Barrier.new()
		b.side = 1.0 if g[2] == 0 else -1.0
		b.z = line.cross.reduce(func(m, c): return c if absf(c - g[1]) < absf(m - g[1]) else m)
		b.turn = 0.0 if b.side > 0 else PI
		_put_barrier(b, Vector2(g[0], g[1]), 0.0)

## The tracks of a terminus go over the ring avenue, on which nobody drives: only the barriers know about it (level_crossing() in tools/outskirts.py).
func _lay_crossing() -> void:
	for g in crossing.get("gates", []):
		var b := Barrier.new()
		b.turn = g[2]
		_put_barrier(b, Vector2(g[0], g[1]), b.turn)

func _put_barrier(b: Barrier, at: Vector2, turn: float) -> void:
	var post := _part("barrier_post")
	post.position = Vector3(at.x, 0.05, at.y)
	post.rotation.y = turn
	post.visible = true
	b.arm = _part("barrier_arm")
	b.arm.visible = true
	b.arm.position = Vector3(at.x, 1.15, at.y)
	barriers.append(b)

func _move_barrier(b: Barrier, shut_: bool, dt: float) -> void:
	b.up = move_toward(b.up, 0.0 if shut_ else 1.0, dt * (0.45 if shut_ else 0.7))
	b.arm.basis = Basis(Vector3.UP, b.turn) * Basis(Vector3.RIGHT, -1.35 * smoothstep(0, 1, b.up))

## Where the front of a train is, measured along its way from the middle of the platform, t seconds after it set off.
func _front(q: Through, t: float) -> float:
	var from: float = (line.portals[0] - line.stop if q.dir > 0 else line.stop - line.portals[1]) - 24.0
	if q.dwell <= 0: return from + PACE * t
	var slow := PACE * PACE / 2 / BRAKE
	var halt := LONG / 2
	var there: float = (halt - slow - from) / PACE       # when it starts to brake
	if t < there: return from + PACE * t
	t -= there
	var need := PACE / BRAKE
	if t < need: return halt - slow + PACE * t - BRAKE * t * t / 2
	t -= need + q.dwell
	if t < 0: return halt
	return halt + (BRAKE * t * t / 2 if t < need else slow + PACE * (t - need))

func _run_line(p: Place, dt: float) -> void:
	for c in closed: closed[c] = false
	for i in runs.size():
		var q := runs[i]
		if q.t < 0 and q.t + dt >= 0: q.dwell = 6.0 + randf() * 4 if p.look >= 1 else 0.0
		if q.t >= 0 and q.dwell > 0:
			var here := _front(q, q.t) == LONG / 2
			if here and not q.trip: _arrive_line(p, q)
			elif here and _busy(q.trip): q.dwell += dt
			elif not here: q.trip = null
		q.t += dt
		var s := _front(q, q.t)
		var end: float = (line.portals[1] - line.stop if q.dir > 0 else line.stop - line.portals[0]) + LONG + 2
		if s > end:                                   # a single track: the next one comes the other way
			q.t = -(2.5 + randf() * 4 + (6 - maxi(p.look, 0)) * 3)
			q.dir = -q.dir
			s = _front(q, q.t)
		q.node.visible = q.t >= 0
		if q.node.visible: q.node.transform = Transform3D(Basis(Vector3.UP, 0.0 if q.dir > 0 else PI), Vector3(q.x, 0.24 + Relief.rise(line.x, line.stop), line.stop + s * q.dir))
		if q.t < -8: continue
		for c in closed:                              # the barriers go down in time for everybody to get off the track
			var at: float = (c - line.stop) * q.dir
			for k in 17:
				var f := _front(q, q.t + k * 0.5)
				if q.t + k * 0.5 >= 0 and f > at - 5 and f - LONG < at + 5: closed[c] = true
	for b in barriers: _move_barrier(b, closed[b.z], dt)

## Is this on the track while the barriers are down?
func shut(x: float, z: float) -> bool:
	if line.is_empty() or absf(x - line.x) > 3.4: return false
	for c in closed: if closed[c] and absf(z - c) < 9: return true
	return false

## Behind the barrier already when it came down, but not on the rails yet: whoever goes on towards them has to stay where they are.
func before_rails(at: Vector3, dx: float) -> bool:
	return shut(at.x, at.z) and absf(at.x - line.x) > 2.1 and (line.x - at.x) * dx > 0

## Is something of this size in the way of a train right now? (only for the test in dev/simulation.gd)
func under_train(x: float, z: float, half: float) -> bool:
	for q in runs:
		var f := _front(q, q.t)
		var at: float = (z - line.stop) * q.dir
		if q.t >= 0 and absf(x - q.x) < 1.2 + half and at < f + 0.3 and at > f - LONG - 0.3: return true
	return false

## One platform in use at the start, all three from two stars on; the breaks between trains get shorter.
func _run_trains(p: Place, dt: float) -> void:
	for i in trains.size():
		var q := trains[i]
		q.t -= dt
		if q.t <= 0 and q.state == "wait" and _busy(q.trip): q.t = 0.5       # not before everybody is off
		if q.t <= 0:
			match q.state:
				"gone":
					if p.look > i:
						q.state = "in"
						q.t = 9.0
					else: q.t = 2.0
				"in":
					q.state = "wait"
					q.t = 7.0 + randf() * 5
					_arrive_terminus(p, q, i)
				"wait":
					q.state = "out"
					q.t = 9.0
				"out":
					q.state = "gone"
					q.t = 3.0 + randf() * 5 + (6 - p.look) * 3
		q.node.visible = q.state != "gone"
		if q.node.visible: q.node.transform = p.tr * Transform3D(Basis(), Vector3(q.x, 0.06, _along(q, 0)))
	if crossing.is_empty(): return
	var near := trains.any(_nears)
	for b in barriers: _move_barrier(b, near, dt)

## Where the front of a train will be in so many seconds, along the track (the city is at +z).
func _along(q: Train, soon: float) -> float:
	var t := q.t - soon
	var state := q.state
	if t < 0:                       # it will have gone on to what comes next
		if state == "in": return STOP
		if state != "wait": return FAR
		state = "out"
		t += 9.0
	var u := t / 9.0                # 1 far away, 0 at the platform; the other way round when leaving
	if state == "in": return lerpf(STOP, FAR, u * u)
	if state == "out": return lerpf(STOP, FAR, (1 - u) * (1 - u))
	return STOP if state == "wait" else FAR

## Is it on the crossing, or will it be before the barriers are down?
func _nears(q: Train) -> bool:
	for k in 6:
		var front := _along(q, k * 0.5)
		if front > -crossing.to - 1 and front - LONG < -crossing.from + 1: return true
	return false

# The plane's round: lands, rolls to its stand, waits, turns, rolls back and takes off.
# [seconds, from, to, nose from, nose to, ease]; nose = angle in the airport's frame, 0 looks along +z
const PARKED := 4                  # the part of it in which it stands
const ROUND := [
	[7.0, Vector3(250, 62, RUNWAY), Vector3(18, 0, RUNWAY), -PI / 2, -PI / 2, "land"],
	[4.5, Vector3(18, 0, RUNWAY), Vector3(-31, 0, RUNWAY), -PI / 2, -PI / 2, "brake"],
	[1.4, Vector3(-31, 0, RUNWAY), Vector3(-31, 0, RUNWAY), -PI / 2, -PI, ""],
	[4.0, Vector3(-31, 0, RUNWAY), Vector3(STAND.x, 0, STAND.y), -PI, -PI, "smooth"],
	[9.0, Vector3(STAND.x, 0, STAND.y), Vector3(STAND.x, 0, STAND.y), -PI, -PI, ""],
	[2.6, Vector3(STAND.x, 0, STAND.y), Vector3(STAND.x, 0, STAND.y), -PI, -TAU, ""],
	[4.0, Vector3(STAND.x, 0, STAND.y), Vector3(-31, 0, RUNWAY), 0.0, 0.0, "smooth"],
	[1.4, Vector3(-31, 0, RUNWAY), Vector3(-31, 0, RUNWAY), 0.0, PI / 2, ""],
	[3.6, Vector3(-31, 0, RUNWAY), Vector3(14, 0, RUNWAY), PI / 2, PI / 2, "speed"],
	[8.0, Vector3(14, 0, RUNWAY), Vector3(260, 70, RUNWAY), PI / 2, PI / 2, "climb"],
]

func _fly(p: Place, dt: float) -> void:
	if not plane:
		rest -= dt
		if rest > 0 or p.look < 1: return
		plane = planes.pick_random()
		phase = 0
		clock = 0
	if phase != PARKED or clock < ROUND[phase][0] - 1.0 or not _busy(trip): clock += dt
	if clock >= ROUND[phase][0]:
		clock -= ROUND[phase][0]
		phase += 1
		if phase == PARKED: _arrive_plane(p)
		if stairs: stairs.visible = phase == PARKED
		if phase == ROUND.size():
			plane.visible = false
			plane = null
			rest = 2.0 + randf() * 4 + (6 - p.look) * 5   # more stars, more flights
			return
	var q: Array = ROUND[phase]
	var u: float = clock / q[0]
	var turn := smoothstep(0, 1, u)
	var pitch := 0.0
	var at: Vector3
	match q[5]:
		"land":     # a long glide that flattens out just above the runway
			at = (q[1] as Vector3).lerp(q[2], u)
			at.y = q[1].y * (1 - u) * (1 - u)
			pitch = -0.1 * smoothstep(0.7, 0.95, u) * (1 - smoothstep(0.95, 1, u))
		"brake": at = (q[1] as Vector3).lerp(q[2], 1 - (1 - u) * (1 - u))
		"speed": at = (q[1] as Vector3).lerp(q[2], u * u)
		"climb":
			at = (q[1] as Vector3).lerp(q[2], u * 0.8 + u * u * 0.2)
			at.y = q[2].y * u * u
			pitch = -0.26 * smoothstep(0, 0.2, u)
		_: at = (q[1] as Vector3).lerp(q[2], turn)
	var pos := p.tr * (at + Vector3(0, 0.12, 0))
	var s := maxf(0.001, smoothstep(0.33, 0.56, pos.distance_to(main.camera.eye.position) / main.camera.now.dist)) if at.y > 3 else 1.0   # never right in front of the camera
	plane.transform = Transform3D(Basis(Vector3.UP, p.d.ry + lerpf(q[3], q[4], turn)) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3.ONE * s), pos)
	plane.visible = s > 0.01
