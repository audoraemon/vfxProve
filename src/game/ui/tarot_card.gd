class_name TarotCard
extends RefCounted
## One mission card as a tarot card (Tarot Mission Cards): the face geometry, the front (art, then ink on top), the back (parchment with the
## text a card has always carried) and the text fitting. All static: the fan (Task 4), Prepare and the Descend vortex draw cards with it.
## `fx` (all keys optional): t seconds, lit 0..1, shine -1 or 0..1, curl 0..1, glint -1 or 0..1, no_text (the art-only face).

## The drift swings 0.8 r sideways, so its reach from its point is 1.8 r.
const DRIFT_REACH := 1.8

## Height divided by width.
const TAROT := 1.7
const FATE_LINES := 2
## The cards' own lettering, front and back (the user, 2026-12-24: the pixel font does not go with the paintings). Smooth, unlike the pages
## round them: Almendra (OFL), bold for names, numerals and phrases, regular for the back's text.
const FACE_BOLD := "res://assets/fonts/Almendra-Bold.ttf"
const FACE_TEXT := "res://assets/fonts/Almendra-Regular.ttf"
## A capital's height, as a fraction of the lettering's size.
const CAP_K := 0.66
## A fan's names are lettered at the largest size from NAME_SIZE down to NAME_SIZE_MIN at which each stands on one banner line.
const NAME_SIZE := 14
## ...and never taller than the ribbon's flat strip holds: this much of the name's room (the banner's height follows its width).
const NAME_ROOM_K := 0.15
const NAME_SIZE_MIN := 8
## The phrases likewise, all missions' alike for a card's width.
const FATE_SIZE := 13
const FATE_SIZE_MIN := 8
const NUMERAL_SIZE := 13
const TIME_SIZE := 12
## The back's text, its line step, and its mission name.
const BACK_SIZE := 13
const BACK_LINE := 13.0
const BACK_NAME_SIZE := 17
const MEDALLION_K := 0.17
const BORDER_K := 0.07
## The metal frame is drawn this much of the card's width (its corner leaves reach over the painting).
const FRAME_K := 0.09
## Clear room between a line of lettering and its piece's painted ends, each side.
const TEXT_PAD := 2.0
## The middle of the ribbon's flat strip, as a fraction of the banner's height.
const BANNER_MID := 0.43
## The full-card look (the user, 2026-12-24): the painting is the whole card. It is warmed a little, darkened toward the frame and under the
## lettering, so painting, metal and ink read as one piece; a Hunt's or a crusade's edges burn ember red.
const WARM := Color(1.0, 0.99, 0.965)
const EDGE_INK := Color(0.055, 0.035, 0.03)
const EDGE_EMBER := Color(0.11, 0.025, 0.015)
## How strongly the edges darken: the oil paintings are dark and quiet there already, more would only dull them.
const EDGE_SIDE := 0.34
const EDGE_BROW := 0.34
const EDGE_FOOT := 0.46
const EDGE_W := 17.0
const BACK_BORDER_K := 0.05
const BAND_H := 18.0
const PAY_H := 26.0
const BUTTON_H := 14.0
## The frame's colour per metal where the kit art is missing.
const METAL_COL := {
	"bronze": Color("a06a3a"), "silver": Color("b4bcc8"), "gold": Color("d8b23a"), "gilded": Color("e8c24a"),
	"radiant": Color("f6e08a"), "dark": Color("5a3a34"),
}
## Ink on the dark metal (Hunt, Crusade).
const INK_ON_DARK := Color(0.94, 0.886, 0.769)
const LAUREL := Color("d8b23a")
## The dark enamel under the mission symbol: silver on silver is a grey dot on a small card.
const SYMBOL_ENAMEL := Color("2a1420")
const LIT_OFF := Color(0.42, 0.33, 0.24)

static var _clipped := false
static var _layouts := {}
static var _widths := {}
static var _fates := {}
static var _inks := {}
static var _soft: GradientTexture2D
static var _faces := {}
static var _fate_sizes := {}


## What a card face needs: the card's ids and metal, its symbol and fate line, the god, and the card text (`tx` is WorldMap.card_text()).
static func face(card: MissionCard, name: String, tx: Dictionary, god_type: String, unplayed: bool, cracked: bool) -> Dictionary:
	var dark := card.hunt or card.crusade
	return {
		"id": card.id, "name": name, "tier": card.tier, "own_tier": card.own_tier, "dark": dark,
		"metal": MissionCardArt.metal(card.tier, dark), "symbol": MissionCardArt.symbol_slug(String(tx.get("type", ""))),
		"fate": CardLore.fate(card.id), "god": god_type, "unplayed": unplayed, "cracked": cracked, "tx": tx,
		"look": "", "cleared": false, "best": "",
	}


## What a face adds for this god: tonight's sky over the mission ("day" / "night", the night's own roll: it picks the painting) and its record there (conquered,
## and the fastest clear as text). `town` is the town the card is dealt in: a crusade's sky is rolled for it.
static func marks(slot: GodSlot, id: String, town: String) -> Dictionary:
	var look := WarField.look_roll(slot.seed, slot.night, town) if CrusadeBook.is_crusade(id) else GodNight.look_for(slot, id)
	var best: Dictionary = slot.bests.get(id, {})
	var cleared := bool(best.get("cleared", false))
	var fastest := float(best.get("fastest", 0.0))
	return {"look": "day" if look == Town.Look.DAY else "night", "cleared": cleared,
		"best": UiTheme.clock(fastest) if cleared and fastest > 0.0 else ""}


# ---------------------------------------------------------------- lettering

