class_name Junctions extends RefCounted
## Who may drive into a junction, and when: lights, signs, right before left, the roundabout, and room behind it.

var traffic: Traffic
var map: StreetMap
var crossings: Crossings
var holds := {}                     # junction -> [[car, turn], ...]: who has a place in it

func _init(t: Traffic) -> void:
	traffic = t
	map = t.map
	crossings = t.crossings

## Room to turn in: nobody on a clashing path or on a crossing, space to leave the junction, and the roundabout goes first.
func may_enter(c: Car, t: Way) -> bool:
	if not holds.has(t.node): holds[t.node] = []
	var h: Array = holds[t.node]
	for q in h:
		if q[0] == c: return true
	if c.why == Car.FREE: c.asked = traffic.now
	# keep the junction clear: there must be a place for this car behind it even if everybody there has to stop
	var size := c.half * 2 + 0.9
	var short := not t.to.ring and t.to.length < size
	var need := size
	var coming: Car = null
	for q in h:
		var o: Car = q[0]
		if q[1].to == t.to and o.segs[o.si] != t.to:
			coming = o
			need += o.half * 2 + 0.9
	if t.to.ring:
		if not c.push:
			for o in t.to.cars:
				if o.d - o.half < size and o.v < 2: return _no(c, Car.ROOM, o)
			if not t.from.ring and _in_circle(t.to.circle) >= map.circles[t.to.circle].cars: return _no(c, Car.WAIT)
	elif short:
		if not t.to.cars.is_empty() or coming: return _no(c, Car.ROOM, coming if coming else t.to.last_car())
	elif not c.push:
		for o in t.to.cars: need += o.half * 2 + 0.9
		if need > t.to.length + 0.9: return _no(c, Car.ROOM, coming if coming else t.to.last_car())
		if t.to.fed_by == t.from:   # like a zip (§ 7.4): the last one came from here, now it is the turn of the other street
			# (a bus that has seen a whole round of lights keeps its turn while it has red, or short cars would fill every gap)
			for w: Way in map.into[t.node]:
				var o := w.head() if w != t.from else null
				if o and o.why == Car.ROOM and o.next() and o.next().to == t.to and (traffic.signals.open(t.node, w.a) or traffic.now - o.asked > 25): return _no(c, Car.ROOM, o)
	if not t.to.tracks.is_empty() and t.to.tracks[0][0] < c.half * 2 + 1.4:   # the barrier right behind the junction
		var k: Array = t.to.tracks[0]
		if traffic.shut.call(k[2].x, k[2].y): return _no(c, Car.WAIT)
		for o in t.to.cars: if o.d - o.half < k[1] + c.half * 2 + 0.9: return _no(c, Car.ROOM, o)
	# red is red (§ 37). Who had to let oncoming traffic pass while it was green clears the junction when the lights change.
	if not traffic.signals.open(t.node, t.from.a) and not (t.left and c.why in [Car.YIELD, Car.CLASH] and traffic.signals.clearing(t.node, t.from.a)): return _no(c, Car.WAIT)
	for q in h:
		if t.clash.has(q[1].i): return _no(c, Car.CLASH, q[0])
	for q in t.zebras:
		var z := crossings.zebras[int(q[0])]
		if traffic.smart and (crossings.can_wait(c, t, q) or not crossings.in_way(z, q, c) and not (z.ask and z.turn <= 0)): continue   # whoever turns waits right in front of the crossing (§ 9.3)
		if z.busy or (z.ask and z.turn <= 0):
			if c.v < 0.4: crossings.let_go(c, t.zebras.map(func(k): return crossings.zebras[int(k[0])]), traffic.step)
			return _no(c, Car.WAIT)
	if not t.from.ring:
		for u: Way in map.in_ring.get(t.node, []):
			if not t.clash.has(u.i): continue
			for o in u.from.cars:
				if u.from.length - o.d < 3.6 and o.v > 0.3 and o.next() == u: return _no(c, Car.WAIT)
		var o := _right_of_way(c, t)
		if o: return _no(c, Car.YIELD, o)
	# a street too short to wait in: only go when the way through the junction behind it is free as well
	var on := c.next(3)
	if short and on and on.node != "" and on != t and not may_enter(c, on): return false
	h.append([c, t])
	c.held.append(t.node)
	t.to.fed_by = t.from
	c.why = Car.FREE
	c.by = null
	c.push = false
	for q in t.zebras: if not traffic.smart or not crossings.can_wait(c, t, q): crossings.claim(crossings.zebras[int(q[0])])
	return true

