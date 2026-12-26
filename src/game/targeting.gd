class_name Targeting
extends Node2D
const BPX98 := preload("res://src/core/bench_prof.gd")
## Aiming: which slot is picked, the area it would cover drawn on the ground, and the click or drag that turns
## into a cast. A child of Battlefield.ground_plane, so it draws in ground units and its circles come out as
## the right iso ellipses. It knows nothing about the mouse: Mission hands it ground positions, which is also
## what makes it testable headless. Mind Whisper (v0.08) aims its own way: the press picks a citizen, the release
## the spot they are sent to. Since the order wheel (god/whisper-wheel) the press also opens a wheel of three slices around
## them -- WALK, ATTACK, BURN: a release past the wheel's edge is the old walk; a release on a slice picks the order and the aim
## waits for its target (a spot, a person, a building); the middle keeps the wheel open.

## The player picked another slot.
signal picked(slot: int)

## A drag shorter than this keeps the default direction rather than spinning on a twitch.
const DRAG_MIN := 0.5
const COL_EDGE := Color(1.0, 0.86, 0.35, 0.7)
const COL_INNER := Color(1.0, 0.45, 0.2, 0.8)
const COL_FAINT := Color(1.0, 0.86, 0.35, 0.25)
const COL_BAD := Color(0.9, 0.2, 0.15, 0.7)
## Blight's target outline.
const COL_ROT := Color(0.62, 0.78, 0.4, 0.9)
## Divine Congregation's circle (its fill and its edge) and Madness Bloom's ring.
const COL_DIVINE := Color(1.0, 0.9, 0.6, 0.8)
const COL_DIVINE_FILL := Color(1.0, 0.9, 0.6, 0.1)
const COL_MAD := Color(0.6, 0.15, 0.3, 0.8)
## Divine Schism's other side, and the condemned.
const COL_CRIMSON := Color(1.0, 0.3, 0.25, 0.85)
const COL_CRIMSON_FILL := Color(1.0, 0.3, 0.25, 0.1)
## The order wheel's tints (Mind Whisper): the walk is the preview's gold, the attack the crimson, the burn a flame.
const COL_FLAME := Color(1.0, 0.55, 0.15, 0.9)
const COL_FLAME_FILL := Color(1.0, 0.55, 0.15, 0.14)
## Death's marks (review R1): the bodies a click would take, the guised, and a subject's ENTER order.
const COL_BONE := Color(0.92, 0.9, 0.82, 0.9)
const COL_BONE_FILL := Color(0.92, 0.9, 0.82, 0.16)
## A body's mark (_death_mark()): its ring's radius on the ground, and the skull over the lead -- five rows of five pixels (bit 4 is
## the left column), drawn SKULL_UP px above it on the screen.
const BODY_MARK_R := 0.32
const SKULL := [0b01110, 0b10101, 0b11111, 0b01110, 0b01010]
const SKULL_UP := 18.0
## The wheel's radius on the ground and the hub in its middle that is no slice. The slices' middles lie at these angles on the
## screen (degrees, clockwise from the right, so -90 is straight up), WALK on top; a slice is a third of the wheel (wheel_slice()).
const WHEEL_R := 1.2
const WHEEL_HUB := 0.35
const WHEEL_ORDERS := ["walk", "attack", "burn"]
const WHEEL_ANGLES := [-90.0, 30.0, 150.0]
## Which way a drag power points when the player barely moved the mouse.
const DEFAULT_DIR := Vector2(1, 0)

## What each power covers, taken from the effect's own constants (the comment names them). Milestone 5 may
## repaint these; it must not invent numbers for them.
const AREAS := {
	# SilentDoom.RADIUS; the people it would take are ringed (_draw())
	"doom": {"shape": "circle", "r": 0.8},
	# MindWhisperFx.PICK_R: who the press would whisper to
	"whisper": {"shape": "circle", "r": 0.6},
	# SmiteFx.KILL_R
	"smite": {"shape": "circle", "r": 0.6},
	# EmberFx.REACH; the building it would light is outlined (_draw())
	"ember": {"shape": "circle", "r": 1.0},
	# DeathMarkFx.PICK_R; whom it would mark is ringed (_draw())
	"deathmark": {"shape": "circle", "r": 1.0},
	# NoLeaveFx.RADIUS: the ground nobody may leave
	"noleave": {"shape": "circle", "r": 3.0},
	# The Bell Lies works at the Bell Tower wherever the click lands: the tower is ringed (_draw()); its Call the
	# Guard mode marks where the soldiers are sent (the book's "area")
	"belllies": {"shape": "circle", "r": 0.6},
	# BreathFx.RADIUS: the ground the air goes out of
	"breath": {"shape": "circle", "r": 2.5},
	# EraseFx: the line runs from the press as far as the drag (MIN_LEN..MAX_LEN, "stretch"), CRUSH_W each side; THROW_W
	# ("outer") is how far the spring back throws
	"erase": {"shape": "lane", "length": 10.0, "half": 1.0, "min": 2.0, "stretch": true, "outer": 3.0},
	# EminentFx.LENGTH from the press along the drag, HALF_W each side: the strip it claims
	"eminent": {"shape": "lane", "length": 10.0, "half": 1.0},
	# MagnifyFx.RADIUS
	"magnify": {"shape": "circle", "r": 4.0},
	# RedefineFx.PICK_R; whom it would name is ringed (_draw())
	"redefine": {"shape": "circle", "r": 1.5},
	# BoundFx.PICK_R: whom the first click takes is ringed, then the second, and BoundFx.REACH round the first (_draw())
	"bound": {"shape": "pick", "r": 0.8},
	# DisorderFx.RADIUS: where every choice goes wrong
	"disorder": {"shape": "circle", "r": 5.0},
	# FencedFx.RADIUS: the fence's ring, where its two rules hold
	"fenced": {"shape": "circle", "r": 7.0},
	# CageFx.RADIUS: the ring of bars as it stands, before it closes
	"cage": {"shape": "circle", "r": 12.0},
	# SealedFx.RADIUS: the district written into the ledger
	"sealed": {"shape": "circle", "r": 10.0},
	# Abolition voids a law of the whole night: the mark is only where the click lands
	"abolition": {"shape": "circle", "r": 0.6},
	# SkyliftFx.RADIUS: what it would take is ringed at the first click; then where it is set down ("pick")
	"skylift": {"shape": "pick", "r": 2.5},
	# WindfallFx.LENGTH, SEG * 0.5; centred on the press, like Thornwall
	"windfall": {"shape": "lane", "length": 3.6, "half": 0.3, "centred": true},
	# HellmouthSparkFx.RADIUS
	"hellspark": {"shape": "circle", "r": 1.5},
	# PilgrimRoadFx.LENGTH, HALF: the lane runs from the press along the drag
	"pilgrim": {"shape": "lane", "length": 6.0, "half": 0.6},
	# DoorToTheDeepFx.RADIUS: how far the water reaches
	"deep": {"shape": "circle", "r": 4.0},
	# HoundGateFx: the door is where the click lands; SEEK_R is how far the hounds hunt
	"houndgate": {"shape": "circle", "r": 0.6, "roam": 8.0},
	# AllRoadsLeadHereFx.RADIUS: the district whose roads are bent to the click
	"allroads": {"shape": "circle", "r": 10.0},
	# YesterdaysDoorFx.RADIUS: the district that steps back
	"yesterday": {"shape": "circle", "r": 6.0},
	# FoldedWardFx.HALF: the square folded so its edges meet, centred on the click
	"foldward": {"shape": "square", "half": 3.0},
	# EveryDoorFx: the whole town; the click is only where the door of light stands
	"everydoor": {"shape": "circle", "r": 0.6},
	# TheFarGateFx.RADIUS: whom the door of stars draws
	"fargate": {"shape": "circle", "r": 10.0},
	# DoorsOfTheDeadFx.RADIUS: the district whose doors open
	"deaddoors": {"shape": "circle", "r": DoorsOfTheDeadFx.RADIUS},
	# RING_R: the ring of bodies the click raises; RaiseTheDeadFx.SEEK is how far its zombie hunts (a spirit frightens FRIGHT_R about it)
	"raise": {"shape": "circle", "r": RaiseTheDeadFx.RING_R, "roam": RaiseTheDeadFx.SEEK},
	# GravecallFx.HAUNT_R: where the spirits rise at the first click, then a dashed route to the circle they haunt ("route")
	"gravecall": {"shape": "route", "r": GravecallFx.HAUNT_R},
	# CorpseGuiseFx.MARK_R: the circle the 4 nearest are guised within (each ringed)
	"guise": {"shape": "circle", "r": CorpseGuiseFx.MARK_R},
	# Remains.PICK_R: the body the first click takes (the second is where it walks)
	"walker": {"shape": "circle", "r": Remains.PICK_R},
	# TheGateBelowFx.REACH: how far the pit's arms reach (the pit itself is PIT_R)
	"gatebelow": {"shape": "circle", "r": TheGateBelowFx.REACH},
	# PaleReignFx.RADIUS: the district that goes grey
	"pale": {"shape": "circle", "r": PaleReignFx.RADIUS},
	# PaleSerpentFx.LENGTH, BAND, MIN_LENGTH: the head's glide from the press along the drag, as long as the drag ("follow"),
	# its shadow BAND each side
	# and the loop it turns at the end ("loop": CIRCLE_R, ringed to the drag's left), the head's path round it a kill zone too
	"serpent": {"shape": "lane", "length": PaleSerpentFx.LENGTH, "half": PaleSerpentFx.BAND, "min": PaleSerpentFx.MIN_LENGTH,
		"follow": true, "loop": PaleSerpentFx.CIRCLE_R},
	# GraveTideFx.GIANT_AURA: every grave of the town marked (GraveTideFx.grave_spots()), and the one the giant would rise from
	# -- the nearest the cursor -- ringed as wide as its aura ("graves")
	"gravetide": {"shape": "graves", "r": GraveTideFx.GIANT_AURA},
	# HeavensDoorFx.PULL_R over HALF_ANGLE each side: the half circle before the door, turned with the drag ("aimed")
	# in its eight steps (HeavensDoorFx.DIRS: "snap"); CRUSH_R and SHOCK_R ringed where it lands
	"heavendoor": {"shape": "cone", "r": 16.0, "arc": PI, "aimed": true, "snap": 8, "inner": 3.0, "outer": 7.0},
	# AnathemaFx.RADIUS: the buildings it would mark are outlined (_draw())
	"anathema": {"shape": "circle", "r": 6.0},
	# SacredSanctuaryFx.PICK_R: who would be hypnotized is ringed; then the wall's shape at the second click ("sanctuary")
	"sanctuary": {"shape": "sanctuary", "r": 5.0},
	# SaintFx.PICK_R: whom it would choose is ringed (_draw()); then the wheel
	"saint": {"shape": "circle", "r": 1.0},
	# ClearMindFx.RADIUS
	"clearmind": {"shape": "circle", "r": 5.0},
	# UnseenHourFx.RADIUS
	"unseen": {"shape": "circle", "r": 5.0},
	# The Veil's seven at their light size (VeilRules.SIZES; area() draws the dark one over dark ground, VeilRules.RING). Evernight
	# covers the whole town: the mark is only where the click lands (where its wave starts), as Tempest's.
	"slumber": {"shape": "circle", "r": 1.5},
	"cloak": {"shape": "circle", "r": 2.0},
	"dreamless": {"shape": "circle", "r": 1.0},
	"dread": {"shape": "circle", "r": 6.0},
	"shadowplay": {"shape": "circle", "r": 3.0},
	"swallow": {"shape": "circle", "r": 10.0},
	"evernight": {"shape": "circle", "r": 0.6},
	# CurfewFx.RADIUS
	"curfew": {"shape": "circle", "r": 4.0},
	# EarthshatterFx: the run from the first click toward the second, HALF wide, MAX_LENGTH at most ("path")
	"shatter": {"shape": "path", "half": 1.1, "length": 18.0, "min": 4.0},
	# ScatterStrikeFx.RADIUS: the circle its strikes are thrown into
	"scatter": {"shape": "circle", "r": 6.5},
	# Tempest covers the whole town: the mark is only where the click lands (where the thunder is loudest)
	"tempest": {"shape": "circle", "r": 0.6},
	# Blight.REACH; the structure it would ruin is outlined (_draw())
	"blight": {"shape": "circle", "r": 1.0},
	# WillOWisp.RING (where the drawn stand) and LURE_REACH; who it would draw is ringed (_draw()); its ENTHRALL mode covers ENTHRALL_R
	# and has no roam ring (its book entry's area says "roam": 0)
	"wisp": {"shape": "circle", "r": 1.6, "roam": 6.0},
	# ThornwallFx.THORN_LENGTH, SEG * 0.5; centred on the press
	"thorns": {"shape": "lane", "length": 3.0, "half": 0.3, "centred": true},
	# PestilenceFx.INFECT_R; who it would infect is ringed (_draw())
	"pestilence": {"shape": "circle", "r": 1.2},
	# DiscordFx.DISCORD_R; who it would take is ringed (_draw())
	"discord": {"shape": "circle", "r": 1.2},
	# OathboundFx.PICK_R; who it would bind is ringed; its Hold mode picks them first, then the place ("pick")
	"oath": {"shape": "circle", "r": 1.2},
	# CommandEchoFx.SEED_R; who it would start with is ringed
	"echo": {"shape": "circle", "r": 1.2},
	# TurncoatFx.PICK_R; who it would turn is ringed
	"turncoat": {"shape": "circle", "r": 1.0},
	# ManufacturedHatredFx.GROUP_R
	"hatred": {"shape": "circle", "r": 3.0},
	# RewritePriorityFx.RADIUS
	"priority": {"shape": "circle", "r": 7.0},
	# MobVerdictFx.RADIUS: the judged at the first click, the mob's circle at the second
	"verdict": {"shape": "gather", "r": 7.0},
	# CollectiveDelusionFx.DANGER_R (its All Is Well mode covers RADIUS)
	"delusion": {"shape": "circle", "r": 3.0},
	# Voice of God speaks to the whole town: the mark is only where the click lands (Flee's origin, Gather's place,
	# Judge's target -- ringed in _draw())
	"voice": {"shape": "circle", "r": 0.6},
	# Divine Schism: the middle of the region it divides; its modes cover their own ground (the book's "area")
	"schism": {"shape": "circle", "r": 0.6},
	# MadnessBloomFx.RADIUS; who it would take is ringed (_draw())
	"madness": {"shape": "circle", "r": 1.5},
	# CongregationFx.RADIUS: the place at the first click, the circle at the second; who it would draw is ringed
	"congregation": {"shape": "gather", "r": 7.0},
	# MirrorfoldFx.HALF, MIN_LEN, MAX_LEN: the way in is a lane laid by the drag, the way out the same lane at the click
	# that follows (MirrorfoldFx.exit_for())
	"mirror": {"shape": "lanepick", "half": 0.6, "min": 2.0, "length": 6.0},
	# LINE_LENGTH, LINE_HALF_WIDTH, FISSURE_LENGTH; centred: the line runs half its length each way from the cast
	"heaven": {"shape": "lane", "length": 10.0, "half": 0.7, "fissure": 5.6, "centred": true},
	# PULL_RADIUS, CORE_RADIUS, WANDER_RADIUS
	"tornado": {"shape": "circle", "r": 3.2, "inner": 0.6, "roam": 7.0},
	# CONE_RADIUS, SWEEP_ARC (the dragon is locked to screen down-right, so this cone does not follow the mouse)
	"dragon": {"shape": "cone", "r": 11.0, "arc": 1.0},
	# LENGTH, WIDTH * 0.5
	"tsunami": {"shape": "lane", "length": 6.5, "half": 4.0},
	# RADIUS, KILL_R
	"gravity": {"shape": "circle", "r": 4.5, "inner": 1.5},
	# LENGTH, KILL_HALF_WIDTH
	"laser": {"shape": "lane", "length": 10.0, "half": 2.6},
	# RADIUS
	"orbital": {"shape": "circle", "r": 4.5},
	# RADIUS, VOLCANO_RADIUS
	"cinder": {"shape": "circle", "r": 5.8, "inner": 2.4},
	# RADIUS
	"judgement": {"shape": "circle", "r": 5.2},
	# RADIUS, SPIKE_RADIUS
	"glacial": {"shape": "circle", "r": 5.0, "inner": 4.5},
	# RADIUS: the pillar, and the pit it leaves
	"solaris": {"shape": "circle", "r": 2.2},
	# RADIUS, KILL_CORE
	"nova": {"shape": "circle", "r": 5.0, "inner": 1.2},
}

