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
	# Tier 2 (Mission Cards §6.5, review fix 1): no well, no posted guards -- the keeper raises a secret shrine and a patrol walks by it. Read through
	# MissionSteps.night_steps() on a Tier 2 night ("<id>.board_t2"); the phases are PrayersBoardDirector.PHASES_T2.
	"first_prayers.board_t2": [
		{"t": "Answer the poor (gold)", "ph": ["t2_needs"], "c": "n"},
		{"t": "Keep the keeper alive (blue)", "ph": ["t2_keeper"], "c": "n"},
		{"t": "Get them to the shrine (gold)", "ph": ["t2_waiting"], "c": "n"},
		{"t": "Keep the patrol away (red)", "ph": ["t2_praying"], "c": "n"},
		{"t": "Turn the patrol away (red)", "ph": ["t2_patrol"]},
		{"t": "Kill the Faithful running", "ph": ["t2_report"]},
	],
}
const LINES := {
	"first_prayers.needs": "The poor (gold) need something. Strike, burn or rot a building near one, or kill, lead or banish the Faithful (red) keeping him.",
	"first_prayers.guarded": "The guards (red) watch the well. Burn or rot something near, lure or confuse them, or kill them: the poor slip past unseen.",
	"first_prayers.waiting": "The poor (gold) wait by the well. Lead or banish one in, or burn, lure or confuse to turn the guards (red) away.",
	"first_prayers.praying": "They pray below (gold) for {n} s. Kill, lure, scare or confuse any guard (red) who comes back.",
	"first_prayers.below": "They have prayed and wait below. Burn, lure, scare or confuse the guards (red) so they can come up unseen.",
	"first_prayers.report": "A Faithful (red) saw and runs to the Temple. Kill, seal, lead or banish him before he gets in, or the Gaze rises.",
	# Tier 2 (review fix 1): the secret shrine's night.
	"first_prayers.t2_needs": "No shrine yet: the keeper (blue) goes to raise one. Strike near the poor (gold), or kill or lead a brother away.",
	"first_prayers.t2_keeper": "The poor (gold) wait for the shrine. Keep the keeper (blue) alive; kill, confuse or banish the patrol (red) meanwhile.",
	"first_prayers.t2_waiting": "The poor (gold) wait by the shrine while a patrol (red) is near. Kill, confuse or banish the patrol so they go in.",
	"first_prayers.t2_praying": "They pray at the shrine (gold), hidden below. Kill, confuse or banish any patrol (red) who comes near it.",
	"first_prayers.t2_patrol": "A patrol (red) nears the shrine in use: if he sees it he tears it down. Kill, confuse or banish him now.",
	"first_prayers.t2_report": "A Faithful (red) saw and runs to the Temple. Kill, seal or lead him off before he gets in, or the Gaze rises.",
}
