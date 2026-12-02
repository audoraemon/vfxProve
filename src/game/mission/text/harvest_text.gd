class_name HarvestText
extends RefCounted
## The Broken Harvest's board-night text (Tier 1 rework, design §6). Keys are new ones ("spoiled_harvest.stores" ...), so the single-star lines in
## MissionHints.LINES and MissionSteps.STEPS never move (ruling H-B7). Read through MissionText only. Verbs only, never a power's name; every line
## names verbs of at least three playstyles. The board's four steps are under "spoiled_harvest.board": MissionSteps.board_steps() reads them on a
## board night only, so the single-star mission keeps its own. The board's phases: stores, watched, alight (a fire under no watchman's eye; not
## "burning", which is the single-star key), carrying.

const STEPS := {
	"spoiled_harvest.board": [
		{"t": "Spoil the crown's grain (gold)", "c": "n"},
		{"t": "Rot, strike or lead them off", "ph": ["watched"]},
		{"t": "Keep it burning", "ph": ["alight"], "c": "s"},
		{"t": "Stop the cart (blue) now", "ph": ["carrying"], "c": "n"},
	],
}
const LINES := {
	"spoiled_harvest.stores": "Gold bars are the crown's grain. Strike or rot a granary, seal or banish its carter (blue), or kill its watch (red) and burn it.",
	"spoiled_harvest.watched": "Watchmen (red) beat out a fire, never the rot. Rot or strike the granary, or kill, lead or confuse them first.",
	"spoiled_harvest.alight": "It burns (orange) and no one beats it out. Keep it burning {n} s, or finish it: strike or rot it, or seal its carter (blue).",
	"spoiled_harvest.carrying": "A carter (blue) hauls a load to the Citadel. Scare, banish or seal him: his granary's grain is lost. Kill him: only his load.",
}
