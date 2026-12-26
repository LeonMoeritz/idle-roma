class_name Flight
## One round of a plane at an airport, from the sky to its stand and back up: worked out once, step by step as a plane moves, and then
## only looked up (scripts/transit.gd). Everything is in the airport's own frame: the runway lies along x, the town is where z is below 0.
## What moves along the way is the point between the main wheels, for that is where a plane turns: they never slide sideways,
## and when the nose goes up, the tail comes down behind them. tools/fly.gd checks it all.

const STEP := 1.0 / 30
const RUNWAY := 27.0                  # its middle
const STAND := Vector2(-31, 10.6)     # where the middle of the model stands
const WHEELS := -0.6                  # the main wheels, behind the middle of the model (buildPlane() in tools/web/js/transit.js)
const TOUCH := 15.0                   # where they meet the ground
const LANDS := 24.0                   # metres per second
const GLIDE := 9.5                    # degrees: steep, but the town is small as well
const LIFTS := 17.0                   # so fast it raises its nose
const NOSE := 6.0                     # and so far, in degrees, before the tail would touch the runway

static var at := PackedVector3Array()        # the wheels
static var how := PackedVector3Array()       # heading (0 looks along +z), nose up, left wing up
static var tug_at := PackedVector3Array()    # the flat tug that pushes it back: its middle, and its heading in x
static var tug_how := PackedVector3Array()
static var tug_from := 0.0                   # when it leaves the place where it waits
static var arrived := 0.0                    # from when to when it stands at its stand
static var leaves := 0.0
static var let_go := 0.0                     # the tug has let go of it
static var length := 0.0

const TUG := 3.7                      # its middle, before the main wheels of the plane

var way := PackedVector3Array()
var turned := PackedVector3Array()
var p := Vector3.ZERO
var v := 0.0        # speed, backwards below 0
var heading := 0.0
var climb := 0.0    # of the way it goes
var nose := 0.0
var bank := 0.0

func _step(dt := STEP) -> void:
	p += Vector3(sin(heading) * cos(climb), sin(climb), cos(heading) * cos(climb)) * v * dt

func _note() -> void:
	way.append(p)
	turned.append(Vector3(heading, nose, bank))

## So far along a smooth turn, and how fast it turns there.
static func _ease(u: float) -> float: return smoothstep(0, 1, u)

## A quarter of a turn on the ground at the speed of v, to the side of `way`. Returns how far it leads.
func _quarter(way: float, secs: float, keep: bool) -> Vector3:
	var from := [p, heading]
	for i in range(1, roundi(secs / STEP) + 1):
		heading = from[1] + way * PI / 2 * _ease(i * STEP / secs)
		_step()
		if keep: _note()
	var far: Vector3 = p - from[0]
	if not keep:
		p = from[0]
		heading = from[1]
	return far

## Straight on for so many metres, with the speed going over into another one. No jerk at either end.
func _straight(far: float, to: float) -> void:
	var from := v
	var start := p
	var n := maxi(1, roundi(far / absf((from + to) / 2) / STEP))
	for i in range(1, n + 1):
		var u := float(i) / n
		v = lerpf(from, to, _ease(u))
		# the way that goes with this speed: the integral of the line above
		p = start + Vector3(sin(heading), 0, cos(heading)) * signf(from + to) * far * (from * u + (to - from) * (u * u * u - u * u * u * u / 2)) / ((from + to) / 2)
		_note()

func _wait(secs: float) -> void: for i in roundi(secs / STEP): _note()

static func _static_init() -> void: Flight.new()._round()