## The cards' faces, set up once: smooth, evenly spaced at any window size. The page's own faces where a file is missing. The font's own
## space is narrow (two short words run together in a phrase or the back's text), so it is 1 u wider there; a name keeps it only where its line has no room for more.
static func name_face() -> Font:
	return _face(FACE_BOLD, 0)


static func bold_face() -> Font:
	return _face(FACE_BOLD, 1)


static func text_face() -> Font:
	return _face(FACE_TEXT, 1)


static func _face(path: String, space: int) -> Font:
	var key := "%s|%d" % [path, space]
	if not _faces.has(key):
		if ResourceLoader.exists(path):
			_faces[key] = UiTheme.story_face(path == FACE_BOLD, space)
		else:
			_faces[key] = WorldMap.bold() if path == FACE_BOLD else UiTheme.font_for(UiTheme.SIZE_SMALL)
	return _faces[key]


## The baseline that stands capitals of `size` with their middle at `y`.
static func _base(y: float, size: int) -> float:
	return y + CAP_K * 0.5 * float(size)


# ---------------------------------------------------------------- geometry

## The front's parts inside `r`: the painting (`art`, the whole card), and over it the medallion (top),
## the banner (1-2 name lines), the open `window` between banner and plate, the fate plate (2 lines), the symbol and the seal (or the laurel
## of a conquered mission) in the window's bottom corners, and the gem on the bottom border. `no_text` lays out the art-only face: no
## banner, no plate, the window opens into their room. `wrap_w` > 0 (the card's resting width) wraps the name as at rest while it is drawn
## larger (see _wrap_width).
static func front_layout(r: Rect2, name: String, no_text := false, size_max := NAME_SIZE, wrap_w := 0.0) -> Dictionary:
	var sz := r.size.round()  # a card mid-motion has a fractional size: the layout is measured (and cached) on whole units
	var ww := _wrap_width(sz.x, wrap_w)
	var key := "%d|%d|%s|%s|%s|%d|%d" % [int(sz.x), int(sz.y), name, no_text, MissionCardArt.kit_ready(), size_max, int(ww)]
	if not _layouts.has(key):
		if _layouts.size() > 256:
			_layouts.clear()
		var raw := _front_layout_at(Rect2(Vector2.ZERO, sz), name, no_text, size_max, ww)
		_layouts[key] = raw
	var rel: Dictionary = _layouts[key]
	var out := {"border": rel.border, "name": rel.name, "name_size": rel.name_size, "name_wide": rel.name_wide}
	for part in ["medallion", "banner", "art", "window", "plate", "symbol", "seal", "laurel", "gem"]:
		var q: Rect2 = rel[part]
		out[part] = q if q == Rect2() else Rect2(q.position + r.position, q.size)
	return out


## front_layout() measured for a card at the origin (cached by size, name and variant: the layout has no position).
static func _front_layout_at(r: Rect2, name: String, no_text: bool, size_max: int, wrap_w: float) -> Dictionary:
	var b := roundf(r.size.x * BORDER_K)
	var d := roundf(r.size.x * MEDALLION_K)
	var inner_x := r.position.x + b
	var inner_w := r.size.x - 2.0 * b
	var medallion := Rect2(roundf(r.get_center().x - d * 0.5), r.position.y + 1.0, d, d)
	var banner := Rect2()
	var plate := Rect2()
	var size := size_max
	var words := ""
	var wide := false
	var window := Rect2()
	if no_text:
		window = Rect2(inner_x, r.position.y + b, inner_w, r.size.y - 2.0 * b)
	else:
		var room := name_room(wrap_w - 2.0)  # measured at the resting width: see _wrap_width
		size = name_size(PackedStringArray([name]), room, size_max)
		words = name_cut(name, size, room)
		wide = _width(words, size, bold_face()) <= room  # room for the wider word gap at this size
		# One line, as wide as the plate, always in the art's own proportions: a taller banner stretches its scroll ends.
		var bw := r.size.x - 2.0
		banner = Rect2(r.position.x + 1.0, medallion.end.y, bw, roundf(bw / MissionCardArt.BANNER_ASPECT))
		var ph := plate_height()
		plate = Rect2(r.position.x + 1.0, r.end.y - b - 1.0 - ph, r.size.x - 2.0, ph)
		var top := banner.end.y + 1.0
		window = Rect2(inner_x, top, inner_w, plate.position.y - 1.0 - top)
	return {
		"border": b, "medallion": medallion, "banner": banner, "name": words, "name_size": size, "name_wide": wide, "plate": plate,
		"art": r.grow(-1.0), "window": window,  # the painting stops 1 u short: the dark rim shows
		"symbol": Rect2(window.position + Vector2(8.0, window.size.y - 22.0), Vector2(14.0, 14.0)),  # its roundel (grown 4) sits 4 u inside
		"seal": Rect2(window.position + Vector2(window.size.x - 22.0, window.size.y - 24.0), Vector2(20.0, 22.0)),
		"laurel": Rect2(window.position + Vector2(window.size.x - 26.0, window.size.y - 28.0), Vector2(24.0, 24.0)),
		"gem": Rect2(roundf(r.get_center().x - 5.0), r.end.y - roundf(b * 0.5) - 5.0, 10.0, 10.0),
	}


## The room a banner of width `w` gives its name: TEXT_PAD clear of the painted ends (6 u of padding when the kit is not installed).
static func name_room(w: float) -> float:
	return w * (1.0 - 2.0 * MissionCardArt.BANNER_FLAT) - 2.0 * TEXT_PAD if MissionCardArt.kit_ready() else w - 6.0


