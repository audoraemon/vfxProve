class_name CrusadeBook
extends RefCounted
## The crusade's identity (Crusade War): the night id the draw and the bank route on, the War Field pocket's id and the Faith a
## held town pays. Static; the director and the night wiring read these.

const ID := "crusade"
const FIELD := &"crusade_field"
## The crusade night's clock before the Faith clock (spec §6.1).
const DAWN := 300.0
## Faith per tier of the town a crusade is broken at.
const CRUSADE_FAITH := 20


static func is_crusade(id: String) -> bool:
	return id == ID


## The muster `town` fields now: its believers and its veterans on `slot`.
static func muster_for(slot: GodSlot, town: String) -> CrusadeMuster:
	return CrusadeMuster.make(town, Conquest.count_of(slot, town), int(slot.veterans.get(town, 0)))
