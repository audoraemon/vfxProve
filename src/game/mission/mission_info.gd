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
const MIST_TEXT := "It lies on two quarters until the mission ends. Whoever is in it, or looks into it, sees less far. Ears hear as well."

## The ids the book is meant to cover (Tasks 3-4 fill them).
const IDS := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens", "feud", "mask", "usurper", "trial", "crusade", "tutorial_warning",
	"cube_t1", "cube_t2", "cube_t3", "cube_t4"]

## The entries, by mission id: {"purpose": String, "cards": [{"title", "text", "spot"}]}. A spot is a key the mission's director answers live
## (MissionDirector.info_spot); "" is a card with no picture. Tier 1 (Task 3) and Tier 2 (Task 4) are here.
const BOOK := {
	"tutorial_warning": {  # TutorialNight.ID: the guided first night, one watchman (panel_for reads it when the director is a TutorialNightDirector)
		"purpose": "One watchman saw the star and means to wake the bell. Stop him before he reaches the Temple, and the night is won.",
		"cards": [
			{"title": "The watchman", "text": "He waits at his post, then runs for the bellkeeper. Stop him before he gets there.", "spot": "watchman"},
			{"title": "The bellkeeper", "text": "A warning that reaches him rings the bell, and then he runs for the Temple himself.", "spot": "keeper"},
			{"title": "The Temple", "text": "A warning that reaches its door loses the night. Stop the runner before it.", "spot": "temple"},
			{"title": "The clock", "text": "Dawn comes slowly tonight. If the warning is still alive at dawn, the night is lost.", "spot": ""},
		],
	},
	"warning": {
		"purpose": "A star falls, and three watchmen mean to wake the bell. If a warning reaches the Temple, the night is lost. Stop each one before it gets there.",
		"cards": [
			{"title": "The watchmen", "text": "Each waits at a gate post, then runs for the bellkeeper at his own time. Stop him first.", "spot": "watchman"},
			{"title": "The bellkeeper", "text": "A warning that reaches him rings the bell, and then he runs for the Temple himself.", "spot": "keeper"},
			{"title": "The bell tower", "text": "Break the bell and the runners walk instead. That only buys time; it never wins the night.", "spot": "tower"},
			{"title": "The Temple", "text": "A warning that reaches its door loses the night. Stop the runner before it.", "spot": "temple"},
			{"title": "The clock", "text": "The watchmen set off about twenty seconds apart, the first 0:20 into the night. Dawn with a warning alive loses.", "spot": ""},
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
			{"title": "The carters", "text": "A carter loads ten seconds, then hauls to the Citadel. Stop him and that load is lost.", "spot": "carter:2"},
			{"title": "The watchmen", "text": "They stand at each granary and beat out its fire. Draw them off or take them away first.", "spot": "watchman:1"},
			{"title": "The reserve", "text": "Each load that reaches the Citadel counts for the crown. Dawn ends the night too.", "spot": ""},
		],
	},
	"lost_lamb": {
		"purpose": "A runaway acolyte hides in the town, afraid of the Temple, and the Temple's men want him back. Lead him out through a gate before dawn.",
		"cards": [
			{"title": "The acolyte", "text": "He waits in hiding, then sets out for a gate that is clear. He halts rather than walk into a watcher's sight.", "spot": "acolyte"},
			{"title": "The Side Gate", "text": "One warden watches it, and a patrol crosses it. Clear it of watchers and he walks out.", "spot": "way:0"},
			{"title": "The West Gate", "text": "Two posts and two patrols watch it. He leaves only by a clear way: clear it, or lead him out through it.", "spot": "way:1"},
			{"title": "The investigator", "text": "He leaves the Temple at once, searches doorways, then walks after the acolyte. Stop or delay him.", "spot": "investigator"},
			{"title": "The patrols", "text": "A patrolman who sees the acolyte seizes him and marches him back to the Temple.", "spot": "patrol"},
			{"title": "The clock", "text": "If he is taken, dies, or dawn comes first, the night is lost.", "spot": ""},
		],
	},
	"first_prayers": {
		"purpose": "The poor have no shrine of their own, and they fear the Temple. Three of them must pray at the old well, unwatched, and come up believing.",
		"cards": [
			{"title": "The old well", "text": "Each prayer takes twenty seconds below ground. Nobody may be seen going in.", "spot": "shrine"},
			{"title": "The door", "text": "Green while no guard watches it, red while one does. The poor go down only while it is clear.", "spot": "door"},
			{"title": "The guards", "text": "Two Faithful watch the door. A wonder near one turns him away; a fire keeps him turned.", "spot": "guard"},
			{"title": "Those who want a sign", "text": "A doubter walks to the well once a wonder lands near him, if it does not touch him.", "spot": "doubter"},
			{"title": "The afraid", "text": "A frightened man will not pray while his brother watches him. Stop that watch.", "spot": "afraid"},
			{"title": "The brothers", "text": "Each keeps one afraid man back. At 1:00 and 1:30 into the night a brother leads him to the Temple.", "spot": "brother"},
		],
	},
	"three_omens": {
		"purpose": "Three crowds gather by day, each with a priest of Halcyon ready to explain anything strange away. Show each crowd a different sign before the sermon ends.",
		"cards": [
			{"title": "The crowds", "text": "Twelve people stand talking at each of three places. A crowd sees a sign when four of them witness it.", "spot": "crowd:0"},
			{"title": "The priests", "text": "A priest explains a sign away in five seconds. Stop him, or pull his crowd off, and the sign counts.", "spot": "priest:0"},
			{"title": "Weather", "text": "Sky, earth and fire look like weather. One counts only with a second sign of another kind within 30 seconds.", "spot": "crowd:1"},
			{"title": "Three kinds", "text": "A believing crowd stays so. Its kind must differ from the others: a repeat counts for nothing.", "spot": "crowd:2"},
			{"title": "The Temple answers", "text": "A lost priest is replaced once, in about 35 seconds. When the bell tolls, a second priest comes to each doubting crowd.", "spot": ""},
			{"title": "The sermon", "text": "At 4:00 into the night the sermon ends and unbelieving crowds go home. A crowd cut below four gathers again.", "spot": ""},
		],
	},
	"feud": {
		"purpose": "The Town Watch and the Temple wardens keep an uneasy truce, walking the streets in mixed patrols. Bring two districts to blows before the captains sign the Concord.",
		"cards": [
			{"title": "The patrols", "text": "Three patrols walk their streets, two watchmen and two wardens in a file. Each patrol's district holds a grudge.", "spot": "patrol:0"},
			{"title": "The grudge", "text": "A blamed harm, an open attack or a shaming each adds 50. At 100 the district brawls, and that counts for good.", "spot": "patrol:1"},
			{"title": "Blame", "text": "A man harmed in his partner's sight, with the other side nearest, is blamed on them. Without that it adds nothing.", "spot": "patrol:2"},
			{"title": "Two kinds", "text": "A district's two acts must differ in kind. If the town knows a god is here, both sides unite and every grudge halves.", "spot": ""},
			{"title": "The captains", "text": "A Truce Captain of each side waits at the Hall. At grudge 50 they walk there and calm it to 0 in eight seconds.", "spot": "captain:0"},
			{"title": "The Concord", "text": "4:30 into the night the captains sign it at the Hall; no grudge can rise. Keep them from the Hall to hold it off.", "spot": "hall"},
		],
	},
	"mask": {
		"purpose": "Two Eyes of the Inquisition hide among twelve suspects; 3:00 into the night all walk for the Temple. Learn who they are by how they act, and stop them.",
		"cards": [
			{"title": "The suspects", "text": "Twelve suspects, marked ?, walk in four groups of three from stall to stall, talking at each. Two groups hide an Eye.", "spot": "group:0"},
			{"title": "A fright", "text": "A loud sign the whole group sees: most run home, but an Eye and one timid innocent run for the Temple.", "spot": "group:1"},
			{"title": "A wonder", "text": "A body, a fire, a light or fallen goods: most stare, but an Eye and one aloof innocent look once and walk on.", "spot": "group:2"},
			{"title": "Every one must see", "text": "A test counts only if all the group outside saw it. A stranger lifted away is a wonder; walled in, a fright.", "spot": "group:3"},
			{"title": "A wrong guess", "text": "Kill an innocent before an Eye's group and both Eyes run. Each one killed, seen or not, hastens the walk-out a minute.", "spot": ""},
			{"title": "A running Eye", "text": "Stop a masked Eye, or one the other group sees, and the other runs. A runner shrugs off the sign kind that warned him.", "spot": "eye"},
		],
	},
	"usurper": {
		"purpose": "Captain Vey commands the watch, Sergeant Brask is next, and Lieutenant Oren prays to you. Take both rivals out of command, then win Oren the council's vote 4:00 into the night.",
		"cards": [
			{"title": "Lieutenant Oren", "text": "He walks the north wall alone and must not die. Accused, he is marched to the cells in about 45 seconds.", "spot": "oren"},
			{"title": "The rivals", "text": "Vey walks the north street, Brask drills the yard. Each is out if dead, gone, shamed before three of his men, or sick.", "spot": "vey"},
			{"title": "Sworn men", "text": "Two sworn men keep near each rival. One who sees his master fall takes his place. Get the rival alone, or take them too.", "spot": "sworn"},
			{"title": "The accusation", "text": "A death names Oren unless four saw him elsewhere; two rivals taken by one kind of act always do. Free him on the march.", "spot": "cells"},
			{"title": "Supporters", "text": "Win three of six, and keep three free: show the undecided a wonder, frighten a guest from his rival, free the outspoken.", "spot": "council"},
			{"title": "The council", "text": "By 4:00 into the night, or once both rivals are out and three are won, Oren stands at the Watch House with them.", "spot": "watch_house"},
		],
	},
	"trial": {
		"purpose": "Hesta, a believer, is tried in the square 3:30 into the night. Break two of four conditions for good, each by a different kind of act: people, platform, crowd or Hesta.",
		"cards": [
			{"title": "The Accuser", "text": "Brother Cael leaves the Temple with two wardens and preaches from 1:30 into the night. A deputy replaces him.", "spot": "accuser"},
			{"title": "The Magistrate", "text": "He waits in the Hall, walks out 2:45 into the night, presides on the deck. The Hall's fall kills him; a second comes.", "spot": "magistrate"},
			{"title": "The platform", "text": "Carpenters build it by 2:30 into the night, once more if it falls. A fall that misses him leaves him dazed, alive.", "spot": "platform"},
			{"title": "The crowd", "text": "From 2:00 into the night people gather, and the trial needs fifteen. A scattered crowd gathers once more.", "spot": "crowd"},
			{"title": "Hesta", "text": "She waits in the Watch House cell until 3:00 into the night; bring it down and she dies. Free her through a gate.", "spot": "hesta"},
			{"title": "The trial runs", "text": "Accuser and Magistrate count as one break. Freeing Hesta counts too. At 3:30 into the night the trial runs 20 seconds.", "spot": ""},
		],
	},
	# The Awaken rites. The tree is at the chamber's centre, the Lantern stone south of it.
	"cube_t1": {
		"purpose": "Plant a seed in the Cube and grow a Sapling before dawn. Halcyon's parties walk in from both ends to stop it.",
		"cards": [
			{"title": "The Sapling", "text": "Your believers chant round it and it grows. Ripen it before dawn, or lose with too few left to chant.", "spot": "@0,0"},
			{"title": "The Lantern stone", "text": "An inquisitor who lights it stops the tree until he dies or leaves. Stop each one before he gets there.", "spot": "@0,3.4"},
			{"title": "The gate stones", "text": "Set them while you plan to lengthen the parties' roads. The tree must stay reachable.", "spot": "@-30.5,-15.75"},
			{"title": "The Believer Gates", "text": "Up to 4 believers come out of the open one every 10 seconds. Press G or click a gate to open the other.", "spot": "@-6.75,-6.75"},
		],
	},
	"cube_t2": {
		"purpose": "Plant a new seed in the Cube and grow a Young Tree before dawn. Halcyon's parties come from three sides, and one of them brings a lantern.",
		"cards": [
			{"title": "The Young Tree", "text": "Your believers chant round it and it grows. Ripen it before dawn, or lose with too few left to chant.", "spot": "@0,0"},
			{"title": "The Lantern stone", "text": "An inquisitor who lights it stops the tree until he dies or leaves. Stop each one before he gets there.", "spot": "@0,3.4"},
			{"title": "The lantern bearer", "text": "Near him the frightened, the led and the sleeping come to in 2 seconds; he does in 3. His light dies with him.", "spot": ""},
			{"title": "The gate stones", "text": "Set them while you plan to lengthen the parties' roads. The tree must stay reachable.", "spot": ""},
		],
	},
	"cube_t3": {
		"purpose": "Plant a new seed in the Cube and grow an Elder Tree before dawn. A lantern bearer walks with the parties, and now a stone-breaker too.",
		"cards": [
			{"title": "The Elder Tree", "text": "Your believers chant round it and it grows. Ripen it before dawn, or lose with too few left to chant.", "spot": "@0,0"},
			{"title": "The Lantern stone", "text": "An inquisitor who lights it stops the tree until he dies or leaves. Stop each one before he gets there.", "spot": "@0,3.6"},
			{"title": "The lantern bearer", "text": "Near him the frightened, the led and the sleeping come to in 2 seconds; he does in 3. His light dies with him.", "spot": ""},
			{"title": "The stone-breaker", "text": "He walks to the first raised gate on his road and breaks it in 10 seconds. Stop him and he starts again.", "spot": ""},
			{"title": "A broken gate", "text": "It stays down until that wave is over. Its stone is yours again when you next plan.", "spot": ""},
		],
	},
	"cube_t4": {
		"purpose": "Plant a new seed in the Cube and grow an Ancient Tree before dawn. Parties come from four sides, and Halcyon watches what they see.",
		"cards": [
			{"title": "The Ancient Tree", "text": "Your believers chant round it and it grows. Ripen it before dawn, or lose with too few left to chant.", "spot": "@0,0"},
			{"title": "The Lantern stone", "text": "An inquisitor who lights it stops the tree until he dies or leaves. Stop each one before he gets there.", "spot": "@0,3.6"},
			{"title": "The lantern bearer", "text": "Near him the frightened, the led and the sleeping come to in 2 seconds; he does in 3. His light dies with him.", "spot": ""},
			{"title": "The stone-breaker", "text": "He walks to the first raised gate on his road and breaks it in 10 seconds. Stop him and he starts again.", "spot": ""},
			{"title": "A broken gate", "text": "It stays down until that wave is over. Its stone is yours again when you next plan.", "spot": ""},
			{"title": "Halcyon's Gaze", "text": "Each death a marcher sees adds 8. Full, it stops the tree for 12 seconds. A death nobody sees adds nothing.", "spot": ""},
		],
	},
}

