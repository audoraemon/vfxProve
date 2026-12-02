class_name OmensText
extends RefCounted
## The Three Omens' text (Tier 2 plan 1): the steps and hint lines for its phases -- "" (no crowd believes), "one" and "two" believe
## (OmensDirector.hint_phase()). Verbs only (MissionVerbs), never a power name; every line names verbs of three playstyles or more. Keys are new
## ones, so the single-star tables never move. Read through MissionText only.

const STEPS := {
	"three_omens": [
		{"t": "Lure or kill a priest (red)", "c": "n"},
		{"t": "Show the next crowd a new sign", "ph": ["one"], "c": "n"},
		{"t": "Show the last crowd a new sign", "ph": ["two"], "c": "n"},
	],
}
const LINES := {
	"three_omens": "Kill, lure or hold each crowd's priest (red), then scare, burn, rot or strike before the crowd (gold). Each needs a new sign.",
	"three_omens.one": "One believes. Kill, lure or hold the next priest (red), then scare, burn or strike before his crowd: a sign not shown yet.",
	"three_omens.two": "Two believe. Kill, lure or hold the last priest (red), then scare, burn, rot or strike before his crowd: a new sign again.",
}
