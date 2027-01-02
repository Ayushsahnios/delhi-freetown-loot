# Real India Sprint — reference board (slice 1)

Child of #430. This is the grounding artifact the whole sprint works
against: per category, what the bar is, where the game stands today
(with live evidence), and the measurable gate each future sprint PR
must clear. Written from live state on Jan 2 2027 — a title-screen
capture, bazaar gameplay captures (day + night), and the capture
read-back diagnostics from PR #428. It is the measuring stick, not the
paint: no art changed in this slice.

The sprint directive names well-known commercial references for
direction only. This board translates them into a trait vocabulary so
the originality mandate holds: no third-party assets, names, or marks —
genre traits only, all content original.

## 1. Lighting & grade

Bar: warm low sun with long readable shadows; muted earthy primaries
(no cheerful cartoon palette); one consistent grade across
day / dusk / night; silhouettes read at distance.

Current (Jan 2 baseline): day capture shows no distinct sun angle —
shadows soft-to-absent (faint blob shadow only) — and a washed-out
milky exposure; the Oct-26 sweep also flagged washed-out sky frames
under the software-GL capture rig (capture-renderer suspect — see
Known gaps). A directional sun pass is the first grade work.

Gate: every grade/lighting PR ships a before/after capture pair at the
same pinned phase (`--day` + `--weather clear`), and the day + dusk
captures show in-frame sun/shadow contrast. Zero script errors in every
capture log.

## 2. Night & neon

Bar: night reads as lit streets, not a black void — shopfront glow,
neon signage in saturated pinks / cyans / amber, lit windows, a wet-road
sheen after rain.

Current (Jan 2 baseline): the only night emission is sparse white
window dots on mid-rise blocks — no neon, no lit shopfronts, no
street-lamp pools; the ground carries a hard tan/dark seam (reads as a
lighting-volume edge) and the sky is flat near-black with no fog
transition at the horizon. The Oct-26 sweep's "no visible window glow"
now reads as: window dots exist, street lighting does not.

Gate: night capture at `--day 0.9 --weather clear` shows visibly lit
shopfronts/sign boards in frame (count stated in the PR from the
capture), and the read-back block prints clean.

## 3. Atmosphere, haze & density

Bar: layered haze for draw distance with silhouettes fading into it;
street life density that peaks around the player (the #419 acceptance:
density peaks around the shopper).

Current (Jan 2 baseline): day reads 90/90 walkers visible, nearest
16.4 m (inside the gate); night thins to 36/90 with the nearest at
31.5 m — night density is the first gap. In both captures no walker is
discernible in the chase-cam frame (see visual notes) — on-screen
density, not just counter density, is the sprint's bar. Jam inactive
both phases (fleet matches target).

Gate: crowd read-back in every gameplay capture; visible walkers > 0
within ~25 m of the player; walker y-band on the ground plane (no
floating / under-ground spawns); jam read-back printed.

## 4. Authentic-India street elements

Bar, per element: signage language mix (Hindi / English / Punjabi
handboards, not one-language boards); market clutter (canopies, fruit
crates, hand-carts); street furniture (paan counters, chai stalls,
e-rickshaw stands); traffic behavior (autos and e-ricks weaving in
mixed-speed lanes); dress; ambient street sound.

Current (Jan 2 baseline): the boot read-back counts what the bazaar
builds (stalls 39, boards 2, poles 108, wires 396, e-rick fleet 11-12
— evidence table below), but in the capture frame no stall reads as a
market stall: the spawn-side view shows the abstract interaction
cylinder, and no diegetic signage text is legible. Closing the gap
between what the counters say and what the street shows is exactly the
clutter/signage slices' work.

Gate: each element visible in a committed capture or counted in a
read-back; the signage slice sets and reports a language-mix board
count target.

## 5. UI feel

