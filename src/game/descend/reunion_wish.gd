class_name ReunionWish
extends Wish
## "Let the lovers meet" (Trait Wishes, Festival Night), guarded mode: the wisher is a girl among the festival's goers, her father
## another goer of her household, and her lover a lay citizen outside the square, sent to wait just beyond its edge. While her father
## is by, nothing happens: she is not sent anywhere. Once he is gone (GoneWish.gone(): dead, gone from the town, frightened or
## sheltering -- latched), she walks to the lover, re-aimed every RETARGET while she is calm, and it is granted the moment she is
## within MEET_REACH of him. It fails when she dies (Wish) or the lover dies or leaves the town.
## Escort mode (Thunderstorm, "Bring my husband home through the storm"): the wisher is the wife, the husband a man of her household
## whom two soldiers are to march to the barracks, exactly as "Free the pressed man" (a PressedWish `stage`, made with this wish's def,
## which gives it the tags' words and picks its two men at the draw). While the stage is open the stage runs the wish: its clock, its
## engagement, its guards. Once the stage is granted (both guards dead or turned) the husband is sent home, re-aimed every RETARGET
## while the god has not turned him, and it is granted when he is within BailiffWish.HOME_REACH of her door. The stage failing, or his
## death on the way, fails it.
## params: "mode", "guarded" or "escort"; for the escort the stage's own "son_label" and "guard_label".

## How near she must come to him, how far beyond the square's edge he waits, and how often she is re-aimed.
const MEET_REACH := 1.0
const LOVER_EDGE := 1.5
const RETARGET := 0.5
## She is re-aimed only when her goal is further than this from him: a walk begun again every half second goes nowhere.
const AIM_SLACK := 0.3
## Escort mode: how many households the stage is asked for before the town is said to have no husband to give.
const ESCORT_TRIES := 8

var father: Person
var lover: Person
## Escort mode: the PressedWish that holds the husband and his guards until they are dealt with, the husband (the stage's child), and
## the wife's door on walkable ground.
var stage: PressedWish
var husband: Person
var home := Vector2.INF
## Where the lover waits.
var meet_at := Vector2.INF
var _father_gone := false
var _retarget_in := 0.0
## Escort mode: the stage has been granted, and the husband is on his way home.
var _stage_done := false
var _ended := false
## Guarded mode: the girl has been sent to the lover.
var _girl_sent := false


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	var mode := String(def.params.get("mode", ""))
	if mode == "escort":
		return _choose_escort(crowd, town, rng, taken)
	if mode != "guarded" or from_trait == null:
		return false
	var square := City.current().landmark(&"market_square")
	if not square.has_area():
		return false
	# Households of two goers or more, in the crowd's order.
	var mine := from_trait.claimed()
	var homes := {}
	for p in Wish.lay(crowd, taken):
		if mine.has(p) and p.profile.family >= 0:
			if not homes.has(p.profile.family):
				homes[p.profile.family] = []
			homes[p.profile.family].append(p)
	var pairs: Array = []
	for h: Array in homes.values():
		for girl: Person in h:
			for dad: Person in h:
				if dad != girl and not GoneWish.gone(dad, true):
					pairs.append([girl, dad])
	if pairs.is_empty():
		return false
	var pair: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
	var held := taken.duplicate()
	held.append_array(mine)
	var pool: Array[Person] = []
	for p in Wish.lay(crowd, held):
		if not square.has_point(p.ground_pos):
			pool.append(p)
	if pool.is_empty():
		return false
	var first := rng.randi_range(0, pool.size() - 1)
	for k in pool.size():
		var cand := pool[(first + k) % pool.size()]
		var spot := _meeting_point(crowd, square, cand.ground_pos)
		if spot != Vector2.INF:
			wisher = pair[0]
			father = pair[1]
			lover = cand
			meet_at = spot
			FestivalDirector.send_to(lover, meet_at)
			taken.append_array([wisher, father, lover])
			return true
	return false


