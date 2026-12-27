class_name GriefText
extends RefCounted
## The words of grief, and nothing else: the names of ordinary people, the cry over a dead one, what a mourner says on his
## knees, the answer of somebody near, and what the family speaks of for the rest of the night. "{name}" stands for the
## dead, "{NAME}" for the same in capitals. The game does not know who was whose wife, son or sister, nor a he from a she:
## no line says so. The family is never funny; a neighbour may be dry, never cruel. Nobody speaks of a dead child.

## Names that suit anybody, at most six letters; no figure of a mission, a wish or the war has one of them.
const NAMES: PackedStringArray = ["Robin", "Wyn", "Merle", "Perrin", "Alder", "Briar", "Darcy", "Ellis", "Emlyn", "Fenn", "Garnet",
	"Kerry", "Marlow", "Morgan", "Nevin", "Orrin", "Quill", "Rowan", "Sorrel", "Tegan", "Yarrow", "Arden", "Avery", "Bevin", "Blythe",
	"Carey", "Faren", "Hadley", "Harlow", "Innes", "Jory", "Lorne", "Maren", "Noll", "Oakley", "Rory", "Shea", "Sidney", "Tully",
	"Vesper", "Linden", "Aubrey", "Pell", "Lark", "Ashby", "Bryn", "Sorley", "Hale"]

## The facts a row of CRY, WEEP or COMFORT can ask for: "tie" (&"family", &"talk": they were talking just now, &"work": they
## work at one place, &"home": they live next door), "state" (&"calm", &"uneasy", &"known": the town and the god), "look" (what killed, as TownMemory has it).
const NEEDS := ["tie", "state", "look"]

## Out loud, in the second after the death, by whoever stands nearest of those who lost somebody.
const CRY: Array = [
	{"line": "{name}! {NAME}!"},
	{"line": "{name}! No!"},
	{"line": "No. No, no. {name}!"},
	{"line": "{name}! Get up!"},
	{"line": "Not {name}! Not {name}!"},
	{"line": "That's {name}! That's {name}!"},
	{"line": "Somebody help {name}!"},
	{"line": "{name}! Answer me!"},
	{"state": &"known", "line": "You took {name}!"},
	{"state": &"known", "line": "Give {name} back!"},
]

## On his knees. "lines": one or two, the first out loud.
const WEEP: Array = [
	{"tie": &"family", "lines": ["Get up. {name}. Get up."]},
	{"tie": &"family", "lines": ["I was right here.", "Right here."]},
	{"tie": &"family", "lines": ["It should have been me."]},
	{"tie": &"family", "lines": ["You said you'd come home.", "You said."]},
	{"tie": &"family", "lines": ["Don't leave me with the empty house."]},
	{"tie": &"family", "lines": ["Who do I talk to now, {name}?"]},
	{"tie": &"family", "lines": ["I didn't say goodbye.", "I didn't even look up."]},
	{"tie": &"family", "lines": ["No. We had so much left to do."]},
	{"tie": &"talk", "lines": ["We were talking. Just now.", "Just now."]},
	{"tie": &"talk", "lines": ["You didn't finish, {name}.", "What were you going to say?"]},
	{"tie": &"work", "lines": ["Who takes your place tomorrow?", "Nobody. Nobody can."]},
	{"tie": &"work", "lines": ["Every morning, {name}.", "You were there every morning."]},
	{"tie": &"home", "lines": ["Your door is next to mine, {name}.", "Who opens it now?"]},
	{"tie": &"home", "lines": ["I can see your window from mine.", "I won't look tonight."]},
	{"tie": &"home", "lines": ["Who do I say good morning to?"]},
	{"state": [&"calm", &"uneasy"], "lines": ["Why? {name} did nothing. Why?"]},
	{"state": &"uneasy", "lines": ["What did this?", "What does this to a person?"]},
	{"state": &"known", "lines": ["We prayed to you.", "We prayed!"]},
	{"state": &"known", "lines": ["What did {name} ever do to you?"]},
	{"state": &"known", "lines": ["Take me. Put {name} back."]},
	{"look": &"fire", "lines": ["I couldn't get through the fire.", "I couldn't."]},
	{"look": &"lightning", "lines": ["One flash. And then no {name}."]},
	{"look": &"flood", "lines": ["The water didn't even slow down."]},
]

