class_name TrialText
extends RefCounted
## The Trial's text (Tier 2 plan 2): the steps and hint lines for its phases -- "" (nothing durably broken) and "one" (one part durably broken;
## TrialDirector.hint_phase()). Verbs only (MissionVerbs), never a power name; every line names verbs of three playstyles or more, and Hesta
## (blue) reads plainly as never to be killed. Read through MissionText only.

const STEPS := {
	"trial": [
		{"t": "Break two parts, each a new way", "c": "n"},
		{"t": "Break one more part another way", "ph": ["one"], "c": "n"},
	],
}
const LINES := {
	"trial": "Kill, lure or seal a red one, strike the platform, scare the crowd. Free Hesta, never kill her. Two parts, a new way each.",
	"trial.one": "One part is broken. Break another a new way: kill, lure or strike. Free Hesta, never kill her.",
}