## Crusade War (Task 10): the battle's own entry. Pictures are live (CrusadeInfo answers the spots: ram, priest, bearer, champion, gate).
const CRUSADE := {
	"purpose": "Halcyon marches on the town with a ram and a host many times yours. Break their spirit, or clear the field, before dawn.",
	"cards": [
		{"title": "The ram", "text": "It rolls to the gate and strikes it. Three wonders wreck it; blades never hurt it. Kill or turn its crew and it stops.", "spot": "ram"},
		{"title": "The war priests", "text": "Each walks behind a squad and raises holy ground. Fell him to lift it. Nothing cast into the ring lands.", "spot": "priest"},
		{"title": "The standard bearers", "text": "Their banners spur the crusaders on. Fell one and their spirit drops. Turn one and his squad defects: 10 more lost.", "spot": "bearer"},
		{"title": "The Champion", "text": "He waits at the rear, then rides to the front. Three wonders fell him; blades alone never do.", "spot": "champion"},
		{"title": "The gate", "text": "Eight ram blows break it, and the night is lost. Your archers shoot from the wall above it.", "spot": "gate"},
		{"title": "The spirit bars", "text": "Spirit falls with each death and flight; your god's kill near your host lifts yours. Theirs cannot break before wave 3.", "spot": ""},
	],
}

