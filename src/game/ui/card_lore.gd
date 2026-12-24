class_name CardLore
extends RefCounted
## The words and living touches of a tarot mission card (Tarot Mission Cards §3.1, §5): one fate line per painted mission, and the points on
## the art where the card moves a little (a glint, a flicker, a drift). The text is drawn by the game, never baked into a painting.

const UNKNOWN := "unknown"

## The phrase under the painting (the user's style, 2026-12-24): two short beats, one to a row. The first is a scene, the second turns it
## and hints at what the mission asks, without saying it. Each beat must fit one row of the 5-card plate (test_tarot_card._names_fit).
const FATE := {
	"warning": "A star falls...\nThe bell sleeps...",
	"tax_collector": "Rich eat...\nPoor feed...",
	"spoiled_harvest": "Golden grain...\nBlack by dawn...",
	"lost_lamb": "A lamb hides...\nWolves pray...",
	"first_prayers": "The poor kneel...\nLet none see...",
	"three_omens": "Priests talk...\nSkies answer...",
	"feud": "Ink dries...\nBlood boils...",
	"mask": "Twelve walk...\nTwo watch...",
	"usurper": "Two fall...\nOne rises...",
	"trial": "Four knots...\nCut two...",
	"hide_faithful": "They knock...\nWe are gone...",
	"silence_witness": "Four saw...\nNone speak...",
	"crusade": "The sun comes...\nMake it set...",
	"miras_house": "Mira is gone...\nHer ink is not...",
	"broken_lanterns": "Six lights see...\nBlind them...",
	"bell_ringers": "Three bells...\nNo hands...",
	"market_panic": "They dance...\nSoon they run...",
	"informer": "One knows all...\nFour know him...",
	"unknown": "The fog knows...\nIt never tells...",
}

