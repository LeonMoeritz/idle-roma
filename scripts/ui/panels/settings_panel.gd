extends UiPanel
## The settings: Game, Graphics and Help for everybody, and Developer, which has pages of its own. Which one is open is `page` and `dev` in ui.gd.

func title() -> String: return Game.t("Settings")

const PAGES := {"game": "Game", "graphics": "Graphics", "help": "Help", "dev": "Developer"}
const DEV := {"city": "City", "progress": "Progress", "speed": "Performance"}

## The tabs stay where they are while the page below them scrolls.
func head() -> Control:
	var names := []
	for id in PAGES: if id != "dev" or _dev(): names.append([id, Game.t(PAGES[id])])
	var tabs := choice(names, _page(), func(v):
		ui.page = v
		ui.sure = false
		_again())
	if _page() != "dev": return tabs
	return column(6, [tabs, choice(DEV.keys().map(func(id): return [id, Game.t(DEV[id])]), ui.dev, func(v):
		ui.dev = v
		_again(), 30)])

func build() -> Control:
	match _page():
		"graphics": return _graphics()
		"help": return _help()
		"dev":
			match ui.dev:
				"progress": return _dev_progress()
				"speed": return _dev_speed()
			return _dev_city()
	return _game()

## The developer page is there while the game is being made: in Godot and on the test page, but not in the app of a store.
func _dev() -> bool: return OS.is_debug_build() or OS.has_feature("web") or OS.has_feature("speedtest")
func _page() -> String: return ui.page if PAGES.has(ui.page) and (ui.page != "dev" or _dev()) else "game"

func _again(sound := "tap") -> void:
	ui.sound(sound)
	ui.render()

## Something about this device: kept at once.
func _keep(k: String, v: Variant) -> void:
	Game.w[k] = v
	Game.save()

## A line that leads somewhere, with a picture.
func _go(pic: String, t: String, action: Callable) -> Button:
	return press(row(10, [icon(pic, 28), middle(label(t, 16)), label("›", 22, SOFT, HEAD)]), 52, SAND, SAND, func():
		ui.sound("tap")
		action.call(), 14, 14)

# ---- for everybody ----
func _game() -> Control:
	var kids := [
		_go("chart", Game.t("Statistics"), ui.show_figures),
		group(Game.t("Language"), [choice([["en", "English"], ["de", "Deutsch"]], Game.lang, func(v):
			ui.sound("tap")
			Game.set_lang(v))]),
		group(Game.t("Sound"), [choice([["off", Game.t("Off")], ["quiet", Game.t("Quiet")], ["medium", Game.t("Medium")], ["full", Game.t("Loud")]], "off" if ui.sounds.muted else ui.sounds.loud, func(v):
			ui.sounds.muted = v == "off"
			if v != "off": ui.sounds.loud = v
			Game.w.volume = ui.sounds.loud
			_keep("muted", ui.sounds.muted)
			_again("coin"))])]
	if not GameUI.touch(): kids.append(_size())
	kids.append(_save())
	kids.append(group(Game.t("Start over"), [
		paragraph(Game.t("Erases all cities, gems and staff for good. Your settings stay.")),
		text_button(Game.t("Tap again to erase all progress" if ui.sure else "Erase all progress"), func():
			if ui.sure: main.start_over()
			else:
				ui.sure = true
				_again(), Color("#f3a08f") if ui.sure else Color("#fbd6c9"))]))
	return column(16, kids)

# ---- the save, to keep it or to take it to another device ----
## In a browser it goes into a file, for a page may not simply read what was copied; elsewhere it is copied as text.
func _save() -> Control:
	var web := Game.page != null
	var kids: Array = [paragraph(Game.t("Your progress is only on this device. Keep a copy, or go on with it somewhere else."))]
	if ui.incoming.is_empty():
		kids.append(row(8, [wide(text_button(Game.t("Save to a file" if web else "Copy as text"), _give)), wide(text_button(Game.t("Load from a file" if web else "Paste"), _take))]))
	else:
		var stars := 0
		for c: String in ui.incoming.cities:
			if Game.cities.has(c): for id in Game.meta(c).order: stars += Economy.stars_of(int(ui.incoming.cities[c].levels.get(id, 0)))
		kids.append(paragraph(Game.t("Go on with the copy that has %d stars? You have %d here, and that progress is replaced.") % [stars, Economy.stars()], 14, RED2))
		kids.append(row(8, [wide(text_button(Game.t("Replace"), func(): main.take_over(ui.incoming), Color("#f3a08f"))), wide(text_button(Game.t("No, thanks"), func():
			ui.incoming = {}
			_again()))]))
	if ui.note: kids.append(paragraph(ui.note, 13, INK))
	return group(Game.t("Saved game"), kids)

