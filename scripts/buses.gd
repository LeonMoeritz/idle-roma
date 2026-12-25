class_name Buses extends RefCounted
## The bus service: a city project. The buses themselves drive in traffic.gd; this knows the stops,
## who waits there and who gets off. Passengers are tourists on their way (people.gd).

const ROOM := 5                                  # people at a stop
const HUB_ROOM := 16                             # and before a station or an airport, where a whole train wants to go on
const SIDE := [0.0, 0.6, -0.6, 1.2, -1.2]      # where they stand, along the kerb
const INSIDE := 0.9                             # under the roof of the shelter, so far behind that: the pavement in front stays free
const BESIDE := [Vector2(1.9, 1), Vector2(-1.9, 1), Vector2(2.5, 1), Vector2(-2.5, 1), Vector2(1.9, 0.4), Vector2(-1.9, 0.4), Vector2(3.1, 1), Vector2(-3.1, 1), Vector2(2.5, 0.4), Vector2(-2.5, 0.4), Vector2(3.7, 1), Vector2(-3.7, 1), Vector2(4.3, 1), Vector2(-4.3, 1)]
const SEATS := [0.0, 0.5, -0.5, 1.0, -1.0]

class Stop:
	var id := ""
	var hub := ""            # junction of the station or airport it belongs to
	var si := 0              # which part of the round it lies on, and how far along
	var d := 0.0
	var stand := Vector2.ZERO
	var door := Vector2.ZERO
	var along := Vector2.ZERO
	var waiting: Array[People.Person] = []
	var riders: Array[People.Person] = []   # on a bus on their way here
	var last := -999.0       # when a bus was here
	var doors: Array[People.Person] = []    # getting on or off right now

	## Seconds from here to another one.
	func ride(to: Stop) -> float:
		return Game.tourism.far("t:" + id if hub == "" else "g:" + hub, "t:" + to.id if to.hub == "" else "g:" + to.hub) / 7.0
	## The way out to the pavement for somebody who gives up waiting.
	func out(_p: People.Person) -> PackedVector4Array: return PackedVector4Array()

var on := false
var people: People
var stops: Array[Stop] = []
var of := {}                 # attraction or gate -> Stop
var clock := 0.0
var every := 30.0            # seconds between two buses when they are evenly spread
var rode := 0
var came := 0
var fullest := 0            # the most seats ever taken in one bus
var aboard := {}            # Person -> the bus they are in or getting into

func setup(p: People, traffic: Traffic) -> void:
	people = p
	var D: Dictionary = Game.data.bus
	var round_trip := traffic.segments(D.route, true)
	every = D.length / D.count / 2.6
	var legs: Array[int] = []
	for i in round_trip.size():
		if round_trip[i].node == "": legs.append(i)
	for q in D.stops:
		var s := Stop.new()
		s.id = q.id
		if q.hub != null: s.hub = q.hub
		s.si = legs[int(q.leg)]
		s.d = q.d
		s.stand = Vector2(q.stand[0], q.stand[1])
		s.door = Vector2(q.door[0], q.door[1])
		s.along = Vector2(q.along[0], q.along[1])
		stops.append(s)
		of[s.id if s.hub == "" else s.hub] = s
		traffic.halts.get_or_add(s.si, []).append(s)

## The stop at a place, by its name in the list of ways; null if there is none.
func near(place: String) -> Stop: return of.get(place.substr(2))

func _used(s: Stop) -> bool:
	if s.hub != "": return people.transit_level.is_valid() and people.transit_level.call(s.id) > 0
	return people.stage_of.call(s.id) > 0 and Game.is_open(s.id)

## Does a bus stop here at all? Not at building sites and closed sights, unless somebody waits.
func wanted(s: Stop) -> bool: return _used(s) or not s.waiting.is_empty() or not s.riders.is_empty()

## The doors of the bus (busMesh() in tools/web/js/traffic.js), in its own frame: on its right, which is -x.
const IN := 0.65 * Glide.SCALE             # people get on in front
const OUT := -1.05 * Glide.SCALE           # and off in the middle
const EACH := 0.55           # seconds between two people at one door
const HOLD := 15.0           # no bus waits longer than this

