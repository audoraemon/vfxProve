class_name TutorialNight
extends RefCounted
## The guided first night's id and the states a god's `tutorial_night` takes (tutorial spec 5.5, 7; TUT-6), and its def (TUT-7): The Warning's
## board def as the god plays it, re-dressed for one watchman (TutorialNightDirector). The offer and the wiring come with Task 9.
##
## pending = the offer has not been answered; guided = Yes was taken and the night is not resolved; done = banked, forfeited or an old god;
## skipped = No was taken.

const ID := "tutorial_warning"
const PENDING := "pending"
const GUIDED := "guided"
const DONE := "done"
const SKIPPED := "skipped"
const STATES := [PENDING, GUIDED, DONE, SKIPPED]

## The guided night's fixed seed (TUT-9): its crowd, wishes and believers.
const SEED := 1
## The guided night's clock is the Tier 1 clock times this (tune): 450 s.
const CLOCK_MULT := 1.5


static func is_id(id: String) -> bool:
	return id == ID


## The Warning's board def as the god plays it (`def`, GodNight.def_for(slot, "warning")), dressed as the guided night: one watchman held at his
## post (TutorialNightDirector), the longer clock plus the god's Faith clock, and words for one warning. Its id stays "warning" (TUT-7). It loses as
## The Warning does: a Herald in the Temple, or dawn with the warning alive; a toll alone is not a loss (TUT-15).
static func dress(def: MissionDef, slot: GodSlot) -> MissionDef:
	def.director = TutorialNightDirector
	def.clock = TierBook.clock(1) * CLOCK_MULT + slot.extra_clock()
	def.brief = PackedStringArray(["One star falls over the town.", "One watchman saw it. He will run to wake the bell."])
	def.goal = "Stop the warning before it reaches the Temple"
	def.goal_label = "The warning dies"
	def.lose = "The warning reaches the Temple, or dawn comes with it alive"
	return def