Bar: HUD rails, minimap, cards (busted/gaya, day's books), toasts, map
and pause menus all legible and cohesive; the title board reads as
three distinct people.

Current: the title-card distinctness gate (issue #152 regression
check) is green on Jan 2: worst pair mean diff 7.13 against the 2.0
threshold, exit 0. The #397 UI audit matrix captures remain the screen
catalog.

Gate: the title distinctness gate stays green in every sprint capture;
UI-touching PRs ship a capture of the touched screen.

## 6. Zero-bug contract (standing)

Every sprint PR, no exceptions: import exits 0; the 5 s headless run
shows zero `SCRIPT ERROR|ERROR:` lines; the hygiene grep is clean; CI
green; gameplay captures carry the #428 read-back block. Capture-rig
environment noise (the rig has no audio card — ALSA init lines in
Xvfb logs) is not a game bug and is excluded from the zero-error read.

## Current-state evidence (Jan 2 2027 baseline run)

| Capture | exit | script errors | crowd | walkers | nearest | y-band | jam | weather |
|---|---|---|---|---|---|---|---|---|
| title board + 3 portrait cards | 0 | 0 | n/a (select screen) | n/a | n/a | n/a | n/a | n/a |
| night (bazaar, `--day 0.9`, clear) | 0 | 0 | base 10/10, zone 26/26 | 36/90 | 31.5 m | 0.00..0.00 | off (fleet 13/13) | Clear 0/0/0 |
| day (bazaar, `--day 0.5`, clear) | 0 | 0 | base 26/26, zone 64/64 | 90/90 | 16.4 m | 0.00..0.00 | off (fleet 19/19) | Clear 0/0/0 |

Title-card distinctness (issue #152 gate): worst pair mean diff 7.13
(sardarji/riya 14.32, sardarji/monty 7.13, riya/monty 13.44) — pass.

Both gameplay captures were re-taken with the intro card dismissed
(`--no-card --no-onboard`) so the street, not the tutorial modal, is the
evidence. Script-error read: zero in all four logs (title, night, day —
the re-take pair is the committed one); the one `ERROR:` line per log
is the rig's ALSA audio-device init failure (no sound card on the
capture rig — environment, not game; see gate 6).

Boot read-back (from the capture logs):

- osm-chandni district: tris 40620 · stalls 39 · poles 108 · wires 396
  · boards 2 · lanes ok
- gali-traffic: lanes 8 · fleet 16 · cycle 5 · e-rick 11
- dressing: peepal 1728 tris · banyan 1992 tris
- landmarks: lotus-court 3080 tris · victory-gate 784 tris
- railway station-yard: 19800 tris

Visual notes from this run's captures (software-GL rig, directional):

- Night: no directional light or shadows; the only emission is sparse
  white window dots on mid-rise blocks — no neon, no lit shopfronts, no
  street-lamp pools. Hard tan/dark diagonal seam across the ground reads
  as a lighting-volume edge, not a lamp falloff. Flat near-black sky with
  banding; background buildings sit on a black horizon with no fog
  transition. The interaction volume renders as a translucent cylinder
  and its light shaft draws through the overpass un-occluded.
- Day: washed-out milky exposure (software-GL caveat applies), no
  distinct sun angle, shadows soft-to-absent (faint blob shadow only);
  distant buildings bleach toward the horizon. The same ground seam
  persists. No readable storefront text in frame — the letter beacons
  visible (S, G, P, C) are pickup markers, not diegetic signage.
- Walkers: read-back counts 36 (night) / 90 (day) visible within
  31.5 / 16.4 m of the player, but none is discernible in the chase-cam
  frame — the density slice must make street life read on screen, not
  just in the counters (the exact trap the #428 read-backs exist to
  expose).
- Title board: three legend cards render and the distinctness gate is
  green, but all three models stand in bind T-pose, the two male cards
  read near-duplicate at a glance, Riya's card shows prop geometry
  clipping the shoulder/back, and all menu text is English — the UI
  presentation slice has its baseline.

## Known gaps carried into the sprint

- Washed-out sky frames under software GL (Oct-26 sweep, #104
  follow-up): treat software-GL color reads as directional; a real-GPU
  check must confirm color work before it is called done.
- Night street lighting: window dots only — no neon, no lit
  shopfronts, no lamp pools, hard ground seam, no fog at the horizon
  (Jan-2 baseline, visual notes above).
- No directional sun/shadow read in the day frame (Jan-2 baseline).
- Walkers counted but not discernible in the chase-cam frame (Jan-2
  baseline) — on-screen density gap.
- Prop placement defects (Oct-26 sweep): floating stall tables, canopy
  clipping, hanging decorations intersecting stall frames — the
  clutter/placement slice closes these.
- Title presentation: bind T-pose on all three cards, the two male
cards read near-duplicate at a glance, prop clipping on Riya's card,
menu text all English (Jan-2 baseline).
- The intro beacon's "START HERE" text renders oversized and clips the
top of the frame in street-side captures (Jan-2 baseline; refs the
  #293 attempt-12 sighting).

## Proposed next slices (children of #430, one per run, small PRs)

1. Lighting grade pass (day/dusk) — before/after pairs, per gate 1.
2. Night & neon pass — shopfront/window glow + lit signage, per gate 2.
3. Signage language mix + density pass, per gate 4.
4. Market clutter & prop placement pass — also fixes the float/clip
   defects, per gate 4.
5. Haze / draw-distance pass, per gate 3.
6. UI legibility pass (HUD, minimap, cards), per gate 5.
7. Ambient street sound pass, per gate 4.

Each slice PR references its child issue and this board; the gates
above are its acceptance. Slice issues are filed as children of #430
only — no new independent initiatives.

## Rules

- Originality: trait vocabulary only; no commercial names, assets, or
  marks anywhere in the repo.
- OSM-derived data stays ODbL-attributed (see LICENSES.md).
- Evidence rule: every visual claim carries a committed capture or a
  read-back block — never a bare assertion.