## Which area numbers an ability level changes (Ruin ability levels): area key -> the table stat that sets it, so the preview and the
## crowd's danger lane follow the level. "NAME*0.5" is half that stat (a lane's half-width from the wall's breadth). Scatter's circle is
## its RADIUS, which no level changes; Wrath of the Sky's mark has no levelled stat.
const AREA_STATS := {
	"smite": {"r": "KILL_R"}, "ember": {"r": "REACH"}, "tornado": {"r": "PULL_RADIUS"}, "dragon": {"arc": "SWEEP_ARC"},
	"tsunami": {"length": "LENGTH", "half": "WIDTH*0.5"}, "cinder": {"r": "RADIUS"}, "solaris": {"r": "RADIUS"},
	"shatter": {"half": "HALF", "length": "MAX_LENGTH"},
	"discord": {"r": "DISCORD_R"}, "madness": {"r": "RADIUS"}, "clearmind": {"r": "RADIUS"}, "anathema": {"r": "RADIUS"},
	"sanctuary": {"r": "PICK_R"},
	"skylift": {"r": "RADIUS"}, "windfall": {"length": "LENGTH"}, "hellspark": {"r": "RADIUS"}, "deep": {"r": "RADIUS"},
	"mirror": {"length": "MAX_LEN"}, "allroads": {"r": "RADIUS"}, "foldward": {"half": "HALF"}, "deaddoors": {"r": "RADIUS"},
	"raise": {"r": "RING_R", "roam": "SEEK"}, "gravecall": {"r": "HAUNT_R"}, "guise": {"r": "MARK_R"},
	"gatebelow": {"r": "REACH"},
	"pestilence": {"r": "INFECT_R"}, "noleave": {"r": "RADIUS"}, "breath": {"r": "RADIUS"}, "disorder": {"r": "RADIUS"},
	"fenced": {"r": "RADIUS"}, "cage": {"r": "RADIUS"}, "sealed": {"r": "RADIUS"},
	"erase": {"length": "MAX_LEN", "half": "CRUSH_W", "outer": "THROW_W"}, "eminent": {"length": "LENGTH", "half": "HALF_W"},
	"pale": {"r": "RADIUS"},
	"serpent": {"length": "LENGTH", "half": "BAND"},
	"gravetide": {"r": "GIANT_AURA"},
	"heavendoor": {"r": "PULL_R"},
}
## What a power's level-5 twist changes in its area, laid over AREA_STATS' (area_at()): Heaven's Door's Twin Doors pull the whole
## circle, not the half before one door. Smite's Gathered Storm ("grow") is a circle that widens with the drag (SmiteFx.grow_of(), preview_r()).
const AREA_TWIST := {"heavendoor": {"arc": TAU}, "smite": {"grow": true}}
## The Decree circles the mouse wheel sizes while they are aimed (Discord idea "Adjust Some ability and some feature"): from AREA_MIN
## to all of the level's radius, AREA_STEP a notch (wheel_area()). The cast is told the share as extra "area" (left out when whole),
## and each of the six reads it into its circle (lv_radius *= area), so whom it catches and what it draws follow the ring.
const AREA_KEYS := ["noleave", "breath", "disorder", "fenced", "cage", "sealed"]
const AREA_MIN := 0.5
const AREA_STEP := 0.1

## The focused slot, or -1 when nothing is: the area is only drawn while a power is focused.
var slot := -1
## The share of its level's radius the focused Decree circle is aimed at (AREA_KEYS, wheel_area()): 1.0 at every new focus.
var area_scale := 1.0
## A left press is in progress on a focused power; the release casts it unless something called it off.
var armed := false
## A drag power has the button down and is being aimed.
var aiming := false
## A two-click power (Skylift), or a drag-then-click one (Mirrorfold Passage), has its first place set and waits for
## the second click.
var placed := false
## That first place.
var first := Vector2.ZERO
## The focused power's ability level when the button went down, 0 when no press is held: the press and its release are aimed, and cast,
## at that level even if it changes in between (Smite's level 5 is a drag, its level 4 a click).
var _press_level := 0
## The lane a drag-then-click power's drag laid at `first`: which way, and how long (clamped to its area's min..length).
var _lane_dir := DEFAULT_DIR
var _lane_len := 0.0

## The citizen a held Mind Whisper press picked (v0.08), or null.
var _whisper_target: Person
## Or, for a follow-up whose effect has a subject of its own (follow_up_subject(), review R15: Walking Corpse's walker), that subject:
## the wheel opens round it instead of round a picked person. _wheel_centre() is where either stands.
var _subject: Node2D
## The order wheel is up around that citizen (from the press, and after a release in its middle).
var _wheel := false
## The order picked on a slice ("walk", "attack" or "burn") while the aim waits for its target, or "".
var _order := ""
## Where the press that will make that pick went down.
var _pick_at := Vector2.ZERO
## A fresh cast is being aimed over a live follow-up with a subject of its own (R26: off the cooldown, a press away from Walking
## Corpse's walker): the slot's own aim, not the wheel, until it casts, is refused or called off.
var _fresh := false

var _rules: Rules
var _crowd: Crowd
## The mode picked for each power that has modes (its book entry's "modes"), by power key: Q and E step through them.
var _mode := {}
## Where the button went down (a cast lands here, not where it came up).
var _press := Vector2.ZERO
## Where the cursor is now, for the preview and the drag's direction.
var _at := Vector2.ZERO
## Whether the preview's edge was last drawn as ready (gold) or not (red): the cooldown, the busy lock and a storm's Called Bolts all
## change it without the cursor moving, so _process() redraws when it flips.
var _edge_ready := true
## The law of the Veil's tag the ring was last drawn with (ring_tag()): a dusk patch laid or fading under a still cursor changes the size,
## so _process() redraws when it no longer matches (ring_stale()).
var _drawn_tag := ""
## Grave Tide's graves for the preview (grave_spots()), kept for the walk grid they were found on, at its version.
var _graves: Array[Vector2] = []
var _graves_grid: WalkGrid
var _graves_version := -1


func setup(rules: Rules, crowd: Crowd) -> Targeting:
	_rules = rules
	_crowd = crowd
	_rules.cast_made.connect(_on_cast_made)
	z_index = 5
	z_as_relative = false  # absolute z 5: over the ground and the world, under the overhead layer at 8.
	queue_redraw()  # the first preview: hover() only redraws when the cursor moves, so nothing else would
	return self


## Focus a slot, or unfocus it when it is the one already focused (pressing its key again).
func pick(new_slot: int) -> void:
	if new_slot == slot:
		unfocus()
		return
	slot = new_slot
	armed = false
	aiming = false
	placed = false
	_fresh = false
	_press_level = 0
	area_scale = 1.0
	_end_wheel()
	picked.emit(slot)
	queue_redraw()


