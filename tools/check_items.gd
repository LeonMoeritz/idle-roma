extends Node
## Does the town hall keep its word? Items go in, out and from city to city, people are hired, specialists travel and come back, and
## saves from before there were any of them still open. Runs in tools/check_cities.sh; prints what is wrong. Nothing is saved:
##   godot --headless --path . res://tools/check_items.tscn

var wrong := 0

func ok(what: String, right: bool) -> void:
	if right: return
	wrong += 1
	print("WRONG   ", what)

func near(a: float, b: float) -> bool: return absf(a - b) < 0.0001

func _ready() -> void:
	Game.saving = false
	seed(5)
	_fresh("rome")
	_places()
	_specialist()
	_people()
	_every_item()
	_old_save()
	print("ok      items: %d of them, in and out of %d town halls" % [Items.all.size(), Game.cities.size()] if wrong == 0 else "FAILED  items: %d wrong" % wrong)
	get_tree().quit(int(wrong > 0))

func _fresh(c: String) -> void:
	Game.w = Game.fresh_world()
	Game.s = {}
	Game.enter(c)
	Game.started = true
	Discovery.everything()
	Game.coins = 1e9
	Game.w.gems = 1000

func _places() -> void:
	ok("a new city has a town hall with one place", TownHall.level() == 1 and Items.places_left() == 1 and Policies.slots() == 1)
	Items.give("rome_eagle")
	Items.give("p_chef")
	ok("the first item finds a place", Items.place("rome_eagle"))
	ok("the second does not", not Items.place("p_chef") and Items.placed() == ["rome_eagle"])
	ok("money for all levels", TownHall.steps() == TownHall.MAX - 1 and Specialist.steps() == Specialist.MAX)
	for l in range(2, TownHall.MAX + 1): ok("level %d" % l, TownHall.improve() and TownHall.level() == l and Items.places_left() == TownHall.ITEMS[l - 1] - 1 and Policies.slots() == TownHall.POLICIES[l - 1])
	ok("no level after the last", not TownHall.improve() and TownHall.steps() == 0)
	ok("not the same one twice", not Items.place("rome_eagle"))
	ok("the second item", Items.place("p_chef"))
	ok("the last one of its kind is not for sale", not Items.sell("rome_eagle"))
	Items.give("rome_eagle")
	var gems := Game.gems
	ok("a second one is", Items.sell("rome_eagle") and Game.gems == gems + Items.WORTH[Items.item("rome_eagle").rare] and Items.owned("rome_eagle") == 1)
	# to another city and back
	Game.enter("paris", true)
	Game.coins = 1e9
	ok("a city of its own", Items.placed() == [] and Items.spare("rome_eagle") == 0 and not Items.place("rome_eagle"))
	ok("fetched from Rome", Items.fetch("rome_eagle") and Items.placed() == ["rome_eagle"] and Items.placed("rome") == ["p_chef"])
	ok("no room for more", not Items.fetch("p_chef") and Items.placed("rome") == ["p_chef"])
	ok("out", Items.take_out("rome_eagle") and Items.spare("rome_eagle") == 1 and Items.placed() == [])
	Game.enter("rome", true)
	ok("Rome has kept the other one", Items.placed() == ["p_chef"])

func _specialist() -> void:
	_fresh("cairo")
	ok("nobody to send out without a house", not Specialist.start(0))
	for l in range(1, Specialist.MAX + 1):
		ok("house %d" % l, Specialist.improve() and Specialist.level() == l)
		ok("chances %d" % l, near(Specialist.odds().reduce(func(a, b): return a + b, 0.0), 1.0) and near(Specialist.best_odds(3).reduce(func(a, b): return a + b, 0.0), 1.0))
		if l > 1: ok("level %d finds rarer things" % l, Specialist.odds(l)[4] >= Specialist.odds(l - 1)[4] and Specialist.odds(l)[0] < Specialist.odds(l - 1)[0])
	ok("off they go", Specialist.start(2) and Specialist.away() and not Specialist.ready() and not Specialist.idle())
	ok("not back yet", not Specialist.collect() and not Specialist.start(0))
	Game.s.trip.until = Game.now() - 1
	Game.enter("rome", true)
	ok("back in another city", Specialist.ready("cairo") and Specialist.collect("cairo") and not Specialist.away("cairo"))
	var n: int = Game.w.items.values().reduce(func(a, b): return a + b, 0)
	ok("three finds, all from Cairo", n == Specialist.FINDS[2] and Game.w.items.keys().all(func(id): return Items.item(id).city == "cairo"))
	Game.enter("cairo", true)
	ok("a sight is famous", Specialist.famous() in Game.sites and Specialist.pull(Specialist.famous()) > 1)
	Specialist.start(0)
	Specialist.call_off()
	ok("called back with nothing", Specialist.idle())
	var gems := Game.gems
	for i in 400:
		if Game.s.get("whole", false): break
		Specialist.start(2)
		Game.s.trip.until = Game.now() - 1
		Specialist.collect()
	ok("everything found, once", Specialist.complete("cairo") and Game.s.whole and Game.gems == gems + Specialist.PRIZE)

