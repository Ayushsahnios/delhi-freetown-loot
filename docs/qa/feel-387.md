# GTA-FEEL 1: controller weight — issue #387

Date: 2026-12-19 · branch `issue-387-feel-weight` · AFTER run of the
#396 probe harness. Owner verdict driving the wave: *"very flimsy game
and mechanics are broken."*

## BEFORE → AFTER (same harness, `scenes/feel_check.tscn`)

| Leg | BEFORE (#396 baseline) | AFTER (this pass) |
|---|---|---|
| Walk accel t95 | instant snap (velocity set, not accelerated) | **0.267 s** to 95% of 6.5 m/s |
| Stop settle | instant (60 m/s² move_toward) | **0.200 s** |
| Sprint t95 | instant | **0.383 s** to 95% of 11.5 m/s |
| 90° turn | frame-one snap | **0.200 s** eased |
| Jump | **no jump action at all** | air **0.517 s**, apex **0.82 m** |
| Hard-landing feedback | 14.2 m/s signal ✓ (already good) | 14.2 ✓ |
| Vehicle enter/exit | 0.017 s ✓ (already good) | 0.017 s ✓ |
| Bat swing | 0.000 s ✓ | 0.000 s ✓, cooldown refuses at 0.3 s and re-arms after 0.9 s |
| Camera FOV | flat 75.0 at sprint | **75.0 → 81.0 (kick 6.0)**, cam drifts 7.35 → 8.34 m back |

`FEEL-RESULT: PASS (fails=0)` — every gate in the harness is green.

## What changed

- **player.gd — weight curves.** The dry-grip branch snapped
  `velocity.x = target.x` and `rotation.y` frame-one; now one
  exponential-follow curve per state: accel 10.5/s (walk), 7.5/s
  (sprint), stop 14/s, turn 9/s, air control 35% — monsoon grip still
  lags the same follows toward 3.5/s. Weight, but never lag: walk t95
  0.267 s vs the 0.45 s gate.
- **Jump (issue #387's biggest hole).** `jump` action (Space) +
  `JUMP_VY 6.2` — ~0.82 m apex, ~0.52 s air: clears kerbs and sleeping
  cows, never rooftops. No pad binding (every face button is spoken
  for; taste call — veto anytime).
- **main.gd — FOV kick.** The chase lens widens with ground speed:
  base 75, +1.2°/m/s above walk, capped +12 — full sprint reads as
  speed on screen, eased at 2.5/s so it never snaps.
- **feel_check.gd — the probe itself was lying.** Three harness bugs,
  all caught chasing phantom numbers: (1) every `_step()` call was
  un-awaited, so release→press landed in the same frame and the t95
  legs measured a player that never decelerated (the #396 baseline's
  "instant velocities" were partially this artifact — the real walk
  curve is below); (2) the walk leg ran from the default spawn, one
  block-edge from a facade — "steady 0.00 m/s" was a wall, not the
  controller; (3) the camera leg sprinted a winded player (stamina
  drained by earlier legs) from beside a parked auto into facades —
  the FOV gate could never fire. Now: runway teleport (280 m of clear
  mall road), awaited steps, stamina regen wait, and a both-sides
  cooldown test.

## Frame-level evidence (diag, walk from standstill)

```
frame  1 speed=1.14   frame  5 speed=4.02   frame  9 speed=5.35
frame 13 speed=5.97   frame 17 speed=6.25   (95% of 6.5 at ~0.28 s)
```

A real accel curve — not the old 0→6.5 in one frame.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Feel probe: `FEEL-RESULT: PASS (fails=0)` (table above).
