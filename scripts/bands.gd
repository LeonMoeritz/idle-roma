class_name Bands extends RefCounted
## People who belong together: couples, families, guided tours. They walk side by side or in rows of two, the
## first one leads. Whoever falls behind hurries, the first one slows down for the others and stops if they were held up,
## for example by a red light. tourism.gd lets such a group make all its decisions together (Tourism.Group); at the way
## out of a sight they wait for each other.

const ROW := 0.78              # metres from one row to the next
const PACE := 0.7             # seconds between two looks at who is where
const PATIENCE := 25.0        # nobody waits longer than that
const WALKS := ["walk", "leave", "errand", "park"]

class Band:
	var kind := ""            # couple, family, tour
	var people: Array[People.Person] = []
	var base := 2.4           # how fast they walk
	var wob := 0.5            # how far to the right the right one of them walks
	var held := 0.0           # seconds they have waited for each other just now
	func row(i: int) -> int: return (i + 1) / 2 if kind == "tour" else i / 2

class Spot:
	var at := Vector2.ZERO
	var who: People.Person

var people: People
var all: Array[Band] = []
var spots := {}               # sight -> places where they wait for each other
var turn := 0.0
var next := 0

func _init(p: People) -> void:
	people = p
	for id: String in Game.data.life.meet:
		var q: Array = Game.data.life.meet[id]
		spots[id] = []
		for i in range(0, q.size(), 2):
			var s := Spot.new()
			s.at = Vector2(q[i], q[i + 1])
			spots[id].append(s)

# ---- who belongs together ----
## A tourist of a group gets a body.
func join(p: People.Person, g: Tourism.Group) -> void:
	if not g.band or g.band.people.is_empty():
		g.band = Band.new()
		g.band.kind = g.kind
	add(p, g.band)
	if g.kind != "tour": return
	var k := g.members.find(p.trip)
	if k == 0: people.dress(p, 2, randi() % 7, 0, 4, -1, -1, 8)      # the guide: red shirt, a flag to follow
	else:                                                              # and all the others got the same hat
		var pants := int(p.looks.b) % 12
		p.looks.b = pants + 12 * g.hat + 96 * (randi() % 5)
		p.looks.a = int(p.looks.a) | 2

func add(p: People.Person, b: Band) -> void:
	var i := b.people.size()
	if i == 0:
		if b not in all: all.append(b)
		b.base = p.speed if b.kind == "couple" else minf(p.speed, 2.5)
		b.wob = 0.74 + randf() * 0.16      # the other one 0.7 further to the left, so nobody walks where the others come from
	b.people.append(p)
	p.band = b
	p.speed = b.base
	if b.kind == "family" and i > 0 and (i > 1 or p.kind == "local" or randf() < 0.3): p.size = 0.62 + randf() * 0.16     # a child
	p.wob = b.wob if b.kind != "tour" and i % 2 == 0 or b.kind == "tour" and i % 2 else b.wob - 0.7
	if b.kind == "tour" and i == 0: p.wob = b.wob - 0.35
	p.lane = b.people[0].lane
	p.aside = p.wob - b.wob + 0.35
	p.fresh = p.fresh if i == 0 else INF      # the first one says when they take a break

func leave(p: People.Person) -> void:
	go_on(p)
	if not p.band: return
	p.band.people.erase(p)
	if p.band.people.is_empty(): all.erase(p.band)
	elif p.band.people[0].fresh == INF: p.band.people[0].fresh = 40.0
	p.band = null

## They come out of a door one after the other, whoever they are.
var doors := {}               # door -> when the next one can come out
func file_out(p: People.Person, door: String) -> void:
	var now := people.clock
	var at := maxf(now, doors.get(door, 0.0))
	doors[door] = at + 0.5
	if at <= now or p.path.is_empty(): return      # no way: all sights are full, and they turn round at the gate
	p.hidden = true
	p.show = 0
	p.skip = at - now

## All of them take the same way.
func way(t: Tourism.Tourist, to: String) -> PackedVector4Array:
	var g: Tourism.Group = t.group
	var k := "%d %s" % [t.step, to]
	if not g.ways.has(k): g.ways[k] = people.way(t.here, to)
	return g.ways[k].duplicate()

# ---- waiting for each other ----
func meet(p: People.Person, id: String) -> bool:
	for s: Spot in spots.get(id, []):
		if s.who: continue
		s.who = p
		p.meets = s
		p.state = "meet"
		people.go(p, PackedVector4Array([Vector4(s.at.x, 0.12, s.at.y, 0)]))
		return true
	return false

## There: they look at the others.
func wait(p: People.Person) -> void:
	var mid := Vector2.ZERO
	var n := 0
	for q in p.band.people if p.band else []:
		if q == p or not q.meets: continue
		mid += q.meets.at
		n += 1
	if n: p.want = atan2(mid.x / n - p.pos.x, mid.y / n - p.pos.z)
	else: p.want = p.ry + PI
	Game.tourism.met(p.trip)

func go_on(p: People.Person) -> void:
	if p.meets: p.meets.who = null
	p.meets = null

# ---- staying together ----
func update(dt: float) -> void:
	turn += all.size() * dt / PACE
	while turn >= 1:
		turn -= 1
		next = (next + 1) % maxi(1, all.size())
		if next < all.size(): _keep(all[next])

func _keep(b: Band) -> void:
	var those: Array[People.Person] = []       # who walks the same way now
	var away := 0
	var step := -1
	for p in b.people:
		if p.rest: away += 1
		if p.state not in WALKS: continue
		var s: int = p.trip.step if p.trip else 0
		if step < 0: step = s
		if s == step: those.append(p)
	for p in b.people: p.hold = false
	if those.is_empty(): return
	var base := b.base * (Stroll.EASY if those[0].state == "park" else 1.0)
	if away:                                    # some still finish their coffee
		b.held += PACE
		for p in those: p.hold = b.held < PATIENCE * 2 and _may_wait(p)
		return
	if those.size() < 2:
		those[0].speed = base
		return
	var first := those[0]
	var to_go := _to_go(first)
	var last := 0.0
	for i in range(1, those.size()):
		var p := those[i]
		p.file = maxf(0, p.file - PACE)
		var ahead := to_go + (b.row(b.people.find(p)) + (1.0 if p.file > 0 else 0.0)) * ROW - _to_go(p)
		p.speed = base * clampf(1 - ahead * 0.3, 0.55, 1.35)
		if p.skip <= 0: last = maxf(last, -ahead)
	first.speed = base * (1 - clampf((last - 1.5) * 0.2, 0, 0.45))
	if last < 5: b.held = maxf(0, b.held - PACE)
	elif b.held < PATIENCE:
		b.held += PACE
		first.hold = _may_wait(first)

## Not where others have to get past them
func _may_wait(p: People.Person) -> bool:
	return p.leg > p.porch and not p.on and not p.into and not people.crowd.by_crossing(p) and not people.crowd.is_swept(p.pos)

## Metres left of their way
func _to_go(p: People.Person) -> float:
	var n := p.path.size()
	if p.leg >= n: return 0.0
	if p.left.size() != n:           # the way is new: how far it is to the end from each of its corners
		p.left.resize(n)
		p.left[n - 1] = 0
		for i in range(n - 2, -1, -1): p.left[i] = p.left[i + 1] + Vector2(p.path[i + 1].x - p.path[i].x, p.path[i + 1].z - p.path[i].z).length()
	return p.left[p.leg] + Vector2(p.path[p.leg].x - p.pos.x, p.path[p.leg].z - p.pos.z).length()
