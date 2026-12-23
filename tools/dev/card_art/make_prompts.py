"""Writes prompts/<name>.txt for every card-art image. Re-run after editing the briefs below."""
from pathlib import Path

HEAD = ("Use the $imagegen skill to generate ONE image and save it in the current directory as {name}.png ({shape}). "
        "Do not write code, do not edit any other file.\n\n")
STYLE = ("Highly detailed pixel-art painting in exactly the style of the attached references (the first two are finished "
         "cards, shown only for their painting style; the third is a map painting in the same world); dark-fantasy "
         "medieval kingdom; light from the upper left. ")
LOOK = {
    "night": "Look: night, deep blue sky, warm lantern and window light, moonlight.",
    "day": "Look: bright morning daylight, long soft shadows, warm sun from the upper left.",
    "dusk": "Look: dusk, a last orange glow in the sky mixing with warm lantern light.",
}
SCENES = [
    ("warning", "night", "INSIDE a dark stone belfry, close up: ONE enormous old bronze bell hangs in the upper middle and fills most of the picture, seen from slightly below; from the lower right a watchman's arm in a blue sleeve and leather glove reaches up for the hanging bell rope, fingers a hand's breadth short of it; behind, through one tall open arch, one bright falling star with a long tail burns down over the small sleeping town. The watchman's face is not shown. One bell, one hand, one star: a simple bold silhouette"),
    ("tax_collector", "night", "A tax collector in a fine coat and two deputies at a poor debtor's door; a strongbox of coins on a cart; the Citadel above, its treasury window lit"),
    ("spoiled_harvest", "night", "Three granaries by a road under a harvest moon; crows and a sickly green mist over the grain sacks; carts hauling grain uphill to the Citadel"),
    ("lost_lamb", "night", "A young acolyte in a pale robe hiding in an alley; Temple men with torches searching; the open west gate far off under the moon"),
    ("first_prayers", "night", "Three poor figures kneeling at an old stone well shrine by one candle in a backstreet; a Temple patrol lantern passing at the far end"),
    ("three_omens", "day", "A square in the morning; three separate crowds, each round a robed priest with a sun emblem; strange signs in the sky (birds wheeling in a ring, a halo round the sun)"),
    ("feud", "day", "A narrow street where a Town Watch patrol (blue) and Temple wardens (white and gold) square up, a fist raised; behind, two captains at a table with an unsigned parchment"),
    ("mask", "day", "A crowd of twelve townsfolk walking toward the Temple; two of them hooded, eyes glinting; a pale mask lying on the cobbles"),
    ("usurper", "day", "The town hall steps; a captain's empty chair and a fallen helmet; a lieutenant kneeling in prayer; a rival sergeant's long shadow; council banners"),
    ("trial", "day", "Sunlit square; a robed judge raising golden scales; a bound prisoner kneeling between guards; the gallows behind; a crowd (repaint of the approved concept, art only)"),
    ("hide_faithful", "night", "Inquisitors with red lanterns going house to house; believers slipping out of a small door in the town wall"),
    ("silence_witness", "night", "CLOSE UP: four frightened townsfolk huddled together in a dark alley, their four large faces filling the picture (an old man, a young woman, a baker, a boy), wide eyes looking out at us, lit from below by ONE small lantern the woman holds in the middle; the woman presses one finger to her own lips; behind them a huge dark shadow of a reaching hand falls on the wall. Faces large and clearly readable, no crowd, no wide view of a town"),
    ("crusade", "night", "A crusader host with sun banners and a battering ram before the town gate; torches, ladders, defenders on the walls"),
    ("miras_house", "night", "A small candlelit house; a woman's journal open on a table by the window; grieving figures in black coming down the lane"),
    ("broken_lanterns", "night", "Six shrine lanterns with holy flames across the rooftops, one shattered and dark; Vigil keepers with tapers"),
    ("bell_ringers", "night", "Three watch posts, each with a bell; ringers climbing ladders to ring them; the town asleep below"),
    ("market_panic", "dusk", "A crowded fair with lantern-lit stalls; people scattering in panic, a stall overturned; guards closing the market gate"),
    ("informer", "night", "A hooded informer in a tavern corner passing a list of names; four contacts in the shadows; the Temple seen through the window"),
    ("unknown", "night", "A town hidden under thick cloud, one unknown light glowing through; a mysterious unopened night"),
]
# The same scene by the other light: <id>_day / <id>_night are painted over the finished <id> (paint.sh hands it over as ref_scene.png). The
# missions that always play by day (MissionBook.day_only) have no twin.
RELIGHT = {
    "day": ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "hide_faithful", "silence_witness", "crusade",
            "miras_house", "broken_lanterns", "bell_ringers", "market_panic", "informer"],
    "night": ["usurper", "trial", "market_panic"],  # market_panic was painted at dusk: its night relight became <raw>/market_panic/market_panic.png
}
RELIGHT_LOOK = {
    "day": "BRIGHT DAY: a clear morning, pale blue sky with soft white clouds wherever sky is seen, warm sunlight from the upper left, long soft "
           "shadows, natural daylight colours, sunlit stone and roofs. NO moon, NO stars, no dark night sky. Windows are not lit; lanterns, candles and torches "
           "are still there but unlit or barely visible in the sun",
    "night": "DEEP NIGHT: a dark blue sky with a pale moon wherever sky is seen, cool moonlight from the upper left, warm pools of lantern, torch and window "
             "light. NO sun, no daylight, no orange evening sky",
}
KEEP = {
    "warning": " The falling star stays, in the same place, still bright and clear against the day sky.",
    "broken_lanterns": " EXCEPTION: the holy flames in the whole shrine lanterns still BURN, bright gold and clearly visible by day; the broken lantern stays dark.",
    "first_prayers": " EXCEPTION: the one candle on the well still burns, its small flame clearly visible.",
    "crusade": " EXCEPTION: the wall torches and the burning arrows still burn, clearly visible.",
}
KEY = "on a flat pure #FF00FF background, nothing else on it; polished engraved SILVER; no text, no letters, no numerals, no gem. "
SYMBOLS = ["intercept: a hand stopping an arrow", "kill: a dagger", "destroy: a torch over a broken sheaf", "protect: a shield",
           "cult: a candle", "omens: an eye in a sun", "feud: two crossed fists", "mask: a mask", "usurper: a cracked crown",
           "trial: scales", "anchors: a shrine lantern", "break: a broken chain", "three_acts: three moons",
           "hunt: a lantern with an eye", "crusade: a sword over a sun cross"]
