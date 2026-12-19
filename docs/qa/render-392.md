# PS2-realism render pass — issue #392

Date: 2026-12-19 · branch `issue-392-ps2-render`. Owner verdict
driving this: *"still looks like cartoon."*

Side-by-side evidence: `docs/screenshots/ui392/side-{day,dusk,night,
bazaar-day,bazaar-dusk}.png` (BEFORE | AFTER, same vantage, same
pinned weather/time), plus `after-day2.png` (final, trees muted).

## What changed

- **Long raking shadows, harder sun (the biggest tell)**: the noon sun
  rides at −50° instead of −75° (dusk −16°), energy up ~1.3×, and the
  HIGH shadow budget 120 → 160 m so the long throws actually render.
  Noon now reads late-afternoon-GTA, not soft-overhead-cartoon.
- **Earthy base grade**: adjustment saturation 0.88 → 0.76, contrast
  1.07 → 1.10 — the cheerful primaries die at the environment level,
  one knob for every material in the city.
- **Per-time-of-day grade** (new in `_update_day`): saturation
  0.76 at noon → 0.60 at night (sodium-lamp gloom); contrast rides the
  dusk band (+0.08 punch).
- **Dustier noon haze**: fog density 0.0075 → 0.0092, color darker
  sand — dry-season dust, not a golden filter.
- **Post overlay** (`scripts/post_overlay.gd`, CanvasLayer 9 under the
  HUD): subtle radial vignette (0.34 at corners) + animated film grain
  (one 256² procedural noise tile, tiled 4× and jittered ~30 Hz,
  α 0.055). Zero shipped textures.
- **The loud greens die**: street canopy, park shrubs and the bazaar
  planters muted to dusty olive — the saturated tree was the loudest
  cartoon tell in the first AFTER review.

Already in place from earlier waves (verified, untouched): the
road/facade PBR texture density (#130/#295), neon/lamps/windows
night-only via the dusk curve (#102/#164/#265), filmic tonemap + soft
bloom (#76).

## Vision review (after-capture, day spawn street)

"Big improvement — dusty and sun-bleached rather than cheerful…
earthy ochre palette doing real work, long shadows anchor the scene,
the haze sells midday heat." Trees confirmed olive. Remaining tells
are asset-level and routed onward: the START HERE beacon typography
(#393 mission givers), one saturated yellow truck body and a pale
manhole prop (world-clutter polish), sky gradient hue.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- All five existing CI gates re-run green on this branch (combat,
  carjack, feel, police, perf — the sun/shadow/fog changes feed the
  perf budget, so the frame-time gate is the real referee).
- CI triage fallout fixed here: (1) `pickups.gd` set `global_position`
  before `add_child` — an engine `!is_inside_tree` ERROR polluting
  every check-scene log since #388 (the smoke gate never started a
  game, so it slipped); (2) the police gate's spike-thread and
  crash-removal legs were RNG-flaky (~20% over 12 local runs) — the
  spike thread now retries, the crash assertion is
  growth-intolerant instead of strict-decrease, and the escape window
  is 800 frames. Police gate: 4/4 clean runs post-fix.
