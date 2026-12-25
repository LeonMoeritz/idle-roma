class_name Tips extends Coach
## After the tutorial: explains every part of the game once, when it first matters. The card never holds anything up: the city and the
## menus go on working around it. It goes when it was read, or when the player has done by themselves what it is about.
## Game.w.tips holds what has been explained, Game.w.tips_on whether the player wants any (Settings, Help, where all of them can be
## read again). A new tip: a line in ALL, its words in words(), when it comes in _due(), who does not need it in _known().

## at: the panel it is about, with its page. opens: opening that page brings the tip as well, however far the player is.
## now: it will not wait, for what it is about is soon over. The first one that is due comes first.
const ALL := {
	"call": {"at": "service", "now": true},
	"vip": {"icon": "star", "now": true},
	"pot": {"icon": "coin", "at": "land"},
	"sight": {"icon": "temple", "at": "land"},
	"goals": {"icon": "goals", "at": "goals"},
	"line": {"icon": "ticket", "at": "land"},
	"guide": {"icon": "guide", "at": "land"},
	"transport": {"icon": "bus", "at": "projects/transit", "opens": true},
	"projects": {"icon": "crane", "at": "projects/projects"},
	"many": {"icon": "up", "at": "land"},
	"mood": {"icon": "smile", "at": "figures/interest", "opens": true},
	"rule": {"at": "figures/interest"},
	"night": {"icon": "moon"},
	"watch": {"icon": "watch"},
	"festa": {"icon": "festa", "at": "festa", "opens": true},
	"policies": {"icon": "heart", "at": "projects/policies", "opens": true},
	"world": {"icon": "globe"},
	"hotel": {"icon": "hotel", "at": "hotel", "opens": true},
	"desk": {"icon": "ticket", "at": "land"},
	"service": {"at": "service", "opens": true},
	"fast": {"icon": "heart", "at": "land"},
	"guest": {"icon": "crown"},
	"decor": {"icon": "banner", "at": "projects/decor", "opens": true},
	"manager": {"icon": "manager", "at": "staff/manager", "opens": true},
	"marketing": {"icon": "marketing", "at": "staff/marketing", "opens": true},
	"digs": {"icon": "dig", "at": "staff/digs", "opens": true},
	"concierge": {"icon": "concierge", "at": "staff/concierge", "opens": true},
}
const FIRST := 15.0          # seconds of peace when a city has just been opened, or the tutorial has ended ...
const GAP := 45.0            # ... and after each tip
const LOOK := 1.0            # seconds between two looks at what is due

var tip := ""                # the one on the card
var who := ""                # the sight it is about
var there := false           # is its panel open? Then nothing has to be shown any more
var quiet := FIRST           # so long nothing comes by itself
var look := 0.0
var place := ""              # the panel that was open at the last look

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = ui.root.theme
	if main.shot.has("tip"): _open(main.shot.tip)

static func on() -> bool: return Game.w.get("tips_on", true)
## What is special about a city is told in each of them.
static func _key(id: String) -> String: return "rule_" + Game.city if id == "rule" else id
static func seen(id: String) -> bool: return Game.w.tips.has(_key(id))
## All that has been explained so far, for the help page.
static func read() -> Array: return ALL.keys().filter(func(id): return seen(id) and (id not in ["service", "call"] or CityService.exists()))

static func picture(id: String) -> String:
	match id:
		"rule": return CityRule.TEXTS[Game.city][0]
		"service", "call": return CityService.info().get("icon", "crane")
	return ALL[id].icon