func unfocus() -> void:
	slot = -1
	armed = false
	aiming = false
	placed = false
	_fresh = false
	_press_level = 0
	area_scale = 1.0
	_end_wheel()
	picked.emit(slot)
	queue_redraw()


## Whether the focused power is a Decree circle the wheel sizes (AREA_KEYS), aimed as its own cast (not a live power's follow-up).
func sizes_area() -> bool:
	return slot >= 0 and AREA_KEYS.has(_rules.key(slot)) and not _rules.can_recast(slot)


## One notch of the mouse wheel while a Decree circle is aimed: up a size bigger, down a size smaller, AREA_STEP a notch, kept within
## AREA_MIN..1.0 of the level's radius. True when it took the notch (Mission then leaves the camera be); false with any other power
## focused, or none.
func wheel_area(up: bool) -> bool:
	if not sizes_area():
		return false
	area_scale = clampf(snappedf(area_scale + (AREA_STEP if up else -AREA_STEP), 0.01), AREA_MIN, 1.0)
	queue_redraw()
	return true


## The ring's label for a sized Decree circle ("80%"), "" for any other power.
func area_label() -> String:
	return "%d%%" % roundi(area_scale * 100.0) if sizes_area() else ""


## The focused power's modes (Voice of God's commands, Divine Schism's ways to divide), or none.
func modes() -> Array:
	return _rules.power(slot).get("modes", []) if slot >= 0 else []


func mode_index() -> int:
	var m := modes()
	return int(_mode.get(_rules.key(slot), 0)) % m.size() if not m.is_empty() else 0


## The picked mode's entry ({"key", "name", ...}), or empty for a power with none.
func mode() -> Dictionary:
	var m := modes()
	return m[mode_index()] if not m.is_empty() else {}


## Step to the next mode (or the one before): a first place already set is dropped, the modes may aim differently.
func step_mode(by: int) -> void:
	var m := modes()
	if m.is_empty():
		return
	_mode[_rules.key(slot)] = posmod(mode_index() + by, m.size())
	if not bool(_rules.power(slot).get("alt_steps_mode", false)):
		# The modes may aim differently: a first place already set is dropped. (A power whose modes are only the
		# shape of its second place -- Sacred Sanctuary -- keeps its first.)
		placed = false
		armed = false
		aiming = false
	queue_redraw()


## The right button, for a power whose book entry says "alt_steps_mode": while its second place is being aimed it
## steps the mode (Sacred Sanctuary's shape) instead of calling the cast off. True when it took the click.
func alt_click() -> bool:
	if slot < 0 or not placed or modes().is_empty() or not bool(_rules.power(slot).get("alt_steps_mode", false)):
		return false
	step_mode(1)
	return true


## Q and E step through the focused power's modes.
func _unhandled_input(event: InputEvent) -> void:
	if slot < 0 or not (event is InputEventKey) or not event.pressed or event.echo or modes().is_empty():
		return
	if event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E:
		step_mode(-1 if event.physical_keycode == KEY_Q else 1)
		UiSound.play(&"ui_mode")
		get_viewport().set_input_as_handled()


## How the focused power is aimed: its mode's own way when the mode has one, else its level's (PowerBook.aim_in(): Smite's level 5 is a
## drag). A power that is running and can take a follow-up (Rules.can_recast) is aimed as a plain click, whatever its own kind: the click
## is the order.
func _aim_kind() -> String:
	if slot >= 0 and not _fresh and _rules.can_recast(slot):
		# A follow-up through Mind Whisper's wheel (Walking Corpse's orders) is aimed as a whisper: press, drag and release, and its wheel.
		# A fresh cast over it (R26, _fresh) is aimed the power's own way.
		return "whisper" if _wheel_fx() != null else "click"
	return String(mode().get("aim", PowerBook.aim_in(_rules.power(slot), _aim_level())))


## The level the focused power is aimed at: the one it had when the held press went down (_press_level), else its level now.
func _aim_level() -> int:
	return _press_level if _press_level > 0 else _rules.level_of(slot)


## The focused slot's live effect when it takes its follow-up through Mind Whisper's wheel (its follow_up_wheel() is true: Walking
## Corpse's orders), else null -- null too while a fresh cast is aimed over it (R26, _fresh). Such an effect may give follow_up_reach()
## (how far from follow_up_from(), and how far a walk order goes; Mind Whisper's REACH without it) and follow_up_from() (where that reach
## is measured from: the walker; anywhere without it).
func _wheel_fx() -> Variant:
	if slot < 0 or _fresh or not _rules.can_recast(slot):
		return null
	var fx: Variant = _rules.live_fx(_rules.key(slot))
	return fx if fx != null and fx.has_method("follow_up_wheel") and fx.follow_up_wheel() else null


## The slot's own reason it cannot cast, which a whisper's refusals name first -- none for a follow-up through the wheel, which casts
## nothing (its slot is on its cooldown by then).
func _why() -> String:
	return "" if _wheel_fx() != null else _rules.refusal(slot)


## A whisper's refusal when no one who can hear is there (`who` null) or they are still shaking the last whisper off: "nobody" or "shaken"
## for Mind Whisper; "missed" for a follow-up through the wheel, as any follow-up that finds nothing.
func _unheard(who: Person) -> String:
	if _wheel_fx() != null:
		return "missed"
	return "nobody" if who == null else "shaken"


## Whom a whisper press at `ground` picks (MindWhisperFx.pick()); for a follow-up through the wheel, only someone within its reach of the
## effect's follow_up_from().
func _whisper_pick(ground: Vector2) -> Person:
	var who := MindWhisperFx.pick(_crowd._field, ground)
	var fx: Variant = _wheel_fx()
	if who != null and fx != null and fx.has_method("follow_up_from") \
			and who.ground_pos.distance_to(fx.follow_up_from()) > _whisper_reach():
		return null
	return who


## The cursor moved. Keeps the preview where the player is looking.
func hover(ground: Vector2) -> void:
	_look_only(_hover.bind(ground))


## Runs `what`, which only shows the player something: it asks the field as a cast would, and no rank of a war host wakes for it (EnemyField.peeking).
func _look_only(what: Callable) -> void:
	var field: EnemyField = _crowd._field if is_instance_valid(_crowd) and is_instance_valid(_crowd._field) else null
	if field != null:
		field.peeking = true
	what.call()
	if field != null:
		field.peeking = false


func _hover(ground: Vector2) -> void:
	# Mission calls this every frame. A preview that has not moved is not redrawn: this node sits on the ground
	# plane, and redrawing it re-batches the layer the whole town is drawn in.
	# A held whisper is the exception: its line starts on someone walking, so it follows them every frame.
	if (_wheel or _order != "") and not _is_whisper():
		# The live effect whose follow-up opened the wheel (Walking Corpse's walker) has ended or stopped taking them: the wheel goes with it,
		# quietly.
		_end_wheel()
		armed = false
		aiming = false
		queue_redraw()  # a still cursor returns below before its redraw: the wheel must not stay drawn
	elif (_wheel or _order != "") and not _whisper_hears():
		if _has_subject():
			# The effect's own subject is gone (carried off, or its time is up): the wheel goes with it, quietly (review Focus 1).
			_end_wheel()
			armed = false
			aiming = false
			queue_redraw()
		else:
			# The one the wheel (or the pick) is set on has died, gone in or been taken: it can no longer hear, so it is over -- once.
			_end_stale_whisper()
	var held := _whisper_held()
	if ground.is_equal_approx(_at) and not held:
		return
	_at = ground
	if held:
		_press = _wheel_centre()
	elif not aiming:
		_press = ground
	if _is_wheel() and placed:
		# The option under the cursor is the picked mode: the HUD's chips show it.
		var over := wheel_pick(ground)
		if over >= 0:
			_mode[_rules.key(slot)] = over
	queue_redraw()


## The button went down. The focused power's level is held from here until the release (_press_level); a press that arms nothing holds none.
func press(ground: Vector2) -> void:
	if slot < 0:
		return
	_press_level = _rules.level_of(slot)
	_press_down(ground)
	if not armed:
		_press_level = 0


func _press_down(ground: Vector2) -> void:
	_at = ground
	if _is_whisper() and _order != "":
		# The pick step: this press names the target (the release acts on where it went down).
		_pick_at = ground
		armed = true
		queue_redraw()
		return
	if _is_whisper() and _wheel and _whisper_hears() and ground.distance_to(_wheel_centre()) <= WHEEL_R:
		# A press inside the open wheel is held on it: the release picks a slice or walks the person away.
		_press = _wheel_centre()
		armed = true
		aiming = true
		queue_redraw()
		return
	if _is_whisper() and _has_subject() and _rules.refusal(slot) == "" and not _near_subject(ground):
		# R26: the slot off its cooldown, a press away from the subject is a fresh cast of the power, aimed its own way (Walking Corpse:
		# a new body, the old walker lying down as it goes out). The wheel is let go; the press goes on below as the cast's own.
		_end_wheel()
		_fresh = true
	if _is_whisper() and _has_subject():
		# A follow-up with a subject of its own (R15): a press within WHEEL_R of it opens the wheel round it, whoever stands there;
		# anywhere else -- or with the subject gone -- is refused "missed" (on the cooldown; off it, a fresh cast above).
		var sub := _fx_subject()
		if sub == null or not sub.call("is_alive") or ground.distance_to(sub.get("ground_pos")) > WHEEL_R:
			_end_wheel()
			armed = false
			aiming = false
			_rules.refuse(slot, _unheard(null))
			queue_redraw()
			return
		_subject = sub
		_wheel = true
		_order = ""
		ground = sub.get("ground_pos")
	elif _is_whisper():
		# Mind Whisper: the press snaps to the citizen under it, and with nobody there -- or (v0.08.1) only someone
		# still shaking the last whisper off -- nothing is armed. A slot that could not cast anyway names its own
		# reason first, as a release would.
		var who := _whisper_pick(ground)
		if _wheel and who == null:
			# A press away from the open wheel on nobody closes it, quietly: the player has turned from that person.
			_end_wheel()
			armed = false
			aiming = false
			queue_redraw()
			return
		if who == null or who.shaken():
			if _wheel:
				_end_wheel()  # a press elsewhere on someone who cannot be whispered still leaves the old wheel
			var why := _why()
			_rules.refuse(slot, why if why != "" else _unheard(who), who)
			queue_redraw()
			return
		_whisper_target = who
		_wheel = true
		_order = ""
		ground = who.ground_pos
	_press = ground
	armed = true
	# A drag-then-click power drags only its first place: once that is laid, the press is a click.
	aiming = _is_drag() or _is_whisper() or (_is_drag_then() and not placed)
	queue_redraw()


## The button came up: cast, unless the press was called off. A click power fires from where the button went
## down; a drag power fires from there along the way it was dragged, and is told where the drag ended ("to"); a
## whisper from the citizen it picked. A two-click power keeps its first click as its place (`first`) and fires from
## there on the second, told where that one landed ("to"). A drag-then-click power's first release lays a lane from
## the press along the drag (`first`, "dir", "length"); the click after casts it, told where it landed ("to").
## It is aimed and cast at the level the press went down at (_press_level), which then lets go.
func release(ground: Vector2) -> void:
	if not armed:
		return
	_release(ground)
	_press_level = 0