## The room a plate of width `w` gives its fate line, TEXT_PAD clear of its painted ends (which keep their proportions: see _ends_kept).
static func fate_room(w: float) -> float:
	return w - 2.0 * plate_end() - 2.0 * TEXT_PAD if MissionCardArt.kit_ready() else w - 6.0


## The plate's height (two fate lines in its flat band) and the width of each of its riveted ends at that height.
static func plate_height() -> float:
	return ceilf(UiTheme.LINE_SMALL * float(FATE_LINES) / (MissionCardArt.PLATE_BAND.y - MissionCardArt.PLATE_BAND.x)) if MissionCardArt.kit_ready() else UiTheme.LINE_SMALL * float(FATE_LINES) + 4.0


static func plate_end() -> float:
	return plate_height() * MissionCardArt.PLATE_ASPECT * MissionCardArt.PLATE_FLAT


## The dark ribbon that carries a conquered mission's fastest clear `best`, its right end behind the laurel (`L` is front_layout()'s).
static func best_rect(L: Dictionary, best: String) -> Rect2:
	var wreath: Rect2 = L.laurel
	var w := ceilf(_cwidth(best, TIME_SIZE, bold_face())) + 6.0
	return Rect2(wreath.position.x - w + 2.0, wreath.get_center().y - 6.0, w, 13.0)


## The largest lettering, `size_max` down to NAME_SIZE_MIN, at which every one of `names` stands on one banner line of `room`. A fan passes
## all its names, so its cards are lettered alike.
static func name_size(names: PackedStringArray, room: float, size_max := NAME_SIZE) -> int:
	return _largest(names, room, clampi(int(room * NAME_ROOM_K), NAME_SIZE_MIN, size_max), NAME_SIZE_MIN, name_face())


## The phrases' lettering on a plate with `room` for a line: the largest at which no mission's phrase needs a third line.
static func fate_size(room: float) -> int:
	if not _fate_sizes.has(room):
		var beats := PackedStringArray()
		for phrase: String in CardLore.FATE.values():
			beats.append_array(phrase.split("\n", false))
		_fate_sizes[room] = _largest(beats, room, FATE_SIZE, FATE_SIZE_MIN, bold_face())
	return _fate_sizes[room]


## The largest size of `face`, `from` down to `to`, at which each of `lines` fits `room` (`to` when none does).
static func _largest(lines: PackedStringArray, room: float, from: int, to: int, face: Font) -> int:
	var size := from
	for s in lines:
		while size > to and _width(s, size, face) > room:
			size -= 1
	return size


## `name` on one line of `room`: cut with ".." when even its size does not fit it.
static func name_cut(name: String, size: int, room: float) -> String:
	return _cut(name, size, name_face(), room)


## `s` on one line of `room`, ".." where it was cut.
static func _cut(s: String, size: int, face: Font, room: float) -> String:
	if _width(s, size, face) <= room:
		return s
	var last := s
	while last.length() > 3 and _width(last + "..", size, face) > room:
		last = last.substr(0, last.length() - 1)
	return last.strip_edges() + ".."


## The back's parts inside `r`: the text room, the trait band (the same height on every card), the pay lines and the DESCEND button.
static func back_layout(r: Rect2) -> Dictionary:
	var b := roundf(r.size.x * BACK_BORDER_K)
	var x := r.position.x + b + 2.0
	var w := r.size.x - 2.0 * (b + 2.0)
	var descend := Rect2(x, r.end.y - b - 4.0 - BUTTON_H, w, BUTTON_H)
	var pay := Rect2(x, descend.position.y - 3.0 - PAY_H, w, PAY_H)
	var band := Rect2(x, pay.position.y - 1.0 - BAND_H, w, BAND_H)
	var top := r.position.y + b + 2.0
	return {"text": Rect2(x, top, w, band.position.y - 2.0 - top), "band": band, "pay": pay, "descend": descend}


# ---------------------------------------------------------------- front

