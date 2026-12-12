class_name PrayersBoard
extends RefCounted
## First Prayers on the Tier 1 board (Tier 1 rework, groundwork G3): the board night's own setup, called from TierBook.board() for `first_prayers`.
## The night is PrayersBoardDirector's (the poor are answered, not waited for): this sets it, the real-seconds clock (stretch 1), the goal and lose texts, and the
## shared Unseen reward (G7). The objectives are the single-star night's own: the Lantern's Gaze, and the Believers (three, won the moment the third comes up; lost
## when fewer than three of the poor remain or at dawn). Edit this file only (never TierBook).


static func apply(m: MissionDef, p: Dictionary) -> void:
	m.director = PrayersBoardDirector
	m.stretch = 1.0
	m.brief = PackedStringArray(["The poor wait to be answered.", "Let three pray unseen at the old well."])
	m.goal = "Answer three of the poor so they pray unseen at the old well"
	m.goal_label = "Three believe"
	m.lose = "The Lantern looks, fewer than three of the poor remain, or dawn comes"
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [GazeObjective.new(), BelieversObjective.new()]
		return out
	TierBook.with_unseen(m)
	ScaleBook.install_knobs(m, p)
