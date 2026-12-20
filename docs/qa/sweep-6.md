# QA Sweep 6 — final closeout — issue #296

Date: 2026-12-19-20 · dedicated UI/GTA-feel wave session · master
`bbad1cb` (post #346 phase 1), after a **12-PR wave**: #397 UI audit
(400), #398 HUD/typography (401, #391 closed), #399 menus (402),
#387 controller weight (403), #388 combat (404), #389 carjack+damage
(405), #390 wanted 1-6 (406), #392 PS2 render (407), #393 givers
(408), #394 economy (409), #395 audio identity (410), #346 phase 1
(411). Captures: `docs/screenshots/sweep296/`.

## Baseline (triple verify)

- Headless `--import .` → exit 0, zero error lines.
- Smoke `--quit-after 5` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- Hygiene grep (IPv4/leak patterns) → clean.

## Gate battery — every scripted gate, live runs

| Gate | Result |
|---|---|
| save round-trip (corrupt paths included) | **PASS** (its 2 "ERROR" lines are the deliberate junk-file fixtures — triaged since sweep-4) |
| police escalation (1★ foot cops → 6★ swarm, LOS escape, bribe) | **PASS** |
| monsoon squall cycle | **PASS** |
| combat loop (rounds/knockdown/armor/pickup) | **PASS** |
| carjack + damage ladder (smoke/fire/bang) | **PASS** |
| feel probe (weight/jump/FOV) | **PASS (fails=0)** |
| giver system (25 NPCs + letters, pack-2 jobs) | **PASS** |
| economy sinks (safehouse/arms/tailor + save) | **PASS** |
| OSM extract (3 districts, CP rings at true radii) | **PASS** |
| perf default | avg 8.69 ms, p95 12.76, budget 22 — **PASS** |
| perf festival peak | avg 9.90 ms, p95 12.98 — **PASS** |
| loudness balance | **PASS — 38 channels**, headroom + bed bounds OK |
| jam events | **PASS** |

## 30-minute soak (tools/qa/soak273.tscn, formal driver)

**`SOAK273 SUMMARY passes=3 fails=0 ticks=26`** — 29+ minutes, zero
`SCRIPT ERROR|ERROR:` lines in the ~130-tick log. Orphans flat at 1
(the driver's own baseline unit, unchanged since sweep-4), memory
231.5 → 233.2 MB (+1.7 MB ≈ 0.7% over the run), walkers steady at 66,
`player_sane=true` throughout, day clock wrapping cleanly.

## Captures (day/dusk/night, 3-star heat, post-wave)

`docs/screenshots/sweep296/{day,dusk,night}.png` — all HUD surfaces
present and outlined (name/clock/day, HP, stars glyphs, cash,
weapon slot), single clean prompt line (crop-verified: no
overprinting — the one-liner band reads exactly as the #398 bus
designed it), minimap with legible compass, night lamp pools + muted
palette + vignette from the #392 pass.

## Findings, triaged

1. **Toast/prompt adjacency (P2, polish)**: the toast slot (-46) and
   a single-line prompt (-84) sit 16 px apart; adjacent but never
   interleaved (crop-verified). A future pass could give a live toast
   a wider berth or retract the prompt during card moments.
2. **Armor rail hidden at 0** — by design (documented #394/#398);
   shows when a vest is worn.
3. **Wallet clamps at Rs 0 on shortfall** — by design (rent takes
   what exists, never negative — issue #219 contract).
4. **Streetlamps cast no shadow maps** — perf choice since #102;
   lamp pools render via unshadowed OmniLights by design.
5. **Street layout** — still the procedural grid; the real-geometry
   rebuild continues from #346's phase-1 data layer (handoff
   commented on the issue).

## Verdict

**All green.** Every gate passes, the formal soak is clean, captures
match the design intent, findings are triaged with owners (design
choices or P2 nits). The 12-PR wave — the UI overhaul, the full
GTA-feel set, and the OSM foundation — is regression-free on this
master.