## Crusade War 2 (Task 8): the cards a crusade adds when it brings a tool (CrusadeMuster.tools), after the ram's card; the director answers their spots when its tools exist (a spot it does not answer is a card without a picture).
const CRUSADE_TOOLS := {
	"tower": {"title": "The siege tower", "text": "It rolls to the wall and lands eight men who unbar the gate. Burn or break it first; fire counts double.", "spot": "tower"},
	"catapult": {"title": "The catapult", "text": "It rolls into range and hurls a stone every 14 seconds; a shadow warns you first. Break it or its crew.", "spot": "catapult"},
	"riders": {"title": "The riders", "text": "At 2:00 a horn sounds and six horsemen ride in from a side edge at your Prophet and line. Strike them as they come.", "spot": "riders"},
	"bridge": {"title": "The bridge", "text": "A pit that shuts the ford is bridged by Halcyon's crew under a countdown. Break the planks or fell the crew.", "spot": "bridge"},
}

## The Battle Line: our own army's card, before the captains': where it stands and what it does by itself.
const LINE_CARD := {"title": "Your line", "text": "It stands before the gate and steps out to fight. The men who do not fight rest. It opens a lane for the ram.", "spot": "line"}

## Crusade War 4 (D2): the captains' card, before the commander's: they choose the works from what Halcyon brings, and say so on a banner.
const CAPTAINS_CARD := {"title": "Your captains", "text": "They read what Halcyon brings and build before the gate: stakes, oil or a barricade.", "spot": "works"}

