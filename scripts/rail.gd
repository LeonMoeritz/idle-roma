class_name Rail extends RefCounted
## What all trains have in common: the track as a line, how they gather speed and brake, and their vehicles, each of which follows the
## track on its own two bogies. Which vehicles a city has comes from tools/web/js/trains.js (data/trains.json).

## A line in space, looked up by the metres along it. It goes on straight beyond both ends.
class Track:
	var pts := PackedVector3Array()
	var cum := PackedFloat32Array()
	var length := 0.0
	var _at := 0                    # where the last look was: the next one is close by

	func _init(points: PackedVector3Array) -> void:
		pts = points
		cum.append(0.0)
		for i in range(1, pts.size()):
			length += pts[i].distance_to(pts[i - 1])
			cum.append(length)

	func at(s: float) -> Vector3:
		var last := pts.size() - 2
		while _at < last and cum[_at + 1] < s: _at += 1
		while _at > 0 and cum[_at] > s: _at -= 1
		return pts[_at].lerp(pts[_at + 1], (s - cum[_at]) / (cum[_at + 1] - cum[_at]))

	## How far along the spot nearest to p is
	func near(p: Vector3) -> float:
		var best := 0.0
		var least := INF
		for i in pts.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			if q.distance_squared_to(p) < least:
				least = q.distance_squared_to(p)
				best = cum[i] + q.distance_to(pts[i])
		return best

# ---- the way they drive ----
## A journey in seconds: at full speed, braking evenly (gently at its beginning and just before the halt), standing, and off again
## with the strongest pull soon after the start, as an engine has it. A sum of its own for every moment, so the barriers can look ahead.
class Run:
	var speed := 14.0
	var brake := 8.0                # seconds from full speed to the halt
	var pull := 9.5                 # and from the halt to full speed
	var from := 0.0                 # where the front begins, on the track
	var halt := 0.0                 # where it stops
	var dwell := 0.0                # for how long; 0 = it runs through

	func _init(v: float, b: float, p: float) -> void:
		speed = v
		brake = b
		pull = p

	## Seconds until it stands
	func arrives() -> float: return (halt - from) / speed + brake / 2
	func leaves() -> float: return arrives() + dwell
	func stands(t: float) -> bool: return dwell > 0 and t >= arrives() and t < leaves()

	func front(t: float) -> float:
		if dwell <= 0: return from + speed * t
		var left := arrives() - t
		if left > brake: return from + speed * t
		if left > 0: return halt - speed * brake * _braked(left / brake)
		var gone := t - leaves()
		if gone <= 0: return halt
		return halt + speed * (pull * _pulled(gone / pull) if gone < pull else 0.6 * pull + gone - pull)

	## Seconds after its start at which the front is there, once it is at full speed again
	func passes(s: float) -> float: return (s - from) / speed if dwell <= 0 else leaves() + 0.4 * pull + (s - halt) / speed

	static func _braked(u: float) -> float: return 1.25 * (u * u / 2 - (pow(2 * u - 1, 6) - 1) / 120 - u / 10)      # the way still to go, u = 1 at full speed; 0.5 there
	static func _pulled(u: float) -> float: return u * u * u * (2 - 2 * u + 0.6 * u * u)                             # the way behind it; 0.6 at full speed

# ---- the vehicles ----
const TOP := 0.26                  # the top of the rails over the gravel of a station
const SLIDE := 0.5                # how far the doors go back
const OPENS := 0.9                 # and how long that takes

class Car:
	var node: MeshInstance3D
	var leaves: MeshInstance3D      # its doors, only there while they are open
	var shut: Mesh
	var open: Mesh
	var long := 5.0
	var before := 0.0               # its middle is so far behind the front of the train
	var turned := false             # it looks backwards
	var doors := PackedFloat32Array()

class Convoy:
	var cars: Array[Car] = []
	var long := 0.0
	var gap := 0.0                  # how far the doors are open, 0 to 1
	var shown := false

	func show(on: bool) -> void:
		if shown == on: return
		shown = on
		for c in cars:
			c.node.visible = on
			if c.leaves: c.leaves.visible = on and gap > 0

	## Front at s, all others behind it
	func place(track: Track, s: float) -> void:
		for c in cars:
			var mid := s - c.before
			var a := track.at(mid + c.long * 0.3)
			var b := track.at(mid - c.long * 0.3)
			var ahead := (b - a if c.turned else a - b).normalized()
			var side := Vector3.UP.cross(ahead).normalized()
			c.node.transform = Transform3D(side, ahead.cross(side), ahead, (a + b) / 2)
			if c.leaves and c.leaves.visible: c.leaves.transform = c.node.transform.translated_local(Vector3(0, 0, -SLIDE * smoothstep(0, 1, gap)))

	func doors(open: bool, dt: float) -> void:
		var to := move_toward(gap, 1.0 if open else 0.0, dt / OPENS)
		if to == gap: return
		if (gap > 0) != (to > 0):
			for c in cars:
				if not c.leaves: continue
				c.node.mesh = c.open if to > 0 else c.shut
				c.leaves.visible = shown and to > 0
		gap = to

	## Where along the train its doors are, in metres behind its front
	func ways_out() -> PackedFloat32Array:
		var out := PackedFloat32Array()
		for c in cars: for d in c.doors: out.append(c.before + (d if c.turned else -d))
		out.sort()
		return out

static var _all := {}
## The train number `i` of this city; `about`: the other way round, the engine at the end. part = makes a node of a model
static func convoy(part: Callable, i := 0, about := false) -> Convoy:
	if _all.is_empty(): _all = Game.read_json("res://data/trains.json")
	var q: Dictionary = _all[Game.city]
	var names: Array = q.sets[i % q.sets.size()].duplicate()
	if about: names.reverse()
	var out := Convoy.new()
	for k in names.size():
		var d: Dictionary = q.cars[names[k]]
		var c := Car.new()
		c.long = d.len
		c.before = out.long + c.long / 2
		out.long += c.long
		c.turned = k > 0 and k == names.size() - 1      # both ends look outwards
		c.doors = PackedFloat32Array(d.doors)
		c.node = part.call("train_" + names[k])
		c.shut = c.node.mesh
		if not c.doors.is_empty():
			c.open = Game.res("train_%s_open" % names[k])
			c.leaves = part.call("train_%s_doors" % names[k])
		out.cars.append(c)
	return out
