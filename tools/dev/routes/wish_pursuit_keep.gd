class_name WishPursuitKeep
extends RefCounted
## The keep and at-win wishes' share of the shared-pool pursuit (Shared Wish Pool SP-7d; spec 8). These wishes are pursued by not breaking
## them: provide() fills WishPursuit.avoid()'s dictionary, and WishPursuit.allowed() holds back the casts that would harm what is kept.
## KeepPlaceWish (the temple, a house): its building; KeepQuarterWish: the ring's standing buildings and its lay townsmen; KeepAliveWish
## on soldiers: every living soldier (no killing cast on or near one); AtWinWish "no_toll" and "unseen": no loud cast while the rule
## still stands (the policy's own quiet choices come first: a held cast returns null like a refusal, and the policy tries another).


## Fills `out` ({"structures", "people", "no_alarm", "no_toll"}) for the open wishes of the night. Callable(ctx, out).
static func provide(ctx: Dictionary, out: Dictionary) -> void:
	for w in WishPursuit.open_wishes(ctx):
		if w is KeepPlaceWish:
			var t: Structure = (w as KeepPlaceWish).target
			if is_instance_valid(t) and not t.destroyed and not out.structures.has(t):
				out.structures.append(t)
		elif w is KeepQuarterWish:
			_quarter(w as KeepQuarterWish, out)
		elif w is KeepAliveWish:
			_alive(w as KeepAliveWish, out)
		elif w is AtWinWish:
			_at_win(w as AtWinWish, ctx, out)


static func _quarter(w: KeepQuarterWish, out: Dictionary) -> void:
	for s: Structure in w.places():
		if is_instance_valid(s) and not s.destroyed and not out.structures.has(s):
			out.structures.append(s)
	var crowd: Crowd = w._crowd
	if crowd == null or not is_instance_valid(crowd) or w.centre == Vector2.INF:
		return
	for p: Person in crowd.citizens:
		if is_instance_valid(p) and p.is_alive() and KeepQuarterWish.lay_townsman(p) \
				and p.ground_pos.distance_to(w.centre) <= KeepQuarterWish.QUARTER_R + WishPursuit.KEEP_PERSON_RADIUS and not out.people.has(p):
			out.people.append(p)


static func _alive(w: KeepAliveWish, out: Dictionary) -> void:
	for p: Person in w.group:
		if is_instance_valid(p) and p.is_alive() and not out.people.has(p):
			out.people.append(p)


## A rule that still stands holds the loud casts back; once it is broken the wish has failed and nothing is left to keep.
static func _at_win(w: AtWinWish, ctx: Dictionary, out: Dictionary) -> void:
	var rules: Rules = ctx.get("rules")
	if rules == null or not is_instance_valid(rules):
		return
	var rule := String(w.def.params.get("rule", ""))
	if rule == "no_toll" and not AtWinWish.broken(rule, rules):
		out.no_toll = true
		out.no_alarm = true  # the bell rings on an alarm: stay quiet to the win
	elif rule == "unseen" and not AtWinWish.broken(rule, rules):
		out.no_alarm = true
