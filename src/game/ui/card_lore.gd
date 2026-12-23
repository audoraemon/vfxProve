class_name CardLore
extends RefCounted
## The words and living touches of a tarot mission card (Tarot Mission Cards §3.1, §5): one fate line per painted mission, and the points on
## the art where the card moves a little (a glint, a flicker, a drift). The text is drawn by the game, never baked into a painting.

const UNKNOWN := "unknown"

## Every line must fit two lines on the 5-card fate plate (test_tarot_card._names_fit guards it).
const FATE := {
	"warning": "A star falls. Who will wake the bell?",
	"tax_collector": "The crown counts its coin tonight.",
	"spoiled_harvest": "Bread for the crown, or rot?",
	"lost_lamb": "A lamb strays from the Temple.",
	"first_prayers": "The poor pray, unwatched.",
	"three_omens": "Three crowds wait for a sign.",
	"feud": "One spark, and the truce burns.",
	"mask": "Two Eyes in twelve faces.",
	"usurper": "A captain falls. Who rises?",
	"trial": "Will you let the town judge?",
	"hide_faithful": "The Inquisition tries every door.",
	"silence_witness": "Four mouths carry your name.",
	"crusade": "Halcyon's host is at the gate.",
	"miras_house": "Her journal waits for the grieving.",
	"broken_lanterns": "Six flames watch. Break them.",
	"bell_ringers": "Three bells, three ringers.",
	"market_panic": "The fair is full. Let it run.",
	"informer": "One man holds the names. Find him.",
	"unknown": "No one has seen this night yet.",
}