static func draw_front_art(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void:
	var no_text: bool = fx.get("no_text", false)
	var t: float = fx.get("t", 0.0)
	var L := front_layout(r, String(f.name), no_text, int(f.get("name_size", NAME_SIZE)), float(f.get("wrap_w", 0.0)))
	var metal: String = f.metal
	var mid: Color = METAL_COL.get(metal, METAL_COL["bronze"])
	var dark: bool = f.dark
	var ground := WorldMap.HUNT_GROUND if dark else WorldMap.CARD
	var art: Rect2 = L.art
	var window: Rect2 = L.window
	on.draw_rect(r, EDGE_INK)
	var tonight := String(f.get("look", ""))
	_cover(on, MissionCardArt.texture(String(f.id), tonight), art, WARM)
	_living(on, art, String(f.id), t, tonight)
	_edges(on, art, L, EDGE_EMBER if dark else EDGE_INK, no_text)
	var shine: float = fx.get("shine", -1.0)
	if shine >= 0.0:
		_shine(on, art, shine)
	var glint: float = fx.get("glint", -1.0)
	if glint >= 0.0:
		_star(on, window.position + Vector2(window.size.x * glint, window.size.y * 0.3), 7.0, 0.9 * sin(glint * PI))
	_frame(on, r, roundf(r.size.x * FRAME_K), metal, mid)
	if not no_text:
		var btex := MissionCardArt.piece("banner_%s" % metal)
		if btex != null:
			on.draw_texture_rect(btex, L.banner, false)
		else:
			_plate_fallback(on, L.banner, ground, mid)
		var ptex := MissionCardArt.piece("plate_%s" % metal)
		if ptex != null:
			_ends_kept(on, ptex, L.plate, MissionCardArt.PLATE_FLAT)
		else:
			_plate_fallback(on, L.plate, ground, mid)
	var med: Rect2 = L.medallion
	var mtex := MissionCardArt.piece("medallion_%s" % metal)
	if mtex != null:
		on.draw_texture_rect(mtex, med, false)
	else:
		on.draw_circle(med.get_center(), med.size.x * 0.5, mid)
		on.draw_circle(med.get_center(), med.size.x * 0.5 - 2.0, ground)
	var gcol: Color = WorldMap.GOD_COL.get(String(f.god), UiTheme.COL_GOLD)
	var gem: Rect2 = L.gem
	var gtex := MissionCardArt.piece("gem")
	if gtex != null:
		on.draw_texture_rect(gtex, gem, false, gcol)
	else:
		on.draw_circle(gem.get_center(), gem.size.x * 0.5, gcol)
	_roundel(on, L.symbol, 4.0, mtex, MissionCardArt.piece("symbol_%s" % f.symbol), mid, SYMBOL_ENAMEL)  # a disc under the symbol, so it reads on a busy painting
	if f.unplayed:
		var seal: Rect2 = L.seal
		var stex := MissionCardArt.piece("seal_cracked" if f.cracked else "seal")
		if stex != null:
			on.draw_texture_rect(stex, seal, false)
		else:
			on.draw_circle(seal.get_center(), 10.0, WorldMap.WAX)
			if f.cracked:
				on.draw_line(seal.get_center() + Vector2(-3.0, -8.0), seal.get_center() + Vector2(2.0, 8.0), Color(0.12, 0.03, 0.02), 1.5)
	elif f.get("cleared", false):
		if String(f.best) != "":
			var ribbon := best_rect(L, String(f.best))
			on.draw_rect(ribbon, Color(0.07, 0.045, 0.035, 0.86))
			for y: float in [ribbon.position.y, ribbon.end.y - 1.0]:
				on.draw_rect(Rect2(ribbon.position.x, y, ribbon.size.x, 1.0), LAUREL)
		var wreath: Rect2 = L.laurel
		var wtex := MissionCardArt.piece("laurel")
		if wtex != null:
			on.draw_texture_rect(wtex, wreath, false)
		else:
			on.draw_arc(wreath.get_center(), 9.0, -PI * 0.35, PI * 1.35, 20, LAUREL, 3.0)
	if metal == "gilded":
		for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			on.draw_circle(c, 3.0, mid.lightened(0.3))
	elif metal == "radiant":
		var pulse := 0.5 + 0.5 * sin(t * 2.4)
		for k in 3:
			on.draw_rect(r.grow(float(k) + 1.0), Color(mid.r, mid.g, mid.b, (0.22 - 0.06 * float(k)) * (0.5 + pulse)), false, 1.0)
	var curl: float = fx.get("curl", 0.0)
	if curl > 0.0:
		var s := 6.0 + 18.0 * curl
		var corner := r.end
		on.draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(-s, 0.0), corner + Vector2(0.0, -s)]), Color(0.0, 0.0, 0.0, 0.35))
		on.draw_colored_polygon(PackedVector2Array([corner + Vector2(-s, 0.0), corner + Vector2(-s, -s), corner + Vector2(0.0, -s)]), ground.lightened(0.25))