func _give() -> void:
	Game.save()
	var text := SaveFile.pack(Game.w)
	if Game.page: JavaScriptBridge.download_buffer(text.to_utf8_buffer(), "tourist-tycoon-%s.txt" % Time.get_date_string_from_system(), "text/plain")
	else: DisplayServer.clipboard_set(text)
	ui.note = Game.t("Saved. Keep the file somewhere safe." if Game.page else "Copied. Paste it somewhere safe.")
	_again()

static var hears: JavaScriptObject      # what the page calls with the file: kept, or it would be gone by then
func _take() -> void:
	if not Game.page:
		_got(DisplayServer.clipboard_get())
		return
	var at := ui
	hears = JavaScriptBridge.create_callback(func(args: Array): if at.mode == "settings" and at.current: at.current._got(str(args[0])))
	Game.page.open(hears)

func _got(text: String) -> void:
	ui.incoming = SaveFile.unpack(text)
	ui.note = "" if ui.incoming else Game.t("That is no saved game.")
	_again()

## How large text and buttons are: on a computer only, a phone knows the size of its screen.
func _size() -> Control:
	return group(Game.t("Size of the menus"), [choice([["s", Game.t("Small")], ["m", Game.t("Normal")], ["l", Game.t("Large")], ["xl", Game.t("Very large")]], Game.w.get("ui_size", "m"), func(v):
		_keep("ui_size", v)
		GameUI.fit(ui.get_window())
		_again())])

func _graphics() -> Control:
	var effects := [choice([["off", Game.t("Off")], ["tiny", Game.t("Miniature")], ["film", Game.t("Cinema")]], Lens.kind(), func(v):
			_keep("lens", v)
			_again()),
		paragraph(Game.t("Miniature: soft in front and behind, like a photo of a model. Cinema: lights shine and the picture bulges a little as well."))]
	if Quality.step == Quality.LOW: effects.append(paragraph(Game.t("Not visible with low quality."), 13, RED2))
	var kids := [
		group(Game.t("Quality"), [choice([["auto", Game.t("Automatic")], ["high", Game.t("High")], ["medium", Game.t("Medium")], ["low", Game.t("Low")]], Game.w.get("quality", "auto"), func(v):
			main.quality.choose(v)
			Game.save()
			_again()), paragraph(Game.t("Automatic finds out what this device can do. Lower runs faster and saves battery."))]),
		group(Game.t("Frame rate"), [
			switch(Game.t("Limit to 60 FPS"), not Game.w.get("uncapped", false), func():
				_keep("uncapped", not Game.w.get("uncapped", false))
				Quality.limit()
				_again()),
			paragraph(Game.t("Without it: smoother, but uses more battery.")),
			_show_fps()]),
		group(Game.t("Picture effects"), effects)]
	if ui.no_card: kids.push_front(_chip())
	return column(16, kids)

func _show_fps() -> Control:
	return switch(Game.t("Show frame rate"), ui.show_fps, func():
		ui.show_fps = not ui.show_fps
		_keep("fps", ui.show_fps)
		_again())

const TOUCH := [["Tap", "Open a sight"], ["Hold an upgrade", "Keep buying"], ["Drag", "Move the map"], ["Pinch", "Zoom"], ["Twist two fingers", "Turn the map"], ["Slide two fingers up or down", "Tilt the view"]]
const MOUSE := [["Click", "Open a sight"], ["Hold an upgrade", "Keep buying"], ["Drag", "Move the map"], ["W, A, S, D", "Move the map"], ["Scroll", "Zoom"], ["Right-click and drag", "Turn and tilt"], ["Q, E", "Turn the map"], ["R, F", "Tilt the view"], ["1 to 7", "Open the menus"], ["Esc", "Close the panel"]]

