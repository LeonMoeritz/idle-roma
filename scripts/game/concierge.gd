class_name Concierge extends Object
## The concierge, the third of the staff: hired and promoted with gems, looks after the special guests (special_guests.gd) of the city on
## screen, whichever that is. Most of these guests have one wish. The concierge sees to one at a time, so the player chooses whose comes
## first: every kind of guest gives thanks in a way of their own. Many wishes need something the city must have: a guide, a fast lane, a
## free bed, a decoration. Whoever leaves without their wish takes nothing away.
## Saved: Game.w.concierge = level, Game.s.wishes = how many came true here. The wishes themselves are not saved, as the guests are not.

const COSTS := [80, 200, 400]              # gems for levels 1 to 3
const TIME := [40.0, 28.0, 18.0]           # seconds for one wish
const THANKS := [1.0, 1.5, 2.0]            # how much they give, compared with the first level
const SURE := [180.0, 150.0, 120.0]        # word gets round: after so many seconds without a special guest the next to arrive is one
const MOST := 3                            # wishes at a time
const HARD := 1.5                          # thanks for what takes more than a guide

## What a guest gives, by kind.
const GIVES := {"king": "gem", "tycoon": "cash", "star": "heart", "astronaut": "smile"}
const GEMS := 1.0
const SECONDS := 15.0                      # of the income of the city
const HEARTS := 4.0
const FAME := 0.02                         # public interest

const ICONS := {"tour": "guide", "line": "ticket", "room": "bed"}      # a photo has that of its decoration

## {t = the guest, guest = which kind, kind = tour, line, room or decor, what = sight or decoration}, the oldest first.
static var wishes: Array[Dictionary] = []
static var job := {}                       # the one being seen to: {wish, t = seconds left}, or empty
static var look := 0.0
static var since := 0.0                    # seconds since the last special guest came

static func level() -> int: return clampi(int(Game.w.get("concierge", 0)), 0, COSTS.size())
static func can_promote() -> bool: return level() < COSTS.size() and Game.gems >= COSTS[level()]
static func promote() -> bool:
	if level() >= COSTS.size() or not Gems.pay(COSTS[level()]): return false
	if not level(): since = SURE[0]        # the first one right away, to see what it is about
	Game.w.concierge = level() + 1
	return true

static func begin() -> void:
	wishes = []
	job = {}
	look = 0.0
	since = SURE[0] / 2

static func due() -> bool: return level() > 0 and since >= SURE[level() - 1]

# ---- wishes ----
static func _sights(t: Tourism.Tourist) -> Array:
	return Game.tourism.opened().filter(func(id): return Game.is_open(id) and Economy.has_queue(id) and id not in t.done and t.goal != id)

## Everything this guest could ask for just now, as [kind, what].
static func _ideas(t: Tourism.Tourist) -> Array:
	var all := []
	for id in _sights(t):
		all.append(["tour", id])
		if Economy.can_fast(id): all.append(["line", id])
	if Hotel.exists() and Daily.on() and not t.room and t.nights == 0 and Game.hour() >= 14 and Game.hour() < 22: all.append(["room", ""])
	for q in Gems.list(): all.append(["decor", q.id])
	return all

## One wish, first the kind and then what: most of the time one that can come true, now and then a hint at what the city lacks.
static func _think_of(t: Tourism.Tourist) -> Dictionary:
	var all := _ideas(t).map(func(q): return {"t": t, "guest": t.guest, "kind": q[0], "what": q[1]})
	var can := all.filter(func(q): return lacks(q) == "")
	if can and randf() < 0.75: all = can
	var kinds := {}
	for q in all: kinds.get_or_add(q.kind, []).append(q)
	return kinds.values().pick_random().pick_random() if kinds else {}

static func wish(t: Tourism.Tourist) -> void:
	t.asked = true
	var q := _think_of(t)
	if q.is_empty(): return
	wishes.append(q)
	Game.wish_made.emit(q)