## id -> up to 4 touches: {"kind": "glint" | "flicker" | "drift", "at": Vector2 (0..1 of the PAINTING, 768x1152; TarotCard maps it through the art's cover crop), "size": fraction of the art window width, "period": seconds}.
## Points are read off the fitted paintings, on the gold leaf, the metal and the real flames.
const LIFE := {
	"warning": [
		{"kind": "glint", "at": Vector2(0.84, 0.6), "size": 0.09, "period": 3.2},
		{"kind": "glint", "at": Vector2(0.135, 0.45), "size": 0.06, "period": 5.1},
		{"kind": "glint", "at": Vector2(0.63, 0.67), "size": 0.05, "period": 6.3},
	],
	"tax_collector": [
		{"kind": "flicker", "at": Vector2(0.1, 0.152), "size": 0.12, "period": 1.7},
		{"kind": "glint", "at": Vector2(0.735, 0.29), "size": 0.07, "period": 4.0},
		{"kind": "glint", "at": Vector2(0.435, 0.4), "size": 0.05, "period": 5.2},
		{"kind": "glint", "at": Vector2(0.435, 0.51), "size": 0.05, "period": 3.4},
	],
	"spoiled_harvest": [
		{"kind": "glint", "at": Vector2(0.125, 0.41), "size": 0.08, "period": 4.6},
		{"kind": "glint", "at": Vector2(0.44, 0.46), "size": 0.05, "period": 3.3},
		{"kind": "drift", "at": Vector2(0.45, 0.64), "size": 0.2, "period": 11.0},
	],
	"lost_lamb": [
		{"kind": "glint", "at": Vector2(0.75, 0.364), "size": 0.08, "period": 4.8},
		{"kind": "glint", "at": Vector2(0.21, 0.255), "size": 0.06, "period": 6.2},
	],
	"first_prayers": [
		{"kind": "flicker", "at": Vector2(0.48, 0.527), "size": 0.16, "period": 1.3, "by_day": true},
		{"kind": "glint", "at": Vector2(0.85, 0.38), "size": 0.07, "period": 5.0},
	],
	"three_omens": [
		{"kind": "glint", "at": Vector2(0.232, 0.345), "size": 0.08, "period": 4.7},
		{"kind": "glint", "at": Vector2(0.8, 0.4), "size": 0.05, "period": 6.1},
		{"kind": "drift", "at": Vector2(0.5, 0.5), "size": 0.3, "period": 12.0},
	],
	"feud": [
		{"kind": "glint", "at": Vector2(0.486, 0.512), "size": 0.06, "period": 4.2},
		{"kind": "glint", "at": Vector2(0.8, 0.345), "size": 0.07, "period": 5.6},
		{"kind": "glint", "at": Vector2(0.718, 0.69), "size": 0.04, "period": 6.4},
	],
	"mask": [
		{"kind": "glint", "at": Vector2(0.739, 0.417), "size": 0.08, "period": 4.9},
		{"kind": "drift", "at": Vector2(0.83, 0.33), "size": 0.14, "period": 13.0},
	],
	"usurper": [
		{"kind": "glint", "at": Vector2(0.418, 0.455), "size": 0.07, "period": 4.1},
		{"kind": "glint", "at": Vector2(0.236, 0.29), "size": 0.06, "period": 5.7},
		{"kind": "glint", "at": Vector2(0.736, 0.65), "size": 0.04, "period": 6.3},
	],
	"trial": [
		{"kind": "glint", "at": Vector2(0.748, 0.64), "size": 0.07, "period": 4.2},
		{"kind": "glint", "at": Vector2(0.823, 0.5), "size": 0.05, "period": 5.4},
		{"kind": "glint", "at": Vector2(0.63, 0.435), "size": 0.04, "period": 6.1},
	],
	"hide_faithful": [
		{"kind": "glint", "at": Vector2(0.67, 0.318), "size": 0.07, "period": 5.1},
		{"kind": "glint", "at": Vector2(0.73, 0.417), "size": 0.05, "period": 6.4},
		{"kind": "drift", "at": Vector2(0.3, 0.55), "size": 0.14, "period": 9.0},
	],
	"silence_witness": [
		{"kind": "flicker", "at": Vector2(0.66, 0.488), "size": 0.13, "period": 1.4, "by_day": true},
		{"kind": "glint", "at": Vector2(0.18, 0.29), "size": 0.07, "period": 5.2},
		{"kind": "drift", "at": Vector2(0.32, 0.44), "size": 0.22, "period": 9.0},
	],
	"crusade": [
		{"kind": "glint", "at": Vector2(0.378, 0.695), "size": 0.07, "period": 4.4},
		{"kind": "glint", "at": Vector2(0.503, 0.337), "size": 0.07, "period": 5.3},
		{"kind": "drift", "at": Vector2(0.35, 0.47), "size": 0.3, "period": 12.0},
	],
	"miras_house": [
		{"kind": "glint", "at": Vector2(0.63, 0.555), "size": 0.06, "period": 3.6},
		{"kind": "glint", "at": Vector2(0.573, 0.321), "size": 0.08, "period": 5.0},
	],
	"broken_lanterns": [
		{"kind": "glint", "at": Vector2(0.327, 0.644), "size": 0.06, "period": 3.4},
		{"kind": "glint", "at": Vector2(0.145, 0.3), "size": 0.07, "period": 5.2},
		{"kind": "flicker", "at": Vector2(0.784, 0.617), "size": 0.07, "period": 1.5, "by_day": true},
		{"kind": "flicker", "at": Vector2(0.84, 0.582), "size": 0.05, "period": 1.9, "by_day": true},
	],
	"bell_ringers": [
		{"kind": "glint", "at": Vector2(0.77, 0.29), "size": 0.08, "period": 4.4},
		{"kind": "glint", "at": Vector2(0.12, 0.575), "size": 0.06, "period": 5.8},
	],
	"market_panic": [
		{"kind": "glint", "at": Vector2(0.7, 0.42), "size": 0.08, "period": 4.3},
		{"kind": "glint", "at": Vector2(0.12, 0.42), "size": 0.06, "period": 5.6},
		{"kind": "drift", "at": Vector2(0.45, 0.42), "size": 0.3, "period": 10.0},
	],
	"informer": [
		{"kind": "glint", "at": Vector2(0.402, 0.594), "size": 0.07, "period": 3.5},
		{"kind": "glint", "at": Vector2(0.732, 0.41), "size": 0.08, "period": 5.3},
	],
	"unknown": [
		{"kind": "glint", "at": Vector2(0.8, 0.285), "size": 0.08, "period": 5.0},
		{"kind": "drift", "at": Vector2(0.45, 0.66), "size": 0.35, "period": 14.0},
	],
}


## The card's fate line; the guided night wears The Warning's, an unknown id the unknown card's.
static func fate(id: String) -> String:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING
	return String(FATE.get(id, FATE[UNKNOWN]))


## The card's living touches (same fallbacks as `fate`). Never null.
## The living touches of `id`'s painting by tonight's `look`. By day the lanterns are out: only the fires marked "by_day" (painted burning in the day scene) still flicker.
static func life(id: String, look := "") -> Array:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING
	var touches: Array = LIFE.get(id, LIFE[UNKNOWN])
	if look == "day" and MissionCardArt.has_twin(id, look):
		return touches.filter(func(it: Dictionary) -> bool: return it.kind != "flicker" or it.get("by_day", false))
	return touches
