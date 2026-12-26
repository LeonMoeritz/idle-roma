class_name Transit extends Node3D
## The main station, the airport and the underground car park: their buildings, the trains and the plane that come and go
## (the cars of the car park are in parking.gd).
## Everything is described in data/<city>.json under "transit"; cities without that list simply have none.

const TRACKS := [0.0, -5.0, 5.0]   # the platforms, in the order they come into use
const FAR := -210.0                # where trains appear and vanish, down the line
const STOP := -0.8                 # where the front of a train halts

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

## A train on a line that goes through the town and out again at the other end (scripts/rail.gd has track, journey and vehicles).
class Through:
	var there: Rail.Track           # the way it drives; on a single track one train takes it, the next one the way back
	var back: Rail.Track
	var stop: Vector3               # the middle of the platform, on its track
	var train: Rail.Convoy
	var other: Rail.Convoy          # the same with the engine at the end
	var run: Rail.Run
	var x := 0.0                    # its track, metres beside the middle of the line
	var t := 0.0                    # seconds since it set off; below zero = still waiting
	var trip: Tourism.Trip          # those who get off here

class Barrier:
	var arm: MeshInstance3D
	var z := 0.0                    # the crossing it belongs to
	var side := 1.0
	var up := 1.0
	var turn := 0.0                 # which way the arm points: 0 = towards +z

class Train:
	var track: Rail.Track           # from far away to the buffers
	var train: Rail.Convoy
	var run: Rail.Run
	var x := 0.0
	var t := 0.0                    # as above
	var trip: Tourism.Trip

	## Where its front will be in so many seconds, in metres before (+) or behind the halt. It goes back the way it came.
	func ahead(soon := 0.0) -> float:
		var s := run.front(t + soon) - run.halt
		return -s if t + soon > run.arrives() else s

var main: Main
var mat: ShaderMaterial
var places := {}
var trains: Array[Train] = []
var planes: Array[MeshInstance3D] = []
var plane: MeshInstance3D
var tug: MeshInstance3D           # pushes it back
var trip: Tourism.Trip             # those who get off the plane
var stairs: MeshInstance3D         # at its door while it stands there
var clock := 0.0
var rest := 4.0
var line := {}                     # the line through the town, empty in cities with a terminus
var runs: Array[Through] = []
var meet: Array[Through] = []       # the two trains that meet in the hall over the street (Berlin), one from each end
var crossing := {}                 # where the tracks of a terminus cross the ring avenue: "from" and "to" metres behind the station, "gates"
var barriers: Array[Barrier] = []
var growing := false               # one of the buildings, right now
var closed := {}                   # crossing -> a train is near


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
		elif d.has("rail"): _lay_viaduct(p)
		elif d.kind == "train":
			for i in TRACKS.size():
				var q := Train.new()
				q.x = TRACKS[i]
				q.track = Rail.Track.new(PackedVector3Array([p.tr * Vector3(q.x, Rail.TOP, FAR), p.tr * Vector3(q.x, Rail.TOP, 4)]))
				q.train = Rail.convoy(_part, i, i % 2 == 1)
				q.run = Rail.Run.new(15.0, 8.5, 10.0)
				q.run.halt = STOP - FAR
				q.t = -1.0 - i * 5.0
				trains.append(q)
			crossing = Game.data.around.get("rails", {})
			_lay_crossing()
		elif d.kind == "plane":
			for i in 3: planes.append(_part("plane%d" % i))
			tug = _part("push")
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

func _arrive_terminus(p: Place, q: Train, i: int) -> void:
	var side := (1.0 if randf() < 0.5 else -1.0) if q.x == 0 else -signf(q.x)
	var doors: Array[Vector3] = []
	for d in q.train.ways_out(): if d < _platform(p): doors.append(Vector3(q.x + side * 0.7, FLOOR, STOP - d))
	var beside := q.x + side * 1.75
	q.trip = Game.tourism.arrive("train", "train%d" % i, _off_train(p, doors, Vector3(beside, 0, INF), Vector3(beside, FLOOR, 0.8)))

## How long the platforms are: they grow with the station (`long` in buildTermini(), tools/web/js/transit.js)
func _platform(p: Place) -> float: return 12.0 + p.look

## The line through the town: the platform lies between the track and the house
func _arrive_line(p: Place, q: Through) -> void:
	var inv := p.tr.affine_inverse()
	var track: float = (inv * q.stop).z
	var doors: Array[Vector3] = []
	for d in q.train.ways_out():
		var at := inv * q.there.at(q.run.halt - d)
		if absf(at.x) < 8.0: doors.append(Vector3(at.x, FLOOR, track + 1.45))
	q.trip = Game.tourism.arrive("train", "train", _off_train(p, doors, Vector3(INF, 0, track + 2.6), Vector3(Doors._middle(p.d, p.look), FLOOR, 6.3)))