## From the pavement up into the bus, through the door at z.
func _steps(at: Transform3D, z: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	for q in [Vector3(-1.1, 0.12, z), Vector3(-0.71, 0.14, z), Vector3(-0.5, 0.32, z), Vector3(-0.07, 0.32, z)]:
		var p := at * Vector3(q.x, 0, q.z)
		out.append(Vector4(p.x, q.y, p.z, 0))
	return out

## How many seats of this bus are taken.
func taken(bus: Traffic.Car) -> int:
	for p: People.Person in aboard.keys():
		if p.state not in ["board", "ride"]: aboard.erase(p)      # they gave up and walk
	return aboard.values().count(bus)

## A bus has pulled up, standing at `at`: people get off, then others get on, as many as there are seats. The others wait for the
## next one. Returns how long it stays at least.
func pull_up(s: Stop, at: Transform3D, bus: Traffic.Car) -> float:
	s.doors.clear()
	var off := 0
	var down := _steps(at, OUT)
	down.reverse()
	for p in s.riders.duplicate():
		if p.t > 0: continue
		s.riders.erase(p)
		aboard.erase(p)
		people.from_bus(p, down, off * EACH)
		s.doors.append(p)
		off += 1
		came += 1
	var n := 0
	var line := s.waiting.filter(func(p): return p.state == "wait")
	var door := _steps(at, IN)
	var first := Vector2(door[0].x, door[0].z)
	line.sort_custom(func(a, b): return Vector2(a.pos.x, a.pos.z).distance_to(first) < Vector2(b.pos.x, b.pos.z).distance_to(first))
	for p in line.slice(0, maxi(0, Economy.bus_seats() - taken(bus))):
		p.state = "board"
		aboard[p] = bus
		people.go(p, door)
		p.t = 0.3 + (off + n) * EACH
		s.waiting.erase(p)
		s.doors.append(p)
		n += 1
		rode += 1
	fullest = maxi(fullest, taken(bus))
	var early := clamp((every - (clock - s.last)) * 0.4, 0, 6) as float   # wait a little when the bus in front is close
	s.last = clock
	return 2.6 + early

## Is everybody through the doors?
func ready(s: Stop) -> bool:
	if clock - s.last > HOLD: return true
	return not s.doors.any(func(p): return p.state == "board" or (p.state != "gone" and p.leg < p.porch))

## Somebody would like to take the bus: returns the spot to stand on, or INF when the stop is full.
func join(s: Stop, p: People.Person) -> Vector4:
	if s.waiting.size() >= (ROOM if s.hub == "" else HUB_ROOM): return Vector4.INF
	if people.crowd:
		var in_ := (s.stand - s.door).normalized() * INSIDE
		for o in SEATS:
			var at: Vector2 = s.stand + s.along * o + in_
			if s.waiting.any(func(q): return Vector2(q.path[-1].x, q.path[-1].z).distance_to(at) < 0.4): continue
			s.waiting.append(p)
			p.stop = s
			return Vector4(at.x, 0.12, at.y, 0)
		if s.hub == "": return Vector4.INF
		for q: Vector2 in BESIDE:                    # beside the shelter and behind it, wherever there is pavement
			var at: Vector2 = s.stand + s.along * q.x + in_ * q.y
			if not people.stands(at.x, at.y) or not people.crowd._free(at) or s.waiting.any(func(o): return Vector2(o.path[-1].x, o.path[-1].z).distance_to(at) < 0.45): continue
			s.waiting.append(p)
			p.stop = s
			return Vector4(at.x, 0.12, at.y, 0)
		return Vector4.INF
	for o in SIDE:
		var at: Vector2 = s.stand + s.along * o
		var c := people.cell(at.x, at.y)
		if c < 0 or people.ok[c] == 0 or people.ok[c] == 3 or not people.clear(s.stand, at): continue
		if s.waiting.any(func(q): return Vector2(q.path[-1].x, q.path[-1].z).distance_to(at) < 0.4): continue
		s.waiting.append(p)
		p.stop = s
		return Vector4(at.x, 0.12, at.y, 0)
	return Vector4.INF

func update(dt: float) -> void: clock += dt

func reset() -> void:
	aboard.clear()
	for s in stops:
		s.waiting.clear()
		s.riders.clear()
		s.doors.clear()
