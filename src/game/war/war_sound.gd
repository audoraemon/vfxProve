class_name WarSound
extends Node
const BPX170 := preload("res://src/core/bench_prof.gd")
## The Crusade's sound (Crusade War Task 11; look and listen only, the battle never reads it): the director's `cue` signal mapped to
## existing catalog cues (Sfx.CATALOG; no new sound file, so nothing here brings a licence of its own), plus one melee bed.
## The march starts with a fanfare, the knights' charge thunders in from the flank, a bearer's fall rings, a priest's chant is heard
## where his ring lies (quiet), the ram's strike knocks, our morale warning is dismay, the win is a cheer. The melee bed is ONE voice
## (`msn_mob`) at the middle of the fighting, replayed more often and louder the more figures are engaged -- never one per figure.
## No marching drum or march loop (the user disliked the soldiers' march; removed in 836ad53a): the fanfare is a horn once.
## Its own random numbers; silent on the bench.

const MARCH := &"march"
const KNIGHTS := &"knights"
const BEARER := &"bearer"
const CHANT := &"chant"
const RAM := &"ram"
const DISMAY := &"dismay"
const WIN := &"win"
## Polish lane M's moments: the wave's horn, the Champion's entrance, the gate giving way, a squad's rout cry, the militia's cheer when the god casts,
## the loss, a priest ring's chant pulse (quiet), the herald's trumpet and our Prophet's answer.
const HORN := &"horn"
const CHAMPION := &"champion"
const GATE_BREAK := &"gate_break"
const ROUT := &"rout"
const CAST := &"cast"
const LOSE := &"lose"
const PULSE := &"pulse"
const HERALD := &"herald"
const PROPHET := &"prophet"
## Crusade War 3 (CW3-7): a member of our line breaks (an existing one-shot, the dismay of the militia).
const LINE_BREAKS := &"line_breaks"
## A named veteran falls (one low standard-bearer note) and the Zealot's horns for his early wave (the town horn, louder than the plain one). Both existing one-shots.
const NAMED_FALLS := &"named_falls"
const COMMANDER_HORN := &"commander_horn"

## Task 11's seven kinds (each has at least two takes to vary).
const TASK_11 := [MARCH, KNIGHTS, BEARER, CHANT, RAM, DISMAY, WIN]
## cue kind -> [catalog cue, dB over the cue's own level].
const CUES := {
	MARCH: [&"msn_fanfare", 0.0],
	KNIGHTS: [&"msn_knights", 0.0],
	BEARER: [&"msn_standard", 0.0],
	CHANT: [&"msn_chant", -9.0],
	RAM: [&"msn_knock", 0.0],
	DISMAY: [&"msn_dismay", 0.0],
	WIN: [&"msn_cheer", 0.0],
	HORN: [&"town_horn", 0.0],
	CHAMPION: [&"msn_fanfare", 2.0],
	GATE_BREAK: [&"collapse_timber", 2.0],
	ROUT: [&"cit_shout", 6.0],
	CAST: [&"sol_rally", 0.0],
	LOSE: [&"msn_dismay", 2.0],
	PULSE: [&"msn_chant", -14.0],
	HERALD: [&"town_horn", 0.0],
	PROPHET: [&"sol_order", 0.0],
	LINE_BREAKS: [&"msn_dismay", -2.0],
	NAMED_FALLS: [&"msn_standard", -3.0],
	COMMANDER_HORN: [&"town_horn", 3.0],
	TOWER_LEAVES: [&"giant_step", -6.0],
	TOWER_DOCKS: [&"collapse_timber", 2.0],
	UNBAR: [&"cg_shut", -3.0],
	CATAPULT_THROW: [&"jg_windup", -4.0],
	STONE_LANDS: [&"collapse_stone", 1.0],
	RIDERS_HORN: [&"town_horn", 2.0],
	RIDERS_HOOVES: [&"msn_knights", 0.0],
	WORKS_KNOCK: [&"rubble_knock", -5.0],
	FIRE_ARROW: [&"msn_bolt", -2.0],
	OIL_LIT: [&"fire_catch", 0.0],
	BRIDGE_PLANK: [&"msn_knock", -9.0],
	BRIDGE_STANDS: [&"msn_standard", -2.0],
	BRIDGE_BREAKS: [&"collapse_timber", 2.0],
	RATCHET: [&"cg_clang", -12.0],
	ARM_SLAM: [&"collapse_timber", -6.0],
	RAMP_THUD: [&"collapse_timber", -1.0],
}
## Crusade War 4 (D3): a builder's blow on a work (a knock, quiet), a fire arrow loosed from the wall, the oil taking the flame. Existing one-shots only.
const WORKS_KNOCK := &"works_knock"
const FIRE_ARROW := &"fire_arrow"
const OIL_LIT := &"oil_lit"
const CW4 := [WORKS_KNOCK, FIRE_ARROW, OIL_LIT]
## Crusade War 2's tools (one-shots only: no loop, no drum, no rolling bed for the engines): the tower leaves camp, docks on the wall, the load unbars
## the gate, the catapult throws, the stone lands, the riders' horn at the telegraph and their hooves once at the charge.
const TOWER_LEAVES := &"tower_leaves"
const TOWER_DOCKS := &"tower_docks"
const UNBAR := &"unbar"
const CATAPULT_THROW := &"catapult_throw"
const STONE_LANDS := &"stone_lands"
const RIDERS_HORN := &"riders_horn"
const RIDERS_HOOVES := &"riders_hooves"
## Crusade War 4 (B3): a plank laid (a quiet knock), the bridge standing (one low standard note), the bridge breaking (timber collapsing). Existing one-shots, no loop.
const BRIDGE_PLANK := &"bridge_plank"
const BRIDGE_STANDS := &"bridge_stands"
const BRIDGE_BREAKS := &"bridge_breaks"
const CW2 := [TOWER_LEAVES, TOWER_DOCKS, UNBAR, CATAPULT_THROW, STONE_LANDS, RIDERS_HORN, RIDERS_HOOVES]
## Crusade War 4 (C2), existing one-shots again, never a loop: a ratchet click as the catapult's arm is winched (six per reload), the arm's slam on the crossbar, the tower's ramp
## falling flat. The log's strike is RAM (the gate blow's knock), which the swing is timed to. A moment with no cue of its own stays quiet.
const RATCHET := &"ratchet"
const ARM_SLAM := &"arm_slam"
const RAMP_THUD := &"ramp_thud"
const CW4_ENGINES := [RATCHET, ARM_SLAM, RAMP_THUD]
const MOB := &"msn_mob"
## The melee bed: nothing under MOB_MIN engaged; from MOB_GAP.y seconds apart and MOB_LOW dB at MOB_MIN up to MOB_GAP.x and MOB_HIGH at MOB_FULL.
const MOB_MIN := 3
const MOB_FULL := 40
const MOB_GAP := Vector2(1.5, 5.0)
const MOB_LOW := -14.0
const MOB_HIGH := -2.0
## How often the engaged figures are counted (seconds).
const COUNT_EVERY := 0.5

