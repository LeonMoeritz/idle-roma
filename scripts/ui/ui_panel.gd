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

## The hotel in one card: its stars, its beds, the button for the next star. In the panels Build and Hotel.
func hotel_card() -> Control:
	var l := Hotel.level()
	var full := l >= Hotel.MAX
	var lines: Array[String] = [Game.t("Room for %d guests at night.") % Hotel.beds() if l else Game.t("Guests stay the night and see more the next day.")]
	if not full: lines.append((Game.t("Next star: %d beds.") if l else Game.t("Opening: %d beds.")) % Hotel.beds(l + 1))
	var body := column(4, [])
	if l:
		var stars := row(2, [])
		for i in Hotel.MAX:
			var st := icon("star", 18)
			st.modulate = Color.WHITE if i < l else Color(0.5, 0.4, 0.35, 0.3)
			stars.add_child(st)
		body.add_child(stars)
	body.add_child(paragraph("\n".join(lines)))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("hotel_c", Hotel.cost(), Hotel.improve)
	return item("hotel", Texts.site_name(Hotel.id()), body, right)
