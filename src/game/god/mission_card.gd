class_name MissionCard
extends RefCounted
## One card of the night (Mission Cards §2): a mission of the god's tier ladder, the tier it is played at, and whether the floor lifted it.

var id := ""
## The mission's own tier: the ladder step the card sits on (1..the god's tier).
var own_tier := 1
## The tier the night is played at: the own tier, or higher when the Faith Altar floor raised it and the town has the layout.
var tier := 1
## True when `tier` is above `own_tier` (the "raised from I" tag).
var raised := false
## True for the Lantern Hunt's single card.
var hunt := false
## True for a besieged town's crusade card (the World Map shows the swords, not a "raised" badge).
var crusade := false


static func make(p_id: String, p_own: int, p_tier: int, p_hunt := false, p_crusade := false) -> MissionCard:
	var c := MissionCard.new()
	c.id = p_id
	c.own_tier = p_own
	c.tier = p_tier
	c.raised = p_tier > p_own
	c.hunt = p_hunt
	c.crusade = p_crusade
	return c