func _release(ground: Vector2) -> void:
	_at = ground
	armed = false
	var extra := {}
	if sizes_area() and area_scale < 1.0:
		extra["area"] = area_scale  # the wheel's size (a whole circle says nothing: its cast is told what it always was)
	if _press_level > 0 and _press_level != _rules.level_of(slot):
		extra["level"] = _press_level  # the level changed while the button was held: the cast is the press's (Rules.cast() keeps it)
	if not modes().is_empty():
		extra["mode"] = String(mode().key)
	if _is_wheel():
		if not placed:
			# Someone to choose, or nothing is armed.
			var who := SaintFx.target_at(_crowd._field, ground)
			if who == null:
				var why := _rules.refusal(slot)
				_rules.refuse(slot, why if why != "" else "nobody")
				queue_redraw()
				return
			placed = true
			first = who.ground_pos
			queue_redraw()
			return
		placed = false
		var pick := wheel_pick(ground)
		if pick < 0:
			queue_redraw()
			return  # off the wheel: called off
		_mode[_rules.key(slot)] = pick
		extra["mode"] = String(mode().key)
		_rules.cast(slot, first, extra)
		queue_redraw()
		return
	if _is_twice():
		if not placed:
			# A power that needs a body at its first click (Walking Corpse) is refused there and then, not after the second.
			var no_body := _rules.body_refusal(_rules.key(slot), String(extra.get("mode", "")), ground)
			if no_body != "":
				_rules.refuse(slot, no_body)
				_fresh = false  # a fresh cast over a live walker (R26) is over: the next press is read afresh
				queue_redraw()
				return
			placed = true
			first = ground
			queue_redraw()
			return
		placed = false
		_fresh = false
		extra["to"] = ground
		_rules.cast(slot, first, extra)
		queue_redraw()
		return
	if _is_drag_then():
		if not placed:
			placed = true
			first = _press
			_lane_dir = aim_dir()
			_lane_len = lane_length()
			aiming = false
			queue_redraw()
			return
		placed = false
		extra["dir"] = _lane_dir
		extra["length"] = _lane_len
		extra["to"] = ground
		_rules.cast(slot, first, extra)
		queue_redraw()
		return
	if _is_drag():
		extra["dir"] = aim_dir()
		extra["to"] = ground
	elif _is_whisper():
		# A whisper goes out where the citizen is now, sending them to the release clamped to REACH and walkable
		# ground. Someone who died or went in meanwhile can no longer hear it.
		# A follow-up's own subject (R15) goes the same way, its orders carrying no "target".
		var hears := _whisper_hears()
		var who := _whisper_target if hears and not _has_subject() else null
		aiming = false
		if not hears:
			_end_wheel()
			if not _has_subject():
				var why := _why()
				_rules.refuse(slot, why if why != "" else _unheard(null))
			# (a subject taken away is let go quietly, as hover() lets it go)
			queue_redraw()
			return
		var centre := _wheel_centre()
		if _order != "":
			# The pick step: the click names the target of the order picked on the wheel; a bad one is refused and the pick goes on.
			extra = _order_extra(who)
			if extra.is_empty():
				queue_redraw()
				return
		else:
			var slice := _slice_at(ground - centre)
			if slice != "out":
				# On the wheel: its middle keeps it open, a slice picks its order and waits for the target.
				if slice != "":
					_order = slice
					_wheel = false
				queue_redraw()
				return
			extra = _walk_extra(who, ground)
		_end_wheel()
		_press = centre
	aiming = false
	# A power already running may take this click as a follow-up order (Called Bolts, Procession, Sleepwalk, Second Word, Turn the Tide):
	# the slot stays focused for the next.
	if not _fresh and _rules.can_recast(slot):
		# The click is the live power's order, never a place of the slot's own aim: a half-placed two-click aim from before is dropped,
		# and a follow-up that finds nothing is refused as "missed", never started as a cast.
		placed = false
		if not _rules.recast(slot, _press, extra):
			_rules.refuse(slot, "missed")
		queue_redraw()
		return
	_fresh = false
	_rules.cast(slot, _press, extra)
	queue_redraw()


## Call off a press in progress (right-click or Esc while the button is held), or a two-click power's first place.
## True when there was one; the power stays focused either way.
func cancel() -> bool:
	var had := armed or placed or _wheel or _order != ""
	armed = false
	aiming = false
	placed = false
	_fresh = false
	_press_level = 0
	_end_wheel()
	queue_redraw()
	return had


## Which way a drag power points: the drag itself, or DEFAULT_DIR when the player hardly moved.
func aim_dir() -> Vector2:
	var drag := _at - _press
	return drag.normalized() if drag.length() >= DRAG_MIN else DEFAULT_DIR


## How long the lane a drag-then-click power is laying would be: the drag's length, clamped to its area's "min" and
## "length".
func lane_length() -> float:
	var a := area()
	return clampf((_at - _press).length(), float(a.get("min", 0.0)), float(a.get("length", 0.0)))


## Where a lane that ends in a loop ("loop": its radius; The Pale Serpent) has the loop's centre: at the lane's end, the
## loop's radius to the drag's left (Vector2.orthogonal(), the side PaleSerpentFx turns); Vector2.INF for a lane without one.
static func loop_centre(a: Dictionary, from: Vector2, dir: Vector2, length: float) -> Vector2:
	if float(a.get("loop", 0.0)) <= 0.0:
		return Vector2.INF
	return from + dir * length + dir.orthogonal() * float(a.loop)


## A lane's length: its own, or for one that runs as far as the drag ("follow": The Pale Serpent; "stretch": Erase) the
## drag's, clamped (lane_length()).
func _lane_len_of(a: Dictionary) -> float:
	return lane_length() if bool(a.get("follow", false)) or bool(a.get("stretch", false)) else float(a.length)


func area() -> Dictionary:
	# A live power that takes a follow-up may want its own ground drawn (Procession's ring, Turn the Tide's pick).
	var follow := _rules.follow_up_area(slot) if slot >= 0 else {}
	if not follow.is_empty():
		return follow
	if _wheel_fx() != null:
		return AREAS["whisper"]  # a follow-up through Mind Whisper's wheel shows the whisper's pick ring
	var a := area_at(_rules.key(slot), _aim_level())
	var veil := ring_tag()
	if veil != "":
		# The law of the Veil: the ring is drawn at the size the cast would get on the ground under the cursor.
		var key := _rules.key(slot)
		a = a.duplicate()
		a["r"] = VeilRules.size(key, String(VeilRules.RING[key]), veil == "DARK", _aim_level())
	if sizes_area() and area_scale < 1.0:
		a = a.duplicate()
		a["r"] = float(a.r) * area_scale  # the wheel's size (wheel_area())
	if slot >= 0 and _rules.key(slot) == "thorns" and _rules.director != null:
		# A pocket city's director may shorten the wall to fit its corridor (MissionDirector.thorn_length()).
		a = a.duplicate()
		a["thorn_len"] = _rules.director.thorn_length(_press, aim_dir(), ThornwallFx.THORN_LENGTH)
		a["length"] = a["thorn_len"]  # only Thornwall's lane reads thorn_len: every other power's lane_start() is as it was
	var own: Dictionary = mode().get("area", {})
	if own.is_empty():
		return a
	# A mode may cover its own ground (Divine Schism's regions).
	var out := a.duplicate()
	out.merge(own, true)
	return out


## The law of the Veil's tag for the focused power's ring: "DARK" over dark ground (Crowd.in_dark() at the press), "LIGHT" over lit
## ground, "" for a power whose ring keeps one size (not in VeilRules.RING) or with no crowd.
func ring_tag() -> String:
	if slot < 0 or _crowd == null or not VeilRules.RING.has(_rules.key(slot)):
		return ""
	return "DARK" if _crowd.in_dark(_press) else "LIGHT"


## The radius the preview rings a "circle" area at: its "r", widened for a drag that grows it ("grow": Smite's Gathered Storm, as far as
## SmiteFx.grow_of() widens the bolt the release would cast).
func preview_r() -> float:
	var a := area()
	var r := float(a.get("r", 0.0))
	if not bool(a.get("grow", false)) or not aiming:
		return r
	return r * SmiteFx.grow_of({"level": _aim_level(), "to": _at}, _press)


## A power's area at an ability level: AREAS[key] with each AREA_STATS number read from the level's table. Level 1 (and a power with
## no table) is AREAS[key] as it stands.
static func area_at(key: String, level: int) -> Dictionary:
	var a: Dictionary = AREAS.get(key, {})
	if level <= 1 or not AREA_STATS.has(key) or not PowerBook.has_levels(key):
		return a
	var out := a.duplicate()
	var stats: Dictionary = AREA_STATS[key]
	for field: String in stats:
		var spec := String(stats[field])
		var factor := 1.0
		if spec.contains("*"):
			factor = float(spec.get_slice("*", 1))
			spec = spec.get_slice("*", 0)
		if a.has(field):
			out[field] = float(PowerBook.level_stat(key, level, spec, float(a[field]) / factor)) * factor
	if AREA_TWIST.has(key) and level >= PowerBook.MAX_LEVEL and PowerBook.twist(key) != "":
		out.merge(AREA_TWIST[key], true)
	return out


