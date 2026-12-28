class_name WarPace
extends RefCounted
## Crusade War 3 (spec 3.1, CW3-1, CW3-2): every speed the War Field uses, in units a second, in one place. Pure: no node, no RNG. The march speeds of CW2 stay (they set the
## battle's clock); the charge and every figure's catch-up come down so nobody outruns his block. WarSquad and WarBattalion read it for the lead's pace, and WarSquad sets each
## figure's `Person.speed_cap` from it at every look.

## A foot lead on CHARGE keeps the march speed until it is within this of its point, then goes at CHARGE_MULT of it.
const CHARGE_STRETCH := 6.0
const CHARGE_MULT := 1.2
## A mounted lead (knights, riders, the Champion) gallops on CHARGE, the whole way.
const GALLOP_MULT := 1.6
## A figure going to its slot goes at most DRESS_CAP times its lead's speed now (never under DRESS_MIN, so a standing block still dresses).
const DRESS_CAP := 1.15
const DRESS_MIN := 0.5
## A figure fighting goes at most CONTACT_CAP times its squad's march speed.
const CONTACT_CAP := 1.0
## A crew goes to its engine at most CREW_CAP times the engine's speed, or at its own walk when further than CREW_FAR from it.
const CREW_CAP := 1.25
const CREW_FAR := 3.0
## A routed squad's figures run at most ROUT_MULT times the squad's march speed.
const ROUT_MULT := 1.3


## Test-only: true puts CW2's charge back (a foot lead charges at Person.PANIC_SPEED times its walk, and no figure is capped), so the speed audit can be shown to fail on the bug it guards.
static var cw2_charge := false


## The speed a foot lead makes on the march: DummyEnemy.WALK_SPEED x the slowest figure's pace x the pace share while figures straggle x MARCH_STEP.
static func march_speed(slowest_pace: float, pace_scale: float) -> float:
	return DummyEnemy.WALK_SPEED * slowest_pace * pace_scale * WarSquad.MARCH_STEP


## The speed a mounted lead makes on a charge.
static func gallop_speed(slowest_pace: float, pace_scale: float) -> float:
	return DummyEnemy.WALK_SPEED * slowest_pace * pace_scale * GALLOP_MULT


## The speed of a mounted body on the road of the last charge (WarSquad.ride_on): the gallop, whatever straggles, so that whoever leads it and whoever follows go at one pace.
static func ride_speed(slowest_pace: float) -> float:
	return gallop_speed(slowest_pace, 1.0)


## The lead's speed now for an order (a WarSquad.Order) `to_target` from the point it goes to. A march is the steady pace; a foot charge keeps it until CHARGE_STRETCH from the
## point, then goes CHARGE_MULT faster; a mounted charge gallops throughout. Every other order does not move the lead by pace (0).
static func lead_speed(slowest_pace: float, pace_scale: float, order: int, mounted: bool, to_target: float) -> float:
	if order == WarSquad.Order.MARCH:
		return march_speed(slowest_pace, pace_scale)
	if order == WarSquad.Order.CHARGE:
		if mounted:
			return gallop_speed(slowest_pace, pace_scale)
		if cw2_charge:
			return DummyEnemy.WALK_SPEED * slowest_pace * pace_scale * Person.PANIC_SPEED
		var v := march_speed(slowest_pace, pace_scale)
		return v * CHARGE_MULT if to_target <= CHARGE_STRETCH else v
	return 0.0


## The fastest a figure goes to its slot while his lead goes `lead_now`; a lead that stands (under STANDING) lets him dress at DRESS_CAP times the squad's march speed `march` instead (a halted
## block closes its ranks at the pace it marched, not at a crawl), never under DRESS_MIN.
const STANDING := 0.05
## A figure behind his slot may go faster, by CLOSE_GAIN of his lead's speed per unit he is behind (up to CLOSE_MAX units), so a straggler closes a gap while the block still marches.
const CLOSE_GAIN := 0.25
const CLOSE_MAX := 2.0
static func dress_cap(lead_now: float, march := 0.0, behind := 0.0) -> float:
	if cw2_charge:
		return INF
	if lead_now < STANDING:  # (a standing block closes at the march pace: no extra for the ones behind)
		return maxf(DRESS_MIN, DRESS_CAP * maxf(lead_now, march))
	return maxf(DRESS_MIN, (DRESS_CAP + CLOSE_GAIN * clampf(behind, 0.0, CLOSE_MAX)) * lead_now)


## The fastest a figure goes in contact (a fight), for a squad that marches at `march`.
static func contact_cap(march: float) -> float:
	if cw2_charge:
		return INF
	return CONTACT_CAP * march


## The fastest a crew figure goes: his own walk when he is further than CREW_FAR from the engine, else CREW_CAP times the engine's speed (never under DRESS_MIN, so a crew beside a
## stopped engine still takes its places).
static func crew_cap(engine_speed: float, own_walk: float, dist: float) -> float:
	if dist > CREW_FAR:
		return own_walk
	return maxf(DRESS_MIN, CREW_CAP * engine_speed)


## The fastest a routed figure runs, for a squad that marches at `march`.
static func rout_speed(march: float) -> float:
	return ROUT_MULT * march