## Heading and words.
static func words(id: String) -> Array:
	match id:
		"pot": return [Game.t("The fountain is full"), Game.t("Coins stay in the water until you collect them, and no more fit in now. Tap the fountain to empty it. Later you can hire somebody who does it for you.")]
		"sight": return [Game.t("A new sight is within reach"), Game.t("You have enough money to open another sight. The more there is to see, the more each guest spends in your city.")]
		"goals": return [Game.t("Goal reached"), Game.t("Goals show what to do next, and each one earns gems. Collect them here.")]
		"line": return [Game.t("The line is full"), Game.t("Guests who find no room in line walk on, and that spoils their day. A better waiting line holds more people and sells tickets faster.")]
		"guide": return [Game.t("Hire somebody"), Game.t("Guides make tours run twice as fast, so more guests get in. At a fountain a keeper collects the coins for you.")]
		"transport": return [Game.t("More room in town"), Game.t("Only so many tourists fit into the city at once. Parking, buses and trains bring more of them and make room.")]
		"projects": return [Game.t("City projects"), Game.t("Every project raises all the income of this city for good. You can afford the first one.")]
		"many": return [Game.t("Upgrade faster"), Game.t("Tired of tapping? x10 and Max at the top of the panel buy many levels at once.")]
		"mood": return [Game.t("What guests think of you"), Game.t("Long waits and full sights spoil their day. Happy guests spend more, and some leave a heart when they go home.")]
		"rule": return [Game.t(CityRule.TEXTS[Game.city][1]), Game.t("Every city has its own ways. %s") % Game.t(CityRule.TEXTS[Game.city][2])]
		"night": return [Game.t("Closed for the night"), Game.t("Some sights have opening hours. A moon on the sign means that a sight is closed and earns nothing until it opens again.")]
		"watch": return [Game.t("Where is everybody?"), Game.t("The button with the eye lights up every tourist in town, even behind houses. A ring is somebody inside a building or a bus.")]
		"festa": return [Game.t("Time for a Festa"), Game.t("For %d gems all income doubles for %d minutes. It pays best while the town is full.") % [Game.data.festa.gems, Game.data.festa.seconds / 60]]
		"policies": return [Game.t("Hearts buy policies"), Game.t("Every policy has a good side and a price in red. You can switch them on and off at any time.")]
		"world": return [Game.t("The world is waiting"), Game.t("Your stars have opened a new city. Each city has money of its own and begins with none. Gems and staff count everywhere.")]
		"hotel": return [Game.t("A hotel for the night"), Game.t("Without a hotel everybody goes home in the evening. Hotel guests pay for the night and see more the next day.")]
		"desk": return [Game.t("Second ticket desk"), Game.t("One of your lines is good enough for a second desk now. Then two guests are served at a time.")]
		"service": return [Game.t(CityService.info().get("name", "")), Game.t("Every city has a service of its own. %s") % Game.t(CityService.info().get("text", ""))]
		"call": return [Game.t("We are needed!"), Game.t("Something has happened at a sight. Send the crew and choose: hearts, or double pay there for a while.")]
		"fast": return [Game.t("Fast lane"), Game.t("Hearts also buy fast lanes. Some guests pay 50% more to skip the line.")]
		"vip": return [Game.t("A famous guest"), Game.t("Look for the golden shimmer: %s is in town. A tap brings money and 3 gems.") % Texts.vip_name()]
		"guest": return [Game.t("A special guest"), Game.t("Kings, tycoons, film stars and astronauts pay %d times as much as others. Decorations bring more of them.") % SpecialGuests.SPENDS]
		"decor": return [Game.t("Make the city shine"), Game.t("Decorations cost gems and make the city more attractive. That brings special guests, who pay %d times as much.") % SpecialGuests.SPENDS]
		"manager": return [Game.t("Money while you are away"), Game.t("Your cities earn while the game is closed, but less, and only for some hours. A town manager gets more out of that time.")]
		"marketing": return [Game.t("A sight on the poster"), Game.t("The marketing manager draws more guests to one sight. Choose one that has room for them.")]
		"digs": return [Game.t("Treasures in the ground"), Game.t("The archaeologist digs for hours, also while the game is closed. A new find makes its sight famous for a day.")]
		"concierge": return [Game.t("Wishes of special guests"), Game.t("The concierge makes them come true, and every guest says thanks in a way of their own.")]
	return ["", ""]

