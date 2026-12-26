extends Node
## Small rules a player relies on: the time a device sleeps counts as time away, a save survives the way to another device, one tap buys
## what the button says, and all goals can be claimed at once. Runs in tools/check_cities.sh; prints what is wrong. Writes into user://,
## so only without a save of one's own there:
##   XDG_DATA_HOME=$(mktemp -d) godot --headless --path . res://tools/check_rules.tscn

var wrong := 0
var woken := 0

func ok(what: String, right: bool) -> void:
	if right: return
	wrong += 1
	print("WRONG   ", what)

func _ready() -> void:
	if FileAccess.file_exists(SaveFile.SAVE):
		print("FAILED  rules: there is a saved game, it stays untouched. Run it with XDG_DATA_HOME=$(mktemp -d)")
		get_tree().quit(1)
		return
	Game.woke.connect(func(): woken += 1)
	_fresh()
	_sleep()
	_levels()
	_goals()
	_prices()
	_other_cities()
	_save()
	_old_hearts()
	_old_policies()
	print("ok      rules" if wrong == 0 else "FAILED  rules: %d wrong" % wrong)
	get_tree().quit(int(wrong > 0))

func _fresh() -> void:
	Game.w = Game.fresh_world()
	Game.w.seen = true
	Game.s = {}
	Game.enter("rome")
	for id in Game.sites: Game.s.levels[id] = 50

func _sleep() -> void:
	Game.s.last = Game.now() - 30
	Game.wake()
	ok("half a minute is no time away", woken == 0 and Game.away == 0)
	var had := Game.coins
	var hour := Economy.income_in("rome") * Economy.efficiency() * Gems.rate() * 3600
	Game.s.last = Game.now() - 2 * 3600
	Game.save()      # even if something saves before the next frame
	ok("two hours asleep are paid", woken == 1 and absf(Game.coins - had - 2 * hour) < 0.01 * hour)
	ok("and can be shown", absf(Game.away - 2 * hour) < 0.01 * hour and absf(Game.away_for - 7200) < 5)
	Game.wake()
	ok("but only once", woken == 1)
	Game.s.last = Game.now() - 90 * 3600
	Game.wake()
	ok("no more than so many hours count", absf(Game.away - (2 + Gems.hours()) * hour) < 0.01 * hour)
	Game.forget_away()
	Game.s.last = Game.now() + 5000
	Game.wake()
	ok("a clock that was set back costs nothing", woken == 2)
	Game.s.last = Game.now()

func _levels() -> void:
	var id := Game.sites[1]
	for q in [[1, 9], [10, 15], [49, 1], [50, 50], [100, 100], [200, 50], [260, 40]]:
		Game.s.levels[id] = q[0]
		ok("from level %d to the next star" % q[0], Economy.amount(id, "star") == q[1])
	Game.s.levels[id] = 10
	Game.coins = Economy.cost(id, 7)
	ok("x10 buys the 7 there is money for", Economy.amount(id, "10") == 7 and Economy.upgrade(id, "10") and Economy.lv(id) == 17)
	ok("and offers one if there is none", Economy.amount(id, "10") == 1 and not Economy.upgrade(id, "10"))
	Game.coins = Economy.cost(id, 8)
	ok("right up to the star", Economy.upgrade(id, "star") and Economy.site_stars(id) == 2 and Game.coins < 1)
	ok("seconds until there is money", Economy.seconds_to(0) == 0 and Economy.seconds_to(1e6) > 0)
	ok("in words", Texts.soon(0) == "" and Texts.soon(INF) == "" and Texts.soon(61).ends_with("2m") and Texts.soon(51).ends_with("1m") and Texts.soon(3599).ends_with("1h"))

func _goals() -> void:
	for id in Game.sites: Game.s.levels[id] = 100
	var many := Goals.ready().size()
	var had := Game.gems
	var got := Goals.claim_all()
	ok("all goals at once", many > 1 and got > 0 and Game.gems == had + got and Goals.ready().is_empty())

