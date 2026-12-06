class_name MissionInfo
extends RefCounted
## The mission info book (Mission Info Panel, spec 2/4): per mission, a short purpose and 3-6 picture cards (title, text, spot), written
## in verbs only (no power names or keys; test_mission_info enforces it). Data and logic only; the panel draws it. A mission with no entry
## falls back to its brief and its intro tour's stops (panel_for), so the panel never opens empty.

## Book limits (Global Constraints).
const MIN_CARDS := 3
const MAX_CARDS := 6
const TITLE_MAX := 24
const TEXT_MAX := 120
const PURPOSE_MAX := 200

## The ids the book is meant to cover (Tasks 3-4 fill them).
const IDS := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens", "feud", "mask", "usurper", "trial"]

## The entries, by mission id: {"purpose": String, "cards": [{"title", "text", "spot"}]}. A spot is a key the mission's director answers live
## (MissionDirector.info_spot); "" is a card with no picture. Tier 1 is here (Task 3); Tier 2 follows (Task 4).
const BOOK := {
	"warning": {
		"purpose": "A star falls, and three watchmen mean to wake the bell. If a warning reaches the Temple, the night is lost. Stop each one before it gets there.",
		"cards": [
			{"title": "The watchmen", "text": "Each waits at a gate post, then runs for the bellkeeper at his own time. Stop him first.", "spot": "watchman"},
			{"title": "The bellkeeper", "text": "A warning that reaches him rings the bell, and then he runs for the Temple himself.", "spot": "keeper"},
			{"title": "The bell tower", "text": "Break the bell and the runners walk instead. That only buys time; it never wins the night.", "spot": "tower"},
			{"title": "The Temple", "text": "A warning that reaches its door loses the night. Stop the runner before it.", "spot": "temple"},
			{"title": "The clock", "text": "The watchmen set off about twenty seconds apart, the first near 0:20. Dawn with a warning alive loses.", "spot": ""},
		],
	},
	"tax_collector": {
		"purpose": "The crown sends three collectors to the debtors' doors for its tribute. Coin that reaches the Treasury is the crown's. Keep it short of its quota before dawn.",
		"cards": [
			{"title": "The tax collector", "text": "He knocks at three doors, takes each house's coin, then carries the satchel to the Treasury.", "spot": "collector:0"},
			{"title": "The deputies", "text": "Two more walk their own rounds. When a collector falls, his doors pass to the nearest one still walking.", "spot": "collector:1"},
			{"title": "A debtor's door", "text": "He stands there eight seconds. Confuse him then, or ruin the house, and its coin is lost.", "spot": "debtor"},
			{"title": "The Treasury", "text": "Coin that gets in is secured for good. Stop the satchel on the road, before this gate.", "spot": "treasury"},
			{"title": "The quota", "text": "The crown needs about fifty of the hundred coin. Each tag shows a satchel or a house's coin.", "spot": ""},
		],
	},
	"spoiled_harvest": {
		"purpose": "Carts empty the crown's granaries toward the Citadel, and the crown needs sixty of the hundred. Spoil the grain, or stop the carts, before enough arrives.",
		"cards": [
			{"title": "The granaries", "text": "Burn it, rot it or bring it down and its store is lost. Its watchmen beat out fires, never rot.", "spot": "granary:0"},
			{"title": "The staged load", "text": "The next load waits in sacks at the door. Lift or crush it and only that load is lost.", "spot": "sacks:1"},
			{"title": "The carters", "text": "A carter loads ten seconds, then hauls to the Citadel. Stop him and his load is lost; another comes later.", "spot": "carter:2"},
			{"title": "The watchmen", "text": "They stand at each granary and beat out its fire. Draw them off or take them away first.", "spot": "watchman:1"},
			{"title": "The reserve", "text": "Each load that reaches the Citadel counts for the crown. Dawn ends the night too.", "spot": ""},
		],
	},
	"lost_lamb": {
		"purpose": "A runaway acolyte hides in the town, afraid of the Temple, and the Temple's men want him back. Lead him out through a gate before dawn.",
		"cards": [
			{"title": "The acolyte", "text": "He waits in hiding, then sets out for a gate that is clear. He halts rather than walk into a watcher's sight.", "spot": "acolyte"},
			{"title": "The Side Gate", "text": "One warden watches it, and a patrol crosses it. Clear it of watchers and he walks out.", "spot": "way:0"},
			{"title": "The West Gate", "text": "Two posts and two patrols watch it. Clear it, or take him through it yourself.", "spot": "way:1"},
			{"title": "The investigator", "text": "He leaves the Temple at once, searches doorways, then walks after the acolyte. Stop or delay him.", "spot": "investigator"},
			{"title": "The patrols", "text": "A patrolman who sees the acolyte seizes him and marches him back to the Temple.", "spot": "patrol"},
			{"title": "The clock", "text": "If he is taken, dies, or dawn comes first, the night is lost.", "spot": ""},
		],
	},
	"first_prayers": {
		"purpose": "The poor have no shrine of their own, and they fear the Temple. Three of them must pray at the old shrine, unwatched, and come up believing.",
		"cards": [
			{"title": "The old shrine", "text": "Each prayer takes twenty seconds below ground. Nobody may be seen going in.", "spot": "shrine"},
			{"title": "The door", "text": "Green while no guard watches it, red while one does. The poor go down only while it is clear.", "spot": "door"},
			{"title": "The guards", "text": "Two Faithful watch the door. A wonder near one turns him away; a fire keeps him turned.", "spot": "guard"},
			{"title": "Those who want a sign", "text": "A doubter walks to the shrine once a wonder lands near him, if it does not touch him.", "spot": "doubter"},
			{"title": "The afraid", "text": "A frightened man will not pray while his brother watches him. Stop that watch.", "spot": "afraid"},
			{"title": "The brothers", "text": "Each keeps one afraid man back. At 1:00 and 1:30 a brother leads him away to the Temple.", "spot": "brother"},
		],
	},
}

