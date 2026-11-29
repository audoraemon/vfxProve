class_name LambText
extends RefCounted
## The Lost Lamb's board-night text (Tier 1 rework, groundwork G2). Keys are new ones ("lost_lamb.hidden", ...), so the single-star lines in
## MissionHints.LINES and MissionSteps.STEPS never move. Read through MissionText only. L1's minimal lines; task L2 does the clarity work.

const STEPS := {}
const LINES := {
	"lost_lamb.hidden": "He (blue) leaves by a gate no soldier (red) watches. Kill, banish or confuse a warden; seal or kill the searcher. Found in {n} s.",
	"lost_lamb.fleeing": "He runs for the gate. Kill, hold, banish or lure the soldiers (red) on his road.",
	"lost_lamb.pursued": "The investigator (red) catches him in {n} s. Kill, seal or banish him, or lead him away.",
	"lost_lamb.guided": "He waits where you left him. Lead or banish him to a clear gate (green), or kill or hold the soldiers (red) near.",
	"lost_lamb.seized": "He is caught. Kill, hold or banish the soldier taking him (red), or lead him off, before the Temple.",
}
