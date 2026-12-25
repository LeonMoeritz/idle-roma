extends UiPanel
## The people who work for the player, one below the other, paid in gems: the town manager, the marketing manager and
## the concierge. The specialists of the cities have a house of their own (lab_panel.gd). Below each of them is what they are at.
## Pictures and numbers instead of sentences: what somebody does is a row of facts, now and after the next level.
## A new one: a line in build().

func title() -> String: return Game.t("Staff")

func build() -> Control:
	var people := {}
	var all := {"manager": func(): return [_manager()], "marketing": _marketing, "concierge": _concierge}
	for who in all: people[who] = column(8, all[who].call() if Discovery.knows(who) else [locked(who)])
	if people.has(ui.staff): _scroll_to(people[ui.staff])
	ui.staff = ""
	return column(16, people.values())

## Glides to one of them once the panel has its size (ui.layout() runs twice).
func _scroll_to(who: Control) -> void:
	for i in 3: await ui.get_tree().process_frame
	if is_instance_valid(who) and ui.current == self: ui.sheet_goal = clampf(who.position.y, 0.0, ui.sheet_max())

func decimal(x: float) -> String: return str(x).trim_suffix(".0").replace(".", "," if Game.lang == "de" else ".")

## Somebody of the staff: their level, what they bring and the button for the next level.
func _person(pic: String, name: String, l: int, costs: Array, brings: Array, promote: Callable) -> Control:
	var pips: Array = []
	for i in costs.size(): pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= costs.size() else price_button(str(costs[l]), costs[l], func():
		if promote.call(): _changed("up"), true)
	return item(pic, Game.t(name), column(5, [row(3, pips), facts(brings)]), right)

## What a list with one entry per level says now and after the next one, each "" if there is none.
func _steps(list: Array, l: int, say: Callable) -> Array: return [say.call(list[l - 1]) if l else "", say.call(list[l]) if l < list.size() else ""]

func _manager() -> Control:
	var l := Gems.level()
	var more := l < Gems.COSTS.size()
	return _person("manager", "Town manager", l, Gems.COSTS, [
		fact("cash", "While away", "%d%%" % roundi(Gems.rate(l) * 100), "%d%%" % roundi(Gems.rate(l + 1) * 100) if more else ""),
		fact("clock", "Up to", "%dh" % Gems.hours(l), "%dh" % Gems.hours(l + 1) if more else "")], Gems.promote)

# ---- marketing: the person, the city they work in, the sight on the poster (game/marketing.gd) ----
func _marketing() -> Array:
	var l := Marketing.level()
	var pull := _steps(Marketing.PULL, l, func(x): return "x" + decimal(x))
	var away := _steps(Marketing.AWAY, l, percent)
	var kids: Array = [_person("marketing", "Marketing manager", l, Marketing.COSTS,
		[fact("person", "Poster", pull[0], pull[1]), fact("cash", "While away", away[0], away[1])], Marketing.promote)]
	if not l: return kids
	if Marketing.here():
		var sights: Array = [facts([fact("smile", "Saw it", "–", "", INK, "seen"), fact("sad", "Was full", "–", "", INK, "missed")])]
		for id in Game.sites: if Economy.lv(id): sights.append(_sight(id))
		kids.append(group(Game.t("On the poster"), sights))
	var towns := Game.cities.keys().filter(func(c): return Game.w.cities.has(c))
	if towns.size() > 1 or not Marketing.here():
		kids.append(group(Game.t("Works in"), towns.map(func(c):
			var on: bool = c == Marketing.city()
			return _pick(row(8, [line(label(Texts.city_name(c), 16, INK, HEAD)), middle(icon("marketing", 26), false) if on else arrow()]), 44, on, func():
				if Marketing.send(c): _changed("tap")))))
	return kids

func _sight(id: String) -> Control:
	w["room_" + id] = label("", 15, SOFT, HEAD)
	var on := id == Marketing.poster()
	var kids: Array = [sight_sign(id), middle(line(label(Texts.site_name(id), 16, INK, HEAD)))]
	if on: kids.append(middle(icon("marketing", 26), false))
	kids.append(middle(row(3, [dark(icon("person", 16)), w["room_" + id]]), false))
	return _pick(row(8, kids), 56, on, func():
		Marketing.show(id)
		_changed("tap"))

## A line to choose, golden if it is the one.
func _pick(content: Control, height: int, on: bool, action: Callable) -> Button:
	var c := Color("#ffe39a") if on else SAND
	return press(content, height, c, c, action, 14, 10)