## Escort mode: the stage picks the wife, the husband and the two men. A husband already within HOME_REACH of her door would be
## granted for nothing, so that household is passed over and the stage asks again (the pair set aside), at most ESCORT_TRIES times.
## `taken` grows only by the wish heard.
func _choose_escort(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	var held := taken.duplicate()
	for attempt in ESCORT_TRIES:
		var s := PressedWish.new()
		s.def = def
		s.from_trait = from_trait
		if not s.choose(crowd, town, rng, held.duplicate()):
			return false
		var door := s.wisher.profile.home
		if door != Vector2.INF and crowd._grid != null:
			var snap := crowd._grid.nearest_walkable(door)
			door = snap if snap != Vector2.INF else door
		if door != Vector2.INF and s.child.ground_pos.distance_to(door) > BailiffWish.HOME_REACH:
			stage = s
			wisher = s.wisher
			husband = s.child
			home = door
			taken.append_array([s.wisher, s.child, s.soldier, s.mate])
			return true
		held.append_array([s.wisher, s.child])
		s.release()
	return false


## A walkable point LOVER_EDGE outside the edge of `square` nearest `from`, outside it; INF for none.
static func _meeting_point(crowd: Crowd, square: Rect2, from: Vector2) -> Vector2:
	var edge := Vector2(clampf(from.x, square.position.x, square.end.x), clampf(from.y, square.position.y, square.end.y))
	var out := from - edge
	if out == Vector2.ZERO:
		# Inside the square: out through the nearest side.
		var sides := [[from.x - square.position.x, Vector2.LEFT], [square.end.x - from.x, Vector2.RIGHT],
			[from.y - square.position.y, Vector2.UP], [square.end.y - from.y, Vector2.DOWN]]
		sides.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		out = sides[0][1]
		edge = from + out * sides[0][0]
	var at := edge + out.normalized() * LOVER_EDGE
	if crowd._grid != null:
		at = crowd._grid.nearest_walkable(at)
	return at if at != Vector2.INF and not square.has_point(at) else Vector2.INF


func people() -> Array[Person]:
	var out := super()
	for p: Variant in [father, lover]:
		if is_instance_valid(p):
			out.append(p as Person)
	if stage != null:
		for p in stage.people():
			if not out.has(p):
				out.append(p)
	return out


## The stage's buildings (none for the barracks' walk).
func places() -> Array[Structure]:
	return stage.places() if stage != null else super()


## Escort mode: the stage is still open, so it runs the wish.
func _staging() -> bool:
	return stage != null and not _stage_done


## Escort mode: a timed wish while the stage is open; it waits for the player as the stage does.
func timed() -> bool:
	return _staging() and stage.timed()


func waiting() -> bool:
	return _staging() and status == Status.PENDING and stage.waiting()


func engage() -> bool:
	return _staging() and status == Status.PENDING and stage.engage()


func on_cast(key: String, at: Vector2) -> void:
	if _staging() and status == Status.PENDING:
		stage.on_cast(key, at)


## Whether her father has gone, latched.
func father_gone() -> bool:
	if not _father_gone and GoneWish.gone(father, true):
		_father_gone = true
	return _father_gone


## Once her father is gone she is sent to the lover every RETARGET while she is calm.
func step(rules: Rules, delta: float) -> void:
	if stage != null:
		_step_escort(rules, delta)
		return
	if status != Status.PENDING or not father_gone():
		return
	_retarget_in -= delta
	if _retarget_in > 0.0:
		return
	_retarget_in = RETARGET
	if MissionDirector._alive(wisher) and MissionDirector._alive(lover) and wisher.mind == Person.Mind.CALM 			and wisher.goal().distance_to(lover.ground_pos) > AIM_SLACK:
		FestivalDirector.send_to(wisher, lover.ground_pos)
		_girl_sent = true


## Escort mode: while the stage is open it runs; after it, the husband is sent home every RETARGET unless the god has turned him, and
## re-sent only when his goal is further than AIM_SLACK from her door (a walk begun again every half second goes nowhere).
func _step_escort(rules: Rules, delta: float) -> void:
	if status != Status.PENDING:
		return
	if _staging():
		stage.step(rules, delta)
		return
	_retarget_in -= delta
	if _retarget_in > 0.0:
		return
	_retarget_in = RETARGET
	if MissionDirector._alive(husband) and not RescueWish.turned_man(husband) and husband.goal().distance_to(home) > AIM_SLACK:
		husband.go_duty(home)


func _act(rules: Rules) -> Status:
	if stage != null:
		return _escort_act(rules)
	var gone := father_gone()
	if not MissionDirector._alive(lover):
		return Status.FAILED
	if gone and MissionDirector._alive(wisher) and wisher.ground_pos.distance_to(lover.ground_pos) <= MEET_REACH:
		return Status.DONE
	return Status.PENDING


## Escort mode: the stage's verdict while it is open; then the husband's death fails it and his reaching her door grants it.
func _escort_act(rules: Rules) -> Status:
	if not _stage_done:
		var s := stage.check(rules)
		if s != Status.DONE:
			return s
		_stage_done = true
		_retarget_in = 0.0
	if not MissionDirector._alive(husband):
		return Status.FAILED
	if husband.ground_pos.distance_to(home) <= BailiffWish.HOME_REACH:
		return Status.DONE
	return Status.PENDING


## Once ended, a husband still on his way is let go (Crowd.off_duty()).
func check(rules: Rules) -> Status:
	var s := super(rules)
	if s != Status.PENDING and not _ended:
		_ended = true
		if stage != null and MissionDirector._alive(husband) and husband.mind == Person.Mind.DUTY:
			_crowd.off_duty(husband)
	return s


## Escort mode: the stage's tags while it is open, the husband alone once he is on his way; HOME on her door throughout.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if stage == null:
		return out
	if _staging():
		out.append_array(stage._target_tags())
	elif MissionDirector._alive(husband) and not husband.inside:
		out.append(MapTag.person(husband, COLOR, String(def.params.get("son_label", "HUSBAND")), true))
	out.append(MapTag.place(home, COLOR, "HOME", 0.0, false))
	return out


func hud_text(rules: Rules) -> String:
	if stage == null:
		return super(rules)
	var clock := " %s" % UiTheme.clock(stage.seconds_left) if _staging() and stage.engaged and status == Status.PENDING else ""
	return "%s%s (+%d)%s" % [def.text, trait_tag(), reward, clock]


## Lets go of the stage's signal and the walkers sent: the girl and the lover go back to their routines, a husband still on his way
## is let go.
func release() -> void:
	if stage != null:
		stage.release()
		if is_instance_valid(_crowd) and MissionDirector._alive(husband) and husband.mind == Person.Mind.DUTY:
			_crowd.off_duty(husband)
		return
	var sent: Array = [lover]
	if _girl_sent:
		sent.append(wisher)
	for p: Variant in sent:
		if MissionDirector._alive(p) and (p as Person).mind == Person.Mind.CALM:
			(p as Person).stay_left = 0.0


## GIRL on the wisher in place of WISH, FATHER while he is by, LOVER.
func tags() -> Array[MapTag]:
	if stage != null:
		return super()
	var out: Array[MapTag] = []
	if status != Status.PENDING:
		return out
	if MissionDirector._alive(wisher) and not wisher.inside:
		out.append(MapTag.person(wisher, COLOR, "GIRL", true))
	if not father_gone() and MissionDirector._alive(father) and not father.inside:
		out.append(MapTag.person(father, COLOR, "FATHER", true))
	if MissionDirector._alive(lover) and not lover.inside:
		out.append(MapTag.person(lover, COLOR, "LOVER", true))
	return out
