# Carjack + handling + damage — issue #389

Date: 2026-12-19 · branch `issue-389-carjack-damage`. GTA DNA: every
machine on the street is yours if you're brave enough to take it —
with the house rule intact (nobody is ever hurt).

## Carjack any running vehicle

E beside a RUNNING traffic vehicle (no parked ride in reach) converts
it: the MultiMesh fleet slot retires, a real `auto.gd` body spawns at
its position/heading/kind, the "driver" bails — knocked flat by the
door, gets up and flees — and the heat ticks a full star. Traffic
refills the slot to the hour's density (`take_vehicle`, the hook the
fleet already owned). Every class is jackable: auto, car, van,
scooter, tempo, truck, tanker — each with its own handling spec and
roll/lean (per-class depth shipped with #269; this pass adds the
damage + feedback layers on top).

## Damage loop

- **HP per body** (100): real knocks at speed cost bodywork, scaled by
  the class's mass (heavier shrugs more). Crash tally already existed
  (#203) — it now feeds the ladder.
- **Smoke below 40 HP**: dark puffs from the pipe at speed — a car in
  trouble reads from a block away (reuses the exhaust pool).
- **Fire below 15 HP**: flickering orange light under the body.
- **Zero = bang**: thunder + burst, the paint chars to soot, the
  engine dies (the ride becomes a dead lump you have to leave), the
  legend is thrown clear with 28 damage (armor applies), and the
  pressure wave knocks every walker within 8 m flat — they get up and
  flee. No gore anywhere in the chain.
- **Tyre screech**: hard steering lock at real speed now screams
  through the brake-squeal voice (rate-limited) — the cornering
  feedback the #213 audio pack was missing.

## Gate (CI, `scenes/carjack_check.tscn`)

```
CARJACK kind=auto fleet 22->22 heat 0.00->1.00 ride=true
DAMAGE smoke@70=true fire@14=true
EXPLODE dead=true ejected=true blast-hurt=46 knocked 0->1
CARJACK-RESULT: PASS (fails=0)
```

Fleet stays at density (the replacement spawn), heat climbs a full
star, the ladder walks smoke → fire → bang, the legend is priced, the
witness is knocked flat. In CI alongside the combat and feel gates.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Carjack gate: PASS, zero script errors. Combat gate: PASS. Feel
  gate: PASS (re-run post-changes). Perf: no new per-frame systems
  beyond the existing exhaust pool + one OmniLight per burning ride.
