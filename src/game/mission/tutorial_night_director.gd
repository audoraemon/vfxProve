class_name TutorialNightDirector
extends StarfallDirector
## The guided first night (tutorial spec 7; TUT-2, TUT-8, TUT-9, TUT-10): The Warning with one watchman, at the Main Gate's post, and no night
## variety. On a guided night (`guided`, set by Mission before the first step) the night is held until the card that teaches the stop shows
## (release()): no clock, cooldown or Might moves (holds_time()), no power may be cast (casts_open()), and the watchman keeps his post with no
## set-off (his set-off time is INF). Released, his countdown starts: he sets off SET_OFF_AFTER mission seconds on, and from then on the night is
## an ordinary one-watchman Warning, lost as The Warning is lost (a Herald in the Temple, or dawn with the warning alive; a toll alone is not a
## loss, TUT-15). A night that is not guided is released on its first step. Only the guided def (TutorialNight.dress()) names this director.

## The one watchman's post: StarfallDirector.STARS[POST], the Main Gate.
const POST := 1
## Mission seconds from the release to his set-off (tune; the waits rule keeps it at most 60).
const SET_OFF_AFTER := 40.0
## His tag while the night is held.
const HELD_TAG := "WATCHMAN - AT HIS POST"
## The HUD's words for a power tried while the night is held (Rules.refusal() says "plan" while casts_open() is false).
const REFUSED := "FIRST, FOLLOW THE CARD"
## The tour's words for his post while the night is held (no clock: he has none yet).
const HELD_TOUR := "The watchman at the Main Gate saw the star. He waits at his post for now."
## The night's star banner: one watchman, one warning (F27).
const STOP_BANNER := "STOP THE WARNING"
## Out-of-walls ground for out_spot(): tried every OUT_STEP from his post, in OUT_DIRS directions, up to OUT_REACH.
const OUT_STEP := 0.5
const OUT_DIRS := 24
const OUT_REACH := 10.0

## Mission sets it before the first step (Task 9): the night waits for release(). False: released on the first step.
var guided := false
## The hold is over: his countdown runs, the clock, cooldowns and Might move, powers may be cast.
## (Not `released`: StarfallDirector.released(p) is the wishes' accessor.)
var night_released := false


func _init() -> void:
	# A schedule of its own, so _draw_layout() draws no NightVariety (TUT-9); the set-off waits for release().
	star_falls = [[INF, STARS[POST][1], STARS[POST][2]]]


## The hold ends (once): his set-off is SET_OFF_AFTER mission seconds from now.
func release() -> void:
	if night_released:
		return
	night_released = true
	star_falls[0][0] = _clock + SET_OFF_AFTER


func step(delta: float) -> void:
	if not night_released and not guided:
		release()
	super(delta)


func holds_time() -> bool:
	return not night_released


func casts_open() -> bool:
	return night_released


func refused_words(_slot: int, reason: String) -> String:
	return REFUSED if reason == "plan" and not night_released else ""


## StarfallDirector._omen() with the banner for one warning.
func _omen() -> void:
	_omen_done = true
	var at := _walkable(star_falls[mini(1, star_falls.size() - 1)][1])
	if ctx != null:
		FxTimeline.cast(FallingStarFx, ctx, at + Vector2(0.0, 0.8))
	rules.banner.emit("A STAR FALLS OVER THE TOWN")
	rules.banner.emit(STOP_BANNER)
	for w in stars:
		if w.rules != null and not w.warning_dead and not w.omen_fallen:
			w._omen()


## The base's tags; while held his countdown tag reads HELD_TAG (he has no set-off yet).
func tags() -> Array[MapTag]:
	var out := super()
	if not night_released:
		for m in out:
			if m.label.begins_with("WATCHMAN - SETS OFF IN"):
				m.label = HELD_TAG
	return out


func step_seconds() -> float:
	return super() if night_released else 0.0


## Nothing threatens while the night is held.
func threats() -> Array[Dictionary]:
	if not night_released:
		var none: Array[Dictionary] = []
		return none
	return super()


## The base's three stops (his post, the bellkeeper, the Temple); while held his post's words carry no clock.
func tour() -> Array:
	var out := super()
	if not night_released and not out.is_empty():
		out[0] = [out[0][0], HELD_TOUR]
	return out


## TUT-10: A Father's Return asks the player to let the one warning go by; the lesson is to stop it. Every other wish fits.
func wish_fits(def: WishDef) -> bool:
	return def == null or not (def.runner == WatchmanWish and String(def.params.get("mode", "")) == "home")


## Walkable ground outside the walls nearest his post (Passage's Skylift target, Task 9); Vector2.INF when there is none within OUT_REACH.
func out_spot() -> Vector2:
	var from := post_of(0)
	var grid: WalkGrid = crowd._grid if crowd != null else null
	var best := Vector2.INF
	var dist := OUT_STEP
	while dist <= OUT_REACH and best == Vector2.INF:
		for i in OUT_DIRS:
			var g := from + Vector2.from_angle(TAU * float(i) / float(OUT_DIRS)) * dist
			if Walls.outside(g) and (grid == null or grid.walkable(g)):
				if best == Vector2.INF or g.distance_squared_to(from) < best.distance_squared_to(from):
					best = g
		dist += OUT_STEP
	return best
