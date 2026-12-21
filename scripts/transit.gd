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
	var node := Node3D.new()        # stands in the middle of the plot, so it can grow out of the ground
	var body := MeshInstance3D.new()
	var look := -2
	var pop := 1.0
	var tr: Transform3D             # from the building's own frame to the city

class Train:
	var node: MeshInstance3D
	var x := 0.0
	var state := "gone"             # gone, in, wait, out
	var t := 0.0

var main: Node3D
var mat: Material
var places := {}
var trains: Array[Train] = []
var planes: Array[MeshInstance3D] = []
var plane: MeshInstance3D
var phase := 0
var clock := 0.0
var rest := 4.0

func setup(material: Material) -> void:
	mat = material
	for d in Game.data.get("transit", []):
		var p := Place.new()
		p.id = d.id
		p.d = d
		p.tr = Transform3D(Basis(Vector3.UP, d.ry), Vector3(d.x, 0, d.z))
		p.node.position = Vector3(d.cx, 0, d.cz)
		p.body.position = -p.node.position
		p.body.material_override = mat
		p.node.add_child(p.body)
		add_child(p.node)
		places[p.id] = p
		if d.kind == "train":
			for i in TRACKS.size():
				var q := Train.new()
				q.node = _part("train")
				q.x = TRACKS[i]
				q.t = 1.0 + i * 5.0
				trains.append(q)
		elif d.kind == "plane":
			for i in 3: planes.append(_part("plane%d" % i))
	refresh()

func _part(model: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Game.res(model)
	m.material_override = mat
	m.visible = false
	add_child(m)
	return m

## 0 = the empty site, 1 = open without a star, 6 = five stars.
func level(id: String) -> int: return main.preview + 1 if main.preview else Game.transit_level(id)

func refresh(id := "") -> void:
	for k in places:
		var p: Place = places[k]
		var l := level(k)
		if p.look == l: continue
		p.look = l
		p.body.mesh = Game.res("%s_%s" % [k, "site" if l == 0 else str(l - 1)])
		if k == id: p.pop = -0.6

func height(id: String) -> float: return places[id].d.tall[places[id].look]

## Which of them is under a tap.
func place_at(from: Vector3, dir: Vector3) -> String:
	for id in places:
		var p: Place = places[id]
		var inv := Transform3D(Basis(Vector3.UP, p.d.ry), Game.lift(p.node.position)).affine_inverse()
		if AABB(Vector3(-p.d.w / 2, 0, -p.d.d / 2), Vector3(p.d.w, 5, p.d.d)).intersects_ray(inv * from, inv.basis * dir) != null: return id
	return ""

func update(dt: float) -> void:
	for id in places:
		var p: Place = places[id]
		if p.pop < 1:
			p.pop = minf(1, p.pop + dt * 2.2)
			var u := maxf(0, p.pop)
			var w := sin(u * PI * 3) * (1 - u) * 0.12
			p.node.scale = Vector3(1 - w * 0.5, (1 + w) * (0.05 + (p.pop + 0.6) / 0.6 * 0.95 if p.pop < 0 else 1.0), 1 - w * 0.5)
		if p.d.kind == "train": _run_trains(p, dt)
		elif p.d.kind == "plane": _fly(p, dt)

## One platform in use at the start, all three from two stars on; the breaks between trains get shorter.
func _run_trains(p: Place, dt: float) -> void:
	for i in trains.size():
		var q := trains[i]
		q.t -= dt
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
				"wait":
					q.state = "out"
					q.t = 9.0
				"out":
					q.state = "gone"
					q.t = 3.0 + randf() * 5 + (6 - p.look) * 3
		var u := q.t / 9.0          # 1 far away, 0 at the platform; the other way round when leaving
		var z := STOP
		if q.state == "in": z = lerpf(STOP, FAR, u * u)
		elif q.state == "out": z = lerpf(STOP, FAR, (1 - u) * (1 - u))
		q.node.visible = q.state != "gone"
		if q.node.visible: q.node.transform = p.tr * Transform3D(Basis(), Vector3(q.x, 0.06, z))

# The plane's round: lands, rolls to its stand, waits, turns, rolls back and takes off.
# [seconds, from, to, nose from, nose to, ease]; nose = angle in the airport's frame, 0 looks along +z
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
	clock += dt
	if clock >= ROUND[phase][0]:
		clock -= ROUND[phase][0]
		phase += 1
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
	var s := maxf(0.001, smoothstep(0.33, 0.56, pos.distance_to(main.eye.position) / main.cam.dist)) if at.y > 3 else 1.0   # never right in front of the camera
	plane.transform = Transform3D(Basis(Vector3.UP, p.d.ry + lerpf(q[3], q[4], turn)) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3.ONE * s), pos)
	plane.visible = s > 0.01