## The hall over the street: the platform lies between the two tracks, its stairs in the middle go down behind the front (HBF in tools/web/js/viaduct.js)
func _arrive_island(p: Place, q: Through, i: int) -> void:
	var inv := p.tr.affine_inverse()
	var beside: float = (inv * q.stop).z
	var edge := signf(beside + 2.0)                 # on which side of the platform it stands
	var floor_: float = p.d.rail.floor
	var ways: Array[PackedVector4Array] = []
	for d in q.train.ways_out():
		var at := inv * q.there.at(q.run.halt - d)
		if absf(at.x) > 11.0: continue
		var to := signf(at.x) if absf(at.x) > 0.5 else edge
		ways.append(_ways(p, [Vector3(at.x, floor_, beside - edge * 0.7), Vector3(at.x, floor_, -2.0 + edge * 0.85), Vector3(to * 3.3, floor_, -2.0 + edge * 0.3), Vector3(to * 1.3, floor_ - 1.6, -2.0 + edge * 0.3)]))
	q.trip = Game.tourism.arrive("train", "train%d" % i, ways)

## Down the stairs, across the apron and in at the back of the terminal; it grows with its stars (W in buildAirport(), tools/web/js/transit.js)
const HATCH := Vector3(0.65, 1.0, -1.9)       # the door of the plane, seen from its stand
func _arrive_plane(p: Place) -> void:
	var door := Vector3(Flight.STAND.x, 0, Flight.STAND.y) + HATCH
	var length: int = Doors.TERMINAL[-1 if Game.city == "shanghai" else clampi(p.look, 1, 6) - 1]      # Shanghai's changes its look, not its size
	var into := Vector3(-length / 2.0 + 2.0, 0.17, 3.6)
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
		elif p.d.has("rail"): _run_viaduct(p, dt)
		elif p.d.kind == "train": _run_trains(p, dt)
		elif p.d.kind == "plane": _fly(p, dt)

func _lay_line(d: Dictionary) -> void:
	line = d.line
	for i in line.tracks.size():
		var q := Through.new()
		q.x = line.tracks[i]
		q.stop = Vector3(line.x + q.x, 0.31 + Relief.rise(line.x, line.stop), line.stop)
		var a := Vector3(q.stop.x, q.stop.y, line.portals[0] - 34)
		var b := Vector3(q.stop.x, q.stop.y, line.portals[1] + 34)
		q.there = Rail.Track.new(PackedVector3Array([a, b]))
		q.back = Rail.Track.new(PackedVector3Array([b, a]))
		q.train = Rail.convoy(_part, i)
		q.other = Rail.convoy(_part, i, true)
		q.run = Rail.Run.new(12.0, 7.0, 8.5)
		q.t = -2.0
		runs.append(q)
	for c in line.cross: closed[c] = false
	for g in line.gates:
		var b := Barrier.new()
		b.side = 1.0 if g[2] == 0 else -1.0
		b.z = line.cross.reduce(func(m, c): return c if absf(c - g[1]) < absf(m - g[1]) else m)
		b.turn = 0.0 if b.side > 0 else PI
		_put_barrier(b, Vector2(g[0], g[1]), 0.0)

## One track goes through the whole town and has two only in the hall: trains set off from both ends so that they are there at the same moment,
## and each then has the way free that the other one came. Every pair is of another kind, if the city has several.
func _lay_viaduct(p: Place) -> void:
	for i in 2:
		var q := Through.new()
		var pts := PackedVector3Array()
		for v in p.d.rail.tracks[i]: pts.append(Vector3(v[0], p.d.rail.top, v[1]))
		q.there = Rail.Track.new(pts)
		q.stop = q.there.at(q.there.near(Vector3(p.d.x, p.d.rail.top, p.d.z - 2.0)))
		q.train = Rail.convoy(_part, i)
		q.other = Rail.convoy(_part, i + 1)
		q.run = Rail.Run.new(13.0, 8.0, 9.5)
		meet.append(q)
	_pair(p, 1.0)

func _pair(p: Place, rest_: float) -> void:
	var stay := 9.0 + randf() * 4 if p.look >= 1 else 0.0
	for q in meet:
		if randf() < 0.5:
			var train := q.train
			q.train = q.other
			q.other = train
		q.run.dwell = stay
		q.run.halt = q.there.near(q.stop) + q.train.long / 2
		q.trip = null
	var first := maxf(meet[0].run.arrives(), meet[1].run.arrives())
	for q in meet: q.t = -rest_ - (first - q.run.arrives())

func _run_viaduct(p: Place, dt: float) -> void:
	for i in meet.size():
		var q := meet[i]
		q.t += dt
		var front := q.run.front(q.t)
		if q.t >= 0 and not q.trip and q.run.stands(q.t): _arrive_island(p, q, i)
		_stand(q.train, q.run, q.t, _busy(q.trip), dt)
		q.train.show(q.t >= 0 and front < q.there.length + 2)
		if q.train.shown: q.train.place(q.there, front)
	if meet.all(func(q): return q.t > 0 and not q.train.shown): _pair(p, 2.0 + randf() * 4 + (6 - maxi(p.look, 0)) * 3)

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

