class_name UiPanel extends UiKit
## One panel of the game (Build, Staff, Goals ...). ui.gd draws the frame with title and scroll bar around it.
## A new panel: a file in scripts/ui/panels with title(), build() and, if its numbers change, refresh(); then one line in PANELS in ui.gd.
## A panel is built anew whenever something big changes, so it keeps nothing but its widgets. What has to last is in ui.gd.

var ui: GameUI
var main: Main
var w := {}                 # widgets that change, by name
var prices: Array = []      # [button, price, is it in gems?, the line that says how long until there is money] of every price button

func title() -> String: return ""
## What is inside the panel.
func build() -> Control: return Control.new()
## What stands above it and does not scroll, or null.
func head() -> Control: return null
## Five times a second: bring the numbers up to date.
func refresh() -> void: pass

var waits := {}             # what is still locked in this panel -> the label that says how many stars it needs
## The place of something that opens later (game/discovery.gd): its picture with a lock, its name and how many stars it needs.
func locked(id: String, pic := "", name := "") -> Control:
	var q := Discovery.step(id)
	waits[id] = paragraph(Discovery.needs(id))
	var p := add_lock(icon(pic if pic else q.icon, 36))
	set_lock(p, true)
	return panel(Color("#f3e2bf"), 14, 11, 8, [row(10, [middle(p, false), middle(column(0, [label(name if name else Game.t(q.name), 16, SOFT, HEAD), waits[id]]))])])

func refresh_prices() -> void:
	for id in waits: waits[id].text = Discovery.needs(id)
	for id in signs: _show_sign(signs[id], id)
	for q in prices:
		if not q[2]:
			q[0].disabled = Game.coins < q[1]
			show_soon(q[3], q[1])
		elif q[1] > 0: q[0].disabled = Game.gems < q[1]      # (those that give some are goals, see goals_panel.gd)

