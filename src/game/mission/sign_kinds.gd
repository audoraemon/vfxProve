class_name SignKinds
extends RefCounted
## What a mortal sees a power do (Tier 2 groundwork, spec section 4.2). Each power has exactly one sign kind; two powers of the same
## kind count as one. Read-only data: it never feeds Suspicion and changes no simulation state.

const KIND_OF := {
	"smite": &"sky", "tornado": &"sky", "windfall": &"sky",
	"scatter": &"earth",
	"ember": &"fire", "hellspark": &"fire",
	"deathmark": &"death", "doom": &"death", "breath": &"death",
	"raise": &"underworld", "gravecall": &"underworld", "houndgate": &"underworld",
	"pestilence": &"plague", "blight": &"plague",
	"slumber": &"trance", "discord": &"trance", "whisper": &"trance",
	"madness": &"madness",
	"wisp": &"wonder",
	"skylift": &"vanishing",
	"noleave": &"wall",
	"bound": &"one_fate",
	"redefine": &"judgement",
}

## The kinds that nature could also make (a storm, a quake, a wildfire). The Omens ledger and the Usurper read this.
const NATURAL := [&"sky", &"earth", &"fire"]


## The kind of a PowerBook key; &"" for cloak (nothing to see) and for an unknown key.
static func of(key: String) -> StringName:
	return KIND_OF.get(key, &"")


static func natural(kind: StringName) -> bool:
	return NATURAL.has(kind)


## The distinct non-empty kinds of GodTree.keys_for(type, max_tier), in spot order.
static func kinds_for(type: String, max_tier: int) -> PackedStringArray:
	var out := PackedStringArray()
	for key in GodTree.keys_for(type, max_tier):
		var kind := String(of(key))
		if kind != "" and not out.has(kind):
			out.append(kind)
	return out