## Test hook: entries a test injects (they win over BOOK); clear with `extra.clear()`.
static var extra := {}


## The book's entry for a mission, {} when it has none. At a `tier` whose ScaleBook profile carries `info`, each key of it replaces
## that section of the entry (Mission Cards §6.6); tier 0 or no `info` gives the book's entry as is.
static func entry(id: String, tier := 0) -> Dictionary:
	var base: Dictionary = {}
	if extra.has(id):
		base = extra[id]
	elif BOOK.has(id):
		base = BOOK[id]
	elif CrusadeBook.is_crusade(id):
		base = CRUSADE
	if tier <= 0 or base.is_empty():
		return base
	var info: Dictionary = ScaleBook.profile(id, tier).get("info", {})
	if info.is_empty():
		return base
	var out := base.duplicate(true)
	for k in info:
		out[k] = info[k]
	return out


## Every id that has an entry (the book's, then injected ones).
static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k in BOOK:
		out.append(String(k))
	out.append(CrusadeBook.ID)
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
	var e := entry(TutorialNight.ID if rules.director is TutorialNightDirector else def.id, def.tier)  # the guided night reads its own entry (TUT-7)
	if not e.is_empty():
		out["purpose"] = String(e.get("purpose", ""))
		var cards: Array = []
		for c: Dictionary in e.get("cards", []):
			cards.append({"title": String(c.get("title", "")), "text": String(c.get("text", "")), "spot": String(c.get("spot", ""))})
		if CrusadeBook.is_crusade(def.id):
			cards = _with_crusade_cards(cards, def)
			if rules.director != null and rules.director.has_method(&"bridge_live") and bool(rules.director.call(&"bridge_live")) and not cards.is_empty():
				cards.insert(1, _card_of(CRUSADE_TOOLS["bridge"]))  # (CW4 B3: while a bridge is called or stands, the card after the ram's tells of it)
		out["cards"] = _with_mist_card(cards, rules)
		return out
	out["fallback"] = true
	out["purpose"] = " ".join(def.brief)
	var cards: Array = []
	if rules.director != null:
		for stop: Array in rules.director.tour():
			var at: Vector2 = stop[0]
			cards.append({"title": "", "text": String(stop[1]), "spot": "@%s,%s" % [at.x, at.y]})
	out["cards"] = _with_mist_card(cards, rules)
	return out


