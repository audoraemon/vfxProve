class_name DebtorWish
extends MissionWish
## A keep wish on one debtor's house in the King's Tribute (Wish Rework spec §7.2, §8.2: A Poor Man's Fortune, The Merchant's Plea). The house keeps its
## coin: it is OPEN while a living collector is still due to knock there, and HELD once none is -- every collector due there removed, or his door shut
## by a confused knock or sealed (the coin lost, not taken). It FAILS the moment its coin enters a satchel, or the house is harmed (Wish.harmed(): a
## blow, a fire, a rot; the director's own harmed_lost()). Descent.close() grants a held one on the ascent.
## params: "pick" -- "poor" (the last door of a drawn collector's drawn round: spec §8.2, T1) or "merchant" (spec §11.2: a house with a shop art tag
## first, else the house with the most coin, one a collector does not knock at first when it can, never the other debtor wish's) -- and "label", the tag.

## A shop's art tag (spec §11.2). None of Aldermere's nine debtor houses has one (checked: their tags are `townhouse` or none), so the merchant is the
## richest house there; a town whose house carries one gives the merchant that house.
const SHOP_TAGS := [&"shop", &"market", &"store"]

var target: Structure
var _dir: TributeDirector
var _failed := false


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	var d := director as TributeDirector
	if d == null:
		return false
	var house := _poor(d) if String(def.params.get("pick", "poor")) == "poor" else _merchant(d)
	if house == null:
		return false
	target = house
	_dir = d
	_listen_blight()
	return true


## The last door of the round of a collector drawn from those who have not yet knocked and have more than one door (R5: never the door he knocks at first).
func _poor(d: TributeDirector) -> Structure:
	var open: Array[AssassinateDirector.Quarry] = []
	var other := _others(d)
	for q in d.collectors():
		if q.leg == 0 and q.stops.size() >= 2 and d.due(q.stops.back()) and not other.has(q.stops.back()):
			open.append(q)
	if open.is_empty():
		return null
	return open[rng.randi_range(0, open.size() - 1)].stops.back()


## Spec §11.2: a debtor house with a shop art tag first, else the highest coin; a tie goes to a house no collector knocks at first, then to the ledger's order.
func _merchant(d: TributeDirector) -> Structure:
	var other := _others(d)
	var firsts: Array[Structure] = []
	for q in d.collectors():
		if q.leg < q.stops.size():
			firsts.append(q.stops[q.leg])
	var pool: Array[Structure] = []
	var shops: Array[Structure] = []
	for h in d.houses():
		if d.due(h) and not other.has(h):
			pool.append(h)
			if SHOP_TAGS.has(h.art_tag):
				shops.append(h)
	if not shops.is_empty():
		pool = shops
	var best: Structure = null
	for h in pool:
		if best == null or d.house_coin(h) > d.house_coin(best) \
				or (d.house_coin(h) == d.house_coin(best) and firsts.has(best) and not firsts.has(h)):
			best = h
	return best


## The houses the night's other debtor wishes took: not given twice (Descent binds in order, so those are bound already).
func _others(d: TributeDirector) -> Array[Structure]:
	var out: Array[Structure] = []
	if d.rules != null and d.rules.descent != null:
		for w in d.rules.descent.wishes:
			var o := w as DebtorWish
			if o != null and o != self and o.target != null:
				out.append(o.target)
	return out


## Failed, latched: a coin taken or a house harmed stays so, whatever is mended or cooled.
func _failed_now() -> bool:
	if _failed:
		return true
	if target != null and _dir != null and (_dir.collected(target) or _dir.harmed_lost(target) or (is_instance_valid(target) and target.blighted)
			or Wish.harmed(null, _crowd, target, _blighted)):
		_failed = true
	return _failed


func held() -> bool:
	return target != null and not _failed_now() and not _dir.due(target)


## Mission Talk: the house is what a danger near is feared for; `act` while a collector knocks at its door.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if _dir == null or not is_instance_valid(target):
		return
	cast.places.append(target.center())
	if status != Status.PENDING:
		return
	for q in _dir.collectors():
		if _dir.knocking(q) and q.stops[q.leg] == target:
			cast.now[&"act"] = true


## held() without its latch: a coin just taken or a harm just done counts, and nothing is noted.
func _talk_held() -> bool:
	return target != null and not _failed and _dir != null and not _dir.due(target) and not _dir.collected(target) \
			and not _dir.harmed_lost(target) and not (is_instance_valid(target) and target.blighted) \
			and not Wish.harmed(null, _crowd, target, _blighted)


## One plain line for a failed or unanswered wish (C15); "" while it is held or granted. params "who" ("poor man's") and "thing" ("house").
func why_not() -> String:
	var who := String(def.params.get("who", "debtor's"))
	var thing := String(def.params.get("thing", "house"))
	if status == Status.DONE or target == null:
		return ""
	if _failed_now():
		if _dir != null and _dir.collected(target):
			return "The %s door was opened to the collector" % who
		return "The %s %s was harmed" % [who, thing]
	if status == Status.PENDING and not held():
		return "A collector was still due at the %s door" % who
	return ""


func _act(_rules: Rules) -> Status:
	return Status.FAILED if target != null and _failed_now() else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if is_instance_valid(target) and not target.destroyed:
		out.append(MapTag.place(target.center(), COLOR, String(def.params.get("label", "")), target.height, true))
	return out
