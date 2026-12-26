class_name Glide extends RefCounted
## Many things that move, in one MultiMesh. A script only says a few times a second "from here to there, starting now";
## the graphics card works out every picture in between (GLIDE in lowpoly.gdshaderinc). That saves most of the work of
## moving hundreds of people and cars. Only who is in the picture has a place, so nothing else is drawn.
##
## The twelve numbers of a transform carry the message, not a real place in the city:
##   basis.x = from, basis.y = to, basis.z = (turned how far at first, and in the end, start time), origin = (size at
##   first, in the end, whole milliseconds it takes + a number from 0 to 0.99 that is the thing's own)
## So the node that shows the MultiMesh has to stay at the origin.

# What the camera sees, set by camera_rig.gd whenever it moves.
const SCALE := 0.72                  # one scale for all that moves: the models of cars, people and animals are larger than the houses they were made for
const BODY := 1.12 * SCALE             # and people of size 1
static var EDGE := 9.0                # off-screen shadow margin (m), scaled with sun elevation by Sunlight
static var eye := Transform3D()       # from the city to the camera
static var open := Vector2.ONE        # half the width and the height of the picture, one metre in front of the camera
static var aside := 0.0               # how far it is moved to the side there
static var far := 700.0
static var spare := Vector2.ZERO      # EDGE, measured along the picture
static var calm := 1.0                # above 1 on a slow processor: everybody takes fewer turns, see quality.gd
static var dist := 0.0               # of the camera from what it looks at
const OFF := 150.0                    # from so far away nobody sees whether somebody takes a turn every tenth of a second or every fifth: the way in between stays as smooth
static var looks_new := 0             # counts how often the camera has moved
static var _last_cam_far := 700.0
static var _last_ground_top := 0.0
static var _last_sun_y := -1.0

static func _update_bounds() -> void:
	var edge := EDGE + _last_ground_top
	far = _last_cam_far + edge
	spare = Vector2(sqrt(1.0 + open.x * open.x), sqrt(1.0 + open.y * open.y)) * edge
	looks_new += 1

static func set_sun(sun_y: float) -> void:
	var want := clampf(2.0 / maxf(sun_y, 0.25), 3.0, 9.0)
	if absf(want - EDGE) < 0.05 and _last_ground_top == Ground.top and _last_sun_y >= 0.0: return
	_last_sun_y = sun_y
	EDGE = want
	_last_ground_top = Ground.top
	_update_bounds()

static func look(c: Camera3D, s: Vector2, high := 0.0) -> void:    # high = the ground there: a message knows only the flat city
	eye = c.global_transform.translated(Vector3.DOWN * high).affine_inverse()
	open = Vector2(s.x / s.y, 1) * c.size / 2 / c.near
	aside = c.frustum_offset.x / c.near
	_last_cam_far = c.far
	_last_ground_top = Ground.top
	_update_bounds()

## Is this spot in the picture, or so close to its edge that a car there still throws a shadow into it?
static func sees(p: Vector3) -> bool:
	var q := eye * p
	return q.z < EDGE + Ground.top and -q.z < far and absf(q.x + aside * q.z) < spare.x - q.z * open.x and absf(q.y) < spare.y - q.z * open.y

var mm: MultiMesh
var who := []                         # who has the n-th place
var place := {}                       # and the other way round
var at: Array[Transform3D] = []
var looks: Array[Color] = []

func _init(m: MultiMesh) -> void:
	mm = m
	mm.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))   # else Godot measures it anew after every change
	mm.visible_instance_count = 0

static func say(from: Vector3, to: Vector3, yaw0: float, yaw1: float, t: float, size0: float, size1: float, sec: float, own: float) -> Transform3D:
	return Transform3D(from, to, Vector3(yaw0, yaw1, t), Vector3(size0, size1, floorf(sec * 1000) + own))

## A car on a ramp: how steep it goes up in front travels with its size, in steps of two thousandths (TILT in lowpoly.gdshaderinc). The size alone is what_size().
const TILT := 0.002
static func tilted(size: float, slope: float) -> float: return size + 10 * roundf(slope / TILT)
static func slope_of(x: float) -> float: return floorf(x / 10 + 0.5) * TILT
static func size_of(x: float) -> float: return x - 10 * floorf(x / 10 + 0.5)

## How much of the way is done at time t
static func part(x: Transform3D, t: float) -> float: return clampf((t - x.basis.z.z) * 1000 / maxf(1, floorf(x.origin.z)), 0, 1)

## The real transform at time t, for models that are nodes of their own
static func pose(x: Transform3D, t: float) -> Transform3D:
	var u := part(x, t)
	var turned := Basis(Vector3.UP, lerpf(x.basis.z.x, x.basis.z.y, u))
	var slope := lerpf(slope_of(x.origin.x), slope_of(x.origin.y), u)
	if slope != 0: turned = turned * Basis(Vector3.RIGHT, -atan(slope))
	return Transform3D(turned.scaled(Vector3.ONE * lerpf(size_of(x.origin.x), size_of(x.origin.y), u)), x.basis.x.lerp(x.basis.y, u))

func put(o: Object, x: Transform3D, look := Color.WHITE) -> void:
	var n: int = place.get(o, -1)
	if n < 0:
		n = who.size()
		if n >= mm.instance_count: return
		place[o] = n
		who.append(o)
		at.append(x)
		looks.append(look)
		if mm.use_custom_data: mm.set_instance_custom_data(n, look)
		mm.visible_instance_count = n + 1
	elif looks[n] != look:
		looks[n] = look
		mm.set_instance_custom_data(n, look)
	at[n] = x
	mm.set_instance_transform(n, x)

## Room for so many. A MultiMesh forgets everything when its size changes, so all is said once more.
func grow(most: int) -> void:
	if most <= mm.instance_count: return
	mm.instance_count = most
	if mm.use_colors: for i in most: mm.set_instance_color(i, Color.WHITE)
	for n in who.size():
		mm.set_instance_transform(n, at[n])
		if mm.use_custom_data: mm.set_instance_custom_data(n, looks[n])
	mm.visible_instance_count = who.size()

## The last one moves up, so that there are no gaps.
func take(o: Object) -> void:
	var n: int = place.get(o, -1)
	if n < 0: return
	var last := who.size() - 1
	if n < last:
		who[n] = who[last]
		at[n] = at[last]
		looks[n] = looks[last]
		place[who[n]] = n
		mm.set_instance_transform(n, at[n])
		if mm.use_custom_data: mm.set_instance_custom_data(n, looks[n])
	who.pop_back()
	at.pop_back()
	looks.pop_back()
	place.erase(o)
	mm.visible_instance_count = last

func clear() -> void:
	who.clear()
	at.clear()
	looks.clear()
	place.clear()
	mm.visible_instance_count = 0
