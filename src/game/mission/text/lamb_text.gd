class_name LambText
extends RefCounted
## The Lost Lamb's board-night text (Tier 1 rework, groundwork G2; design §6, plan L-R2, L-R14). Keys are new ones ("lost_lamb.hidden", ...), so the single-star
## lines in MissionHints.LINES and MissionSteps.STEPS never move. Read through MissionText only. Verbs only, never a power's name; every hint names verbs of
## at least three playstyles. The board's five steps are under "lost_lamb.board": MissionSteps.board_steps() reads them on a board night only (the
## phases hidden, fleeing, pursued, guided, seized: never the single-star ones), so the single-star mission keeps its six steps.

const STEPS := {
	"lost_lamb.board": [
		{"t": "Clear a gate for him", "ph": ["hidden"], "c": "s"},
		{"t": "Clear a gate for him", "ph": ["hidden_safe"]},
		{"t": "Keep his road clear (red)", "ph": ["fleeing"]},
		{"t": "Stop the investigator (red)", "ph": ["pursued"], "c": "s"},
		{"t": "Lead or banish him out (blue)", "ph": ["guided"]},
		{"t": "Kill or hold his captor (red)", "ph": ["seized"]},
	],
}
const LINES := {
	"lost_lamb.hidden": "He (blue) leaves by a gate no warden (red) watches. Kill, banish or confuse one; seal or kill the investigator. Found in {n} s.",
	"lost_lamb.hidden_safe": "He (blue) leaves by a gate no warden (red) watches. Kill, banish or confuse a warden.",
	"lost_lamb.fleeing": "He runs for the gate. Kill, hold, banish or lure the soldiers (red) on his road.",
	"lost_lamb.pursued": "The investigator (red) catches him in {n} s. Kill, seal or banish him, or lead him away.",
	"lost_lamb.guided": "He waits where you left him. Lead or banish him to a clear gate, or kill or hold the soldiers (red) near.",
	"lost_lamb.seized": "He is caught: at the Temple in {n} s. Kill, hold or confuse the soldier taking him (red).",
}
