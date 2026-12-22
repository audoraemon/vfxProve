class_name TutorialNight
extends RefCounted
## The guided first night's id and the states a god's `tutorial_night` takes (tutorial spec 5.5, 7; TUT-6). States only here: the director,
## the offer and the def come with the guided night itself.
##
## pending = the offer has not been answered; guided = Yes was taken and the night is not resolved; done = banked, forfeited or an old god;
## skipped = No was taken.

const ID := "tutorial_warning"
const PENDING := "pending"
const GUIDED := "guided"
const DONE := "done"
const SKIPPED := "skipped"
const STATES := [PENDING, GUIDED, DONE, SKIPPED]


static func is_id(id: String) -> bool:
	return id == ID
