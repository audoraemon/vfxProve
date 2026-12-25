class_name WarCaptains
extends RefCounted
## Crusade War 4 (D2): what our captains build before the gate, read from what Halcyon brings. A fixed table, no randomness, no Faith:
## the first row that fits wins, its works are taken in its order and cut to how many the host's size can raise. Pure; the director, the Prepare and
## Results screens and the Mission Info card all ask it, so they always say the same thing.

## One work per this many of our host, on top of the first; and the most any host raises.
const WORKS_PER_HOST := 60
const WORKS_MAX := 4

const ROWS := [
	{"id": "zealot", "works": ["oil", "oil", "stakes", "barricade"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - OIL ON THE ROAD"},
	{"id": "siege", "works": ["barricade", "stakes", "oil", "oil"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - A BARRICADE FOR THE ENGINES"},
	{"id": "hunter", "works": ["stakes", "barricade", "oil", "oil"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - STAKES FOR THE RIDERS"},
	{"id": "riders", "works": ["stakes", "barricade", "oil", "oil"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - STAKES FOR THE RIDERS"},
	{"id": "engines", "works": ["barricade", "stakes", "oil", "oil"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - A BARRICADE FOR THE ENGINES"},
	{"id": "plain", "works": ["stakes", "oil", "oil", "barricade"], "banner": "THE CAPTAINS FORM BEFORE THE GATE - STAKES FOR THE KNIGHTS"},
]

## Halcyon's size, told as a word and the number.
const GREAT_HOST := 600


## How many works a host of `h` raises: one, and one more for every WORKS_PER_HOST, to WORKS_MAX.
static func works_count(h: int) -> int:
	return clampi(1 + h / WORKS_PER_HOST, 1, WORKS_MAX)


## The captains' choice: {"at" (always "gate"), "works" (build order), "why" (the row's id), "banner", "line"}.
static func choose(commander: String, tools: Array, h: int, c: int) -> Dictionary:
	for r: Dictionary in ROWS:
		if _fits(String(r.id), commander, tools):
			return _build(r, tools, h, c)
	return _build(ROWS[ROWS.size() - 1], tools, h, c)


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
	return {"at": "gate", "works": works, "why": String(row.id), "banner": banner, "line": line_of(works, c)}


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


## "Your captains form the line before the gate against a great host of 1000: two oil pots, stakes, a barricade."
static func line_of(works: Array, c: int) -> String:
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
	var host := "a great host of %d" % c if c >= GREAT_HOST else "a host of %d" % c
	return "Your captains form the line before the gate against %s: %s." % [host, ", ".join(parts)]