func _changed(sound: String) -> void:
	ui.sound(sound)
	ui.render()

## How much room there is just now, for whoever looks for a sight to put on the poster.
func refresh() -> void:
	if w.has("wishes"): _refresh_wishes()
	if w.has("seen"):
		var r := Marketing.result()
		w.seen.text = "%d%%" % roundi(r[0] * 100) if r else "–"
		w.missed.text = "%d%%" % roundi(r[1] * 100) if r else "–"
	var T := Game.tourism
	for id in Game.sites:
		if not w.has("room_" + id): continue
		var line_up := Economy.has_queue(id)
		var free := T.max_queue(id) - T.queue_len(id) if line_up else T.cap_of(id) - T.inside(id)
		w["room_" + id].text = "+%d" % free if free > 0 else Game.t("Full")
		w["room_" + id].add_theme_color_override("font_color", SOFT if free > 0 else RED2)

# ---- the concierge and the wishes of the special guests (game/concierge.gd) ----
func _concierge() -> Array:
	var l := Concierge.level()
	var time := _steps(Concierge.TIME, l, func(x): return "%ds" % x)
	var thanks := _steps(Concierge.THANKS, l, func(x): return "x" + decimal(x))
	var guests := _steps(Concierge.SURE, l, func(x): return "%ds" % x)
	var kids: Array = [_person("concierge", "Concierge", l, Concierge.COSTS, [fact("clock", "Per wish", time[0], time[1]),
		fact("gem", "Thanks", thanks[0], thanks[1]), fact("crown", "Guest every", guests[0], guests[1])], Concierge.promote)]
	if not l: return kids
	w.wishes = column(6, [])
	w.granted = label("", 16, INK, HEAD)
	kids.append(column(6, [row(5, [wide(label(Game.t("Wishes"), 17, RED2, HEAD)), icon("smile", 20), w.granted]), w.wishes]))
	return kids

## The list is built anew only when it changes, or a finger on a button would press nothing.
func _refresh_wishes() -> void:
	w.granted.text = str(int(Game.s.get("wishes", 0)))
	var now := str(Concierge.wishes.map(func(q): return [q.t.get_instance_id(), Concierge.lacks(q)])) + str(Concierge.job.get("wish", {}).get("what", "-")) + str(Concierge.job.is_empty())
	if w.get("wishes_now", "") != now:
		w.wishes_now = now
		for k in w.wishes.get_children():
			w.wishes.remove_child(k)
			k.queue_free()
		w.erase("left")
		if not Concierge.job.is_empty(): w.wishes.add_child(_wish(Concierge.job.wish, true))
		for q in Concierge.wishes: w.wishes.add_child(_wish(q, false))
		if w.wishes.get_child_count() == 0: w.wishes.add_child(paragraph(Game.t("None just now"), 14))
	if w.has("left") and not Concierge.job.is_empty(): w.left.text = "%ds" % ceili(Concierge.job.t)

## What it is about is the picture on the left; with a lock on it, the city lacks just that.
func _wish(q: Dictionary, busy: bool) -> Control:
	var lacks := "" if busy else Concierge.lacks(q)
	var gives := row(4, [icon(Concierge.GIVES[q.guest], 22), label(Concierge.thanks_text(q), 16, BROWN, HEAD)])
	var right: Control = gives
	if busy:
		w.left = label("", 18, BROWN, HEAD)
		right = row(8, [gives, w.left])
	elif lacks == "":
		var b := press(gives, 42, GOLD, GOLD2, func():
			if Concierge.grant(q):
				ui.sound("tap")
				_refresh_wishes(), 13, 10)
		b.custom_minimum_size.x = 104
		b.disabled = not Concierge.job.is_empty()
		right = b
	var pic := icon(Gems.decor(q.what).icon if q.kind == "decor" else Concierge.ICONS[q.kind], 32)
	if lacks:
		var lock := icon("lock", 18)
		lock.position = Vector2(18, 16)
		pic.add_child(lock)
	var lines: Array = [line(label(Game.t(SpecialGuests.KINDS[q.guest]), 16, INK, HEAD))]
	if q.kind != "room": lines.append(line(label(Game.t(Gems.decor(q.what).name) if q.kind == "decor" else Texts.site_name(q.what), 13)))
	return panel(Color("#ffe39a") if busy else SAND, 14, 11, 7, [row(9, [middle(pic, false), middle(column(0, lines)), middle(right, false)])])
