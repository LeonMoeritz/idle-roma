extends Node
## How fast does a city grow? Somebody plays it without a screen: the tourists of the game walk by timers, and every few seconds the
## cheapest thing that can be bought is bought. Prints when each sight opens and what the city earns by then. Run it after every
## change of data/prices.json:
##   godot --headless --path . res://tools/pace.tscn -- city=rome hours=6
## days=1 prints a line for every day of the game as well. Nothing is saved.

const SAVES := 10.0          # rather something new that costs up to ten levels than one level more
const EVERY := 20            # steps of the tourists between two looks at the shop

var clock := 0.0

func _ready() -> void:
	var arg := {"city": "rome", "hours": "6"}
	for a in OS.get_cmdline_user_args(): if a.contains("="): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Game.saving = false
	seed(7)
	Game.w = Game.fresh_world()
	Game.s = {}
	Game.enter(arg.city)
	Game.started = true
	Game.discovered.connect(func(id): print("%5.1f h  NEW %s, %d stars" % [clock / 3600.0, id, Economy.stars()]))
	var t := 0.0
	var day := 0
	var seen := {}
	var bought := {}
	while t < float(arg.hours) * 3600.0:
		for i in EVERY: Game.tick(Tourism.STEP)
		t += EVERY * Tourism.STEP
		clock = t
		for id in Game.sites: if Economy.is_fountain(id): Economy.collect(id)
		while _buy(bought): pass
		for id in Game.sites:
			for l in [1, 25, 50, 100, 200]:
				var k := "%s %d" % [id, l]
				if Economy.lv(id) < l or seen.has(k): continue
				seen[k] = true
				if l == 1 or l >= 100: _tell(t, "%s, level %d" % [id, l])
		if int(t / float(Game.data.day.seconds)) > day:
			day += 1
			if arg.has("days"): _tell(t, "day %d" % day)
	_tell(t, "the end")
	print(bought, "  ", Game.s.levels, "  transit ", Game.s.transit, "  projects ", Game.s.projects.keys(), "  hotel ", Hotel.level(), "  hall ", TownHall.level(), "  lab ", Specialist.level(), "  items ", Game.w.items, " here ", Game.s.items, "  gems ", Game.gems)
	for id in Game.sites:
		if Economy.lv(id): print("  %-12s a guest pays %8s   %4d visits a day   %8s a day" % [id, Texts.money(Game.tourism.price(id)), Game.tourism.visits_per_day(id), Texts.fmt(Game.tourism.site_per_day(id))])
	get_tree().quit()

func _tell(t: float, what: String) -> void:
	print("%5.1f h  %-24s earns %8s a day, has %8s, %3d guests a day, %2d stars, away it counts %s a day" % [t / 3600.0, what, Texts.fmt(Economy.per_day()), Texts.fmt(Game.coins), Game.tourism.arrivals_per_day(), Economy.stars_in(Game.city), Texts.fmt(Economy.income_in(Game.city) * Economy.efficiency() * float(Game.data.day.seconds))])

## The cheapest of everything there is, if there is money for it.
func _buy(bought: Dictionary) -> bool:
	var least := INF
	var what := ""
	var how := Callable()
	var shop := []
	for id in Game.sites:
		if not Economy.lv(id):
			shop.append(["sight", float(Game.site(id).unlock), Economy.unlock.bind(id)])
			continue
		shop.append(["level", Economy.cost(id), Economy.upgrade.bind(id, "1")])
		if not Game.s.guides.has(id): shop.append(["guide", float(Game.site(id).guide), Economy.hire.bind(id)])
		if not Economy.has_queue(id): continue
		if Game.tourism.line_level(id) < Tourism.LINE_MAX: shop.append(["line", Economy.line_cost(id), Economy.upgrade_line.bind(id)])
		elif not Economy.has_desk(id): shop.append(["desk", Economy.desk_cost(id), Economy.second_desk.bind(id)])
	for p in Game.data.city.projects: if p.id != "bus" and not Economy.has_project(p.id): shop.append(["project", float(p.cost), Economy.build.bind(p.id)])
	if Economy.bus_level() < Economy.HUB_MAX: shop.append(["bus", Economy.bus_cost(), Economy.improve_bus])
	for q in Economy.transit_list(): if Economy.transit_level(q.id) < Economy.transit_max(q.id): shop.append([q.id, Economy.transit_cost(q.id), Economy.build_transit.bind(q.id)])
	if Hotel.exists() and Hotel.level() < Hotel.MAX: shop.append(["hotel", Hotel.cost(), Hotel.improve])
	if TownHall.level() < TownHall.MAX: shop.append(["hall", TownHall.cost(), TownHall.improve])
	if Specialist.level() < Specialist.MAX: shop.append(["lab", Specialist.cost(), Specialist.improve])
	const NEEDS := {"guide": "guide", "line": "line", "desk": "line", "project": "projects", "hotel": "hotel", "hall": "hall", "lab": "lab", "sight": "", "level": ""}      # the rest is transport
	for q in shop:
		var need: String = NEEDS.get(q[0], "transit")
		if need and not Discovery.knows(need): continue
		var x: float = q[1] * (SAVES if q[0] == "level" else 1.0)
		if x >= least: continue
		what = q[0]
		least = x
		how = q[2]
	if what == "level": least /= SAVES
	if least > Game.coins or not how.is_valid() or not how.call(): return false
	bought[what] = bought.get(what, 0) + 1
	return true
