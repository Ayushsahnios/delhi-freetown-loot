# Mission-giver system — issue #393

Date: 2026-12-19 · branch `issue-393-givers`. GTA DNA: missions come
FROM people — and now they visibly do.

## What changed

- **Every giver is a person**: a stylized street figure (capsule +
  head, outfit keyed to the job's marker color) stands at every giver
  marker — 25 across the base defs, story arcs and finales. They face
  their beacon, retire with the ring when a job goes dark, and return
  for repeatables.
- **Letter beacons (SA-style)**: every marker carries the giver's
  initial as a billboarded Label3D at beam height (dark-rimmed, 26 pt,
  fixed size) — jobs read from across the street. The START HERE intro
  tag keeps its own bigger treatment.
- **Named givers**: `GIVER_NAMES` maps defs to their street names
  (Marshal, Dhaba, Chachi, Photu, Sadda, Guddu, Thana, Bandwala...);
  the dialogue speakers already carried the voices.
- **Respect counter (SA rep)**: every completed job pays `1 + reward/250`
  respect; every 10th point toasts "the streets know your name"; the
  count rides the save (`respect` key) and shows as a SESSION STATS row.
- **Variety pack 2**:
  - **Shove dare** (`shove_dare`, Guddu): a no-gore rampage — tip six
    walkers over with the bat in 50 s. New `shove_n` objective kind
    counting the peds' `knocked` signal (fed from the #388 knockdown
    machinery); posless (no ground ring, no map pin — the HUD counter
    is the target).
  - **Moon rally** (`moon_rally`, Photu): five night stops, 90 s on the
    watch — the goto ladder with a tight deadline.
- **Plumbing fixes the gate caught**: `active_target()` and
  `_spawn_objective()` now handle posless objectives; giver NPC
  `look_at` enters the tree first (engine error).

## Gate (CI, `scenes/givers_check.tscn`)

```
GIVERS 25 markers, 25 with NPC, 25 with letter beacon
SHOVE-DARE respect 0->2 cash 80->480
MOON-RALLY respect 2->5
GIVERS-RESULT: PASS (fails=0)
```

The shove dare completes on knockdown batches (the way the street
delivers them), the rally walks its five stops, both pay cash + respect.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Givers gate: PASS, zero error lines. Combat / police / finale gates
  re-run: PASS (the peds knockdown signal and mission changes are
  shared plumbing).