## An amount of money with a small line below it, as long as there is not enough: "in 12m". Kept in `w` as n and n + "_soon".
func price_tag(n: String, size := 23) -> Control:
	w[n + "_soon"] = label("", 11, BROWN)
	w[n + "_soon"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w[n + "_soon"].visible = false
	return middle(column(-5, [cash(w, n, size, BROWN), w[n + "_soon"]]), false)

func show_soon(l: Label, price: float) -> void:
	var t := Texts.soon(Economy.seconds_to(price))
	if l.text != t: l.text = t
	l.visible = t != ""

func price_button(n: String, price: float, action: Callable, gems := false) -> Button:
	var b := press(price_tag(n, 16) if not gems else row(5, [icon("gem", 24), label(n, 16, BROWN, HEAD)]), 42, GOLD, GOLD2, action, 13, 10)
	if not gems: w[n].text = Texts.fmt(price)
	b.custom_minimum_size.x = 104
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prices.append([b, price, gems, null if gems else w[n + "_soon"]])
	return b

## How many levels one tap on an upgrade button buys. The same choice counts in every panel.
## Grey until guides are known: then a tap says when it comes.
func steps_choice() -> Control:
	var c := choice([["1", Game.t("x1")], ["10", Game.t("x10")], ["star", "", "star"]], ui.buy, func(v):
		if ui._later("guide", Game.t("Upgrade by")): return
		ui.buy = v
		ui.sound("tap")
		ui.render(), 28)
	c.custom_minimum_size.x = 132
	var star: Control = c.get_child(0).get_child(2)      # up to the next star: a square
	star.custom_minimum_size.x = star.custom_minimum_size.y
	star.size_flags_horizontal = Control.SIZE_FILL
	c.modulate.a = 1.0 if Discovery.knows("guide") else 0.5
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

var signs := {}             # sight -> its sign in this panel
## The sign of a sight as over the city (medal.gd): its symbol in the colour of its stars, with a lock while it is not open yet.
func sight_sign(id: String) -> Medal:
	var m := Medal.new(id)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_show_sign(m, id)
	signs[id] = m
	return m

func _show_sign(m: Medal, id: String) -> void:
	m.display(Economy.site_stars(id), "" if Economy.lv(id) else "can" if Game.coins >= float(Game.site(id).unlock) else "lock")

# ---- what an upgrade brings, without sentences ----
## A picture, the number now, an arrow and, in green, the number after the next step. No `now`: there is nothing yet, only the green one.
## No `next`: it does not get better any more. The labels are kept in `w` as `n` and `n + "_next"`, for numbers that change.
func change(n: String, pic: String, now: String, next := "", color := INK, size := 16) -> Control:
	var pict := icon(pic, size)
	if pic in ["person", "clock"]: dark(pict)
	if pic == "moon": pict.modulate = GOLD2      # too pale for light paper
	var kids: Array = [pict]
	if now or not next or next == " ":
		w[n] = label(now, 15, color, HEAD)
		kids.append(w[n])
		if next: kids.append(arrow())
	if next:
		w[n + "_next"] = label(next, 15, GREEN, HEAD)
		kids.append(w[n + "_next"])
	return row(3, kids)

## The same with a word above it that says what it is.
func fact(pic: String, name: String, now: String, next := "", color := INK, n := "_") -> Control:
	var c := column(-2, [label(Game.t(name), 12, SOFT), change(n, pic, now, next, color, 20)])
	c.custom_minimum_size.x = 84
	return c

func facts(kids: Array) -> Control: return flow(14, kids, 4)

func stars_row(n: int, most := 5) -> Control:
	var stars: Array = []
	for i in most:
		var st := icon("star", 18)
		st.modulate = Color.WHITE if i < n else Color(0.5, 0.4, 0.35, 0.3)
		stars.append(st)
	return row(2, stars)

## The hotel in one card: its stars, its beds, the button for the next star. In the panels Build and Hotel.
func hotel_card() -> Control:
	var l := Hotel.level()
	var full := l >= Hotel.MAX
	var body := column(4, [stars_row(l, Hotel.MAX)] if l else [paragraph(Game.t("Guests stay the night and see more the next day."))])
	var brings := [fact("bed", "Beds", str(Hotel.beds()) if l else "", "" if full else str(Hotel.beds(l + 1)))]
	if Hotel.price(1) > 0: brings.append(fact("cash", "Per night", Texts.money(Hotel.price()) if l else "", "" if full else Texts.money(Hotel.price(l + 1))))
	body.add_child(facts(brings))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("hotel_c", Hotel.cost(), Hotel.improve)
	return item("hotel", Texts.site_name(Hotel.id()), body, right)

## What the city service does at this level and at the next one. In the panels Build and Station.
func service_facts() -> Control:
	var l := CityService.level()
	var more := l < CityService.MAX
	var what: Array = CityService.info().fact
	var brings := [fact(what[0], what[1], percent(CityService.eases(l)) if l else "", percent(CityService.eases(l + 1)) if more else "")]
	if CityService.calls():
		brings.append(fact("heart", "Per call", "+%d" % CityService.REWARD[l - 1] if l else "", "+%d" % CityService.REWARD[l] if more else ""))
		brings.append(fact("cash", "Or double pay", "%ds" % CityService.RUSH[l - 1] if l else "", "%ds" % CityService.RUSH[l] if more else ""))
	return facts(brings)

# ---- numbers and bars of the statistics ----
## A number in a box, with what it is below it. Two of them stand side by side.
func cell(n: String, caption: String) -> Control:
	w[n] = label("", 22, INK, HEAD)
	return wide(panel(SAND, 14, 10, 8, [column(-2, [w[n], paragraph(Game.t(caption), 12, SOFT)])]))

func heading(t: String) -> Control: return label(Game.t(t), 19, INK, HEAD)

func meter(n: String, color := GOLD) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = 1
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
	bar.add_theme_stylebox_override("fill", style(color, 5))
	w[n] = bar
	return bar

## A line of a list: a picture, a name, a number (kept in `w` as n) and below them a bar (n + "_bar").
func bar_line(n: String, pic: Control, name: String, color := GOLD, small: Control = null) -> Control:
	w[n] = label("", 16, INK, HEAD)
	var kids := [row(6, [line(label(name, 15, INK)), w[n]]), meter(n + "_bar", color)]
	if small: kids.append(small)
	return row(9, [pic, middle(column(2, kids))])

## Bars side by side, the last one is now.
func chart(n: String, color: Color, many: int) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size = Vector2(0, 64)
	for i in many:
		var r := ColorRect.new()
		r.color = color
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		r.custom_minimum_size = Vector2(0, 2)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(r)
	w[n] = box
	return panel(SAND, 14, 10, 8, [box])

func draw_chart(n: String, vals: Array) -> void:
	var peak := 0.001
	for v in vals: peak = maxf(peak, float(v))
	var box: HBoxContainer = w[n]
	for i in box.get_child_count():
		var k := vals.size() - box.get_child_count() + i
		box.get_child(i).custom_minimum_size.y = 2.0 + 60.0 * (float(vals[k]) if k >= 0 else 0.0) / peak

## The camera goes to the famous guest, and the panel makes room.
func find_famous() -> void:
	var p := main.people.vip
	if not p: return
	ui.sound("tap")
	ui.close()
	main.camera.look(p.pos.x, p.pos.z, 34.0)

static var found := 0
## The camera goes to one special guest after the other.
func find_guest() -> void:
	var list := SpecialGuests.in_town().filter(func(t): return t.body and not t.body.hidden)
	if list.is_empty(): return
	ui.sound("tap")
	found += 1
	var at: Vector3 = list[found % list.size()].body.pos
	main.camera.look(at.x, at.z, 34.0)