func _people() -> void:
	_fresh("berlin")
	Game.w.gems = 0
	TownHall.invite("p_mime")
	ok("somebody waits", TownHall.visitor() == "p_mime" and not TownHall.hire())
	Game.w.gems = 100
	ok("hired and at work", TownHall.hire() and Items.placed() == ["p_mime"] and TownHall.visitor() == "" and Game.gems == 100 - TownHall.price_of("p_mime"))
	TownHall.invite()
	ok("another one", TownHall.visitor() not in ["", "p_mime"])
	TownHall.tick(TownHall.STAY + 1)
	ok("who has left again", TownHall.visitor() == "")
	var t := 0.0
	while TownHall.visitor() == "" and t < 9999:
		TownHall.tick(10)
		t += 10
	ok("the next one comes by themselves", t > 100 and t < TownHall.EVERY[0] + 20)
	for q in Items.people(): if not Items.has(q.id): Items.give(q.id)
	TownHall.send_away()
	TownHall.invite()
	ok("nobody left to come", TownHall.visitor() == "")

## Each item alone in every city: no factor out of hand, and nothing without any effect at home.
func _every_item() -> void:
	for c in Game.cities:
		_fresh(c)
		for id: String in Items.all:
			var q := Items.item(id)
			Game.s.items = [id]
			Items.forget()
			for k: String in Items.EFFECTS:
				for site in [""] + Game.sites:
					var x := TownHall.effect(k, 0.0 if k in Items.SUMS else 1.0, site)
					ok("%s in %s: %s is %s" % [id, c, k, x], is_finite(x) and (k in Items.SUMS or x > 0.2 and x < 3))
			if q.get("city", "") == c: ok("%s does nothing at home" % id, q.gives.keys().any(func(k): return Items.works(q, k)))
	for q in Items.book.sets:
		Game.s.hall = 5
		Game.s.items = q.items.duplicate()
		Items.forget()
		ok("the set %s" % q.id, q in Items.sets_in())

## One archaeologist for all cities, hired with gems, and places for policies that came with stars.
func _old_save() -> void:
	_fresh("rome")
	for k in ["hall", "lab", "items"]: Game.s.erase(k)
	Game.s.levels = {}
	for id in Game.sites: Game.s.levels[id] = 100
	Game.s.active = Policies.ALL.keys().slice(0, 2)
	for id in Game.s.active: Game.s.policies[id] = 1
	Game.s.finds = {"eagle": 1, "denarius": 2}
	Game.w.erase("items")
	Game.w.archaeologist = 2
	Game.w.dig = {"city": "rome", "find": "eagle", "until": 0}
	var gems := Game.gems
	Specialist.from_archaeologist(Game.w)
	ok("what they had cost is paid back", Game.gems == gems + 60 + 180 and not Game.w.has("archaeologist") and not Game.w.has("dig"))
	ok("their finds are items: %s" % Game.w.items, Items.owned("rome_eagle") == 2 and Items.owned("rome_denarius") == 2)
	Game.enter("rome")
	ok("no policy is lost: level %d, %s" % [TownHall.level(), Game.s.active], Policies.active().size() == 2 and Policies.slots() >= 2)
	ok("the new things are there", Items.placed() == [] and Specialist.level() == 0)
