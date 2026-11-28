# Tier 1 rework: shared groundwork before four parallel worktrees

## Revision 1 (2026-11-28; the user's approved changes, plus the Warning items)
- **P13 (G), new.** One shared Stealth reward for all five missions, the Warning included: the same UNSEEN banner and the same results mark. The Warning moves onto it, and its refs stay unchanged (see 1.1).
- **P14 (H), new.** A launcher that opens the game straight on a mission, one per mission and the Warning too, so each can have its own "Play - <mission>.bat".
- **P15 (F), new.** A verb-to-playstyle table, so a test can check that every hint names at least three playstyles.
- **P1 has a guard.** Extracting the quiet rings may not move any Warning reference row at all (see step G1).
- **P1 changes for the Tribute.** It no longer has posts. Only a moving doorstep ring stays, used by Tribute and Prayers.
- **P5 has two looks.** The quota objective shows coin per house for the Tribute and a fill bar per granary for the Harvest (D).
- **The Lamb's gate state.** It needs a CLEAR/WATCHED gate tag. That is Lamb-only and stays in its branch.
- **The order.** G7 (P13, P14) is added; P15 joins G2.

Draft, 2026-11-28, read on feat/Develop-Main fca87afc. It covers what the four missions (The King's Tribute, The Broken Harvest, The Lost Lamb, First Prayers) share with the landed Warning and with each other. It says what must become shared code **before** four branches start, in what order, and how the conflict hotspots are split.

## 1. The pieces, from the Warning and new

| # | Piece | Where it is today | Used by | Must be shared first? |
|---|---|---|---|---|
| P1 | **Quiet rings**: hold the soldiers and idle citizens in a ring, hush others away, release when the post ends; also held men, `post_held`, `busy()` and `wish_keepout()` | inside `StarfallDirector`: `_quiet_posts`, `_hush_step`, `_release_posts`, `_move_soldier`, `_clear_spot`, `_out_spot`, `_walks_out`, `_hold`, `_give_back`, `_let_go`, `_home_ring`, `_ring_of`, `_gap`, `_nearest_first`, `wish_keepout`, `busy`, `posts_held`. The generic hooks are already shared: `Person.post_held`, `Crowd.wish_keepout` (set by `descent.gd:70` from `MissionDirector.wish_keepout()`), `MissionDirector.busy()` (read by `night_rules.gd:39`, `lantern_watch.gd:427`) and `crowd.gd:1006` (the wall loop skips `post_held`). | Tribute (a **moving** doorstep ring only, since revision 1 has no posts), Prayers (the well door, plus two pair rings), the Warning (refactored, byte-identical, see G1) | **yes** |
| P2 | **Verb-only step and hint tables** | `MissionSteps.STEPS` (`mission_steps.gd`) and `MissionHints.LINES` (`mission_hints.gd`), one dict each for every mission | all four | **yes** (split, see 3) |
| P3 | **The "dreams" rule**: confused at his post before his task, he forgets it for the night | `WarningDirector.dreams_stop` (Warning-only flag) | Lamb (the warden's watch) and Prayers (the well guards and the brothers). The Tribute no longer uses it: revision 1 has no posts, and a confuse at the door is its own counter. | **yes**, a small MissionDirector helper |
| P4 | **Watchers out of the walls**: a non-carrier (warden, Faithful, patrolman) set down or led out of the walls walks off the map for the night | carriers only: WarningDirector W1, `AssassinateDirector.walls_stop`, Harvest H1, all on `MissionDirector.send_off()` / `leaving` / `_step_leaving()` and `Walls.outside()` | Lamb (wardens, patrols), Prayers (door Faithful, brothers), Harvest (watchmen, optional) | **yes** (removes Passage's reliance on the D25 dead end) |
| P5 | **Quota ledger and objective**: bounded units per source, carried, secured; `attainable()`; win when attainable < quota, lose when secured >= quota. **Two looks (D):** coin per source on house tags plus a satchel tag (Tribute); a draining fill ring per source on granary tags (Harvest). The ring uses the existing 0-1 fill MapTag (map_tag.gd:35); verify that it reads as a stock bar. | new (the GDD's §03 example) | Tribute, Harvest | **yes** |
| P6 | **BURN-style why-not banners**: "HE RUNS BURNING" for Ember on a person, and "HE STOPS, BUT KEEPS ..." for a pause | `WarningDirector.BURN_BANNER`, `burn_why()`, `STOPS_BANNER`; `MissionDirector._cast_reaches()` and `_may_kill()` are already shared | all four (Ember on a collector, a carter, a warden, a Faithful) | **yes**, move `burn_why` to MissionDirector (the Warning calls the moved one) |
| P7 | **Gate per mission** at the W-R5 bar (3/3 per type, idle at most 45, none 3/3) | `tools/dev/god_gate.sh`: board only for `warning` (line 34), three inline idle allowances (D34, D40, D46), and a 2/3 bar inherited from `gate.sh` (the Warning's 3/3 was read by eye) | all four | **yes** |
| P8 | **Board apply per mission** (W-R1: the single-star version unchanged) | `TierBook.board()`'s `match id` and `_warning(m)` in `tier_book.gd` | all four | **yes** (stubs) |
| P9 | **Reference rows** | per mission already: `tools/dev/refs/god_t1_<m>.tsv`, `capital_<m>.tsv`; shared: `routes_t1.tsv` (non-board rows, will not move), `references.tsv` (`tax_*`, `harvest_*` single-star rows, will not move) | all four | no (already split); add a `<m>_board_*` row family per mission file |
| P10 | **Policy helpers** | `tools/dev/routes/god_t1.gd` (GodT1): `amber_breath` (seal then breath), `outside_spot`, `road_ahead`, `body_near`, ...; Warning-local loops in `god_t1/warning.gd` (`_posted`, `_each`, `_beyond`, `_out_spot`) | all four | **yes** for the generic ones (lift out, posted-target loop) |
| P11 | **ClarityKit board world** | `tests/clarity_kit.gd` (`world`, `defs_for`, `phases_of`, `texts`, `check_coverage`) | all four's verb cases | **yes** if `defs_for(id)` does not yet return the board def (**verify**) |
| P12 | A "wonder he sees" helper, and the guards' "distracted" state | new | Prayers only | no (it stays in the Prayers branch) |
| P13 | **The shared Unseen reward (G)**: one rule, one UNSEEN banner (when kept at the win, and when lost), one results-screen mark | `UnseenObjective` (unseen_objective.gd: FAILED once `crowd.alarms.stage >= LOCAL_EMERGENCY`). Only the Warning uses it today, re-added in `TierBook._warning()` (W-R6), because `board()` clears every board mission's bonuses. | all five | **yes** |
| P14 | **Open straight on a mission (H)**: a command-line entry that starts a board night of `<id>` with a god type, on a test save | `game.gd:432-440` has `--mission=<id>`, but it only puts the mission on the board or the Prepare screen. The Warning's launcher just opens the game, and the user picks the card. | all five | **yes** (game.gd is a hotspot) |
| P15 | **Verb-to-playstyle table (F)**: kill = Elimination; strike, burn = Destruction; rot = Sabotage; seal, banish, hold = Containment; lead, confuse, lure, calm = Manipulation; scare = Chaos. Stealth is an exposure profile, not a verb. | new: a const beside `MissionVerbs.VERBS` (a new file, `mission_playstyles.gd`, so mission_verbs.gd is not edited) | all five's hint lines | **yes** (with G2) |

### 1.1 The Warning moves to the shared pieces (documentation of intent; no design change)
- **P13. The Unseen reward.** The shared rule **is** the Warning's rule: no Local Emergency, read only. On top of it come the shared banner and the results mark. So the Warning "replaces its own unseen rule" with one whose verdict is identical.
  - **Does it move any ref?** No. The behaviour_check checksum hashes "everyone's position and mind" (behaviour_check.gd:3). A bonus objective only reads, and banners move nobody. The `outcome:` rows read won/lost, and Unseen never decides a win. So no state digest or reference row moves.
  - **What can change:** FLOW checks or tests that read the results screen's bonus text, for example the label "Unseen" or a new mark. Those are text checks, not refs. They are updated in G7's own commit and named there.
- **P14. A Warning entry.** `--play=warning --god=<type>` lets the user have "Play - The Warning.bat" beside the four new ones.
- **F.** `warning.relay` and `warning.bell` name only "kill". They are shared with the single-star Warning (W-R1), so meeting F needs board-only keys. That is a text-only change and refs-neutral. It is left as an open question in summary.md; see warning.md.

## 2. The order (one groundwork branch, landed before the four start)

Each step is landed and gated alone, with the "check before every merge" routine. Refactors are proven with `tools/dev/state_digest.gd` and the refs, never with captures.

1. **G1. QuietRings extraction (P1). This step carries a guard: no Warning reference row may move.** New `src/game/mission/quiet_rings.gd`, `class_name QuietRings`, a RefCounted owned by a director.
   - **API (proposed):**
     - `setup(d: MissionDirector, spots: Array[Vector2], r := 3.0)`;
     - `held_by: Callable` (which spots are held now);
     - `is_mine: Callable` (never move or turn these: the watchmen, carriers, candidates);
     - `step(delta)`, which does hush plus release;
     - `move_spot(i, at)`, for the Tribute's doorstep ring;
     - `busy(p)`, `keepout() -> Array[Vector3]` and `teardown()`.
   - StarfallDirector delegates to it, with no behaviour change. **Proof:**
     - `warning_board_*`, `capital_starfall.tsv`, `starfall_toll*` and the single-star `warning_*` rows all unchanged;
     - `digest` and `crowd_check` unchanged;
     - `tests/test_starfall.gd` and `test_warning_rework.gd` green.
   - **The guard.** Every Warning reference row must stay **byte-identical**, with **no re-recording**. A moved row is a groundwork bug, to be fixed before G1 lands. The rows:
     - `god_<type>_warning_*`: all of `tools/dev/refs/god_t1_warning.tsv`, including `god_ruin_warning_none_*`;
     - `warning_b_play_1..3` (`routes_t1.tsv`);
     - `starfall_toll_1..3` (`lantern_herald.tsv`);
     - `capital_starfall_*` (all of `capital_starfall.tsv`);
     - **the guard set:** `digest`, `crowd_check`, `calm`, the single-star `warning_*` rows (`warning_none_*`, `warning_play_*`, `warning_toll_*`; W-R12) and `ringers_*`.
   - The command: `bash tools/dev/refs_check.sh --only='^(god_[a-z]+_warning_|warning_|starfall_toll_|capital_starfall_|ringers_|digest|crowd_check|calm)'`, through heavy.sh. Expect `bad=0`.
   - **This is the largest and riskiest step, so it goes first.**
2. **G2. The text split (P2) and the playstyle table (P15).** `MissionSteps.STEPS` and `MissionHints.LINES` become lookups that fall through to per-mission text files: `src/game/mission/text/` with `tribute_text.gd`, `harvest_text.gd`, `lamb_text.gd` and `prayers_text.gd`, each with `const STEPS := {}` and `const LINES := {}`. They are created **empty**, and a fixed registry const lists the four, so no branch edits the registry. Board phases use new keys (`tax_collector.posts`, ...), so the single-star lines never move. `test_mission_hints.gd` and `test_mission_steps.gd` iterate the merged tables. A test checks that every board hint line names verbs from at least three playstyles (P15). The Warning's two shared lines are exempt until the user rules (warning.md). **Proof:** the merged tables equal today's (a test), and every ref is unchanged.
3. **G3. Stubs and markers (P7, P8).**
   - `TierBook.board()` gets the four `match` arms, each calling `TributeBoard.apply(m)`, `HarvestBoard.apply(m)`, `LambBoard.apply(m)` or `PrayersBoard.apply(m)`. They are new files that start as **no-ops**.
   - `god_gate.sh` reads a marker from each policy file (`grep -q '^const BOARD := true' routes/god_t1/<s>.gd`) to add `--board` and to judge **wins 3/3** (new `gate.sh --wins=3`). The inline idle allowances become a per-policy const (`const IDLE_MAX := {"death": 60}`), read the same way, and ignored on the board.
   - Each branch then flips only its own file.
4. **G4. QuotaLedger and QuotaObjective (P5).**
   - `src/game/mission/quota_ledger.gd`: sources, units, carry, secure, lose a source, lose carried, `attainable()`, `won()`, `lost()`; read-only accessors for the why-nots and the bots.
   - `src/game/mission/quota_objective.gd`: the row "Tribute 15/60 (85 left)". **Verify** that the HUD's objective row takes a free label plus `n/m` without a Hud change; if not, the Hud change is made here, once.
   - Unit tests. No mission uses them yet, so no ref moves.
5. **G5. MissionDirector helpers (P3, P4, P6).**
   - `confused_at(p, at, r) -> bool` and `DREAMT` (banner pattern) for P3.
   - `send_off_watchers(people)`: every frame, anyone listed who is out of the walls is `send_off()` and reported through a `watcher_gone` signal (P4).
   - `burn_why(key, at, people)`, moved from WarningDirector, which keeps calling it (P6).
   - **Proof:** all refs unchanged (opt-in).
6. **G6. Bot and test helpers (P10, P11).**
   - Move the Warning's `_posted` and `_each` loops and a `lift_out(bc, ctx, who, beyond)` (Skylift to the nearest out-of-walls spot) into `god_t1.gd`; `warning.gd` calls them.
   - Add `ClarityKit.board_world(id)` if needed.
   - **Proof:** `god_gate --only=warning` 6/6 at 3/3, and its refs unchanged.

7. **G7. Unseen and the launcher (P13, P14).**
   - **Unseen.**
     - `UnseenObjective` becomes the shared reward: the same rule, plus `Rules.banner` "UNSEEN" once at the win if it is still kept, and "SEEN - THE UNSEEN MARK IS LOST" once when it fails.
     - The results screen shows one mark (the existing bonus row, a fixed icon and label).
     - A helper `TierBook.with_unseen(m)` re-adds it to every Tier 1 board mission. The Warning's `_warning()` calls the helper and keeps its own line out.
     - Each branch's `<m>_board.gd` calls the helper.
     - A mission may add a reason that the mark is lost, through a director hook `unseen_lost() -> bool` (default false): a delivered report in Prayers, for example. It is OR'd into the rule, so the Warning (with no hook) is unchanged.
   - **Launcher.**
     - In `game.gd`, `--play=<board id> [--god=<type>] [--city=<id>]` starts that board night at once: the god's real tree at level 1, only its two starters, the Endless dev budget.
     - It runs on `user://test_play.cfg`, never `kak_save.cfg` (the windowed-tests rule).
     - Each mission gets a "Play - <mission>.bat" in Desktop\KAK Test Builds, pointing at its worktree: `--play=warning`, `--play=tax_collector`, `--play=spoiled_harvest`, `--play=lost_lamb`, `--play=first_prayers`. Without `--god`, the god-select step shows first.
   - **Proof:** refs unchanged; the FLOW results checks are updated if they read the bonus text; a test that `--play` never writes `kak_save.cfg`.

Then the four worktrees start from the groundwork tip, one per mission.
- **Landing order (recommended):** Harvest first (the smallest change: stock from 0:00 plus the ledger). Then Tribute (the second ledger user, a larger director change). Then Lamb. Then Prayers (the largest rewrite, and it needs the P4 rule proven).
- Each lands alone, with a fetch, a trial merge (a throwaway commit first), a gated merged tree, and its own refs re-recorded with approval.

## 3. Conflict hotspots, and how they are split

| File | Why all four touch it | Split |
|---|---|---|
| `src/game/descend/tier_book.gd` | `board()` match, `_warning`-style apply, MISSION_TAGS (wish filters) | G3 adds all four arms calling per-mission files. MISSION_TAGS entries for the four are set in G3 too (e.g. `"tax_collector": ["hunts_tax_collector"]` stays). Branches edit only `<m>_board.gd`. |
| `src/game/mission/mission_steps.gd`, `mission_hints.gd` | one dict each | G2: per-mission `text/<m>_text.gd`, registry fixed. |
| `tools/dev/god_gate.sh`, `tools/dev/gate.sh` | board list, idle allowances, the 3/3 bar | G3: markers and consts in each policy file. No branch edits the scripts. |
| `tools/dev/routes/god_t1.gd` | shared bot helpers | G6 adds the generic ones. A branch that needs a new helper keeps it **in its own** `god_t1/<m>.gd`, and it is promoted after landing. |
| `src/game/game.gd` | the `--play` entry (P14) | G7 only. Branches never touch it; each mission's .bat only passes its id. |
| `src/game/mission/unseen_objective.gd`, the results screen | the shared Unseen reward (P13) | G7 only. A branch adds only its `unseen_lost()` hook in its own director. |
| `src/game/mission/mission_director.gd` | the P3, P4 and P6 helpers | G5. A branch must not add to it. If one truly must, it adds a new function at the **end** of the file, under a `# --- <mission> ---` comment, so merges are mechanical. |
| `src/game/mission/warning_director.gd`, `starfall_director.gd` | the P1 and P6 extraction | G1 and G5 only. Branches never touch them. |
| `tools/dev/behaviour_check.gd` | the scenario dispatch (lines ~569-580), `--board`, report fields | Already per scenario; `--board` works for all four (the board sweep ran). Branches report through `director.report()`, so no edit is needed. If one is needed, it stays inside that scenario's `elif` arm. |
| `tests/clarity_kit.gd`, `tests/test_tier1_board.gd`, `tests/test_tier1.gd`, `tests/test_god_routes.gd`, `tests/test_tier1_wishes.gd` | cross-mission tests | Each branch adds its checks to its **own** new test file (`tests/test_<m>_rework.gd`). Edits to the shared ones are limited to that mission's existing rows. `test_god_routes` (the filler ban) needs no edit. |
| `tools/dev/refs/*.tsv` | rows | Already per mission (`god_t1_<m>.tsv`, `capital_<m>.tsv`). New rows go only there. `routes_t1.tsv` and `references.tsv` must not move (the single-star rows; board-only rework). |
| Base directors | `assassinate_director.gd` (Tribute), `raze_director.gd` + `harvest_director.gd` (Harvest), `escort_director.gd` + `lost_lamb_director.gd` (Lamb), `miras_house_director.gd` + `first_prayers_director.gd` (Prayers) | Each base belongs to **one** branch, so no cross conflict. Every flag defaults off, because each base also serves other missions (Informer, Bishop; Crown's Bread, Armoury; Prisoner, Exodus; Mira's House), whose rows must not move. |
| Capital overrides | `src/game/town/cities/capital_missions/<m>.gd` | Already per mission. |
| `src/game/mission/mission_book.gd` | single-star defs | **Not touched** (W-R1 style); the board apply sets goal and lose texts. |
| Docs, Ledger, Discord | each mission's rulings and summary | Per-mission docs files (`docs/KAK_T1Rework_<m>_Rulings.md`); one Ledger task per mission. |

## 4. Rules every branch keeps (the gate per mission)
- `bash tools/dev/god_gate.sh --only=<s>` gives `pass=6/6 none_lost=1/1 PASS` with **3/3 on every pair** and idle at most 45. The median is printed, never judged (decision 4).
- **Verb-only text:**
  - every verb a line names has a ClarityKit case in the board world;
  - every colour word is a tag drawn in that phase;
  - a step is at most 32 chars, and a hint fits `Hud.HINT_LINES` x `HINT_W`.
- `why_not()` reads only and draws no RNG (`ClarityKit.assert_read_only`).
- **Refs:**
  - only that mission's board rows move, re-recorded in the task commit with approval;
  - the single-star rows (`tax_*`, `harvest_*`, `lamb_*`, `prayers_*`, and the `god_<type>_<m>_play_*` rows on non-board runs) must not move;
  - `digest` and `crowd_check` unchanged;
  - FLOW on a quiet machine before landing.
- Heavy runs go through `kak-tools/heavy.sh`, with `--jobs=2` when another session runs Godot.

## Note (groundwork A fix round)
`BURN_BANNER`, `DREAMT` and the `watcher_gone` signal (and `_watcher_tried`) are now MissionDirector base members. Mission branches must not redeclare them in a director subclass (GDScript rejects it). `watcher_gone` fires at send_off(); use `left_the_map` for the leaving of the map.
