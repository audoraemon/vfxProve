class_name CrusadeInfo
extends RefCounted
## What the Mission Info Panel's pictures look at on a crusade night (Crusade War Task 10): the spots of MissionInfo.CRUSADE, read from the
## director's public members. Read only; the same things the night's tags already mark, so nothing hidden is named. A spot whose figures are all
## gone answers the place alone (the panel draws no ring on a dead man).
## Spots: "ram", "priest" (the first living one, else the first), "bearer", "champion", "gate".


static func spot(d: CrusadeDirector, key: String) -> Dictionary:
	if d == null:
		return {}
	match key:
		"ram":
			if d.ram != null and is_instance_valid(d.ram):
				return _one(d.ram)
		"priest":
			return _first(d.priests)
		"bearer":
			return _first(d.bearers)
		"champion":
			if d.champion != null and is_instance_valid(d.champion):
				return _one(d.champion)
			if d.champion == null and d.field != null:  # he is not on the field until wave 3: the picture shows where he will come from
				return {"at": d.field.champion_start(), "people": [], "color": LegendPanel.DANGER}
		"gate":
			if d.field != null:
				return {"at": d.field.gate_rect().get_center(), "people": [], "color": LegendPanel.DANGER}
	return {}


static func _one(who: Variant) -> Dictionary:
	return {"at": who.ground_pos, "people": [who], "color": LegendPanel.DANGER}


static func _first(list: Array) -> Dictionary:
	var pick: Variant = null
	for p: Variant in list:
		if not is_instance_valid(p):
			continue
		if pick == null:
			pick = p
		if p.is_alive():
			return _one(p)
	return {} if pick == null else _one(pick)
