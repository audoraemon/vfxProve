class_name CrusadeMuster
extends RefCounted
## The two hosts of a crusade, from numbers only (spec §5.1-§5.3): our host H, Halcyon's C, the unit counts of both and the squads they
## march in. Pure: no node, no RNG, the same answer every time.

## Crusade War 4 (spec 5.1): Halcyon's host is 600 + 67 a level (the Capital's 200 more), at most 1000; ours is 0.6 of the believers, from 8 to 250. The front sizes are the figures that fight at once;
## the rest stand behind them as ranks (WarRanks), and FIGHTER_BUDGET is the most figures of both sides that are real Persons.
const HALCYON_BASE := 600
const HALCYON_PER_LEVEL := 67
const HALCYON_MAX := 1000
const CAPITAL_EXTRA := 200
const LEVY := 0.6
const HOST_MIN := 8
const HOST_MAX := 250
const FRONT_THEIRS := 150
const FRONT_OURS := 50
const FIGHTER_BUDGET := 220
## A test's sentinel for `front_override`: every figure of both hosts is a fighter.
const ALL_FIGHTERS := 1 << 30
## Test hook: when 0 or more it replaces both front sizes (the host is then as many fighters as it says, or all of them at ALL_FIGHTERS).
static var front_override := -1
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
## Our host and Halcyon's, in figures (every figure of the host: fighters, ranks and the reserve).
var host := 0
var crusade := 0
## How many of each side are fighters at the start (the front): Halcyon's and ours. The rest are ranks (and, for ours, the wall's reserve archers).
var c_front := 0
var h_front := 0
## The veterans at the front (named first); the others are ranks.
var veterans_front := 0
var veterans := 0
## Crusade War 3 (CW3-26): the town's named veterans ({"id", "kills", "battles"}), clipped to `veterans` and to Conquest.NAMED_MAX.
var named: Array = []
## Their names, in the same order (CrusadeBook.names_of; a dev muster with no god makes them from seed 0 on first ask: see `named_words()`).
var named_names := PackedStringArray()
## unit id (WarUnits) -> count, both sides: the FULL count of the unit (fighters and ranks). `fcount` is the fighters' share.
var units := {}
var _front := {}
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


## Halcyon's host for a crusade of `level` on `town` (Crusade War 4, spec 5.1).
static func halcyon_size(level: int, town: String) -> int:
	return mini(HALCYON_BASE + HALCYON_PER_LEVEL * (maxi(level, 1) - 1) + (CAPITAL_EXTRA if town == "capital" else 0), HALCYON_MAX)


## Our host for `believers`: 0.6 of them, from HOST_MIN to HOST_MAX.
static func host_for(believers: int) -> int:
	return clampi(roundi(LEVY * float(maxi(believers, 0))), HOST_MIN, HOST_MAX)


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
	m.crusade = halcyon_size(m.level, p_town)
	m.c_front = mini(m.crusade, front_override if front_override >= 0 else FRONT_THEIRS)
	m.h_front = mini(m.host, front_override if front_override >= 0 else FRONT_OURS)
	m.veterans = clampi(p_veterans, 0, veteran_cap(p_town, believers))
	m.veterans_front = mini(m.veterans, floori(m.h_front / 3.0))
	for v: Variant in p_named:
		if v is Dictionary and m.named.size() < mini(m.veterans_front, Conquest.NAMED_MAX):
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


## Takes the level's tools out of H1, in order, while TOOL_FOOT_MIN line footmen remain among the FIGHTERS (the tool men are fighters); the first that does not fit ends the list (the second of
## a pair is dropped first). The same figures come out of the full H1 count. C and every other row stay as they were (CW2-18). Level 1 or no tool: nothing changes.
func _carve_tools() -> void:
	tools = PackedStringArray()
	_tool_men = {}
	var foot0 := fcount(WarUnits.H1)
	var foot := foot0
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
				_front[WarUnits.H10] = 6
	units[WarUnits.H1] = count(WarUnits.H1) - (foot0 - foot)
	_front[WarUnits.H1] = foot


## True when this muster brings `tool`.
func brings(tool: String) -> bool:
	return tools.has(tool)


func _count() -> void:
	units = _shares(crusade, host, veterans)
	_front = _shares(c_front, h_front, veterans_front)


