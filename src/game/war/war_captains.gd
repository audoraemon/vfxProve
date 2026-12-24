class_name WarCaptains
extends RefCounted
## Crusade War 4 (D2): where our captains stand the host and what they build, read from what Halcyon brings. A fixed table, no randomness, no Faith:
## the first row that fits wins, its works are taken in its order and cut to how many the host's size can raise. Pure; the director, the Prepare and
## Results screens and the Mission Info card all ask it, so they always say the same thing.

## One work per this many of our host, on top of the first; and the most any host raises.
const WORKS_PER_HOST := 60
const WORKS_MAX := 4

const ROWS := [
	{"id": "zealot", "at": "ford", "works": ["oil", "oil", "stakes", "barricade"], "banner": "THE CAPTAINS HOLD THE FORD - OIL ON THE CROSSING"},
	{"id": "siege", "at": "gate", "works": ["barricade", "stakes", "oil", "oil"], "banner": "THE CAPTAINS HOLD THE GATE - A BARRICADE FOR THE ENGINES"},
	{"id": "hunter", "at": "hill", "works": ["stakes", "barricade", "oil", "oil"], "banner": "THE CAPTAINS TAKE THE HILL - STAKES FOR THE RIDERS"},
	{"id": "riders", "at": "hill", "works": ["stakes", "barricade", "oil", "oil"], "banner": "THE CAPTAINS TAKE THE HILL - STAKES FOR THE RIDERS"},
	{"id": "engines", "at": "gate", "works": ["barricade", "stakes", "oil", "oil"], "banner": "THE CAPTAINS HOLD THE GATE - A BARRICADE FOR THE ENGINES"},
	{"id": "plain", "at": "ford", "works": ["stakes", "oil", "oil", "barricade"], "banner": "THE CAPTAINS HOLD THE FORD - STAKES FOR THE KNIGHTS"},
]

const POSITION_WORDS := {"ford": "the ford", "gate": "the gate", "hill": "the hill"}
## Halcyon's size, told as a word and the number.
const GREAT_HOST := 600


## How many works a host of `h` raises: one, and one more for every WORKS_PER_HOST, to WORKS_MAX.
static func works_count(h: int) -> int:
	return clampi(1 + h / WORKS_PER_HOST, 1, WORKS_MAX)


## The captains' choice: {"at", "works" (build order), "why" (the row's id), "banner", "line"}.
static func choose(commander: String, tools: Array, h: int, c: int) -> Dictionary:
	for r: Dictionary in ROWS:
		if _fits(String(r.id), commander, tools):
			return _build(r, tools, h, c)
	return _build(ROWS[ROWS.size() - 1], tools, h, c)


## The same choice with the position forced to `at` (the dev override): the natural row when it stands there, else the first row of the table that does; its works as the table gives them.
static func choose_at(commander: String, tools: Array, h: int, c: int, at: String) -> Dictionary:
	var natural := choose(commander, tools, h, c)
	if String(natural.at) == at:
		return natural
	for r: Dictionary in ROWS:
		if String(r.at) == at:
			return _build(r, tools, h, c)
	return natural


static func _build(row: Dictionary, tools: Array, h: int, c: int) -> Dictionary:
	var works: Array[String] = []
	var most := {"stakes": 1, "oil": 2, "barricade": 1}
	var have := {}
	var n := works_count(h)
	for w: String in row.works:
		if works.size() >= n:
			break
		if int(have.get(w, 0)) >= int(most[w]):
			continue
		have[w] = int(have.get(w, 0)) + 1
		works.append(w)
	var banner := String(row.banner)
	if not tools.has("riders"):
		banner = banner.replace("RIDERS", "KNIGHTS")  # (the Hunter's host may bring none; the knights come with every host)
	return {"at": String(row.at), "works": works, "why": String(row.id), "banner": banner, "line": line_of(String(row.at), works, c)}


static func _fits(id: String, commander: String, tools: Array) -> bool:
	match id:
		"zealot":
			return commander == WarCommander.ZEALOT
		"siege":
			return commander == WarCommander.SIEGE
		"hunter":
			return commander == WarCommander.HUNTER
		"riders":
			return tools.has("riders")
		"engines":
			return tools.has("tower") or tools.has("catapult")
	return true


## "Your captains hold the ford against a great host of 1000: two oil pots, stakes, a barricade."
static func line_of(at: String, works: Array, c: int) -> String:
	var counts := {}
	var order: Array[String] = []
	for w: Variant in works:
		var k := String(w)
		if not counts.has(k):
			order.append(k)
			counts[k] = 0
		counts[k] = int(counts[k]) + 1
	var parts := PackedStringArray()
	for k in order:
		var n := int(counts[k])
		match k:
			"stakes":
				parts.append("stakes")
			"oil":
				parts.append("an oil pot" if n == 1 else "two oil pots")
			"barricade":
				parts.append("a barricade")
	var verb := "take" if at == "hill" else "hold"
	var host := "a great host of %d" % c if c >= GREAT_HOST else "a host of %d" % c
	return "Your captains %s %s against %s: %s." % [verb, POSITION_WORDS.get(at, "the gate"), host, ", ".join(parts)]
