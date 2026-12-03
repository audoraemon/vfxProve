class_name MaskText
extends RefCounted
## The Mask's text (Tier 2 plan 2; pre-flight S10: the five Tier 2 text files are registered once, in plan 1, so plan 2's branches each fill
## only their own). Empty until that mission's branch fills it. Read through MissionText only.

const STEPS := {
	"mask": [
		{"t": "Kill, lure or scare before dawn", "c": "n"},
	],
}
const LINES := {
	"mask": "Kill, lure or scare before dawn.",
}
