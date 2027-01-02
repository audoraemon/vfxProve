class_name Sfx
extends Node
## Cue catalog + pooled positional playback. Effects call play() with a ground position.

const BUS := &"SFX"
const POOL_SIZE := 40
const MAX_DISTANCE := 900.0
## A cue that varies its pitch per play ("jitter") varies its level too, up to this many dB either way, so a sound
## heard over and over (a collapse, a yelp, a hit) never repeats exactly.
const LEVEL_JITTER_DB := 1.5
## Distance (natural sound pass 2): a sound away from the camera plays through a bus that dulls it and adds a little
## room, as distance does -- SFX_Mid beyond NEAR and SFX_Far beyond FAR, measured as a share of the distance from the
## screen's centre to its corner at the current zoom. Both buses feed SFX, so the Sounds slider still rules them.
const BUS_MID := &"SFX_Mid"
const BUS_FAR := &"SFX_Far"
const NEAR := 0.45
const FAR := 0.95
## Ducking (natural sound pass 3): a big hit pulls the music and the town's beds down for a moment, so it lands with
## room around it, then lets them back up. Each cue here ducks by its dB -- less when it is further off (DUCK_REACH by
## bus) -- the deepest duck playing wins, held DUCK_HOLD seconds, falling at DUCK_ATTACK and rising at DUCK_RELEASE dB a
## second. It sets the "Duck" amplify effect on each of DUCK_BUSES, so the sliders' own levels stay untouched.
const DUCKS := {
	&"nova_boom": -8.0, &"nova_crack": -4.0, &"grav_implode": -6.0, &"orb_hit": -3.0, &"laser_fire": -4.0,
	&"glac_erupt": -5.0, &"glac_shatter": -5.0, &"hs_strike": -6.0, &"hs_erupt": -4.0, &"cf_erupt": -5.0,
	&"cf_impact": -5.0, &"ts_crash": -6.0, &"jg_slam": -6.0, &"dr_erupt": -5.0, &"dr_roar": -4.0,
	&"collapse_stone": -2.0, &"collapse_timber": -2.0, &"collapse_tree": -2.0, &"crowd_death_wave": -3.0,
	&"smite_strike": -6.0, &"scatter_burst": -4.0, &"scatter_boom": -3.0, &"solar_blaze": -6.0, &"sky_clap": -6.0, &"sky_bolt": -5.0,
	&"quake_open": -5.0, &"wf_land": -5.0, &"hg_doors": -3.0, &"hm_open": -4.0, &"deep_burst": -5.0, &"dead_door": -5.0,
	&"hd_land": -8.0, &"hd_shut": -5.0, &"v_swallow_take": -6.0,
	&"smite_crack": -6.0, &"mirror_shatter": -5.0, &"dr_burn": -4.0, &"wf_erupt": -5.0, &"wf_impact": -5.0, &"hm_erupt": -5.0, &"hg_roar": -4.0,
	&"dr_ignite": -5.0, &"gatebelow_open": -4.0, &"gatebelow_close": -5.0, &"serpent_rise": -4.0, &"tn_form": -4.0, &"drama_toll": -6.0,
	&"dom_wall": -2.0, &"dom_speak": -5.0, &"dom_crack": -3.0, &"dom_break": -6.0, &"br_return": -3.0, &"er_crash": -5.0, &"ed_tear": -5.0, &"cg_shut": -6.0,
	&"q_sealed_hit": -6.0,
}
const DUCK_BUSES := [&"Music", &"Ambience", &"WarBed"]
const DUCK_REACH := {&"SFX": 1.0, &"SFX_Mid": 0.75, &"SFX_Far": 0.5}
const DUCK_HOLD := 0.3
const DUCK_ATTACK := 120.0
const DUCK_RELEASE := 6.0
## A big hit's aftermath (natural sound pass 6): the impact cue -> [the debris that rains back down after it, seconds
## later]. Keyed by the skill tree's Ruin abilities' impacts first (Earthshatter, Dragonfire, Cinderfall, Scatter Strike,
## Smite and Wrath of the Sky, Light of Solaris, the Tornado's end), which other powers sharing a cue also get. One
## aftermath cue sounds at most every AFTER_REST seconds, so a barrage patters instead of roaring.
const AFTERMATH := {&"jg_crumble": [&"debris_big", 0.25], &"hs_fissure": [&"debris_big", 0.35], &"dr_erupt": [&"debris_big", 0.3],
	&"cf_impact": [&"debris_small", 0.15], &"orb_hit": [&"debris_small", 0.15], &"hs_strike": [&"debris_small", 0.2],
	&"nova_crack": [&"debris_small", 0.25], &"tn_dissipate": [&"debris_fall", 0.2],
	&"smite_strike": [&"debris_small", 0.2], &"sky_bolt": [&"debris_small", 0.2], &"scatter_burst": [&"debris_small", 0.15],
	&"quake_open": [&"debris_big", 0.35], &"quake_settle": [&"debris_big", 0.25], &"hd_land": [&"debris_big", 0.3],
	&"smite_crack": [&"debris_small", 0.2], &"quake_fissure": [&"debris_big", 0.35], &"wf_impact": [&"debris_small", 0.15],
	&"wf_crumble": [&"debris_big", 0.25],
	&"wf_land": [&"debris_fall", 0.2]}
const AFTER_REST := 0.5
## The echo of a great blow (docs/superpowers/specs/2026-12-31-power-sounds.md): the blow's cue -> [what comes back from the walls and the hills, in
## stereo, seconds later, dB on top of the blow's own call]. Its kind is the blow's: thunder, a blast, stone, water, fire, wind, a church or its bell. One echo cue
## sounds at most every ECHO_REST seconds, so a barrage rolls instead of piling up. `-- --echo=off` leaves out the echoes, the voices and the town's
## answer.
const ECHO := {
	&"smite_strike": [&"echo_thunder", 0.35, -3.0], &"smite_crack": [&"echo_thunder", 0.35, -3.0], &"sky_clap": [&"echo_thunder", 0.4, 2.0], &"sky_bolt": [&"echo_thunder", 0.35, -4.0],
	&"scatter_burst": [&"echo_blast", 0.28, -3.0], &"scatter_boom": [&"echo_blast", 0.35, 0.0], &"cf_erupt": [&"echo_blast", 0.4, -2.0], &"cf_impact": [&"echo_blast", 0.28, -4.0],
	&"quake_open": [&"echo_stone", 0.4, 0.0], &"quake_fissure": [&"echo_stone", 0.35, 0.0], &"dr_erupt": [&"echo_stone", 0.35, 1.0], &"dr_roar": [&"echo_blast", 0.45, -1.0],
	&"dr_ignite": [&"echo_fire", 0.3, 2.0], &"solar_blaze": [&"echo_fire", 0.35, 4.0], &"ts_crash": [&"echo_water", 0.4, 0.0],
	&"tn_form": [&"echo_wind", 1.0, -5.0], &"tn_dissipate": [&"echo_wind", 0.5, -8.0],
	&"gatebelow_open": [&"echo_stone", 1.1, -1.0], &"gatebelow_close": [&"echo_stone", 1.1, -1.0], &"serpent_rise": [&"echo_stone", 0.9, -2.0],
	&"q_anathema": [&"echo_bell", 0.5, -6.0], &"dom_wall": [&"echo_church", 0.4, -6.0], &"dom_speak": [&"echo_church", 0.45, 0.0], &"dom_break": [&"echo_church", 0.45, -2.0],
	&"q_noleave": [&"echo_bell", 1.1, -4.0], &"br_return": [&"echo_wind", 0.4, -6.0], &"er_crash": [&"echo_stone", 0.4, 0.0], &"di_bell": [&"echo_bell", 1.35, 0.0],
	&"ed_tear": [&"echo_stone", 0.4, 1.0], &"fe_posts": [&"echo_stone", 1.2, -5.0], &"cg_rise": [&"echo_bell", 1.3, -2.0], &"cg_shut": [&"echo_bell", 0.5, -1.0],
	&"q_sealed_hit": [&"echo_bell", 0.5, 0.0],
	&"lift_take": [&"echo_wind", 0.4, -2.0], &"wf_land": [&"echo_stone", 0.35, -2.0], &"wf_impact": [&"echo_blast", 0.3, 1.0], &"wf_erupt": [&"echo_fire", 0.35, 1.0],
	&"hg_doors": [&"echo_stone", 1.6, -2.0], &"hm_open": [&"echo_fire", 0.35, 2.0], &"deep_burst": [&"echo_water", 0.4, -2.0], &"dead_door": [&"echo_wind", 0.5, -8.0],
	&"hd_land": [&"echo_blast", 0.45, 1.0], &"hd_shut": [&"echo_bell", 0.5, -2.0],
	&"v_swallow_take": [&"echo_stone", 0.55, 1.0], &"v_evernight": [&"echo_wind", 1.5, -9.0],
}
const ECHO_REST := 1.2
## The god's voice under a great blow: cue -> [the god's choir, seconds later, dB on top of the blow's call], far under the blow (12 dB or more as
## played). At most one every VOICE_REST seconds, whoever's it is.
const VOICE := {
	&"smite_crack": [&"voice_ruin", 0.25, -4.0], &"scatter_boom": [&"voice_ruin", 0.25, -1.0], &"quake_open": [&"voice_ruin", 0.3, 0.0], &"dr_roar": [&"voice_ruin", 0.3, 1.0],
	&"cf_erupt": [&"voice_ruin", 0.3, -2.0], &"sky_clap": [&"voice_ruin", 0.3, 2.0], &"ts_crash": [&"voice_ruin", 0.25, -1.0], &"tn_form": [&"voice_ruin", 1.0, -6.0],
	&"solar_blaze": [&"voice_ruin", 0.2, 5.0], &"gatebelow_open": [&"voice_death", 0.8, -1.0], &"serpent_rise": [&"voice_death", 0.8, -1.0],
	&"dom_wall": [&"voice_dominion", 0.3, -5.0], &"dom_speak": [&"voice_dominion", 0.3, 0.0], &"dom_break": [&"voice_dominion", 0.3, 0.0],
	&"er_crash": [&"voice_decree", 0.3, 0.0], &"di_bell": [&"voice_decree", 1.1, 0.0], &"ed_tear": [&"voice_decree", 0.3, 0.0], &"cg_shut": [&"voice_decree", 0.3, -1.0],
	&"q_sealed_hit": [&"voice_decree", 0.3, 0.0],
	&"lift_take": [&"voice_passage", 0.15, -2.0], &"wf_impact": [&"voice_passage", 0.3, 0.0], &"hg_doors": [&"voice_passage", 1.3, -1.0], &"hm_open": [&"voice_passage", 0.25, 1.0],
	&"deep_burst": [&"voice_passage", 0.3, -1.0], &"dead_door": [&"voice_passage", 0.3, -4.0], &"hd_land": [&"voice_passage", 0.35, 0.0], &"hd_shut": [&"voice_passage", 0.3, -2.0],
	&"v_swallow_take": [&"voice_veil", 0.6, 0.0], &"v_evernight": [&"voice_veil", 1.8, -4.0],
}
const VOICE_REST := 4.0
## A blow with an echo that ducks at least so much shakes the town: `shook` tells whoever answers for it (Ambience).
const SHAKES := -5.0
signal shook(ground_pos: Vector2)

