class_name WarSanctum
extends RefCounted
const BPFwar_sanctum := preload("res://src/core/bench_prof.gd")
## Sanctified Ground (Crusade War spec 6.3, CW13, CW14): each War Priest walks behind his squad; every CHANT_GAP seconds he stops and
## chants for CHANT_SECONDS, then a ring of RING_R settles on the ground RING_AHEAD in front of him (the way his squad faces) for
## RING_SECONDS, where it fell. Inside a ring:
## - a cast whose aim point lies in it is refused before anything is paid (refusal(); the director's cast_refusal() answers "ground");
## - a protected crusader is spared every death a power deals, but melee (spares(), set as his `deathless`);
## - protected crusaders heal HEAL_PER_SECOND.
## The priest is never spared, and a cast aimed at him is never refused (he is always a legal target); a ring is only a ring while its
## priest lives, so his death lifts it the moment he falls. (The ring centred RING_AHEAD in front has him inside its edge: his own
## ruling, CW-S1.) Non-lethal effects (fear, lure) are not stopped here.

const CHANT_GAP := 30.0
const CHANT_SECONDS := 5.0
const RING_R := 4.0
const RING_AHEAD := 3.0
const RING_SECONDS := 25.0
const HEAL_PER_SECOND := 0.1
## A cast aimed this near a living priest is aimed at him.
const PRIEST_PICK := 0.8
const WORDS := "SANCTIFIED GROUND - STRIKE ITS PRIEST"

## Priests, in the order added: {"p": Person, "squad": WarSquad, "gap": seconds to the next chant, "chant": seconds of the chant left (0: walking)}.
var _priests: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _protected := {}
## Seconds the whole thing has run (a test and the director read it).
var clock := 0.0


## `p` is a War Priest walking behind `squad`; his first chant comes after `first_in` seconds (staggering the priests spreads the rings).
func add_priest(p: Person, squad: WarSquad, first_in := CHANT_GAP) -> void:
	_priests.append({"p": p, "squad": squad, "gap": first_in, "chant": 0.0})


## `p` (a crusader) is spared a power's death while he stands in a ring, and heals there. His health at this call is his most.
func protect(p: Person) -> void:
	if p == null or not is_instance_valid(p):
		return
	_protected[p] = p.health
	p.deathless = Callable(self, "spares")
	p.deathless_all = true  # every power's death, the pit's and the gate's too (Person.die asks for those only with this)


## `p` is a crusader of the field no more (he fell back into the ranks: Crusade War 4).
func unprotect(p: Person) -> void:
	_protected.erase(p)


func _alive(p: Variant) -> bool:
	return is_instance_valid(p) and (p as Person).is_alive()


func step(delta: float) -> void:
	var t__ := BPFwar_sanctum.begin()
	step__war_sanctum(delta)
	BPFwar_sanctum.add(&"f:war_sanctum.step", t__)
	BPFwar_sanctum.count(&"nf:war_sanctum.step")


func step__war_sanctum(delta: float) -> void:
	clock += delta
	for pr in _priests:
		var v: Variant = pr.p  # a priest a power killed is freed with his body: read him as a Variant, never assign him to a typed Person
		if not _alive(v):
			continue
		var p: Person = v
		if float(pr.chant) > 0.0:
			pr.chant = maxf(float(pr.chant) - delta, 0.0)
			if float(pr.chant) <= 0.0:
				p.free_pace(_hold_id(p))
				var sq: WarSquad = pr.squad
				var ahead := sq.facing if sq != null else Vector2.RIGHT
				_rings.append({"at": p.ground_pos + ahead.normalized() * RING_AHEAD, "r": RING_R, "left": RING_SECONDS, "priest": p})
				pr.gap = CHANT_GAP
		else:
			pr.gap = float(pr.gap) - delta
			if float(pr.gap) <= 0.0:
				pr.chant = CHANT_SECONDS
				p.hold_pace(_hold_id(p), 0.0)
	var live: Array[Dictionary] = []
	for r in _rings:
		r.left = float(r.left) - delta
		if float(r.left) > 0.0 and _alive(r.priest):
			live.append(r)
	_rings = live
	if _rings.is_empty():
		return  # (no ring lies: nobody heals, and the protected are not walked; Crusade War 4 A5)
	for q in _protected.keys():
		if not _alive(q):
			continue
		var c: Person = q
		if c.health < float(_protected[q]) and in_ring(c.ground_pos):  # (the cheap test first: most stand whole)
			c.health = minf(c.health + HEAL_PER_SECOND * delta, float(_protected[q]))


func _hold_id(p: Person) -> int:
	return p.get_instance_id() + 7


## The rings now lying: [{"at", "r", "left"}], the ones whose priest lives.
func rings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _rings:
		if _alive(r.priest):
			out.append({"at": r.at, "r": r.r, "left": r.left})
	return out


func in_ring(at: Vector2) -> bool:
	for r in _rings:
		if _alive(r.priest) and (r.at as Vector2).distance_to(at) <= float(r.r):
			return true
	return false


## Seconds of the priest's chant left (0 when he is not chanting, or is not a priest of this sanctum).
func chant_left(p: Person) -> float:
	for pr in _priests:
		if pr.p == p:
			return float(pr.chant)
	return 0.0


## Seconds to the priest's next chant (CHANT_GAP while chanting or ringed), or -1 for a priest this sanctum does not know.
func next_chant_in(p: Person) -> float:
	for pr in _priests:
		if pr.p == p:
			return float(pr.gap)
	return -1.0


## Whether `at` is a living priest's (a cast aimed there is aimed at him).
func at_priest(at: Vector2) -> bool:
	for pr in _priests:
		var v: Variant = pr.p
		if _alive(v) and (v as Person).ground_pos.distance_to(at) <= PRIEST_PICK:
			return true
	return false


## WORDS when a cast aimed at `at` lies in a ring and not on a priest, else "" (nothing is paid for a refused cast).
func refusal(at: Vector2) -> String:
	return WORDS if in_ring(at) and not at_priest(at) else ""


## The `deathless` hook: true spares a death of `kind` for `p` -- inside a ring, any kind but melee's frenzy, never a priest.
func spares(p: Person, kind: StringName) -> bool:
	if kind == &"frenzy" or not _alive(p) or not in_ring(p.ground_pos):
		return false
	for pr in _priests:
		if pr.p == p:
			return false
	return true