# ---- when ----
## Has the player found it already? Then it is never explained.
func _known(id: String) -> bool:
	match id:
		"pot", "guide": return not Game.guides.is_empty()
		"sight": return _open_sights().size() > 1
		"goals": return not Game.s.quests.is_empty()
		"line": return Game.s.lines.values().any(func(l): return int(l) > 0)
		"transport": return Economy.bus_level() > 0 or Economy.transit_list().any(func(t): return Economy.transit_stars(t.id) > 0)
		"projects": return Game.data.city.projects.any(func(p): return p.id != "bus" and Economy.has_project(p.id))
		"many": return ui.buy != "1"
		"watch": return main.watch.on
		"festa": return Game.w.festa > 0
		"policies": return not Game.s.policies.is_empty()
		"world": return Game.w.cities.size() > 1
		"hotel": return Hotel.level() > 0
		"desk": return not Game.s.desks.is_empty()
		"service": return CityService.level() > 0
		"call": return int(Game.s.helped) > 0 or CityService.job.get("state", "") == "sent"
		"fast": return not Game.s.fast.is_empty()
		"vip": return int(Game.s.vips) > 0
		"decor": return not Game.s.decor.is_empty()
		"manager": return Gems.level() > 0
		"marketing": return Marketing.level() > 0
		"digs": return Archaeology.level() > 0
		"concierge": return Concierge.level() > 0
	return false

## Does it matter now? Finds out which sight it is about as well.
func _due(id: String) -> bool:
	var T := Game.tourism
	match id:
		"pot": return _sight(func(k): return Economy.is_fountain(k) and Economy.lv(k) and Economy.pot(k) >= Economy.pot_cap(k) * 0.95)
		"sight": return _sight(func(k): return not Economy.lv(k) and Game.coins >= float(Game.site(k).unlock))
		"goals": return Goals.open().any(func(o): return o.done)
		"line": return _sight(func(k): return Economy.lv(k) and Economy.has_queue(k) and T.queue_len(k) >= T.max_queue(k) and Game.coins >= Economy.line_cost(k))
		"guide": return _sight(func(k): return Economy.lv(k) and not Economy.sells(k) and Game.coins >= float(Game.site(k).guide))
		"transport": return T.in_city() >= T.city_cap() * 0.9 and (Economy.can_improve_bus() or Economy.transit_list().any(func(t): return Economy.can_improve_transit(t.id)))
		"projects": return Game.data.city.projects.any(func(p): return p.id != "bus" and Game.coins >= float(p.cost))
		"many": return _sight(func(k): return Economy.lv(k) and Economy.can_buy(k) >= 10)
		"mood": return int(T.stats().left) >= 15
		"rule": return int(T.stats().total_visits) >= 60 and seen("mood")
		"night": return _sight(func(k): return Economy.lv(k) and not Game.is_open(k))
		"watch": return T.in_city() >= 40
		"festa": return Game.gems >= int(Game.data.festa.gems) and not Game.s.quests.is_empty() and T.in_city() >= T.city_cap() * 0.7
		"policies": return Happiness.hearts() >= Policies.COSTS[0]
		"world": return Game.cities.keys().any(func(c): return not Game.w.cities.has(c) and Economy.is_open_city(c))
		"hotel": return Hotel.can_improve()
		"desk": return _sight(func(k): return Economy.lv(k) and Economy.has_queue(k) and T.line_level(k) >= Economy.DESK_FROM and Game.coins >= Economy.desk_cost(k))
		"service": return CityService.exists() and CityService.can_buy()
		"call": return CityService.job.get("state", "") == "open"
		"fast": return seen("policies") and Happiness.hearts() >= Economy.fast_cost() and _sight(func(k): return Economy.lv(k) and Economy.can_fast(k))
		"vip": return main.people.vip != null and main.people.vip.state != "gone"
		"guest": return _guest() != null
		"manager": return Game.gems >= Gems.COSTS[0]
		"decor": return Game.gems >= int(Gems.DECOR[0].cost) and (seen("manager") or Gems.level() > 0)
		"marketing": return Marketing.can_promote() and Gems.level() > 0
		"digs": return Archaeology.can_promote() and Gems.level() > 0
		"concierge": return Concierge.can_promote() and Gems.level() > 0
	return false