## The bodies a click at `at` could take (review R1), for the aim's marks: {"pos", "lead", "ok"} for every unhidden remain within
## Remains.PICK_R. The lead is the one Remains.pick() takes (with `need_soul`: SPIRIT; `hidden_too`: Walking Corpse, whose lead may be a
## hidden body, marked too). "ok" is false for a body whose soul has gone when one is needed: it is never the lead. Empty with no
## ledger, or the ledger off (a night without Death's powers).
static func bodies_marked(remains: Remains, at: Vector2, need_soul: bool, hidden_too := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if remains == null or not remains.enabled:
		return out
	var lead := remains.pick(at, need_soul, hidden_too)
	for r in remains.near(at, Remains.PICK_R):
		out.append({"pos": r.pos, "lead": r == lead, "ok": not need_soul or remains.has_soul(r)})
	if lead != null and lead.hidden:
		out.append({"pos": lead.pos, "lead": true, "ok": true})
	return out


## Raise the Dead's ring (R28): {"pos", "lead", "ok"} for every unhidden remain within `r` of `at`. The ones that will rise (the oldest
## `most`, with a soul if `need_soul`) are lead and ok; the rest (past the cap, or soul-less in SPIRIT) are not ok. Empty with no
## ledger, or the ledger off.
static func ring_marked(remains: Remains, at: Vector2, r: float, need_soul: bool, most: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if remains == null or not remains.enabled:
		return out
	var rising := remains.ring(at, r, need_soul, most)
	for b in remains.near(at, r):
		var up := rising.has(b)
		out.append({"pos": b.pos, "lead": up, "ok": up})
	return out


## Grave Tide's graves in this town (GraveTideFx.grave_spots() over the city's districts), as a cast now would find them: worked
## out once per walk grid, and again only when the grid changes (a building fallen).
func grave_spots() -> Array[Vector2]:
	var grid: WalkGrid = _crowd._grid if _crowd != null else null
	if grid == null:
		return []
	if grid != _graves_grid or grid.version != _graves_version:
		_graves = GraveTideFx.grave_spots(grid, City.current().districts())
		_graves_grid = grid
		_graves_version = grid.version
	return _graves


## A "square" area: the axis-aligned square of side 2 * `half` centred on `at`, in ground units.
static func square(at: Vector2, half: float) -> Rect2:
	return Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)


## Where a lane power's lane begins: at the cast for a power that sweeps forward from it, half a length back for
## one centred on it.
static func lane_start(key: String, press: Vector2, dir: Vector2, length := -1.0) -> Vector2:
	var a: Dictionary = AREAS.get(key, {})
	if bool(a.get("centred", false)):
		return press - dir * (float(a.get("length", 0.0)) if length < 0.0 else length) * 0.5
	return press


## Whether the believer view (B) is on: the aim then counts the believers it covers.
var believer_view := false


## The ground point the preview is aimed at.
func aim_at() -> Vector2:
	return _press


## Whether `point` lies in the area `a` aimed at `at` (a lane runs `run` along `dir` from `at`). Shapes that count it as a circle:
## circle, pick, regions, gather; any other shape is false.
static func in_shape(a: Dictionary, at: Vector2, dir: Vector2, run: float, point: Vector2) -> bool:
	match String(a.get("shape", "")):
		"circle", "pick", "regions", "gather":
			return point.distance_to(at) <= float(a.get("r", 0.0))
		"square":
			return square(at, float(a.get("half", 0.0))).has_point(point)
		"lane":
			var end := at + dir * run
			var seg := end - at
			var l2 := seg.length_squared()
			var t := clampf((point - at).dot(seg) / l2, 0.0, 1.0) if l2 > 0.0 else 0.0
			return point.distance_to(at + seg * t) <= float(a.get("half", 0.0))
		"cone":
			var off := point - at
			return off.length() <= float(a.get("r", 0.0)) \
				and (off.length() < 0.0001 or absf(dir.angle_to(off)) <= deg_to_rad(float(a.get("arc", 0.0))) * 0.5)
	return false


## Living believers the focused power's preview covers now; 0 with the view off or no slot focused.
func believers_in() -> int:
	if not believer_view or slot < 0 or _crowd == null:
		return 0
	var a := area()
	if a.is_empty():
		return 0
	var dir := aim_dir()
	var run := lane_length()
	var start := lane_start(_rules.key(slot), _press, dir, float(a.get("thorn_len", -1.0))) if String(a.get("shape", "")) == "lane" else _press
	var n := 0
	for p in _crowd.citizens:
		if is_instance_valid(p) and p.is_alive() and p.profile != null and p.profile.faith == CitizenProfile.Faith.BELIEVER \
				and in_shape(a, start, dir, run, p.ground_pos):
			n += 1
	return n


## "1 believer" / "N believers" for the aim preview; "" for none.
func believers_text() -> String:
	var n := believers_in()
	if n <= 0:
		return ""
	return "1 believer" if n == 1 else "%d believers" % n


func _is_drag() -> bool:
	return _aim_kind() == "drag"


func _is_twice() -> bool:
	return _aim_kind() == "two clicks"


## A drag-then-click power (Mirrorfold Passage): the drag lays a lane, the click after it places the second lane and casts.
func _is_drag_then() -> bool:
	return _aim_kind() == "drag then click"


## A wheel power (v0.13): the first click picks someone, then a wheel of the power's modes opens round them and the
## second click picks one and casts. A click away from the wheel calls the cast off.
func _is_wheel() -> bool:
	return _aim_kind() == "wheel"


## Where the wheel's options sit round `first`, in ground units: spread on a screen circle of WHEEL_PX, the first
## to the left.
func wheel_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var m := modes()
	var centre := Iso.ground_to_screen(first)
	for i in m.size():
		var ang := PI + TAU * float(i) / float(m.size())
		out.append(Iso.screen_to_ground(centre + Vector2(cos(ang), sin(ang) * 0.6) * WHEEL_PX + Vector2(0, -WHEEL_UP)))
	return out


## The wheel option nearest `ground`, or -1 when the click is off the wheel.
func wheel_pick(ground: Vector2) -> int:
	var best := -1
	var best_d := WHEEL_REACH
	var spots := wheel_spots()
	for i in spots.size():
		var d := spots[i].distance_to(ground)
		if d < best_d:
			best_d = d
			best = i
	return best


func _is_whisper() -> bool:
	return _aim_kind() == "whisper"


## A number of the focused power at its ability level (the table's value; `base`, the effect's constant, at level 1 and without a table).
func _lv(key: String, stat_name: String, base: Variant) -> Variant:
	return PowerBook.level_stat(key, _rules.level_of(slot), stat_name, base)


## How far the focused Mind Whisper sends a person, at the slot's level (the table's REACH; MindWhisperFx.REACH at level 1).
## A follow-up through the wheel (Walking Corpse's orders) reaches as far as its effect says (follow_up_reach()).
func _whisper_reach() -> float:
	var fx: Variant = _wheel_fx()
	if fx != null:
		return float(fx.follow_up_reach()) if fx.has_method("follow_up_reach") else MindWhisperFx.REACH
	return float(PowerBook.level_stat("whisper", _rules.level_of(slot), "REACH", MindWhisperFx.REACH))


## The ring over whoever a Mind Whisper press would pick: red while they shake the last whisper off (v0.08.1).
static func whisper_pick_color(who: Person) -> Color:
	return COL_BAD if who.shaken() else COL_INNER


## A Mind Whisper press is held, or its wheel or its pick step is up, on someone still there to hear it.
func _whisper_held() -> bool:
	return (armed or _wheel or _order != "") and _wheel_set()


## The wheel or the pick step is up (the whisper's press ring gives way to it).
func _whisper_ordering() -> bool:
	return (_wheel or _order != "") and _wheel_set()


## The citizen the whisper was aimed at can still hear it: alive, out in the open and of a mind the god can reach. A follow-up's own
## subject (R15) hears while it is there and alive.
func _whisper_hears() -> bool:
	if _has_subject():
		return is_instance_valid(_subject) and bool(_subject.call("is_alive"))
	return is_instance_valid(_whisper_target) and _whisper_target.is_alive() \
		and not _whisper_target.inside and not _whisper_target.resists_mind()


## The wheel and the pick step are over (a cast, a refusal, a cancel, another slot): the citizen (or the subject) is let go.
func _end_wheel() -> void:
	_whisper_target = null
	_subject = null
	_wheel = false
	_order = ""


## The focused follow-up's effect has a subject of its own (it gives follow_up_subject(), review R15: Walking Corpse's walker): the wheel
## opens round that subject, and Mind Whisper's pick of a person is not used.
func _has_subject() -> bool:
	var fx: Variant = _wheel_fx()
	return fx != null and fx.has_method("follow_up_subject")


## `ground` is within WHEEL_R of the follow-up's subject, alive (a press there opens its wheel).
func _near_subject(ground: Vector2) -> bool:
	var sub := _fx_subject()
	return sub != null and bool(sub.call("is_alive")) and ground.distance_to(sub.get("ground_pos")) <= WHEEL_R


## That subject while it is there (an object with ground_pos and is_alive(): an Animal), else null.
func _fx_subject() -> Node2D:
	var fx: Variant = _wheel_fx()
	if fx == null or not fx.has_method("follow_up_subject"):
		return null
	var sub: Variant = fx.follow_up_subject()
	return sub as Node2D if is_instance_valid(sub) else null


## The one the wheel or its pick step is set on is still there (a node, alive or not): the subject, or Mind Whisper's citizen.
func _wheel_set() -> bool:
	return is_instance_valid(_subject) if _has_subject() else is_instance_valid(_whisper_target)


## Where the wheel stands: on the follow-up's subject, or on Mind Whisper's citizen. Only asked while _wheel_set().
func _wheel_centre() -> Vector2:
	if _has_subject():
		return _subject.get("ground_pos")
	return _whisper_target.ground_pos


## The three slice words, in WHEEL_ORDERS' slot order: the effect's own (follow_up_orders(), R15), else WHEEL_ORDERS -- also when the
## effect names other than three (the slices index this list).
func _orders() -> Array:
	var fx: Variant = _wheel_fx()
	if fx == null or not fx.has_method("follow_up_orders"):
		return WHEEL_ORDERS
	var words: Variant = fx.follow_up_orders()
	return words if words is Array and (words as Array).size() == WHEEL_ORDERS.size() else WHEEL_ORDERS


## wheel_slice() named by the wheel's own words: the slice's order, "" for the hub, "out" past the edge.
func _slice_at(d: Vector2) -> String:
	var s := wheel_slice(d)
	if s == "" or s == "out":
		return s
	return String(_orders()[WHEEL_ORDERS.find(s)])


## A walk to `to`, clamped to the reach and walkable ground: Mind Whisper's {to, target}, or a subject's {order "walk", to}.
func _walk_extra(who: Person, to: Vector2) -> Dictionary:
	if _has_subject():
		return {"order": "walk", "to": MindWhisperFx.clamp_to(_crowd._grid, _wheel_centre(), to, _whisper_reach())}
	return {"to": MindWhisperFx.clamp_to(_crowd._grid, who.ground_pos, to, _whisper_reach()), "target": who}


## The wheel or the pick step is set on someone who can no longer hear it (died, went in, resists): it is called off and the player told
## "nobody" (the slot's own refusal first), whether or not the button is down.
func _end_stale_whisper() -> void:
	var why := _why() if slot >= 0 else ""
	var unheard := _unheard(null)
	_end_wheel()
	armed = false
	aiming = false
	_rules.refuse(slot, why if why != "" else unheard)
	queue_redraw()


## The order wheel is up around a citizen, or a follow-up's subject (the button may be down or up).
func wheel_open() -> bool:
	return _wheel


## The order picked on the wheel, while the aim waits for its target: "walk", "attack" or "burn" (or the follow-up's own third word,
## follow_up_orders()), else "".
func picking_order() -> String:
	return _order


## Which slice of the wheel a point `d` (ground units from its middle) is on: "walk", "attack" or "burn"; "" for the hub in the
## middle, "out" beyond the wheel's edge. The slices are thirds as they look on the screen, where the ground is turned 45 degrees:
## WALK's runs from -150 to -30 degrees (straight up in the middle of it), ATTACK's to 90, BURN's to 210.
static func wheel_slice(d: Vector2) -> String:
	var r := d.length()
	if r > WHEEL_R:
		return "out"
	if r < WHEEL_HUB:
		return ""
	var screen := rad_to_deg(d.angle() + PI * 0.25)
	return String(WHEEL_ORDERS[int(fposmod(screen + 150.0, 360.0) / 120.0) % 3])


## The ground direction from the wheel's middle to the middle of a slice.
static func wheel_dir(order: String) -> Vector2:
	return Vector2.from_angle(deg_to_rad(float(WHEEL_ANGLES[WHEEL_ORDERS.find(order)])) - PI * 0.25)


## The tint an order is drawn in.
static func order_color(order: String) -> Color:
	match order:
		"attack":
			return COL_CRIMSON
		"burn":
			return COL_FLAME
		"enter":
			return COL_BONE
	return COL_EDGE


## The cast's extra for the click that names the target of the picked order (at _pick_at), or {} when it is no fair target -- then the
## click is refused (the slot's own reason first, as other picks refuse) and the pick goes on.
func _order_extra(who: Person) -> Dictionary:
	var why := _why()
	if _has_subject():
		# A follow-up's own subject (R15): no "target"; the effect itself judges whether it can carry the order out.
		match _order:
			"walk":
				return _walk_extra(null, _pick_at)
			"attack":
				var foe := MindWhisperFx.foe_at(_crowd._field, _pick_at)
				if foe != null:
					return {"order": "attack", "foe": foe}
				_rules.refuse(slot, why if why != "" else "foe")
				return {}
		return {"order": _order, "to": _pick_at}
	match _order:
		"attack":
			var foe := MindWhisperFx.foe_at(_crowd._field, _pick_at)
			if MindWhisperFx.foe_ok(who, foe):
				return {"target": who, "order": "attack", "foe": foe}
			_rules.refuse(slot, why if why != "" else "foe")
		"burn":
			var house := MindWhisperFx.building_at(_crowd._env, _pick_at)
			if MindWhisperFx.building_ok(who, house):
				return {"target": who, "order": "burn", "building": house}
			_rules.refuse(slot, why if why != "" else "building")
		_:
			if why != "":
				_rules.refuse(slot, why)  # as attack and burn: the slot's own reason, and the pick goes on
				return {}
			return {"to": MindWhisperFx.clamp_to(_crowd._grid, who.ground_pos, _pick_at, _whisper_reach()), "target": who}
	return {}


## A cast went out: the town is told of it at the level it was cast at -- the press's, for the cast this aim's release made
## (_press_level is held until the release is done), else the slot's now -- and as wide as it was cast: a Gathered Storm's
## danger grows with its drag (SmiteFx.grow_of(), as the bolt and the preview ring do).
func _on_cast_made(from_slot: int, key: String, at: Vector2) -> void:
	var mine := from_slot == slot and _press_level > 0
	var level := _press_level if mine else _rules.level_of(from_slot)
	var a := area_at(key, level)
	if bool(a.get("grow", false)):
		var grow := SmiteFx.grow_of({"level": level, "to": _at}, at) if mine else 1.0
		_crowd.on_cast(at, Vector2.ZERO, 0.0, key, level, grow)
		unfocus()
		return
	if String(a.get("shape", "")) == "lane" and bool(a.get("follow", false)):
		# A lane run by a creature that comes on slowly (The Pale Serpent): the town sees the cast at the press, not a
		# warning the length of the street ahead (the effect frightens the street it has passed).
		_crowd.on_cast(at, Vector2.ZERO, 0.0, key, level)
	elif String(a.get("shape", "")) == "lane":
		var dir := aim_dir()
		_crowd.on_cast(lane_start(key, at, dir, float(a.get("thorn_len", -1.0))), dir, _lane_len_of(a), key, level)
	elif String(a.get("shape", "")) == "path":
		# Two clicks: from the first toward the second, as far as the power runs.
		var run := _at - at
		var dir := run.normalized() if run.length() > 0.01 else Vector2.RIGHT
		_crowd.on_cast(at, dir, clampf(run.length(), float(a.get("min", 0.0)), float(a.length)), key, level)
	elif String(a.get("shape", "")) == "lanepick":
		# The lane the drag laid.
		_crowd.on_cast(at, _lane_dir, _lane_len, key, level)
	else:
		_crowd.on_cast(at, Vector2.ZERO, 0.0, key, level)
	# A power that went out is on its cooldown: unfocus, so its area stops following the cursor.
	unfocus()


func _process(_delta: float) -> void:
	var t__ := BPX98.begin()
	_process__raw(_delta)
	BPX98.add(&"p:targeting", t__)


func _process__raw(_delta: float) -> void:
	if slot >= 0:
		_look_only(_watch_ready)


func _watch_ready() -> void:
	if (_rules.refusal(slot) == "" or _rules.can_recast(slot)) != _edge_ready:
		queue_redraw()
	elif ring_stale():
		queue_redraw()


## Whether the dark or light under the cursor changed since the ring was drawn (a patch laid or faded under a still cursor): one cheap
## question a frame, and only for a Veil power whose ring has two sizes ("" == "" for every other).
func ring_stale() -> bool:
	return ring_tag() != _drawn_tag


func _draw() -> void:
	var t__ := BPX98.begin()
	_draw__raw()
	BPX98.add(&"d:targeting", t__)
	BPX98.count(&"nd:targeting")


func _draw__raw() -> void:
	_look_only(_draw_aim)


func _draw_aim() -> void:
	var a := area()
	if a.is_empty():
		return
	# A power that cannot be cast still shows its area, in red, so the player can aim while it comes back.
	_edge_ready = _rules.refusal(slot) == "" or _rules.can_recast(slot)
	_drawn_tag = ring_tag()
	var edge := COL_EDGE if _edge_ready else COL_BAD
	match String(a.shape):
		"circle":
			if not _whisper_ordering():
				_ring(_press, preview_r(), edge)
			var tag := ring_tag()
			if tag != "":
				# Which size this cast would get here, by the ring's lower edge.
				_label(_press + Vector2(1.0, 1.0).normalized() * (preview_r() + 0.45), tag,
					VeilParts.VEIL if tag == "DARK" else COL_EDGE)
			var share := area_label()
			if share != "":
				# A Decree circle the wheel sizes: how much of its level's radius it is aimed at, by the ring's lower edge.
				_label(_press + Vector2(1.0, 1.0).normalized() * (preview_r() + 0.45), share, edge)
			if a.has("inner"):
				_ring(_press, float(a.inner), COL_INNER)
			if float(a.get("roam", 0.0)) > 0.0:
				_ring(_press, float(a.roam), COL_FAINT)
		"lane":
			var dir := aim_dir()
			var run := _lane_len_of(a)
			_lane(lane_start(_rules.key(slot), _press, dir, float(a.get("thorn_len", -1.0))), dir, run, float(a.half), edge)
			if a.has("outer"):
				_lane(lane_start(_rules.key(slot), _press, dir, float(a.get("thorn_len", -1.0))), dir, run, float(a.outer), COL_FAINT)
			var loop := loop_centre(a, lane_start(_rules.key(slot), _press, dir, float(a.get("thorn_len", -1.0))), dir, run)
			if loop != Vector2.INF:
				_ring(loop, float(a.loop), edge)
			if a.has("fissure"):
				for i in 8:
					var out := Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * float(a.fissure) * 0.5
					draw_line(_press, _press + out, COL_FAINT, -1.0)
		"cone":
			_cone(_press, float(a.r), float(a.arc), edge, cone_start(a, aim_dir()))
			if a.has("inner"):
				_ring(_press, float(a.inner), COL_INNER)
			if a.has("outer"):
				_ring(_press, float(a.outer), COL_FAINT)
		"square":
			# An axis-aligned square of side 2 * half centred on the cursor (a diamond on screen).
			var box := square(_press, float(a.half))
			draw_rect(box, COL_DIVINE_FILL)
			draw_rect(box.grow(SHADE_GAP), SHADE, false, -1.0)
			draw_rect(box, edge, false, -1.0)
		"pick":
			# The people at the first click, then the place the cursor is on.
			if placed:
				_ring(first, float(a.r), edge)
				_place_mark(_press, COL_DIVINE)
				draw_line(first, _press, COL_FAINT, -1.0)
			else:
				_ring(_press, float(a.r), edge)
		"regions":
			# Divine Schism's Custom Division: one side's region at the first click, the other's following the cursor.
			if placed:
				_disc(first, float(a.r), COL_DIVINE_FILL, COL_DIVINE)
				_disc(_press, float(a.r), COL_CRIMSON_FILL, COL_CRIMSON)
			else:
				_disc(_press, float(a.r), COL_DIVINE_FILL, COL_DIVINE)
		"gather":
			# The place under the cursor until the first click sets it; then the circle follows the cursor.
			if placed:
				_place_mark(first, edge)
				_disc(_press, float(a.r), COL_DIVINE_FILL, COL_DIVINE)
				draw_line(first, _press, COL_FAINT, -1.0)
				for p in CongregationFx.drawn(_crowd._field, _press):
					_ring(_feet(p), 0.18, COL_DIVINE)
			else:
				_place_mark(_press, edge)
		"path":
			# The start under the cursor until the first click sets it; then the run follows the cursor, clamped.
			if placed:
				var run := _press - first
				var dir := run.normalized() if run.length() > 0.01 else Vector2.RIGHT
				var length := clampf(run.length(), float(a.get("min", 0.0)), float(a.length))
				_lane(first, dir, length, float(a.half), edge)
				_ring(first, float(a.half), COL_INNER)
			else:
				_ring(_press, float(a.half), edge)
		"route":
			# Gravecall (R4): where the spirits rise under the cursor until the first click sets it; then a dashed route from there
			# to the circle they would haunt, following the cursor.
			var rise := COL_BONE if _edge_ready else COL_BAD
			if placed:
				_death_mark(first, rise, false)
				_dashes(first, _press, COL_FAINT)
				_ring(_press, float(a.r), edge)
			else:
				_death_mark(_press, rise, false)
		"graves":
			# Grave Tide (R41, R43): a bone mark on every grave that would burst, the skull and the aura's ring on the one the
			# giant would rise from (the nearest the cursor).
			var spots := grave_spots()
			var lead := GraveTideFx.nearest_grave(spots, _press)
			for i in spots.size():
				_death_mark(spots[i], COL_BONE if _edge_ready else COL_BAD, i == lead)
			_ring(spots[lead] if lead >= 0 else _press, float(a.r), edge)
		"sanctuary":
			# The people under the cursor until the first click takes them; then the wall's shape follows the cursor.
			if placed:
				_ring(first, float(a.r), COL_FAINT)
				draw_line(first, _press, COL_FAINT, -1.0)
				if String(mode().get("key", "circle")) == "rect":
					var box := Rect2(_press - SacredSanctuaryFx.RECT * 0.5, SacredSanctuaryFx.RECT)
					draw_rect(box, COL_DIVINE_FILL)
					draw_rect(box.grow(SHADE_GAP), SHADE, false, -1.0)
					draw_rect(box, COL_DIVINE, false, -1.0)
				else:
					_disc(_press, SacredSanctuaryFx.CIRCLE_R, COL_DIVINE_FILL, COL_DIVINE)
				for p in SacredSanctuaryFx.picked_at(_crowd._field, first, _lv("sanctuary", "PICK_R", SacredSanctuaryFx.PICK_R), int(_lv("sanctuary", "MAX_GUARDS", SacredSanctuaryFx.MAX_GUARDS))):
					_ring(_feet(p), 0.18, COL_DIVINE)
			else:
				_ring(_press, float(a.r), edge)
				for p in SacredSanctuaryFx.picked_at(_crowd._field, _press, _lv("sanctuary", "PICK_R", SacredSanctuaryFx.PICK_R), int(_lv("sanctuary", "MAX_GUARDS", SacredSanctuaryFx.MAX_GUARDS))):
					_ring(_feet(p), 0.18, COL_DIVINE)
		"lanepick":
			# The way in: a lane from the press along the drag until the release lays it; then the way out, the same lane,
			# follows the cursor, and the people standing on the way in are ringed.
			if placed:
				_lane(first, _lane_dir, _lane_len, float(a.half), edge)
				var out := MirrorfoldFx.exit_for(first, _lane_dir, _lane_len, _press)
				_lane(out, _lane_dir, _lane_len, float(a.half), COL_INNER)
				var mid := _lane_dir * _lane_len * 0.5
				draw_line(first + mid, out + mid, COL_FAINT, -1.0)
				for e in MirrorfoldFx.standing_on(_crowd._field, first, _lane_dir, _lane_len):
					_ring(_feet(e), 0.18, COL_DIVINE)
			else:
				var dir := aim_dir()
				_lane(_press, dir, lane_length(), float(a.half), edge)
	if _is_wheel() and placed:
		_draw_wheel()
	if _wheel_fx() != null:
		# A follow-up through Mind Whisper's wheel (Walking Corpse's orders): the reach round where the effect measures it from, then the
		# whisper's own.
		var fx: Variant = _wheel_fx()
		if fx.has_method("follow_up_from") and not _whisper_held():
			_ring(fx.follow_up_from(), _whisper_reach(), COL_FAINT)
		_draw_whisper()
		return
	if not _rules.follow_up_area(slot).is_empty():
		return  # a live power's follow-up draws its own ground, not "who the cast would take"
	match _rules.key(slot):
		"anathema":
			for s in AnathemaFx.marked_at(_crowd._env, _press, _lv("anathema", "RADIUS", AnathemaFx.RADIUS)):
				var box := s.footprint.grow(0.08)
				draw_rect(box, COL_MAD if String(mode().get("key", "")) == "cursed" else COL_DIVINE, false, -1.0)
		"saint":
			if not placed:
				var who := SaintFx.target_at(_crowd._field, _press)
				if who != null:
					_ring(_feet(who), 0.3, COL_DIVINE)
		"doom":
			# Who it would take.
			for v in SilentDoom.victims_at(_crowd._field, _press, float(area().get("r", SilentDoom.RADIUS))):
				_ring(_feet(v), 0.22, COL_INNER)
		"slumber", "cloak", "dreamless", "shadowplay":
			# Who it would take, at the size this ground gives (the cast's own pick and its own numbers); the ones the cast would take
			# at once rather than set to rest or make a shadow of, in the kill colour.
			for m in veil_ringed(String(_rules.key(slot)), _crowd, _press, _crowd != null and _crowd.in_dark(_press), _rules.level_of(slot)):
				_ring(_feet(m.p), 0.22, COL_MAD if bool(m.kill) else COL_INNER)
		"oath", "echo":
			# Whom it would bind, or start with.
			for p in OathboundFx.bound_at(_crowd._field, first if placed else _press, 5 if _rules.key(slot) == "echo" else 4):
				_ring(_feet(p), 0.2, COL_DIVINE)
		"bound":
			# Whom the first click takes; placed, how far the second may be, and whom it takes -- red when too far.
			var bond_reach := float(_lv("bound", "REACH", BoundFx.REACH))
			var one := BoundFx.nearest(_crowd._field, first if placed else _press, BoundFx.PICK_R)
			if one != null:
				_ring(_feet(one), 0.25, COL_DIVINE)
				if placed:
					_ring(_feet(one), bond_reach, COL_FAINT)
					var two := BoundFx.nearest(_crowd._field, _press, BoundFx.PICK_R, one)
					if two != null:
						var far := two.ground_pos.distance_to(one.ground_pos) > bond_reach
						_ring(_feet(two), 0.25, COL_CRIMSON if far else COL_DIVINE)
						draw_line(one.ground_pos, two.ground_pos, COL_CRIMSON if far else COL_FAINT, -1.0)
		"redefine":
			# Whom it would name.
			for p in RedefineFx.named_at(_crowd._field, _press, int(_lv("redefine", "MAX_NAMED", RedefineFx.MAX_NAMED))):
				_ring(_feet(p), 0.22, COL_CRIMSON if String(mode().get("key", "")) == "criminal" else COL_DIVINE)
		"turncoat":
			var turned := TurncoatFx.target_at(_crowd._field, _press)
			if turned != null:
				_ring(_feet(turned), 0.25, COL_CRIMSON)
		"voice":
			match String(mode().get("key", "")):
				"gather":
					_place_mark(_press, edge)
				"judge":
					# Whom everyone would turn on.
					var judged := VoiceOfGodFx.judged_at(_crowd._field, _press)
					if judged != null:
						_ring(_feet(judged), 0.3, COL_CRIMSON)
		"schism":
			if String(mode().get("key", "")) == "purge":
				# The condemned.
				for p in DivineSchismFx.condemned_at(_crowd._field, _press):
					_ring(_feet(p), 0.25, COL_CRIMSON)
		"madness":
			# Who it would take.
			for p in MadnessBloomFx.victims_at(_crowd._field, _press, _lv("madness", "RADIUS", MadnessBloomFx.RADIUS)):
				_ring(_feet(p), 0.2, COL_MAD)
		"pestilence":
			# Who it would infect.
			for p in PestilenceFx.victims_at(_crowd._field, _press, float(_lv("pestilence", "INFECT_R", PestilenceFx.INFECT_R)),
					int(_lv("pestilence", "INFECT_MAX", PestilenceFx.INFECT_MAX))):
				_ring(_feet(p), 0.2, Person.SICK_MOTE)
		"discord":
			# Who it would take.
			for p in DiscordFx.taken(_crowd._field, _press, _lv("discord", "DISCORD_R", DiscordFx.DISCORD_R)):
				_ring(_feet(p), 0.2, Person.COL_DISCORD)
		"wisp":
			# Who it would draw -- or, in ENTHRALL, everyone near the light it would hold.
			var drawn := WillOWisp.enthralled(_crowd._field, _press) if String(mode().get("key", "")) == "enthrall" else WillOWisp.drawn(_crowd._field, _press, int(_lv("wisp", "LURE_MAX", WillOWisp.LURE_MAX)))
			for p in drawn:
				_ring(_feet(p), 0.18, COL_FAINT)
		"whisper":
			_draw_whisper()
		"ember":
			# Who or what it would light (a person under the click first), or a red ring for nothing that burns in reach.
			var planks: Vector2 = _rules.director.ember_deck(_press) if _rules != null and _rules.director != null else Vector2.INF
			var alight := EmberFx.pick_person(_crowd._field, _press) if planks == Vector2.INF else null
			var burns := EmberFx.target(_crowd._env, _press, float(area().get("r", EmberFx.REACH))) if alight == null else null
			if planks != Vector2.INF:
				_ring(planks, 0.3, COL_INNER)  # (a war's bridge: the spark falls on the planks, whoever stands there)
			elif alight != null:
				_ring(_feet(alight), 0.25, COL_INNER)
			elif burns != null:
				var box := burns.footprint.grow(0.08)
				draw_polyline(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
					Vector2(box.position.x, box.end.y), box.position]), COL_INNER, -1.0)
			else:
				_ring(_press, 0.3, COL_BAD)
		"belllies":
			_ring(City.current().landmark(&"bell_tower").get_center(), 0.9, COL_DIVINE)
			if String(mode().get("key", "")) == "guard":
				# Where the guard would be sent.
				_place_mark(_press, edge)
		"deathmark":
			var marked := DeathMarkFx.target_at(_crowd._field, _press)
			if marked != null:
				# One already marked is rung red: the cast would be refused (DeathMarkFx.refusal()).
				_ring(_feet(marked), 0.25, COL_BAD if DeathMarkFx.is_marked(marked) else COL_MAD)
		"guise":
			# Who it would guise, each with Death's skull.
			for p in CorpseGuiseFx.marked_at(_crowd._field, _press, float(_lv("guise", "MARK_R", CorpseGuiseFx.MARK_R)),
					int(_lv("guise", "MOST", CorpseGuiseFx.MOST))):
				_death_mark(_feet(p), COL_BONE, true)
		"raise":
			# Every body in the ring (R28), the ones that will rise with the skull; past the cap, or in SPIRIT a soul-less one, red.
			for m in ring_marked(_crowd.remains, _press, RaiseTheDeadFx.RING_R, String(mode().get("key", "")) == "spirit", RaiseTheDeadFx.MOST):
				_death_mark(m.pos, COL_BONE if bool(m.ok) else COL_BAD, bool(m.lead))
		"walker":
			# The body the first click would take, as Raise marks them (a hidden one too: it walks a buried body back out).
			if not placed:
				for m in bodies_marked(_crowd.remains, _press, false, true):
					_death_mark(m.pos, COL_BONE, bool(m.lead))
		"blight":
			# What it would take (BlightFx.choose(), the cast's own order): a director's thing, a building, a person -- in the dark the
			# others who would fall ill with them -- or a red ring for nothing in reach (the cast is refused).
			var took := BlightFx.choose(_crowd._env, _crowd, _rules.director, _press)
			var mine: Vector2 = took.at if took.kind == &"director" else Vector2.INF
			var s: Structure = took.s
			if mine != Vector2.INF:
				# A director's own thing (v0.11.1: an unguarded standard or mirror), ringed as a structure is outlined; a guarded one
				# only takes the banner, so its ring is red.
				_ring(mine, 0.45, COL_ROT if _rules.director.blight_takes(mine) else COL_BAD)
			elif took.kind == &"person":
				for p in blight_ill(_crowd, took.p, _crowd != null and _crowd.in_dark(_press), _rules.level_of(slot)):
					_ring(_feet(p), 0.22, COL_ROT)
			elif s != null:
				var r := s.footprint.grow(0.08)
				for pass_i in 2:
					var g := SHADE_GAP if pass_i == 0 else 0.0
					var q := r.grow(g)
					draw_polyline(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end,
						Vector2(q.position.x, q.end.y), q.position]), SHADE if pass_i == 0 else COL_ROT, -1.0)
			else:
				_ring(_press, 0.3, COL_BAD)