## Its doors are open while it stands, and it does not leave before everybody is off.
func _stand(train: Rail.Convoy, run: Rail.Run, t: float, busy: bool, dt: float) -> void:
	if busy and run.dwell > 0 and t > run.leaves() - 2.6 and t < run.leaves() - 1.6: run.dwell += dt
	train.doors(run.stands(t) and t > run.arrives() + 0.6 and t < run.leaves() - 1.6, dt)

func _run_line(p: Place, dt: float) -> void:
	for c in closed: closed[c] = false
	for q in runs:
		if q.t < 0 and q.t + dt >= 0:
			q.run.dwell = 8.0 + randf() * 4 if p.look >= 1 else 0.0
			q.run.halt = q.there.near(q.stop) + q.train.long / 2
			q.trip = null
		q.t += dt
		if q.t >= 0 and not q.trip and q.run.stands(q.t): _arrive_line(p, q)
		_stand(q.train, q.run, q.t, _busy(q.trip), dt)
		if q.t > 0 and q.run.front(q.t) > q.there.length + 2:      # a single track: the next one comes the other way
			q.t = -(1.5 + randf() * 4 + (6 - maxi(p.look, 0)) * 3)
			q.train.show(false)
			var way := q.there
			q.there = q.back
			q.back = way
			if randf() < 0.5:
				var train := q.train
				q.train = q.other
				q.other = train
			q.run.halt = q.there.near(q.stop) + q.train.long / 2
		q.train.show(q.t >= 0)
		if q.t >= 0: q.train.place(q.there, q.run.front(q.t))
		if q.t < -8: continue
		for c in closed:                              # the barriers go down in time for everybody to get off the track
			var at := q.there.near(Vector3(q.stop.x, q.stop.y, c))
			for k in 17:
				var f := q.run.front(q.t + k * 0.5)
				if q.t + k * 0.5 >= 0 and f > at - 5 and f - q.train.long < at + 5: closed[c] = true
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
		if q.t < 0: continue
		for c in q.train.cars:
			var at := c.node.transform.affine_inverse() * Vector3(x, c.node.position.y, z)
			if absf(at.x) < 1.2 + half and absf(at.z) < c.long / 2 + 0.3: return true
	return false

## One platform in use at the start, all three from two stars on; the breaks between trains get shorter.
func _run_trains(p: Place, dt: float) -> void:
	for i in trains.size():
		var q := trains[i]
		if q.t < 0 and q.t + dt >= 0:
			if p.look <= i:
				q.t = -2.0
				continue
			q.run.dwell = 9.0 + randf() * 5
			q.trip = null
		q.t += dt
		if q.t >= 0 and not q.trip and q.run.stands(q.t): _arrive_terminus(p, q, i)
		_stand(q.train, q.run, q.t, _busy(q.trip), dt)
		if q.t > q.run.leaves() and q.run.halt + q.ahead() < 0: q.t = -(1.5 + randf() * 4 + (6 - p.look) * 3)
		q.train.show(q.t >= 0)
		if q.t >= 0: q.train.place(q.track, q.run.halt + q.ahead())
	if crossing.is_empty(): return
	var near := trains.any(_nears)
	for b in barriers: _move_barrier(b, near, dt)

## Is it on the crossing, or will it be before the barriers are down?
func _nears(q: Train) -> bool:
	for k in 6:
		var front := STOP + q.ahead(k * 0.5)
		if q.t + k * 0.5 >= 0 and front > -crossing.to - 1 and front - q.train.long < -crossing.from + 1: return true
	return false

## How many seconds the plane is into its round, -1 = none is there.
func second() -> float: return clock if plane else -1.0

## The plane's round (scripts/flight.gd): lands, rolls to its stand, waits until everybody is off, is pushed back and takes off.
func _fly(p: Place, dt: float) -> void:
	var ground := p.tr * Transform3D(Basis(), Vector3(0, 0.12, 0))
	if tug.visible != (p.look > 0) or (tug.visible and tug.position == Vector3.ZERO):
		tug.visible = p.look > 0
		tug.transform = ground * Flight.tug(0)
	if not plane:
		rest -= dt
		if rest > 0 or p.look < 1: return
		plane = planes.pick_random()
		clock = 0
	var before := clock
	clock += dt
	if clock > Flight.leaves - 1.0 and before < Flight.leaves and _busy(trip): clock = minf(before, Flight.leaves - 1.0)
	if before < Flight.arrived and clock >= Flight.arrived: _arrive_plane(p)
	if stairs: stairs.visible = clock >= Flight.arrived and clock < Flight.leaves
	if clock >= Flight.length:
		plane.visible = false
		plane = null
		rest = 2.0 + randf() * 4 + (6 - p.look) * 5   # more stars, more flights
		return
	var at := ground * Flight.pose(clock)
	if clock >= Flight.tug_from: tug.transform = ground * Flight.tug(clock)
	var s := maxf(0.001, smoothstep(0.33, 0.56, at.origin.distance_to(main.camera.eye.position) / main.camera.now.dist)) if at.origin.y > p.tr.origin.y + 3 else 1.0   # never right in front of the camera
	plane.transform = at.scaled_local(Vector3.ONE * s)
	plane.visible = s > 0.01
