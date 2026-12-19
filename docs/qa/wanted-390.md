# Wanted 1-6 + escape — issue #390

Date: 2026-12-19 · branch `issue-390-wanted-6`. SA DNA: the heat
ladder now runs the full six, and the first answer is on foot.

## The ladder

| Stars | Response |
|---|---|
| 1 | **3 beat constables on foot** — khaki capsules with caps who jog at 5.4 m/s, corner you, and count toward the arrest clock. No jeeps yet. |
| 2 | 1 jeep + 2 constables. |
| 3-4 | 1 jeep per star past the first, roadblocks ahead (already #188), spike strips. |
| 5-6 | **The swarm** — extra jeeps (stars + 2), tighter spawn gaps, and the beat cops come back. 6★ toast: "every jeep in the district". |

- **Six stars**: MAX_HEAT/MAX_STARS 5 → 6; the HUD star control was
  already built for six; the fine scales to Rs 600 at the cap.
- **Arrest wiring**: the constables feed the existing cornered-arrest
  tick (PAKDE GAYE + fine flow from #349/#221 unchanged) — two of them
  on a slow legend is a bust, same as two jeeps.
- **Radar**: foot cops blip on the minimap with the jeeps.
- **Escape**: out of every cop's sight for 8 s drains the heat (line-of-
  sight decay, already #154) — the gate proves it: a 45 m/s sprint out
  of sight decays 2★ to below 2.
- **Paan bribe = pay-n-spray** (#188): unchanged and re-gated — price
  scales with stars, wipes heat/jeeps/roadblocks/constables, cooldown
  holds.

## Gate (`scenes/police_check.tscn`, extended)

```
1 star: 3 constables, 0 jeeps                    ok
out-of-sight escape decays the heat              ok
2 stars: 1 jeep (+ constables)                   ok
4 stars: 3 jeeps + roadblock planted             ok
spike strip fires once / post plough             ok
6 stars: cap + swarm (9 blips) + foot back       ok
bribe: price scales, wipes everything, cooldown  ok
verdict=PASS
```

One harness bug caught by the new legs: foot spawns were metered by
the jeep cadence, so jeeps starved the constables — they now roll as
an instant patrol.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Police gate: verdict=PASS. Combat/carjack/feel gates re-run: PASS
  (the heat plumbing is shared — gun_ping and the carjack's +1 star
  ride the same ladder).
