class_name TalkText
extends RefCounted
## Town Talk's words, and nothing else: the conversations citizens hold, the facts each one needs before it may be said,
## and what they shout at a danger. Every line must be true when it is said, so a row asks for whatever it speaks of.
##
## A row: "topic" (one of TOPICS), "lines" (2 to 4, each up to 42 letters), any of NEEDS, and optionally "solo" (one line,
## muttered by a person standing alone) and "by" (who says each line, as places in the group; BY when left out).

## What a group can talk about, the most pressing first (spec 5.1).
const TOPICS := [&"now", &"strange", &"past", &"coming", &"tonight", &"faith", &"daily"]
## The facts a row can ask for.
const NEEDS := ["event", "look", "fell", "state", "mission", "won", "dead", "bell", "known", "ago", "nights", "role", "light"]
## Who says each line when a row does not say: two people, turn about.
const BY := [0, 1, 0, 1]
## The missions a row can name; "crusade" is one more, for past nights only.
const MISSIONS: PackedStringArray = ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens",
	"feud", "mask", "usurper", "trial", "miras_house", "broken_lanterns", "bell_ringers", "market_panic", "informer",
	"hide_faithful", "silence_witness"]

const ROWS: Array = [
	# What just happened
	{"topic": &"now", "event": &"cast", "look": &"lightning", "state": &"calm", "lines": ["Lightning. From a clear sky.", "It happens.", "Does it?"]},
	{"topic": &"now", "event": &"cast", "look": &"fire", "lines": ["Something is burning!", "All of it?", "Not the bread, I hope."]},
	# How strange this night is
	{"topic": &"strange", "state": &"uneasy", "lines": ["My mother says a god is angry.", "Your mother says that about the soup."]},
	{"topic": &"strange", "state": &"known", "lines": ["It's a god. It has to be.", "Which one?", "Does it matter?"]},
	# Last nights
	{"topic": &"past", "mission": "tax_collector", "won": true, "lines": ["The tax man is dead.", "Good. Who do we pay now?"]},
	{"topic": &"past", "dead": "many", "lines": ["Who lives in that house now?", "People who haven't heard."]},
	{"topic": &"past", "fell": &"tavern", "lines": ["The tavern stands again.", "They always start with the tavern."]},
	{"topic": &"past", "mission": "tax_collector", "won": false, "lines": ["The collector got through.", "Then hide the good spoons."]},
	{"topic": &"past", "bell": true, "lines": ["Did you sleep?", "With that bell? I prayed."]},
	# Coming nights
	{"topic": &"coming", "lines": ["Knights are coming. Hundreds.", "To save us?", "From us, I think."]},
	# Tonight: a line that names the time has a night form and a day form
	{"topic": &"tonight", "mission": "tax_collector", "light": &"night", "lines": ["He comes tonight.", "I have nothing left.", "He takes that too."]},
	{"topic": &"tonight", "mission": "tax_collector", "light": &"day", "lines": ["He comes today.", "I have nothing left.", "He takes that too."]},
	{"topic": &"tonight", "mission": "trial", "lines": ["Did she do it?", "There's a trial. Someone did."]},
	# Faith
	{"topic": &"faith", "lines": ["I asked, and it answered.", "What did it say?", "It doesn't say. It does."]},
	# Daily life
	{"topic": &"daily", "role": CitizenProfile.Role.BAKER, "lines": ["Bread's smaller.", "The price isn't."]},
	{"topic": &"daily", "role": CitizenProfile.Role.WASHER, "lines": ["Ash on the sheets again.", "Call them grey."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Why is there a hole there?", "Eat your bread."]},
]

## One short shout, by the look of the danger (or "collapse" for a falling building); "any" serves every danger.
const SHOUTS := {
	&"fire": ["Fire!"],
	&"lightning": ["Lightning!"],
	&"storm": ["The wind!"],
	&"flood": ["The water!"],
	&"quake": ["The ground!"],
	&"miasma": ["Don't breathe!"],
	&"collapse": ["The roof!"],
	&"any": ["Run!", "Get inside!"],
}


## Whether `row` may be said under `facts`: every need it names is met (a fact that is missing never is), it is a lone
## line only for a person alone, and there are enough people ("people", two when not given) for its speakers.
static func fits(row: Dictionary, facts: Dictionary) -> bool:
	var solo: bool = row.get("solo", false)
	if solo != bool(facts.get("solo", false)):
		return false
	var by: Array = row.get("by", [0] if solo else BY.slice(0, 2))
	if by.max() >= int(facts.get("people", 2)):
		return false
	for need: String in NEEDS:
		if row.has(need) and not (facts.has(need) and _met(row[need], facts[need])):
			return false
	return true


## The rows of `topic` that may be said under `facts`, as indexes in ROWS.
static func fitting(topic: StringName, facts: Dictionary) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in ROWS.size():
		if ROWS[i].topic == topic and fits(ROWS[i], facts):
			found.append(i)
	return found


## What somebody shouts at a danger of this `look`: its own words or anybody's, picked by the caller's `roll`.
static func shout(look: StringName, roll: int) -> String:
	var words: Array = SHOUTS.get(look, []) + SHOUTS[&"any"]
	return words[posmod(roll, words.size())]


## A fact that is a list holds the need (the group's roles, a night's looks); a need that is a list holds the fact.
static func _met(need: Variant, fact: Variant) -> bool:
	if fact is Array:
		return need in (fact as Array)
	if need is Array:
		return fact in (need as Array)
	return need == fact
