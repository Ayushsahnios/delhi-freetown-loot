# Delhi Freetown Loot 🪯🛺

**Delhi's open world — free, in your browser, out now.** No install, no
launcher, no store page: one link, any device with a browser tab, and
you're free-roaming the capital. An original indie homage to the PS2-era
classics, built from scratch on [Godot 4](https://godotengine.org)
(MIT-licensed engine) — the city procedural in code — while humans and
props pull from vetted CC0 packs, each one licensed and
listed in [LICENSES.md](LICENSES.md).

**▶ Play now, free:** <https://ayushsahnios.github.io/delhi-freetown-loot/>

**v1.0 is live** — free roam from minute one. Read the
[release notes](PLAN.md#8--changelog).

| | |
|---|---|
| ![India Gate by day](docs/screenshots/gate-day.png) | ![Connaught Place at night](docs/screenshots/cp-night.png) |
| ![Chandni Chowk](docs/screenshots/chandni-day.png) | ![Riding the metro](docs/screenshots/metro-interior.png) |
| ![Bazaar crowd](docs/screenshots/crowd-bazaar-181.png) | ![The legend trio](docs/screenshots/realism-lineup-after.png) |

## Out now, free, in your browser

You may have seen the viral trailer for an upcoming Bengaluru-set
open-world game — big engine, real map data, and a release still months
out. Delhi Freetown Loot takes the other road: it shipped, and it's free.

| | **Delhi Freetown Loot** | the unreleased Bengaluru project |
|---|---|---|
| Playable today | ✅ out now — v1.0 live | ❌ trailer only |
| Price | free | unknown |
| Install | none — runs in a browser tab | PC launcher / store |
| Runs on | desktop and phone browsers | gaming PC |
| Only-here stuff | rideable metro, monsoon squalls, Diwali window, 3 procedural radio stations | — |

Facts only, no names — we genuinely wish every city its own open world.
This one is just playable today, for everyone, for free.

## The city

Free-roam a stylized low-poly Delhi — India Gate, the Connaught Place
roundabout, Purani Dilli's red fort and dome, Chandni Chowk's bazaar
lanes, Hauz Khas, neighbourhood parks, river ghats and an elevated metro
line you can actually ride: board at a street gate and watch the city go
by from the interior cam. A full day/night cycle, monsoon squalls with
slick streets, and a living soundtrack — morning temple bells, the
evening call from the masjid, three procedural radio stations in every
auto.

The streets are populated: pedestrians of all ages — kids, elders,
street characters — chatting pairs, bench idlers, paan-eaters at the
counter, stray dogs dozing in the sun and station monkeys causing
trouble. Walk-in interiors open off the pavement: a kirana store, a
paan shop, a pavement bookstore.

## The life of a puller

- **Wanted system** — cause chaos and police jeeps hunt you through the
  grid; lose them and the heat cools. Get cornered while wanted and it's
  **BUSTED** — fined, respawned outside the thana, heat wiped. Or slip
  an officer Rs cash with **B** and walk away early.
- **Missions for cash** — glowing street markers hand out jobs with
  typewriter dialogue: the Gate run (Rs 250), the timed CP crate run
  (Rs 450), the three-stop chai run against a cooling timer (Rs 600),
  and the checkpoint ring race against two rival autos (Rs 650).
- **Kahani story arcs** — each legend opens with a one-shot intro
  chapter and closes with a proper outro: Sardar Ji's pawned auto-stand
  battery, Riya's three-parcel instalment run, Monty's ninety-second
  pass hustle (Rs 700–900, one-shot).
- **Street economy** — thela carts at every landmark sell chai and
  samosas (mission cash in, health back out). Outfit sellers offer
  threads; your wardrobe carries your prints.
- **Photo mode** — freeze the city, frame it, cycle filters, and keep a
  gallery.

## The legends

- **Jaspreet "Sardar Ji" Singh** — auto-rickshaw legend of Connaught Place
- **Riya Sharma** — delivery rider, fastest lanes in the city
- **Monty "Dilli ka Don" Malhotra** — Connaught Place hustler

Switch between them any time with **Tab**.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows | left stick |
| Sprint | Shift | RB |
| Interact · enter/exit vehicle | E | A |
| Horn | H | B |
| Cycle radio station | N | X |
| Switch legend | Tab | Y |
| Chai / samosa from stalls | Q / R | D-pad up / down |
| Buy / cycle outfit | T / Y | D-pad right / left |
| Bribe the police | B | LB |
| Map | M | LB |
| Photo mode / filter / shutter / gallery | P / F / Enter / G | — |
| Save | F9 | Start |
| Pause / settings | Esc | Back |
| Advance dialogue (W/S picks choices) | Space | A |
| Debug hurt / drop | X / C | — |

**Touch** — an on-screen joystick + buttons appears automatically on
touchscreen devices, including a photo button (also in the browser
build on phones).

## ▶ Play in browser

**https://ayushsahnios.github.io/delhi-freetown-loot/** — deployed
automatically from master (single-threaded web export, works on plain
static hosting).

## Run it

Open this folder in **Godot 4.7+** and press F5, or headless:

```bash
godot --headless --import
godot --path .
```

Web export (any static host):

```bash
godot --headless --export-release "Web" build/index.html
```

## QA screenshots

The game renders server-side so every PR can be reviewed visually:

```bash
godot --headless --import .
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
  --rendering-driver opengl3 res://scenes/screenshot.tscn \
  -- --out shot.png --frames 120 [--tp X,Z]
```

CI renders `spawn.png` and `center.png` on every PR and uploads them as
a `gameplay-screenshots` artifact — check it before merging visual
changes. Full-city capture index: [docs/screenshots.md](docs/screenshots.md).

## Attribution

Everything in this repository is either **original procedural work**
(city geometry, vehicles, props, audio, music and all code) or a
**vetted CC0 / OFL external asset**, listed here and in
[LICENSES.md](LICENSES.md):

| Asset | License | Source |
|---|---|---|
| Rigged pedestrian meshes | CC0 1.0 | Quaternius "Animated Men" / "Animated Women" packs |
| Noto Sans Devanagari font | SIL OFL 1.1 | Google Fonts |

New external assets go through the intake process in LICENSES.md:
license verified at the source, a license file committed next to the
asset, and CI's asset gate enforcing both — plus a size budget. No
Mixamo, nothing from commercial games. Game *mechanics* take
inspiration from the open-world genre; no code, assets, audio, names
or trademarks from any commercial game are used anywhere in this
project.

## Roadmap

v0.2 Streets Alive (traffic AI, pedestrians, minimap, audio) →
v0.3 Wanted (police, heat) → v0.4 Paisa (missions, economy) →
v0.5 Kahani (three story arcs, character switching) →
v1.0 (Chandni Chowk, monsoon, radio). Full plan: [PLAN.md](PLAN.md)

## Map data attribution

Street geometry for the flagship districts (Connaught Place's circles,
Chandni Chowk's galis, the Rajpath axis) and the bazaar-core building
footprints (the CP ring blocks, the Purani Dilli market core, the
Kartavya Path fronts) are derived from
© OpenStreetMap contributors, available under the
[ODbL 1.0 license](https://opendatacommons.org/licenses/odbl/). The
offline extracts live at `data/osm_streets.json` and
`data/osm_buildings.json`.