static func draw_front_ink(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void:
	var no_text: bool = fx.get("no_text", false)
	var L := front_layout(r, String(f.name), no_text, int(f.get("name_size", NAME_SIZE)), float(f.get("wrap_w", 0.0)))
	var pair := _ink_pair("medallion_%s" % f.metal, String(f.metal))
	var ink: Color = pair[0]
	var shade: Color = pair[1]
	var med: Rect2 = L.medallion
	var numeral := WorldMap._roman(int(f.tier))
	_ink(on, Vector2(med.get_center().x - _cwidth(numeral, NUMERAL_SIZE, bold_face()) * 0.5, _base(med.get_center().y, NUMERAL_SIZE)), numeral, NUMERAL_SIZE, ink, bold_face(), shade)
	if not no_text:
		var banner: Rect2 = L.banner
		var bpair := _ink_pair("banner_%s" % f.metal, String(f.metal))
		var nface := bold_face() if L.name_wide else name_face()
		_ink(on, Vector2(banner.get_center().x - _cwidth(L.name, L.name_size, nface) * 0.5, _base(banner.position.y + banner.size.y * BANNER_MID, L.name_size)), L.name, L.name_size, bpair[0], nface, bpair[1])
		var plate: Rect2 = L.plate
		var ppair := _ink_pair("plate_%s" % f.metal, String(f.metal))
		var band_mid := plate.position.y + plate.size.y * ((MissionCardArt.PLATE_BAND.x + MissionCardArt.PLATE_BAND.y) * 0.5 if MissionCardArt.kit_ready() else 0.5)
		var fate := front_fate_lines(r, f)
		var fsize := fate_size(_front_fate_room(r, f))
		var rows := mini(fate.size(), FATE_LINES)
		for j in rows:
			var line := fate[j]
			var mid := band_mid + UiTheme.LINE_SMALL * (float(j) - float(rows - 1) * 0.5)
			_ink(on, Vector2(plate.get_center().x - _cwidth(line, fsize, bold_face()) * 0.5, _base(mid, fsize)), line, fsize, ppair[0], bold_face(), ppair[1])
	if f.get("cleared", false) and String(f.best) != "" and not f.unplayed:
		var ribbon := best_rect(L, String(f.best))
		_ink(on, Vector2(ribbon.position.x + 3.0, _base(ribbon.get_center().y, TIME_SIZE)), String(f.best), TIME_SIZE, INK_ON_DARK, bold_face())
	var curl: float = fx.get("curl", 0.0)
	if curl > 0.0:
		_curl_arrow(on, Vector2(r.end.x - 12.0, r.end.y - 9.0), ink, shade)


## A small turn-over arrow (three quarters of a circle and a head) at `c`, drawn in lines: the font has no such glyph. Shadowed 1 u down-right.
static func _curl_arrow(on: CanvasItem, c: Vector2, ink: Color, shade: Color) -> void:
	for pass_i in 2:
		var o := Vector2.ONE if pass_i == 0 else Vector2.ZERO
		var col := shade if pass_i == 0 else ink
		if col.a <= 0.0:
			continue
		on.draw_arc(c + o, 3.5, -PI * 0.5, PI, 10, col, 1.0)
		var tip := c + o + Vector2(-3.5, 0.0)
		on.draw_colored_polygon(PackedVector2Array([tip + Vector2(-2.5, 0.5), tip + Vector2(2.5, 0.5), tip + Vector2(0.0, -3.0)]), col)


# ---------------------------------------------------------------- back

static func draw_back_art(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void:
	var L := back_layout(r)
	var dark: bool = f.dark
	var metal: String = f.metal
	var mid: Color = METAL_COL.get(metal, METAL_COL["bronze"])
	var back := MissionCardArt.piece("back")
	if back != null:
		on.draw_texture_rect(back, r, false, Color(0.5, 0.2, 0.2) if dark else Color.WHITE)
	else:
		on.draw_rect(r, WorldMap.HUNT_GROUND if dark else WorldMap.CARD)
	var em := MissionCardArt.emblem(String(f.god))
	if em != null:
		var side := minf(r.size.x * 0.8, r.size.y * 0.5)
		var gcol: Color = WorldMap.GOD_COL.get(String(f.god), UiTheme.COL_GOLD)
		on.draw_texture_rect(em, Rect2(r.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(gcol.r, gcol.g, gcol.b, 0.14))
	_frame(on, r, roundf(r.size.x * BACK_BORDER_K), metal, mid)
	if fx.get("bare", false):
		return  # the dealt card's plain back: the frame and the emblem, none of the words' furniture
	var accent := WorldMap.HUNT_GOLD if dark else WorldMap.WAX
	var chips := _chips(L.band, f.tx)
	if not chips.is_empty():  # the band keeps its room; it is filled only when there is something on it
		on.draw_rect(L.band, Color(0.0, 0.0, 0.0, 0.14))
	for chip: Array in chips:
		on.draw_rect(chip[0], accent.darkened(0.2))
	var lit: float = fx.get("lit", 0.0)
	var btn: Rect2 = L.descend
	on.draw_rect(btn, (WorldMap.HUNT_GOLD.darkened(0.45) if dark else WorldMap.WAX) if lit > 0.5 else LIT_OFF)


static func draw_back_ink(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void:
	var L := back_layout(r)
	var tx: Dictionary = f.tx
	var dark: bool = f.dark
	var ink := _ink_col(f)
	var accent := WorldMap.HUNT_GOLD if dark else WorldMap.WAX
	_body(on, L.text, tx, ink, accent)
	for chip: Array in _chips(L.band, tx):
		var cr: Rect2 = chip[0]
		_ink(on, Vector2(cr.position.x + 3.0, _base(cr.get_center().y, BACK_SIZE)), _cut(String(chip[1]), BACK_SIZE, text_face(), cr.size.x - 4.0), BACK_SIZE, UiTheme.COL_TEXT)
	var pay: Rect2 = L.pay
	var py := pay.position.y + 10.0
	for part in String(tx.pay).split(" · "):
		_ink(on, Vector2(pay.position.x, py), _cut(part, BACK_SIZE, text_face(), pay.size.x), BACK_SIZE, ink)
		py += 12.0
	var btn: Rect2 = L.descend
	var label := "DESCEND"
	_ink(on, Vector2(btn.get_center().x - _cwidth(label, BACK_SIZE, bold_face()) * 0.5, _base(btn.get_center().y, BACK_SIZE)), label, BACK_SIZE, UiTheme.COL_TEXT, bold_face(), Color(0.0, 0.0, 0.0, 0.6))


## True when the back at `r` holds `tx` with no line dropped for want of room (measures, draws nothing).
static func back_text_fits(r: Rect2, tx: Dictionary) -> bool:
	_body(null, back_layout(r).text, tx, Color.WHITE, Color.WHITE)
	return not _clipped


## The back's text: type and badge, name, raised tag, goal and the tier lines in their line budgets, clipped to the room (a line that
## would cross the band is dropped, the last kept one ending in ".."). `on` null only measures; `_clipped` says whether the room cut anything.
static func _body(on: CanvasItem, text: Rect2, tx: Dictionary, ink: Color, accent: Color) -> float:
	_clipped = false
	var x := text.position.x
	var room := text.size.x
	var limit := text.end.y
	var y := text.position.y + 11.0
	var badge: String = tx.badge
	var bw := _width(badge, BACK_SIZE, bold_face())
	if on != null:
		_ink(on, Vector2(x, y), _cut(String(tx.type).to_upper(), BACK_SIZE, text_face(), room - bw - 4.0), BACK_SIZE, ink)
		_ink(on, Vector2(text.end.x - bw, y), badge, BACK_SIZE, accent, bold_face())
	y += 16.0
	y = _para(on, x, y, String(tx.name), room, 2, ink, bold_face(), limit)
	var raised: String = tx.raised
	if raised != "":
		if on != null:
			# the face has no such glyph: the "raised" triangle is drawn
			on.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 7.0, y), Vector2(x + 3.5, y - 6.0)]), accent)
			_ink(on, Vector2(x + 10.0, y + 1.0), raised.trim_prefix("▲").strip_edges(), BACK_SIZE, accent)
		y += 12.0
	y += 3.0
	y = _para(on, x, y, String(tx.goal), room, 6, ink, null, limit)
	y += 3.0
	for line in tx.lines:
		if line != "":
			y = _para(on, x, y, "+ " + String(line).replace("dawn ", "dawn\u00a0"), room, 3, ink, null, limit)  # the hour stays with its word
	return y


