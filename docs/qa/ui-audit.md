# UI Audit — every screen, every defect — issue #397

Date: 2026-12-19 · dedicated UI lane · master @ `314f8a4` (branch
`issue-397-ui-audit`). Owner verdict driving this: *"so much issues in it
UI wise."* This document is the evidence base for the polish passes
(#398 HUD & typography, #399 menu & flow) — every claim below is pinned to
a capture in `docs/screenshots/ui397/`.

## Method

- Real rendered frames, not mockups: `scenes/screenshot.tscn` under
  `xvfb-run -a -s "-screen 0 1280x720x24" --rendering-driver opengl3`
  (the project's fixed 1280×720 canvas — HUD positions are hardcoded to
  it; see finding **U14**). Godot 4.7.2 stable, weather pinned `clear`,
  `user://` wiped before every run for a deterministic fresh boot.
- Time-of-day pins: **day = 0.5** (noon), **dusk = 0.78** (golden hour),
  **night = 0.97**. Screen-reach flags added to `scripts/screenshot.gd`
  for this audit (re-usable for the polish passes):
  `--pause --settings --map --toast TEXT --ledger --stats --credits
  --touch --garage --food --paan --heat N --no-onboard`.
  The matrix itself is checked in as `tools/ui-audit-matrix.sh`.
- Wall-clock caveat: software GL renders ~0.6 fps, so each 60-frame
  settle ≈ 100 wall-seconds ≈ 0.4 in-game days (DAY_LEN 240 s). Captures
  therefore drift past their pinned time and occasionally caught organic
  events (a midnight ledger firing mid-capture, a rent-shortfall toast).
  That is a harness artifact, not a game bug — but it usefully exposed
  how mid-life cards stack (see **U3**, **U2**).
- Every defect below was confirmed against the code that renders it, not
  vision alone; exact strings quoted from source.

## Capture matrix (48 published)

| Screen | Day | Dusk | Night |
|---|---|---|---|
| Title / legend select (time-invariant board) | `title.png` + per-legend cards | — | — |
| Title with CONTINUE (save present) | `title-continue.png` | — | — |
| HUD (cards dismissed, 3-star heat) | `hud-day.png` | `hud-dusk.png` | `hud-night.png` |
| First-boot controls card (fresh boot) | `firstboot-day.png` | `firstboot-dusk.png` | `firstboot-night.png` |
| Onboarding checklist (controls card dismissed) | `onboard-day.png` | `onboard-dusk.png` | `onboard-night.png` |
| HUD toast (pinned mid-life) | `toast-day.png` | `toast-dusk.png` | `toast-night.png` |
| Pause menu | `pause-day.png` | `pause-dusk.png` | `pause-night.png` |
| Pause menu, SETTINGS expanded | `pause-settings-day.png` | — | — |
| Session stats page (over pause) | `stats-day.png` | — | — |
| Credits roll (over pause) | `credits-day.png` | — | — |
| City map | `map-day.png` | `map-dusk.png` | `map-night.png` |
| Garage browse prompt | `garage-day.png` | `garage-dusk.png` | `garage-night.png` |
| Street-food stall prompt | `food-day.png` | `food-dusk.png` | `food-night.png` |
| Paan bribe prompt (2-star heat) | `paan-day.png` | `paan-dusk.png` | `paan-night.png` |
| PAKDE GAYE (arrest card) | `busted-day.png` | `busted-dusk.png` | `busted-night.png` |
| GAYA (knockout card) | `gaya-day.png` | `gaya-dusk.png` | `gaya-night.png` |
| DAY'S BOOKS ledger | `ledger-day.png` | `ledger-dusk.png` | `ledger-night.png` |
| Touch pad (forced visible) | `touch-day.png` | — | — |

All files live in `docs/screenshots/ui397/`. Single-time screens are
time-invariant (fixed dark board) or static overlays; the touch layer
has no time-dependent styling.

## Systemic findings (cross-screen)

These cut across screens; fixing them at the root pays off everywhere.
Severity: **P0** = broken/unreadable, **P1** = clear defect, **P2** =
polish. Each routes to #398 (HUD/typography) or #399 (menu/flow) unless
noted.

### U1 — The bottom-band prompt war (P0) → #398

Nine screen-space labels share the bottom ~200 px with **two exact
collision slots**. Offsets from screen bottom, all bottom-center
anchored:

| Offset | Owner(s) |
|---|---|
| -46 | main HUD toast |
| -64 | photo-mode toast |
| **-84** | **food stall prompt AND garage pad prompt — same slot** |
| -108 | interiors2 (kirana/paan counter) prompt |
| **-132** | **food toast AND garage toast — same slot** |
| -148 | courier prompt (delivery status line) |
| -156 | interiors2 toast |
| -160 | paan-shop bribe prompt (main.gd) |

Confirmed in `garage-day.png`: standing on the showroom pad (which is
~4 m from the spawn point, see **U15**) puts the garage blurb
("Battered starter scooter; starts on the third kick.") and the chai
prompt ("Chai Rs 20 [Q] · …") in the **same rect, overprinted into
illegibility** — the crop read shows the two strings interleaved
character-by-character. `paan-day.png` shows the bribe prompt
(-160) colliding with the courier delivery line (-148) — 12 px apart at
18 px font. The night captures show three stacked lines at once
(garage + food + rent-shortfall toast). There is **no arbitration**: no
system hides its prompt when another owns the band, and no z/offset
manager exists. Every player standing near a stall, the pad, or on a
courier job sees this.

### U2 — First-boot card pile-up (P0) → #399

A fresh boot shows the controls card (CanvasLayer 15) AND the
onboarding checklist (layer 12) simultaneously — and they **overlap**:
`firstboot-day.png`/`firstboot-night.png` show the centered controls
panel's left edge covering the checklist's "Buy street food" row and
its HIDE strip. Two uncoordinated cards fighting for the same moment.
Neither dismisses the other; the player reads a broken mash.

### U3 — Modal screens never own the HUD (P0) → #399

Pause, map, stats, credits, busted/gaya cards all "freeze the world"
but **leave the entire HUD, prompts, minimap and transient cards
rendering on top or through**:

- `pause-night.png`: name/clock/HP/`Rs 0`/minimap/all three bottom
  prompt lines fully visible through the menu; the DAY'S BOOKS card
  (from an organic midnight wrap) renders **over** the pause buttons.
- `map-day.png` / `map-night.png`: the map Control lives on the HUD
  CanvasLayer (layer 10) and only covers its own rect — minimap
  (double-drawing), HP rails, `Rs` cash, the bottom prompt stack, and
  the ledger card (layer 13 > 10) all render on/around the map. The
  map has **no dim layer at all** (`map_screen.gd` draws a panel, not
  a modal scrim).
- `busted-day.png` / `gaya-day.png`: scrim ~0.74 black yet HP bar,
  minimap, and prompt lines still read through the card moment; the
  giant world "START HERE" Label3D bleeds through the title.

Z-ladder today (uncoordinated): HUD 10, onboarding 12, ledger 13,
controls card 15, busted 25, pause 30, select 20, stats 33, credits 34.

### U4 — No text shadows or outlines anywhere (P0 at day) → #398

Every screen-space label is flat fill, no outline/shadow/backing:
name+clock+`Rs` cash wash out on pale noon facades (`hud-day.png`,
`food-day.png`), prompts in warm gold vanish on sand-colored pavement
(`garage-day.png`, `garage-dusk.png` — ~2:1 contrast), the toast
dies on bright roads (`toast-day.png`), the pause version stamp and
stats/credits dim text fail on mixed backgrounds. The only outlined
text in the game is the world-space "START HERE" Label3D.

### U5 — Three separate message systems (P1) → #398

- `main.gd` toast: bottom-center, 20 pt, pale green.
- `missions.gd` toast: **dead-center**, 32 pt, default white.
- `main.gd` `_hud_msg`: center, 40 pt (busted/release beats).

Three fonts of "something happened" with three positions, three sizes,
no shared style. Missions toasts also collide with the world (center of
screen is where the camera looks).

### U6 — Wanted stars are ASCII asterisks (P1) → #398

`"WANTED  " + "*".repeat(s)` — the most GTA-coded HUD element renders
as footnote punctuation (`hud-day.png` crop: `WANTED ***`). The
minimap ring does pulse red, but the readout itself reads cheap and is
unoutlined yellow-on-sky.

### U7 — World-space text collides with the HUD (P1) → #398/#346

The START HERE beacon Label3D is billboard-scaled so it clips the top
edge of the screen and prints through the name/clock/HP stack at spawn
(`hud-day.png`, `firstboot-*.png`, even behind `pause-*` and the busted
card). Landmark signage ("KAALI-PEELI…" shutters) lands in the same
y-band as the bottom prompts. World text and screen text have no
mutual-exclusion concept.

### U8 — Minimap weaknesses (P1) → #398

No night palette (interior nearly black-on-black at night,
`hud-night.png`); "N" and "CC" labels tiny and low-contrast; blips
clipped by the circular rim; no legend for blip colors. The rim pulses
red when wanted (good) but the wanted state is duplicated by the
top-right asterisk line with different styling.

### U9 — Map screen specifics (P1) → #399

`map-day.png`/`map-night.png` + code read:

- **Legend band never drawn** (`LEGEND_BAND` const exists; no legend
  rendering) — colored landmark dots are unexplained.
- Landmark labels drawn with no collision avoidance: "Purani Dilli"
  and "Chandni Chowk" overprint each other; names truncate
  ("Connaught Pl", "Chandni Chow", "Neighbourhoo").
- Mission-target marker and waypoint pin sit unlabeled near each other
  and read as one blob; "WAYPOINT" all-caps yellow on tan.
- Scale bar overlaps the panel border; compass "N" nearly invisible.
- Title band floats over the world (no backing plate); the world's
  "START HERE" prints through it.

### U10 — Title/select screen (P1) → #399

`title.png`, `title-continue.png`:

- **Buttons stretch to the hint wall's width**: the two 1 140 px-wide
  hint labels are children of the same VBox, so every Button fills the
  VBox width (~1 140 px) instead of its 460 px minimum — three
  near-full-width "character bars" with two short centered lines each.
- No portrait↔button linkage: three portrait cards (unlabeled) sit
  above three full-width buttons; nothing associates card N with
  button N.
- CONTINUE is styled identically to the fresh-start buttons — the
  highest-stakes action (and the save-protecting one) has zero
  hierarchy over "start fresh".
- Portraits clip heads/feet (framing: cam at 2.3 m, fov 30, 128×168
  viewport).
- The hint wall exposes debug binds ("X debug hurt · C debug drop") on
  the marketing screen; 12 pt, ~240 chars/line, keyboard and gamepad
  mashed into two run-on lines.
- CREDITS button sits ~20 px off the bottom edge; reads as text, not a
  button.

### U11 — Busted/gaya cards (P1) → #399

`busted-day.png`, `gaya-day.png`: sub-line (`offset_top 96` on a
full-rect center-aligned label) lands **inside** the 118 pt title's
band — "Caught at 4-star heat · Rs 400 fine…" is occluded by the
GAYE/PAKDE GAYE descenders. Scrim 0.74 lets the HUD/minimap through;
red/blue edge bars exist only on the arrest card (gaya has none);
title tracking is zero (PAKDE GAYE fits with ~3 % margin).

### U12 — Pause SETTINGS box (P1) → #399

`pause-settings-day.png`: the settings block has **no panel, header or
divider** — it floats below the version stamp, which accidentally acts
as the divider. Row rhythm uneven; value readouts not aligned to the
slider column; QUALITY button narrower than the menu buttons; MUTE ALL
checkbox style ≠ SUN SHADOWS checkbox style; the SETTINGS button shows
no expanded-state indicator.

### U13 — Overlay language inconsistency (P2) → #399

Stats = bordered paper panel with in-panel CLOSE; credits = no panel,
corner CLOSE, and the pause menu remains fully visible behind the roll
(`credits-day.png`: credits title prints directly over the pause
buttons). Same feature family (#211), two visual languages.

### U14 — Hardcoded 1280×720 pixel positions (P2, constraint) → #398

HUD anchors are absolute pixels (name 16,12; stars 1004,14; radio 824;
cash 1004,46 from missions.gd; onboarding panel 16,150). The web build
pins the canvas so this works, but every new element must hand-pick
coordinates; this is why the cash label and stars drift 0 px from the
right edge at 1280 and would collide at any other width. An
anchor-based pass is the durable fix; minimum viable fix is a shared
margins/slots module.

### U15 — Spawn point sits inside the garage prompt radius (P1) → #399

Player spawns at (8, 58); the garage pad sits at (11.5, 60) with
REACH 4.6 — distance ≈ 4.0 m. **Every fresh boot opens with the garage
browse prompt on screen** (all firstboot/hud captures), stacked with
the chai-stall prompt and the first-boot cards. The first minute of
the game is the busiest the bottom band ever gets.

### U16 — Typography has no scale (P2) → #398

Sizes in play: 11 (hint wall) … 118 (card title), with 12/13/14/15/16/
17/18/20/22/24/32/40/44 ad hoc. Label conventions mix: `WANTED`
(all-caps), `HP 100` (caps+numeral), `Rs 80`, sentence-case prompts,
Title Case buttons. No font-size scale, no casing rule.

### U17 — Time-of-day phase label vs visuals (P2) → #398

`garage-dusk.png` shows the clock at 19:31 with scene still in golden
light while the status line already reads "Night" (threshold:
daylight > 0.2 = "Golden hour"). The phase cut and the sun model
disagree in the 18:30–19:45 window.

### U18 — Toast collides with the prompt cluster (P1) → #398

The toast slot (-46) sits only 38 px under the prompt slot (-84
two-line prompts) — `toast-day.png` shows the toast jammed under the
garage/food block reading as one jumbled stack. A toast should own a
moment, not queue behind shop prompts.

### U19 — Touch pad overlaps the minimap (P1) → #398/#399

`touch-day.png`: the right button cluster (MAP/SWAP/ACT/RUN and
PHOTO/PAUSE) prints over the minimap disc — "ACT" is sliced by the
minimap rim, map blips bleed through button glyphs; PHOTO nearly
clips the right edge; stick base rides the bottom edge; buttons are
outline-only (contrast fails on bright ground). Forced-visible
capture, but the layout is what touch devices render.

### U20 — Ledger card details (P2) → #398

`ledger-day.png`: ragged number column (space-padded, not
right-aligned); "Rent  -Rs 40" puts the minus before the currency with
no color cue; the "Earned Rs 345" total has no emphasis; no drop
shadow (gold border melts into bright sky on the left edge).

## Per-screen defect table

| Screen | Capture(s) | Defects (systemic refs + screen-specific) |
|---|---|---|
| Title / legend select | `title.png`, `title-continue.png`, per-legend cards | U10 (button stretch, no linkage, CONTINUE hierarchy, portrait clipping, debug keys in hint wall, CREDITS at edge); hint wall 12 pt edge-to-edge; CONTINUE shows "0 missions run" for a fresh save (reads as a bug) |
| HUD | `hud-day/dusk/night.png` | U4 (no outlines; name/clock/`Rs` wash out), U5, U6 (asterisk stars), U7 (START HERE prints through top-left stack), U8 (minimap), U18; stamina bar hidden while full (by design — but means the slot is invisible until used; note for #398); cash label owned by missions.gd, not main HUD (architecture smell) |
| First-boot controls card | `firstboot-*.png` | U2 (overlaps onboarding card); body is a centered run-on key-wall (poor typography for key-bind content; line 3 nearly touches panel edges); GOT IT button reads as a text strip; scrim 0.35 too weak; card slightly above vertical center |
| Onboarding checklist | `onboard-*.png` | U2; `[ ]` text-bracket checkboxes (dim, ambiguous unchecked state); key tags unstyled; subtitle 11 pt low-contrast; row spacing cramped; card crowds the HP stack at left (position 16,150); HIDE strip margins tight |
| Toast | `toast-*.png` | U18 (jammed under prompt cluster); U4 (no outline, washes out); 20 pt pale-green with no backing — the game's least assertive message surface (compare missions' 32 pt center toast, U5) |
| Pause menu | `pause-*.png` | U3 (HUD/minimap/prompts/ledger all bleed through; night shows a brownish wash + streetlight column through the buttons); buttons borderless translucent — weak affordance; focus state = outline only; version stamp 11 pt grey; night: menu nearly invisible over dark half |
| Pause SETTINGS | `pause-settings-day.png` | U12 (no panel/header; unaligned value column; QUALITY button width mismatch; two checkbox styles; no expanded indicator); version stamp doubles as divider |
| Session stats | `stats-day.png` | U3 (PAUSED title collides with panel top; HUD bleed); ragged value column (space-padded); CLOSE weak affordance; dim footer ambiguous ownership |
| Credits | `credits-day.png` | U3 + U13 (no panel; pause buttons fully visible behind the roll; title prints over the pause CREDITS/QUIT buttons); content clipped mid-glyph at screen bottom (no fade mask); CLOSE corner placement inconsistent with stats |
| City map | `map-*.png` | U3 (no dim; minimap double-draws; prompts + ledger render over the map), U9 (no legend, label overprint/truncation, target/waypoint conflation, scale bar clipped, N invisible), U7 (START HERE through the title band) |
| Garage prompt | `garage-*.png` | U1 (exact overprint with chai prompt at -84), U15 (spawn sits in prompt radius), U4 (gold-on-sand ~2:1 at day/dusk, no outline); empty status renders orphan separators ("Rs 800 · · [ ] prev"); key notation "[ ] prev · ] next" is confusing |
| Street-food prompt | `food-*.png` | U1, U4 (worst-contrasted element at day); 14–16 pt for a primary interaction; attribution ambiguous between nearby stalls |
| Paan bribe prompt | `paan-*.png` | U1 (collides with courier line at -148/-160); green-on-green-awning contrast at day; [B] tail clipped by canopy art |
| PAKDE GAYE card | `busted-*.png` | U11 (sub-line inside title band), U3 (HUD/minimap bleed; START HERE through scrim); top red bar dulled by scrim while bottom blue stays vivid; zero tracking (3 % side margins) |
| GAYA card | `gaya-*.png` | U11, U3; no edge bars (inconsistent with arrest card); title small/lost on the wide canvas; sub-line 17 pt low contrast |
| DAY'S BOOKS ledger | `ledger-*.png` | U20 (ragged column, no total emphasis, -Rs sign placement, no shadow); card drawn above the map when both live (z, U3) |
| Touch pad | `touch-day.png` | U19 (buttons over minimap; ACT sliced; PHOTO near edge; stick at bottom edge; outline-only contrast) |

## Feeds the polish passes

- **#398 HUD & typography** (fold #391): U1 (prompt arbitration — the
  headline fix), U4 (outlines/shadows everywhere), U5 (one message
  system), U6 (star glyphs), U8 (minimap night + labels), U16
  (type scale + casing rules), U17, U18, U20; the HUD's own slots
  (cash/stamina/HP/star blocks) and U14 as the structural cleanup.
- **#399 Menu & flow** (fold this audit's menu findings): U2 (first-boot
  card sequence), U3 (modal owns the HUD — pause/map/overlays/cards),
  U9 (map legend/labels), U10 (title layout + CONTINUE hierarchy),
  U11 (card composition), U12 (settings panel), U13 (overlay language),
  U15 (spawn/pad placement), U19 (touch layout).
- GTA-feel wave (#387–#395) inherits the evidence: wanted display,
  busted/gaya beats, and the car-shop prompt are all #388/#389/#390
  surfaces — the defects above are their polish backlog.

Severity roll-up: **4 × P0 systemic** (U1, U2, U3, U4), **10 × P1**,
**6 × P2**. The P0s are the reason the game "has so much issues UI
wise": prompts overprint, cards collide, modals leak, and text has no
defense against bright scenes.
