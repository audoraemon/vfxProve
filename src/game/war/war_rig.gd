class_name WarRig
extends RefCounted
## The siege engines' motion curves (Crusade War 4, spec 7). Pure: every function maps times and distances to angles and
## pixels, so the engines' _draw can move their parts smoothly at any speed with no animation frames. Angles are degrees,
## offsets are screen px (positive hop = up). Times are seconds.

# Ram
const WIND_UP := 0.8  # the log swings back over this long before the blow
const SWING_BACK := 28.0  # degrees the log hangs back at the top of the wind-up
const STRIKE := 0.12  # the forward swing, from the top of the wind-up to the blow
const SETTLE := 0.4  # the log rocks and rests after a blow
const JOLT_PX := 1.0  # the carriage is shoved back this far by a blow
# Catapult
const RATCHET_STEPS := 6  # the arm is winched down in this many ratchet clicks over the reload
const STEP_MOVE := 0.08  # one click takes this long (the arm holds between clicks)
const ARM_COCKED := 60.0  # arm degrees fully winched down; 0 is the arm up against the crossbar
const SLAM := 0.05  # the released arm reaches the upright stop this fast: three drawn frames at 60 fps
const HOP_PX := 2.0  # the frame hops this high on release
const HOP_T := 0.12
const HOP_LEAD := 0.015  # the hop curve starts this far in, so the stop frame itself is lifted
const CHOCK_T := 0.5  # the chocks go in over this long when it sets up
# Tower
const SWAY_DEG := 1.2  # the rolling tower sways this far either side
const SWAY_PER_U := 0.9  # radians of sway phase per unit rolled
const RAMP_DROP := 0.6  # the ramp falls from stowed (0) to flat (90) in this time


## Which of `frames` wheel frames shows after `rolled` units of travel by a wheel of radius `wheel_r`: one frame per 2 pi r / frames.
## Wraps; standing still never changes it. Rolling backwards turns it back.
static func wheel_frame(rolled: float, wheel_r: float, frames: int) -> int:
	if frames <= 1 or wheel_r <= 0.0:
		return 0
	var per := TAU * wheel_r / float(frames)
	return posmod(int(floorf(rolled / per)), frames)


## The ram log's swing in degrees: 0 at rest, -SWING_BACK at the top of the wind-up (STRIKE before the blow), back to 0 at the
## blow. t_to_blow is the time until the next blow (INF when none is coming), t_since_blow the time since the last (INF when none).
static func ram_log(t_to_blow: float, t_since_blow: float) -> float:
	if t_to_blow >= 0.0 and t_to_blow < WIND_UP + STRIKE:
		if t_to_blow >= STRIKE:
			var u := clampf((WIND_UP + STRIKE - t_to_blow) / WIND_UP, 0.0, 1.0)
			return -SWING_BACK * _smooth(u)
		return -SWING_BACK * (t_to_blow / STRIKE)
	if t_since_blow >= 0.0 and t_since_blow < SETTLE:
		return -SWING_BACK * 0.25 * sin(PI * t_since_blow / SETTLE)  # the rope's recoil, one soft rock
	return 0.0


## How far the carriage is shoved back by a blow, in px: JOLT_PX at the blow, none after SETTLE.
static func ram_jolt(t_since_blow: float) -> float:
	if t_since_blow < 0.0 or t_since_blow >= SETTLE:
		return 0.0
	return JOLT_PX * (1.0 - t_since_blow / SETTLE)


## The catapult arm while it reloads, in degrees (0 up at the crossbar, ARM_COCKED fully winched). t is the time since the last
## throw, reload the reload time. RATCHET_STEPS plateaus: the arm holds at each click and moves between them over STEP_MOVE.
static func winch(t: float, reload: float) -> float:
	if t <= 0.0 or reload <= 0.0:
		return 0.0
	var steps := RATCHET_STEPS
	var interval := reload / float(steps)
	var k := mini(int(floorf(t / interval)), steps - 1)
	var level := ARM_COCKED * float(k) / float(steps - 1)
	if k == 0:
		return level
	var prev := ARM_COCKED * float(k - 1) / float(steps - 1)
	var move := minf(STEP_MOVE, interval * 0.5)
	var into := t - float(k) * interval
	if into >= move:
		return level
	return lerpf(prev, level, _smooth(into / move))