## Every preview line is drawn twice: a dark stroke a hair outside, then the bright one. Hairlines are all
## this project draws (a pixel line cannot be made thicker), and one gold hairline vanishes over lit stone.
const SHADE := Color(0.05, 0.04, 0.02, 0.75)
## The wheel: its options' screen radius round the chosen, how far up, and how near a click must land on one.
const WHEEL_PX := 44.0
const WHEEL_UP := 26.0
const WHEEL_REACH := 1.3
const WHEEL_FILL := Color(0.05, 0.04, 0.02, 0.8)
## How far outside the bright line the dark one sits, in ground units (about two pixels).
const SHADE_GAP := 0.05
## Mind Whisper's dotted line, in dashes.
const WHISPER_DASHES := 8


## The ground point a person (or an animal) is drawn at: a ring goes round whom the player sees, not round where he is counted.
static func _feet(e: Variant) -> Vector2:
	return (e as DummyEnemy).seen_ground() if e is DummyEnemy else e.ground_pos


func _ring(at: Vector2, r: float, col: Color) -> void:
	draw_arc(at, r + SHADE_GAP, 0.0, TAU, 48, SHADE, -1.0)
	draw_arc(at, r, 0.0, TAU, 48, col, -1.0)


## A translucent disc with an edge (Divine Congregation's circle), in ground units.
## The wheel round the chosen: a disc per mode with its sign, the one under the cursor lit.
func _draw_wheel() -> void:
	_ring(first, 0.35, COL_DIVINE)
	var m := modes()
	var spots := wheel_spots()
	var over := mode_index()
	var flat := Iso.BASIS.affine_inverse()
	for i in spots.size():
		var sp := Iso.ground_to_screen(spots[i])
		var lit := i == over
		draw_set_transform_matrix(flat * Transform2D(0.0, sp))
		draw_circle(Vector2.ZERO, 13.0, WHEEL_FILL)
		draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, COL_DIVINE if lit else COL_FAINT, 1.5 if lit else 1.0)
		var glyph: Array = (m[i] as Dictionary).get("glyph", DominionParts.RINGS)
		var col: Color = (m[i] as Dictionary).get("color", COL_DIVINE)
		for r in 5:
			for c in 5:
				if int(glyph[r]) & (1 << (4 - c)):
					draw_rect(Rect2(Vector2(c - 2.5, r - 2.5) * 3.0, Vector2(3, 3)), col if lit else Color(col, 0.6))
		draw_set_transform_matrix(Transform2D())
		draw_line(first, spots[i], COL_FAINT, -1.0)


