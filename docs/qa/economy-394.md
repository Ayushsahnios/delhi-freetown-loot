# Economy depth — issue #394

Date: 2026-12-19 · branch `issue-394-economy`. GTA DNA: money needs
sinks — now it has three.

## The sinks

- **Safehouse** (`scripts/safehouse.gd`): the flat above the
  mall-road shops, Rs 500, one-time. To-let: a slate lintel + house
  silhouette over the door and the prompt `FLAT TO LET · [U] buy the
  keys`. Owned: gold marker, `[U] sleep to morning` — a fade, the
  clock jumps to the chai-cart hour (day_t 0.30), the legend heals
  full, the run checkpoints. Ownership rides the save
  (`safehouse` key) and lights a gold house square on the minimap
  (rim-pinned when far).
- **Arms counter** (`scripts/arms_shop.gd`): the back-alley dealer by
  the paan shops — pistol rounds Rs 60, SMG rounds Rs 150, vest
  Rs 200 (`[U]/[I]/[O]`), paid from the mission wallet into the #388
  pools and the armor stat. Same grant path as the street crates.
- **Tailor rack** (#223, now loop-asserted): buy + wear with prices —
  already shipped; the gate pins it.

## Bugs the gate caught

- **The tailor prompt starved at its own rack**: co-located with the
  chai stalls, the #398 prompt bus kept the incumbent at equal
  priority (20) — standing at the rack showed `CHAI Rs 30…` instead of
  the tailor line. The rack now posts at 25 (above browsing, below
  taxi hails and job lines): `TAILOR · WEDDING IVORY Rs 220 · [T] buy +
  wear`.

## Gate (CI, `scenes/economy_check.tscn`)

```
SAFEHOUSE buy+sleep: cash 680->680, day 0.33->0.31 hp 100
ARMS grant pistol 12->24 armor 0->50 spend=true cash 680->620
WARDROBE prompt at rack: TAILOR · WEDDING IVORY Rs 220 · [T] buy + wear…
SAVE safehouse=true respect=0
ECONOMY-RESULT: PASS (fails=0)
```

Buy → use for all three sinks, wallet math, the morning skip, the
save round-trip — asserted every push. The dedicated save/load gate
re-runs green with the new `safehouse` key (junk-tolerant loads keep
working).

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Economy gate PASS (zero error lines); save_check verdict=PASS.
