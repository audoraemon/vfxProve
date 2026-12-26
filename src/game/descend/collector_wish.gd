class_name CollectorWish
extends MissionWish
## A deed on one marked collector in the King's Tribute (Wish Rework spec §8.2). The collector is drawn at bind() from those still on their round.
## params: "mode" and "label" (the tag's words).
##   abandon (The Corrupt Collector, T2): granted the moment he is off his round ALIVE -- out of the walls, or sent home sick (TributeDirector.removed_alive()).
##       Failed if he dies, or reaches the Treasury.
##   stopped (Broken Authority, T4): granted the moment he can no longer bring coin -- removed by any means before the Treasury, or reaching it empty-handed.
##       Failed if he secures any coin there.

var quarry: AssassinateDirector.Quarry
var _dir: TributeDirector


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	var d := director as TributeDirector
	if d == null:
		return false
	var taken := _others(d)
	var pool: Array[AssassinateDirector.Quarry] = []
	for q in d.collectors():
		if not taken.has(q):
			pool.append(q)
	if pool.is_empty():
		return false
	quarry = pool[rng.randi_range(0, pool.size() - 1)]
	_dir = d
	return true


## The collectors the night's other collector wishes marked: never the same man twice (Descent binds in order, so those are bound already).
func _others(d: TributeDirector) -> Array[AssassinateDirector.Quarry]:
	var out: Array[AssassinateDirector.Quarry] = []
	if d.rules != null and d.rules.descent != null:
		for w in d.rules.descent.wishes:
			var o := w as CollectorWish
			if o != null and o != self and o.quarry != null:
				out.append(o.quarry)
	return out


## One plain line for a failed or unanswered wish (C15); "" once granted. param "name" ("corrupt collector").
func why_not() -> String:
	var who := String(def.params.get("name", "collector"))
	if status == Status.DONE or quarry == null:
		return ""
	if quarry.dead and String(def.params.get("mode", "")) == "abandon":
		return "The %s died" % who
	if quarry.state == AssassinateDirector.State.SAFE:
		return "The %s reached the Treasury" % who if String(def.params.get("mode", "")) == "abandon" else "The %s brought coin to the Treasury" % who
	if status == Status.PENDING:
		return "The %s was still on his round" % who
	return ""


func _act(_rules: Rules) -> Status:
	if quarry == null or _dir == null:
		return Status.PENDING
	var safe := quarry.state == AssassinateDirector.State.SAFE
	var out := quarry.state == AssassinateDirector.State.OUT  # stopped out of the walls or sick abed, the director's own look not yet made
	match String(def.params.get("mode", "")):
		"abandon":
			if quarry.dead or safe:
				return Status.FAILED
			if out or _dir.removed_alive(quarry):
				return Status.DONE
		"stopped":
			if quarry.dead or out or _dir.removed(quarry):
				return Status.DONE
			if safe:
				return Status.DONE if _dir.secured_by(quarry) == 0 else Status.FAILED
	return Status.PENDING


## Mission Talk: the marked collector while he is there and still on his round.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if quarry != null and _dir != null and _dir.on_round(quarry):
		_talk_put_there(cast, &"collector", quarry.target)


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if quarry != null:
		var p: Variant = quarry.target
		if MissionDirector._alive(p) and not (p as Person).inside:
			out.append(MapTag.person(p as Person, COLOR, String(def.params.get("label", "")), true))
	return out
