class_name HouseLife
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): show, without numbers, which dwellings and shelters have
## people inside and how many (windows, smoke, doors), and tell each family's story. Town.attach_houses() adds one in the DAY and
## NIGHT looks while `on`, once the crowd has spawned; CURRENT never has one, so it draws exactly as before.
## Task 1 (groundwork): the switches, the constants the tracks share, and the step of the HouseRegistry. Task 4 fills the body:
## it sets each house's Structure.house_* fields and ChimneySmoke.levels every step, and draws the door wedges and dust.

## Off: the DAY and NIGHT houses look as they do today (no registry, no house nodes).
static var on := true
## Off: the routine sends nobody indoors to rest, in every look (spec 3a).
static var rest_indoors := true
## Whether anything moves (timers, sweeps, flickers): off in FLOW, --capture and headless runs, where each state still shows as at t = 0.
static var moving := HouseLife.motion_default()

## The share of home stays spent resting indoors (spec 3a).
const REST_INSIDE := 0.6
## Fear at night (spec 5.6): a danger reaches the lived-in houses within its radius plus FEAR_REACH; their windows go dark for
## FEAR_DARK seconds (hashed per house), then one candle burns for FEAR_CANDLE, then a window more every FEAR_RETURN_STEP.
const FEAR_REACH := 6.0
const FEAR_DARK := Vector2(1.5, 3.0)
const FEAR_CANDLE := 2.0
const FEAR_RETURN_STEP := 0.5
## Seconds a door stands open when someone goes in or comes out.
const DOOR_OPEN := 0.6
## The DAY look's windows, as a share of their night strength.
const DAY_WINDOW := 0.35
## The cathedral glows (all lit, boosted) from this share of its capacity.
const CATHEDRAL_FULL := 0.75
## Seconds between shadows crossing a full house's window, and between a trapped ruin's dust puffs.
const SHADOW_EVERY := Vector2(6.0, 12.0)
const DUST_EVERY := Vector2(1.5, 2.5)
## A house resting people collapses on them: they die or are trapped as in a shelter (spec 3a ruling).
const REST_COLLAPSE_KILLS := true

var registry: HouseRegistry
var town: Town


func setup(reg: HouseRegistry, town_: Town) -> HouseLife:
	registry = reg
	town = town_
	return self


## `moving`'s default: off under --flow-test or --capture, and headless.
static func motion_default() -> bool:
	var args := OS.get_cmdline_user_args()
	return not ("--flow-test" in args or "--capture" in args or DisplayServer.get_name() == "headless")


func _process(delta: float) -> void:
	if registry != null:
		registry.step(delta)
