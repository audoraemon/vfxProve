class_name CubeChant
extends RefCounted
## How the kneeling believers move (first review, 2026-12-24; look only): the chant goes round the ring as a wave. Each believer in turn rises,
## lifts their face and a hand to the tree, kneels again and bows until the wave comes back. While the Lantern stone burns they cower over their
## knees; at every quarter of the growth, and when the tree ripens, the whole ring rises at once. The paintings are the people's own `pray` and
## `lookup` clips (PeopleArt), played as this file says instead of once.

const PRAY := 9
const LOOKUP := 11
## One round of the wave (seconds); the next seat is one seat's share of it behind.
const ROUND := 8.0
## The parts of a round: rising, looking up, kneeling; the rest of it bows.
const RISE := 0.7
const GAZE := 1.8
const KNEEL := 0.9
## The pray clip's frames: 0 stands, KNEES is down on the knees, the ones after it bow.
const KNEES := 4
const BOW := [4, 5, 6, 7, 7, 6, 5, 4]
const BOW_FPS := 3.5
const COWER_FPS := 5.0
## The believers' own looks, by seat: a priest in gold among robed townsfolk (CubeArt.dress() colours them all).
const LOOKS := ["clergy", "resident_b", "caregiver_b", "craft_b", "merchant_b", "resident_a", "caregiver_b", "resident_b"]

enum Mood { REST, CHANT, COWER, RISEN }


## Seconds into the round at which seat `i` of a ring of `seats` stands now.
static func round_at(i: int, t: float, seats := 8) -> float:
	return fposmod(t - float(i) * (ROUND / float(seats)), ROUND)


## Whether a believer `u` seconds into the round is up off their knees, 0 (down) to 1 (standing).
static func height(u: float) -> float:
	if u < RISE:
		return u / RISE
	if u < RISE + GAZE:
		return 1.0
	if u < RISE + GAZE + KNEEL:
		return 1.0 - (u - RISE - GAZE) / KNEEL
	return 0.0


## The sprite a believer shows: Person.rite_pose's code (frame << 7 | animation << 2 | facing). `u`: seconds into the round; `since`: seconds since
## the mood began (RISEN); `facing`: PeopleArt.Facing; the clips' frame counts there.
static func pose(mood: Mood, u: float, since: float, t: float, facing: int, pray_n: int, look_n: int) -> int:
	var last := maxi(pray_n - 1, 0)
	var anim := PRAY
	var frame := 0
	match mood:
		Mood.CHANT:
			if u < RISE:
				frame = roundi((1.0 - u / RISE) * float(KNEES))
			elif u < RISE + GAZE:
				anim = LOOKUP
				frame = int((u - RISE) / GAZE * float(look_n))
			elif u < RISE + GAZE + KNEEL:
				frame = roundi((u - RISE - GAZE) / KNEEL * float(KNEES))
			else:
				frame = BOW[int((u - RISE - GAZE - KNEEL) * BOW_FPS) % BOW.size()]
		Mood.COWER:
			frame = 6 + int(t * COWER_FPS + u) % 2
		Mood.RISEN:
			if since < RISE:
				frame = roundi((1.0 - since / RISE) * float(KNEES))
			else:
				anim = LOOKUP
				frame = mini(int((since - RISE) / GAZE * float(look_n)), look_n / 2)
		_:
			frame = BOW[int(t * BOW_FPS * 0.4 + u) % BOW.size()]
	var top := last if anim == PRAY else maxi(look_n - 1, 0)
	return clampi(frame, 0, top) << 7 | anim << 2 | facing


## The PeopleArt.Facing of someone at `from` looking at `to` (ground points).
static func facing_to(from: Vector2, to: Vector2) -> int:
	var d := to - from
	var right := d.x - d.y > 0.0
	if d.x + d.y < 0.0:
		return PeopleArt.Facing.NE if right else PeopleArt.Facing.NW
	return PeopleArt.Facing.SE if right else PeopleArt.Facing.SW