## A dawn's thick mist (DawnMist) has a card of its own, the last, with a picture of the quarter it lies on.
static func _with_mist_card(cards: Array, rules: Rules) -> Array:
	var crowd: Crowd = rules.director.crowd if rules.director != null else null
	if is_instance_valid(crowd) and crowd.mist != null:
		var at := crowd.mist.rects[0].get_center()
		cards.append({"title": "The mist", "text": MIST_TEXT, "spot": "@%s,%s" % [at.x, at.y]})
	return cards


## The crusade's cards with the tools its muster brings set in after the ram's; our line's card, the captains' and the commander's come last.
static func _with_crusade_cards(cards: Array, def: MissionDef) -> Array:
	var extra_cards: Array = []
	if def.muster != null:
		for tool in def.muster.tools:
			if CRUSADE_TOOLS.has(tool):
				extra_cards.append(_card_of(CRUSADE_TOOLS[tool]))
	if cards.is_empty():
		return cards
	var lead := def.muster.commander if def.muster != null else WarCommander.MARSHAL
	var out: Array = cards.slice(0, 1) + extra_cards + cards.slice(1)
	out.append(_card_of(LINE_CARD))
	out.append(_card_of(CAPTAINS_CARD))
	out.append(commander_card(lead, def.god_type))
	return out


## Crusade War 3 (spec 8.5): the commander's card, last in the panel: what he does (the tell) and what answers him, in verbs only. No spot: it has no picture.
static func commander_card(id: String, god_type := "") -> Dictionary:
	var w := WarCommander.words(id, god_type)
	return {"title": String(w.title).substr(0, 1).to_upper() + String(w.title).substr(1), "text": "%s %s" % [w.tell, w.counter], "spot": ""}


static func _card_of(c: Dictionary) -> Dictionary:
	return {"title": String(c.title), "text": String(c.text), "spot": String(c.spot)}