## `s` wrapped to `room` and written from baseline `y` in at most `max_lines` lines (the last cut with ".."); returns the y under it. A
## `face` (the mission's name) is drawn at BACK_NAME_SIZE.
static func _para(on: CanvasItem, x: float, y: float, s: String, room: float, max_lines: int, col: Color, face: Font, limit: float) -> float:
	var size := BACK_SIZE if face == null else BACK_NAME_SIZE
	var lines := TarotCard.wrap_lines(s, room, size, face)
	var step := BACK_LINE if face == null else float(BACK_NAME_SIZE) - 1.0
	var fit := mini(lines.size(), max_lines)
	while fit > 0 and y + step * float(fit) > limit + 2.0:
		fit -= 1
	if fit < mini(lines.size(), max_lines):
		_clipped = true
	var cut := fit < lines.size()
	for k in fit:
		var line := lines[k]
		if k == fit - 1 and cut:
			line += " .."
			while line.length() > 3 and _width(line, size, face) > room:
				line = line.substr(0, line.length() - 3).strip_edges() + " .."
		if on != null:
			_ink(on, Vector2(x, y), line, size, col, face)
		y += step
	return y


## `s` broken into lines no wider than `room` at word boundaries (`face` null: the back's text face).
static func wrap_lines(s: String, room: float, size: int, face: Font) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in s.split(" ", false):
		var tried: String = word if line == "" else line + " " + word
		if line != "" and _width(tried, size, face) > room:
			out.append(line)
			line = word
		else:
			line = tried
	if line != "":
		out.append(line)
	return out


## A line's width, measured once (the front's centred lines are drawn every frame).
static func _cwidth(s: String, size: int, face: Font) -> float:
	var key := "%s|%d|%d" % [s, size, face.get_instance_id()]
	if not _widths.has(key):
		if _widths.size() > 512:
			_widths.clear()
		_widths[key] = _width(s, size, face)
	return _widths[key]


## The fate line's rows on a front drawn in `r` (its plate is the card's width less 2): each beat of the phrase on its own row, wrapped as _wrap_width says only if it is too long for one.
static func front_fate_lines(r: Rect2, f: Dictionary) -> PackedStringArray:
	return _fate_lines(String(f.fate), _front_fate_room(r, f))


static func _front_fate_room(r: Rect2, f: Dictionary) -> float:
	return fate_room(_wrap_width(roundf(r.size.x), float(f.get("wrap_w", 0.0))) - 2.0)


## The width a front's lettering is wrapped at: the card's resting width (the face's wrap_w) while it is drawn larger (lit, rising), so
## hover only centres the name and the fate line in more room and never re-wraps them to the grown edge; its own width when smaller.
static func _wrap_width(w: float, rest: float) -> float:
	return minf(roundf(rest), w) if rest > 0.0 else w


## A fate line wrapped to `room`, measured once.
static func _fate_lines(fate: String, room: float) -> PackedStringArray:
	var key := "%s|%s" % [fate, room]
	if not _fates.has(key):
		if _fates.size() > 128:
			_fates.clear()
		var rows := PackedStringArray()
		for beat in fate.split("\n", false):
			rows.append_array(TarotCard.wrap_lines(beat, room, fate_size(room), bold_face()))
		_fates[key] = rows
	return _fates[key]


static func _width(s: String, size: int, face: Font) -> float:
	return (text_face() if face == null else face).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## The front's lettering on a kit piece: dark ink when the piece's middle is light (luminance > 0.45), cream when it is dark; the shadow
## (half a unit down-right) is the opposite tone. Sampled once per piece; no piece: by the metal's name. Returns [ink, shadow].
static func _ink_pair(piece: String, metal: String) -> Array:
	if _inks.has(piece):
		return _inks[piece]
	var light := metal != "dark"
	var tex := MissionCardArt.piece(piece)
	if tex != null:
		var img := tex.get_image()
		if img != null and not img.is_empty():
			if img.is_compressed() and img.decompress() != OK:
				img = null  # unreadable: the metal's name decides
		if img != null and not img.is_empty():
			var w := img.get_width()
			var h := img.get_height()
			var sum := 0.0
			var n := 0
			for y in range(int(h * 0.35), int(h * 0.65), maxi(1, int(h / 16.0))):
				for x in range(int(w * 0.35), int(w * 0.65), maxi(1, int(w / 32.0))):
					var c := img.get_pixel(x, y)
					if c.a > 0.5:
						sum += c.get_luminance()
						n += 1
			if n > 0:
				light = sum / float(n) > 0.45
	var pair := [WorldMap.INK, Color(0.97, 0.92, 0.78, 0.55)] if light else [INK_ON_DARK, Color(0.0, 0.0, 0.0, 0.7)]
	_inks[piece] = pair
	return pair


