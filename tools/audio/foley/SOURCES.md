# The sound library

`tools/audio/foley.py` and `tools/audio/music_render.py` read recordings, a soundfont and tools from a library outside
the repo: `KAK_SOUND_LIBRARY`, default `C:/BURIN_NITRO/SoundLibrary`. The repo keeps only the recipes, the scores and
the built WAVs; `assets/audio/CREDITS.md` lists every recording a recipe uses.

| Folder | What | Licence | From |
|---|---|---|---|
| `oga/<page>/` | about 90 sound packs: breaking, debris, explosions, fire, ice, water, wind, thunder, lasers, magic, roars, voices, a crowd, birds, crickets, outdoor ambiences | CC0 (each page's licence block checked; `manifest.json` has title, author, URL) | [OpenGameArt](https://opengameart.org), CC0 search |
| `kenney/impact-sounds/` | stone, wood, metal, glass and bell impacts | CC0 | [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| `wikimedia/` | church bells (Leverkusen, Litovel, Zabuhailo), a struck bell, the Hiroshima peace bell; a crowd at a distance and market recordings (the ambience) | public domain or CC0 (`manifest.json`) | [Wikimedia Commons](https://commons.wikimedia.org) |
| `usc/` | the USC Optical Sound Effects Library (Red Library, Gold Library, Sunset Editorial), 68 reels of film sound: swords, armour, arrows, men's cries and breath, crowds in battle, horses, a raven | CC0 (`manifest.json`); a few reels hold film music or a studio voice: no such part is used | [Internet Archive](https://archive.org/details/sound-effect-libraries-red-gold-sunset-editorial) |
| `synth/<power>/` | `tools/audio/synth.py`'s renders, the base layer of every power's recipe | this repo | `KAK_SYNTH_OUT=<library>/synth python tools/audio/synth.py` |
| `orchestra/sso-4.0/` | Sonatina Symphonic Orchestra 4.0 (SFZ): choir, strings, brass, organ, percussion; the music's instruments | CC Sampling Plus 1.0 (credit requested) | [peastman/sso](https://github.com/peastman/sso) |
| `orchestra/VSCO-2-CE-1.1.0/` | VS Chamber Orchestra 2 Community Edition (SFZ; its raw percussion and organ samples also serve a few recipes: the quiet powers and the Lantern) | CC0 | [sgossner/VSCO-2-CE](https://github.com/sgossner/VSCO-2-CE) |
| `tools/sfizz/` | sfizz 1.2.3 `sfizz_render`, plays the SFZ instruments | BSD-2 (tool only) | [sfztools/sfizz](https://github.com/sfztools/sfizz) |
| `soundfonts/GeneralUser-GS.sf2` | General MIDI instruments `music_render.py` can fall back to | GeneralUser GS licence 2.0: free for music, commercial too | [GeneralUser GS](https://github.com/mrbumpy409/GeneralUser-GS) |
| `tools/fluidsynth/`, `tools/ffmpeg/` | FluidSynth 2.6.1 (renders the MIDI), ffmpeg (converted the Opus files soundfile cannot read) | LGPL, GPL (tools only, nothing shipped) | FluidSynth and BtbN GitHub releases |
| `sao/`, `elevenlabs/` | generated takes, once `sao_generate.py` or `elevenlabs_generate.py` has run | see those scripts | |
| `sonniss/` | the Sonniss GDC 2026 bundle (7.5 GB), once downloaded in a browser: its site blocks scripts | royalty-free, no AI training, no redistribution as sound effects | [sonniss.com/gameaudiogdc](https://sonniss.com/gameaudiogdc) |

**Sonniss and this repo.** The repo is public. Sonniss forbids redistributing its sounds as sound effects, so a game
WAV built from a Sonniss recording must not be pushed to a public repo. Nothing here uses Sonniss yet.

Python needs `numpy`, `scipy`, `soundfile` and `mido` (`python -m pip install scipy soundfile mido`).

**Loudness and the listening sheet.** `python tools/audio/loudness.py` measures every WAV the catalog plays (ITU-R BS.1770-4
integrated loudness and true peak) into `tools/audio/loudness.tsv`; `--check` fails if a WAV no longer matches its row, so run the
tool after any recipe rebuild or new cue and commit the TSV. `--table` prints the played level (LUFS + catalog dB + the call's
offset) of every power's cues and the quiet floor; `tests/test_power_sounds.gd` reads the same numbers. `--mix CUE...` renders
`tools/audio/ab/v0112/mix_<cue>.wav` (the cue over `music_theme` at the game's music level) for `tools/audio/ab/v0112/LISTEN.md`,
the sheet the user listens with.

## Crowd panic (natural sound pass 3)

- Wikimedia Commons: `20080618KamagasakiRiot.ogg` (CC0, Kamagasaki450; a real riot, under the chaos bed),
  `Street_parade_carnival_people_yelling_kamelle_kamelle`, `Douzen_kids_on_playground`,
  `Church_people_walking_steps_with_reverb`, `Festival_concert_people_crowd` (public domain, stephan; converted from
  Opus to WAV with ffmpeg), `UncleSigmund - ahhh` and `NOW screaming` (CC0). The alligator scream recording was left
  out: it holds the famous "Wilhelm scream", which players would know.
- OpenGameArt (CC0): female-high-pitched-scream-sfx, girly-scream, female-distressed-no-no-no, plus the male yelling
  pack already in use. Modern English lines ("please help somebody", "come on let's run") are no longer used.
- Pass 4 (clearer, heavier): the beds keep their full range (no more 2.4-6 kHz low-pass), take less reverb, drop the
  kids and church steps, and get a stampede: a `scatter` layer of single footsteps from OpenGameArt `footsteps-0` and
  `footsteps-leather-cloth-armor` (CC0), each runner with its own distance, pace and crossing pan. The cries are drier.

## Animals and soldiers (natural sound pass 5)

- Dogs: OpenGameArt `dog-sounds` (one clean recording of several dogs: barks big and small, yelps), `dog-growl`,
  `dog-grunt` (CC0); Wikimedia Commons `Puppy at a night` (CC0, a whimper). `Bark (avk)` on Commons is a spoken word,
  not a dog: not used.
- Cats: OpenGameArt `meow`, `cat-purr-meow`, `kitten-mew` (CC0); Wikimedia Commons meows (`Meow of a Siamese cat`,
  `MeowUSA`, a Greek recording saved as `Greek_meow_2015-11-24.flac`, `GettingOutImpatient`, `Meow of a pleading cat`),
  `NoTrip` (yowls) and `Cat hissing - Zabuhailo` (CC0 or public domain).
- Soldiers: boots (`footsteps-0`) with a leather step (`footsteps-leather-cloth-armor`; the metal steps clanked like gunfire and are not used), a faint chainmail and spear swings (the RPG
  sound pack), Kenney impacts, the 150 combat pack's punches, and six low, steady yells from the male yelling pack for
  orders. The war horn is Sonatina's horn section (CC Sampling Plus, credited), a low call and a fifth above.

## Fire where it burns (natural sound pass 6)

- A burning building: OpenGameArt `fireplace-sound-loop` (the body) and Wikimedia Commons `Bones breaking wood fire ice
  crackling` and `Dry grass burning in open fireplace` (public domain, stephan and ezwa; converted to WAV with ffmpeg).
- Catching: OpenGameArt `catching-fire` and `fire-crackling` with the dry-grass burst. Timbers cracking: the 75 breaking
  pack's snaps, the 80 RPG pack's wood cracks pitched down, Kenney wood impacts, `tree-creaking`. Dousing: OpenGameArt
  `steam-release-sounds` (CC0, bart) after a splash from the 100 CC0 pack.
- A hit's aftermath (`ability/aftermath/`): the 100 CC0 pack's stones, the 75 breaking pack's hits and falls, `breaking-rock`
  pitched down for the first chunk, `stonerockorwoodmovednotick` for the settling, the 80 RPG pack's wood for what a tornado
  drops; dozens of hits per take, dense at first and thinning out.

## Interface (natural sound pass 6)

- `ui/`: the 100 CC0 pack's paper and wood, the 80 RPG pack's books and locks, the RPG sound pack's heavy cloth, Kenney
  wood impacts, OpenGameArt `bell-dingschimes` (CC0), Wikimedia Commons `Striking a bell 15cm large` and `Church bells -
  Leverkusen 2007`. The GodotSfxr originals are kept in `tools/audio/sfxr/_replaced/ui/`.

## Dominion, the mind (skill-tree sound audit)

- OpenGameArt (CC0): `dialog-vocal-samples` (short syllables and whispers that are not words), `creepy-incoherent-chanting`,
  `droning-sound-effects`, `ghost-breath`, `heartbeat-sounds`; Wikimedia Commons `SingingBowl1` and `SingingBowl2` (public
  domain, BambooBeast). Choir and brass layers rendered on Sonatina by `music_render.py` from
  `tools/audio/music/dom_choir_*.score.json` into `tools/audio/music/render/`.
- The Dominion powers no longer borrow Heaven Splitter, Nova or Judgement cues: each casts and takes hold with its own
  (`q_<key>` and `dom_*` under `ability/dominion/`).


## Ruin and Passage (skill-tree sound audit)

- Ruin (`ability/ruin/`): OpenGameArt (CC0) `35-wooden-crackshitsdestructions` (the cracks, pitched up, are the split air
  of a bolt), `5-break-crunch-impacts`, `rain-long-thunder` and `storm-siren` (the thunder only, never the siren),
  `100-cc0-sfx-2` thunder and stones, `earthquake-and-open-sesame`, `stone-door`, `breaking-rock`, `cave-in`,
  `low-rumbling`, `explosions-4`, `dull-explosion`, `chunky-explosion`, `spell-sounds`, `fire-staff-sound-effects`,
  `steam-release-sounds`, `wind1`; Wikimedia Commons `Earthquake.ogg` (public domain, igel457; converted to WAV). Choir
  and brass for Light of Solaris from `tools/audio/music/solar_choir_*.score.json`.
- Passage (`ability/passage/`): OpenGameArt (CC0) `iron-door`, `stone-door`, `monster-snarls` and
  `dog-snarl-grunt-grumble` and `16-monster-growls` (the hellhounds), `demon-voice` (growls, snarls, grunts and laughter
  only, never its words), `ghost-monster-voice-moaning-growling` (the ghosts; not the voice-line pack, whose lines are words),
  `6-short-water-splashes`, `water-waves`, `sea-and-river-wave-sounds`, `skippy-fish-water-sound-collection`, the Monster
  RPG 2 pack's water, door and chest, `portal-sound`, `4-space-portal-sounds`, `sick-noises`, the RPG sound pack's coins
  and cloth; Wikimedia Commons `Door handle creaking.ogg` (public domain, stephan; converted to WAV, pitched down to a
  door). Choir and brass for Heaven's Door from `tools/audio/music/heaven_choir_*.score.json`.
- The Ruin and Passage powers in the skill tree no longer borrow Heaven Splitter, Judgement, Nova, the laser, the orbital,
  the Dragon's roar, the Tsunami's water or Cinderfall's fire: each has its own cues. The hellhounds, demons and ghosts
  that Hound Gate and Doors of the Dead let out have voices of their own (`hound_*`, `demon_*`, `ghost_*`): heard as they come
  through, while they roam (VisitorVoices), when they bite, claw or touch, and when they fall.

## The town's children

- `citizen/child_play_*`, `child_cry_*`, `child_death_*`: Wikimedia Commons `Short clip of girl laughing.wav` (CC0,
  lmbubec), `Douzen kids on playground.ogg` (public domain, stephan), `Baby long wanting cry.ogg` and `Babys disappointed
  crying.oga` (public domain, natalie; converted to WAV, pitched down a little to a small child); OpenGameArt (CC0)
  `children-voices`, `group-giggling` (pitched up), `girly-scream`; the falls from Kenney's impact sounds. Wordless takes
  only: laughs, shrieks, giggles and cries, never a word.

## The Veil, the silent god (Veil authority powers, Task 12)

- `ability/veil/`: the cast cues of Slumber, Cloak of Night, Dreamless, Dread of the Dark, Shadow Play, The Swallowing Dark
  and Evernight (`v_<key>`), the Swallowing Dark's taking (`v_swallow_take`), Evernight's held night (`v_evernight_loop`, a
  seamless loop) and Blight's sickness on a person (`q_blight_ill`). Quiet, low and close: a breath, cloth, a held low note,
  a lamp guttering; never a bang, a scream or an alarm.
- OpenGameArt (CC0): `ghost-breath`, `horror-breathing` (one slow breath, pitched down), `breathing-tired`,
  `short-wind-sound`, `mild-wind-background-noise` (new here: Bashar3A, CC0; the night air), the RPG sound pack's `cloth`
  and `cloth-heavy`, `fire-crackling` and `catching-fire` (a lamp guttering out, reversed and low-passed); VSCO 2 CE's
  quiet organ pedal and manual (CC0, the held low notes). Nothing Sonniss-derived; nothing synthesized.

## Mission events

- `mission/msn_*`: OpenGameArt (CC0) `100-cc0-sfx` and `100-cc0-sfx-2` (doors, keys, a lock, stones), `horse-trotting`,
  `tree-creaking` (a cart's wheels, a gate's groan), `stone-rock-or-wood-moved-sound` (the bar drawn, the wheels' rumble),
  `footsteps-0`, `footsteps-leather-cloth-armor`, `150-combat-sound-effects` (blows), `male-gruntyelling-sounds` (grunts only),
  `breathing-tired`, `bell-dingschimes`, `air-whoosh`; Wikimedia Commons `Door handle creaking.wav`, `Hummel bee.ogg`
  (public domain, soerena; converted to WAV, pitched up to flies) and `20080618KamagasakiRiot.ogg` (low-passed, a mob's
  roar); Kenney's impact sounds. `msn_chant` lays `tools/audio/music/render/msn_choir_*.wav`, Sonatina's choir rendered
  by music_render.py.
- Tiers 2-5 add OpenGameArt (CC0) `crowd-shoutingspeaking-ambience` (low-passed to a murmur, a gasp), `cheers-0`,
  `grunts-male-death-and-pain` (groans only), `iron-door`, `stone-door`, `80-cc0-rpg-sfx` (chains), `rpg-sound-pack`
  (chainmail, armour, a sword drawn, heavy cloth, small metal), `75-cc0-breaking-falling-hit-sfx` and
  `ice-breakingshattering` (glass), `water-waves`, `6-short-water-splashes`, `steam-release-sounds`, `fire-crackling`,
  `catching-fire`, `ghost-breath`, `droning-sound-effects`, `35-wooden-crackshitsdestructions`, `woodcutting`,
  `saw-or-wood-impact`; Wikimedia Commons `Festival concert people crowd.wav`, `Church people walking steps with
  reverb.wav` and `Striking a bell 15cm large.wav`. `msn_fanfare`, `msn_preach` and `msn_doom` lay
  `tools/audio/music/render/msn_{fanfare,preach,doom}_*.wav` (Sonatina/VSCO trumpets, choir, tam-tam and organ pedal).

## Real powers and the drama (2026-12-31)

The recipes of this part are written by `tools/audio/real_powers.py` (`--check` measures the built files against the bar of
docs/superpowers/specs/2026-12-31-power-sounds.md). They rebuild Smite, Ember, Scatter Strike, Earthshatter, Dragonfire Parade, Cinderfall
Barrage, Wrath of the Sky, Tsunami, Solaris, Tornado, the Pale Serpent and the Gate Below, and add `ability/echo/` (what comes back from the hills,
the gods' voices) and the drama's `ambience/` (`drama_*`, `town_rattle_*`, `mood_*`, `after_*`). Every recording is CC0 or in the public domain.

- New here, OpenGameArt (all CC0): `storm-arwen-2022` (Tsorthan Grove), `ocean-splash` (Thimras), `dynamite-sound-effect` (Listener),
  `mechanical-explosion` (Spring Spring), `ambient-horror` (techiew).
- New here, Wikimedia Commons: `385098 morganpurkis volcano.ogg` (CC0, morganperkins); `Storm thunderbolts.ogg` and `Thunderstorm after hot summer
  day 17 minutes` 01, 02 and 03 of 04 (public domain, stephan; converted to FLAC); `Howling wind.ogg` (CC0, Tvabutzku1234); `Killiney Hill Storm
  Floris 20250804 1537.ogg` (CC0, Karlunun); `American Crow.ogg` (public domain, G. McGrane); `Common Raven.ogg` (public domain);
  `Explosions-LS100150.ogg` and `Explosions-LS100152.ogg` (public domain, Fg2); `Explosion 10.ogg` (public domain, tcpp).
- The gods' voices (`voice_ruin_*`, `voice_death_*`) and the choir under `mood_ruin` lay `tools/audio/music/render/voice_*.wav` and `mood_choir.wav`,
  Sonatina's choir rendered by music_render.py from the scores beside them. Wordless.
- In the library, not used: `crow-caw`, `crows-singing`, `explosion-8`, `dragon-flap-0`, `moving-boulder`, `Fire Crackle`, `Explosion-LS100155`.

## Dominion and Decree (2027-01-01)

`tools/audio/holy_powers.py` writes these recipes and checks them (`--check`; the design: docs/superpowers/specs/2027-01-01-holy-power-sounds.md).
They rebuild the twenty skill-tree powers of Dominion and Decree, and add the held chords of a window of light (`dom_hold_calm`, `dom_hold_ward`), its
end (`dom_close`), the shove of Eminent Domain (`ed_tear`), a church's and a bell's answer from the far walls and the two gods' voices
(`ability/echo/`). Every recording is CC0 or in the public domain.

- New here, OpenGameArt (all CC0): `31-pings-and-metal-filing-sounds` and `chain-winch-sounds` (bart), `various-paper-sound-effects` (Luckius),
  `moving-boulder` (themightyglider).
- New here, Wikimedia Commons (all public domain, converted to WAV): `Binging glass.ogg` (hugh), `Cathedralofthedowns.ogg` (acclivity),
  `Grinding and tapping ro.ogg` and `Windy breath.ogg` (stilgar), `Heavy breathing 2.ogg` (ezwa), `Rainstick (1).ogg` (tamanders), `Turning a page.ogg`
  (planish), `Water vaporizing on hot stones.ogg` (natalie), and by stephan `Gong or bell vibrant.ogg`, `Assorted gravel rock and stones.ogg`,
  `Book paper pages assorted.ogg`, `Hitting a wire cage.ogg`, `Hitting wooden pole.ogg`, `Metal cabinet door jarring.ogg`, `Metal drop thump.ogg`,
  `Rusty metal door clasp.ogg`, `Rusty metal door clasp 02.ogg`, `Springlocked cellar door.ogg`, `Writing with inkpen.ogg`.
- The organ and the choirs (`church_*`, `voice_dominion_*`, `voice_decree_*` in `tools/audio/music/render/`) are VSCO 2 CE's organ and Sonatina's
  choirs, rendered by music_render.py from the scores beside them. Wordless.
- The Crusade battle and the Cube's rite had borrowed four of the old cues. They kept them as they were, as `mission/war_unbar_*`,
  `mission/cube_rise_*`, `mission/cube_hum` and a ratchet, which the battle's own winch has since replaced.

## The Crusade battle (2027-01-01)

`tools/audio/battle.py` writes these recipes and checks them (`--check`; the design: docs/superpowers/specs/2027-01-01-battle-sound.md). They are all
in `assets/audio/war/`: single blows, arrows, the men, horses, the engines, the horns, and what never stops (`war_field`, `war_host`, `war_roar`,
`war_fray`, `war_gallop`, `war_tower_roll`). `war_roar` and `war_fray` are made of the built files, so they are built last. Every recording is CC0 or in
the public domain.

- New here, OpenGameArt (all CC0): `medieval-sound-effects-weapon-impacts` and `medieval-sound-effects-weapon-textures` (StillNorthMedia),
  `fantasy-weapons-and-apparel-sfx-library` (Jan Schupke), `15-vocal-male-strainhurtpainjump-sounds` (qubodup).
- New here, Wikimedia Commons (CC0): `Six Horses Galloping By.ogg` (Bruno Auzet).
- The horns (`war_horn_*` in `tools/audio/music/render/`) are Sonatina's horns, trombones and tuba, rendered by music_render.py from the scores beside them.
- Voices have no words: where many men cry out, a dozen single cries lie over each other at different pitches over a distant riot.

## Veil's ten powers (2027-01-02, `tools/audio/veil_powers.py`)

- Cloth, creaks, breath, earth and wind are from the USC Optical Sound Effects Library (CC0, archive.org, archived by Craig Smith): Red Library Foley Props 2, 3 and 5,
  Creaks, Voices Women; Gold Tape 27, 43 and 55/56; SSE Library Creatures, Designed, Dirt/Sand and Geothermal. Gold Tape 39's diver was tried and left out: it whistles at 1.6 kHz.
- The man's breath is Wikimedia Commons' `Breathing man` (public domain). The snore, the cough and the wet lid of the Pale Eye are OpenGameArt's CC0 packs.
- The humming voices (`voice_veil_*`, `veil_hum`, `veil_gone_*` in `tools/audio/music/render/`) are the "voice oohs" of GeneralUser GS, played by FluidSynth from the scores
  `tools/audio/veil_scores.py` writes, with everything over 1.5 kHz taken away.
- No ghost's moan, vampire's bite, slime or machine from a game pack is left in Veil.