func _disc(at: Vector2, r: float, fill: Color, edge: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		pts.append(at + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, fill)
	_ring(at, r, edge)


## The gathering place: the building it would be, or a small ring on the ground, with a four-point star over it.
func _place_mark(at: Vector2, col: Color) -> void:
	var found := CongregationFx.place_for(_crowd._env, at)
	if found.structure != null:
		var q: Rect2 = (found.structure as Structure).footprint.grow(0.1)
		draw_polyline(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y),
			q.position]), col, -1.0)
	else:
		_ring(at, 0.5, col)
	var c: Vector2 = found.at
	draw_line(c + Vector2(-0.3, -0.3), c + Vector2(0.3, 0.3), col, -1.0)
	draw_line(c + Vector2(-0.3, 0.3), c + Vector2(0.3, -0.3), col, -1.0)


## Mind Whisper's held aim: a dotted line of WHISPER_DASHES dashes from the citizen to where they would be sent
## (the release clamped to REACH and walkable ground), a ring there, and the stretch past REACH in red up to the
## cursor. The order wheel's pick step draws it in the order's tint, and straight to the cursor (`reach` false) for an
## order that goes for a person or a building.
func _whisper_line(from: Vector2, to: Vector2, col := COL_EDGE, reach := true) -> void:
	var lv_reach := _whisper_reach()
	var spot := MindWhisperFx.clamp_to(_crowd._grid, from, to, lv_reach) if reach else to
	_dashes(from, spot, col)
	_ring(spot, 0.25, col)
	if reach and from.distance_to(to) > lv_reach:
		draw_line(from + (to - from).limit_length(lv_reach), to, COL_BAD, -1.0)


