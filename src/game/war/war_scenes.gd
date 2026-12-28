class_name WarScenes
extends RefCounted
## The Crusade War's words for its big moments (polish lane M): the herald's proclamation and our Prophet's answer before the clock starts, the Champion's
## name and title when he rides in, and the two endings. Pure text, picked from the field's own draw (WarField.picks()) so a night keeps its lines and no
## random number is drawn anywhere. No real person is named; Halcyon is the sun's church and the Prophet is ours.

## [herald, Prophet] pairs; one pair per night.
const PROCLAMATIONS := [
	["THE HERALD: OPEN YOUR GATE. THE SUN WILL NOT ASK TWICE.", "OUR PROPHET: THEN LET IT FIND US AWAKE."],
	["THE HERALD: HALCYON OFFERS ONE DAWN OF MERCY. KNEEL.", "OUR PROPHET: WE KNEEL ONLY TO WHAT WE CHOOSE."],
	["THE HERALD: THE CRUSADE WALKS. GOD OR NO GOD, IT WALKS.", "OUR PROPHET: THEN WE WILL BE THE END OF ITS ROAD."],
]
## The Champion's name and title as his banner reads them, one per night.
const CHAMPIONS := [
	"SER AURELIAN, THE UNSETTING SUN",
	"SER BENEDICT, HAMMER OF THE DAWN",
	"SER CASSIAN, THE GILDED LANCE",
	"DAME EUDORA, WARDEN OF THE WHITE ROAD",
	"SER FLORIAN, HAND OF THE NOON",
	"DAME GRATIA, THE LAST MERCY",
]
## The seconds each opening line stays up before the next (the HUD banner holds 2.2 s).
const LINE_GAP := 2.4
const WIN_LINE := "THE SURVIVORS RAISE THEIR GOD'S BANNER"
const LOSE_LINE := "HALCYON'S SUN BANNER RISES OVER THE GATE"


## The night's index into the pairs and the names: a fixed mix of the field's five picks.
static func _pick(field: WarField, salt: int, count: int) -> int:
	if field == null:
		return 0
	var n := salt
	for p in field.picks():
		n = n * 7 + p + 1
	return absi(n) % count


static func proclamation(field: WarField) -> Array:
	return PROCLAMATIONS[_pick(field, 3, PROCLAMATIONS.size())]


static func champion_line(field: WarField) -> String:
	return CHAMPIONS[champion_index(field)]


## The index of the Champion this night's field names when the muster names none (CrusadeBook.CHAMPION_IDS has the same order).
static func champion_index(field: WarField) -> int:
	return _pick(field, 11, CHAMPIONS.size())


## The banner as Champion `i` sets out: his name, and that he rides.
static func rides_line_at(i: int, field: WarField = null) -> String:
	return champion_line_at(i, field) + ", RIDES"


## The name and title of Champion `i` (a muster's `champion`); the field's own pick for an index out of range.
static func champion_line_at(i: int, field: WarField = null) -> String:
	return CHAMPIONS[i] if i >= 0 and i < CHAMPIONS.size() else champion_line(field)
