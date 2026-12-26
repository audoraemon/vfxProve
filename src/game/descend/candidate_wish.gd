class_name CandidateWish
extends MissionWish
## A deed on the First Prayers board's poor (Wish Rework spec §7.2, §8.5): the candidates are the director's own people, named in bind() and
## only read afterwards (state_of(), believed(), the signed signal). params: "mode" --
##   "one": one candidate comes up a Believer; "who" names him: "afraid" (one of the two afraid, drawn by the wish's RNG: Answer My Prayer) or
##     "lost" (the doubter farthest from the well's door: The Abandoned Soul). Failed when he is dead or taken to the Temple (Need.LOST).
##   "group": one wonder answers at least two doubters at once (Divine Proof): the director's `signed` signal. Failed when fewer than two
##     doubters still want a sign (dead, taken, or already answered apart).
##   "count": `count` (5) of the poor come up Believers (Shared Devotion). Heard only on a night with that many candidates (a three-doubter
##     night): bind() fails on a smaller one, and the next candidate is heard. Failed when fewer than `count` can still pray.
## and "label", the tag's words on a candidate it is about.

const Need := PrayersBoardDirector.Need

var target: Person
var _director: PrayersBoardDirector
var _hit := false


func mode() -> String:
	return String(def.params.get("mode", "one"))


## The candidates who can still pray: alive and not taken to the Temple.
static func able(director: PrayersBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	for p in director.candidates():
		if director.state_of(p) != Need.LOST:
			out.append(p)
	return out


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	_director = director as PrayersBoardDirector
	if _director == null:
		return false
	match mode():
		"one":
			target = _pick(String(def.params.get("who", "afraid")))
			return target != null
		"group":
			if _director.doubters.size() < 2:
				return false
			if not _director.signed.is_connected(_on_signed):
				_director.signed.connect(_on_signed)
			return true
		"count":
			return _director.candidates().size() >= int(def.params.get("count", 5))
	return false


## The candidate the wish is about: a drawn afraid man, or the doubter farthest from the door (the first on a tie). Only one who can still pray.
func _pick(who: String) -> Person:
	var pool: Array[Person] = []
	var source: Array[Person] = _director.afraid if who == "afraid" else _director.doubters
	for p in source:
		if _director.state_of(p) != Need.LOST and not _director.believed(p):
			pool.append(p)
	if pool.is_empty():
		return null
	if who == "afraid":
		return pool[rng.randi_range(0, pool.size() - 1)]
	var best := pool[0]
	for p in pool:
		if p.ground_pos.distance_to(_director.door) > best.ground_pos.distance_to(_director.door) + 0.0001:
			best = p
	return best


func _on_signed(people: Array, _at: Vector2) -> void:
	if people.size() >= 2:
		_hit = true


## Doubters who still want a sign, out of the dead and the answered.
func _unsigned() -> int:
	var n := 0
	if _director == null:
		return n
	for d in _director.doubters:
		if _director.state_of(d) == Need.NEED:
			n += 1
	return n


func _believers() -> int:
	var n := 0
	for p in _director.candidates():
		n += 1 if _director.believed(p) else 0
	return n


func _act(_rules: Rules) -> Status:
	if _director == null:
		return Status.PENDING
	match mode():
		"one":
			if target == null:
				return Status.PENDING
			if _director.believed(target):
				return Status.DONE
			return Status.FAILED if _director.state_of(target) == Need.LOST else Status.PENDING
		"group":
			if _hit:
				return Status.DONE
			return Status.FAILED if _unsigned() < 2 else Status.PENDING
		"count":
			var want := int(def.params.get("count", 5))
			if _believers() >= want:
				return Status.DONE
			return Status.FAILED if able(_director).size() < want else Status.PENDING
	return Status.PENDING


## One plain line for why the wish failed or went unanswered; "" while it is granted (ruling C15).
func why_not() -> String:
	if status == Status.DONE:
		return ""
	if not MissionDirector._alive(wisher):
		return "The one who prayed for it died"
	if _director == null:
		return "The poor were not there"
	match mode():
		"one":
			var who := "The frightened man" if String(def.params.get("who", "afraid")) == "afraid" else "The lost doubter"
			if target != null and not MissionDirector._alive(target):
				return who + " died"
			if target != null and _director.state_of(target) == Need.LOST:
				return who + " was taken to the Temple"
			return who + " never came up to pray"
		"group":
			if _unsigned() < 2:
				return "Too few doubters were left to see one wonder together"
			return "No wonder was seen by two doubters at once"
		"count":
			if able(_director).size() < int(def.params.get("count", 5)):
				return "Fewer than five of the poor could still pray"
			return "Not five of the poor came up to pray"
	return ""


## Mission Talk: the one it is about -- the frightened man or the lost doubter -- while he is there, and `act` from the moment he is
## answered until he believes or is lost: walking, waiting, praying or below, outdoors or in; of the group wish, the doubters who
## are there, while it is open only those not yet answered.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if _director == null:
		return
	if mode() == "group":
		for d: Variant in _director.doubters:  # while open, only those still wanting a sign
			if status != Status.PENDING or _director.state_of(d) == Need.NEED:
				_talk_put_there(cast, &"doubter", d)
		return
	if mode() != "one":
		return
	if status == Status.PENDING and _director.state_of(target) in [Need.READY, Need.WAITING, Need.PRAYING, Need.BELOW]:
		cast.now[&"act"] = true
	if _talk_there(target):
		cast.put(&"afraid" if String(def.params.get("who", "afraid")) == "afraid" else &"doubter", target)


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _director == null:
		return out
	var label := String(def.params.get("label", ""))
	match mode():
		"one":
			if target != null and MissionDirector._alive(target) and not target.inside and not _director.believed(target):
				out.append(MapTag.person(target, COLOR, label, true))
		"group":
			for d in _director.doubters:
				if MissionDirector._alive(d) and not d.inside and _director.state_of(d) == Need.NEED:
					out.append(MapTag.person(d, COLOR, label, true))
		"count":
			for p in _director.candidates():
				if MissionDirector._alive(p) and not p.inside and not _director.believed(p) and _director.state_of(p) != Need.LOST:
					out.append(MapTag.person(p, COLOR, label, true))
	return out


func release() -> void:
	if _director != null and is_instance_valid(_director) and _director.signed.is_connected(_on_signed):
		_director.signed.disconnect(_on_signed)
	super()
