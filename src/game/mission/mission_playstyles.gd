class_name MissionPlaystyles
extends RefCounted
## The verb-to-playstyle table (Tier 1 rework, P15): which of the GDD's playstyles a hint's verb stands for. Stealth is an exposure profile,
## not a verb, so it has no row. A test reads every board hint line through it: each must name verbs from at least MIN_STYLES playstyles.

const MIN_STYLES := 3

const STYLE_OF := {
	"kill": "Elimination",
	"strike": "Destruction",
	"burn": "Destruction",
	"rot": "Sabotage",
	"seal": "Containment",
	"banish": "Containment",
	"hold": "Containment",
	"lead": "Manipulation",
	"confuse": "Manipulation",
	"lure": "Manipulation",
	"calm": "Manipulation",
	"scare": "Chaos",
}


## The playstyle of a verb, or "" for an unknown one.
static func of(verb: String) -> String:
	return String(STYLE_OF.get(verb, ""))


## The distinct playstyles the verbs named in `text` stand for (MissionVerbs.named_in), in first-named order.
static func in_text(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for v in MissionVerbs.named_in(text):
		var s := of(v)
		if s != "" and not out.has(s):
			out.append(s)
	return out
