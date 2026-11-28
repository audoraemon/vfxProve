class_name HarvestBoard
extends RefCounted
## The Broken Harvest on the Tier 1 board (Tier 1 rework, groundwork G3): the board night's own setup, called from TierBook.board() for `spoiled_harvest`.
## A no-op until that mission's branch fills it. Edit this file only (never TierBook): set the goal and lose texts, the director's flags,
## the objectives, and call TierBook.with_unseen(m) for the shared Unseen reward (G7).


static func apply(_m: MissionDef) -> void:
	pass
