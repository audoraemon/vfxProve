"""The headgear, drawn by hand on the soldiers' own pixels: rows of letters, laid from (dx, dy) of the corner of the head's box (figure.HEADS). '.' leaves what is there."""
PAL = {
    "#": "000000",
    # Halcyon's steel (as pale as the maker paints it), gold, white
    "W": "f3f5f5", "L": "e8e3d9", "M": "d1cdc3", "N": "b6b2a9", "D": "a4a099", "S": "7c7a74", "G": "f2b33c", "g": "c47d22",
    # skin, hair, leather, felt, straw
    "F": "fac098", "f": "e09a72", "B": "391e14", "b": "5a3420", "c": "7d4a2a", "o": "a06a3a", "t": "c4a063", "T": "dcc088", "m": "7a5c34",
    # our darker iron, and the god's colour (the key)
    "P": "a9b6c6", "p": "7f8da2", "q": "566279", "x": "343c4e", "K": "3cff3c", "h": "28c828", "j": "198c19",
}
# kind -> name -> view -> (dx, dy, rows)
SE, NE = "south-east", "north-east"
GEAR = {
    "crusader_footman": {
        "kettle": {
            SE: (-2, -1, [".....#####...", "....#WLMN#...", "...#WLLMND#..", "...#LLMMND#..", "..#########..", "##WLLLMMMND##", "#MNNNDDDDSSS#", ".###########."]),
            NE: (-2, 0, ["....######....", "...#MMLLMN#...", "..#MMLLLMND#..", "..#NMMMMNND#..", ".############.", "#MMLLLLLMMNND#", "#NNNDDDDDDSSS#", ".############."])},
        "nasal": {
            SE: (-2, -1, [".....##......", "....#WM#.....", "...#WLMN#....", "..#WLLMND#...", "..#WLMMNND#..", "..#gGGGGGg#..", "..#LMMN#ND#.."]),
            NE: (-2, -1, [".....###......", "....#LMN#.....", "...#LLMMN#....", "..#LLMMMND#...", "..#LMMMNND#...", "..#gGGGGGGg#..", "..#MMNMNMND#.."])},
        "great": {
            SE: (-2, -1, ["...#######...", "..#WWLLMMN#..", "..#WLLLMMN#..", "..#WLLLGMN#..", "..#WLLGGGN#..", "..#LL###G##..", "..#LLLLGMN#..", "..#LM#M#GN#..", "..#NMLMGMN#..", "...#NNMGND#.."]),
            NE: (-1, -1, ["...#######...", "..#LLLMMMN#..", "..#LLMMMMND#.", "..#LLMMMMND#.", "..#LMMMMNND#.", "..#gGGGGGGg#.", "..#LMMMMNND#.", "..#LMMMNNND#.", "..#MMMNNNDD#.", "...#NNNDDD#.."])},
        "coif": {
            SE: (-2, 0, ["....#####....", "...#DNDND#...", "..#NDNDNDS#..", "..#DNDNDND#..", "..#NDNDNDS#..", "..#DNDN####..", "..#ND#......."]),
            NE: (-2, 0, ["....######....", "...#NDNDND#...", "..#NDNDNDND#..", "..#DNDNDNDS#..", "..#NDNDNDND#..", "..#DNDNDNDS#..", "..#NDNDNDSD#..", "..#DNDNDSDS#..", "..#NDNDSDSD#..", "..#DNDSDSDS#.."])},
    },
    "crossbowman": {
        "kettle": {
            SE: (-2, -1, ["....######....", "...#WLLMMN#...", "...#LLMMND#...", ".############.", "#WLLLLMMMMNND#", ".############."]),
            NE: (-2, -1, ["....#####.....", "...#MLLMN#....", "..#MLLMMND#...", "############..", "#MLLLLMMMND#..", "############.."])},
        "leather": {
            SE: (-1, -1, ["...#####.....", "..#oocccb#...", ".#ooccccbb#..", ".#occcccbb#..", ".#bbbbbbbB#.."]),
            NE: (-1, -1, ["...#####.....", "..#oocccb#...", ".#ooccccbb#..", ".#occcccbb#..", ".#bbbbbbbB#.."])},
        "round": {
            SE: (-1, -1, ["...#####.....", "..#WLLMN#....", ".#WLLMMND#...", ".#LLMMMND#...", ".#gGGGGGGg#.."]),
            NE: (-1, -1, ["...#####.....", "..#WLLMN#....", ".#WLLMMND#...", ".#LLMMMND#...", ".#gGGGGGGg#.."])},
    },
    "militia_spear": {
        "cap": {
            SE: (-3, 1, [".....####....", "...##oocc#...", "..#ooocccb#..", "..#occccbb#..", "..#cccbbbb#..", "..#########..", "..#BB##B##..."]),
            NE: (-1, 1, ["....####....", "...#ooocc#..", "..#ooocccb#.", "..#occccbb#.", "..#cccbbbb#.", "..#########."])},
        "hood": {
            SE: (-3, 0, [".....###.....", "....#tto#....", "...#tttoo#...", "..#ttttoob#..", "..#ttttcob#..", "..#ttt####b#.", "..#tt#BB#b#..", "..#tc#......."]),
            NE: (-1, 0, [".....###....", "....#tto#...", "...#tttoo#..", "..#ttttoo#..", "..#tttcoo#..", "..#tcccob#..", "..#tccoob#..", "..#tccoob#..", "..#ccoobb#..", ".#tccoobbb#."])},
        "iron": {
            SE: (-3, 1, ["....#####....", "...#PPppq#...", "..#PPpppqq#..", "..#Pppqqqx#..", ".###########.", ".#PPppqqqqx#.", "..##########."]),
            NE: (-1, 1, ["....#####...", "...#PPppq#..", "..#PPpppqq#.", "..#Pppqqqx#.", ".###########", ".#PPpppqqqx#", "..##########"])},
        "bare": {
            SE: (-3, 1, ["....#####....", "...#coccb#...", "..#cooccbb#..", "..#occcbbb#..", "..#KhhKhhj#..", "..#bf#FF#b#..", "..#b#####...."]),
            NE: (-1, 1, ["....#####...", "...#occcb#..", "..#occccbb#.", "..#KKhhhjj#.", "..#ccccbKb#.", "..#cccbbjb#.", "..#ccbbbbb#."])},
    },
    "militia_archer": {
        "iron": {
            SE: (-2, -1, ["....#####....", "...#PPppq#...", "..#PPpppqq#..", "..#Pppqqqx#..", ".###########.", ".#PPppqqqqx#.", ".###########."]),
            NE: (-2, -1, ["....#####....", "...#PPppq#...", "..#PPpppqq#..", "..#Pppqqqx#..", ".###########.", ".#PPppqqqqx#.", ".###########."])},
        "straw": {
            SE: (-2, -1, [".....####....", "....#TTtm#...", "...#TTttmm#..", "..##########.", ".#TTTttttmmm#", "..##########."]),
            NE: (-2, -1, [".....####....", "....#TTtm#...", "...#TTttmm#..", "..##########.", ".#TTTttttmmm#", "..##########."])},
    },
    "zealot_brawler": {
        "band": {
            SE: (1, 4, ["#KhhKhhhj#"]),
            NE: (0, 4, ["#KKhhKhhj#", "..#.....#j"])},
        "cap": {
            SE: (0, -1, ["....#####....", "...#oocccb#..", "..#oocccbb#..", ".#ooccccbbb#.", ".#bbbbbbbBB#."]),
            NE: (-1, -1, ["...######....", "..#ooocccb#..", ".#oooccccbb#.", ".#oocccccbb#.", ".#bbbbbbbBB#."])},
    },
    "shield_veteran": {
        "iron": {
            SE: (-1, -1, ["....#####...", "...#PPppq#..", "..#PPpppqq#.", ".#PPpppqqqx#", ".#xxxxxxxxx#"]),
            NE: (-1, -1, ["....#####...", "...#PPppq#..", "..#PPpppqq#.", ".#PPpppqqx#.", ".#xxxxxxxx#."])},
        "band": {
            SE: (0, 2, [".#KhhKhhj#"]),
            NE: (0, 2, ["#KKhhhhj#"])},
        "hood": {
            SE: (-1, -1, ["....#####....", "...#oocmm#...", "..#ooccmmb#..", ".#oocc####b#.", ".#oc#.....#b#"]),
            NE: (-1, -1, ["....#####....", "...#oocmm#...", "..#ooccmmb#..", "..#occmmmb#..", "..#occmmbb#..", "..#occmmbb#..", "..#ccmmbbb#..", "..#ccmmbb#..."])},
    },
}