## Once, by somebody who stands close by.
const COMFORT: Array = [
	{"line": "Come away from there."},
	{"line": "Don't look. Look at me."},
	{"line": "I'll stay with you."},
	{"line": "Breathe. Just breathe."},
	{"line": "Come. Not here."},
	{"line": "I'm sorry. I'm so sorry."},
	{"line": "I knew {name} too."},
	{"line": "It was quick. Hold on to that."},
	{"line": "Lean on me when you can."},
	{"line": "There was nothing you could do."},
]

## Later, as rows of Town Talk (TalkText): the topic `grief`, said only by a group that holds somebody who lost someone
## tonight. "kin" is &"one" (he speaks first, unless "by" says otherwise) or &"both" (two of one family). "tie" as above.
const LATER: Array = [
	{"topic": &"grief", "kin": &"one", "lines": ["{name} is dead.", "I heard. I'm sorry.", "Say the name again."]},
	{"topic": &"grief", "kin": &"one", "lines": ["Did {name} suffer?", "It was quick.", "How do you know?"]},
	{"topic": &"grief", "kin": &"one", "by": [1, 0], "lines": ["You should sit down.", "If I sit, I'll stay there."]},
	{"topic": &"grief", "kin": &"one", "tie": &"family", "by": [1, 0], "lines": ["Have you eaten?", "{name} did the cooking."]},
	{"topic": &"grief", "kin": &"one", "lines": ["We quarrelled. Over nothing.", "{name} knew that.", "I never said it."]},
	{"topic": &"grief", "kin": &"one", "by": [1, 0], "lines": ["You're not alone in this.", "It's quiet, though."]},
	{"topic": &"grief", "kin": &"one", "lines": ["Who will tell the others?", "I will.", "Tell them gently."]},
	{"topic": &"grief", "kin": &"one", "by": [1, 0], "lines": ["Can I do anything?", "Remember {name}. That's all."]},
	{"topic": &"grief", "kin": &"one", "state": &"calm", "lines": ["People don't just die.", "Sometimes they do.", "Not {name}."]},
	{"topic": &"grief", "kin": &"one", "state": &"uneasy", "lines": ["That was no accident.", "Then what was it?", "Ask me tomorrow."]},
	{"topic": &"grief", "kin": &"one", "state": &"known", "lines": ["The god took {name}.", "Not so loud.", "Why? It heard me scream."]},
	{"topic": &"grief", "kin": &"both", "lines": ["Did you see it?", "I saw.", "Then don't tell me."]},
	{"topic": &"grief", "kin": &"both", "lines": ["Hold my hand.", "I have you.", "Don't let go."]},
	{"topic": &"grief", "kin": &"both", "lines": ["What do we do now?", "Tomorrow, we'll see.", "And tonight?"]},
	{"topic": &"grief", "kin": &"both", "lines": ["We should go home.", "There's a chair too many there."]},
	{"topic": &"grief", "kin": &"both", "lines": ["You have {name}'s eyes.", "Don't.", "I'm glad you do."]},
	{"topic": &"grief", "kin": &"both", "lines": ["I keep looking round for {name}.", "So do I."]},
	{"topic": &"grief", "solo": true, "lines": ["I'll leave the door open."]},
	{"topic": &"grief", "solo": true, "lines": ["{name} would have laughed."]},
	{"topic": &"grief", "solo": true, "lines": ["I should have stood closer."]},
	{"topic": &"grief", "solo": true, "lines": ["I never said thank you."]},
	{"topic": &"grief", "solo": true, "lines": ["Every coat looks like {name}'s."]},
	{"topic": &"grief", "solo": true, "lines": ["Nobody told me it was the last time."]},
	{"topic": &"grief", "solo": true, "lines": ["{name}. {name}."]},
	{"topic": &"grief", "solo": true, "tie": &"family", "lines": ["One plate too many now."]},
	{"topic": &"grief", "solo": true, "tie": &"family", "lines": ["What do I do with the boots?"]},
	{"topic": &"grief", "solo": true, "state": &"known", "lines": ["I hope it heard me scream."]},
]


## `line` with the dead one's name in it.
static func named(line: String, name: String) -> String:
	return line.replace("{NAME}", name.to_upper()).replace("{name}", name)