## cue -> {path | variants, db, voices, jitter, loop}
## `variants: n` expands path "..._%d.wav" to 1..n, picked at random per play.
const CATALOG := {
	&"nova_alarm": {"path": "res://assets/audio/ability/fire/nova_alarm.wav", "db": -4.0},
	&"nova_lock": {"path": "res://assets/audio/ability/fire/nova_lock.wav", "db": -3.2},
	&"nova_descent": {"path": "res://assets/audio/ability/fire/nova_descent.wav", "db": -1.9},
	&"nova_crack": {"path": "res://assets/audio/ability/fire/nova_crack.wav", "db": 2.8},
	&"nova_boom": {"path": "res://assets/audio/ability/fire/nova_boom.wav", "db": 4.9},
	&"nova_shockwave": {"path": "res://assets/audio/ability/fire/nova_shockwave.wav", "db": -0.2},
	&"nova_rumble": {"path": "res://assets/audio/ability/fire/nova_rumble.wav", "db": -6.5},
	&"nova_swell": {"path": "res://assets/audio/ability/fire/nova_swell.wav", "db": 0.5},
	&"nova_geiger": {"path": "res://assets/audio/ability/fire/nova_geiger.wav", "db": -8.0, "loop": true},
	&"orb_target": {"path": "res://assets/audio/ability/energy/orb_target.wav", "db": -4.3},
	&"orb_charge": {"path": "res://assets/audio/ability/energy/orb_charge_%d.wav", "variants": 4, "db": -5.3, "voices": 4, "jitter": 0.06},
	&"orb_hit": {"path": "res://assets/audio/ability/energy/orb_hit_%d.wav", "variants": 4, "db": 4.8, "voices": 4, "jitter": 0.08},
	&"orb_embers": {"path": "res://assets/audio/ability/energy/orb_embers.wav", "db": -8.6, "loop": true},
	&"grav_field": {"path": "res://assets/audio/ability/arcane/grav_field.wav", "db": -3.1},
	&"grav_drone": {"path": "res://assets/audio/ability/arcane/grav_drone.wav", "db": -7.2, "loop": true},
	&"grav_suction": {"path": "res://assets/audio/ability/arcane/grav_suction.wav", "db": -2.0},
	&"grav_compress": {"path": "res://assets/audio/ability/arcane/grav_compress.wav", "db": -5.6},
	&"grav_implode": {"path": "res://assets/audio/ability/arcane/grav_implode.wav", "db": 3.3},
	&"grav_arc": {"path": "res://assets/audio/ability/arcane/grav_arc_%d.wav", "variants": 4, "db": -17.7, "voices": 3, "jitter": 0.15},
	&"grav_shimmer": {"path": "res://assets/audio/ability/arcane/grav_shimmer.wav", "db": -5.6},
	&"laser_scan": {"path": "res://assets/audio/ability/energy/laser_scan.wav", "db": -7.4},
	&"laser_thrusters": {"path": "res://assets/audio/ability/energy/laser_thrusters.wav", "db": -6.4},
	&"laser_ignite": {"path": "res://assets/audio/ability/energy/laser_ignite.wav", "db": 2.5},
	&"laser_hum": {"path": "res://assets/audio/ability/energy/laser_hum.wav", "db": -7.5, "loop": true},
	&"laser_fire": {"path": "res://assets/audio/ability/energy/laser_fire.wav", "db": -13.2, "loop": true},
	&"laser_sizzle": {"path": "res://assets/audio/ability/energy/laser_sizzle_%d.wav", "variants": 3, "db": -7.7, "voices": 3, "jitter": 0.1},
	&"laser_powerdown": {"path": "res://assets/audio/ability/energy/laser_powerdown.wav", "db": -3.1},
	&"glac_rune": {"path": "res://assets/audio/ability/ice/glac_rune.wav", "db": 0.8},
	&"glac_erupt": {"path": "res://assets/audio/ability/ice/glac_erupt.wav", "db": 1.0},
	&"glac_freeze": {"path": "res://assets/audio/ability/ice/glac_freeze.wav", "db": 1.5},
	&"glac_peak": {"path": "res://assets/audio/ability/ice/glac_peak.wav", "db": 3.3},
	&"glac_wind": {"path": "res://assets/audio/ability/ice/glac_wind.wav", "db": -13.4, "loop": true},
	&"glac_shatter": {"path": "res://assets/audio/ability/ice/glac_shatter_%d.wav", "variants": 3, "db": 3.9, "voices": 4, "jitter": 0.12},
	&"hs_charge": {"path": "res://assets/audio/ability/holy/hs_charge.wav", "db": -5.3},
	&"hs_strike": {"path": "res://assets/audio/ability/holy/hs_strike.wav", "db": 1.2},
	&"hs_fissure": {"path": "res://assets/audio/ability/holy/hs_fissure.wav", "db": 4.4},
	&"hs_erupt": {"path": "res://assets/audio/ability/holy/hs_erupt_%d.wav", "variants": 4, "db": -1.2, "voices": 4, "jitter": 0.1},
	&"hs_static": {"path": "res://assets/audio/ability/holy/hs_static.wav", "db": -12.1, "loop": true},
	&"hs_rumble": {"path": "res://assets/audio/ability/holy/hs_rumble.wav", "db": -3.5},
	&"cf_rumble": {"path": "res://assets/audio/ability/fire/cf_rumble_%d.wav", "variants": 3, "db": -3.2, "voices": 2, "jitter": 0.05},
	&"cf_rise": {"path": "res://assets/audio/ability/fire/cf_rise_%d.wav", "variants": 3, "db": 2.8, "voices": 2, "jitter": 0.05},
	&"cf_erupt": {"path": "res://assets/audio/ability/fire/cf_erupt_%d.wav", "variants": 3, "db": 4.7, "voices": 2, "jitter": 0.05},
	&"cf_lava": {"path": "res://assets/audio/ability/fire/cf_lava.wav", "db": -8.7, "loop": true},
	&"cf_fall": {"path": "res://assets/audio/ability/fire/cf_fall_%d.wav", "variants": 4, "db": -9.7, "voices": 3, "jitter": 0.15},
	&"cf_impact": {"path": "res://assets/audio/ability/fire/cf_impact_%d.wav", "variants": 4, "db": 4.8, "voices": 4, "jitter": 0.1},
	&"ts_surge": {"path": "res://assets/audio/ability/water/ts_surge_%d.wav", "variants": 3, "db": -2.3, "voices": 2, "jitter": 0.05},
	&"ts_rise": {"path": "res://assets/audio/ability/water/ts_rise_%d.wav", "variants": 3, "db": -1.1, "voices": 2, "jitter": 0.05},
	&"ts_roar": {"path": "res://assets/audio/ability/water/ts_roar_%d.wav", "variants": 3, "db": -1.1, "voices": 2, "jitter": 0.05},
	&"ts_crash": {"path": "res://assets/audio/ability/water/ts_crash_%d.wav", "variants": 3, "db": 4.0, "voices": 2, "jitter": 0.05},
	&"ts_drip": {"path": "res://assets/audio/ability/water/ts_drip_%d.wav", "variants": 3, "db": 2.8, "voices": 2, "jitter": 0.05},
	&"tn_gust": {"path": "res://assets/audio/ability/wind/tn_gust_%d.wav", "variants": 4, "db": -5.9, "voices": 3, "jitter": 0.12},
	&"tn_form": {"path": "res://assets/audio/ability/wind/tn_form_%d.wav", "variants": 3, "db": -2.9, "voices": 2, "jitter": 0.05},
	&"tn_wind": {"path": "res://assets/audio/ability/wind/tn_wind.wav", "db": -0.5, "loop": true},
	&"tn_dissipate": {"path": "res://assets/audio/ability/wind/tn_dissipate_%d.wav", "variants": 3, "db": -11.0, "voices": 2, "jitter": 0.05},
	&"jg_rumble": {"path": "res://assets/audio/ability/holy/jg_rumble.wav", "db": -4.4},
	&"jg_hands": {"path": "res://assets/audio/ability/holy/jg_hands.wav", "db": -1.5},
	&"jg_rise": {"path": "res://assets/audio/ability/holy/jg_rise.wav", "db": 1.2},
	&"jg_punch": {"path": "res://assets/audio/ability/holy/jg_punch_%d.wav", "variants": 3, "db": 1.0, "voices": 3, "jitter": 0.08},
	&"jg_windup": {"path": "res://assets/audio/ability/holy/jg_windup.wav", "db": -1.3},
	&"jg_slam": {"path": "res://assets/audio/ability/holy/jg_slam.wav", "db": -0.9},
	&"jg_crumble": {"path": "res://assets/audio/ability/holy/jg_crumble.wav", "db": -5.6},
	&"dr_rumble": {"path": "res://assets/audio/ability/fire/dr_rumble_%d.wav", "variants": 3, "db": -5.3, "voices": 2, "jitter": 0.05},
	&"dr_erupt": {"path": "res://assets/audio/ability/fire/dr_erupt_%d.wav", "variants": 3, "db": 4.0, "voices": 2, "jitter": 0.05},
	&"dr_roar": {"path": "res://assets/audio/ability/fire/dr_roar_%d.wav", "variants": 3, "db": 2.7, "voices": 2, "jitter": 0.05},
	&"dr_inhale": {"path": "res://assets/audio/ability/fire/dr_inhale_%d.wav", "variants": 3, "db": -0.2, "voices": 2, "jitter": 0.05},
	&"dr_ignite": {"path": "res://assets/audio/ability/fire/dr_ignite_%d.wav", "variants": 3, "db": 2.1, "voices": 2, "jitter": 0.05},
	&"dr_breath": {"path": "res://assets/audio/ability/fire/dr_breath.wav", "db": -3.7, "loop": true},
	&"dr_sink": {"path": "res://assets/audio/ability/fire/dr_sink_%d.wav", "variants": 3, "db": -5.5, "voices": 2, "jitter": 0.05},
	&"laser_depart": {"path": "res://assets/audio/ability/energy/laser_depart.wav", "db": -6.5},
	# The quiet powers' own sounds, part I (v0.11.2 Task 13, spec 2.3; tools/audio/foley/ability/quiet/): a cast cue q_<key> each, and a q_<key>_hit
	# where the power has a moment of effect. Levels measured by tools/audio/loudness.py: every cast plays between the quiet floor and the loud median + 2.
	&"q_doom": {"path": "res://assets/audio/ability/quiet/q_doom_%d.wav", "variants": 3, "db": 0.0},
	&"q_doom_hit": {"path": "res://assets/audio/ability/quiet/q_doom_hit_%d.wav", "variants": 4, "db": -0.4, "voices": 3, "jitter": 0.06},
	&"q_blight": {"path": "res://assets/audio/ability/quiet/q_blight_%d.wav", "variants": 3, "db": 0.5},
	&"q_blight_hit": {"path": "res://assets/audio/ability/quiet/q_blight_hit_%d.wav", "variants": 4, "db": -0.2, "voices": 3, "jitter": 0.08},
	&"q_deathmark": {"path": "res://assets/audio/ability/quiet/q_deathmark_%d.wav", "variants": 3, "db": -0.2},
	&"q_deathmark_hit": {"path": "res://assets/audio/ability/quiet/q_deathmark_hit_%d.wav", "variants": 3, "db": -0.7},
	# Raise the Dead (Death I, tools/audio/foley/ability/death/): the dead getting up -- bone grinding under a cold low choir's breath -- and
	# the spirit's wail (its rising).
	&"raise_rise": {"path": "res://assets/audio/ability/death/raise_rise_%d.wav", "variants": 3, "db": 0.0},
	&"raise_wail": {"path": "res://assets/audio/ability/death/raise_wail_%d.wav", "variants": 3, "db": 0.0},
	# Gravecall (Death II): three spirits called up out of the ground -- a ghostly chorus of moans over cold breath.
	&"gravecall_rise": {"path": "res://assets/audio/ability/death/gravecall_rise_%d.wav", "variants": 3, "db": 0.0},
	# Corpse Guise (Death III, quiet): a near-inaudible cold breath, barely over the quiet floor.
	&"q_guise": {"path": "res://assets/audio/ability/quiet/q_guise_%d.wav", "variants": 3, "db": 0.0},
	# Walking Corpse (Death III, quiet): a body gets up -- a shuffle of cloth and a stiff joint's creak, under the quiet floor's edge.
	&"q_walker": {"path": "res://assets/audio/ability/quiet/q_walker_%d.wav", "variants": 3, "db": 0.0},
	# The Gate Below (Death IV): the ground opening -- a deep rumble, stone grinding, a cold choir's breath -- and its closing, ground
	# grinding shut under a wraith's wail.
	&"gatebelow_open": {"path": "res://assets/audio/ability/death/gatebelow_open_%d.wav", "variants": 3, "db": 2.0},
	&"gatebelow_close": {"path": "res://assets/audio/ability/death/gatebelow_close_%d.wav", "variants": 3, "db": 1.0},
	# Pale Reign (Death IV): the colour going out of a district -- a low choir held under a great bell's slow toll.
	&"pale_drone": {"path": "res://assets/audio/ability/death/pale_drone_%d.wav", "variants": 3, "db": 0.0},
	# The Pale Serpent (Death V): bursting up out of the ground in a gust of wind and a flurry of great wings; then the long
	# rush of wind over feathers as it glides.
	&"serpent_rise": {"path": "res://assets/audio/ability/death/serpent_rise_%d.wav", "variants": 3, "db": 1.5},
	&"serpent_glide": {"path": "res://assets/audio/ability/death/serpent_glide.wav", "db": 0.0},
	# Grave Tide (Death V): the town's dead getting up at once -- a deep grinding of bones under the earth's rumble and a low
	# choir; the bone giant's heavy step, a thud and a rattle of bones.
	&"gravetide_rise": {"path": "res://assets/audio/ability/death/gravetide_rise_%d.wav", "variants": 3, "db": 2.5},
	&"giant_step": {"path": "res://assets/audio/ability/death/giant_step_%d.wav", "variants": 3, "db": 2.0},
	&"q_pestilence": {"path": "res://assets/audio/ability/quiet/q_pestilence_%d.wav", "variants": 3, "db": 1.2},
	&"q_ember": {"path": "res://assets/audio/ability/quiet/q_ember_%d.wav", "variants": 3, "db": -0.8, "voices": 2, "jitter": 0.05},
	&"q_ember_hit": {"path": "res://assets/audio/ability/quiet/q_ember_hit_%d.wav", "variants": 3, "db": 2.8, "voices": 2, "jitter": 0.05},
	&"q_noleave": {"path": "res://assets/audio/ability/quiet/q_noleave_%d.wav", "variants": 3, "db": 0.5, "voices": 2, "jitter": 0.01},
	&"q_belllies": {"path": "res://assets/audio/ability/quiet/q_belllies.wav", "db": 1.2},
	&"q_magnify": {"path": "res://assets/audio/ability/quiet/q_magnify.wav", "db": -1.3},
	&"q_abolition": {"path": "res://assets/audio/ability/quiet/q_abolition.wav", "db": 1.0},
	&"q_redefine": {"path": "res://assets/audio/ability/quiet/q_redefine_%d.wav", "variants": 3, "db": 3.5, "voices": 2, "jitter": 0.05},
	&"q_bound": {"path": "res://assets/audio/ability/quiet/q_bound_%d.wav", "variants": 3, "db": 0.5, "voices": 2, "jitter": 0.05},
	# The Sealed Verdict: a quill writing a district into the brass ledger, the clasp shut on it; and its one bell stroke.
	&"q_sealed": {"path": "res://assets/audio/ability/quiet/q_sealed_%d.wav", "variants": 3, "db": 0.5, "voices": 2, "jitter": 0.05},
	&"q_sealed_hit": {"path": "res://assets/audio/ability/quiet/q_sealed_hit_%d.wav", "variants": 3, "db": 2.0, "voices": 2, "jitter": 0.01},
	&"q_unseen": {"path": "res://assets/audio/ability/quiet/q_unseen_%d.wav", "variants": 3, "db": 1.0},
	# The Veil's seven (Veil authority powers spec 6; redone 2027-01-02, tools/audio/veil_powers.py): the silent god's cues are quiet, low and close --
	# heavy cloth, a breath that goes in, cold air along the stones -- never a bang, a scream or an alarm. A cast cue v_<key> each, a loop (_hold) for what
	# stands over a place, and an end. None ducks the music or has an aftermath; the Swallowing Dark's are below. What the dark does to the town's own sound: VeilHush.
	&"v_slumber": {"path": "res://assets/audio/ability/veil/v_slumber_%d.wav", "variants": 3, "db": 0.0},
	&"v_slumber_hold": {"path": "res://assets/audio/ability/veil/v_slumber_hold.wav", "db": 0.0, "voices": 2, "loop": true},
	&"v_cloak": {"path": "res://assets/audio/ability/veil/v_cloak_%d.wav", "variants": 3, "db": 1.6},
	&"v_cloak_off": {"path": "res://assets/audio/ability/veil/v_cloak_off_%d.wav", "variants": 3, "db": 0.0, "voices": 2, "jitter": 0.04},
	&"v_pale_eye": {"path": "res://assets/audio/ability/veil/v_pale_eye_%d.wav", "variants": 3, "db": 2.8, "voices": 1, "jitter": 0.04},
	&"v_dreamless": {"path": "res://assets/audio/ability/veil/v_dreamless_%d.wav", "variants": 3, "db": 1.0},
	&"v_dreamless_end": {"path": "res://assets/audio/ability/veil/v_dreamless_end_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"v_dread": {"path": "res://assets/audio/ability/veil/v_dread_%d.wav", "variants": 3, "db": 0.9},
	&"v_dread_hold": {"path": "res://assets/audio/ability/veil/v_dread_hold.wav", "db": 0.0, "voices": 2, "loop": true},
	&"v_dread_sink": {"path": "res://assets/audio/ability/veil/v_dread_sink_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"v_shadowplay": {"path": "res://assets/audio/ability/veil/v_shadowplay_%d.wav", "variants": 3, "db": -0.3},
	&"v_shadow_down": {"path": "res://assets/audio/ability/veil/v_shadow_down_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"q_unseen_hold": {"path": "res://assets/audio/ability/quiet/q_unseen_hold.wav", "db": 0.0, "voices": 2, "loop": true},
	&"q_unseen_off": {"path": "res://assets/audio/ability/quiet/q_unseen_off_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	# The Swallowing Dark (review pass 2, spec 4: "need more powerful sound effect"): the one Veil power the god hears as a doomsday. The ground
	# sighs open; a slow pull with stones going over the edge while the circle grows (a loop the effect swells with the circle); everything drawn in
	# over the heave, which ends on the fold; and the fold's hit (under the ground, then the ground comes down on it; it ducks the music as the other
	# doomsdays do). The town hears none of it.
	&"v_swallow": {"path": "res://assets/audio/ability/veil/v_swallow.wav", "db": 0.9},
	&"v_swallow_loop": {"path": "res://assets/audio/ability/veil/v_swallow_loop.wav", "db": 0.4, "loop": true, "voices": 1},
	&"v_swallow_heave": {"path": "res://assets/audio/ability/veil/v_swallow_heave.wav", "db": 1.8, "voices": 1},
	&"v_swallow_take": {"path": "res://assets/audio/ability/veil/v_swallow_take.wav", "db": 4.4},
	# Evernight: the night runs out over the town, lamp after lamp pinched out; it is held (people hum with closed mouths), someone is gone, a torch goes
	# under, and the air comes back.
	&"v_evernight": {"path": "res://assets/audio/ability/veil/v_evernight_%d.wav", "variants": 3, "db": 1.6},
	&"v_evernight_loop": {"path": "res://assets/audio/ability/veil/v_evernight_loop.wav", "db": 1.5, "loop": true, "voices": 1},
	&"v_night_take": {"path": "res://assets/audio/ability/veil/v_night_take_%d.wav", "variants": 5, "db": 0.0, "voices": 2, "jitter": 0.05},
	&"v_night_flare": {"path": "res://assets/audio/ability/veil/v_night_flare_%d.wav", "variants": 3, "db": 0.0, "voices": 2, "jitter": 0.05},
	&"v_dawn": {"path": "res://assets/audio/ability/veil/v_dawn_%d.wav", "variants": 3, "db": 0.0},
	&"q_blight_ill": {"path": "res://assets/audio/ability/veil/q_blight_ill_%d.wav", "variants": 3, "db": 0.7, "voices": 2, "jitter": 0.05},
	&"q_clearmind": {"path": "res://assets/audio/ability/quiet/q_clearmind_%d.wav", "variants": 3, "db": 1.8},
	&"q_anathema": {"path": "res://assets/audio/ability/quiet/q_anathema_%d.wav", "variants": 3, "db": 0.2},
	&"q_sanctuary": {"path": "res://assets/audio/ability/quiet/q_sanctuary_%d.wav", "variants": 3, "db": 0.7},
	&"q_skylift": {"path": "res://assets/audio/ability/quiet/q_skylift_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"q_allroads": {"path": "res://assets/audio/ability/quiet/q_allroads_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"q_yesterday": {"path": "res://assets/audio/ability/quiet/q_yesterday.wav", "db": 0.0},
	&"q_everydoor": {"path": "res://assets/audio/ability/quiet/q_everydoor.wav", "db": 0.0},
	&"q_fargate": {"path": "res://assets/audio/ability/quiet/q_fargate_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"q_foldward": {"path": "res://assets/audio/ability/quiet/q_foldward_%d.wav", "variants": 3, "db": 0.0, "voices": 2},
	&"q_saint": {"path": "res://assets/audio/ability/quiet/q_saint_%d.wav", "variants": 3, "db": 0.3},
	&"q_curfew": {"path": "res://assets/audio/ability/quiet/q_curfew.wav", "db": 0.0},
	&"q_thorns": {"path": "res://assets/audio/ability/quiet/q_thorns.wav", "db": -0.2},
	&"q_thorns_hit": {"path": "res://assets/audio/ability/quiet/q_thorns_hit_%d.wav", "variants": 4, "db": -2.1, "voices": 3, "jitter": 0.08},
	&"q_mirror": {"path": "res://assets/audio/ability/quiet/q_mirror_%d.wav", "variants": 3, "db": -0.7, "voices": 2},
	&"q_mirror_hit": {"path": "res://assets/audio/ability/quiet/q_mirror_hit_%d.wav", "variants": 4, "db": -3.6, "voices": 3, "jitter": 0.08},
	&"q_madness": {"path": "res://assets/audio/ability/quiet/q_madness_%d.wav", "variants": 3, "db": -0.3},
	&"q_madness_hit": {"path": "res://assets/audio/ability/quiet/q_madness_hit_%d.wav", "variants": 4, "db": -0.8, "voices": 3, "jitter": 0.06},
	# The powers' sounds above are recordings over tools/audio/synth.py's renders (tools/audio/foley/ability/<element>/,
	# built by tools/audio/foley.py). Below, the rest, sorted by kind into assets/audio/<category>/:
	# Interface: made with GodotSfxr (tools/audio/sfxr/ui/, baked by tools/audio/sfxr_bake.gd).
	&"ui_hover": {"path": "res://assets/audio/ui/ui_hover.wav", "db": -7.6},
	&"ui_click": {"path": "res://assets/audio/ui/ui_click.wav", "db": -6.7},
	&"ui_focus": {"path": "res://assets/audio/ui/ui_focus.wav", "db": -8.8},
	&"ui_back": {"path": "res://assets/audio/ui/ui_back.wav", "db": -0.5},
	&"ui_buzz": {"path": "res://assets/audio/ui/ui_buzz.wav", "db": -5.5},
	&"ui_pause": {"path": "res://assets/audio/ui/ui_pause.wav", "db": -2.6},
	&"ui_resume": {"path": "res://assets/audio/ui/ui_resume.wav", "db": -3.1},
	&"ui_mode": {"path": "res://assets/audio/ui/ui_mode.wav", "db": -4.9},
	&"ui_ready": {"path": "res://assets/audio/ui/ui_ready.wav", "db": 0.0},
	&"ui_notice": {"path": "res://assets/audio/ui/ui_notice.wav", "db": -9.8},
	&"ui_surge": {"path": "res://assets/audio/ui/ui_surge.wav", "db": -2.0},
	&"ui_manifest": {"path": "res://assets/audio/ui/ui_manifest.wav", "db": 0.0},
	&"ui_win": {"path": "res://assets/audio/ui/ui_win.wav", "db": -5.0},
	&"ui_lose": {"path": "res://assets/audio/ui/ui_lose.wav", "db": -7.0},
	# Citizens and soldiers: recordings (tools/audio/foley/citizen/, built by tools/audio/foley.py).
	&"cit_yelp": {"path": "res://assets/audio/citizen/cit_yelp_%d.wav", "variants": 4, "db": -9.5, "voices": 4, "jitter": 0.12},
	&"cit_shout": {"path": "res://assets/audio/citizen/cit_shout_%d.wav", "variants": 3, "db": -10.0, "voices": 3, "jitter": 0.1},
	&"cit_scream": {"path": "res://assets/audio/citizen/cit_scream_%d.wav", "variants": 3, "db": -8.0, "voices": 3, "jitter": 0.08},
	# The crowd in a panic (natural sound pass 3): three long beds the Ambience mixes by the panic level -- an uneasy
	# murmur, people running and yelling, the whole town in chaos -- and single cries from running people near the camera.
	&"crowd_unrest": {"path": "res://assets/audio/citizen/crowd_unrest.wav", "db": -10.0, "loop": true},
	&"crowd_panic": {"path": "res://assets/audio/citizen/crowd_panic.wav", "db": -10.5, "loop": true},
	&"crowd_chaos": {"path": "res://assets/audio/citizen/crowd_chaos.wav", "db": -10.4, "loop": true},
	&"crowd_cry": {"path": "res://assets/audio/citizen/crowd_cry_%d.wav", "variants": 18, "db": -9.0, "voices": 4, "jitter": 0.06},
	# The town's children (Children): a frightened child cries out in place of a grown-up's cry (Ambience._cries()), and by day one
	# near the camera laughs or shrieks at play (Ambience._child_call()).
	&"child_cry": {"path": "res://assets/audio/citizen/child_cry_%d.wav", "variants": 5, "db": -8.8, "voices": 3, "jitter": 0.06},
	&"child_play": {"path": "res://assets/audio/citizen/child_play_%d.wav", "variants": 6, "db": -3.0, "voices": 2, "jitter": 0.05},
	&"sol_rally": {"path": "res://assets/audio/citizen/sol_rally.wav", "db": -3.5},
	# Soldiers at work (natural sound pass 5): a spear's thrust, a shouted order; a citizen's blow. (Their march was removed.)
	&"sol_strike": {"path": "res://assets/audio/citizen/sol_strike_%d.wav", "variants": 5, "db": -0.1, "voices": 3, "jitter": 0.06},
	&"cit_blow": {"path": "res://assets/audio/citizen/cit_blow_%d.wav", "variants": 4, "db": -2.4, "voices": 3, "jitter": 0.08},
	&"sol_order": {"path": "res://assets/audio/citizen/sol_order_%d.wav", "variants": 6, "db": -5.4, "voices": 2, "jitter": 0.03},
	# The town's dogs and cats (AnimalVoices): each breed speaks at its own pitch.
	&"dog_bark": {"path": "res://assets/audio/animal/dog_bark_%d.wav", "variants": 10, "db": -0.9, "voices": 3, "jitter": 0.04},
	&"dog_growl": {"path": "res://assets/audio/animal/dog_growl_%d.wav", "variants": 3, "db": -0.1, "voices": 2, "jitter": 0.04},
	&"dog_yelp": {"path": "res://assets/audio/animal/dog_yelp_%d.wav", "variants": 4, "db": -1.4, "voices": 3, "jitter": 0.04},
	&"cat_meow": {"path": "res://assets/audio/animal/cat_meow_%d.wav", "variants": 8, "db": -4.6, "voices": 2, "jitter": 0.04},
	&"cat_hiss": {"path": "res://assets/audio/animal/cat_hiss_%d.wav", "variants": 3, "db": -3.9, "voices": 2, "jitter": 0.04},
	&"cat_yowl": {"path": "res://assets/audio/animal/cat_yowl_%d.wav", "variants": 3, "db": -0.6, "voices": 2, "jitter": 0.04},
	# A death on every kill (v0.11.2, DeathVoices): a citizen's cry and fall, a soldier's grunt and mail, a quiet body's slump,
	# and the roar of a crowd falling at once. Levels measured by tools/audio/loudness.py (spec 6.3 row 4): cit_death and sol_death at the loud median - 4, cit_fall at - 9, the wave under the median.
	&"cit_death": {"path": "res://assets/audio/citizen/cit_death_%d.wav", "variants": 5, "db": -4.4, "voices": 4, "jitter": 0.1},
	&"cit_fall": {"path": "res://assets/audio/citizen/cit_fall_%d.wav", "variants": 4, "db": 1.8, "voices": 3, "jitter": 0.1},
	&"child_death": {"path": "res://assets/audio/citizen/child_death_%d.wav", "variants": 3, "db": -7.2, "voices": 3, "jitter": 0.08},
	&"sol_death": {"path": "res://assets/audio/citizen/sol_death_%d.wav", "variants": 3, "db": -4.2, "voices": 4, "jitter": 0.1},
	&"crowd_death_wave": {"path": "res://assets/audio/citizen/crowd_death_wave_%d.wav", "variants": 2, "db": -2.0, "voices": 2, "jitter": 0.08},
	# The quiet powers' own cast cues, part II (v0.11.2 Task 14; spec 2.3): one per power, none shared, each at a played level in [QUIET_FLOOR, loud median + 2] (tools/audio/loudness.py).
	&"q_whisper": {"path": "res://assets/audio/ability/quiet/q_whisper_%d.wav", "variants": 3, "db": -1.9},
	&"q_wisp": {"path": "res://assets/audio/ability/quiet/q_wisp_%d.wav", "variants": 3, "db": -0.1},
	&"q_discord": {"path": "res://assets/audio/ability/quiet/q_discord_%d.wav", "variants": 3, "db": -0.2},
	&"q_congregation": {"path": "res://assets/audio/ability/quiet/q_congregation.wav", "db": 0.0},
	&"q_oath": {"path": "res://assets/audio/ability/quiet/q_oath.wav", "db": -0.7},
	&"q_echo": {"path": "res://assets/audio/ability/quiet/q_echo.wav", "db": -0.4},
	&"q_turncoat": {"path": "res://assets/audio/ability/quiet/q_turncoat.wav", "db": -1.8},
	&"q_hatred": {"path": "res://assets/audio/ability/quiet/q_hatred.wav", "db": -0.8},
	&"q_priority": {"path": "res://assets/audio/ability/quiet/q_priority.wav", "db": 0.2},
	&"q_verdict": {"path": "res://assets/audio/ability/quiet/q_verdict.wav", "db": 0.0},
	&"q_verdict_hit": {"path": "res://assets/audio/ability/quiet/q_verdict_hit.wav", "db": 0.0},
	&"q_delusion": {"path": "res://assets/audio/ability/quiet/q_delusion.wav", "db": -2.5},
	&"q_voice": {"path": "res://assets/audio/ability/quiet/q_voice_%d.wav", "variants": 3, "db": 0.4},
	# Decree's loud powers (tools/audio/foley/ability/decree/): Breathing Is Prohibited's hollow, airless hush.
	&"br_hush": {"path": "res://assets/audio/ability/decree/br_hush_%d.wav", "variants": 3, "db": 3.3, "voices": 2, "jitter": 0.05},
	# Erasing Distance: a cloth tear as the seam runs and the fold draws in, and the crash as it shuts.
	&"er_tear": {"path": "res://assets/audio/ability/decree/er_tear_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.05},
	&"er_crash": {"path": "res://assets/audio/ability/decree/er_crash_%d.wav", "variants": 3, "db": 2.3, "voices": 2, "jitter": 0.05},
	# Disorder's crooked bell: two chimes a little out of tune with each other, and a lower toll that does not fit, struck as
	# the crooked bell is seen to toll (0.85 s).
	&"di_bell": {"path": "res://assets/audio/ability/decree/di_bell_%d.wav", "variants": 3, "db": 1.8, "voices": 2, "jitter": 0.01},
	# Eminent Domain: a low groan as the strip is claimed, then the demolition roar as everything on it comes down.
	&"ed_roar": {"path": "res://assets/audio/ability/decree/ed_roar_%d.wav", "variants": 3, "db": 2.5, "voices": 2, "jitter": 0.05},
	# Fenced Rule: iron posts driven into the ground one after another round the ring, the last struck home with a long ring.
	&"fe_posts": {"path": "res://assets/audio/ability/decree/fe_posts_%d.wav", "variants": 3, "db": 3.5, "voices": 2, "jitter": 0.05},
	# The Closing Cage: the brass bars rise out of the ground with a clang and begin to grind; the grind of them closing in
	# (a loop, faded out at the end); and the cage shutting on its middle.
	&"cg_rise": {"path": "res://assets/audio/ability/decree/cg_rise_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.01},
	&"cg_grind": {"path": "res://assets/audio/ability/decree/cg_grind.wav", "db": 0.0, "loop": true},
	&"cg_shut": {"path": "res://assets/audio/ability/decree/cg_shut_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.01},
	# Buildings and the town: recordings (tools/audio/foley/building/). A building or tree coming down (Town plays them) is capped at four voices each, so a
	# stone rain felling a dozen things at once is a roar, not a pile-up.
	&"collapse_stone": {"path": "res://assets/audio/building/collapse_stone_%d.wav", "variants": 5, "db": -0.1, "voices": 4, "jitter": 0.08},
	&"collapse_timber": {"path": "res://assets/audio/building/collapse_timber_%d.wav", "variants": 5, "db": -0.7, "voices": 4, "jitter": 0.08},
	&"collapse_tree": {"path": "res://assets/audio/building/collapse_tree_%d.wav", "variants": 5, "db": -0.3, "voices": 4, "jitter": 0.1},
	&"town_bell": {"path": "res://assets/audio/building/town_bell.wav", "db": -1.5},
	# Dominion's own moments: a church waking -- glass, organ, high voices (docs/superpowers/specs/2027-01-01-holy-power-sounds.md).
	&"dom_trance": {"path": "res://assets/audio/ability/dominion/dom_trance_%d.wav", "variants": 3, "db": -2.0, "voices": 2},
	&"dom_sinner": {"path": "res://assets/audio/ability/dominion/dom_sinner_%d.wav", "variants": 3, "db": 0.9, "voices": 2},
	&"dom_bind": {"path": "res://assets/audio/ability/dominion/dom_bind_%d.wav", "variants": 3, "db": -1.5, "voices": 2},
	&"dom_wall": {"path": "res://assets/audio/ability/dominion/dom_wall_%d.wav", "variants": 3, "db": -2.0, "voices": 2},
	&"dom_hallowed": {"path": "res://assets/audio/ability/dominion/dom_hallowed_%d.wav", "variants": 3, "db": -0.9, "voices": 2},
	&"dom_mark": {"path": "res://assets/audio/ability/dominion/dom_mark_%d.wav", "variants": 3, "db": -1.9, "voices": 2},
	&"dom_speak": {"path": "res://assets/audio/ability/dominion/dom_speak_%d.wav", "variants": 3, "db": 0.7, "voices": 2},
	&"dom_strain": {"path": "res://assets/audio/ability/dominion/dom_strain_%d.wav", "variants": 3, "db": -3.6, "voices": 2},
	&"dom_break": {"path": "res://assets/audio/ability/dominion/dom_break_%d.wav", "variants": 3, "db": -0.7, "voices": 2},
	# What is heard for as long as a window of light stands (Clear Mind, Sacred Sanctuary), and when a cloud draws over it.
	&"dom_hold_calm": {"path": "res://assets/audio/ability/dominion/dom_hold_calm.wav", "db": -5.0, "voices": 2, "loop": true},
	&"dom_hold_ward": {"path": "res://assets/audio/ability/dominion/dom_hold_ward.wav", "db": -5.0, "voices": 2, "loop": true},
	&"dom_close": {"path": "res://assets/audio/ability/dominion/dom_close_%d.wav", "variants": 3, "db": -4.0, "voices": 2},
	# Ruin's own (skill-tree sound audit): Smite, Scatter Strike, Light of Solaris, Wrath of the Sky, Earthshatter.
	&"smite_call": {"path": "res://assets/audio/ability/ruin/smite_call_%d.wav", "variants": 3, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"smite_strike": {"path": "res://assets/audio/ability/ruin/smite_strike_%d.wav", "variants": 3, "db": 0.9, "voices": 4, "jitter": 0.08},
	&"scatter_mark": {"path": "res://assets/audio/ability/ruin/scatter_mark_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.05},
	&"scatter_draw": {"path": "res://assets/audio/ability/ruin/scatter_draw_%d.wav", "variants": 3, "db": 0.3, "voices": 2, "jitter": 0.05},
	&"scatter_burst": {"path": "res://assets/audio/ability/ruin/scatter_burst_%d.wav", "variants": 4, "db": -1.8, "voices": 4, "jitter": 0.08},
	&"scatter_boom": {"path": "res://assets/audio/ability/ruin/scatter_boom_%d.wav", "variants": 3, "db": 4.2, "voices": 2, "jitter": 0.05},
	&"solar_call": {"path": "res://assets/audio/ability/ruin/solar_call_%d.wav", "variants": 3, "db": 1.1, "voices": 2},
	&"solar_blaze": {"path": "res://assets/audio/ability/ruin/solar_blaze_%d.wav", "variants": 3, "db": 6.0, "voices": 2},
	&"solar_burn": {"path": "res://assets/audio/ability/ruin/solar_burn.wav", "db": 0.2, "loop": true},
	&"solar_fade": {"path": "res://assets/audio/ability/ruin/solar_fade_%d.wav", "variants": 3, "db": 4.2, "voices": 2},
	&"sky_gather": {"path": "res://assets/audio/ability/ruin/sky_gather_%d.wav", "variants": 3, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"sky_rain": {"path": "res://assets/audio/ability/ruin/sky_rain.wav", "db": -6.2, "loop": true},
	&"sky_clap": {"path": "res://assets/audio/ability/ruin/sky_clap_%d.wav", "variants": 3, "db": 7.3, "voices": 2, "jitter": 0.05},
	&"sky_bolt": {"path": "res://assets/audio/ability/ruin/sky_bolt_%d.wav", "variants": 4, "db": -0.7, "voices": 4, "jitter": 0.08},
	&"sky_roll": {"path": "res://assets/audio/ability/ruin/sky_roll_%d.wav", "variants": 3, "db": 3.9, "voices": 4, "jitter": 0.08},
	&"sky_clear": {"path": "res://assets/audio/ability/ruin/sky_clear_%d.wav", "variants": 3, "db": -2.6, "voices": 2, "jitter": 0.05},
	&"quake_groan": {"path": "res://assets/audio/ability/ruin/quake_groan_%d.wav", "variants": 3, "db": 1.5, "voices": 2, "jitter": 0.05},
	&"quake_open": {"path": "res://assets/audio/ability/ruin/quake_open_%d.wav", "variants": 3, "db": 0.0, "voices": 2, "jitter": 0.05},
	&"quake_run": {"path": "res://assets/audio/ability/ruin/quake_run_%d.wav", "variants": 3, "db": -5.7, "voices": 4, "jitter": 0.08},
	&"quake_settle": {"path": "res://assets/audio/ability/ruin/quake_settle_%d.wav", "variants": 3, "db": -5.4, "voices": 2, "jitter": 0.05},
	# Passage's own (skill-tree sound audit): Skylift, Windfall, Hound Gate, Hellmouth Spark, Door to the Deep, Doors of the
	# Dead, Heaven's Door, and the hellhounds, demons and ghosts that come through them.
	&"lift_beam": {"path": "res://assets/audio/ability/passage/lift_beam_%d.wav", "variants": 3, "db": -2.8, "voices": 2},
	&"lift_take": {"path": "res://assets/audio/ability/passage/lift_take_%d.wav", "variants": 3, "db": 4.0, "voices": 2},
	&"lift_drop": {"path": "res://assets/audio/ability/passage/lift_drop_%d.wav", "variants": 3, "db": 0.3, "voices": 2, "jitter": 0.05},
	&"wf_portal": {"path": "res://assets/audio/ability/passage/wf_portal_%d.wav", "variants": 3, "db": -6.7, "voices": 2, "jitter": 0.05},
	&"wf_land": {"path": "res://assets/audio/ability/passage/wf_land_%d.wav", "variants": 3, "db": -0.5, "voices": 2, "jitter": 0.05},
	&"wf_settle": {"path": "res://assets/audio/ability/passage/wf_settle_%d.wav", "variants": 3, "db": -2.8, "voices": 4, "jitter": 0.08},
	&"wf_burst": {"path": "res://assets/audio/ability/passage/wf_burst_%d.wav", "variants": 3, "db": -0.4, "voices": 2, "jitter": 0.05},
	&"wf_loot": {"path": "res://assets/audio/ability/passage/wf_loot_%d.wav", "variants": 3, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"wf_plague": {"path": "res://assets/audio/ability/passage/wf_plague_%d.wav", "variants": 3, "db": 0.4, "voices": 2, "jitter": 0.05},
	&"hound_howl": {"path": "res://assets/audio/ability/passage/hound_howl_%d.wav", "variants": 4, "db": 1.2, "voices": 4, "jitter": 0.08},
	&"hound_burn": {"path": "res://assets/audio/ability/passage/hound_burn_%d.wav", "variants": 3, "db": 2.3, "voices": 2, "jitter": 0.05},
	&"hound_die": {"path": "res://assets/audio/ability/passage/hound_die_%d.wav", "variants": 2, "db": 2.9, "voices": 3, "jitter": 0.08},
	&"hg_rise": {"path": "res://assets/audio/ability/passage/hg_rise_%d.wav", "variants": 3, "db": -3.7, "voices": 2, "jitter": 0.05},
	&"hg_doors": {"path": "res://assets/audio/ability/passage/hg_doors_%d.wav", "variants": 3, "db": 2.2, "voices": 2, "jitter": 0.05},
	&"hg_settle": {"path": "res://assets/audio/ability/passage/hg_settle_%d.wav", "variants": 3, "db": -1.0, "voices": 2, "jitter": 0.05},
	&"hg_shut": {"path": "res://assets/audio/ability/passage/hg_shut_%d.wav", "variants": 3, "db": 1.3, "voices": 2, "jitter": 0.05},
	&"hg_sink": {"path": "res://assets/audio/ability/passage/hg_sink_%d.wav", "variants": 3, "db": -6.1, "voices": 2, "jitter": 0.05},
	&"hm_tear": {"path": "res://assets/audio/ability/passage/hm_tear_%d.wav", "variants": 3, "db": -5.2, "voices": 2, "jitter": 0.05},
	&"hm_open": {"path": "res://assets/audio/ability/passage/hm_open_%d.wav", "variants": 3, "db": 5.0, "voices": 2, "jitter": 0.05},
	&"hm_roar": {"path": "res://assets/audio/ability/passage/hm_roar.wav", "db": 0.5, "loop": true},
	&"hm_pulse": {"path": "res://assets/audio/ability/passage/hm_pulse_%d.wav", "variants": 3, "db": -8.6, "voices": 4, "jitter": 0.08},
	&"hm_shut": {"path": "res://assets/audio/ability/passage/hm_shut_%d.wav", "variants": 3, "db": -0.1, "voices": 2, "jitter": 0.05},
	&"deep_open": {"path": "res://assets/audio/ability/passage/deep_open_%d.wav", "variants": 3, "db": -4.4, "voices": 2, "jitter": 0.05},
	&"deep_burst": {"path": "res://assets/audio/ability/passage/deep_burst_%d.wav", "variants": 3, "db": -0.9, "voices": 2, "jitter": 0.05},
	&"deep_spread": {"path": "res://assets/audio/ability/passage/deep_spread_%d.wav", "variants": 3, "db": -0.9, "voices": 2, "jitter": 0.05},
	&"deep_swirl": {"path": "res://assets/audio/ability/passage/deep_swirl.wav", "db": 2.2, "loop": true},
	&"deep_gulp": {"path": "res://assets/audio/ability/passage/deep_gulp_%d.wav", "variants": 3, "db": -8.1, "voices": 4, "jitter": 0.08},
	&"deep_take": {"path": "res://assets/audio/ability/passage/deep_take_%d.wav", "variants": 3, "db": -0.5, "voices": 4, "jitter": 0.08},
	&"deep_drain": {"path": "res://assets/audio/ability/passage/deep_drain_%d.wav", "variants": 3, "db": 0.3, "voices": 2, "jitter": 0.05},
	&"dead_chill": {"path": "res://assets/audio/ability/passage/dead_chill_%d.wav", "variants": 3, "db": -2.3, "voices": 2, "jitter": 0.05},
	&"dead_door": {"path": "res://assets/audio/ability/passage/dead_door_%d.wav", "variants": 3, "db": -2.8, "voices": 2, "jitter": 0.05},
	&"dead_creak": {"path": "res://assets/audio/ability/passage/dead_creak_%d.wav", "variants": 4, "db": 0.8, "voices": 4, "jitter": 0.08},
	&"ghost_moan": {"path": "res://assets/audio/ability/passage/ghost_moan_%d.wav", "variants": 3, "db": 0.7, "voices": 4, "jitter": 0.08},
	&"demon_snarl": {"path": "res://assets/audio/ability/passage/demon_snarl_%d.wav", "variants": 3, "db": 1.7, "voices": 4, "jitter": 0.08},
	&"dead_fall": {"path": "res://assets/audio/ability/passage/dead_fall_%d.wav", "variants": 3, "db": 3.6, "voices": 2, "jitter": 0.05},
	&"dead_recall": {"path": "res://assets/audio/ability/passage/dead_recall_%d.wav", "variants": 3, "db": -3.4, "voices": 2, "jitter": 0.05},
	&"dead_close": {"path": "res://assets/audio/ability/passage/dead_close_%d.wav", "variants": 3, "db": 1.5, "voices": 2, "jitter": 0.05},
	&"hd_fall": {"path": "res://assets/audio/ability/passage/hd_fall_%d.wav", "variants": 3, "db": 2.2, "voices": 2},
	&"hd_land": {"path": "res://assets/audio/ability/passage/hd_land_%d.wav", "variants": 3, "db": 1.8, "voices": 2},
	&"hd_swell": {"path": "res://assets/audio/ability/passage/hd_swell_%d.wav", "variants": 3, "db": 1.0, "voices": 2},
	&"hd_draw": {"path": "res://assets/audio/ability/passage/hd_draw.wav", "db": 0.6, "loop": true},
	&"hd_take": {"path": "res://assets/audio/ability/passage/hd_take_%d.wav", "variants": 3, "db": -1.9, "voices": 4, "jitter": 0.08},
	&"hd_shut": {"path": "res://assets/audio/ability/passage/hd_shut_%d.wav", "variants": 3, "db": -2.0, "voices": 2},
	&"hd_rise": {"path": "res://assets/audio/ability/passage/hd_rise_%d.wav", "variants": 3, "db": -4.6, "voices": 2},
	# What is heard when Mirrorfold's glass lifts, when the roads and the Ward are over, when the Pocket Square folds shut, and for as long as the Ward and the
	# Doors of the Dead stand.
	&"mf_lift": {"path": "res://assets/audio/ability/passage/mf_lift_%d.wav", "variants": 3, "db": -1.0, "voices": 2},
	&"ar_end": {"path": "res://assets/audio/ability/passage/ar_end_%d.wav", "variants": 3, "db": -1.0, "voices": 2, "jitter": 0.05},
	&"fw_open": {"path": "res://assets/audio/ability/passage/fw_open_%d.wav", "variants": 3, "db": -1.0, "voices": 2},
	&"fw_shut": {"path": "res://assets/audio/ability/passage/fw_shut_%d.wav", "variants": 3, "db": -1.0, "voices": 2},
	&"fw_hold": {"path": "res://assets/audio/ability/passage/fw_hold.wav", "db": -5.0, "voices": 2, "loop": true},
	&"dead_cold": {"path": "res://assets/audio/ability/passage/dead_cold.wav", "db": -2.0, "voices": 2, "loop": true},
	# The visitors heard while they roam (VisitorVoices): what each says, and its bite, claws or touch.
	&"hound_roam": {"path": "res://assets/audio/ability/passage/hound_roam_%d.wav", "variants": 5, "db": -7.4, "voices": 4, "jitter": 0.08},
	&"hound_bite": {"path": "res://assets/audio/ability/passage/hound_bite_%d.wav", "variants": 3, "db": -4.9, "voices": 4, "jitter": 0.08},
	&"demon_roam": {"path": "res://assets/audio/ability/passage/demon_roam_%d.wav", "variants": 4, "db": -6.6, "voices": 4, "jitter": 0.08},
	&"demon_claw": {"path": "res://assets/audio/ability/passage/demon_claw_%d.wav", "variants": 3, "db": -5.5, "voices": 4, "jitter": 0.08},
	&"ghost_roam": {"path": "res://assets/audio/ability/passage/ghost_roam_%d.wav", "variants": 4, "db": -5.2, "voices": 4, "jitter": 0.08},
	&"ghost_touch": {"path": "res://assets/audio/ability/passage/ghost_touch_%d.wav", "variants": 2, "db": -6.0, "voices": 4, "jitter": 0.08},
	&"town_horn": {"path": "res://assets/audio/building/town_horn.wav", "db": -4.4, "voices": 1},
	# A big hit's aftermath (natural sound pass 6, AFTERMATH): debris raining back down, thinning out.
	&"debris_big": {"path": "res://assets/audio/ability/aftermath/debris_big_%d.wav", "variants": 4, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"debris_small": {"path": "res://assets/audio/ability/aftermath/debris_small_%d.wav", "variants": 4, "db": -5.2, "voices": 2, "jitter": 0.06},
	&"debris_fall": {"path": "res://assets/audio/ability/aftermath/debris_fall_%d.wav", "variants": 3, "db": -5.2, "voices": 1, "jitter": 0.05},
	# Fire where it burns (natural sound pass 6, FireSounds): a burning building's loop, its catching, its timbers
	# cracking, and the hiss of a bucket thrown on it.
	&"fire_burn": {"path": "res://assets/audio/building/fire_burn_%d.wav", "variants": 2, "db": 1.8, "loop": true},
	&"fire_catch": {"path": "res://assets/audio/building/fire_catch_%d.wav", "variants": 3, "db": -2.7, "voices": 2, "jitter": 0.05},
	&"fire_crack": {"path": "res://assets/audio/building/fire_crack_%d.wav", "variants": 5, "db": 0.7, "voices": 2, "jitter": 0.06},
	&"fire_douse": {"path": "res://assets/audio/building/fire_douse_%d.wav", "variants": 3, "db": -10.1, "voices": 2, "jitter": 0.06},
	# House Life (HouseSounds): muffled voices and a soft hearth from a lived-in house, and a faint knock from under a ruin.
	&"house_voices": {"path": "res://assets/audio/building/house_voices_%d.wav", "variants": 2, "db": 3.0, "loop": true},
	&"rubble_knock": {"path": "res://assets/audio/building/rubble_knock_%d.wav", "variants": 3, "db": 0.0, "voices": 2, "jitter": 0.05},
	# The living town (TownSounds): the water and the mills, each a voice where it stands; the rain on the river and on the nearest roofs; people at
	# work, heard at the frame the tool strikes; the oars of a boat; the farm animals, and a herd and a flock that take fright.
	&"river_loop": {"path": "res://assets/audio/town/river_loop.wav", "db": -4.0, "loop": true},
	&"fall_loop": {"path": "res://assets/audio/town/fall_loop.wav", "db": -1.0, "loop": true},
	&"fountain_loop": {"path": "res://assets/audio/town/fountain_loop.wav", "db": -5.0, "loop": true},
	&"watermill_loop": {"path": "res://assets/audio/town/watermill_loop.wav", "db": -5.0, "loop": true},
	&"windmill_loop": {"path": "res://assets/audio/town/windmill_loop.wav", "db": -6.0, "loop": true},
	&"quay_loop": {"path": "res://assets/audio/town/quay_loop.wav", "db": -7.0, "loop": true},
	&"rain_river": {"path": "res://assets/audio/town/rain_river.wav", "db": -4.0, "loop": true},
	&"rain_roof": {"path": "res://assets/audio/town/rain_roof.wav", "db": -4.0, "loop": true},
	&"cart_loop": {"path": "res://assets/audio/town/cart_loop.wav", "db": -9.0, "loop": true},
	&"market_loop": {"path": "res://assets/audio/town/market_loop.wav", "db": -9.0, "loop": true},
	&"donkey_hoof": {"path": "res://assets/audio/town/donkey_hoof_%d.wav", "variants": 5, "db": -13.0, "voices": 2, "jitter": 0.06},
	&"anvil_hit": {"path": "res://assets/audio/town/anvil_hit_%d.wav", "variants": 5, "db": -5.0, "voices": 3, "jitter": 0.04},
	&"axe_split": {"path": "res://assets/audio/town/axe_split_%d.wav", "variants": 5, "db": -4.0, "voices": 2, "jitter": 0.05},
	&"hoe_dig": {"path": "res://assets/audio/town/hoe_dig_%d.wav", "variants": 5, "db": -10.0, "voices": 2, "jitter": 0.06},
	&"broom_sweep": {"path": "res://assets/audio/town/broom_sweep_%d.wav", "variants": 5, "db": -10.0, "voices": 2, "jitter": 0.06},
	&"oar_stroke": {"path": "res://assets/audio/town/oar_stroke_%d.wav", "variants": 5, "db": -9.0, "voices": 2, "jitter": 0.06},
	&"hen_cluck": {"path": "res://assets/audio/town/hen_cluck_%d.wav", "variants": 7, "db": -7.0, "voices": 2, "jitter": 0.05},
	&"rooster_crow": {"path": "res://assets/audio/town/rooster_crow_%d.wav", "variants": 3, "db": -5.0, "voices": 1, "jitter": 0.03},
	&"sheep_baa": {"path": "res://assets/audio/town/sheep_baa_%d.wav", "variants": 6, "db": -6.0, "voices": 2, "jitter": 0.06},
	&"cow_moo": {"path": "res://assets/audio/town/cow_moo_%d.wav", "variants": 4, "db": -6.0, "voices": 1, "jitter": 0.05},
	&"duck_dabble": {"path": "res://assets/audio/town/duck_dabble_%d.wav", "variants": 4, "db": -11.0, "voices": 2, "jitter": 0.08},
	&"duck_flush": {"path": "res://assets/audio/town/duck_flush_%d.wav", "variants": 2, "db": -4.0, "voices": 1, "jitter": 0.05},
	&"herd_bolt": {"path": "res://assets/audio/town/herd_bolt_%d.wav", "variants": 2, "db": -9.0, "voices": 1, "jitter": 0.04},
	&"flock_bolt": {"path": "res://assets/audio/town/flock_bolt_%d.wav", "variants": 2, "db": -8.0, "voices": 1, "jitter": 0.04},
	# The street and the small animals (StreetLife, Critters; tools/audio/street_life.py): a tune from where it is played, the cheer when it ends, children
	# at their ball, and the beasts of the yards, the bank, the squares and the fields.
	&"street_lute": {"path": "res://assets/audio/street/street_lute.wav", "db": -6.0, "loop": true},
	&"street_fiddle": {"path": "res://assets/audio/street/street_fiddle.wav", "db": -8.0, "loop": true},
	&"street_drum": {"path": "res://assets/audio/street/street_drum.wav", "db": -8.0, "loop": true},
	&"street_cheer": {"path": "res://assets/audio/street/street_cheer_%d.wav", "variants": 2, "db": -8.0, "voices": 1, "jitter": 0.04},
	&"kids_play": {"path": "res://assets/audio/street/kids_play_%d.wav", "variants": 4, "db": -9.0, "voices": 2, "jitter": 0.05},
	&"goose_honk": {"path": "res://assets/audio/street/goose_honk_%d.wav", "variants": 4, "db": -7.0, "voices": 1, "jitter": 0.05},
	&"goat_bleat": {"path": "res://assets/audio/street/goat_bleat_%d.wav", "variants": 5, "db": -8.0, "voices": 1, "jitter": 0.05},
	&"pig_grunt": {"path": "res://assets/audio/street/pig_grunt_%d.wav", "variants": 4, "db": -9.0, "voices": 2, "jitter": 0.06},
	&"raven_caw": {"path": "res://assets/audio/street/raven_caw_%d.wav", "variants": 4, "db": -7.0, "voices": 1, "jitter": 0.05},
	&"dove_coo": {"path": "res://assets/audio/street/dove_coo_%d.wav", "variants": 3, "db": -10.0, "voices": 1, "jitter": 0.05},
	&"pigeon_flush": {"path": "res://assets/audio/street/pigeon_flush_%d.wav", "variants": 2, "db": -7.0, "voices": 1, "jitter": 0.05},
	# The Lantern (v0.11.2, LanternWatch plays them at the Temple): the toll's flare, the burn, and the Bearer's fall.
	&"lantern_flare": {"path": "res://assets/audio/building/lantern_flare.wav", "db": 0.7},
	&"lantern_burn": {"path": "res://assets/audio/building/lantern_burn.wav", "db": 1.3},
	&"lantern_blind": {"path": "res://assets/audio/building/lantern_blind.wav", "db": 0.5},
	# Mission events (MissionDirector._sound(), mission sound pass): a door, an unbarred postern, a leaving at the gate, the
	# carter's cart, grain, rot, the mob, a seizure, a bolt, the falling star and the priests' hymn (tier 1); then knocks, the
	# crowd (cheer, the Mayor's address, scatter, gathering), a gate shut, the herald's fanfare, boats, lanterns (shattered,
	# out, relit), knights, the Hunt's standards and its dismay, the sermon, the Eye, the doom, shackles, a burned-out ruin,
	# a rebuild, a rope and a lock (tiers 2-5).
	&"msn_door": {"path": "res://assets/audio/mission/msn_door_%d.wav", "variants": 3, "db": -3.5, "voices": 2, "jitter": 0.05},
	&"msn_unbar": {"path": "res://assets/audio/mission/msn_unbar_%d.wav", "variants": 3, "db": -1.2, "voices": 1, "jitter": 0.05},
	&"msn_gate_out": {"path": "res://assets/audio/mission/msn_gate_out_%d.wav", "variants": 3, "db": 0.6, "voices": 2, "jitter": 0.05},
	&"msn_cart": {"path": "res://assets/audio/mission/msn_cart_%d.wav", "variants": 3, "db": 1.1, "voices": 2, "jitter": 0.05},
	&"msn_grain": {"path": "res://assets/audio/mission/msn_grain_%d.wav", "variants": 3, "db": 2.0, "voices": 2, "jitter": 0.05},
	&"msn_rot": {"path": "res://assets/audio/mission/msn_rot_%d.wav", "variants": 3, "db": 0.9, "voices": 2, "jitter": 0.05},
	&"msn_mob": {"path": "res://assets/audio/mission/msn_mob_%d.wav", "variants": 3, "db": -1.0, "voices": 1, "jitter": 0.05},
	&"msn_seize": {"path": "res://assets/audio/mission/msn_seize_%d.wav", "variants": 3, "db": -2.3, "voices": 2, "jitter": 0.05},
	&"msn_bolt": {"path": "res://assets/audio/mission/msn_bolt_%d.wav", "variants": 3, "db": 0.6, "voices": 2, "jitter": 0.05},
	&"msn_star_fall": {"path": "res://assets/audio/mission/msn_star_fall_%d.wav", "variants": 2, "db": -0.5, "voices": 1, "jitter": 0.05},
	&"msn_star_land": {"path": "res://assets/audio/mission/msn_star_land_%d.wav", "variants": 2, "db": 1.7, "voices": 1, "jitter": 0.05},
	&"msn_chant": {"path": "res://assets/audio/mission/msn_chant_%d.wav", "variants": 2, "db": 1.3, "voices": 1, "jitter": 0.05},
	&"msn_knock": {"path": "res://assets/audio/mission/msn_knock_%d.wav", "variants": 3, "db": -1.7, "voices": 2, "jitter": 0.05},
	&"msn_cheer": {"path": "res://assets/audio/mission/msn_cheer_%d.wav", "variants": 3, "db": 0.8, "voices": 1, "jitter": 0.05},
	&"msn_address": {"path": "res://assets/audio/mission/msn_address_%d.wav", "variants": 2, "db": -1.4, "voices": 1, "jitter": 0.05},
	&"msn_scatter": {"path": "res://assets/audio/mission/msn_scatter_%d.wav", "variants": 3, "db": -3.4, "voices": 2, "jitter": 0.05},
	&"msn_gather": {"path": "res://assets/audio/mission/msn_gather_%d.wav", "variants": 2, "db": -0.3, "voices": 1, "jitter": 0.05},
	&"msn_shut": {"path": "res://assets/audio/mission/msn_shut_%d.wav", "variants": 3, "db": -2.6, "voices": 1, "jitter": 0.05},
	&"msn_fanfare": {"path": "res://assets/audio/mission/msn_fanfare_%d.wav", "variants": 2, "db": -1.8, "voices": 1, "jitter": 0.05},
	&"msn_boat": {"path": "res://assets/audio/mission/msn_boat_%d.wav", "variants": 3, "db": -0.2, "voices": 1, "jitter": 0.05},
	&"msn_shatter": {"path": "res://assets/audio/mission/msn_shatter_%d.wav", "variants": 3, "db": 0.1, "voices": 2, "jitter": 0.05},
	&"msn_light_out": {"path": "res://assets/audio/mission/msn_light_out_%d.wav", "variants": 3, "db": -1.5, "voices": 1, "jitter": 0.05},
	&"msn_relight": {"path": "res://assets/audio/mission/msn_relight_%d.wav", "variants": 3, "db": -4.1, "voices": 2, "jitter": 0.05},
	&"msn_knights": {"path": "res://assets/audio/mission/msn_knights_%d.wav", "variants": 3, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"msn_standard": {"path": "res://assets/audio/mission/msn_standard_%d.wav", "variants": 3, "db": -0.5, "voices": 1, "jitter": 0.05},
	&"msn_dismay": {"path": "res://assets/audio/mission/msn_dismay_%d.wav", "variants": 3, "db": -2.0, "voices": 1, "jitter": 0.05},
	&"msn_preach": {"path": "res://assets/audio/mission/msn_preach_%d.wav", "variants": 2, "db": 1.3, "voices": 1, "jitter": 0.05},
	&"msn_eye_sees": {"path": "res://assets/audio/mission/msn_eye_sees_%d.wav", "variants": 3, "db": 0.6, "voices": 1, "jitter": 0.05},
	&"msn_doom": {"path": "res://assets/audio/mission/msn_doom_%d.wav", "variants": 2, "db": -0.1, "voices": 1, "jitter": 0.05},
	&"msn_shackle": {"path": "res://assets/audio/mission/msn_shackle_%d.wav", "variants": 3, "db": -0.9, "voices": 1, "jitter": 0.05},
	&"msn_ruin": {"path": "res://assets/audio/mission/msn_ruin_%d.wav", "variants": 3, "db": -0.8, "voices": 2, "jitter": 0.05},
	&"msn_rebuild": {"path": "res://assets/audio/mission/msn_rebuild_%d.wav", "variants": 2, "db": -0.6, "voices": 1, "jitter": 0.05},
	&"msn_rope": {"path": "res://assets/audio/mission/msn_rope_%d.wav", "variants": 3, "db": 0.6, "voices": 1, "jitter": 0.05},
	&"msn_lock": {"path": "res://assets/audio/mission/msn_lock_%d.wav", "variants": 3, "db": -5.5, "voices": 1, "jitter": 0.05},
	# == the Crusade battle (tools/audio/battle.py; played by WarSound, WarEar and WarMan) ==
	# What never stops: the open field, the field when it is over, the host in its harness, the roar of the fight from afar and the thick of it from near, horses at a gallop, the siege tower's wheels.
	&"war_field": {"path": "res://assets/audio/war/war_field.wav", "db": -12.0, "voices": 1, "loop": true},
	&"war_after": {"path": "res://assets/audio/war/war_after.wav", "db": -4.0, "voices": 1, "loop": true},
	&"war_host": {"path": "res://assets/audio/war/war_host.wav", "db": -5.0, "voices": 1, "loop": true},
	&"war_roar": {"path": "res://assets/audio/war/war_roar.wav", "db": 2.0, "voices": 1, "loop": true},
	&"war_fray": {"path": "res://assets/audio/war/war_fray.wav", "db": -15.0, "voices": 1, "loop": true},
	&"war_gallop": {"path": "res://assets/audio/war/war_gallop.wav", "db": 0.0, "voices": 1, "loop": true},
	&"war_tower_roll": {"path": "res://assets/audio/war/war_tower_roll.wav", "db": -3.0, "voices": 1, "loop": true},
	# Single blows near the camera, each with its swing: on steel, a knight's, in a board or a shaft, through rings of mail, on a body. "near": they keep their edge; "apart": no take again within four.
	&"war_steel": {"path": "res://assets/audio/war/war_steel_%d.wav", "variants": 10, "db": 2.0, "voices": 3, "jitter": 0.06, "near": &"WarNear", "apart": 4},
	&"war_heavy": {"path": "res://assets/audio/war/war_heavy_%d.wav", "variants": 5, "db": 3.0, "voices": 2, "jitter": 0.06, "near": &"WarNear"},
	&"war_board": {"path": "res://assets/audio/war/war_board_%d.wav", "variants": 8, "db": 2.0, "voices": 2, "jitter": 0.07, "near": &"WarNear", "apart": 4},
	&"war_mail": {"path": "res://assets/audio/war/war_mail_%d.wav", "variants": 6, "db": 2.0, "voices": 2, "jitter": 0.07, "near": &"WarNear"},
	&"war_body": {"path": "res://assets/audio/war/war_body_%d.wav", "variants": 6, "db": 1.0, "voices": 2, "jitter": 0.08, "near": &"WarNear"},
	# The men: ours, and Halcyon's (_host), deeper.
	&"war_effort": {"path": "res://assets/audio/war/war_effort_%d.wav", "variants": 10, "db": -3.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_effort_host": {"path": "res://assets/audio/war/war_effort_host_%d.wav", "variants": 9, "db": -3.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_strain": {"path": "res://assets/audio/war/war_strain_%d.wav", "variants": 7, "db": -8.0, "voices": 1, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_hurt": {"path": "res://assets/audio/war/war_hurt_%d.wav", "variants": 8, "db": -1.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_hurt_host": {"path": "res://assets/audio/war/war_hurt_host_%d.wav", "variants": 7, "db": -1.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_fall": {"path": "res://assets/audio/war/war_fall_%d.wav", "variants": 8, "db": 0.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_fall_host": {"path": "res://assets/audio/war/war_fall_host_%d.wav", "variants": 7, "db": 0.0, "voices": 2, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_scream": {"path": "res://assets/audio/war/war_scream_%d.wav", "variants": 7, "db": 0.0, "voices": 1, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_dying": {"path": "res://assets/audio/war/war_dying_%d.wav", "variants": 5, "db": -7.0, "voices": 1, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_sob": {"path": "res://assets/audio/war/war_sob_%d.wav", "variants": 3, "db": -13.0, "voices": 1, "jitter": 0.04, "near": &"WarNear", "apart": 4},
	&"war_call": {"path": "res://assets/audio/war/war_call_%d.wav", "variants": 3, "db": -7.0, "voices": 1, "jitter": 0.03, "near": &"WarNear"},
	&"war_call_host": {"path": "res://assets/audio/war/war_call_host_%d.wav", "variants": 3, "db": -7.0, "voices": 1, "jitter": 0.03, "near": &"WarNear"},
	&"war_cry": {"path": "res://assets/audio/war/war_cry_%d.wav", "variants": 3, "db": -2.0, "voices": 1, "jitter": 0.03, "near": &"WarNear"},
	&"war_cry_host": {"path": "res://assets/audio/war/war_cry_host_%d.wav", "variants": 3, "db": -3.0, "voices": 1, "jitter": 0.03, "near": &"WarNear"},
	&"war_meet": {"path": "res://assets/audio/war/war_meet_%d.wav", "variants": 3, "db": 0.0, "voices": 1, "jitter": 0.03, "near": &"WarNear"},
	# The wait: harness, a cough, a prayer, a sword drawn.
	&"war_gear": {"path": "res://assets/audio/war/war_gear_%d.wav", "variants": 6, "db": -12.0, "voices": 1, "jitter": 0.06, "near": &"WarNear"},
	&"war_cough": {"path": "res://assets/audio/war/war_cough_%d.wav", "variants": 4, "db": -14.0, "voices": 1, "jitter": 0.06, "near": &"WarNear"},
	&"war_prayer": {"path": "res://assets/audio/war/war_prayer_%d.wav", "variants": 6, "db": -15.0, "voices": 1, "jitter": 0.06, "near": &"WarNear"},
	&"war_draw": {"path": "res://assets/audio/war/war_draw_%d.wav", "variants": 5, "db": -11.0, "voices": 1, "jitter": 0.06, "near": &"WarNear"},
	# The man beside the camera (WarMan): his breath, his heart, his ears after a stone.
	&"war_breath": {"path": "res://assets/audio/war/war_breath_%d.wav", "variants": 6, "db": -15.0, "voices": 1, "jitter": 0.03},
	&"war_pant": {"path": "res://assets/audio/war/war_pant_%d.wav", "variants": 4, "db": -12.0, "voices": 1, "jitter": 0.03},
	&"war_heart": {"path": "res://assets/audio/war/war_heart_%d.wav", "variants": 2, "db": -9.0, "voices": 1, "jitter": 0.03},
	&"war_ears": {"path": "res://assets/audio/war/war_ears.wav", "db": -15.0, "voices": 1, "jitter": 0.03},
	# Arrows, horses and ravens.
	&"war_bow": {"path": "res://assets/audio/war/war_bow_%d.wav", "variants": 5, "db": -8.0, "voices": 3, "jitter": 0.07, "near": &"WarNear"},
	&"war_xbow": {"path": "res://assets/audio/war/war_xbow_%d.wav", "variants": 4, "db": -7.0, "voices": 3, "jitter": 0.07, "near": &"WarNear"},
	&"war_volley": {"path": "res://assets/audio/war/war_volley_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.05, "near": &"WarNear"},
	&"war_arrow_by": {"path": "res://assets/audio/war/war_arrow_by_%d.wav", "variants": 5, "db": -8.0, "voices": 2, "jitter": 0.08, "near": &"WarNear"},
	&"war_arrow_in": {"path": "res://assets/audio/war/war_arrow_in_%d.wav", "variants": 6, "db": -7.0, "voices": 3, "jitter": 0.08, "near": &"WarNear"},
	&"war_arrow_shield": {"path": "res://assets/audio/war/war_arrow_shield_%d.wav", "variants": 5, "db": -5.0, "voices": 2, "jitter": 0.07, "near": &"WarNear"},
	&"war_arrow_man": {"path": "res://assets/audio/war/war_arrow_man_%d.wav", "variants": 4, "db": -4.0, "voices": 2, "jitter": 0.06, "near": &"WarNear"},
	&"war_fire_arrow": {"path": "res://assets/audio/war/war_fire_arrow_%d.wav", "variants": 3, "db": -7.0, "voices": 2, "jitter": 0.06},
	&"war_ride_by": {"path": "res://assets/audio/war/war_ride_by_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.04, "near": &"WarNear"},
	&"war_neigh": {"path": "res://assets/audio/war/war_neigh_%d.wav", "variants": 6, "db": -8.0, "voices": 1, "jitter": 0.04, "near": &"WarNear"},
	&"war_shriek": {"path": "res://assets/audio/war/war_shriek_%d.wav", "variants": 4, "db": -5.0, "voices": 1, "jitter": 0.04, "near": &"WarNear"},
	&"war_snort": {"path": "res://assets/audio/war/war_snort_%d.wav", "variants": 5, "db": -11.0, "voices": 1, "jitter": 0.04, "near": &"WarNear"},
	&"war_raven": {"path": "res://assets/audio/war/war_raven_%d.wav", "variants": 5, "db": -12.0, "voices": 1, "jitter": 0.04, "near": &"WarNear"},
	# The engines and the works.
	&"war_ram": {"path": "res://assets/audio/war/war_ram_%d.wav", "variants": 3, "db": 1.0, "voices": 1, "jitter": 0.04},
	&"war_gate_break": {"path": "res://assets/audio/war/war_gate_break.wav", "db": 3.0, "voices": 1, "jitter": 0.02},
	&"war_tower_dock": {"path": "res://assets/audio/war/war_tower_dock.wav", "db": 0.0, "voices": 1, "jitter": 0.03},
	&"war_tower_ramp": {"path": "res://assets/audio/war/war_tower_ramp.wav", "db": 1.0, "voices": 1, "jitter": 0.03},
	&"war_throw": {"path": "res://assets/audio/war/war_throw_%d.wav", "variants": 2, "db": -2.0, "voices": 2, "jitter": 0.05},
	&"war_arm": {"path": "res://assets/audio/war/war_arm_%d.wav", "variants": 2, "db": -5.0, "voices": 2, "jitter": 0.05},
	&"war_stone": {"path": "res://assets/audio/war/war_stone_%d.wav", "variants": 3, "db": 1.0, "voices": 2, "jitter": 0.05},
	&"war_winch": {"path": "res://assets/audio/war/war_winch_%d.wav", "variants": 3, "db": -14.0, "voices": 1, "jitter": 0.06},
	&"war_mallet": {"path": "res://assets/audio/war/war_mallet_%d.wav", "variants": 3, "db": -9.0, "voices": 2, "jitter": 0.07},
	&"war_bridge_break": {"path": "res://assets/audio/war/war_bridge_break_%d.wav", "variants": 2, "db": 0.0, "voices": 1, "jitter": 0.04},
	# Horns, flight, victory and defeat.
	&"war_horn_host": {"path": "res://assets/audio/war/war_horn_host.wav", "db": -1.0, "voices": 1, "jitter": 0.01},
	&"war_horn_wave": {"path": "res://assets/audio/war/war_horn_wave_%d.wav", "variants": 2, "db": -2.0, "voices": 1, "jitter": 0.01},
	&"war_horn_ours": {"path": "res://assets/audio/war/war_horn_ours.wav", "db": -2.0, "voices": 1, "jitter": 0.01},
	&"war_horn_champion": {"path": "res://assets/audio/war/war_horn_champion.wav", "db": 0.0, "voices": 1, "jitter": 0.01},
	&"war_rout": {"path": "res://assets/audio/war/war_rout_%d.wav", "variants": 2, "db": -3.0, "voices": 1, "jitter": 0.03},
	&"war_win": {"path": "res://assets/audio/war/war_win_%d.wav", "variants": 2, "db": 0.0, "voices": 1, "jitter": 0.02},
	&"war_lose": {"path": "res://assets/audio/war/war_lose.wav", "db": -1.0, "voices": 1},
	# What the Crusade battle and the Cube's rite once borrowed from the Closing Cage and the Will-o'-Wisp, kept as it was when those got new sounds.
	&"war_unbar": {"path": "res://assets/audio/mission/war_unbar_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.05},
	&"cube_sink": {"path": "res://assets/audio/mission/cube_sink_%d.wav", "variants": 3, "db": -6.1, "voices": 2, "jitter": 0.05},
	&"cube_swell": {"path": "res://assets/audio/mission/cube_swell_%d.wav", "variants": 3, "db": 1.0, "voices": 2},
	&"cube_rise": {"path": "res://assets/audio/mission/cube_rise_%d.wav", "variants": 3, "db": 3.0, "voices": 2, "jitter": 0.05},
	&"cube_hum": {"path": "res://assets/audio/mission/cube_hum.wav", "db": -4.9, "voices": 2, "loop": true},
	# == skill-tree sound pass: Death ==
	# The risen (every Death power that raises the dead): a bite's tear and snap, cut down to a crunch of bone, falling to ash; a wraith's cold touch.
	&"undead_bite": {"path": "res://assets/audio/ability/death/undead_bite_%d.wav", "variants": 3, "db": -4.5, "voices": 2, "jitter": 0.08},
	&"undead_cut": {"path": "res://assets/audio/ability/death/undead_cut_%d.wav", "variants": 3, "db": -4.6, "voices": 2, "jitter": 0.06},
	&"undead_ash": {"path": "res://assets/audio/ability/death/undead_ash_%d.wav", "variants": 3, "db": -6.5, "voices": 2, "jitter": 0.05},
	&"wraith_touch": {"path": "res://assets/audio/ability/death/wraith_touch_%d.wav", "variants": 3, "db": -8.0, "voices": 2, "jitter": 0.06},
	# Raise the Dead: each body breaking up out of the earth as it stands.
	&"raise_stand": {"path": "res://assets/audio/ability/death/raise_stand_%d.wav", "variants": 3, "db": -4.0, "voices": 3, "jitter": 0.06},
	# Pestilence: the sickness caught -- a wet wheezing cough and a hiss (the cast's victims, then each spread).
	&"plague_catch": {"path": "res://assets/audio/ability/death/plague_catch_%d.wav", "variants": 3, "db": -5.0, "voices": 2, "jitter": 0.06},
	# Gravecall (and the Gate Below's souls): wraiths standing up in a swell of moans; their haunting; a soldier frozen.
	&"wraith_rise": {"path": "res://assets/audio/ability/death/wraith_rise_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.04},
	&"wraith_haunt": {"path": "res://assets/audio/ability/death/wraith_haunt.wav", "db": -6.0, "loop": true},
	&"wraith_freeze": {"path": "res://assets/audio/ability/death/wraith_freeze_%d.wav", "variants": 3, "db": -4.0, "voices": 2, "jitter": 0.06},
	# Corpse Guise: the guised breathing cold, and breathing in again when it lifts.
	&"guise_breath": {"path": "res://assets/audio/ability/death/guise_breath_%d.wav", "variants": 3, "db": -10.0, "voices": 1, "jitter": 0.05},
	&"guise_lift": {"path": "res://assets/audio/ability/death/guise_lift_%d.wav", "variants": 3, "db": -8.5, "voices": 2, "jitter": 0.05},
	# Walking Corpse: its dragging steps, its quiet kill, lying back down.
	&"walker_step": {"path": "res://assets/audio/ability/death/walker_step_%d.wav", "variants": 3, "db": -7.0, "voices": 1, "jitter": 0.06},
	&"walker_kill": {"path": "res://assets/audio/ability/death/walker_kill_%d.wav", "variants": 3, "db": -5.5, "voices": 1, "jitter": 0.04},
	&"walker_lie": {"path": "res://assets/audio/ability/death/walker_lie_%d.wav", "variants": 3, "db": -8.0, "voices": 1, "jitter": 0.04},
	# The Gate Below: the pit's rumble while it is open; the earth bursting as an arm takes someone.
	&"pit_rumble": {"path": "res://assets/audio/ability/death/pit_rumble.wav", "db": -2.0, "loop": true},
	&"pit_grab": {"path": "res://assets/audio/ability/death/pit_grab_%d.wav", "variants": 3, "db": -5.0, "voices": 2, "jitter": 0.06},
	# Pale Reign: the reign held (a low choir under ash wind), the ghosts pouring out, the colour coming back.
	&"pale_reign": {"path": "res://assets/audio/ability/death/pale_reign.wav", "db": -6.0, "loop": true},
	&"pale_ghosts": {"path": "res://assets/audio/ability/death/pale_ghosts_%d.wav", "variants": 3, "db": -3.5, "voices": 2, "jitter": 0.05},
	&"pale_lift": {"path": "res://assets/audio/ability/death/pale_lift_%d.wav", "variants": 3, "db": -3.5, "voices": 1, "jitter": 0.03},
	# The Pale Serpent: the loop's great turn of wings, its climb away, the cold hush of its shadow taking someone.
	&"serpent_coil": {"path": "res://assets/audio/ability/death/serpent_coil_%d.wav", "variants": 3, "db": -3.0, "voices": 1, "jitter": 0.03},
	&"serpent_depart": {"path": "res://assets/audio/ability/death/serpent_depart_%d.wav", "variants": 3, "db": -2.0, "voices": 1, "jitter": 0.03},
	&"serpent_shadow": {"path": "res://assets/audio/ability/death/serpent_shadow_%d.wav", "variants": 3, "db": -6.0, "voices": 2, "jitter": 0.06},
	# Grave Tide: the horde's groaning while it walks, the bone giant's fall, claws and bone on stone.
	&"horde_groan": {"path": "res://assets/audio/ability/death/horde_groan.wav", "db": -4.0, "loop": true},
	&"giant_fall": {"path": "res://assets/audio/ability/death/giant_fall_%d.wav", "variants": 3, "db": 0.5, "voices": 1, "jitter": 0.03},
	&"gt_wreck": {"path": "res://assets/audio/ability/death/gt_wreck_%d.wav", "variants": 3, "db": -2.2, "voices": 2, "jitter": 0.08},
	# == skill-tree sound pass: Decree ==
	# Leaving Is Prohibited / Fenced Rule: a brass ting where one is turned back at the edge; the amber hum while the law holds (a loop).
	&"law_turn": {"path": "res://assets/audio/ability/decree/law_turn_%d.wav", "variants": 3, "db": -7.2, "voices": 2, "jitter": 0.05},
	&"law_hum": {"path": "res://assets/audio/ability/decree/law_hum.wav", "db": -12.8, "voices": 2, "loop": true},
	# Leaving Is Prohibited: the amber cracking and its shards falling. Fenced Rule: the posts sinking back with an iron scrape.
	&"law_crack": {"path": "res://assets/audio/ability/decree/law_crack_%d.wav", "variants": 3, "db": -4.7, "voices": 1, "jitter": 0.05},
	&"fe_sink": {"path": "res://assets/audio/ability/decree/fe_sink_%d.wav", "variants": 3, "db": -3.8, "voices": 1, "jitter": 0.05},
	# Breathing Is Prohibited: the airless hush (a loop), a strangled gasp, a gulp of air once out, and the air rushing back.
	&"br_void": {"path": "res://assets/audio/ability/decree/br_void.wav", "db": -7.0, "voices": 2, "loop": true},
	&"br_gasp": {"path": "res://assets/audio/ability/decree/br_gasp_%d.wav", "variants": 3, "db": -8.1, "voices": 3, "jitter": 0.05},
	&"br_breathe": {"path": "res://assets/audio/ability/decree/br_breathe_%d.wav", "variants": 3, "db": -8.9, "voices": 2, "jitter": 0.05},
	&"br_return": {"path": "res://assets/audio/ability/decree/br_return_%d.wav", "variants": 3, "db": -4.1, "voices": 1, "jitter": 0.05},
	# Redefine: a name copied by Precedent (quill and gilt chime), and the names withdrawn.
	&"rd_write": {"path": "res://assets/audio/ability/decree/rd_write_%d.wav", "variants": 3, "db": -0.3, "voices": 2, "jitter": 0.05},
	&"rd_lift": {"path": "res://assets/audio/ability/decree/rd_lift_%d.wav", "variants": 3, "db": -6.3, "voices": 1, "jitter": 0.05},
	# Bound in Law: a fate passing down the chain, and the chain snapping when the bond ends.
	&"bd_pass": {"path": "res://assets/audio/ability/decree/bd_pass_%d.wav", "variants": 3, "db": -5.9, "voices": 2, "jitter": 0.05},
	&"bd_snap": {"path": "res://assets/audio/ability/decree/bd_snap_%d.wav", "variants": 3, "db": -1.2, "voices": 1, "jitter": 0.05},
	# Erasing Distance: the ground stretching as it folds, and the whip crack of the spring back.
	&"er_fold": {"path": "res://assets/audio/ability/decree/er_fold_%d.wav", "variants": 3, "db": 3.2, "voices": 1, "jitter": 0.05},
	&"er_spring": {"path": "res://assets/audio/ability/decree/er_spring_%d.wav", "variants": 3, "db": -2.8, "voices": 1, "jitter": 0.01},
	# Disorder: two bowls beating out of tune while the law holds (a loop), and the bell set true as it lifts.
	&"di_drone": {"path": "res://assets/audio/ability/decree/di_drone.wav", "db": -12.5, "voices": 2, "loop": true},
	&"di_lift": {"path": "res://assets/audio/ability/decree/di_lift_%d.wav", "variants": 3, "db": -4.0, "voices": 1, "jitter": 0.05},
	# Eminent Domain: the rubble settling in its heaps. The Closing Cage: a brass bar striking stone.
	&"ed_tear": {"path": "res://assets/audio/ability/decree/ed_tear_%d.wav", "variants": 3, "db": 2.0, "voices": 2, "jitter": 0.05},
	&"ed_settle": {"path": "res://assets/audio/ability/decree/ed_settle_%d.wav", "variants": 3, "db": -5.1, "voices": 2, "jitter": 0.05},
	&"cg_clang": {"path": "res://assets/audio/ability/decree/cg_clang_%d.wav", "variants": 3, "db": -2.5, "voices": 2, "jitter": 0.05},
	# The Sealed Verdict: a heavy clock's tick over the last ten seconds, and the bell lowered over the last five.
	&"sv_tick": {"path": "res://assets/audio/ability/decree/sv_tick_%d.wav", "variants": 3, "db": -1.8, "voices": 1, "jitter": 0.01},
	&"sv_dusk": {"path": "res://assets/audio/ability/decree/sv_dusk_%d.wav", "variants": 3, "db": -0.9, "voices": 1, "jitter": 0.05},
	# == skill-tree sound pass: Dominion and Veil ==
	# Mind Whisper: the mind turning at the one whispered to, and the breath out when the whisper lets go.
	&"dom_turn": {"path": "res://assets/audio/ability/dominion/dom_turn_%d.wav", "variants": 3, "db": -2.8, "voices": 2, "jitter": 0.04},
	&"dom_release": {"path": "res://assets/audio/ability/dominion/dom_release_%d.wav", "variants": 3, "db": -4.7, "voices": 2, "jitter": 0.04},
	# Discord: a thought lost (a syllable cut off, a glassy blip), at the cast and as Tangled Threads catch more.
	&"ds_forget": {"path": "res://assets/audio/ability/dominion/ds_forget_%d.wav", "variants": 3, "db": -2.4, "voices": 3, "jitter": 0.05},
	# Madness Bloom: the seed taking; one turning Disturbed; the madness passing on (MadnessManager, rate-limited).
	&"md_seed": {"path": "res://assets/audio/ability/dominion/md_seed_%d.wav", "variants": 3, "db": -2.0, "voices": 2, "jitter": 0.04},
	&"md_stage": {"path": "res://assets/audio/ability/dominion/md_stage_%d.wav", "variants": 3, "db": -5.7, "voices": 2, "jitter": 0.05},
	&"md_spread": {"path": "res://assets/audio/ability/dominion/md_spread_%d.wav", "variants": 3, "db": -9.4, "voices": 2, "jitter": 0.05},
	# Will-o'-Wisp: Enthrall's own cast, the hovering light's shimmer (loop), one more seized, the light going out.
	&"wisp_enthrall": {"path": "res://assets/audio/ability/dominion/wisp_enthrall_%d.wav", "variants": 3, "db": 0.5, "voices": 2},
	&"wisp_hum": {"path": "res://assets/audio/ability/dominion/wisp_hum.wav", "db": -4.9, "voices": 2, "loop": true},
	&"wisp_take": {"path": "res://assets/audio/ability/dominion/wisp_take_%d.wav", "variants": 3, "db": -6.4, "voices": 3, "jitter": 0.06},
	&"wisp_out": {"path": "res://assets/audio/ability/dominion/wisp_out_%d.wav", "variants": 3, "db": -4.2, "voices": 2, "jitter": 0.04},
	# Divine Schism: the strain's beats (was Judgement's jg_punch): a choir chord cut short, a cracked bowl, a low thud.
	&"dom_crack": {"path": "res://assets/audio/ability/dominion/dom_crack_%d.wav", "variants": 3, "db": 0.6, "voices": 3, "jitter": 0.08},
	# Silent Doom / Blight with nothing to take: a dark puff that dies.
	&"veil_fizzle": {"path": "res://assets/audio/ability/veil/veil_fizzle_%d.wav", "variants": 3, "db": -7.1, "voices": 2, "jitter": 0.05},
	# == skill-tree sound pass: Ruin and Passage ==
	# Own cues for moments that borrowed from powers outside the tree (played where the borrowed cue played, same level).
	# Smite: the holy crack under the strike (was Heaven Splitter's hs_strike).
	&"smite_crack": {"path": "res://assets/audio/ability/ruin/smite_crack_%d.wav", "variants": 3, "db": -0.2, "voices": 2, "jitter": 0.05},
	# Earthshatter: a fork of the crack splitting off (was hs_fissure).
	&"quake_fissure": {"path": "res://assets/audio/ability/ruin/quake_fissure_%d.wav", "variants": 3, "db": 3.6, "voices": 2, "jitter": 0.05},
	# Dragonfire: a ground-fire strip's embers (was the orbital's orb_embers) and the fire left where it sank (was laser_fire).
	&"dr_embers": {"path": "res://assets/audio/ability/fire/dr_embers.wav", "db": -10.5, "loop": true},
	&"dr_burn": {"path": "res://assets/audio/ability/fire/dr_burn.wav", "db": -5.8, "loop": true},
	# Mirrorfold: a glass twin bursting (was Glacial's glac_shatter).
	&"mirror_shatter": {"path": "res://assets/audio/ability/passage/mirror_shatter_%d.wav", "variants": 3, "db": 4.4, "voices": 4, "jitter": 0.12},
	# Windfall: the meteor dropping out of the portal, an oil barrel bursting, a heap slamming down, the boulder crumbling
	# (were Cinderfall's cf_fall / cf_erupt / cf_impact and Judgement's jg_crumble).
	&"wf_fall": {"path": "res://assets/audio/ability/passage/wf_fall_%d.wav", "variants": 3, "db": -6.6, "voices": 3, "jitter": 0.15},
	&"wf_erupt": {"path": "res://assets/audio/ability/passage/wf_erupt_%d.wav", "variants": 3, "db": -1.3, "voices": 2, "jitter": 0.08},
	&"wf_impact": {"path": "res://assets/audio/ability/passage/wf_impact_%d.wav", "variants": 3, "db": 3.0, "voices": 4, "jitter": 0.1},
	&"wf_crumble": {"path": "res://assets/audio/ability/passage/wf_crumble_%d.wav", "variants": 3, "db": -1.7, "voices": 2, "jitter": 0.05},
	# Hellmouth Spark's Wandering Mouth: the old mouth bursting shut, the ground groaning, the new mouth catching, its breath
	# (were cf_erupt, Heaven Splitter's hs_rumble, Dragonfire's dr_ignite and dr_breath).
	&"hm_erupt": {"path": "res://assets/audio/ability/passage/hm_erupt_%d.wav", "variants": 3, "db": 1.1, "voices": 2, "jitter": 0.05},
	&"hm_rumble": {"path": "res://assets/audio/ability/passage/hm_rumble_%d.wav", "variants": 3, "db": -2.4, "voices": 2, "jitter": 0.05},
	&"hm_ignite": {"path": "res://assets/audio/ability/passage/hm_ignite_%d.wav", "variants": 3, "db": 4.1, "voices": 2, "jitter": 0.05},
	&"hm_breath": {"path": "res://assets/audio/ability/passage/hm_breath.wav", "db": -0.1, "loop": true},
	# Hound Gate: the pack giving tongue at its quarry (was Dragonfire's dr_roar).
	&"hg_roar": {"path": "res://assets/audio/ability/passage/hg_roar_%d.wav", "variants": 3, "db": 2.6, "voices": 2, "jitter": 0.05},
	# Doors of the Dead: a ghost rising out of a door (was Will-o'-Wisp's q_wisp).
	&"dead_wisp": {"path": "res://assets/audio/ability/passage/dead_wisp_%d.wav", "variants": 3, "db": -0.6, "voices": 2, "jitter": 0.05},
	# A high level heard (LevelSound): each school's weight, a low swell and a long tail under a level-4/5 power's main cue.
	&"lvl_ruin": {"path": "res://assets/audio/ability/level/lvl_ruin_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	&"lvl_passage": {"path": "res://assets/audio/ability/level/lvl_passage_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	&"lvl_veil": {"path": "res://assets/audio/ability/level/lvl_veil_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	&"lvl_decree": {"path": "res://assets/audio/ability/level/lvl_decree_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	&"lvl_death": {"path": "res://assets/audio/ability/level/lvl_death_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	&"lvl_dominion": {"path": "res://assets/audio/ability/level/lvl_dominion_%d.wav", "variants": 2, "db": 2.0, "voices": 2},
	# Ambience (natural sound pass 2, Ambience plays them): the town's beds by day and by night and its fire bed, loops on
	# the Ambience bus; and the calls now and then near the camera, birds by day, a night call by night.
	&"amb_day": {"path": "res://assets/audio/ambience/amb_day.wav", "db": -10.0, "loop": true},
	&"amb_night": {"path": "res://assets/audio/ambience/amb_night.wav", "db": -8.0, "loop": true},
	&"amb_fire": {"path": "res://assets/audio/ambience/amb_fire.wav", "db": -3.0, "loop": true},
	&"amb_rain": {"path": "res://assets/audio/ambience/amb_rain.wav", "db": -17.1, "loop": true},
	# The year's own wind: leaves in autumn; a low, soft one over the snow.
	&"amb_autumn": {"path": "res://assets/audio/ambience/amb_autumn.wav", "db": -9.0, "loop": true},
	&"amb_winter": {"path": "res://assets/audio/ambience/amb_winter.wav", "db": -7.0, "loop": true},
	&"amb_thunder": {"path": "res://assets/audio/ambience/amb_thunder_%d.wav", "variants": 3, "db": -15.0, "voices": 2, "jitter": 0.06},
	&"amb_bird": {"path": "res://assets/audio/ambience/amb_bird_%d.wav", "variants": 4, "db": -16.0, "voices": 2, "jitter": 0.08},
	&"amb_night_call": {"path": "res://assets/audio/ambience/amb_night_call_%d.wav", "variants": 3, "db": -16.0, "voices": 1, "jitter": 0.05},
	# The echoes and the god's voice (ECHO, VOICE; tools/audio/real_powers.py): stereo, rolling from one side to the other.
	&"echo_thunder": {"path": "res://assets/audio/ability/echo/echo_thunder_%d.wav", "variants": 4, "db": -3.0, "voices": 4, "jitter": 0.05},
	&"echo_blast": {"path": "res://assets/audio/ability/echo/echo_blast_%d.wav", "variants": 3, "db": -3.0, "voices": 4, "jitter": 0.06},
	&"echo_stone": {"path": "res://assets/audio/ability/echo/echo_stone_%d.wav", "variants": 3, "db": -3.0, "voices": 3, "jitter": 0.05},
	&"echo_water": {"path": "res://assets/audio/ability/echo/echo_water_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.05},
	&"echo_fire": {"path": "res://assets/audio/ability/echo/echo_fire_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.05},
	&"echo_wind": {"path": "res://assets/audio/ability/echo/echo_wind_%d.wav", "variants": 3, "db": -3.0, "voices": 2, "jitter": 0.05},
	&"echo_church": {"path": "res://assets/audio/ability/echo/echo_church_%d.wav", "variants": 3, "db": -3.0, "voices": 2},
	&"echo_bell": {"path": "res://assets/audio/ability/echo/echo_bell_%d.wav", "variants": 3, "db": -3.0, "voices": 3},
	&"voice_ruin": {"path": "res://assets/audio/ability/echo/voice_ruin_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	&"voice_death": {"path": "res://assets/audio/ability/echo/voice_death_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	&"voice_dominion": {"path": "res://assets/audio/ability/echo/voice_dominion_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	&"voice_passage": {"path": "res://assets/audio/ability/echo/voice_passage_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	&"voice_veil": {"path": "res://assets/audio/ability/echo/voice_veil_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	&"voice_decree": {"path": "res://assets/audio/ability/echo/voice_decree_%d.wav", "variants": 3, "db": -8.0, "voices": 2},
	# The drama (docs/superpowers/specs/2026-12-31-drama.md, heard): the breath held before a sight that comes late and the toll of the last blow
	# (GreatMoment), what the town answers a great blow with, the beds of its mood and of the aftermath, and the aftermath's crows and one far bell (Ambience).
	&"drama_breath": {"path": "res://assets/audio/ambience/drama_breath_%d.wav", "variants": 3, "db": -4.0, "voices": 1},
	&"drama_toll": {"path": "res://assets/audio/ambience/drama_toll_%d.wav", "variants": 2, "db": -2.0, "voices": 1},
	&"town_rattle": {"path": "res://assets/audio/ambience/town_rattle_%d.wav", "variants": 4, "db": -8.0, "voices": 2, "jitter": 0.08},
	&"mood_uneasy": {"path": "res://assets/audio/ambience/mood_uneasy.wav", "db": -6.0, "loop": true},
	&"mood_storm": {"path": "res://assets/audio/ambience/mood_storm.wav", "db": -5.5, "loop": true},
	&"mood_ruin": {"path": "res://assets/audio/ambience/mood_ruin.wav", "db": -6.0, "loop": true},
	&"after_bed": {"path": "res://assets/audio/ambience/after_bed.wav", "db": -4.0, "loop": true},
	&"after_crow": {"path": "res://assets/audio/ambience/after_crow_%d.wav", "variants": 4, "db": -5.0, "voices": 2, "jitter": 0.06},
	&"after_bell": {"path": "res://assets/audio/ambience/after_bell_%d.wav", "variants": 2, "db": -3.0, "voices": 1},
	# The descend transition's dive (art-direction pass A, rounds 2-3: natural sounds; DescendTransition plays them on the SFX bus;
	# procedural, made from noise and oscillators only by tools/audio/procedural/descend/<cue>.py): air rushing past the falling camera
	# and building through the fall, a soft wide whoosh panning out to both sides as the cloud walls part, a soft low whump of air at the
	# landing. The wind and the whoosh overlap through the dive: their mix as played is -31.6 LUFS, 3.5 dB under the battle music's base
	# stem (-28.1); the whump alone -30.4 (tools/dev/descend_sound_check.py measures both and keeps the overlap 3 dB under). The town's bed
	# fading in under the end of the fall is amb_night / amb_day.
	&"descend_wind": {"path": "res://assets/audio/descend/descend_wind.wav", "db": -17.0},
	&"descend_part": {"path": "res://assets/audio/descend/descend_part.wav", "db": -17.5},
	&"descend_land": {"path": "res://assets/audio/descend/descend_land.wav", "db": -14.0},
	# The World Map's tarot card fan (Tarot Mission Cards; WorldMap plays them through UiSound; procedural, noise and oscillators only, by
	# tools/audio/procedural/cards/<cue>.py): a soft paper swish as each card lands in the deal, a paper flip when one turns over, a low
	# warm chime when one is chosen.
	&"card_deal": {"path": "res://assets/audio/cards/card_deal.wav", "db": -20.0},
	&"card_flip": {"path": "res://assets/audio/cards/card_flip.wav", "db": -16.0},
	&"card_choose": {"path": "res://assets/audio/cards/card_choose.wav", "db": -14.0},
	# The God's Chamber (step 7, ChamberSound plays them on the Ambience bus; tools/audio/foley/chamber/): the room's bed -- the brazier's
	# crackle over a soft room tone -- the occasional room sounds, and the chime and swell of a state first seen.
	&"chamber_bed": {"path": "res://assets/audio/chamber/chamber_bed.wav", "db": -10.0, "loop": true},
	&"chamber_sputter": {"path": "res://assets/audio/chamber/chamber_sputter_%d.wav", "variants": 3, "db": -14.0},
	&"chamber_log": {"path": "res://assets/audio/chamber/chamber_log_%d.wav", "variants": 3, "db": -14.0},
	&"chamber_wind": {"path": "res://assets/audio/chamber/chamber_wind_%d.wav", "variants": 3, "db": -13.0},
	&"chamber_moan": {"path": "res://assets/audio/chamber/chamber_moan_%d.wav", "variants": 2, "db": -12.0},
	&"chamber_sand": {"path": "res://assets/audio/chamber/chamber_sand_%d.wav", "variants": 2, "db": -15.0},
	&"chamber_page": {"path": "res://assets/audio/chamber/chamber_page_%d.wav", "variants": 3, "db": -15.0},
	&"chamber_quill": {"path": "res://assets/audio/chamber/chamber_quill_%d.wav", "variants": 2, "db": -15.0},
	&"chamber_chain": {"path": "res://assets/audio/chamber/chamber_chain_%d.wav", "variants": 2, "db": -17.0},
	&"chamber_chime": {"path": "res://assets/audio/chamber/chamber_chime.wav", "db": -11.0},
	&"chamber_swell": {"path": "res://assets/audio/chamber/chamber_swell.wav", "db": -10.0},
	# The Chamber's transitions (step 8, GodChamber and ChamberPageFade play them through UiSound, the UI bus): a soft whoosh with the zoom
	# into a station and each station's own sound with the press (the Ability Tree's page riffle, the altar's coin and chime, the World
	# Table's map unrolling, the Rite Door's groan), and the reverse whoosh as a page's Back fades out.
	&"chamber_whoosh": {"path": "res://assets/audio/chamber/chamber_whoosh.wav", "db": -8.0},
	&"chamber_whoosh_back": {"path": "res://assets/audio/chamber/chamber_whoosh_back.wav", "db": -8.0},
	&"chamber_riffle": {"path": "res://assets/audio/chamber/chamber_riffle.wav", "db": -9.0},
	&"chamber_coin": {"path": "res://assets/audio/chamber/chamber_coin.wav", "db": -8.0},
	&"chamber_unroll": {"path": "res://assets/audio/chamber/chamber_unroll.wav", "db": -8.0},
	&"chamber_groan": {"path": "res://assets/audio/chamber/chamber_groan.wav", "db": -7.0},
	# Music: real instrument samples (tools/audio/music/, rendered by tools/audio/music_render.py). Music plays these at its own level (Music.DB), so their db is not used.
	&"music_theme": {"path": "res://assets/audio/music/music_theme.wav", "db": 0.0, "loop": true},
	&"music_battle_base": {"path": "res://assets/audio/music/music_battle_base.wav", "db": 0.0, "loop": true},
	&"music_battle_drums": {"path": "res://assets/audio/music/music_battle_drums.wav", "db": 0.0, "loop": true},
	&"music_battle_lead": {"path": "res://assets/audio/music/music_battle_lead.wav", "db": 0.0, "loop": true},
	# The mission before the battle (music pass): the town's calm pieces and the tension stem in step with the battle's.
	&"music_town_day": {"path": "res://assets/audio/music/music_town_day.wav", "db": 0.0, "loop": true},
	&"music_town_night": {"path": "res://assets/audio/music/music_town_night.wav", "db": 0.0, "loop": true},
	&"music_capital_day": {"path": "res://assets/audio/music/music_capital_day.wav", "db": 0.0, "loop": true},
	&"music_tension": {"path": "res://assets/audio/music/music_tension.wav", "db": 0.0, "loop": true},
	# Music by situation: the chase's two stems (Music.CHASE) and the moods' own calm pieces (Music.MOOD_CALM).
	&"music_chase_base": {"path": "res://assets/audio/music/music_chase_base.wav", "db": 0.0, "loop": true},
	&"music_chase_drums": {"path": "res://assets/audio/music/music_chase_drums.wav", "db": 0.0, "loop": true},
	&"music_calm_festival": {"path": "res://assets/audio/music/music_calm_festival.wav", "db": 0.0, "loop": true},
	&"music_calm_rite": {"path": "res://assets/audio/music/music_calm_rite.wav", "db": 0.0, "loop": true},
	# God's Paths (the god select): the temple piece and one layer per school over it (Music.PATHS, Music.PATH_LAYERS).
	&"music_paths": {"path": "res://assets/audio/music/music_paths.wav", "db": 0.0, "loop": true},
	&"music_paths_ruin": {"path": "res://assets/audio/music/music_paths_ruin.wav", "db": 0.0, "loop": true},
	&"music_paths_passage": {"path": "res://assets/audio/music/music_paths_passage.wav", "db": 0.0, "loop": true},
	&"music_paths_veil": {"path": "res://assets/audio/music/music_paths_veil.wav", "db": 0.0, "loop": true},
	&"music_paths_decree": {"path": "res://assets/audio/music/music_paths_decree.wav", "db": 0.0, "loop": true},
	&"music_paths_death": {"path": "res://assets/audio/music/music_paths_death.wav", "db": 0.0, "loop": true},
	&"music_paths_dominion": {"path": "res://assets/audio/music/music_paths_dominion.wav", "db": 0.0, "loop": true},
	# Stingers (natural sound pass 6, Music.sting()): the night begins, its main objective is done, won, lost.
	&"music_sting_start": {"path": "res://assets/audio/music/music_sting_start.wav", "db": 0.0},
	&"music_sting_objective": {"path": "res://assets/audio/music/music_sting_objective.wav", "db": 0.0},
	&"music_sting_win": {"path": "res://assets/audio/music/music_sting_win.wav", "db": 0.0},
	&"music_sting_lose": {"path": "res://assets/audio/music/music_sting_lose.wav", "db": 0.0},
}

static var _cache := {}
## The variant each cue played last, so a cue with several never plays the same one twice in a row.
static var _last_variant := {}
## The last takes of the cues that keep them "apart", newest last.
static var _recent := {}
## Playback speed from the slow-mo (Impact.set_base_time_scale(): the player's own takes the sounds all the way down), independent of hit-stop dips in Engine.time_scale.
static var speed := 1.0
static var _echo_on := -1

var _pool: Array[AudioStreamPlayer2D] = []
var _rng := RandomNumberGenerator.new()
## The duck now, where it is heading, and how long it holds there (see DUCKS).
var duck_db := 0.0
var _duck_to := 0.0
var _duck_held := 0.0
var _after: Array = []  ## [seconds left, cue, ground position] of the aftermaths still to come
var _after_at := {}  ## aftermath cue -> the clock it last sounded
var _clock := 0.0
var _echo_at := {}  ## echo cue -> the clock it last sounded
var _voice_at := -INF
## While a great moment holds the picture: the beds and the music stay this far down (dB), whatever else ducks.
var hush_db := 0.0


static func echo_on() -> bool:
	if _echo_on < 0:
		_echo_on = int(not "--echo=off" in OS.get_cmdline_user_args())
	return _echo_on == 1


static func paths_for(cue: StringName) -> PackedStringArray:
	var entry: Dictionary = CATALOG[cue]
	var out := PackedStringArray()
	if entry.has("variants"):
		for i in range(1, int(entry.variants) + 1):
			out.append(entry.path % i)
	else:
		out.append(entry.path)
	return out


## Loads (cached) one stream for the cue; a random variant when the cue has several, never the one it played last.
static func load_stream(cue: StringName, rng: RandomNumberGenerator = null) -> AudioStream:
	var paths := paths_for(cue)
	var i := 0
	if rng != null and CATALOG[cue].has("apart"):
		i = _rested(cue, paths.size(), int(CATALOG[cue].apart), rng)
	elif rng != null and paths.size() > 1:
		var last := int(_last_variant.get(cue, -1))
		if last < 0:
			i = rng.randi() % paths.size()
		else:
			i = rng.randi() % (paths.size() - 1)
			if i >= last:
				i += 1  # skip the last one: the others stay equally likely
		_last_variant[cue] = i
	var path := paths[i]
	if _cache.has(path):
		return _cache[path]
	var stream: AudioStreamWAV = load(path)
	if stream != null and CATALOG[cue].get("loop", false):
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_cache[path] = stream
	return stream


## A take of `cue` that was not among its last `apart` (a man's cry one hears twice is a machine).
static func _rested(cue: StringName, count: int, apart: int, rng: RandomNumberGenerator) -> int:
	var lately: Array = _recent.get(cue, [])
	while lately.size() > mini(apart, count - 1):
		lately.remove_at(0)
	var free: Array[int] = []
	for k in count:
		if not lately.has(k):
			free.append(k)
	var i: int = free[rng.randi() % free.size()]
	lately.append(i)
	_recent[cue] = lately
	return i


static func clear_cache() -> void:
	_cache.clear()


func _ready() -> void:
	_rng.randomize()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer2D.new()
		p.bus = BUS
		p.max_distance = MAX_DISTANCE
		p.attenuation = 1.0
		add_child(p)
		_pool.append(p)


func play(cue: StringName, ground_pos: Vector2, db_offset := 0.0) -> AudioStreamPlayer2D:
	if not CATALOG.has(cue):
		push_warning("Unknown sfx cue: %s" % cue)
		return null
	var entry: Dictionary = CATALOG[cue]
	var p := _acquire(cue, int(entry.get("voices", 2)))
	if p.has_meta(&"fade"):
		var tween: Tween = p.get_meta(&"fade")
		if tween != null and tween.is_valid():
			tween.kill()
		p.remove_meta(&"fade")
	p.stop()
	p.stream = load_stream(cue, _rng)
	p.position = Iso.ground_to_screen(ground_pos)
	p.bus = bus_for(p.position)
	if entry.has("near") and p.bus != BUS_FAR:
		p.bus = entry.near  # a sound of the battle that keeps its edge as far as the screen goes
	var jitter: float = entry.get("jitter", 0.0)
	var level_jitter := _rng.randf_range(-LEVEL_JITTER_DB, LEVEL_JITTER_DB) if jitter > 0.0 else 0.0
	p.volume_db = float(entry.get("db", 0.0)) + db_offset + level_jitter
	p.set_meta(&"cue", cue)
	p.set_meta(&"base_pitch", 1.0 + _rng.randf_range(-jitter, jitter))
	p.set_meta(&"pitch_mul", 1.0)
	p.set_meta(&"started", Time.get_ticks_msec())
	p.pitch_scale = _pitch_for(p)
	p.play()
	if DUCKS.has(cue):
		duck_by(float(DUCKS[cue]) * float(DUCK_REACH.get(p.bus, 1.0)))
	if AFTERMATH.has(cue):
		follow(cue, ground_pos)
	if ECHO.has(cue) and echo_on():
		answer(cue, ground_pos, db_offset)
	return p


## Queues what answers the blow `cue`: its echo, the god's voice, and the town (`shook`), each unless it sounded too lately.
func answer(cue: StringName, ground_pos: Vector2, db_offset := 0.0) -> void:
	var back: Array = ECHO[cue]
	if _clock - float(_echo_at.get(back[0], -INF)) >= ECHO_REST:
		_echo_at[back[0]] = _clock
		_after.append([float(back[1]), back[0], ground_pos, float(back[2]) + db_offset])
	if VOICE.has(cue) and _clock - _voice_at >= VOICE_REST:
		_voice_at = _clock
		var voice: Array = VOICE[cue]
		_after.append([float(voice[1]), voice[0], ground_pos, float(voice[2]) + db_offset])
	if float(DUCKS.get(cue, 0.0)) <= SHAKES:
		shook.emit(ground_pos)


## Queues the aftermath of `cue` at `ground_pos` (AFTERMATH), unless the same aftermath sounded under AFTER_REST ago or is
## already on its way.
func follow(cue: StringName, ground_pos: Vector2) -> void:
	var row: Array = AFTERMATH[cue]
	var after: StringName = row[0]
	if _clock - float(_after_at.get(after, -INF)) < AFTER_REST:
		return
	_after_at[after] = _clock
	_after.append([float(row[1]), after, ground_pos])


## Pull the music and the beds down by `db` (negative) for a moment; a shallower duck than the one under way only
## keeps it held.
func duck_by(db: float) -> void:
	if db <= _duck_to + 0.5:
		_duck_held = DUCK_HOLD
	_duck_to = minf(_duck_to, db)


## The bus a sound at this screen position plays through: SFX near the camera, SFX_Mid further out, SFX_Far off screen.
func bus_for(pos: Vector2) -> StringName:
	if not is_inside_tree():
		return BUS
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return BUS
	var reach := (get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length()
	return bus_at((pos - cam.get_screen_center_position()).length() / maxf(reach, 1.0))


## The bus for a distance given as a share of the screen's centre-to-corner (0 at the centre, 1 at a corner).
static func bus_at(share: float) -> StringName:
	return BUS if share < NEAR else (BUS_MID if share < FAR else BUS_FAR)


func fade_out(p: AudioStreamPlayer2D, seconds: float) -> void:
	if p == null or not is_instance_valid(p) or not p.playing:
		return
	if not is_inside_tree():
		p.stop()  # no tween off the tree (a stage being torn down): stopped at once
		return
	var tween := create_tween()
	tween.tween_property(p, "volume_db", -60.0, seconds)
	tween.tween_callback(p.stop)
	p.set_meta(&"fade", tween)


## Multiplies the voice's pitch (on top of jitter and slow-mo).
func set_voice_pitch(p: AudioStreamPlayer2D, mul: float) -> void:
	if p != null and is_instance_valid(p):
		p.set_meta(&"pitch_mul", mul)


func stop_all(prefix: String) -> void:
	for p in _pool:
		if p.playing and String(p.get_meta(&"cue", &"")).begins_with(prefix):
			p.stop()


func _process(delta: float) -> void:
	_clock += delta
	if not _after.is_empty():
		var due: Array = []
		for a: Array in _after:
			a[0] = float(a[0]) - delta
			if float(a[0]) <= 0.0:
				due.append(a)
		for a: Array in due:
			_after.erase(a)
			play(a[1], a[2], float(a[3]) if a.size() > 3 else 0.0)
	for p in _pool:
		if p.playing:
			p.pitch_scale = _pitch_for(p)
	if _duck_held > 0.0:
		_duck_held -= delta
	else:
		_duck_to = move_toward(_duck_to, 0.0, DUCK_RELEASE * delta)
	_duck_to = minf(_duck_to, hush_db)
	var was := duck_db
	duck_db = move_toward(duck_db, _duck_to, (DUCK_ATTACK if _duck_to < duck_db else DUCK_RELEASE) * delta)
	if duck_db != was:
		_set_duck(duck_db)


func _exit_tree() -> void:
	duck_db = 0.0
	_duck_to = 0.0
	hush_db = 0.0
	_set_duck(0.0)


static func _set_duck(db: float) -> void:
	for bus: StringName in DUCK_BUSES:
		var i := AudioServer.get_bus_index(bus)
		for k in (AudioServer.get_bus_effect_count(i) if i >= 0 else 0):
			var fx := AudioServer.get_bus_effect(i, k)
			if fx is AudioEffectAmplify:
				(fx as AudioEffectAmplify).volume_db = db


func _pitch_for(p: AudioStreamPlayer2D) -> float:
	var mul := float(p.get_meta(&"base_pitch", 1.0)) * float(p.get_meta(&"pitch_mul", 1.0))
	return maxf(mul * speed, 0.05)


## Free voice, or steal the oldest voice of this cue once its voice limit is reached,
## or steal the oldest voice overall.
func _acquire(cue: StringName, voices: int) -> AudioStreamPlayer2D:
	var same: Array[AudioStreamPlayer2D] = []
	var free_voice: AudioStreamPlayer2D = null
	var oldest: AudioStreamPlayer2D = null
	for p in _pool:
		if not p.playing:
			if free_voice == null:
				free_voice = p
			continue
		if p.get_meta(&"cue", &"") == cue:
			same.append(p)
		if oldest == null or int(p.get_meta(&"started", 0)) < int(oldest.get_meta(&"started", 0)):
			oldest = p
	if same.size() >= voices:
		same.sort_custom(func(a, b): return int(a.get_meta(&"started", 0)) < int(b.get_meta(&"started", 0)))
		return same[0]
	return free_voice if free_voice != null else oldest
