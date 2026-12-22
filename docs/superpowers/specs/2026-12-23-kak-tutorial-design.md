# KAK Tutorial: highlight and explain every feature the first time

Date: 2026-12-23. Branch: `feat/tutorial` (worktree `C:/BURIN_NITRO/Godot/GIT/vfxProve-tutorial`, cut from Develop-Main 33ea9511).
Discord #ideas post 1585010702987296948 (PROGRESS). Ledger idea `i-you-tutorial`.

## 1. Intent

The user (2026-12-23): "When player first time meet feature I'd like to have some introduce like a highlight and describe it. For
example when player doing first mission you'll have to introduce player every thing on the screen include what they'll have to do
also. Try introduce and highlight each and every important part."

Why: a new player meets a dense game (six gods, a hub with four stations, a world map of mission cards, an ability bar with a
gauge, a HUD with a dozen plates, wishes, suspicion, the Lantern) with no one to show them what each part is. Playtests already
showed players lost on what to do (Mira's House, The Informer, the wishes). The tutorial makes the first hour readable.

Decided with the user:
- Spotlight cards: the screen dims except the feature, which is outlined; a short card explains it.
- Every important feature gets an introduction the first time the player meets it.
- The first night is a **dedicated, safe tutorial night built on The Warning** (the user: "As you recommend"): fixed and easy,
  and the player cannot lose until the walkthrough ends.

## 2. Goals, non-goals, anti-goals

Goals
- G1. A first-time player can finish the guided first night without outside help and knows what every HUD part is for.
- G2. Every feature in §6 gets a card the first time the player meets it, on any save.
- G3. Each card teaches one thing, in at most two short lines; actions are taught by having the player do them.
- G4. The player can turn tips off, skip the tutorial, and see tips again.
- G5. Adding a card for a future feature is one table entry plus a rect getter on its screen.

Non-goals
- No change to any rule, number, timing or reference outside the tutorial night (scripted runs never see a tip, §9).
- No locked stations or locked features: tips explain, they never gate.
- No voice-over, no localisation work, no new art beyond the overlay's drawn outline and card.
- Crusade War, the DEV board, Sandbox and the test-mode Board get no tips in this round.
- No "Tips" codex page this round (listed as a follow-up).

Anti-goals (failure even if it works)
- A wall of text, or several cards at once.
- A card that appears while the player is about to lose (loss warning up, or the last 15 s of the clock).
- A card naming which power wins (the verbs-only rule of Mission Clarity).
- A tip appearing in a test, a FLOW run, a `--play`/`--capture` run or a reference row and moving its checksum.
- Tutorial state written to the user's real save from a scripted run.

## 3. Constraints (from the code today)

- Screens are built by `Game.go_to()` from `Game.Screen` (src/game/game.gd:9, 943-1128); actions route through `on_action()`.
- A new god's first night is a seeded draw from the Tier 1 bag (src/game/god/mission_cards.gd:21-27, 61-63); nothing forces The
  Warning today.
- Per-god data: `user://kak_god_<n>.cfg` `[god]`, every key written by hand in `GodSlot.write()` / `read()`
  (src/game/god/god_slot.gd:332-375).
- Settings: `user://kak_settings.cfg` `[audio]`/`[view]` (src/game/settings.gd); Options rows in `OptionsPanel.ROWS`/`TOGGLES`
  (src/game/ui/options_panel.gd:11-19). The panel is full at five rows: it must grow to fit two more.
- Pause: no `get_tree().paused`. The one freeze is `Mission.set_frozen(bool)` (src/game/mission.gd:2138), used by the pause menu,
  the Mission Info panel and the legend.
- Overlay layers: HUD CanvasLayer 6, ThreatAlert 7, PauseMenu 20. Info panel and legend are Controls on the HUD layer with
  `PROCESS_MODE_ALWAYS` + `MOUSE_FILTER_STOP` and `_unhandled_input`.
- Rects already exist for nearly every target: HUD `slot_rect`, `objective_rect`, `hint_rect`, `cue_rect`, `info_button_rect`,
  `wishes_rect`, `ascend_rect`, `clock_rect`, `suspicion_plate`, `status_rect`, `events_rect`, `traits_plate_rect`; AbilityBar
  `rect`, `tile_rect`, `tab_rect`; Chamber `menu_rect(key)`, `plate_rect`, `bar_rect`, `hint_strip_rect`.
- The Warning on the Tier 1 board is `TierBook._warning` with `StarfallDirector` (three WarningDirectors at 20/40/60 s,
  NightVariety picks). The loss is `HeraldObjective` (a Herald reaches the Temple) or dawn.
- Rules: `director.holds_time()` freezes the clock, cooldowns and Might; `rules.free_play` skips the clock and `_check_end`.
- Scripted windowed runs must use `user://test_*` files (memory: windowed tests own save).

## 4. Approaches

A. **One spotlight system + a guided first night (chosen).** A data table of cards (TipBook), one overlay (TipOverlay) and one
   runner (Tips) used by every screen; the first night is a tutorial variant of The Warning whose director drives the card
   sequence and holds the danger until the player is taught. Every later feature uses the same cards, shown on first sight.
   Trade-off: the most work up front, but each new feature costs one entry.
B. **Per-screen hand-written popups.** Each screen draws its own first-time help. Fast for two screens, but twelve screens means
   twelve looks, no shared rules (one at a time, never near a loss, tips off), and nothing for the next feature.
C. **A separate tutorial level outside the game** (a sandbox lesson). Fully scripted and safe, but it teaches a level the player
   never plays again, leaves the hub, map and later firsts untaught, and duplicates the real HUD.

A was recommended and the user took the recommendation.

## 5. Design

### 5.1 Pieces

| Piece | File (proposed) | Job |
|---|---|---|
| `TipBook` | src/game/tips/tip_book.gd | The table of cards (§6): id, screen, trigger, target, title, text, kind, order. Pure data + lookups. |
| `Tips` | src/game/tips/tips.gd | The runner: which cards are seen (per god), the queue for the current screen, the "may show now" rules, tips on/off. |
| `TipOverlay` | src/game/ui/tip_overlay.gd | The drawn spotlight: dim, cut-out, pulsing gold outline, the card and its buttons; input capture. |
| `TutorialNightDirector` | src/game/mission/tutorial_night_director.gd | The guided first night: a Warning variant that drives the night's card sequence and holds its danger (§7). |
| Screen hooks | each screen | `tip_rect(target: StringName) -> Rect2` (empty Rect2 = not on screen now) and a call to `Tips.screen_ready(self, key)`. |

### 5.2 A card

`{id, screen, trigger, target, title, text, kind, order, after}`
- `screen`: `title`, `slots`, `god_select`, `chamber`, `world`, `prepare`, `mission`, `results`, `tree`, `faith`, `cube`.
- `trigger`: `enter` (the screen opens), or a named first-time event the screen or mission raises (`first_tag`, `first_why_not`,
  `first_suspicion`, `first_wish_granted`, ...). Events are raised with `Tips.event(&"name")`; raising one costs nothing when its
  card is seen or tips are off.
- `target`: the key the screen's `tip_rect()` resolves (e.g. `&"objectives"`, `&"bar"`, `&"station:tree"`). No target = a centred
  card with no cut-out.
- `title` <= 24 characters; `text` <= 120 characters and at most two lines at the card's width; verbs, keys and screen names only,
  never a power's name (a test sweeps PowerBook names, as Mission Info does).
- `kind`: `explain` (Next / Got it) or `action` (the card waits until a condition is met, then advances itself).
- `order` within its screen; `after`: an id that must be seen first (keeps a screen's cards in sequence across visits).

### 5.3 The overlay (look and input)

- CanvasLayer 15: above the HUD (6) and the loss warning (7), below the pause menu (20).
- Dim: the whole screen at about 60% black, with the target's rect (grown 4 px) left clear; the clear hole has a 2 px gold outline
  that pulses (alpha 0.55-1.0, 1.2 s period). Target rects come from the screen, in its own UI area coordinates, mapped to the
  overlay the same way the HUD's `_view()` maps them.
- Card: the UI theme's dark plate, title (22 u) over text (TEXT_S), placed beside the target on the side with room (below,
  above, right, left), never covering it; arrow notch toward the target. Buttons: Next (or Got it on the last card of a run) and
  Skip tips. Keys: Enter/Space = Next, Esc = Skip tips (asks "Turn tips off? Yes / No").
- `explain` cards capture all input. `action` cards let input reach the screen but only the target and the keys the action
  needs; other clicks are swallowed with a soft nudge on the outline.
- In a mission an `explain` card freezes the night (`Mission.set_frozen(true)`) and unfreezes on close, unless the pause menu or
  an info panel is also open (same rule as `_on_info_closed`). An `action` card leaves the night running.
- Sound: a soft UI chime on a card (UiSound, the UI bus), none on Next.

### 5.4 When a card may show

- One card at a time; a queue per screen, shown in `order`.
- Never while: the loss warning (ThreatAlert) is up, the clock is under 15 s, the pause menu / Mission Info / legend is open, a
  camera tour or the descend transition is running, or a banner of the town's bell is on screen. The card waits and shows at the
  next allowed moment; an event card whose moment has passed for more than 20 s is dropped for this visit (it shows next time).
- At most 3 event cards per mission night outside the tutorial night, at least 20 s apart.
- Tips off: nothing shows and nothing is marked seen.

### 5.5 Saved state

- Per god: `[god] tips_seen` (PackedStringArray of card ids) and `tutorial_night` (`pending` | `done` | `skipped`) in
  `GodSlot.write()`/`read()`. Old saves read as all unseen and `tutorial_night = done` (an existing god is never sent back to the
  tutorial night; its later firsts still get cards).
- Global: `[view] tips := true` in `kak_settings.cfg`, and `[tips] seen` for cards shown before any god exists (`slots_new`,
  `god_ring`, `god_type`): those show once ever, not once per god (my call, builder check Q4).
- Options gets two rows: "Tips: On/Off" (toggle) and "Show tips again" (clears the global `[tips] seen` and, when a god is open,
  that god's `tips_seen`; asks first). The panel grows to fit (PANEL height + 2 x ROW_GAP).
- Mission Info gets a small "Replay tips" line that re-queues the current screen's mission cards for this night.

## 6. The cards (first pass)

Wording below is a first draft for review, inside the limits of §5.2. `A` = action card.

**Title, save slot, god select**
| id | trigger | target | title | text |
|---|---|---|---|---|
| slots_new | enter | new slot | A god sleeps here | Pick an empty slot to wake a new god. Each slot keeps its own god and its own world. |
| god_ring | enter | the ring | Choose your god | Six gods, six ways to play. Hover one to read how it plays. |
| god_type | enter, after god_ring | the detail plate | How it plays | Each god has its own tree of powers. You can learn a neighbour's later, at a higher cost. |

**God's Chamber** (first visit; each station's card shows when that station is first useful)
| id | trigger | target | title | text |
|---|---|---|---|---|
| ch_room | enter | none | The God's Chamber | Between nights you stand here. Each object in the room does one thing. |
| ch_bar | enter | top bar | Your standing | Your level, your tier and the Lantern's notice of you. |
| ch_table | enter | station:descend | The World Table | Choose the town and the night you descend into. |
| ch_tree | first ability point | station:tree | The Ability Tree | Spend ability points here to learn powers and raise their level. |
| ch_faith | first Faith banked | station:faith | The Faith Altar | Believers give Faith. Spend it here on lasting gifts. |
| ch_door | first Awaken ready | station:awaken | The Rite Door | Your god can awaken to a higher tier. The rite is fought here. |
| ch_notice | Notice first above 50% | notice meter | The Lantern watches | Lose nights and the Lantern's notice grows. When it fills, the Lantern hunts you. |

**World map and mission cards**
| id | trigger | target | title | text |
|---|---|---|---|---|
| wm_card | enter | first card | Choose a night | Each card is a night in a town: its goal, its tier, and day or night. |
| wm_wishes | enter, after wm_card | the card's wishes | The town's wishes | Grant wishes during the night for extra believers. |
| wm_tier | first tier 2 card | the tier mark | Harder nights | A higher tier is a harder night with more to gain. |

**Prepare**
| id | trigger | target | title | text |
|---|---|---|---|---|
| pr_brief | enter | briefing | Read the night | What the town will do, and what you must stop or make happen. |
| pr_might | enter (gauge night) | Might gauge | Might | Every power costs Might. It refills over the night. |
| pr_sealed | first sealed power | the sealed tile | Sealed | The Lantern has sealed one of your powers for this night. |
| pr_go | enter, last | MANIFEST | Descend | When you are ready, descend into the town. |

**In a mission (the guided night runs these in §7's order; on a normal night each shows on its first event)**
| id | trigger | target | title | text |
|---|---|---|---|---|
| m_goal | intro tour ends | objectives | Your goal | This is what wins the night. Read it first. |
| m_task | after m_goal | task line | Do this now | The gold line says the next thing to do. It changes as you go. |
| m_clock | after m_task | clock | Dawn | The night ends at dawn. Win before the clock runs out. |
| m_tags (A) | first tag | the nearest tag | Marked people | Gold marks show who matters. Move the camera to find them: drag or use the edges. |
| m_camera (A) | after m_tags | none | Look around | Zoom with the wheel. Pan until the marked one is on screen. |
| m_bar (A) | after m_camera | bar | Your powers | Press Ctrl to open your powers. Z and X turn the page. |
| m_arm (A) | after m_bar | first tile | Ready a power | Press its number, or click it. Your aim follows the mouse. |
| m_cast (A) | after m_arm | per god type (§7) | Act | Per god type (§7), e.g. "Kill him where no one sees. A seen death passes the warning on." |
| m_cooldown | first cast | the cast tile | Waiting | A used power must rest before it can be used again, and costs Might. |
| m_why_not | first why-not banner | the banner | Why it did not count | When a power lands but does not count, this line says why. |
| m_gaze | first Gaze rise | Gaze bar | Halcyon's Gaze | Deaths seen by the town draw the Lantern's eye. Act unseen where you can. |
| m_bell | first bell keeper sent | the keeper's tag | The bell | A frightened town rings the bell for help. Stop the keeper or the warning spreads. |
| m_suspicion | first suspicion rise | suspicion gauge | They begin to wonder | Strange events make the town uneasy. If it fills, they know a god is here. |
| m_wishes | first wish heard | wishes | The town prays | These are prayers. Grant them for more believers. |
| m_traits | first night with traits | traits plate | This town | Every town has its own ways. TAB shows them all night. |
| m_keys | after first cast | none | Help is near | H shows every mark. I explains this night with pictures. B shows your believers. |
| m_threat | after first loss warning clears | none | That was close | Red means you are about to lose. The card says what to stop and how long you have. |
| m_ascend | ascend plate first shown | ascend plate | Ascend | The night is won. Ascend now, or stay to grant more wishes. |

**Results, Ability Tree, Faith Altar, Awaken**
| id | trigger | target | title | text |
|---|---|---|---|---|
| rs_gain | enter | Divine Power line | What you gained | Divine Power raises your level. Believers stay yours. |
| rs_wishes | enter, after rs_gain | wishes list | Wishes | Granted wishes are counted here. |
| tr_points | enter | points | Ability points | Each level gives a point. Spend it to learn a power or raise one. |
| tr_level | enter, after tr_points | a learned power | Levels | A power has five levels. Level five changes how it works. |
| fa_buy | enter | the first row | Spend Faith | Each gift lasts for every night after. |
| cu_plan | enter (Cube) | the maze | The rite | Shape the maze before the rite begins. |
| cu_gate (A) | after cu_plan | a gate spot | Gates | Place a gate to turn the enemy's path. |
| cu_tree | after cu_gate | the tree | The sacred tree | Your believers chant and the tree grows. Hold until dawn. |

**Later firsts (cards on first event, any night)**
| id | trigger | target | title | text |
|---|---|---|---|---|
| lf_day | first day night | the sky / clock | Day | By day the town sees more and further. |
| lf_tier2 | first tier 2 night | the night's own rule plate | A new rule | Harder nights add a rule of their own. I explains it. |
| lf_hunt | first Lantern Hunt night | objectives | The Lantern hunts | Tonight the Lantern comes for your believers. |
| lf_wish_fail | first failed wish | the struck wish | A broken prayer | Some prayers can be lost. A lost wish costs nothing more, but its believers are gone. |

## 7. The guided first night

- **When:** a new god whose `tutorial_night == pending` (set on `god:chosen`). Before the World Table opens, the Chamber asks once:
  "A guided first night? Yes / Skip". Skip sets `skipped` and the normal draw runs. Yes sets the next card to the tutorial night.
- **What it is:** a Tier 1 def `tutorial_warning`, built from The Warning in the starting town (Aldermere), with a
  `TutorialNightDirector` that runs **one** warning (one WarningDirector: one watchman who saw the star, not the three-star
  schedule), a fixed NightVariety pick and a fixed seed, so the night is the same for every player.
- **What the player stops (builder check Q1):** the watchman who saw the star, before his warning reaches the bellkeeper, exactly
  as The Warning counts a stop. The stopping cast **is** the win: with one warning, a stop completes the objective and the ascend
  plate appears. So every explain card comes **before** the stop.
- **Danger held:** until `m_cast`, `holds_time()` is true (clock, cooldowns and Might frozen) and the watchman stands at his
  post (his warning does not set off). From `m_cast` on he sets off; the clock runs at the director's slower pace (~1.5x the
  normal time). Nothing can lose the night before `m_cast` is shown.
- **Sequence (my call, after Q1):** intro tour -> m_goal -> m_task -> m_clock -> m_gaze (explain: the bar is on screen) ->
  m_wishes (explain: the wishes plate is on screen) -> m_keys -> m_tags (A) -> m_camera (A) -> m_bar (A) -> m_arm (A) ->
  m_cast (A: stop the watchman) -> m_ascend -> results (rs_gain, rs_wishes).
- **Real rules, per-god wording (the user, 2026-12-23: option A).** The guided night keeps The Warning's own stop rules (an
  unseen kill, outside the walls, the lie, the dreamt star; a seen kill passes the warning on). m_arm, m_cast and their target
  differ by god type: each type is taught the route its Tier 1 starters really win The Warning by (the proven own-starters
  routes of the Warning rework's gate), in verbs only, e.g. "Kill him where no one sees" or "Send him outside the walls". The
  target is whatever that route acts on (the watchman, a spot by his gate, the bell). If a type has more than one route, the
  card names the simplest. TipBook holds the per-type variants as `{type: {target, text}}` on those cards.
- **Event cards are not forced (my call, Q3):** m_cooldown, m_why_not, m_suspicion, m_bell and m_threat show on the guided night
  only if their event happens there (a refused or not-counting cast, a weather-like power, the keeper sent); otherwise they show
  on the first later night where it happens. The director stages no extra event, so no extra beat or reference effect.
- **Win/lose:** stopping the watchman wins as in The Warning. If his warning reaches the bellkeeper and the night is lost, it is
  a normal loss.
- **What the night counts as (my call, Q5):** a normal Tier 1 night for Divine Power, believers, the results screen and the
  `night` counter. It does **not** use up The Warning in the Tier 1 shuffle bag, set `last_mission`, or record `bests`.
  `tutorial_night` becomes `done` when the night is resolved by a win or a loss; a quit mid-night follows the existing
  `in_night` rule on reopening and also sets `done`.

## 8. Content rules

- Verbs, keys and screen names only; no power names (test sweep).
- One idea per card; <= 24-char title, <= 120-char text, <= 2 lines.
- Second person, present tense, no exclamation marks.
- Keys are written as they appear on the HUD (Ctrl, Z, X, TAB, H, I, B, 1-0).

## 9. Testing and safety

- Tips are **off** in every scripted run: tests, `--flow-test` (except its own tutorial path), `--play`, `--capture`, refs,
  gates and benches. Scripted runs that turn tips on write only `user://test_*` files.
- New suites: `test_tip_book` (limits, ids unique, every `after` exists, verbs-only sweep), `test_tips` (seen/queue/one-at-a-time,
  blocked-moment rules, tips off, old-save defaults), `test_tip_overlay` (cut-out matches the target rect, card never covers it,
  input capture per kind), `test_tutorial_night` (card order, action cards wait, danger held until m_cast, each god type's
  m_cast route wins with only its Tier 1 starters, a seen kill still passes the warning on, a reached bellkeeper = loss), and a rect test per screen (`tip_rect()` of every target in TipBook is
  non-empty when its trigger fires).
- FLOW: one new path, new god -> Yes to the guided night -> every card -> win -> results -> Chamber, on `user://test_flow*`.
- References: one new reference row for the tutorial night; no existing row moves.
- Landing per the heavy-run lock and staging rules.

## 10. Left to the builder

- Exact pixel layout of the card (within §5.3), the dim value and outline pulse.
- How each screen maps its targets to rects (existing rect functions first).
- How `action` card conditions are expressed (callables or named predicates).
- Final wording of each card inside §8.
- Splitting the work into tasks and the order screens get their hooks.

## 11. Follow-ups (not this round)

- A Tips page in the Chamber that gathers every card seen.
- Tips for Crusade War and the Cube rite above Tier 1.
- Per-type hints on the guided night beyond the gate requirement.
