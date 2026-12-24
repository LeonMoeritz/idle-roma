class_name UiPanel extends UiKit
## One panel of the game (Sights, Build, Goals ...). ui.gd draws the frame with title and scroll bar around it.
## A new panel: a file in scripts/ui/panels with title(), build() and, if its numbers change, refresh(); then one line in PANELS in ui.gd.
## A panel is built anew whenever something big changes, so it keeps nothing but its widgets. What has to last is in ui.gd.

var ui: GameUI
var main: Main
var w := {}                 # widgets that change, by name
var prices: Array = []      # [button, price, is it in gems?] of every price button

func title() -> String: return ""
## What is inside the panel.
func build() -> Control: return Control.new()
## Five times a second: bring the numbers up to date.
func refresh() -> void: pass

func refresh_prices() -> void:
	for q in prices:
		if not q[2]: q[0].disabled = Game.coins < q[1]
		elif q[1] > 0: q[0].disabled = Game.gems < q[1]      # (those that give some are goals, see goals_panel.gd)

func price_button(n: String, price: float, action: Callable, gems := false) -> Button:
	var b := press(cash(w, n, 16, BROWN) if not gems else row(5, [icon("gem", 24), label(n, 16, BROWN, HEAD)]), 42, GOLD, GOLD2, action, 13, 10)
	if not gems: w[n].text = Texts.fmt(price)
	b.custom_minimum_size.x = 104
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prices.append([b, price, gems])
	return b

## How many levels one tap on an upgrade button buys. The same choice counts in every panel.
func steps_choice() -> Control:
	var c := choice([["1", Game.t("x1")], ["10", Game.t("x10")], ["max", Game.t("Max")]], ui.buy, func(v):
		ui.buy = v
		ui.sound("tap")
		ui.render(), 28)
	c.custom_minimum_size.x = 126
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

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
	if Hotel.price(1) > 0: brings.append(fact("cash", "Per night", Texts.fmt(Hotel.price()) if l else "", "" if full else Texts.fmt(Hotel.price(l + 1))))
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