## id -> up to 4 touches: {"kind": "glint" | "flicker" | "drift", "at": Vector2 (0..1 of the PAINTING, 512x768; TarotCard maps it through the art's cover crop), "size": fraction of the art window width, "period": seconds}.
## Points are read off the fitted paintings, on the real light sources; the unknown card's are placed by eye.
const LIFE := {
	"warning": [
		{"kind": "flicker", "at": Vector2(0.62, 0.362), "size": 0.07, "period": 1.7},
		{"kind": "flicker", "at": Vector2(0.16, 0.559), "size": 0.06, "period": 2.1},
		{"kind": "flicker", "at": Vector2(0.80, 0.529), "size": 0.06, "period": 1.9},
		{"kind": "drift", "at": Vector2(0.46, 0.470), "size": 0.3, "period": 13.0},
	],
	"tax_collector": [
		{"kind": "flicker", "at": Vector2(0.30, 0.315), "size": 0.08, "period": 1.8},
		{"kind": "flicker", "at": Vector2(0.16, 0.416), "size": 0.07, "period": 2.3},
		{"kind": "glint", "at": Vector2(0.41, 0.470), "size": 0.05, "period": 4.5},
	],
	"spoiled_harvest": [
		{"kind": "flicker", "at": Vector2(0.35, 0.422), "size": 0.07, "period": 1.9},
		{"kind": "flicker", "at": Vector2(0.55, 0.380), "size": 0.06, "period": 2.2},
		{"kind": "drift", "at": Vector2(0.18, 0.618), "size": 0.25, "period": 11.0},
		{"kind": "glint", "at": Vector2(0.36, 0.737), "size": 0.05, "period": 4.0},
	],
	"lost_lamb": [
		{"kind": "flicker", "at": Vector2(0.16, 0.422), "size": 0.09, "period": 0.9},
		{"kind": "flicker", "at": Vector2(0.57, 0.428), "size": 0.09, "period": 1.1},
		{"kind": "flicker", "at": Vector2(0.28, 0.362), "size": 0.06, "period": 2.0},
	],
	"first_prayers": [
		{"kind": "flicker", "at": Vector2(0.56, 0.559), "size": 0.16, "period": 1.3},
		{"kind": "flicker", "at": Vector2(0.86, 0.368), "size": 0.07, "period": 2.0},
		{"kind": "flicker", "at": Vector2(0.70, 0.291), "size": 0.06, "period": 2.6},
	],
	"three_omens": [
		{"kind": "drift", "at": Vector2(0.36, 0.345), "size": 0.28, "period": 12.0},
		{"kind": "glint", "at": Vector2(0.79, 0.416), "size": 0.05, "period": 5.0},
		{"kind": "glint", "at": Vector2(0.50, 0.642), "size": 0.06, "period": 4.2},
		{"kind": "glint", "at": Vector2(0.67, 0.261), "size": 0.05, "period": 6.0},
	],
	"feud": [
		{"kind": "glint", "at": Vector2(0.70, 0.273), "size": 0.05, "period": 5.5},
		{"kind": "glint", "at": Vector2(0.67, 0.612), "size": 0.06, "period": 4.4},
		{"kind": "glint", "at": Vector2(0.87, 0.255), "size": 0.05, "period": 6.3},
	],
	"mask": [
		{"kind": "flicker", "at": Vector2(0.58, 0.321), "size": 0.08, "period": 1.6},
		{"kind": "flicker", "at": Vector2(0.74, 0.321), "size": 0.08, "period": 1.9},
		{"kind": "flicker", "at": Vector2(0.13, 0.291), "size": 0.06, "period": 2.4},
	],
	"usurper": [
		{"kind": "glint", "at": Vector2(0.35, 0.571), "size": 0.06, "period": 4.6},
		{"kind": "glint", "at": Vector2(0.20, 0.339), "size": 0.05, "period": 5.8},
		{"kind": "glint", "at": Vector2(0.85, 0.499), "size": 0.05, "period": 5.2},
		{"kind": "drift", "at": Vector2(0.12, 0.333), "size": 0.35, "period": 15.0},
	],
	"trial": [
		{"kind": "flicker", "at": Vector2(0.18, 0.386), "size": 0.07, "period": 2.0},
		{"kind": "flicker", "at": Vector2(0.89, 0.398), "size": 0.06, "period": 2.4},
		{"kind": "drift", "at": Vector2(0.41, 0.273), "size": 0.26, "period": 12.0},
		{"kind": "glint", "at": Vector2(0.41, 0.416), "size": 0.06, "period": 4.8},
	],
	"hide_faithful": [
		{"kind": "flicker", "at": Vector2(0.50, 0.321), "size": 0.07, "period": 1.8},
		{"kind": "flicker", "at": Vector2(0.47, 0.422), "size": 0.07, "period": 2.2},
		{"kind": "flicker", "at": Vector2(0.73, 0.464), "size": 0.07, "period": 2.0},
		{"kind": "flicker", "at": Vector2(0.93, 0.380), "size": 0.06, "period": 2.7},
	],
	"silence_witness": [
		{"kind": "flicker", "at": Vector2(0.25, 0.470), "size": 0.07, "period": 1.9},
		{"kind": "flicker", "at": Vector2(0.62, 0.583), "size": 0.08, "period": 2.1},
		{"kind": "flicker", "at": Vector2(0.91, 0.505), "size": 0.06, "period": 2.5},
		{"kind": "drift", "at": Vector2(0.48, 0.428), "size": 0.26, "period": 11.0},
	],
	"crusade": [
		{"kind": "flicker", "at": Vector2(0.53, 0.416), "size": 0.1, "period": 0.9},
		{"kind": "flicker", "at": Vector2(0.91, 0.422), "size": 0.09, "period": 1.0},
		{"kind": "flicker", "at": Vector2(0.35, 0.636), "size": 0.06, "period": 1.7},
		{"kind": "flicker", "at": Vector2(0.22, 0.535), "size": 0.08, "period": 1.2},
	],
	"miras_house": [
		{"kind": "flicker", "at": Vector2(0.18, 0.547), "size": 0.1, "period": 1.2},
		{"kind": "flicker", "at": Vector2(0.68, 0.452), "size": 0.06, "period": 2.2},
		{"kind": "flicker", "at": Vector2(0.40, 0.339), "size": 0.05, "period": 2.0},
		{"kind": "flicker", "at": Vector2(0.23, 0.351), "size": 0.06, "period": 2.8},
	],
	"broken_lanterns": [
		{"kind": "flicker", "at": Vector2(0.50, 0.279), "size": 0.09, "period": 1.3},
		{"kind": "flicker", "at": Vector2(0.74, 0.303), "size": 0.09, "period": 1.5},
		{"kind": "flicker", "at": Vector2(0.19, 0.499), "size": 0.1, "period": 1.4},
		{"kind": "flicker", "at": Vector2(0.82, 0.499), "size": 0.1, "period": 1.6},
	],
	"bell_ringers": [
		{"kind": "glint", "at": Vector2(0.73, 0.529), "size": 0.07, "period": 4.0},
		{"kind": "glint", "at": Vector2(0.22, 0.368), "size": 0.06, "period": 5.3},
		{"kind": "flicker", "at": Vector2(0.92, 0.541), "size": 0.06, "period": 2.0},
		{"kind": "flicker", "at": Vector2(0.35, 0.392), "size": 0.06, "period": 2.4},
	],
	"market_panic": [
		{"kind": "flicker", "at": Vector2(0.22, 0.279), "size": 0.08, "period": 1.8},
		{"kind": "flicker", "at": Vector2(0.79, 0.285), "size": 0.08, "period": 2.1},
		{"kind": "glint", "at": Vector2(0.50, 0.380), "size": 0.06, "period": 3.6},
		{"kind": "drift", "at": Vector2(0.45, 0.618), "size": 0.34, "period": 9.0},
	],
	"informer": [
		{"kind": "flicker", "at": Vector2(0.40, 0.749), "size": 0.12, "period": 1.2},
		{"kind": "flicker", "at": Vector2(0.63, 0.291), "size": 0.06, "period": 2.3},
		{"kind": "glint", "at": Vector2(0.74, 0.345), "size": 0.05, "period": 5.0},
		{"kind": "glint", "at": Vector2(0.40, 0.452), "size": 0.05, "period": 4.4},
	],
	"unknown": [
		{"kind": "drift", "at": Vector2(0.5, 0.412), "size": 0.45, "period": 14.0},
		{"kind": "glint", "at": Vector2(0.5, 0.568), "size": 0.12, "period": 5.0},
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
