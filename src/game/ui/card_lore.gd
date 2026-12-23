class_name CardLore
extends RefCounted
## The words and living touches of a tarot mission card (Tarot Mission Cards §3.1, §5): one fate line per painted mission, and the points on
## the art where the card moves a little (a glint, a flicker, a drift). The text is drawn by the game, never baked into a painting.

const UNKNOWN := "unknown"

## Each line fits two lines at the 5-card width (at most 42 characters).
const FATE := {
	"warning": "A star falls. Who will wake the bell?",
	"tax_collector": "The crown counts its coin tonight.",
	"spoiled_harvest": "Bread for the crown, or rot for all?",
	"lost_lamb": "One lamb strays from the Temple's fold.",
	"first_prayers": "The poor kneel where no one watches.",
	"three_omens": "Three crowds wait for a sign.",
	"feud": "One spark, and the truce burns.",
	"mask": "Two Eyes hide among twelve faces.",
	"usurper": "A captain falls. Who takes his chair?",
	"trial": "The town will judge. Will you let it?",
	"hide_faithful": "The Inquisition knocks at every door.",
	"silence_witness": "Four mouths carry your name.",
	"crusade": "Halcyon's host is at the gate.",
	"miras_house": "Her journal waits for the grieving.",
	"broken_lanterns": "Six flames watch the night. Break them.",
	"bell_ringers": "Three bells, three ringers, one night.",
	"market_panic": "The fair is full. Let it run.",
	"informer": "One man holds the names. Find him.",
	"unknown": "No one has seen this night yet.",
}

## id -> up to 4 touches: {"kind": "glint" | "flicker" | "drift", "at": Vector2 (0..1 of the art window), "size": fraction of the art width, "period": seconds}.
## Only the unknown card has points until the paintings exist (Task 9).
const LIFE := {
	"unknown": [
		{"kind": "drift", "at": Vector2(0.5, 0.35), "size": 0.45, "period": 14.0},
		{"kind": "glint", "at": Vector2(0.5, 0.62), "size": 0.12, "period": 5.0},
	],
}


## The card's fate line; the guided night wears The Warning's, an unknown id the unknown card's.
static func fate(id: String) -> String:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING
	return String(FATE.get(id, FATE[UNKNOWN]))


## The card's living touches (same fallbacks as `fate`). Never null.
static func life(id: String) -> Array:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING
	return LIFE.get(id, LIFE[UNKNOWN])
