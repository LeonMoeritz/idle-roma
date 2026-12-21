class_name Buses extends RefCounted
## The bus service: a city project. The buses themselves drive in traffic.gd; this knows the stops,
## who waits there and who gets off. Passengers belong to people.gd.

const ROOM := 5                                  # people at a stop
const SHARE := 0.4                               # of all visitors, where there is a stop
const SIDE := [0.0, 0.75, -0.75, 1.4, -1.4]      # where they stand, along the kerb

class Stop:
	var id := ""
	var hub := ""            # junction of the station or airport it belongs to
	var si := 0              # which part of the round it lies on, and how far along
	var d := 0.0
	var stand := Vector2.ZERO
	var door := Vector2.ZERO
	var along := Vector2.ZERO
	var walk: Array = []     # from the station to the stop
	var waiting: Array[People.Person] = []
	var due := 0             # visitors on their way here by bus
	var next := 0.0
	var last := -999.0       # when a bus was here

var on := false
var people: People
var stops: Array[Stop] = []
var of := {}                 # attraction -> Stop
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
		s.walk = q.get("walk", [])
		stops.append(s)
		if s.hub == "" and Game.site(s.id).routes.tail.get("bus", []).size(): of[s.id] = s
		traffic.halts.get_or_add(s.si, []).append(s)

func _used(s: Stop) -> bool:
	if s.hub != "": return people.transit_level.is_valid() and people.transit_level.call(s.id) > 0
	return people.stage_of.call(s.id) > 0 and Game.is_open(s.id)

## Does a bus stop here at all? Not at building sites and closed sights, unless somebody waits.
func wanted(s: Stop) -> bool: return _used(s) or not s.waiting.is_empty()

## A bus has pulled up: people get off, others get on. Returns how long it stays.
func pull_up(s: Stop) -> float:
	var off := s.due
	var h: People.Place = people.places.get(s.id)
	if s.hub != "": off = 1 + randi() % 3 if _used(s) else 0
	s.due = 0
	for i in off:
		var p := people.make(h, "walk" if h else "off")
		if not p:
			if h: h.coming -= 1
			continue
		var from := s.door + s.along * (0.85 if i % 2 else -0.85)
		var way := people.points(Game.site(s.id).routes.tail.bus.pick_random()) if h else people.reversed(people.points(s.walk))
		var pts := PackedVector4Array([Vector4(from.x, 0.12, from.y, 0)])
		pts.append_array(people.stroll(way, p.wob))
		people.put_at(p, Vector3(from.x, 0.12, from.y))
		people.go(p, pts)
		p.hidden = true          # they appear at the door one after the other
		p.show = 0
		p.skip = 0.5 + i * 0.45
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

func update(dt: float) -> void:
	clock += dt
	if not on: return
	for s in stops:
		if s.hub == "":
			if s.due and not _used(s):   # closed for today: they stay on the bus
				people.places[s.id].coming -= s.due
				s.due = 0
			continue
		s.next -= dt
		if s.next > 0 or s.walk.is_empty() or not _used(s) or s.waiting.size() >= 4: continue
		s.next = (4 + randf() * 9) / maxf(0.25, Game.busy())
		var p := people.make(null, "to_stop")
		if not p: continue
		var way := people.points(s.walk)
		people.put_at(p, people.xyz(way[0]))
		var pts := people.stroll(way, p.wob)
		p.path = pts
		var spot := join(s, p)
		if spot == Vector4.INF:
			people.drop(p)
			continue
		pts.append(spot)
		people.go(p, pts)

func reset() -> void:
	for s in stops:
		s.waiting.clear()
		s.due = 0