## The throw: {arm, hop}. The released arm goes from cocked to the upright stop in SLAM (3 drawn frames at 60 fps, linearly: it is let go, not eased) and stays there until the winch
## starts; the frame hops HOP_PX for HOP_T (a half sine, px up) starting on the frame the arm hits the stop.
static func throw(t_since_release: float) -> Dictionary:
	var t := t_since_release
	if t < 0.0:
		return {"arm": ARM_COCKED, "hop": 0.0}
	var arm := 0.0
	if t < SLAM:
		arm = ARM_COCKED * (1.0 - t / SLAM)
	var hop := 0.0
	var h := t - SLAM
	if h >= 0.0 and h < HOP_T:
		hop = HOP_PX * sin(PI * (h + HOP_LEAD) / (HOP_T + HOP_LEAD))  # already on its way up on the frame the arm hits the stop
	return {"arm": arm, "hop": hop}


## The chocks going in as the catapult sets up: 0 (out) to 1 (set) over CHOCK_T.
static func chocks(t_since_set: float) -> float:
	return clampf(t_since_set / CHOCK_T, 0.0, 1.0)


## The tower's sway in degrees: it depends only on the distance rolled, so a standing tower is still.
static func sway(rolled: float) -> float:
	return SWAY_DEG * sin(rolled * SWAY_PER_U)


## The ramp's fall in degrees: 0 stowed to 90 flat over RAMP_DROP, ease-in (it falls faster and faster).
static func ramp(t_since_dock: float) -> float:
	var u := clampf(t_since_dock / RAMP_DROP, 0.0, 1.0)
	return 90.0 * u * u


## True on the one step in which the ramp lands (t_prev before RAMP_DROP, t_now at or after it).
static func ramp_thud(t_prev: float, t_now: float) -> bool:
	return t_prev < RAMP_DROP and t_now >= RAMP_DROP


