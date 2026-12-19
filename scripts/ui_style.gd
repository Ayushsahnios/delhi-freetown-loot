class_name UiStyle
extends Object
## One HUD/type vocabulary for every screen-space surface (issue #398,
## refs the #397 audit): a font scale, a text-defense outline, and a
## shared dark-card panel style. Two families by intent —
##   · street cards (ledger, onboarding, controls card, settings box):
##     dark panel + gold border, one radius/padding;
##   · paper overlays (map, stats, credits): their own INK/PAPER scheme,
##     unchanged here.
## Every HUD label that fights a bright scene calls outline(); every
## dark card calls panel().

## Font scale — the only sizes HUD surfaces may use (audit U16).
const PT_HINT := 12
const PT_SMALL := 14
const PT_BODY := 18
const PT_TITLE := 22
const PT_BANNER := 32

## Palette accents shared by HUD text (kept close to the pre-#398 hues
## so the game keeps its face).
const GOLD := Color(1.0, 0.83, 0.25)
const MINT := Color(0.75, 1.0, 0.8)
const WARN_RED := Color(1.0, 0.35, 0.3)

const OUTLINE := Color(0.02, 0.02, 0.04, 0.85)
const CARD_BG := Color(0.06, 0.05, 0.09, 0.92)
const CARD_BORDER := Color(1.0, 0.85, 0.2, 0.8)


## Give a Label its defense against bright scenes (audit U4): a soft
## dark outline the default theme renders under the glyphs. Call after
## the font-size override so sizes stay as authored.
static func outline(label: Label, width := 4,
		col: Color = OUTLINE) -> void:
	label.add_theme_constant_override("outline_size", width)
	label.add_theme_color_override("font_outline_color", col)


## The one dark-card panel style (audit: ledger/onboarding/controls
## card each had a different radius, border and padding).
static func panel(border: Color = CARD_BORDER,
		bg: Color = CARD_BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 12.0
	return sb
