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
## The catapult's crew (Crusade War 2, spec 6.1).
const CAT_CREW := 3
## Crusade War 2 (spec §6.1): a tool is brought only if this many line footmen remain after its figures are taken.
const TOOL_FOOT_MIN := 16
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
## Crusade War 3 (CW3-26): the town's named veterans ({"id", "kills", "battles"}), clipped to `veterans` and to Conquest.NAMED_MAX.
var named: Array = []
## Their names, in the same order (CrusadeBook.names_of; a dev muster with no god makes them from seed 0 on first ask: see `named_words()`).
var named_names := PackedStringArray()
## unit id (WarUnits) -> count, both sides.
var units := {}
## Crusade War 2: Halcyon's level at the town (1 = today's crusade), the tools this muster can man (CrusadeBook.TOOLS ids, in order) and the
## Champion's index in WarScenes.CHAMPIONS (-1: the field's own pick).
var level := 1
var tools := PackedStringArray()
var champion := -1
## Crusade War 3 (spec §8): who leads Halcyon's host (a WarCommander id; the Marshal when nothing says) and his name ("" in a dev run).
var commander := "marshal"
var commander_name := ""
## role -> {"unit", "n"}: the tool figures taken out of H1's count (the tower's crew and load, the catapult's crew); the riders are units[H10].
var _tool_men := {}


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


static func make(p_town: String, believers: int, p_veterans: int, p_level := 1, p_champion := -1, p_named := [], p_commander := "marshal") -> CrusadeMuster:
	var m := CrusadeMuster.new()
	m.town = p_town
	m.commander = WarCommander.valid(p_commander)
	m.level = maxi(p_level, 1)
	m.champion = p_champion if p_champion >= 0 and p_champion < CrusadeBook.CHAMPION_IDS.size() else -1
	m.host = host_for(believers)
	m.crusade = crusade_for(m.host)
	m.veterans = clampi(p_veterans, 0, veteran_cap(p_town, believers))
	for v: Variant in p_named:
		if v is Dictionary and m.named.size() < mini(m.veterans, Conquest.NAMED_MAX):
			m.named.append((v as Dictionary).duplicate())
	m._count()
	m._carve_tools()
	return m


## The names of the named veterans, in `named` order: the god's own when the book saved them with the muster, else made from seed 0 (a dev run).
func named_words() -> PackedStringArray:
	if named_names.size() == named.size():
		return named_names
	return CrusadeBook.names_of(0, town, named)


## The figures a tool takes out of the footmen: {unit id: count}, e.g. the tower {"H8": 4, "H1": 8}. {} for an unknown tool.
static func tool_figures(tool: String) -> Dictionary:
	match tool:
		"tower":
			return {WarUnits.H8: 4, WarUnits.H1: 8}
		"catapult":
			return {WarUnits.H8: 3}
		"riders":
			return {WarUnits.H10: 6}
	return {}


static func _figure_total(tool: String) -> int:
	var sum := 0
	var f := tool_figures(tool)
	for u: String in f:
		sum += int(f[u])
	return sum


## Takes the level's tools out of H1, in order, while TOOL_FOOT_MIN line footmen remain; the first that does not fit ends the list (the second of
## a pair is dropped first). C and every other row stay as they were (CW2-18). Level 1 or no tool: nothing changes.
func _carve_tools() -> void:
	tools = PackedStringArray()
	_tool_men = {}
	var foot := count(WarUnits.H1)
	for tool in CrusadeBook.tools_for(level):
		var n := _figure_total(tool)
		if maxi(foot - n - GUARD, 0) < TOOL_FOOT_MIN or foot - n < 0:
			break
		foot -= n
		tools.append(tool)
		match tool:
			"tower":
				_tool_men["tower_crew"] = {"unit": WarUnits.H8, "n": 4}
				_tool_men["tower_load"] = {"unit": WarUnits.H1, "n": 8}
			"catapult":
				_tool_men["cat_crew"] = {"unit": WarUnits.H8, "n": 3}
			"riders":
				units[WarUnits.H10] = 6
	units[WarUnits.H1] = foot


## True when this muster brings `tool`.
func brings(tool: String) -> bool:
	return tools.has(tool)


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
	if side == CRUSADE_SIDE:
		for role: String in _tool_men:
			sum += int(_tool_men[role].n)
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
		for role in ["tower_crew", "tower_load", "cat_crew"]:
			if _tool_men.has(role):
				_one(out, _tool_men[role].unit, int(_tool_men[role].n), role)
		_one(out, WarUnits.H10, count(WarUnits.H10), "riders")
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