static func _ink(on: CanvasItem, at: Vector2, s: String, size: int, col: Color, face: Font = null, shade := Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var by := face if face != null else text_face()
	if shade.a > 0.0:
		on.draw_string(by, at + Vector2(0.5, 0.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shade)
	on.draw_string(by, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func _ink_col(f: Dictionary) -> Color:
	return WorldMap.HUNT_GOLD if f.dark else WorldMap.INK


## The trait chips on the band: [Rect2, name] each.
static func _chips(band: Rect2, tx: Dictionary) -> Array:
	var out := []
	var cx := band.position.x + 2.0
	for d: TraitDef in tx.get("traits", []):
		var w := minf(_width(d.name, BACK_SIZE, null) + 6.0, band.end.x - cx - 2.0)
		out.append([Rect2(cx, band.position.y + 2.0, w, band.size.y - 4.0), d.name])
		cx += w + 3.0
	return out


# ---------------------------------------------------------------- drawing helpers

## The painting cropped to fill `dst` (cover), centred.
static func _cover(on: CanvasItem, tex: Texture2D, dst: Rect2, tint := Color.WHITE) -> void:
	var ts := Vector2(tex.get_width(), tex.get_height())
	var k := maxf(dst.size.x / ts.x, dst.size.y / ts.y)
	var src_size := dst.size / k
	on.draw_texture_rect_region(tex, dst, Rect2((ts - src_size) * 0.5, src_size), tint)


## The painting's darkening toward the frame, and under the medallion and banner and round the plate, where the lettering lies.
static func _edges(on: CanvasItem, art: Rect2, L: Dictionary, col: Color, no_text: bool) -> void:
	var a := art.position
	var z := art.end
	_fade(on, Rect2(a.x, a.y, EDGE_W, art.size.y), col, EDGE_SIDE, 0.0, true)
	_fade(on, Rect2(z.x - EDGE_W, a.y, EDGE_W, art.size.y), col, 0.0, EDGE_SIDE, true)
	if no_text:
		_fade(on, Rect2(a.x, a.y, art.size.x, EDGE_W * 2.0), col, EDGE_BROW, 0.0, false)
		_fade(on, Rect2(a.x, z.y - EDGE_W * 2.0, art.size.x, EDGE_W * 2.0), col, 0.0, EDGE_FOOT, false)
		return
	var brow: float = (L.banner as Rect2).end.y + 8.0
	_fade(on, Rect2(a.x, a.y, art.size.x, brow - a.y), col, EDGE_BROW, 0.0, false)
	var foot: float = (L.plate as Rect2).position.y
	_fade(on, Rect2(a.x, foot - 34.0, art.size.x, 34.0), col, 0.0, EDGE_FOOT, false)
	on.draw_rect(Rect2(a.x, foot, art.size.x, z.y - foot), Color(col.r, col.g, col.b, EDGE_FOOT))


## `dst` filled with `col`, its strength running from `from` to `to`: left to right when `across`, else top to bottom.
static func _fade(on: CanvasItem, dst: Rect2, col: Color, from: float, to: float, across: bool) -> void:
	var c0 := Color(col.r, col.g, col.b, from)
	var c1 := Color(col.r, col.g, col.b, to)
	on.draw_polygon(PackedVector2Array([dst.position, Vector2(dst.end.x, dst.position.y), dst.end, Vector2(dst.position.x, dst.end.y)]),
		PackedColorArray([c0, c1, c1, c0] if across else [c0, c0, c1, c1]))


## A small mark on its own metal disc (`at` grown by `rim`), so it reads on a busy painting; a plain diamond where its picture is missing.
static func _roundel(on: CanvasItem, at: Rect2, rim: float, disc_tex: Texture2D, mark: Texture2D, col: Color, ground := Color.TRANSPARENT) -> void:
	var disc := at.grow(rim)
	if disc_tex != null:
		on.draw_texture_rect(disc_tex, disc, false)
	else:
		on.draw_circle(disc.get_center(), disc.size.x * 0.5, Color(0.0, 0.0, 0.0, 0.7))
	if ground.a > 0.0:
		on.draw_circle(disc.get_center(), disc.size.x * 0.5 - 2.5, ground, true, -1.0, true)
	if mark != null:
		on.draw_texture_rect(mark, at, false)
	else:
		_diamond(on, at.get_center(), at.size.x * 0.5, col)


## Where painting point `p` (0..1 of the painting) lands in `dst` under _cover's cropping (visible when `dst.has_point` of it).
static func cover_point(ts: Vector2, dst: Rect2, p: Vector2) -> Vector2:
	var k := maxf(dst.size.x / ts.x, dst.size.y / ts.y)
	return dst.position + (p * ts - (ts - dst.size / k) * 0.5) * k


## Radius of a living touch of `kind` and nominal `size` (px) so that its whole reach stays within `edge` px of the art's nearest side.
static func touch_radius(kind: String, size: float, edge: float) -> float:
	match kind:
		"glint":
			return minf(size, edge)
		"drift":
			return minf(size * 0.5, edge / DRIFT_REACH)
	return minf(size * 0.5, edge)


## The farthest a touch of `kind` and radius `r` reaches from its point (a drift also swings sideways).
static func touch_reach(kind: String, r: float) -> float:
	return r * DRIFT_REACH if kind == "drift" else r


## `tex` in `dst` with its ends (`flat` of its width each) in their own proportions: only the plain middle takes up the difference.
static func _ends_kept(on: CanvasItem, tex: Texture2D, dst: Rect2, flat: float) -> void:
	var ts := tex.get_size()
	var cap := ts.x * flat
	var end := cap * dst.size.y / ts.y
	on.draw_texture_rect_region(tex, Rect2(dst.position, Vector2(end, dst.size.y)), Rect2(0.0, 0.0, cap, ts.y))
	on.draw_texture_rect_region(tex, Rect2(dst.position.x + end, dst.position.y, dst.size.x - 2.0 * end, dst.size.y), Rect2(cap, 0.0, ts.x - 2.0 * cap, ts.y))
	on.draw_texture_rect_region(tex, Rect2(dst.end.x - end, dst.position.y, end, dst.size.y), Rect2(ts.x - cap, 0.0, cap, ts.y))


static func _plate_fallback(on: CanvasItem, dst: Rect2, ground: Color, mid: Color) -> void:
	on.draw_rect(dst, ground)
	on.draw_rect(dst, mid, false, 1.0)


## The metal frame: the nine-slice from the kit, or four border strips in the metal's mid colour.
static func _frame(on: CanvasItem, r: Rect2, b: float, metal: String, mid: Color) -> void:
	var tex := MissionCardArt.piece("frame_%s" % metal)
	if tex == null:
		on.draw_rect(Rect2(r.position, Vector2(r.size.x, b)), mid)
		on.draw_rect(Rect2(Vector2(r.position.x, r.end.y - b), Vector2(r.size.x, b)), mid)
		on.draw_rect(Rect2(r.position + Vector2(0.0, b), Vector2(b, r.size.y - 2.0 * b)), mid)
		on.draw_rect(Rect2(Vector2(r.end.x - b, r.position.y + b), Vector2(b, r.size.y - 2.0 * b)), mid)
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var s := minf(float(MissionCardArt.FRAME_SLICE_PX), minf(tw, th) / 3.0)  # never past a third of the picture
	b = minf(b, minf(r.size.x, r.size.y) / 3.0)  # nor of the target
	var sx := PackedFloat32Array([0.0, s, tw - s, tw])
	var sy := PackedFloat32Array([0.0, s, th - s, th])
	var dx := PackedFloat32Array([r.position.x, r.position.x + b, r.end.x - b, r.end.x])
	var dy := PackedFloat32Array([r.position.y, r.position.y + b, r.end.y - b, r.end.y])
	for j in 3:
		for i in 3:
			if i == 1 and j == 1:
				continue
			on.draw_texture_rect_region(tex, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]), Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]))


