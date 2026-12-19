# Menu & flow polish — issue #399

Date: 2026-12-19 · branch `issue-399-menu-flow` · builds on the #397
audit and the #398 HUD system (`UiStyle`, the prompt bus). Proof
captures: `docs/screenshots/ui399/`.

## What changed (audit finding → fix)

- **U10 title/select** → one column per legend: portrait card (now
  220×230 — feet stay on the card) with its start button and wrapped
  role caption directly beneath. Buttons can't wrap, so the old
  name+role plate was driving every button to ~345–1 140 px; the name
  button is fixed at the column width and the role reads as a caption.
  Uniform 220 px columns keep the #152 distinctness gate honest (the
  first pass leaked name-length into card sizes — worst pair diff 255,
  the size-mismatch shortcut; now a true 6.97). CONTINUE gets the gold
  accent + first focus; the hint wall is two wrapped 560 px lines with
  the debug binds (X/C) removed; CREDITS is a real centered button.
  Keyboard/gamepad focus lands on the highest-priority action.
- **U2 first-boot pile-up** → the onboarding checklist stays dark until
  the controls card is dismissed, then fades in (`reveal()`); the pad
  moved +12 m up the kerb so fresh boots no longer open inside the
  garage prompt radius (U15).
- **U12 pause/settings** → framed settings panel with its own
  SETTINGS ▸/▾ header, right-aligned slider values, uniform button
  treatment (flat dark fill, hover lift, focused = gold border + fill —
  the old hairline focus was invisible), outlined version stamp,
  0.14 s ease-in / 0.12 s ease-out instead of instant pops.
- **U3/U9 map** → title rides a paper plate (no more world text
  printing through it); landmark labels staggered + widened (the
  "Purani Dilli"/"Chandni Chowk" overprint and "Connaught Pl"/
  "Neighbourhoo" truncation are gone); scale bar off the border; the
  minimap stands down while the map owns the corner (map_opened/
  map_closed signals); 0.16 s fade-in / 0.12 s fade-out.
- **Modal prompt suppression (bug the proof pass caught)** → the
  prompt bus now runs PROCESS_MODE_ALWAYS so it can actually notice
  the tree pausing — prompts froze on screen under the pause menu and
  map before the fix.
- **U11 busted/gaya cards** → sub-line sits below the 118 pt title band
  (was rendering inside the glyphs), scrim 0.74 → 0.82.
- **U13 overlay family** → stats and credits ease in like everything
  else; the paper overlays (map/stats/credits) keep their own
  intentional visual family.

## Known nits (left open, taste calls — veto anytime)

- Dropping a map waypoint exactly onto a landmark marker still makes a
  tight marker+label cluster (labels now draw on top; the capture
  stress-tests it by pinning both pins on adjacent landmarks).
- The unchecked MUTE ALL checkbox is dim (Godot default) — cosmetic.
- Pause keeps the minimap visible under the dim (design call: the map
  hides it, pause doesn't).

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- 12 captures in `docs/screenshots/ui399/` (title + per-legend cards,
  pause base/expanded, map day/night, first-boot, onboarding, stats,
  credits) — vision-audited: column linkage with uniform cards and
  visible feet, CONTINUE gold focus, single-card first-boot flow, no
  garage prompt at spawn, prompts hidden under pause AND map, minimap
  suppressed on the map, framed settings panel, staggered map labels.
