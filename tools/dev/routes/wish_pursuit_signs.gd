class_name WishPursuitSigns
extends RefCounted
## The shared-pool pursuit of the sign kinds (Shared Wish Pool SP-7c; spec §8): Show me a sign (SignWish), Show yourself to my family (FamilyWish) and
## Let my neighbours believe / Turn the doubting priest (NeighboursWish). Each is granted by a cast of any power landing within SEE of the person
## (people out of doors; the neighbours also unhurt by it), so the step casts the type's least harmful key on a spot near the people still to be shown,
## kept clear of every living person by the key's harm radius. Registered in WishPursuit.registry(); reached only with --wish-route.

## The keys a type may cast for a sign, least harmful first, each with how near (tiles) it may land to a living person (CLEAR) and to a
## structure. The harmless ones (they hurt no one and break nothing) go anywhere; a key that kills, burns or rots needs open ground.
## Keys a sign cannot serve cleanly are left out: whisper, deathmark, raise, bound (they need a person), redefine, madness, breath, houndgate,
## hellspark, scatter, tornado (they hurt where they land), windfall (a load that crushes).
const KEYS := ["noleave", "cloak", "discord", "wisp", "slumber", "skylift", "gravecall", "pestilence", "smite", "ember", "doom"]
## How near a person this key may land (tiles): 0 where it does him no harm, else past its kill / infect / spark reach.
const CLEAR := {"smite": 1.2, "ember": 1.5, "doom": 2.0, "pestilence": 2.5}
## The keys that harm a building, and how near one they may land.
const STRUCT_CLEAR := {"smite": 0.8, "ember": 1.5}
## How far inside a wish's SEE reach a spot must be to count (a person walks on in the beat the cast takes).
const SEE_MARGIN := 0.4
## The ring radii and angle count the spots are tried on, round each person still to be shown.
const RINGS := [0.0, 1.0, 2.0, 2.8, 3.5]
const ANGLES := 12


## The wish's own step: the words of the cast it made, "" when none (no one yet to show, no key ready, no clear spot).
static func step(bc, ctx: Dictionary, rules: Rules, slots: Dictionary, wish: Wish) -> String:
	var seers: Array = []
	var see := SignWish.REACH
	if wish is NeighboursWish:
		see = NeighboursWish.SEE
		var nw := wish as NeighboursWish
		seers = _unseen(nw.neighbours, nw.believing, nw._seen)
	elif wish is FamilyWish:
		see = FamilyWish.SEE
		var fw := wish as FamilyWish
		seers = _unseen(fw.family, fw.shown, {})
	elif wish is SignWish:
		seers = _sign_anchors(wish as SignWish)
	if seers.is_empty():
		return ""
	var crowd: Crowd = ctx.crowd
	var keys: Array[String] = []
	for key: String in KEYS:
		if slots.has(key) and bc._slot_ready(rules, slots, key):
			keys.append(key)
	if keys.is_empty():
		return ""
	var people: Array[Person] = []
	for p in crowd.citizens:
		if MissionDirector._alive(p):
			people.append(p)
	for p in crowd.soldiers:
		if MissionDirector._alive(p):
			people.append(p)
	var structures: Array = crowd._env.structures() if crowd._env != null else []
	for key in keys:
		var at := _spot(key, seers, see - SEE_MARGIN, people, structures)
		if at == Vector2.INF:
			continue
		var extra := _extras(key, at)
		if WishPursuit.cast(ctx, rules, key, at, extra) != null:
			return "%s a sign (%s) at (%.1f, %.1f)" % [key, wish.def.id, at.x, at.y]
	return ""


## The living ones out of doors of `members` (untyped lists: bodies may be freed) not yet in `done` (a list or a dictionary).
static func _unseen(members: Array, done, pending) -> Array:
	var out: Array = []
	for p: Variant in members:
		if MissionDirector._alive(p) and not (p as Person).inside and not done.has(p) and not pending.has(p):
			out.append(p)
	return out


## Show me a sign: the wisher out of doors (the point he stands on), or, kept at home (curfew), his house (a Structure).
static func _sign_anchors(wish: SignWish) -> Array:
	var out: Array = []
	if wish.home != null and wish._standing() and MissionDirector._alive(wish.wisher):
		out.append(wish.home)
	elif MissionDirector._alive(wish.wisher) and not wish.wisher.inside:
		out.append(wish.wisher)
	return out


## Where an anchor stands: a person's feet, a structure's centre.
static func _where(a: Variant) -> Vector2:
	return (a as Structure).center() if a is Structure else (a as Person).ground_pos


## How far `at` is from an anchor for the purpose of being seen: a person's distance, a house's distance to its walls (SignWish.on_cast).
static func _far(a: Variant, at: Vector2) -> float:
	return (a as Structure).distance_to(at) if a is Structure else (a as Person).ground_pos.distance_to(at)


## The spot for `key`: within `see` of the most anchors still to be shown (ties to the nearest the first anchor), at least the key's clearance from every
## person and structure; Vector2.INF when none. The spots tried are rings round each anchor.
static func _spot(key: String, anchors: Array, see: float, people: Array[Person], structures: Array) -> Vector2:
	var clear := float(CLEAR.get(key, 0.0))
	var hard := key in CLEAR
	var best := Vector2.INF
	var best_n := 0
	var best_d := INF
	for a: Variant in anchors:
		var base := _where(a)
		for r: float in RINGS:
			for i in (1 if r == 0.0 else ANGLES):
				var c := base + Vector2.from_angle(TAU * float(i) / float(ANGLES)) * r
				var n := 0
				for b: Variant in anchors:
					if _far(b, c) <= see:
						n += 1
				if n == 0:
					continue
				if hard and not _clear(c, clear, float(STRUCT_CLEAR.get(key, 0.0)), people, structures):
					continue
				var d := c.distance_to(base)
				if n > best_n or (n == best_n and d < best_d):
					best = c
					best_n = n
					best_d = d
	return best


## `at` is `clear` from every person and, for a key that harms a building (`apart` > 0), `apart` from every standing structure.
static func _clear(at: Vector2, clear: float, apart: float, people: Array[Person], structures: Array) -> bool:
	for p in people:
		if p.ground_pos.distance_to(at) < clear:
			return false
	for s: Structure in (structures if apart > 0.0 else []):
		if is_instance_valid(s) and not s.destroyed and s.distance_to(at) < apart:
			return false
	return true


## What a key is cast with besides the spot: a lift's drop and a wraith's haunt both on the same spot's side, taking nobody.
static func _extras(key: String, at: Vector2) -> Dictionary:
	match key:
		"skylift":
			return {"to": at + Vector2(1.5, 0.0)}
		"gravecall":
			return {"to": at}
	return {}
