class_name WarLastCharge
extends RefCounted
## Crusade War, the climax (2026-12-28; it replaces the fixed hour of CW-P14 and the floor of CW-P21): when Halcyon's third wave, the knights and the Champion, is called, when it sets out, and when its
## strike opens the lock on his spirit (WarMorale.lock). Pure: no node, no random number. The director tells it the clock, the spirit and what the knights do; it answers with words.

## The wave is called at this spirit or less, but no sooner than CALL_AFTER_SECOND after the second wave; at HORN_BY the clock calls it.
const CALL_SPIRIT := 60.0
const CALL_AFTER_SECOND := 8.0
const HORN_BY := 160.0
## Called by the spirit it sets out SET_OUT_IN later, called by the clock at OUT_BY.
const SET_OUT_IN := 3.0
const OUT_BY := 168.0
## A strike: so many knights fight, or stand within STRIKE_NEAR of one of ours.
const STRIKE_MEN := 3
const STRIKE_NEAR := 2.5
## The charge is spent when this share of the knights is dead, fled or turned; and the lock opens OPEN_BY after they set out whatever became of them.
const SPENT_SHARE := 2.0 / 3.0
const OPEN_BY := 55.0

## The director's cue at the strike that opens the lock (GreatMoment).
const STRIKE := &"strike"

enum State { WAITING, CALLED, RIDING, OPEN }

var state := State.WAITING
## The seconds of the battle at which each thing happened (-1: not yet).
var called_at := -1.0
var out_at := -1.0
var open_at := -1.0
## What opened the lock: "strike", "spent" or "late".
var how := ""
var _second_at := 0.0
var _out_due := 0.0


## `second_at`: when the second wave sets out.
func setup(second_at: float) -> WarLastCharge:
	_second_at = second_at
	return self


## The earliest moment the spirit can call them.
func earliest() -> float:
	return _second_at + CALL_AFTER_SECOND


## The clock and Halcyon's spirit now: &"called" when the wave is called and &"out" when it sets out, each told once, else &"".
func step(elapsed: float, spirit: float) -> StringName:
	match state:
		State.WAITING:
			var low := spirit <= CALL_SPIRIT and elapsed >= earliest()
			if low or elapsed >= HORN_BY:
				state = State.CALLED
				called_at = elapsed
				_out_due = elapsed + SET_OUT_IN if low else maxf(OUT_BY, elapsed)
				return &"called"
		State.CALLED:
			if elapsed >= _out_due:
				state = State.RIDING
				out_at = elapsed
				return &"out"
	return &""


## The seconds until the called wave sets out (0 once it has, and before the call).
func out_in(elapsed: float) -> float:
	return maxf(_out_due - elapsed, 0.0) if state == State.CALLED else 0.0


## Whether the lock may open now, true once and only after they set out: `touching` knights fight or stand by our men, `able` of all `all` neither fell, fled nor turned. (A host with no knights has no
## charge to wait for.)
func look(elapsed: float, touching: int, able: int, all: int) -> bool:
	if state != State.RIDING:
		return false
	if touching >= STRIKE_MEN:
		how = "strike"
	elif float(all - able) >= SPENT_SHARE * float(all) - 0.0001:
		how = "spent"
	elif elapsed - out_at >= OPEN_BY - 0.0001:
		how = "late"
	else:
		return false
	state = State.OPEN
	open_at = elapsed
	return true