PORTRAIT = "portrait, 1024x1536"
SQUARE = "square, 1024x1024"

out = {}
for name, look, subj in SCENES:
    out[name] = (PORTRAIT, "A Tarot card's painted scene ONLY: no frame, no border, no text, no letters, no banner; the painting fills the image edge to edge. "
                 + STYLE + LOOK[look] + " Subject: " + subj + ". Keep the main symbols large, readable at small size, and inside the middle 80 % of the height." + ("" if name == "warning" else " No comet, no shooting star, no falling star anywhere in the sky (that sign belongs to another card)."))
for look, names in RELIGHT.items():
    for name in names:
        out[f"{name}_{look}"] = (PORTRAIT, "Edit the attached painting (ref_scene.png): repaint the SAME picture by another light. Keep the composition, the camera, "
                                 "every figure, pose, costume, building and object in exactly the same place and at the same size, and keep the same highly detailed pixel-art "
                                 "painting style. Change ONLY the time of day and the light. The new light: " + RELIGHT_LOOK[look] + "." + KEEP.get(name, "")
                                 + " No frame, no border, no text, no letters; the painting fills the image edge to edge.")
out["frame"] = (PORTRAIT, "One Tarot card frame piece " + KEY + "An ornate Tarot card frame border only; the whole inside of the frame is flat #FF00FF; "
                "ornate corners; between the corners the four edges are plain straight engraved bands that repeat, so the frame can be stretched. "
                "Frame fills the image nearly edge to edge. " + STYLE)
out["banner"] = (PORTRAIT, "A blank horizontal ornate name banner (a plaque with scrolled ends, empty in the middle to hold game text) " + KEY + STYLE)
out["medallion"] = (PORTRAIT, "A blank round ornate medallion (empty in the middle to hold a numeral) " + KEY + STYLE)
out["plate"] = (PORTRAIT, "A blank, long, FLAT engraved metal plaque, a wide rectangle about 5.5 times wider than tall, lying horizontally in the middle of the image, with a thin engraved border along the top and bottom edges, SMALL plain end caps (each end's ornament at most 6 % of the plaque's width: a rivet or a tiny fleur only), and a flat calm empty middle to hold a line of game text; NO big scrolls, NO curls, NO ribbon ends, NO flourishes beyond the small end caps. Seen straight on, no perspective. " + KEY + STYLE)
out["seal_gem"] = (SQUARE, "Three objects side by side in one row on a flat pure #FF00FF background, nothing else on it: an unbroken round red wax seal stamped with an eight-rayed star inside a plain ring (no other emblem, no scales), "
                   "the same seal cracked across, a small clear white faceted gem. Leave clear magenta space between them. No text. " + STYLE)
out["symbols"] = (SQUARE, "A 4x4 grid of 15 small engraved silver emblems on a flat pure #FF00FF background, one per cell, row by row, "
                  "the last cell (bottom right) empty. No text, no letters, no numerals. The emblems in order: "
                  + "; ".join(f"{i + 1}. {s.split(': ')[1]}" for i, s in enumerate(SYMBOLS)) + ". " + STYLE)
out["marks"] = (SQUARE, "Three objects side by side in one row on a flat pure #FF00FF background, nothing else on it: "
                "1. a radiant gold sun disc with eight short thick rays and a plain disc; 2. a bold silver crescent moon with one small star in its curve; "
                "3. a round victory wreath of two gold laurel branches tied with a small crimson ribbon at the bottom, its centre EMPTY (flat #FF00FF inside the wreath). "
                "Bold simple shapes with a dark outline, readable at 16 pixels. Leave clear magenta space between them. No text, no letters, no numerals, no faces. " + STYLE)
out["back"] = (PORTRAIT, "The back of a Tarot card: aged parchment, plain, edge to edge, no text, no symbol, no border. " + STYLE)

d = Path(__file__).parent / "prompts"
d.mkdir(exist_ok=True)
for n, (shape, body) in out.items():
    (d / f"{n}.txt").write_text(HEAD.format(name=n, shape=shape) + body + "\n", encoding="utf-8")
print(len(out), "prompts")