func _round() -> void:
	# the way in, worked out backwards from where the wheels touch
	p = Vector3(TOUCH, 0, RUNWAY)
	heading = -PI / 2
	var back := []
	for i in roundi(9.0 / STEP):
		var t := i * STEP
		v = LANDS + 3.0 * smoothstep(0, 3, t)
		climb = -deg_to_rad(GLIDE) * smoothstep(-0.25, 1.9, t)          # the last second it hardly sinks
		nose = deg_to_rad(lerpf(4.5, -1.5, smoothstep(0, 2.2, t)))
		var turn := 0.5 * (smoothstep(0.7, 1.7, t) - smoothstep(3.7, 4.9, t))      # comes round from the open country, for there may be towers behind the runway
		heading -= turn * STEP
		bank = -_lean(turn, v) + 0.02 * sin(t * 1.7) * smoothstep(0.6, 2, t)
		back.append([p, Vector3(heading, nose, bank)])
		p -= Vector3(sin(heading) * cos(climb), sin(climb), cos(heading) * cos(climb)) * v * STEP
	back.reverse()
	for q in back:
		way.append(q[0])
		turned.append(q[1])
	# rolls out, turns off the runway and comes to its stand
	p = Vector3(TOUCH, 0, RUNWAY)
	heading = -PI / 2
	climb = 0
	bank = 0
	v = 4.6
	var curve := _quarter(-1, 1.9, false)
	v = LANDS
	var first := way.size()
	_straight(TOUCH - (STAND.x - curve.x), 4.6)
	for i in range(first, way.size()):        # the nose comes down, and dips a little while it brakes
		var t := (i - first) * STEP
		turned[i].y = deg_to_rad(lerpf(4.5, -0.5, smoothstep(0.15, 1.3, t)) + 0.5 * smoothstep(1.8, 2.8, t))
	nose = 0
	_quarter(-1, 1.9, true)
	_straight(p.z - (STAND.y - WHEELS), 0.0)
	arrived = way.size() * STEP
	leaves = arrived + 9.0
	_wait(9.0)
	# is pushed back onto the runway, until it looks along it
	v = -3.2
	curve = _quarter(-1, 2.6, false)
	v = 0
	var far := RUNWAY - p.z - curve.z
	_straight(far * 0.5, -3.2)
	_straight(far * 0.5, -3.2)
	_quarter(-1, 2.6, true)
	_straight(3.0, 0.0)
	var free := way.size()
	let_go = free * STEP
	_wait(4.4)
	# and off
	var t := 0.0
	var up := -1.0       # since it has raised its nose, and since it is in the air
	var flies := -1.0
	while t < 14 and p.length() < 270:
		t += STEP
		v += STEP * (8.5 * smoothstep(0, 0.7, t) if v < 27 else 2.5)
		if v > LIFTS: up = maxf(up, 0) + STEP
		nose = deg_to_rad(NOSE) * smoothstep(0, 0.8, up)
		if up > 0.7: flies = maxf(flies, 0) + STEP
		nose += deg_to_rad(8.0) * smoothstep(0.1, 1.9, flies)
		climb = deg_to_rad(14.0) * smoothstep(0, 2.1, flies)
		var turn := 0.34 * smoothstep(0.7, 2.0, flies) * (1.0 - 0.6 * smoothstep(3.4, 4.6, flies))      # away from the town
		heading -= turn * STEP
		bank = _lean(turn, v)
		_step()
		_note()
	length = (way.size() - 1) * STEP
	at = way
	how = turned
	_tug(free)

## The tug waits beside the nose, backs in under it, pushes, and drives back over the link to where it waits, while the plane goes off.
func _tug(free: int) -> void:
	var pushes := roundi(leaves / STEP)
	way = PackedVector3Array()
	turned = PackedVector3Array()
	nose = 0
	bank = 0
	climb = 0
	# out from under the nose and round to its place: the same backwards is how it comes
	p = Vector3(STAND.x, 0, STAND.y - WHEELS) + Vector3(0, 0, -TUG)
	heading = -PI
	v = 0
	_straight(0.25, 1.1)
	_quarter(1, 1.5, true)
	_straight(1.5, 0.0)
	var place := p
	var back := [way.duplicate(), turned.duplicate()]
	for q: PackedVector3Array in back: q.reverse()
	tug_from = pushes * STEP - (back[0].size() - 1) * STEP
	way = back[0]
	turned = back[1]
	# with the plane
	for i in range(pushes, free):
		var h := how[i]
		p = at[i] + Vector3(sin(h.x), 0, cos(h.x)) * TUG
		heading = h.x
		_note()
	# and home: forward, up the link, and round to its place
	v = 3.0
	var first := _quarter(1, 1.3, false)
	v = 1.4
	var last := _quarter(1, 1.5, false)
	last = last.rotated(Vector3.UP, PI / 2)      # how far the second turn leads, begun a quarter further round
	v = 0
	_straight(place.x + 1.2 - last.x - first.x - p.x, 3.0)
	_quarter(1, 1.3, true)
	var far := p.z + last.z - place.z
	_straight(far * 0.4, 5.0)
	_straight(far * 0.6, 1.4)
	_quarter(1, 1.5, true)
	_straight(maxf(0.1, p.x - place.x), 0.0)
	tug_at = way
	tug_how = turned

## Where the tug is, in the same frame, its front towards +z.
static func tug(t: float) -> Transform3D:
	var f := clampf((t - tug_from) / STEP, 0, tug_at.size() - 1.001)
	var i := int(f)
	return Transform3D(Basis(Vector3.UP, lerpf(tug_how[i].x, tug_how[i + 1].x, f - i)), tug_at[i].lerp(tug_at[i + 1], f - i))

## How far it leans into a turn.
static func _lean(turn: float, speed: float) -> float: return atan(turn * speed / 9.8) * 0.8

## Where the model is after so many seconds, in the airport's frame. The runway is a little higher than the ground.
static func pose(t: float) -> Transform3D:
	var f := clampf(t / STEP, 0, at.size() - 1.001)
	var i := int(f)
	var h := how[i].lerp(how[i + 1], f - i)
	return Transform3D(Basis(Vector3.UP, h.x) * Basis(Vector3.RIGHT, -h.y) * Basis(Vector3.BACK, h.z), at[i].lerp(at[i + 1], f - i)) * Transform3D(Basis(), Vector3(0, 0, -WHEELS))
