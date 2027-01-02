class_name WarSound
extends Node
## The Crusade's sound (Crusade War Task 11; the battle's own sounds since docs/superpowers/specs/2027-01-01-battle-sound.md; look and listen only, the battle never reads it): the director's `cue`
## signal mapped to catalog cues, one each, and the field as it is heard from where the camera stands (WarEar: the single blows, the roar, the beds).
## Horns tell the great moments, Halcyon's low and dark, ours clear. No marching drum or march loop (the user disliked the soldiers' march; removed in 836ad53a).
## Silent on the bench.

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
	MARCH: [&"war_horn_host", 0.0],
	KNIGHTS: [&"war_horn_wave", 1.0],
	BEARER: [&"msn_standard", 0.0],
	CHANT: [&"msn_chant", -9.0],
	RAM: [&"war_ram", 0.0],
	DISMAY: [&"msn_dismay", 0.0],
	WIN: [&"war_win", 0.0],
	HORN: [&"war_horn_wave", 0.0],
	CHAMPION: [&"war_horn_champion", 0.0],
	GATE_BREAK: [&"war_gate_break", 0.0],
	ROUT: [&"war_rout", 0.0],
	CAST: [&"sol_rally", 0.0],
	LOSE: [&"war_lose", 0.0],
	PULSE: [&"msn_chant", -14.0],
	HERALD: [&"war_horn_wave", 0.0],
	PROPHET: [&"war_horn_ours", 0.0],
	LINE_BREAKS: [&"msn_dismay", -2.0],
	NAMED_FALLS: [&"msn_standard", -3.0],
	COMMANDER_HORN: [&"war_horn_host", 2.0],
	TOWER_LEAVES: [&"war_arm", -2.0],
	TOWER_DOCKS: [&"war_tower_dock", 0.0],
	UNBAR: [&"war_unbar", -3.0],
	CATAPULT_THROW: [&"war_throw", 0.0],
	STONE_LANDS: [&"war_stone", 0.0],
	RIDERS_HORN: [&"war_horn_wave", 1.0],
	RIDERS_HOOVES: [&"war_ride_by", 0.0],
	WORKS_KNOCK: [&"war_mallet", 0.0],
	FIRE_ARROW: [&"war_fire_arrow", 0.0],
	OIL_LIT: [&"fire_catch", 0.0],
	BRIDGE_PLANK: [&"war_mallet", 1.0],
	BRIDGE_STANDS: [&"msn_standard", -2.0],
	BRIDGE_BREAKS: [&"war_bridge_break", 0.0],
	RATCHET: [&"war_winch", 0.0],
	ARM_SLAM: [&"war_arm", 0.0],
	RAMP_THUD: [&"war_tower_ramp", 0.0],
}
## Crusade War 4 (D3): a builder's blow on a work (a knock, quiet), a fire arrow loosed from the wall, the oil taking the flame. One-shots only.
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
## Crusade War 4 (B3): a plank laid (a quiet knock), the bridge standing (one low standard note), the bridge breaking (timber collapsing). One-shots, no loop.
const BRIDGE_PLANK := &"bridge_plank"
const BRIDGE_STANDS := &"bridge_stands"
const BRIDGE_BREAKS := &"bridge_breaks"
const CW2 := [TOWER_LEAVES, TOWER_DOCKS, UNBAR, CATAPULT_THROW, STONE_LANDS, RIDERS_HORN, RIDERS_HOOVES]
## Crusade War 4 (C2), one-shots again, never a loop: a ratchet click as the catapult's arm is winched (six per reload), the arm's slam on the crossbar, the tower's ramp
## falling flat. The log's strike is RAM (the gate blow's knock), which the swing is timed to. A moment with no cue of its own stays quiet.
const RATCHET := &"ratchet"
const ARM_SLAM := &"arm_slam"
const RAMP_THUD := &"ramp_thud"
const CW4_ENGINES := [RATCHET, ARM_SLAM, RAMP_THUD]

## What leaves the ears of a man beside it dull for a moment (WarMan).
const STUNS := [STONE_LANDS, GATE_BREAK, BRIDGE_BREAKS]

var ear: WarEar
var _dref: WeakRef
var _ctx: FxContext
## Every cue played so far, newest last ([kind, cue]); kept so a test can tell what sounded.
var heard: Array = []


func setup(d: CrusadeDirector, ctx: FxContext) -> WarSound:
	name = "WarSound"
	_dref = weakref(d)
	_ctx = ctx
	d.cue.connect(_on_cue)
	if d.crowd != null and is_instance_valid(d.crowd._field):
		d.crowd._field.enemy_killed.connect(_on_killed)
	if d.shots != null:
		d.shots.loosed = _on_loosed
	ear = WarEar.new().setup(d, _play)
	add_child(ear)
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
	if STUNS.has(kind):
		ear.struck(at)


## One of either host fell to a blade or an arrow (a power's dead have the power's own sound).
func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	var p := e as Person
	if kind == &"frenzy" and p != null and p.side != 0:
		ear.fell(p.ground_pos, p.side)


func _on_loosed(from: Vector2, to: Vector2, kind: int, seconds: float) -> void:
	ear.loosed(from, to, kind == WarShots.Kind.BOLT, seconds)


func _play(cue: StringName, at: Vector2, db: float) -> void:
	if _ctx == null or _ctx.sfx == null or not Sfx.CATALOG.has(cue):
		return
	var p := _ctx.play(cue, at, db) as AudioStreamPlayer2D
	if p != null and p.bus == Sfx.BUS and ear != null and ear.man.ears > 0.0:
		p.bus = WarMan.BUS  # (horns and engines are as dull to him as the rest)