## Remembers why a car has to wait, and for whom.
func _no(c: Car, why: int, by: Car = null) -> bool:
	c.why = why
	c.by = by
	return false

## The car this one has to let pass, if any.
func _right_of_way(c: Car, t: Way) -> Car:
	for u in t.signed if traffic.roads.on and not (traffic.signals.on and traffic.signals.spots.has(t.node)) else t.first:
		if not traffic.signals.open(t.node, u.from.a): continue
		for o in u.from.cars:
			if u.from.length - o.d - o.half > 1.5 + o.v * 1.3 or o.next() != u: continue
			if o.v < 0.5 and (o.why == Car.ROOM or o.why == Car.WAIT): continue   # it cannot go anyway
			# traffic at a crawl: after a while somebody waives their right and lets this one in (§ 11.3)
			if o.v < 1.5 and traffic.now - c.asked > 15: continue
			# everybody waits for somebody else, as when four cars arrive at once: they come to an agreement (§ 11.3)
			var x := o
			for k in 6:
				if x == null or x == c or x.why != Car.YIELD: break
				x = x.by
			if x == c: continue
			return o
	return null

## How many cars are in a roundabout.
func _in_circle(i: int) -> int:
	var n := 0
	for w: Way in map.circles[i].ways:
		n += w.cars.size()
		if w.node == "": continue
		for q in holds.get(w.node, []):   # and those about to come in
			if q[1].to == w.to and not q[1].from.ring: n += 1
	return n

## Who has to move before this car can? null = nobody, it only waits for a light, for people, or not at all.
func _waits_for(c: Car) -> Car:
	if c.v > 0.5 or c.segs.is_empty() or not c.on: return null
	var s := c.segs[c.si]
	if s.node == "" and c.why != Car.FREE and s.length - c.d < c.half + 1.8: return c.by if c.why != Car.WAIT else null
	return c.lead

## Streets can wait for each other in a ring: each is full, and the first car of each wants into the next one. Nobody could
## ever move. In such a ring all of them may go at once, because each makes room for the one behind it.
func untie() -> void:
	var known := {}
	for c in traffic.cars:
		if c.still < 3 or known.has(c): continue
		var chain := {}
		var o := c
		while o and not known.has(o) and not chain.has(o):
			chain[o] = true
			o = _waits_for(o)
		if o and chain.has(o):
			var first := o
			while true:
				if o.why == Car.ROOM: o.push = true
				o = _waits_for(o)
				if o == first: break
		known.merge(chain)

## Is anybody coming who could use a green light? Not who cannot go anyway because the street behind is full.
func queue(node: String, phase: int) -> bool:
	for w: Way in map.into.get(node, []):
		if traffic.signals.spots[node].from.get(w.a, 0) != phase: continue
		for c in w.cars:
			if w.length - c.d - c.half > 1.5 + c.v * 1.1: continue
			if c.why == Car.ROOM and c.v < 0.3 and c.still > 2: continue
			return true
	return false

## Does anybody want to turn across a crossing where people have green now?
func turners(node: String, phase: int) -> bool:
	for w: Way in map.into.get(node, []):
		if traffic.signals.spots[node].from.get(w.a, 0) != phase: continue
		var c := w.head()
		if c and _turns(c, c.next(), phase): return true
	for h in holds.get(node, []): if h[0].segs[h[0].si] == h[1] and h[0].v < 0.5 and _turns(h[0], h[1], phase): return true
	return false

func _turns(c: Car, t: Way, phase: int) -> bool:
	if t == null: return false
	for k in t.zebras:
		var a = traffic.signals.arm_of.get(int(k[0]))
		if a and a[1] != phase and crossings.zebras[int(k[0])].busy: return true
	return false

## People at a red light of this phase's street: they need another phase.
func people_wait(node: String, phase: int) -> bool:
	for p: People.Person in traffic.people.kerb:
		if not p.asks: continue
		var a = traffic.signals.arm_of.get(p.asks - 1)
		if a and a[0] == node and a[1] == phase: return true
	return false

## The car gives up all its places.
func release(c: Car) -> void:
	for n in c.held: holds[n] = holds[n].filter(func(h): return h[0] != c)
	c.held.clear()

## It has left a junction behind: its place is free again, but not that in the next ones on its way.
func leave(c: Car) -> void:
	var keep := [c.next(), c.next(3)]
	for j in range(c.held.size() - 1, -1, -1):
		var h: Array = holds[c.held[j]]
		var mine := false
		for i in range(h.size() - 1, -1, -1):
			if h[i][0] != c: continue
			if h[i][1] in keep: mine = true
			else: h.remove_at(i)
		if not mine: c.held.remove_at(j)
