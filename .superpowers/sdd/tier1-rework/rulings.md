# Tier 1 rework rulings (user, 2026-11-28)

Binding for the groundwork and the four mission sessions.

- T1-R1: The designs in kings-tribute.md, broken-harvest.md, lost-lamb.md, first-prayers.md (Revision 1) are approved, together with the 8 changes A-H and the Warning items in groundwork.md.
- T1-R2 (Q1): A watcher confused at his post forgets his task for the night (as the Warning).
- T1-R3 (Q2): Tribute quota 50/100 with the hand-over (a killed collector's houses pass to the next one).
- T1-R4 (Q3): Rename the tag "TAX COLLECTOR" to "COLLECTOR".
- T1-R5 (Q4): No Harvest mill at Tier 1.
- T1-R6 (Q5): A dropped load spoils the whole granary (the user's earlier ruling stays).
- T1-R7 (Q6): Blight rots a granary even while it is guarded.
- T1-R8 (Q7): No barred postern for the Lamb at Tier 1.
- T1-R9 (Q8): The investigator walks faster than the acolyte.
- T1-R10 (Q9): The brothers' shepherding (1:00 and 1:30) is First Prayers' pressure.
- T1-R11 (Q10): Decree gets no kill-free route in First Prayers.
- T1-R12 (Q11): Board-only Warning hint lines with verbs from three playstyles (text only; no state change).
- Standing: verbs only; the god's own two starters; act from 0:00; at least 3 routes; each god one proven route (see the memory kak-mission-playstyle-intent). Hard but fitting powers are fine (Warning play test).
- Machine: every heavy run goes through /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh; land only from the top of kak-tools/LANDING_QUEUE.md.
- T1-R13 (user, 2026-11-28): Death Mark is being changed on branch god/deathmark-adjust (d322d1e2, spec docs/superpowers/specs/2026-11-28-kak-death-mark-adjust-design.md; not yet in Develop-Main). New numbers at every level: cooldown 2.0 s (was 20), MARK_TIME 4.5 s (was 10); the marked one grows frail and slow and dies where he stands, an ordinary death (it counts, the alarm hears it, soldiers come to look). Levels 2-4 leap the mark to a gawker at the body (1-3 leaps); Tier 1 starters are level 1, so NO leap on the board. Design every Death route for the new numbers; the 10 s / 20 s timings in the drafts are stale. Death's routes get wider margins (two marks 2 s apart, each dead 4.5 s later). Mission branches take Death Mark from Develop-Main once it lands (or merge god/deathmark-adjust); never re-implement it. The groundwork's Warning byte-identical guard is against Develop-Main as it is when the groundwork merges: if Death Mark lands first, its re-recorded god_death_warning_* rows are the baseline.
