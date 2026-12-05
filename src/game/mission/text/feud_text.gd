class_name FeudText
extends RefCounted
## The Feud's text (Tier 2 plan 2; pre-flight S10: the five Tier 2 text files are registered once, in plan 1, so plan 2's branches each fill
## only their own). Empty until that mission's branch fills it. Read through MissionText only.

const STEPS := {
	"feud": [
		{"t": "Kill or scare one of a patrol", "c": "n"},
		{"t": "Hold the captains from the Hall", "ph": ["one"], "c": "n"},
	],
}
const LINES := {
	"feud": "Kill, scare or lead one of a patrol: the other side is blamed. Then burn or strike: a new sign. Hold the captains (gold).",
	"feud.one": "One street brawls. Kill, scare or lead the next patrol, then burn or strike there. Hold the captains (gold).",
}
