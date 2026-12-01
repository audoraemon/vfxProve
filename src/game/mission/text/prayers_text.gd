class_name PrayersText
extends RefCounted
## First Prayers's board-night text (Tier 1 rework, groundwork G2; design first-prayers.md §6). Keys are new ones ("first_prayers.needs", ...), so the single-star
## lines in MissionHints.LINES and steps in MissionSteps.STEPS never move. Read through MissionText only. Verbs only, never a power's name; every line names verbs of
## at least three playstyles. The board's six steps are under "first_prayers.board" (MissionSteps.board_steps() reads them on a board night only). The board's
## phases are PrayersBoardDirector.hint_phases(): "guarded" and not "watched", since "first_prayers.watched" is the single-star night's own line.

const STEPS := {
	"first_prayers.board": [
		{"t": "Answer the poor (gold)", "ph": ["needs"], "c": "n"},
		{"t": "Draw the guards' eyes (red)", "ph": ["guarded"], "c": "n"},
		{"t": "Lead or banish them (gold)", "ph": ["waiting"], "c": "n"},
		{"t": "Keep the guards away (red)", "ph": ["praying"], "c": "s"},
		{"t": "Turn the guards away (red)", "ph": ["below"]},
		{"t": "Kill the Faithful running", "ph": ["report"]},
	],
}
const LINES := {
	"first_prayers.needs": "The poor (gold) need something. Strike, burn or rot a building near one, or kill, lead or banish the Faithful (red) keeping him.",
	"first_prayers.guarded": "The guards (red) watch the well. Burn or rot something near, lure or confuse them, or kill them: the poor slip past unseen.",
	"first_prayers.waiting": "The poor (gold) wait by the well. Lead or banish one in, or burn, lure or confuse to turn the guards (red) away.",
	"first_prayers.praying": "They pray below (gold) for {n} s. Kill, lure, scare or confuse any guard (red) who comes back.",
	"first_prayers.below": "They have prayed and wait below. Burn, lure, scare or confuse the guards (red) so they can come up unseen.",
	"first_prayers.report": "A Faithful (red) saw and runs to the Temple. Kill, seal, lead or banish him before he gets in, or the Gaze rises.",
}