## What is missing for it, as a sentence, or "".
static func lacks(q: Dictionary) -> String:
	match q.kind:
		"tour": return "" if Game.s.guides.has(q.what) else Game.t("Needs a guide there.")
		"line": return "" if Economy.has_fast(q.what) else Game.t("Needs a fast lane there.")
		"room": return "" if Game.tourism.sleepers() < Hotel.beds() else Game.t("Needs a free bed in the hotel.")
	return "" if Gems.is_up(q.what) else Game.t("Needs this decoration: %s.") % Game.t(Gems.decor(q.what).name)

static func text(q: Dictionary) -> String:
	match q.kind:
		"tour": return Game.t("A private tour: %s") % Texts.site_name(q.what)
		"line": return Game.t("No waiting: %s") % Texts.site_name(q.what)
		"room": return Game.t("A room for tonight")
	return Game.t("A photo: %s") % Game.t(Gems.decor(q.what).name)

## Is it still worth anything to them?
static func _stands(q: Dictionary) -> bool:
	var t: Tourism.Tourist = q.t
	if t.state == "leave" or not Game.tourism.all.has(t): return false
	match q.kind:
		"tour", "line": return q.what not in t.done and not (t.goal == q.what and t.state in ["queue", "visit", "out"]) and Game.is_open(q.what)
		"room": return not t.room and t.nights == 0
	return true

static func can_grant(q: Dictionary) -> bool: return level() > 0 and job.is_empty() and q in wishes and lacks(q) == ""

static func grant(q: Dictionary) -> bool:
	if not can_grant(q): return false
	wishes.erase(q)
	job = {"wish": q, "t": TIME[level() - 1]}
	if q.kind == "room": _book(q.t)         # nobody else gets that bed
	elif q.kind in ["tour", "line"]: q.t.invited = q.what      # there they go next, even if they were about to leave, see Tourism._pick
	return true

static func _book(t: Tourism.Tourist) -> void:
	t.booked = true
	t.stay += maxf(0.0, 20.0 - Game.hour())      # they have the afternoon as well now
	t.wants += 2

static func tick(dt: float) -> void:
	if not level(): return
	since += dt
	if not job.is_empty():
		job.t -= dt
		if job.t <= 0: _done()
	look -= dt
	if look > 0: return
	look = 1.0
	for q in wishes.filter(func(q): return not _stands(q)): wishes.erase(q)
	if wishes.size() >= MOST: return
	for t in SpecialGuests.in_town():
		if not t.asked and t.state in ["walk", "queue", "visit", "park"]:
			wish(t)
			return

static func _done() -> void:
	var q: Dictionary = job.wish
	job = {}
	var n := thanks(q)
	match GIVES[q.guest]:
		"gem": Game.w.gems += int(n)
		"cash": Economy.earn(n)
		"heart":
			Game.s.hearts = Happiness.hearts() + int(n)
			Game.s.hearts_ever = int(Game.s.get("hearts_ever", 0)) + int(n)
		"smile": Game.s.mood = minf(1.0, Happiness.mood() + n)
	Game.s.wishes = int(Game.s.get("wishes", 0)) + 1
	Game.wish_granted.emit(q, thanks_text(q, n))

# ---- thanks ----
static func thanks(q: Dictionary) -> float:
	var x: float = THANKS[maxi(1, level()) - 1] * (1.0 if q.kind == "tour" else HARD)
	match GIVES[q.guest]:
		"gem": return roundf(GEMS * x)
		"cash": return maxf(15.0, Economy.income_in(Game.city) * Economy.efficiency() * SECONDS) * x
		"heart": return roundf(HEARTS * x)
	return FAME * x

static func thanks_text(q: Dictionary, n := thanks(q)) -> String:
	return "+%d%%" % roundi(n * 100) if GIVES[q.guest] == "smile" else "+" + Texts.fmt(n)