static func _smooth(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


# --- the crews (Crusade War 4 C2) ----------------------------------------------------------------------------------------------

const LOAD_T := 2.0  # the loader's clip runs this long; the stone is in his hands through it and the arm turns loaded when it ends
const LOAD_LIFT := 0.6  # from this phase of his clip on the stone goes up out of his hands and into the cup (the catapult draws it then, over the arm)
const LIFT_PX := 9.0  # how far over the straight way it goes: clear of the cup's rim
const RAMP_FRAMES := 6  # the ramp strip: raised, falling x4, down
const LANE_RATE := 0.35  # an engine bears over to its lane at most this far for each unit it rolls
const CREW_SPOT := 0.9  # how far (ground units) the crews stand off an engine's centre line
const HAUL_BACK := 1.1  # and how far behind the engine the rope and the winch hands stand (every spot is within 1.4 of it: a crew keeps within CREW_NEAR 2.5 while it walks)


## The ram's swing-rope haulers' clip phase (0..1) for the wind-up: 0 when the wind-up starts, 1 at the blow; -1 when no blow is within WIND_UP + STRIKE.
## It is the same curve the log follows, so the haul and the log read as one pull.
static func ram_haul_phase(t_to_blow: float) -> float:
	if t_to_blow < 0.0 or t_to_blow >= WIND_UP + STRIKE:
		return -1.0
	return clampf((WIND_UP + STRIKE - t_to_blow) / (WIND_UP + STRIKE), 0.0, 1.0)


## The winch crew's clip phase for the reload: one pull per ratchet click (0 at the start of the click's interval, 1 as the next begins); -1 once the arm is fully winched.
static func winch_phase(t: float, reload: float) -> float:
	if t <= 0.0 or reload <= 0.0 or t >= reload * float(RATCHET_STEPS - 1) / float(RATCHET_STEPS):
		return -1.0
	var interval := reload / float(RATCHET_STEPS)
	return fposmod(t, interval) / interval


## The loader's clip phase (0..1) over the last LOAD_T before the clip ends, -1 outside it. `t_to_end` is the time until the clip ends (the arm turns loaded then).
static func load_phase(t_to_end: float) -> float:
	if t_to_end <= 0.0 or t_to_end >= LOAD_T:
		return -1.0
	return 1.0 - t_to_end / LOAD_T


## The strip frame of the tower's ramp (0 raised over the doorway .. 5 down) for the time since it docked (negative: not docked). It never decreases: 0 until the ramp starts
## to fall, the four falling frames over RAMP_DROP by the angle it has reached, then 5 from the end of RAMP_DROP on (the frame the thud lands on).
static func ramp_frame(t_since_dock: float) -> int:
	if t_since_dock <= 0.0:
		return 0
	if t_since_dock >= RAMP_DROP:
		return RAMP_FRAMES - 1
	return clampi(1 + int(ramp(t_since_dock) / 90.0 * float(RAMP_FRAMES - 2)), 1, RAMP_FRAMES - 2)


## Where the loader's two hands hold the stone, in px from his feet (x for a figure facing right, mirror it for left), by the load clip's frame `frame` of `n`. The clip bends to
## the stone, lifts it and carries it: the table is read off the drawn frames (south-east, north-east for a back view).
const STONE_HANDS_FRONT := [Vector2(3, -9), Vector2(4, -9), Vector2(1, -6), Vector2(3, -8), Vector2(4, -9)]
const STONE_HANDS_BACK := [Vector2(2, -8), Vector2(3, -8), Vector2(0, -5), Vector2(2, -7), Vector2(3, -8)]
## The same of the sharper footman (PeopleArt.in_hd), at the size he is drawn: he takes the stone off the ground, lifts it to his chest, and from LOAD_LIFT on his arms are out and empty.
const STONE_HANDS_FRONT_HD := [Vector2(3.5, -2.5), Vector2(3, -5), Vector2(3, -9.5), Vector2(5, -8), Vector2(5, -8)]
const STONE_HANDS_BACK_HD := [Vector2(5.5, -4.5), Vector2(4.5, -4.5), Vector2(3.5, -12.5), Vector2(7, -9), Vector2(8, -10.5)]


static func stone_hands(back: bool) -> Array:
	if PeopleArt.in_hd("crusader_footman"):
		return STONE_HANDS_BACK_HD if back else STONE_HANDS_FRONT_HD
	return STONE_HANDS_BACK if back else STONE_HANDS_FRONT


static func stone_hand(frame: int, n: int, back: bool) -> Vector2:
	var table := stone_hands(back)
	return table[clampi(frame * table.size() / maxi(n, 1), 0, table.size() - 1)]


## Where a crew figure's hands are from his feet in screen px, facing right (the footman's push, haul and load clips, measured on the atlas; mirror x for a figure facing left):
## the push and haul clips' mean, the load clip's stone is placed by stone_hand.
const HAND_PUSH := Vector2(9.0, -7.0)
const HAND_HAUL := Vector2(8.0, -9.0)
## How far a figure's hands may be from the machine's body, in screen px, and still count as on it.
const HAND_TOUCH := 2.0


## The hands' screen offset from a crew figure's feet for `kind` (&"push", &"haul"), facing right (`left` false) or left.
static func hand_px(kind: StringName, left: bool) -> Vector2:
	var h := HAND_HAUL if kind == &"haul" else HAND_PUSH
	if kind == &"load":
		h = stone_hands(false).back()  # the clip's last frame: the stone on its way into the cup
	return Vector2(-h.x if left else h.x, h.y)


## Where the `k`th of `n` crew stand, as a ground offset from the engine, for `heading` (the unit ground direction it rolls). `kind`: &"ram" (all but the last two push
## from both sides, the last two haul the swing rope behind), &"tower" (all push from behind), &"catapult" (the last loads at the cup's side, the rest work the winch behind).
static func crew_offset(kind: StringName, k: int, n: int, heading: Vector2) -> Vector2:
	var h := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
	var side := Vector2(-h.y, h.x)
	match kind:
		&"ram":
			var haulers := mini(2, maxi(n - 2, 0)) if n > 2 else 0
			if k >= n - haulers:
				var j := k - (n - haulers)
				return -h * HAUL_BACK + side * (0.3 if j == 0 else -0.3) - h * 0.25 * float(j)
			var pushers := maxi(n - haulers, 1)
			var row := k / 2
			var rows := maxi(int(ceil(float(pushers) / 2.0)), 1)
			var along := (float(rows - 1) * 0.5 - float(row)) * 0.7
			return h * along + side * (CREW_SPOT if k % 2 == 0 else -CREW_SPOT)
		&"tower":
			var spread := (float(k) - float(n - 1) * 0.5) * 0.5
			return -h * 1.1 + side * spread
		&"catapult":
			if k == n - 1 and n > 1:
				return h * 0.1 + side * CREW_SPOT
			var m := maxi(n - 1, 1)
			return -h * HAUL_BACK + side * (float(k) - float(m - 1) * 0.5) * 0.6
	return Vector2.ZERO


## How far beside its road an engine rolls (ground y) after `rolled` more units on the way to its lane: it bears over as it goes. `left` is the road still before it when it must end on the road itself.
static func bear(aside: float, lane: float, rolled: float, left := INF) -> float:
	var out := move_toward(aside, lane, LANE_RATE * rolled)
	return out if left == INF else clampf(out, -left * LANE_RATE, left * LANE_RATE)