## City service and fast lanes: money first, gems for the last level.
func _prices() -> void:
	Game.gems = 0
	Game.coins = 1e9
	var had: float = Game.coins
	ok("a fast lane costs money", Economy.fast_lane("colosseum") and is_equal_approx(had - Game.coins, Economy.fast_cost("colosseum")) and not Economy.fast_lane("colosseum"))
	Game.coins = Game.prices.service[0] + Game.prices.service[1]
	ok("so do two levels of the city service", CityService.improve() and CityService.steps() == 1 and CityService.improve() and Game.coins < 1 and CityService.steps() == 0 and not CityService.improve())
	Game.gems = CityService.GEMS
	ok("the last one costs gems", CityService.steps() == 1 and CityService.improve() and Game.gems == 0 and CityService.level() == CityService.MAX and not CityService.can_buy())

## A save with hearts in it: they become gems, once.
func _old_hearts() -> void:
	_fresh()
	Game.w.known = ["guide", "hearts"]
	Game.gems = 7
	Game.s.hearts = 260
	Game.w.cities.paris = Game.fresh_city("paris").merged({"hearts": 1e6}, true)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.w))
	Game.take_over(d)
	ok("hearts become gems: %d" % Game.gems, Game.gems == 7 + 10 + Game.HEARTS_MOST)
	ok("and are gone", not Game.s.has("hearts") and not Game.w.cities.paris.has("hearts") and "interest" in Game.w.known and "hearts" not in Game.w.known)
	Game.save()
	Game.take_over(SaveFile.read())
	ok("only once", Game.gems == 7 + 10 + Game.HEARTS_MOST)

## A save with policies in it: what they had cost comes back, once, each city its own money.
func _old_policies() -> void:
	_fresh()
	Game.gems = 7
	Game.coins = 100
	Game.s.merge({"policies": {"slow": 3, "water": 1}, "active": ["slow"]}, true)
	Game.w.cities.paris = Game.fresh_city("paris").merged({"coins": 10.0, "policies": {"night": 2}, "active": []}, true)
	Game.take_over(JSON.parse_string(JSON.stringify(Game.w)))
	var right := func() -> bool: return Game.gems == 47 and absf(Game.coins - 50100) < 1 and is_equal_approx(Game.w.cities.paris.coins, 45010)
	ok("policies are paid back: %d gems, %s, %s" % [Game.gems, Game.coins, Game.w.cities.paris.coins], right.call())
	ok("and are gone", [Game.s, Game.w.cities.paris].all(func(q): return not q.has("policies") and not q.has("active")))
	Game.save()
	Game.take_over(SaveFile.read())
	ok("only once", right.call())
	var gone := Goals.EXTRA + 21
	ok("nobody is asked for a policy", not Goals.possible(gone) and Goals.claim(gone) == 0)
	var most := Goals.total()
	Game.s.quests[str(gone)] = 1
	ok("who had claimed it keeps it", Goals.total() == most + 1)

func _other_cities() -> void:
	Game.w.cities.paris = Game.fresh_city("paris")
	Game.w.cities.paris.levels = {"moulin": 50}
	ok("nothing waits in a city just left", not WorldMenu.waits("paris"))
	Game.w.cities.paris.last = Game.now() - 9 * 3600
	ok("a full box waits", WorldMenu.waits("paris"))
	Game.w.cities.paris.last = Game.now()
	Game.w.cities.paris.lab = 1
	Game.w.cities.paris.trip = {"items": [], "from": 0.0, "until": 1.0}
	ok("so does the specialist", WorldMenu.waits("paris"))
	ok("not where the player is", not WorldMenu.waits("rome"))

func _save() -> void:
	Game.coins = 4321.0
	Game.w.lang = "de"
	Game.save()
	var text := SaveFile.pack(Game.w)
	var d := SaveFile.unpack(text.insert(40, "\r\n ") + "\n")
	ok("a save comes back as it was", d == JSON.parse_string(JSON.stringify(Game.w)))
	for bad in ["", "hello", SaveFile.MARK, SaveFile.MARK + "AAAA", SaveFile.MARK + "?", text.left(-8), text.left(200), JSON.stringify(Game.w),
			SaveFile.pack({"v": 2, "city": "rome", "cities": {"rome": 5}}), SaveFile.pack({"v": 2})]:
		ok("no save: " + bad.left(30), SaveFile.unpack(bad).is_empty())
	_fresh()
	Game.w.lang = "en"
	Game.save()
	Game.take_over(d)
	ok("another device goes on with it", absf(Game.coins - 4321) < 1 and Economy.lv("trevi") == 100 and Game.w.cities.has("paris") and not Game.started)
	ok("in its own language", Game.w.lang == "en")
	ok("and it is written down", SaveFile.read().cities.rome.levels.trevi == 100)
