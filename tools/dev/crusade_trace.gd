extends RefCounted
## What our line and Halcyon's bodies do, second by second: `behaviour_check --scenario=crusade --trace=<seconds>` prints one TRACE line that often. Reading changes nothing in the battle.
## u is across our line from its middle (+ our left), v toward the foe from its home.

const STATES := ["stand", "MEET", "FIGHT", "TURN", "back"]
const NEAR_V := 24.0


static func line(d: CrusadeDirector) -> String:
	if d.battle_line() == null or d._anchors.is_empty():
		return ""
	var out := PackedStringArray()
	var might := d.rules.might.value if d.rules != null and d.rules.might != null else -1.0
	out.append("t=%.0f out=%.1f bars=%d/%d might=%.1f" % [d.elapsed, d.battle_line().out(), roundi(d.morale.ours), roundi(d.morale.theirs), might])
	if d._front_now().is_empty():
		out.append("NO FRONT")  # (no company and no half of ours holds it)
	if is_instance_valid(d.prophet) and d.prophet.is_alive():
		var foe := INF
		for sq in d.halcyon:
			for q in sq.members():
				foe = minf(foe, q.ground_pos.distance_to(d.prophet.ground_pos))
		out.append("P %s hp=%.1f foe=%.1f" % [_uv(d, d.prophet.ground_pos), d.prophet.health, foe])
	else:
		out.append("P dead")
	for i in d._battle_companies.size():
		var c := d._battle_companies[i]
		var fight := 0
		for sq in (d._companies[i].squads as Array[WarSquad]):
			fight += sq.fighting()
		out.append("%s %s%s %d f%d %s" % [c.name.substr(0, 1).to_upper(), "BROKEN " if c.broken else "", STATES[c.state], c.alive, fight, "touch" if c.touching else "free%.0f" % c.free_for])
	for h in d._reserve:
		var n := 0
		var fight := 0
		var at := Vector2.INF
		for sq in d._half_squads(int(h.i)):
			n += sq.alive_count()
			fight += sq.fighting()
			if at == Vector2.INF:
				at = sq.lead()
		out.append("h%d[%s] %d f%d %s" % [int(h.i), String(h.busy), n, fight, _uv(d, at) if at != Vector2.INF else "-"])
	out.append("wall %d" % d.archers_on_wall())
	var bodies := {}  # mover id -> its row, in the order of the host
	var order: Array[int] = []
	for sq in d.halcyon:
		if sq.offstage or d._turned.has(sq) or not CrusadeDirector.BODY_ROLES.has(String(d._role.get(sq, ""))) or sq.alive_count() == 0:
			continue
		var mover: Variant = d._mover(sq)
		var id: int = mover.get_instance_id()
		if not bodies.has(id):
			bodies[id] = {"unit": sq.unit(), "role": String(d._role.get(sq, "")), "n": 0, "f": 0, "at": mover.lead(), "mover": mover, "broken": 0}
			order.append(id)
		bodies[id].n += sq.alive_count()
		bodies[id].f += sq.fighting()
		bodies[id].broken += 1 if sq.broken() else 0
	for id in order:
		var b: Dictionary = bodies[id]
		var v: float = ((b.at as Vector2) - (d._anchors.line as Vector2)).dot(d._anchors.facing)
		if v > NEAR_V and int(b.f) == 0:
			continue
		var how := "wrap" if d._wraps.has(b.mover) else ("wait" if d._waits.has(b.mover) else ("press" if d._pressing.has(b.mover) else ("to" if d._press_to.has(b.mover) else ("road" if d._routes.has(b.mover) else "-"))))
		out.append("%s%s/%s %s%d f%d %s" % [str(d._body_ids.get(id, "?")), b.unit, b.role, "BROKEN " if int(b.broken) > 0 else "", b.n, b.f, how + _uv(d, b.at)])
	return " | ".join(out)


## The bodies that went round our ends, in order: when, which end (+1 our left), what they were and how many.
static func wraps(d: CrusadeDirector) -> String:
	var out := PackedStringArray()
	for w in d.wrap_log:
		out.append("%.0f s %+d %s %d" % [float(w.t), int(w.s), String(w.role), int(w.n)])
	return ", ".join(out)


static func _uv(d: CrusadeDirector, at: Vector2) -> String:
	var off: Vector2 = at - (d._anchors.line as Vector2)
	return "(%.1f,%.1f)" % [off.dot(WarDeploy.side_of(d._anchors.facing)), off.dot(d._anchors.facing)]
