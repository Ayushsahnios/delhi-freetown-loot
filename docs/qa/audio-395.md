# Audio identity — issue #395

Date: 2026-12-19 · branch `issue-395-audio-identity`. GTA DNA: sound
sells the weight. Everything synthesized — no assets, no recordings.

## What changed

- **Mag + reload beat** (`weapons.gd`): the pool stays the source of
  truth; the mag is the loaded count — 8 (pistol) / 30 (SMG). F6 racks
  a fresh one; running dry auto-reloads. The rack is 0.9 s with
  **two-stage foley** (dry mag-out click, weighted mag-in clack — the
  counter lands with the sound), the HUD reads `PISTOL · 8/24` and
  says `RACKING…` mid-beat. Empty pool still says so.
- **Ped street barks** (`pedestrians.gd`): sparse Hinglish one-liners
  over walkers near the player — "Arre!", "Dekh ke chal!", "Bhai,
  rasta de!" — billboarded bubbles, pooled (max 3), 1.4 s life, ~2%
  per walker-second in earshot. Knocked walkers react with
  "Hai rabba!"-class lines.
- **Ped yelp**: knocked batches within earshot draw a two-tone
  falling yelp (620→430 Hz) — more voice than machine, distinct from
  every mechanical thud.
- **DJ links** (`radio.gd`): while a station plays, a break fires
  every 40-70 s — a station-keyed three-note sting (dhol bounce /
  bansuri lift / club stab) plus the DJ line on the toast
  ("AIR FM GOLD · Next one goes out to everyone still hustling…").
- **Weapon fx / impact thuds / engine pitch curves**: already shipped
  (#388's gunshots + impact tick; #269's per-class idle→redline pitch
  table, tanker 0.5→0.95 up to scooter 1.4→2.65) — verified in place,
  untouched.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- **LOUDNESS PASS — 38 channels** (the four new voices ride the
  balance check), combat gate PASS (the mag layer keeps the pool
  accounting the gate asserts), givers gate PASS.
