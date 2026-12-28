# Living animals and the dawn's mist

First batch of the scene work the user chose on 2026-12-29. The next ones: real streets and props in order, lived-in homes, house rows in the Capital.

## Animals that live while they rest

Before, a dog that sat down showed one still picture until it got up. Now all ten town breeds have more to do:

- **Sitting**: it looks round, scratches behind its ear (dogs) or washes itself (cats), and sits still for a second or so between.
- **Lying down**: after three seconds it curls up and sleeps. Its back rises and falls, and three small z's drift up from it. Before it gets up it
  stretches.
- **Standing**: now and then it stretches.
- A nap lasts at least nine seconds, so that a sleeper is seen asleep. At night a dog may be asleep when the town is first seen.
- An animal in a trance keeps still, as before. The hellhound, the demon and the ghost breeds are unchanged.

The clips were made with PixelLab from the breeds' own characters (21 generations, reviewed one by one) and are packed as rows 10 to 14 of each
sheet (`tools/dev/make_people_hd.py`, `make_animal_sheet.py`). A sheet without the rows still works: `Animal.STANDS_IN` names the old picture.

The living has dice of its own, so no other roll of the crowd moves.

## The dawn's thick mist

A dawn (`TownHour.DAWN`) was a look only. It now has one rule: thick mist lies on two of the town's quarters for the whole mission (`DawnMist`).

- Whoever stands in it, or looks into it, sees 40% less far. This is the night's share (`NightRules.NIGHT_SIGHT`), taken once and never twice.
- It counts for everyone: citizens, soldiers, and the guards, searchers and witnesses of the missions.
- Hearing is unchanged.
- The player still sees everybody. The mist is thin banks between the houses, each hides at most about half of what stands behind it (BANK_ALPHA 0.46), and only near the ground: a bank is 86 px tall and thins out upwards.
- The quarters are chosen by the god, its night and the mission (`GodNight.mist_seed()`), so they stay the same after a quit and a return, and no
  other roll moves. They lie at least nine ground units apart, and the mist covers the streets round them.
- It is no dark ground: the powers of the Veil do not count it (that is `Dusk`).
- A noon, an evening, a night, a crusade, the Cube and Remembrance have none. `Crowd.mist` is null there, and every sight is what it was.

How the rule is asked:

- `Crowd.sight_scale_at(viewer, seen)` for whoever already asked it (deaths, powers, burning, omens, grief).
- `Crowd.mist_share(viewer, seen)` for the reaches with no scale of their own (`MissionDirector._sees()`, the escort, the Lamb board, the ringers).

Two things keep their reach. The watchman of The Warning still notices a body at his gate, because that is the player's own trick. The leader of a
hidden family keeps his old margin when he waits for a guard to pass, so he is only more careful than he needs to be.

The player is told by a tip card on the first dawn and by the last card of the Mission Info Panel.