## Test hook: entries a test injects (they win over BOOK); clear with `extra.clear()`.
static var extra := {}


## The book's entry for a mission, {} when it has none.
static func entry(id: String) -> Dictionary:
	if extra.has(id):
		return extra[id]
	if BOOK.has(id):
		return BOOK[id]
	return {}


## Every id that has an entry (the book's, then injected ones).
static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k in BOOK:
		out.append(String(k))
	for k in extra:
		if not out.has(String(k)):
			out.append(String(k))
	return out


## What the panel shows for this night: {"name", "purpose", "goal", "lose", "cards", "fallback"}. The book's entry; else the brief and
## the intro tour's stops (spot "@x,y", no title); else the header alone.
static func panel_for(rules: Rules) -> Dictionary:
	var out := {"name": "", "purpose": "", "goal": "", "lose": "", "cards": [], "fallback": false}
	if rules == null or rules.mission == null:
		return out
	var def: MissionDef = rules.mission
	out["name"] = def.name
	out["goal"] = def.goal
	out["lose"] = def.lose
	var e := entry(def.id)
	if not e.is_empty():
		out["purpose"] = String(e.get("purpose", ""))
		var cards: Array = []
		for c: Dictionary in e.get("cards", []):
			cards.append({"title": String(c.get("title", "")), "text": String(c.get("text", "")), "spot": String(c.get("spot", ""))})
		out["cards"] = cards
		return out
	out["fallback"] = true
	out["purpose"] = " ".join(def.brief)
	var cards: Array = []
	if rules.director != null:
		for stop: Array in rules.director.tour():
			var at: Vector2 = stop[0]
			cards.append({"title": "", "text": String(stop[1]), "spot": "@%s,%s" % [at.x, at.y]})
	out["cards"] = cards
	return out
