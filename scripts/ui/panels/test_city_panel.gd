extends UiPanel
## What the test city has and the others do not (yet). The button for it is at the edge of the screen, only there.
## Whoever changes something for Game.testing() only adds it here.

func title() -> String: return Game.t("Only in this city")

func build() -> Control:
	var all := int(Game.data.traffic.zebras)
	var before := int(Game.data.get("before", 0))
	var kids := [
		switch(Game.t("Traffic lights"), Economy.has_project("signals"), func(): main.switch_lights(); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Off: signs show who goes first.")),
		switch(Game.t("Always rush hour"), Game.w.get("rush", false), func(): Game.w.rush = not Game.w.get("rush", false); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Off: the streets are full by day and quiet at night."))]
	kids.append_array([
		switch(Game.t("Always rain"), Game.w.get("rain", false), func(): main.weather.keep(not Game.w.get("rain", false)); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Off: a shower now and then."))])
	if before: kids.append(_part("Streets like real ones", [Game.t("%d crossings instead of %d, planned like in a real city: at junctions, with room between them and to the next corner.") % [all, before],
		Game.t("Crossings lie one car's length behind the junction where there is room. Whoever turns waits there without blocking the others, and whoever wants to get in looks for a gap while people walk behind them."),
		Game.t("Without lights: zebra crossings with their sign. With lights: two broken lines instead."),
		Game.t("Stop lines, waiting lines, solid lines in front of junctions, raised strips for the blind at the kerb."),
		Game.t("Zones of 30 in the side streets, with signs and the number on the road.")]))
	kids.append_array([
		_part("Cars you can read", [Game.t("Indicators before turning, when leaving a roundabout and when a bus sets off, but not when driving into a roundabout."),
			Game.t("Brake lights, and front wheels that steer.")]),
		_part("People who mind each other", [Game.t("At a crossing they wait side by side and behind each other, everybody in a place of their own."),
			Game.t("They keep right, walk behind each other and go round whoever stands in the way."),
			Game.t("They look two seconds ahead: whoever comes towards somebody makes a little room in time, slower ones are followed at a distance, and whoever comes from the right goes first."),
			Game.t("Where the pavement gets narrow, couples and families walk one behind the other for a while."),
			Game.t("Nobody makes room by stepping into a waiting line."),
			Game.t("They see a crowd from afar and go round all of it, without leaving the pavement. At bus stops people wait under the roof, so that the way in front stays free."),
			Game.t("While they wait they look around, check the phone, tap a foot, rock on their toes or wave."),
			Game.t("Couples walk side by side, and children next to a parent.")]),
		_part("Life in the streets", [Game.t("Nobody only runs from sight to sight. On their way people sit down at a cafe or on a bench, and tourists take photos."),
			Game.t("They stand in line at the ice cream carts and eat their ice cream while they walk on. Tourists pay for coffee and ice cream."),
			Game.t("Many come together: couples, families with children, and guided tours that follow a small flag. They walk side by side, queue together, wait for each other and take photos of each other."),
			Game.t("The day has its course: in the morning people come to work and vans bring the goods, at noon the cafes are full, in the evening couples stroll through the lights, and at night the streets are nearly empty."),
			Game.t("Musicians play in the squares. People stop to listen, clap after every song, and some bend down to put a coin into the case."),
			Game.t("At the market stalls people buy fruit and flowers and carry them home in a bag. In the evening the stalls close."),
			Game.t("Some take their dog for a walk. It runs beside them and sits down when they wait."),
			Game.t("Pigeons look for crumbs. Whoever comes too close makes them fly over the roofs to another square.")]),
		_part("Rain", [Game.t("Now and then clouds gather and it rains for a minute or two. The light turns grey, the ground gets wet and puddles stay behind for a while."),
			Game.t("People open their umbrellas one after the other, and close them when it is over."),
			Game.t("Whoever has no umbrella hurries, or waits under an awning or the eaves of a house until it stops."),
			Game.t("Benches stay empty, the musicians pack up and the pigeons are gone. Under the sunshades of the cafes people stay dry.")]),
		_part("Lights as in a real city", [Game.t("All junctions share one cycle of %d seconds. On main roads it starts later from light to light, so that cars meet a green wave.") % int(Signals.CYCLE),
			Game.t("Side streets get green when a car comes or somebody presses the yellow button. When no more cars come, green ends early, so nobody waits at an empty junction."),
			Game.t("When a short street between two junctions is full, it gets green first, so that the junction before it does not get stuck."),
			Game.t("Whoever finds a street full round after round gets the next place in it: the others leave it free."),
			Game.t("Streets that lead into a full one take turns like a zip, also when there are three of them."),
			Game.t("Green ends early when the first car cannot go on, and those get it who have a place to go to."),
			Game.t("Yellow, a moment of red for all, then red with yellow: whoever is still on the crossing gets across."),
			Game.t("Cars red means people green, less than a second later and until the cars are about to go again. Whoever turns lets them cross first.")]),
		_part("People at the lights", [Game.t("A red and a green man at every crossing with lights. Whoever is still on the road at red hurries up.")]),
		_part("Drivers with a character", [Game.t("At green one after the other sets off, some quicker, some more calmly. They brake gently and keep a second behind each other."),
			Game.t("Nobody waits for a car that has already left the junction behind."),
			Game.t("Oncoming cars turn at the same time where there is room for both. In the middle of the junction, drivers brake for whoever is still in their way instead of driving through them."),
			Game.t("Whoever turns left goes a little deeper into the junction. So whoever turns right out of the same street need not wait for them."),
			Game.t("They look ahead: whoever turns sets off when the others will be gone in time, and follows the car in front as long as it keeps moving."),
			Game.t("They leave a roundabout and wait at the light behind it, not in the roundabout."),
			Game.t("They drive out of a roundabout up to the crossing behind it, and into it as soon as nobody is passing."),
			Game.t("In a roundabout they move up to the car in front. Whoever wants to get in also waits for those who only stand there for a moment."),
			Game.t("The road from the roundabout at the Colosseum to the city gate is a priority road, so that the roundabout empties quickly."),
			Game.t("They drive into a short street only when there is room for them behind its crossing, so that no junction gets blocked.")]),
		_part("Cars and people", [Game.t("Cars stop for people who are in their lane or about to be, not for those far away or already past."),
			Game.t("Whoever turns waits right in front of the crossing, no longer at the stop line."),
			Game.t("They stop half a metre in front of it and go on as soon as their lane is free. If it will be free in a moment, they roll up to it slowly."),
			Game.t("While another car is still driving over the crossing nobody can set foot on it, so there is time for one more."),
			Game.t("At a crossing without lights several cars may go in a gap, not only one."),
			Game.t("Nobody stops on a crossing in a jam, and between two gaps for cars people have more time.")]),
		_part("Main roads", [Game.t("Priority road, give way and roundabout signs, waiting lines and edge lines."),
			Game.t("Cars are faster on main roads and slower in side streets.")]),
		_part("Full load", [Game.t("Five times the cars, crowds everywhere, everything built."), Game.t("Nothing here counts.")])])
	return column(14, kids)

func _part(name: String, lines: Array) -> Control:
	return group(Game.t(name), lines.map(func(l): return paragraph("•  " + l, 14, INK)))