func _help() -> Control:
	var lines := column(5, [])
	for q in (TOUCH if DisplayServer.is_touchscreen_available() else MOUSE):
		lines.add_child(row(8, [paragraph(Game.t(q[0]), 14, INK), paragraph(Game.t(q[1]), 14)]))
	return column(16, [
		group(Game.t("Controls"), [panel(SAND, 14, 14, 10, [lines])]),
		group(Game.t("Maps"), [paragraph(Game.t("The streets follow the real cities, much simplified. Map data: © OpenStreetMap contributors (ODbL)."))])])

# ---- for developers: what is to be seen in the city ----
## A line that does something at once.
func _do(t: String, action: Callable, sound := "tap") -> Button:
	return link(Game.t(t), func():
		ui.sound(sound)
		action.call(), "+")

func _dev_city() -> Control:
	var seasons := []
	for i in 4: seasons.append([str(i), Game.t(Game.SEASONS[i])])
	var weather := []
	if not (Game.has_seasons() and Game.year >= 3): weather.append(_do("Start a shower", main.weather.turn_to.bind(true)))      # in winter it snows there
	if Weather.stormy_season(): weather.append(_do("Brew up a thunderstorm", main.weather.brew))
	weather.append(switch(Game.t("Always rain"), Game.stress.rain, func():
		main.weather.keep(not Game.stress.rain)
		_again()))
	var events := [
		_do("Send the famous guest", func(): main.people.spawn_vip()),
		_do("The next arrival is a special guest", func(): SpecialGuests.wanted = true)]
	if CityService.calls() and CityService.level(): events.append(_do("Call the city service", func(): if CityService.job.is_empty(): CityService.happen()))
	if Game.city == "gastein": events.append(_do("Send the racing cyclists", main.traffic.send_racers))
	return column(16, [
		group(Game.t("Time of day"), [choice([["6", Game.t("Dawn")], ["12", Game.t("Noon")], ["18.3", Game.t("Sunset")], ["21", Game.t("Evening")], ["1", Game.t("Night")]], "", func(v):
			Game.day = float(v) * Game.data.day.hour
			ui.sound("tap"))]),
		group(Game.t("Season"), [choice(seasons, str(int(Game.year) % 4), func(v):
			Game.year = int(v) + 0.12      # when its colours are there
			_again())]),
		group(Game.t("Weather"), weather),
		group(Game.t("Events"), events),
		group(Game.t("Show all sights at a stage"), [choice([["0", Game.t("Off")], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]], str(main.preview), func(v):
			main.set_preview(int(v))
			_again()), paragraph(Game.t("Only how they look. 5 also shows all projects."))])])

# ---- for developers: getting on faster ----
const LEVELS := [1, 10, 25, 50, 100, 200]

func _dev_progress() -> Control:
	return column(16, [
		group(Game.t("Give"), [
			_do("Add an hour of income", func(): Economy.earn(maxf(1000, Economy.income_in(Game.city) * 3600)), "coin"),
			_do("Add 50 gems", func(): Game.w.gems += 50, "vip")]),
		group(Game.t("Raise all sights to level"), [
			choice(LEVELS.map(func(l): return [str(l), str(l)]), "", func(v): _raise(int(v))),
			_do("Build everything in this city", _fill),
			paragraph(Game.t("Nothing gets lower, but it cannot be undone. The city is built anew."))]),
		group(Game.t("Staff"), [
			_do("All staff at the top level", _promote, "vip"),
			_do("The specialist is back now", func(): if Specialist.away(): Game.s.trip.until = Game.now()),
			_do("Somebody special comes to the town hall", TownHall.invite, "vip"),
			_do("One of every item", func(): for id in Items.all: Items.give(id), "vip")]),
		group(Game.t("World"), [
			switch(Game.t("Every city is open"), Game.w.openAll, func():
				Game.w.openAll = not Game.w.openAll
				_again("vip")),
			_do("Discover everything", Discovery.everything, "vip"),
			_do("Come back after 8 hours", _away)])])

func _raise(to: int) -> void:
	ui.sound("tap")
	for id in Game.sites: Game.s.levels[id] = maxi(Economy.lv(id), to)
	_rebuild()

func _fill() -> void:
	var had: Dictionary = Game.s.levels.duplicate()
	Game._fill(Game.s)
	for id in Game.sites: Game.s.levels[id] = maxi(Economy.lv(id), int(had.get(id, 0)))
	_rebuild()

func _rebuild() -> void:
	Discovery.catch_up()      # many stars at once: no news about each
	ui.close()
	main.rebuild()

