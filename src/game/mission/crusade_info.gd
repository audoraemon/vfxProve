class_name CrusadeInfo
extends RefCounted
## What the Mission Info Panel's pictures look at on a crusade night (Crusade War Task 10): the spots of MissionInfo.CRUSADE, read from the
## director's public members. Read only; the same things the night's tags already mark, so nothing hidden is named. A spot whose figures are all
## gone answers the place alone (the panel draws no ring on a dead man).
## Spots: "ram", "priest" (the first living one, else the first), "bearer", "champion", "gate", "line" (the front of our line where it stands now); Crusade War 2: "tower", "catapult" (the engines; the place they come from before they roll),
## "riders" (the riders' captain, else the entry point they ride in at), "works" (the first of the field works laid), "bridge" (the bridge called or standing, else the ford).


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
			if d.champion == null and d.field != null:  # he is not on the field until the last wave sets out: the picture shows where he will come from
				return {"at": d.field.champion_start(), "people": [], "color": LegendPanel.DANGER}
		"line":
			if d.field != null:
				return {"at": d.line_front(), "people": [], "color": LegendPanel.CLEAR}
		"gate":
			if d.field != null:
				return {"at": d.field.gate_rect().get_center(), "people": [], "color": LegendPanel.DANGER}
		"tower":
			if d.tower != null and is_instance_valid(d.tower):
				return _one(d.tower)
			if d.field != null:
				return {"at": WarTower.TOWER_DOCK, "people": [], "color": LegendPanel.DANGER}  # where it will dock
		"catapult":
			if d.catapult != null and is_instance_valid(d.catapult):
				return _one(d.catapult)
			if d.field != null:
				return {"at": WarCatapult.emplacement(d.field, WarCatapult.MEASURE_FROM), "people": [], "color": LegendPanel.DANGER}
		"riders":
			if d.captain != null and is_instance_valid(d.captain):
				return _one(d.captain)
			if d.field != null:
				return {"at": WarRiders.entry(d.field).from, "people": [], "color": LegendPanel.DANGER}
		"bridge":  # (CW4 B3) the bridge that is called or stands; before one is called, the ford's middle, where a pit would close the way
			var br := d.live_bridge()
			if br != null:
				return {"at": br.ground_pos, "people": [], "color": LegendPanel.DANGER}
			if d.field != null:
				return {"at": d.field.ford().get_center(), "people": [], "color": LegendPanel.DANGER}
		"works":
			if d.works != null and is_instance_valid(d.works) and d.field != null:
				var spots := WarDeploy.work_spots(d.field)
				return {"at": (spots.stakes as PackedVector2Array)[0].lerp((spots.stakes as PackedVector2Array)[1], 0.5), "people": [], "color": LegendPanel.CLEAR}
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