var _dref: WeakRef
var _ctx: FxContext
var _rng := RandomNumberGenerator.new()
var _mob_in := 0.0
var _count_in := 0.0
var _engaged := 0
var _where := Vector2.INF
## Every cue played so far, newest last ([kind or "mob", cue]); kept so a test can tell what sounded.
var heard: Array = []


func setup(d: CrusadeDirector, ctx: FxContext) -> WarSound:
	name = "WarSound"
	_dref = weakref(d)
	_ctx = ctx
	_rng.seed = 0x3A7C5
	d.cue.connect(_on_cue)
	return self


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


func _on_cue(kind: StringName, at: Vector2) -> void:
	var d := _director()
	if d == null or d.benching or not CUES.has(kind) or at == Vector2.INF:
		return
	var row: Array = CUES[kind]
	heard.append([kind, row[0]])
	_play(row[0], at, float(row[1]))


## The bed's gap and level for `n` figures engaged: [gap seconds, dB], or an empty array under MOB_MIN.
static func bed(n: int) -> Array:
	if n < MOB_MIN:
		return []
	var k := clampf(float(n - MOB_MIN) / float(MOB_FULL - MOB_MIN), 0.0, 1.0)
	return [lerpf(MOB_GAP.y, MOB_GAP.x, k), lerpf(MOB_LOW, MOB_HIGH, k)]


func _process(delta: float) -> void:
	var t__ := BPX170.begin()
	_process__raw(delta)
	BPX170.add(&"p:war_sound", t__)


func _process__raw(delta: float) -> void:
	var d := _director()
	if d == null or d.benching or d.phase != CrusadeDirector.Phase.BATTLE:
		return
	_count_in -= delta
	if _count_in <= 0.0:
		_count_in = COUNT_EVERY
		var m := d.engaged()
		_engaged = int(m.n)
		_where = m.at
	var row := bed(_engaged)
	if row.is_empty() or _where == Vector2.INF:
		_mob_in = 0.0
		return
	_mob_in -= delta
	if _mob_in <= 0.0:
		_mob_in = float(row[0]) * _rng.randf_range(0.8, 1.2)
		heard.append([&"mob", MOB])
		_play(MOB, _where, float(row[1]))


func _play(cue: StringName, at: Vector2, db: float) -> void:
	if _ctx == null or _ctx.sfx == null or not Sfx.CATALOG.has(cue):
		return
	_ctx.play(cue, at, db)