## The unit table of a Halcyon host of `c` and ours of `h` (Crusade War 1's shares, unchanged): the priests, bearers, crew and Champion are fixed, the footmen are what is left of C.
static func _shares(c: int, h: int, vets: int) -> Dictionary:
	var pike := roundi(c * PIKE_SHARE)
	var bow := roundi(c * CROSSBOW_SHARE)
	var knights := maxi(roundi(c * KNIGHT_SHARE), KNIGHT_MIN)
	var flag := roundi(c * FLAGELLANT_SHARE)
	var priests := PRIESTS_BIG if c >= BIG_HOST else PRIESTS
	var foot := c - (pike + bow + knights + flag + priests + BEARERS + CREW + 1)
	var out := {WarUnits.H1: foot, WarUnits.H2: pike, WarUnits.H3: bow, WarUnits.H4: knights, WarUnits.H5: flag,
		WarUnits.H6: priests, WarUnits.H7: BEARERS, WarUnits.H8: CREW, WarUnits.H9: 1}
	var spear_all := roundi(h * SPEAR_SHARE)
	var archers := roundi(h * ARCHER_SHARE)
	out[WarUnits.F1] = spear_all - vets
	out[WarUnits.F2] = archers
	out[WarUnits.F3] = h - spear_all - archers - 1
	out[WarUnits.F4] = vets
	out[WarUnits.F5] = 1
	return out


func count(unit: String) -> int:
	return int(units.get(unit, 0))


## The fighters of `unit` (its front: real Persons from the first second). Its ranks are `count - fcount`. Our archers are the wall's, see `archers_wall`.
func fcount(unit: String) -> int:
	return int(_front.get(unit, 0))


## How many of the unit's figures stand as ranks behind its fighters.
func ranks_of(unit: String) -> int:
	if unit == WarUnits.F2:
		return 0  # (our archers: the wall's fighters and the reserve, below)
	return maxi(count(unit) - fcount(unit), 0)


## Our archers on the wall walk (all fighters): the archers of the host, at most the wall's slots.
func archers_wall() -> int:
	return mini(count(WarUnits.F2), WarWallWalk.slots().size())


## Our archers behind the gate, ranks until the wall needs them: what the wall has no slot for.
func archers_reserve() -> int:
	return count(WarUnits.F2) - archers_wall()


## The fighters of a side at the start (real Persons): the front units, the tool men, and for ours the wall's archers.
func fighters(side: int) -> int:
	var n := 0
	if side == CRUSADE_SIDE:
		for u in WarUnits.HALCYON:
			n += fcount(u)
		for role: String in _tool_men:
			n += int(_tool_men[role].n)
	else:
		for u in [WarUnits.F1, WarUnits.F3, WarUnits.F4, WarUnits.F5]:
			n += fcount(u)
		n += archers_wall()
	return n


## The ranks of a side at the start (the reserve archers of ours are ranks too).
func ranks_planned(side: int) -> int:
	var n := 0
	for u in (WarUnits.HALCYON if side == CRUSADE_SIDE else WarUnits.OURS):
		n += ranks_of(u)
	if side == OURS_SIDE:
		n += archers_reserve()
	return n


## The figures of both sides that are real Persons at the start.
func fighters_planned() -> int:
	return fighters(CRUSADE_SIDE) + fighters(OURS_SIDE)


## Halcyon's figures (C) and ours (H) as the unit table counts them.
func total(side: int) -> int:
	var sum := 0
	for u in (WarUnits.HALCYON if side == CRUSADE_SIDE else WarUnits.OURS):
		sum += count(u)
	if side == CRUSADE_SIDE:
		for role: String in _tool_men:
			sum += int(_tool_men[role].n)
	return sum