def rgba(c):
    h = PAL[c]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# A shield held flat over the head, seen from above: its rows (1 the lit field, 2 the shaded, 3 the sign, 4 the rim), and what those are in each paint.
BOARDS = {
    "crusader_footman": {
        "rows": ["...#######...", "..#1113111#..", ".#111131112#.", ".#333333333#.", ".#111131122#.", "..#1123222#..", "...#######..."],
        "paint": {"": {"1": "W", "2": "M", "3": "g"}, "gold": {"1": "G", "2": "g", "3": "W"}, "steel": {"1": "M", "2": "D", "3": "S"}, "half": {"1": "W", "2": "g", "3": "G"},
                  "worn": {"1": "L", "2": "c", "3": "g"}}},
    "shield_veteran": {
        "rows": ["...#######...", "..#4444444#..", ".#411131124#.", ".#413333324#.", ".#411131224#.", "..#4444444#..", "...#######..."],
        "paint": {"": {"1": "o", "2": "c", "3": "o", "4": "c"}, "god": {"1": "K", "2": "h", "3": "K", "4": "o"}, "dark": {"1": "b", "2": "B", "3": "b", "4": "c"},
                  "pale": {"1": "T", "2": "t", "3": "T", "4": "m"}, "cross": {"1": "o", "2": "c", "3": "K", "4": "b"}}},
}