func _promote() -> void:
	for who in [Gems, Marketing, Concierge]:
		while who.level() < who.COSTS.size():
			Game.w.gems += who.COSTS[who.level()]
			who.promote()

func _away() -> void:
	Game.away = 0
	Game.s.last = Game.now() - 8 * 3600
	Game._welcome_back(false)
	if Game.away > 0: ui.show_panel("away")

# ---- for developers: how fast it runs ----
const PEOPLE: Array[int] = [500, 1000, 2000, 4000]
const CARS: Array[int] = [250, 500, 1000, 4000]
func _dev_speed() -> Control:
	w.state = paragraph("", 13, SOFT)
	w.flow = paragraph("", 13, SOFT)
	return column(16, [
		group(Game.t("This device"), [_chip(), w.state, _show_fps(), link(Game.t("Speed test (about a minute)"), func():
			ui.sound("tap")
			ui.close()
			main.add_child(PerfTest.new(main))),
			paragraph(Game.t("Leaves out one part of the city after the other and says what each one costs, where to begin, and how long every script takes."), 13),
			switch(Game.t("Trial: one picture while the camera rests, on High too"), Plate.finest, func():
				Plate.finest = not Plate.finest
				_again()),
			paragraph(Game.t("Nothing may change in the picture when you let go of the camera. Does something turn dark or vanish, please send a picture. Lasts until the game is closed."), 13)]),
		group(Game.t("Stress test"), [
			paragraph(Game.t("Tourists in the city at once")), _how_many("people", PEOPLE),
			paragraph(Game.t("Cars at once")), _how_many("cars", CARS), w.flow,
			switch(Game.t("Always rush hour"), Game.stress.rush, func():
				Game.stress.rush = not Game.stress.rush
				_again()),
			paragraph(Game.t("They come in where they always do, so the city fills bit by bit. All of it lasts until the game is closed."))])])

## Fixed numbers, and one of your own
func _how_many(what: String, numbers: Array[int]) -> Control:
	var now: int = Game.stress[what]
	var list := [["0", Game.t("Normal")]]
	for n in numbers: list.append([str(n), str(n)])
	var own := now > 0 and now not in numbers
	list.append([str(now) if own else "own", str(now) if own else Game.t("Own")])
	return choice(list, str(now), func(v): _stress(what, int(v)) if v != "own" and not (own and v == str(now)) else _ask(what))

func _ask(what: String) -> void:
	if OS.has_feature("web"):      # the game cannot open the keyboard of a phone, the page can
		var got = JavaScriptBridge.eval("prompt(%s,%d)" % [JSON.stringify(Game.t("How many?")), Game.stress[what]], true)
		if got is String and got.strip_edges().is_valid_int(): _stress(what, int(got))
		return
	var box = ClassDB.instantiate("AcceptDialog")      # by name: the small engine of the browser game does not have it
	var line := LineEdit.new()
	line.text = str(Game.stress[what])
	box.title = Game.t("How many?")
	box.add_child(line)
	box.register_text_enter(line)
	box.confirmed.connect(func(): if line.text.strip_edges().is_valid_int(): _stress(what, int(line.text)))
	box.visibility_changed.connect(func(): if not box.visible: box.queue_free())
	ui.add_child(box)
	box.popup_centered(Vector2i(260, 90))
	line.grab_focus()

const MOST_AT_ONCE := 10000
func _stress(what: String, n: int) -> void:
	main.stress(what, clampi(n, 0, MOST_AT_ONCE))
	ui.show_fps = true
	_again()

## Which graphics chip draws the city, and what to do if there is none at work.
func _chip() -> Label:
	var l := paragraph(Game.t("Graphics chip: %s") % ui.chip, 13, RED2 if ui.no_card else SOFT)
	if ui.no_card: l.text += "\n" + Game.t("Graphics card not in use. Turn on hardware acceleration in the browser and restart it.")
	return l

func refresh() -> void:
	if w.has("state"): w.state.text = Game.t("Quality step %d (0 is the finest), sharpness %d%%") % [Quality.step, roundi(Quality.sharp * 100)]
	if w.has("flow"):
		var t := main.traffic
		w.flow.text = Game.t("Right now %d people and %d cars on the road.") % [main.people.list.size(), t.driving] \
			+ (" " + Game.t("The streets of this city take %d at most, the others wait for a gap.") % roundi(t.room_for * Traffic.PACKED) if Game.stress.cars > t.room_for * Traffic.PACKED else "")
