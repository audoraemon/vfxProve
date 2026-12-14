class_name CrusadeMuster
extends RefCounted
## The two hosts of a crusade, from numbers only (spec §5.1-§5.3): our host H, Halcyon's C, the unit counts of both and the squads they
## march in. Pure: no node, no RNG, the same answer every time.

const BELIEVERS_PER_SOLDIER := 5
const HOST_MIN := 8
const ODDS := 3.0
const FIGURES_CAP := 200
## Halcyon's shares of C.
const PIKE_SHARE := 0.12
const CROSSBOW_SHARE := 0.14
const KNIGHT_SHARE := 0.07
const KNIGHT_MIN := 2
const FLAGELLANT_SHARE := 0.09
const PRIESTS := 3
const PRIESTS_BIG := 4
const BIG_HOST := 90
const BEARERS := 3
const CREW := 4
const GUARD := 6
## Our shares of H.
const SPEAR_SHARE := 0.5
const ARCHER_SHARE := 0.25
## A squad's size range.
const SQUAD_MIN := 8
const SQUAD_MAX := 12
## Which side's squads: OURS_SIDE is the militia, CRUSADE_SIDE Halcyon.
const OURS_SIDE := 0
const CRUSADE_SIDE := 1

var town := ""
## Our host and Halcyon's, in figures.
var host := 0
var crusade := 0
var veterans := 0
## unit id (WarUnits) -> count, both sides.
var units := {}


## Our host for `believers`: floor(believers / 5), at least HOST_MIN, cut so both hosts fit FIGURES_CAP.
static func host_for(believers: int) -> int:
	var h := maxi(floori(maxi(believers, 0) / float(BELIEVERS_PER_SOLDIER)), HOST_MIN)
	if h + crusade_for(h) > FIGURES_CAP:
		h = floori(FIGURES_CAP / (1.0 + ODDS))
	return h


static func crusade_for(h: int) -> int:
	return roundi(h * ODDS)


## The most veterans a town can keep: a third of its host. Given no believers, the host of the whole population.
static func veteran_cap(p_town: String, believers := -1) -> int:
	var b := Conquest.population(p_town) if believers < 0 else believers
	return floori(host_for(b) / 3.0)


static func make(p_town: String, believers: int, p_veterans: int) -> CrusadeMuster:
	var m := CrusadeMuster.new()
	m.town = p_town
	m.host = host_for(believers)
	m.crusade = crusade_for(m.host)
	m.veterans = clampi(p_veterans, 0, veteran_cap(p_town, believers))
	m._count()
	return m


func _count() -> void:
	var c := crusade
	var pike := roundi(c * PIKE_SHARE)
	var bow := roundi(c * CROSSBOW_SHARE)
	var knights := maxi(roundi(c * KNIGHT_SHARE), KNIGHT_MIN)
	var flag := roundi(c * FLAGELLANT_SHARE)
	var priests := PRIESTS_BIG if c >= BIG_HOST else PRIESTS
	var foot := c - (pike + bow + knights + flag + priests + BEARERS + CREW + 1)
	units = {WarUnits.H1: foot, WarUnits.H2: pike, WarUnits.H3: bow, WarUnits.H4: knights, WarUnits.H5: flag,
		WarUnits.H6: priests, WarUnits.H7: BEARERS, WarUnits.H8: CREW, WarUnits.H9: 1}
	var h := host
	var spear_all := roundi(h * SPEAR_SHARE)
	var archers := roundi(h * ARCHER_SHARE)
	units[WarUnits.F1] = spear_all - veterans
	units[WarUnits.F2] = archers
	units[WarUnits.F3] = h - spear_all - archers - 1
	units[WarUnits.F4] = veterans
	units[WarUnits.F5] = 1


func count(unit: String) -> int:
	return int(units.get(unit, 0))


## Halcyon's figures (C) and ours (H) as the unit table counts them.
func total(side: int) -> int:
	var sum := 0
	for u in (WarUnits.HALCYON if side == CRUSADE_SIDE else WarUnits.OURS):
		sum += count(u)
	return sum


## The squads of `side` in muster order: {"unit", "count", "role"}. Line units split into squads of 8-12, or one squad up to 15 (a unit of 13-15 stays one
## squad, one under 8 is one small squad); priests, bearers, the champion, the knights, the crew and the guard are named singles.
func squads(side: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if side == CRUSADE_SIDE:
		var guard := mini(GUARD, count(WarUnits.H1))
		_split(out, WarUnits.H1, count(WarUnits.H1) - guard, "line")
		_split(out, WarUnits.H2, count(WarUnits.H2), "hold")
		_split(out, WarUnits.H3, count(WarUnits.H3), "shoot")
		_split(out, WarUnits.H5, count(WarUnits.H5), "vanguard")
		_one(out, WarUnits.H4, count(WarUnits.H4), "flank")
		_one(out, WarUnits.H1, guard, "guard")
		_one(out, WarUnits.H8, count(WarUnits.H8), "crew")
		for i in count(WarUnits.H6):
			_one(out, WarUnits.H6, 1, "priest")
		for i in count(WarUnits.H7):
			_one(out, WarUnits.H7, 1, "bearer")
		_one(out, WarUnits.H9, 1, "champion")
	else:
		_split(out, WarUnits.F1, count(WarUnits.F1), "line")
		_split(out, WarUnits.F2, count(WarUnits.F2), "shoot")
		_split(out, WarUnits.F3, count(WarUnits.F3), "charge")
		_one(out, WarUnits.F4, count(WarUnits.F4), "gate")
		_one(out, WarUnits.F5, 1, "prophet")
	return out


static func _one(out: Array[Dictionary], unit: String, n: int, role: String) -> void:
	if n > 0:
		out.append({"unit": unit, "count": n, "role": role})


static func _split(out: Array[Dictionary], unit: String, n: int, role: String) -> void:
	if n <= 0:
		return
	var k := maxi(floori(n / float(SQUAD_MIN)), 1)
	var base := floori(n / float(k))
	var extra := n - base * k
	for i in k:
		out.append({"unit": unit, "count": base + (1 if i < extra else 0), "role": role})