## A dotted line of WHISPER_DASHES dashes from `from` to `to`, each over its dark stroke.
func _dashes(from: Vector2, to: Vector2, col: Color) -> void:
	var steps := WHISPER_DASHES * 2 - 1
	for i in range(0, steps, 2):
		var a := from.lerp(to, float(i) / float(steps))
		var b := from.lerp(to, float(i + 1) / float(steps))
		draw_line(a + Vector2(0.0, SHADE_GAP), b + Vector2(0.0, SHADE_GAP), SHADE, -1.0)
		draw_line(a, b, col, -1.0)


## Death's mark on a body (R1), a guised person, or where Gravecall's spirits rise: a ring of BODY_MARK_R with a faint fill; the lead
## also carries a skull SKULL_UP px above it, upright on the screen (drawn through the ground plane's inverse, as _label()).
func _death_mark(at: Vector2, col: Color, lead: bool) -> void:
	_disc(at, BODY_MARK_R, Color(col, COL_BONE_FILL.a), col)
	if not lead:
		return
	var inverse := Iso.BASIS.affine_inverse()
	draw_set_transform_matrix(Transform2D(inverse.x, inverse.y, at))
	for pass_i in 2:  # the dark stroke under every pixel first, then the bright ones over it
		for r in 5:
			for c in 5:
				if int(SKULL[r]) & (1 << (4 - c)):
					var px := Vector2(float(c) * 2.0 - 5.0, float(r) * 2.0 - 5.0 - SKULL_UP)
					if pass_i == 0:
						draw_rect(Rect2(px + Vector2(1.0, 1.0), Vector2(2.0, 2.0)), SHADE)
					else:
						draw_rect(Rect2(px, Vector2(2.0, 2.0)), col)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Mind Whisper's aim drawn (its own, or a follow-up through its wheel): the pick step, the wheel, the held line, or who a press here would
## whisper to.
func _draw_whisper() -> void:
	if _order != "" and _whisper_held():
		_draw_pick()
	elif _wheel and _whisper_held():
		_draw_whisper_wheel()
		if armed:
			_whisper_line(_press, _at)
	elif _whisper_held():
		_whisper_line(_press, _at)
	elif _has_subject():
		# Where a press opens the wheel: round the follow-up's own subject (R15).
		var sub := _fx_subject()
		if sub != null:
			_ring(sub.get("ground_pos"), WHEEL_R, COL_FAINT)
		if _rules.refusal(slot) == "" and not _near_subject(_press):
			# R26: off the cooldown a press here is a fresh cast -- the bodies it could raise, marked as the power's own preview marks them.
			for m in bodies_marked(_crowd.remains, _press, false, bool(_rules.power(slot).get("reaches_hidden", false))):
				_death_mark(m.pos, COL_BONE, bool(m.lead))
	else:
		# Who a press here would whisper to; red while they shake the last whisper off (v0.08.1).
		var who := _whisper_pick(_press)
		if who != null:
			_ring(_feet(who), 0.2, whisper_pick_color(who))


## The order wheel around the citizen (or a follow-up's subject): three slices in their tints (the one under the held cursor brighter),
## the hub, and each slice's word upright on the screen.
func _draw_whisper_wheel() -> void:
	var c := _wheel_centre()
	var under := _slice_at(_at - c) if armed else ""
	var half := deg_to_rad(60.0)
	var words := _orders()
	for i in 3:
		var order := String(words[i])
		var mid := deg_to_rad(float(WHEEL_ANGLES[i])) - PI * 0.25
		var tint := order_color(order)
		var fill := Color(tint.r, tint.g, tint.b, 0.34 if order == under else 0.12)
		var pts := PackedVector2Array()
		for k in 13:
			pts.append(c + Vector2.from_angle(mid - half + half * 2.0 * float(k) / 12.0) * WHEEL_R)
		for k in 13:
			pts.append(c + Vector2.from_angle(mid + half - half * 2.0 * float(k) / 12.0) * WHEEL_HUB)
		draw_colored_polygon(pts, fill)
		var spoke := Vector2.from_angle(mid - half)
		draw_line(c + spoke * WHEEL_HUB, c + spoke * WHEEL_R, COL_FAINT, -1.0)
		_label(c + Vector2.from_angle(mid) * WHEEL_R * 0.66, order.to_upper(), tint)
	_ring(c, WHEEL_R, COL_EDGE)
	_ring(c, WHEEL_HUB, COL_FAINT)


## `text` centred on the ground point `at`, upright on the screen (the ground plane is skewed; the text is drawn through its inverse).
func _label(at: Vector2, text: String, col: Color) -> void:
	var inverse := Iso.BASIS.affine_inverse()
	draw_set_transform_matrix(Transform2D(inverse.x, inverse.y, at))
	UiTheme.text(self, Vector2(-UiTheme.width(text, UiTheme.SIZE_SMALL) * 0.5, 4.0), text, UiTheme.SIZE_SMALL, col)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The pick step: the order's line from the citizen to the cursor in its tint, the reach of the order, and a ring (or a building's
## outline) on a valid target under the cursor -- red where the cursor is on a target that would be refused.
func _draw_pick() -> void:
	var from := _wheel_centre()
	var col := order_color(_order)
	if _has_subject():
		# A follow-up's own subject (R15): the spot or the foe under the cursor. An ATTACK shows its reach (WalkingCorpseFx.ATTACK_R)
		# round the subject, and a foe the effect's own judge (would_attack()) would refuse -- too far, guised, unseen, its kills used
		# up -- in red.
		_whisper_line(from, _at, col, _order == "walk")
		if _order == "attack":
			_ring(from, float(_lv("walker", "ATTACK_R", WalkingCorpseFx.ATTACK_R)), COL_FAINT)
			var foe := MindWhisperFx.foe_at(_crowd._field, _at)
			if foe != null:
				var fx: Variant = _wheel_fx()
				var ok: bool = fx == null or not fx.has_method("would_attack") or fx.would_attack(foe)
				_ring(_feet(foe), 0.3, col if ok else COL_BAD)
		_ring(from, 0.2, col)
		return
	match _order:
		"attack":
			_ring(from, MindWhisperFx.ATTACK_R, COL_FAINT)
			_whisper_line(from, _at, col, false)
			var foe := MindWhisperFx.foe_at(_crowd._field, _at)
			if foe != null:
				_ring(_feet(foe), 0.3, col if MindWhisperFx.foe_ok(_whisper_target, foe) else COL_BAD)
		"burn":
			_ring(from, MindWhisperFx.BURN_R, COL_FAINT)
			_whisper_line(from, _at, col, false)
			var house := MindWhisperFx.building_at(_crowd._env, _at)
			if house != null:
				var box := house.footprint.grow(0.08)
				draw_polyline(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
					Vector2(box.position.x, box.end.y), box.position]), col if MindWhisperFx.building_ok(_whisper_target, house) else COL_BAD, -1.0)
		_:
			_whisper_line(from, _at, col)
	_ring(from, 0.2, col)


func _lane(from: Vector2, dir: Vector2, length: float, half: float, col: Color) -> void:
	var unit := Vector2(-dir.y, dir.x)
	for pass_i in 2:
		var grow: float = SHADE_GAP if pass_i == 0 else 0.0
		var side := unit * (half + grow)
		var tip := dir * (length + grow)
		var back := dir * -grow
		draw_polyline(PackedVector2Array([from + back + side, from + tip + side, from + tip - side,
			from + back - side, from + back + side]), SHADE if pass_i == 0 else col, -1.0)
	draw_line(from, from + dir * length, COL_FAINT, -1.0)


## Where a "cone" area's arc starts (radians, on the ground): centred on the drag (`dir`) for an "aimed" cone -- turned to
## the nearest of its "snap" ways when it has them (snap_dir) --; else the dragon's own -- its facing, screen down-right,
## biased 8 degrees to its right so the jet misses its body.
static func cone_start(a: Dictionary, dir: Vector2) -> float:
	if bool(a.get("aimed", false)):
		return snap_dir(dir, int(a.get("snap", 0))).angle() - float(a.arc) * 0.5
	return Vector2(1, 0).angle() - float(a.arc) * 0.5 - deg_to_rad(8.0)


## `dir` turned to the nearest of `ways` directions evenly round the ground, the first along +x (a unit vector); `dir`
## itself when `ways` is 0 or less.
static func snap_dir(dir: Vector2, ways: int) -> Vector2:
	if ways <= 0 or dir.length() < 0.000001:
		return dir
	var step := TAU / float(ways)
	var v := Vector2.from_angle(step * float(posmod(roundi(dir.angle() / step), ways)))
	# Exactly on an axis where it should be, not a hair off it.
	return Vector2(0.0 if absf(v.x) < 1e-6 else v.x, 0.0 if absf(v.y) < 1e-6 else v.y)


func _cone(from: Vector2, r: float, arc: float, col: Color, start: float) -> void:
	var steps := 16 if arc <= 1.5 else 48  # a wide arc in finer steps, so its rim stays round
	for pass_i in 2:
		var grow: float = SHADE_GAP if pass_i == 0 else 0.0
		var points := PackedVector2Array([from])
		for i in steps + 1:
			points.append(from + Vector2.RIGHT.rotated(start + arc * float(i) / float(steps)) * (r + grow))
		points.append(from)
		draw_polyline(points, SHADE if pass_i == 0 else col, -1.0)


## Who a Veil power's cast at `at` takes hold of, from the power's own pick and the size VeilRules gives on this ground (`dark`: the
## cast's dark, Crowd.in_dark() under the click): [{"p": Person, "kill": bool}], `kill` for one the cast takes at once instead of the
## power's plain effect -- Dreamless on one already asleep or a shadow, Shadow Play in the dark on a soldier (his shadow is taken at the
## end). Empty for any other key or no crowd. `level` is the slot's: the numbers are that level's.
static func veil_ringed(key: String, crowd: Crowd, at: Vector2, dark: bool, level := 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if crowd == null or crowd._field == null:
		return out
	var who: Array[Person] = []
	match key:
		"slumber":
			who = SlumberFx.sleepers_at(crowd._field, at, VeilRules.size("slumber", "RADIUS", dark, level))
		"cloak":
			who = CloakOfNightFx.marked_at(crowd._field, at, VeilRules.size("cloak", "MARK_R", dark, level), int(VeilRules.size("cloak", "MOST", dark, level)))
		"dreamless":
			who = DreamlessFx.victims_at(crowd._field, at, VeilRules.size("dreamless", "REACH", dark, level), int(VeilRules.size("dreamless", "MOST", dark, level)))
		"shadowplay":
			who = ShadowPlayFx.shadows_at(crowd._field, at, VeilRules.size("shadowplay", "RADIUS", dark, level))
		_:
			return out
	for p in who:
		var kill := false
		if key == "dreamless":
			kill = p.is_asleep() or p.is_shadow()
		elif key == "shadowplay":
			kill = dark and p.soldier
		out.append({"p": p, "kill": kill})
	return out


## Who falls ill when Blight takes `p` at `dark` (Crowd.in_dark() under the click, as Rules.cast() stamps it): the cast's own count.
## Blight has no ring radius (VeilRules.RING), so ring_tag() says nothing for it: the dark is asked of the crowd directly.
static func blight_ill(crowd: Crowd, p: Person, dark: bool, level := 1) -> Array[Person]:
	return BlightFx.sick_with(crowd, p, int(VeilRules.size("blight", "ILL_MOST", dark, level)),
			float(PowerBook.level_stat("blight", level, "ILL_REACH", BlightFx.ILL_REACH)))
