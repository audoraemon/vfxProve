class_name TributeText
extends RefCounted
## The King's Tribute's board-night text (Tier 1 rework, groundwork G2; design §6). Keys are new ones ("tax_collector.round" ...), so the single-star lines in
## MissionHints.LINES never move. Read through MissionText only. Verbs only, never a power's name; every line names verbs of at least three playstyles.
## The board's four steps (round, knocking, carrying, treasury) are under "tax_collector.board": MissionSteps.board_steps() reads them on a board night only, so
## the single-star mission keeps its six steps.

const STEPS := {
	"tax_collector.board": [
		{"t": "Stop the tribute (gold)", "ph": ["round"], "c": "n"},
		{"t": "Confuse or kill him (gold)", "ph": ["knocking"], "c": "s"},
		{"t": "Kill, scare or banish him (gold)", "ph": ["carrying"], "c": "n"},
		{"t": "Stop him before the Treasury", "ph": ["treasury"], "c": "n"},
	],
}
const LINES := {
	"tax_collector.round": "Collectors (gold) knock at debtors (orange). Burn, rot or seal a house, or kill or banish one: the rest take his doors.",
	"tax_collector.knocking": "He knocks (gold) for {n} s. Confuse him and the door shuts; kill him here; or seal the door before he knocks.",
	"tax_collector.carrying": "His satchel (gold) holds the tribute. Scare him and he drops it; kill him, or banish or lead him out of the walls.",
	"tax_collector.treasury": "He takes the tribute to the Treasury (red). Kill, scare or banish him before he gets in.",
}