## The squads of `side` in muster order: {"unit", "count", "role", "ranks"}: `count` is the squad's FIGHTERS, `ranks` the figures behind them. Line units split into squads of 8-12, or one squad up to 15 (a unit of
## 13-15 stays one squad, one under 8 is one small squad); priests, bearers, the champion, the knights, the crew and the guard are named singles. The ranks of a unit are shared among its squads in proportion to their
## size (largest remainder, the first squad on a tie). Our spears and veterans stand in the line's companies (line_companies): their rows carry "company".
func squads(side: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if side == CRUSADE_SIDE:
		var guard := mini(GUARD, fcount(WarUnits.H1))
		_split(out, WarUnits.H1, fcount(WarUnits.H1) - guard, "line", ranks_of(WarUnits.H1))
		_split(out, WarUnits.H2, fcount(WarUnits.H2), "hold", ranks_of(WarUnits.H2))
		_split(out, WarUnits.H3, fcount(WarUnits.H3), "shoot", ranks_of(WarUnits.H3))
		_split(out, WarUnits.H5, fcount(WarUnits.H5), "vanguard", ranks_of(WarUnits.H5))
		_one(out, WarUnits.H4, fcount(WarUnits.H4), "flank", ranks_of(WarUnits.H4))
		_one(out, WarUnits.H1, guard, "guard")
		_one(out, WarUnits.H8, fcount(WarUnits.H8), "crew")
		for role in ["tower_crew", "tower_load", "cat_crew"]:
			if _tool_men.has(role):
				_one(out, _tool_men[role].unit, int(_tool_men[role].n), role)
		_one(out, WarUnits.H10, fcount(WarUnits.H10), "riders")
		for i in fcount(WarUnits.H6):
			_one(out, WarUnits.H6, 1, "priest")
		for i in fcount(WarUnits.H7):
			_one(out, WarUnits.H7, 1, "bearer")
		_one(out, WarUnits.H9, 1, "champion")
	else:
		_spear_rows(out)
		_split(out, WarUnits.F2, archers_wall(), "shoot")
		_split(out, WarUnits.F3, fcount(WarUnits.F3), "charge", ranks_of(WarUnits.F3))
		if fcount(WarUnits.F4) > 0:
			_one(out, WarUnits.F4, fcount(WarUnits.F4), "gate", ranks_of(WarUnits.F4))
			out[-1]["company"] = "centre"
		_one(out, WarUnits.F5, 1, "prophet")
	return out


## The companies our spears and veterans stand in (WarBattleLine.companies). One company when the front has fewer spears than there are companies of them: none stands without a fighter.
func line_companies() -> Array[Dictionary]:
	var spears := count(WarUnits.F1) if fcount(WarUnits.F1) > 0 else 0
	var vets := count(WarUnits.F4) if fcount(WarUnits.F4) > 0 else 0
	var out := WarBattleLine.companies(spears, vets)
	if out.size() > 1 and fcount(WarUnits.F1) < out.size():
		var files := 0
		for c in out:
			files += int(c.files)
		out.clear()
		out.append({"name": "centre", "files": files, "spears": spears, "vets": vets, "y": 0.0})
	return out


## Our spears, one squad to each company that has any: left, centre, right. The front's spears are shared among them by their men, at least one to each; the rest of a company's are its ranks.
func _spear_rows(out: Array[Dictionary]) -> void:
	var rows: Array[Dictionary] = []
	for c in line_companies():
		if int(c.spears) > 0:
			rows.append({"unit": WarUnits.F1, "count": int(c.spears), "role": "line", "ranks": 0, "company": String(c.name)})
	if rows.is_empty():
		return
	var shares := _share_out(fcount(WarUnits.F1), rows)
	for i in rows.size():
		if shares[i] == 0:
			var most := 0
			for j in rows.size():
				if shares[j] > shares[most]:
					most = j
			shares[most] -= 1
			shares[i] = 1
	for i in rows.size():
		rows[i]["ranks"] = int(rows[i].count) - shares[i]
		rows[i]["count"] = shares[i]
		out.append(rows[i])


static func _one(out: Array[Dictionary], unit: String, n: int, role: String, ranks := 0) -> void:
	if n > 0:
		out.append({"unit": unit, "count": n, "role": role, "ranks": ranks})


static func _split(out: Array[Dictionary], unit: String, n: int, role: String, ranks := 0) -> void:
	if n <= 0:
		return
	var k := maxi(floori(n / float(SQUAD_MIN)), 1)
	var base := floori(n / float(k))
	var extra := n - base * k
	var first := out.size()
	for i in k:
		out.append({"unit": unit, "count": base + (1 if i < extra else 0), "role": role, "ranks": 0})
	if ranks > 0:
		var shares := _share_out(ranks, out.slice(first))
		for i in k:
			out[first + i]["ranks"] = shares[i]


## `total` shared among `squads` in proportion to their `count` (largest remainder, the lower index first on a tie).
static func _share_out(total: int, squads_: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var sum := 0
	for sq: Dictionary in squads_:
		sum += int(sq.count)
	var rem: Array[float] = []
	var given := 0
	for sq: Dictionary in squads_:
		var exact := float(total) * float(sq.count) / float(maxi(sum, 1))
		var whole := floori(exact)
		out.append(whole)
		rem.append(exact - float(whole))
		given += whole
	var left := total - given
	while left > 0:
		var best := 0
		for i in rem.size():
			if rem[i] > rem[best] + 0.0000001:
				best = i
		out[best] += 1
		rem[best] = -1.0
		left -= 1
	return out
