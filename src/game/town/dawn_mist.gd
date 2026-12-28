class_name DawnMist
extends RefCounted
## The thick mist of a dawn (the user, 2026-12-29: "mist landing on some district to make people's vision worse"): on a DAWN (TownHour) it lies on
## DISTRICTS of the town's quarters from the first second to the last, others each dawn. Whoever stands in it or looks into it sees SIGHT as far:
## citizens, soldiers and the missions' guards alike (Crowd.mist_share(), Crowd.sight_scale_at()). Hearing is untouched, the player sees everybody
## (TownMist.lay_banks() draws it), and it is no dark ground: the Veil's powers know nothing of it (that is Dusk's). It is laid once, by Mission,
## and never changes; without one a crowd's `mist` is null and every sight is what it was.

const DISTRICTS := 2
## How far one sees in it, as a share: the night's.
const SIGHT := NightRules.NIGHT_SIGHT
## It spreads this far over the streets round a quarter (ground units); quarters smaller than this are too small for it, and two that lie nearer to
## each other than APART (centre to centre) are one patch, not two, unless the town has no others.
const SPREAD := 0.6
const LEAST := 24.0
const APART := 9.0

var rects: Array[Rect2] = []


## The mist over two of `quarters`, chosen by a generator of its own; null for a place with none.
static func over(quarters: Array, seed_value: int) -> DawnMist:
	var free: Array[Rect2] = []
	for q: Rect2 in quarters:
		if q.get_area() >= LEAST:
			free.append(q)
	if free.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "dawn mist"])
	var out := DawnMist.new()
	var first: Rect2 = free.pop_at(rng.randi_range(0, free.size() - 1))
	out.rects.append(first.grow(SPREAD))
	while out.rects.size() < DISTRICTS and not free.is_empty():
		var far: Array[Rect2] = free.filter(func(q: Rect2) -> bool: return out._gap(q) >= APART)
		var next: Rect2 = far[rng.randi_range(0, far.size() - 1)] if not far.is_empty() else free[0]
		if far.is_empty():
			for q in free:
				if out._gap(q) > out._gap(next):
					next = q
		free.erase(next)
		out.rects.append(next.grow(SPREAD))
	return out


func _gap(q: Rect2) -> float:
	var least := INF
	for r in rects:
		least = minf(least, r.get_center().distance_to(q.get_center()))
	return least


## Whether `at` lies in it (Vector2.INF, no place: no).
func covers(at: Vector2) -> bool:
	for r in rects:
		if r.has_point(at):
			return true
	return false
