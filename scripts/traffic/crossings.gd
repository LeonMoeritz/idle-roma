class_name Crossings extends RefCounted
## The crossings and who goes first on them: people do, but now and then they leave a gap.

var traffic: Traffic
var map: StreetMap
var zebras: Array[Zebra] = []
var lively := {}                    # only those where something is going on need a look; the others stay as they are
var keep := 0.0                     # seconds a crossing stays with a car: at least until that car is moved again

func _init(t: Traffic) -> void:
	traffic = t
	map = t.map

## Who is on or at which crossing right now?
func look(dt: float) -> void:
	var on := lively
	lively = {}
	for z: Zebra in on:
		z.busy = false
		z.who.clear()
		z.ask = false
		z.kept -= dt
		z.car = z.kept > 0
		z.rest -= dt
		if z.turn > 0: z.turn -= dt
		if z.car or z.rest > 0 or z.turn > 0: lively[z] = true
	# a car in a junction keeps the crossings on its way until it has passed them
	for n in traffic.junctions.holds:
		for q in traffic.junctions.holds[n]:
			var c: Car = q[0]
			var w: Way = q[1]
			var s := c.segs[c.si]
			var gone := c.d if s == w else w.length + c.d if s == w.to else -9.0
			for k in w.zebras:
				if traffic.smart and gone + c.half < k[1] - 1.6 and can_wait(c, w, k): continue
				if gone - c.half < k[1] + 0.75 and (c.still < 1.5 or gone + c.half > k[1] - 0.75): wake(int(k[0])).car = true
	for p: People.Person in traffic.people.kerb:
		var here := p.on if p.on else p.into
		if here:
			var z := wake(here - 1)
			z.busy = true
			if traffic.smart: z.who.append(p)
		if p.asks and not traffic.signals.cars_first(p.asks - 1):
			var z := wake(p.asks - 1)
			z.ask = true
			if traffic.signals.on and p.held > 9 and not (z.firm and z.turn > 0):   # red for the cars, and still no chance to cross: no more turning cars for a moment
				z.turn = 0
				z.rest = 4

## Something is going on there.
func wake(i: int) -> Zebra:
	var z := zebras[i]
	lively[z] = true
	return z

## This crossing belongs to the car that is being moved.
func claim(z: Zebra) -> void:
	z.car = true
	lively[z] = true
	z.kept = maxf(z.kept, keep)

## Does this crossing belong to the cars right now?
func taken(i: int) -> bool: return zebras[i - 1].car or zebras[i - 1].turn > 0 or traffic.signals.cars_first(i - 1)

## A car that has waited for people for a moment gets its turn; after that people come first again for a while.
func let_go(c: Car, zs: Array, dt: float) -> void:
	c.blocked += dt
	if c.blocked <= 1.2: return
	var long := c.why != Car.FREE and traffic.now - c.asked > 30   # the crowd never ends: people leave a gap after all
	# people who have a green light are not asked to wait for a car that turns (StVO § 9, 3)
	if traffic.signals.on and not long and zs.any(func(z): return z.lit): return
	for z: Zebra in zs:
		if z.rest > 0 and z.turn <= 0 and not long: return
	for z: Zebra in zs:
		if z.turn <= 0:
			z.turn = 4.5 if traffic.smart else 3.0      # long enough for more than one car
			lively[z] = true
			z.firm = long
			z.rest = 9.5 if traffic.smart else 6.0      # counts from the start of the gap: after it the crossing is theirs for a while
	c.blocked = 0

## Does this car have to let somebody cross (§ 26)? Only who is in its lane or will be by the time it is past:
## not who has left its lane behind, nor who has only just set foot on the far side.
func in_way(z: Zebra, k: Array, c: Car, near := 1.0) -> bool:
	if not z.busy: return false
	if k.size() < 3: return true
	var time := (maxf(near, 0) + 1.6 + c.half * 2) / maxf(c.v, 2.6) + 0.1      # until it is past
	for p: People.Person in z.who:
		var to: float = k[2] - (Vector2(p.pos.x, p.pos.z) - z.mid).dot(z.across)
		var v := Vector2(sin(p.want), cos(p.want)).dot(z.across)
		if absf(v) < 0.5: return true      # turns round, or walks along it
		to *= signf(v)
		if to > -1.1 and to < 1.1 + p.speed * time: return true
	return false

## Is there a place inside the junction to wait in front of this crossing, without standing on the one before it?
func can_wait(c: Car, t: Way, k: Array) -> bool:
	var from := 0.0
	for o in t.zebras: if o[1] < k[1] - 0.5: from = o[1] + 0.75
	return k[1] - 0.8 - from >= c.half * 2

## Where on a crossing each lane runs: w.zebras gets a third number, metres from its middle.
func measure() -> void:
	var on := {}
	for w in map.ways:
		for k in w.zebras:
			var z := zebras[int(k[0])]
			if z.across == Vector2.ZERO: z.across = (w.at(k[1] + 0.3) - w.at(k[1] - 0.3)).normalized().orthogonal()
			on.get_or_add(z, []).append([w, k])
	for z: Zebra in on:
		var a := Vector2.INF
		var b := -Vector2.INF
		for q in on[z]:
			var p: Vector2 = q[0].at(q[1][1])
			a = a.min(p)
			b = b.max(p)
		z.mid = (a + b) / 2
		for q in on[z]: q[1].append((q[0].at(q[1][1]) - z.mid).dot(z.across))

## The test city does without some of the crossings (tools/routes.gd). Numbers from a file are never whole for Array.has().
static func is_gone(zebra: int) -> bool: return float(zebra) in Game.data.get("gone", [])