func _open_sights() -> Array: return Game.sites.filter(func(k): return Economy.lv(k) > 0)

func _sight(fits: Callable) -> bool:
	var i := Game.sites.find_custom(fits)
	if i >= 0: who = Game.sites[i]
	return i >= 0

func _guest() -> People.Person:
	for t in SpecialGuests.in_town(): if t.body and not t.body.hidden: return t.body
	return null

## The panel on screen and its page, written as `at` in ALL.
func _where() -> String:
	match ui.mode:
		"projects": return "projects/" + ui.tab
		"staff": return "staff/" + ui.staff
		"figures": return "figures/" + ui.figure
	return ui.mode

func _at_place(id: String) -> bool:
	var at: String = ALL[id].get("at", "")
	return at != "" and at == _where() and (at != "land" or ui.land == who)

# ---- every frame ----
func update(dt: float) -> void:
	# nothing over the title, the tutorial, the globe, or a city that is there for a check
	var free: bool = on() and not ui.title and not ui.tutor and int(Game.w.tutorial) < 0 and not main.globe.on and not main.flying and not Game.full and not main.preview
	if main.shot.has("tip"): free = true
	elif not main.shot.is_empty(): return
	visible = free and (ui.mode == "" or tip != "" and _at_place(tip))
	if not free:
		quiet = maxf(quiet, FIRST)
		return
	quiet -= dt
	look -= dt
	if place != _where():      # a page was opened: what it is about is explained at once
		place = _where()
		look = minf(look, 0.3)
	if look <= 0:
		look = LOOK
		if tip == "": _next()
		elif _known(tip) and not main.shot.has("tip"): _done()
		elif ALL[tip].has("now") and not _due(tip) and not main.shot.has("tip"): _close()      # too late; another time
	if tip == "" or not visible: return
	if there != _at_place(tip): _make_card()
	place_card()

func _next() -> void:
	for id: String in ALL:
		if seen(id): continue
		if _known(id):
			Game.w.tips[_key(id)] = 1
			continue
		if ui.mode != "":
			if not ALL[id].has("opens") or not _at_place(id): continue
		elif quiet > (GAP - 5.0 if ALL[id].has("now") else 0.0) or not _due(id): continue
		_open(id)
		return

func _open(id: String) -> void:
	tip = id
	if who == "" or not Game.sites.has(who): who = Game.sites[0]
	_make_card()

func _make_card() -> void:
	there = _at_place(tip)
	var t := words(tip)
	var ok := func():
		ui.sound("tap")
		_done()
	var foot: Array = [UiKit.wide(Control.new())]
	if there or tip == "night": foot.append(gold_button(Game.t("Got it"), ok))
	else: foot += [plain_button(Game.t("Got it"), ok), gold_button(Game.t("Show me"), _show_me)]
	show_card([advice(picture(tip), t[0], t[1]), UiKit.row(14, foot)])

## Read, or not needed any more.
func _done() -> void:
	Game.w.tips[_key(tip)] = 1
	Game.save()
	_close()

func _close() -> void:
	tip = ""
	quiet = GAP
	if card: card.queue_free()
	card = null

## Goes to what the tip is about.
func _show_me() -> void:
	var id := tip
	_done()
	match id:
		"call": ui.open_call()
		"service": ui.open_service()
		"hotel": ui.open_hotel()
		"world":
			ui.sound("tap")
			ui.world.open()
		"watch":
			ui.sound("tap")
			if not main.watch.on: ui.toggle_watch()
		"vip": if main.people.vip: _look_at(main.people.vip)
		"guest": if _guest(): _look_at(_guest())
		_:
			if ALL[id].at == "land":
				ui.open(who)
				return
			ui.sound("tap")
			var at: PackedStringArray = ALL[id].at.split("/")
			match at[0]:
				"projects": ui.tab = at[1]
				"staff": ui.staff = at[1]
				"figures": ui.figure = at[1]
			ui.show_panel(at[0])

func _look_at(p: People.Person) -> void:
	ui.sound("tap")
	main.camera.look(p.pos.x, p.pos.z, 34.0)
