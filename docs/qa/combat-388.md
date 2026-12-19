# Combat core — issue #388

Date: 2026-12-19 · branch `issue-388-combat-core`. GTA DNA combat with
the house rule intact: **no gore** — nobody is ever hurt; walkers get
knocked down, get up and bolt.

## The loop

- **Four tools** (digits 1-4): FISTS (fast shove), BAT (the #350
  defensive swing, now with aim assist), PISTOL (semi), SMG (auto, Z /
  right trigger held). Soft lock-on: the nearest walker ahead within
  20 m / ~63° is marked by a spinning gold ring; **C cycles** targets;
  firing squares the legend up to the lock.
- **Ammo economy**: pistol starts with 12 rounds, SMG with none — the
  street crates are the source (see pickups). Firing with an empty
  pool says so instead of clicking silently.
- **Hit feedback**: procedural gunshot (dry pop / 3-round SMG burst),
  muzzle-flash light, tracer line, recoil **screen shake** (capped,
  decays 1.8/s), impact tick on the knockdown. The crowd scatters
  (16 m panic radius) and each shot heats the wanted meter 0.35 stars.
- **Knockdown, no harm states**: a walker hit goes down for ~2.2 s
  (eased tumble pose), then bolts. The combat gate asserts they are
  all back on their feet — recovery is part of the contract.
- **Armor**: the vest (health.gd) eats 65% of incoming damage until it
  breaks; blue rail above the HP bar, visible only while charged.
- **Street pickups** (`pickups.gd`): 9 hand-placed crates — pistol/smg
  rounds, first-aid kits (+35 HP), vests (+50). Bob + spin + halo,
  1.7 m grab, 90 s respawn, session-only economy.
- **Weapon HUD** (`hud_weapon.gd`): drawn silhouettes (fist/bat/pistol/
  SMG) + ammo count, right-anchored in the top-right column under the
  cash counter.
- X/C debug binds retired — fire and lock-cycle own those letters now.

## Combat gate (CI, `scenes/combat_check.tscn`)

```
PISTOL rounds 32->31 heat 0.00->0.35 knocked=1
PISTOL recovery: still down after 2.5s = 0
FISTS knocked=1 / second-tap refused=true
ARMOR 50+20dmg -> hp -7.0 armor 50->37
PICKUP smg 0->40 grew=true
COMBAT-RESULT: PASS (fails=0)
```

Added to CI alongside a new feel-probe gate (#387's harness, now
asserted on every push). Both exit nonzero on failure AND grep their
verdict line.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Combat gate: PASS, zero script errors. Feel gate: PASS (re-run on
  this branch — the weight curves and jump survived the combat wiring).