## The living touches of a mission's painting (CardLore.life, points in painting space) at time `t`. A point is mapped through the same
## cover crop as the art; one the crop hides is skipped, and the shape is kept inside the art window.
static func _living(on: CanvasItem, art: Rect2, id: String, t: float, look := "") -> void:
	var tex := MissionCardArt.texture(id, look)
	var ts := Vector2(tex.get_width(), tex.get_height())
	for it: Dictionary in CardLore.life(id, look):
		var at := cover_point(ts, art, Vector2(it.at))
		if not art.has_point(at):
			continue
		var edge := minf(minf(at.x - art.position.x, art.end.x - at.x), minf(at.y - art.position.y, art.end.y - at.y))
		var kind := String(it.kind)
		var r := touch_radius(kind, float(it.size) * art.size.x, edge)
		var ph := t / float(it.period) * TAU
		match kind:
			"glint":
				# Light catching leaf or metal: a warm glow with a small bright heart, never a drawn star on the oil paint.
				var a := pow(maxf(0.0, sin(ph)), 2.0)
				_glow(on, at, r, Color(1.0, 0.8, 0.4, 0.42 * a))
				_glow(on, at, r * 0.34, Color(1.0, 0.94, 0.76, 0.85 * a))
			"flicker":
				_glow(on, at, r, Color(1.0, 0.8, 0.4, 0.42 + 0.26 * sin(ph * 7.0 + at.x)))
			"drift":
				_glow(on, at + Vector2(sin(ph) * r * (DRIFT_REACH - 1.0), 0.0), r, Color(0.86, 0.76, 0.62, 0.08))  # warm haze: white turns blue on the dark paint


## A soft round light of reach `r`, fading to nothing at its rim: light in the painting, not a disc laid on it.
static func _glow(on: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	if _soft == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.45), Color(1.0, 1.0, 1.0, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	on.draw_texture_rect(_soft, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## A four-point glint of reach `size` and strength `a`.
static func _star(on: CanvasItem, at: Vector2, size: float, a: float) -> void:
	if a <= 0.0:
		return
	var col := Color(1.0, 0.97, 0.85, clampf(a, 0.0, 1.0))
	on.draw_line(at - Vector2(size, 0.0), at + Vector2(size, 0.0), col, 1.0)
	on.draw_line(at - Vector2(0.0, size), at + Vector2(0.0, size), col, 1.0)
	on.draw_circle(at, maxf(1.0, size * 0.18), col)


## The foil shine: a slanted light band sweeping over the art, `u` 0..1.
static func _shine(on: CanvasItem, art: Rect2, u: float) -> void:
	var x := art.position.x - art.size.y * 0.5 + u * (art.size.x + art.size.y)
	var band := PackedVector2Array([Vector2(x, art.end.y), Vector2(x + art.size.y * 0.5, art.position.y), Vector2(x + art.size.y * 0.5 + 14.0, art.position.y), Vector2(x + 14.0, art.end.y)])
	var box := PackedVector2Array([art.position, Vector2(art.end.x, art.position.y), art.end, Vector2(art.position.x, art.end.y)])
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(band, box):
		on.draw_colored_polygon(poly, Color(1.0, 1.0, 1.0, 0.22))


static func _diamond(on: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s), c + Vector2(s, 0.0), c + Vector2(0.0, s), c + Vector2(-s, 0.0)]), col)
