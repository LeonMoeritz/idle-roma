class_name Buses extends RefCounted
## The bus service: a city project. The buses themselves drive in traffic.gd; this knows the stops,
## who waits there and who gets off. Passengers are tourists on their way (people.gd).

const ROOM := 5                                  # people at a stop
const SIDE := [0.0, 0.75, -0.75, 1.4, -1.4]      # where they stand, along the kerb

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

var on := false
var people: People
var stops: Array[Stop] = []
var of := {}                 # attraction or gate -> Stop
var clock := 0.0
var every := 30.0            # seconds between two buses when they are evenly spread
var rode := 0
var came := 0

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

## A bus has pulled up: people get off, others get on. Returns how long it stays.
func pull_up(s: Stop) -> float:
	var off := 0
	for p in s.riders.duplicate():
		if p.t > 0: continue
		s.riders.erase(p)
		people.from_bus(p, s.door + s.along * (0.85 if off % 2 else -0.85), off * 0.45)
		off += 1
		came += 1
	var n := 0
	for p in s.waiting.duplicate():
		if p.state != "wait": continue
		var to := s.door + s.along * (0.85 if n % 2 else -0.85)
		p.state = "board"
		people.go(p, PackedVector4Array([Vector4(to.x, 0.12, to.y, 0)]))
		s.waiting.erase(p)
		n += 1
		rode += 1
	var early := clamp((every - (clock - s.last)) * 0.4, 0, 6) as float   # wait a little when the bus in front is close
	s.last = clock
	return 2.6 + maxi(off, n) * 0.45 + early

## Somebody would like to take the bus: returns the spot to stand on, or INF when the stop is full.
func join(s: Stop, p: People.Person) -> Vector4:
	if s.waiting.size() >= ROOM: return Vector4.INF
	for o in SIDE:
		var at: Vector2 = s.stand + s.along * o
		var c := people.cell(at.x, at.y)
		if c < 0 or people.ok[c] == 0 or people.ok[c] == 3 or not people.clear(s.stand, at): continue
		if s.waiting.any(func(q): return Vector2(q.path[-1].x, q.path[-1].z).distance_to(at) < 0.5): continue
		s.waiting.append(p)
		p.stop = s
		return Vector4(at.x, 0.12, at.y, 0)
	return Vector4.INF

func update(dt: float) -> void: clock += dt

func reset() -> void:
	for s in stops:
		s.waiting.clear()
		s.riders.clear()
