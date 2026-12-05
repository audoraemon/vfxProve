class_name UsurperText
extends RefCounted
## The Usurper's text (Tier 2 plan 2, Task 4C): the steps and hint lines for its phases -- "" (no rival out), "one" (one rival out) and "accused"
## (Oren is marched to the cells), as UsurperDirector.hint_phase() says. Verbs only (MissionVerbs), never a power name; every line names verbs of
## three playstyles or more. Read through MissionText only.

const STEPS := {
	"usurper": [
		{"t": "Scare, hold or rot a rival (red)", "c": "n"},
		{"t": "Take the other out, new sign", "ph": ["one"], "c": "n"},
		{"t": "Free Oren (gold) from wardens", "ph": ["accused"], "c": "n"},
	],
}
const LINES := {
	"usurper": "Scare, hold or rot a rival (red) before his men, or kill one while a crowd sees the lieutenant (gold). Never one sign twice.",
	"usurper.one": "One rival is out. Scare, hold, rot or kill the other with a different sign, and keep the lieutenant (gold) seen elsewhere if he dies.",
	"usurper.accused": "They suspect the lieutenant (gold). Kill, scare, hold or lure his wardens: a sign not used on a rival frees him.",
}
