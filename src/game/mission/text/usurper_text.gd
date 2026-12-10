class_name UsurperText
extends RefCounted
## The Usurper's text (Tier 2 plan 2, Task 4C; Tier 2 review, spec 3.5): the steps and hint lines for its phases -- "" (no rival out),
## "sworn" (no rival out and a sworn man stands), "one" (one rival out), "accused" (Oren is marched to the cells), "council" (both out, too few
## supporters) and "vote" (both out, three supporters: Oren walks to the council), as UsurperDirector.hint_phase() says. Verbs only (MissionVerbs), never a power name; every line names verbs of
## three playstyles or more. Read through MissionText only.

const STEPS := {
	"usurper": [
		{"t": "Scare, hold or rot a rival (red)", "c": "n"},
		{"t": "Take his sworn men (red) first", "ph": ["sworn"], "c": "n"},
		{"t": "Take the other out, new sign", "ph": ["one"], "c": "n"},
		{"t": "Free Oren (gold) from wardens", "ph": ["accused"], "c": "n"},
		{"t": "Win three councillors (grey)", "ph": ["council"], "c": "n"},
		{"t": "Bring Oren to the council", "ph": ["vote"], "c": "n"},
	],
}
const LINES := {
	"usurper": "Scare, hold or rot a rival (red) before his men, or kill one while a crowd sees the lieutenant (gold). Never one sign twice.",
	"usurper.one": "One rival is out. Scare, hold, rot or kill the other with a different sign, and keep the lieutenant (gold) seen elsewhere if he dies.",
	"usurper.accused": "They suspect the lieutenant (gold). Kill, scare, hold or lure his wardens: a sign not used on a rival frees him.",
	"usurper.sworn": "Two sworn men (red) guard each rival and take his place if they see him fall. Kill, scare, hold or lure them off first.",
	"usurper.council": "Both rivals are out. Win three councillors (grey): kill or burn before an undecided one, scare a guest, free one seized.",
	"usurper.vote": "The council meets. Keep the lieutenant (gold) and his three free and alive: kill, scare or hold whoever comes for them.",
}
