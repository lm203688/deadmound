# The Hidden Ones: Dead Mound

A gothic **survivor-like** built in **Godot 4.8** for iPhone / iPad. Eight minutes, four arenas, six Keepers, auto-firing weapons, a three-choice level-up every level, seven evolvable weapon lines, an Echo Tide screen-clear, three bosses — the Kiln Warden (2:30), the Hollow Choir (5:15) and **The Watcher** (7:00) — plus **Endless Night** (procedural deep layers after your first win), hit-stop/shake/heat-haze polish, and persisted comfort settings.

Part of the *Hidden Ones* anthology (G01). Design source: [`../hidden-ones-design.md`](../hidden-ones-design.md).

## Run

1. Install Godot 4.8+ (standard build).
2. Open `project.godot`, or from this folder: `godot --path .`
3. Move by **dragging on the arena** (touch) or **WASD / arrow keys** (desktop). Weapons fire automatically. Esc pauses.

Persistent progress autosaves to `user://dead_mound_save.json` (save version 3: arenas, best depth, settings, onboarding flag). Test/capture runs with `--capture` use a separate file and never touch a player's save. Version 1 and 2 saves load cleanly and gain the new fields/defaults on load.

## The loop

- **Survive 8:00.** Kill shades, runners and brutes; they drop embers (XP + Echo).
- **Level up → choose 1 of 3** weighted gifts: new weapon, weapon level, passive, heal, or an **evolution**. Evolution candidates and upgrades for owned weapons are weighted higher than fresh arms or passives.
- **Evolve:** raise a weapon to Lv 5 and take its partner passive to rank 2. New weapons are only offered at base tier. Max 5 weapon slots.
  - Ember Dart + Heat → **Sun Lance**
  - Ash Ring + Ash → **Ash Halo**
  - Brick Burst + Stride → **Kiln Quake**
  - Kiln Beam + Heat → **Cinder Crown**
  - Spark Chain + Heat → **Storm Loom**
  - Cinder Axe + Grit → **Ruin Wheel**
  - Shard Volley + Tide → **Nova Choir**
- **Echo Tide:** fill 40 Echo to wipe every lesser enemy, deal 180 to **every boss** on the field, and heal 14 HP.
- **Surges** hit at 2:00, 4:00 and 6:00 (12 seconds of faster, denser spawns and a ring burst).
- **Bosses:** the **Kiln Warden** rises at 2:30 and charges in a telegraphed line; the **Hollow Choir** rises at 5:15 and fires eight-way shot volleys; **The Watcher** rises at 7:00 and fires aimed three-shot fans. Early bosses can be killed for bonus shards and a small clear pulse; killing the Watcher (or surviving to 8:00) wins the run.
- **Arenas:** The Dead Mound is open from the start; The Brick Kiln unlocks after 1 win (faster enemies, +15% shards), The Drowned Gate after 2 wins (tougher enemies, +15% Echo, +15% shards), The Hollow Crown after 3 wins (faster, tougher, harder-hitting enemies, +30% shards).
- **Meta:** runs pay shards. Six talent branches × 10 ranks (60 nodes) and five unlockable Keepers persist between runs.
- **Endless Night (M2):** unlocks after the first win. The mound no longer ends at 8:00; felling the Watcher starts a **Deep Layer** (bosses return at +45 s / +120 s / +180 s with ×1.35 HP and ×1.18 damage per layer, surges every 2:00, +10 shards per layer). Pause → **BANK SHARDS & END** cash out as a victory; dying still pays shards. Best depth persists.
- **Daily Night:** same seed for everyone on the same date (`DEADMOUNDYYYY-MM-DD`) in the currently selected arena.
- **Settings (M2):** persisted between launches — **Reduce Motion** (no shake/hit-stop/heat haze), **High Contrast** (bright outlines on enemies, shots, telegraphs and larger embers), **Large HUD** (+3 pt HUD text), **Haptics** (iOS only), **Sound** (mutes music + SFX). First launch now opens a short onboarding card.
- **Feel (M2):** hit-stop on evolutions/elite kills/Echo Tide/descents, camera shake scaled off by Reduce Motion, a GL-Compatibility heat-haze screen shader during surges and deep layers, and a generated 16-second looping night track (drone, kick, tabla ticks, bell) whose pitch rises with kill count.
- **Input / inclusivity:** English-only UI, no ads, no IAP, no accounts, no analytics, no blood/gore (enemies burst into brick dust). Designed for 12+.

## Content (M1 + M2 implemented)

| Item | Build | Full G01 target |
|---|---|---|
| Keepers | **6** — Ash Keeper, Brickwright (80), Bell Dancer (160), Glass Monk (240), Tide Bearer (320), Cinder Acolyte (400) | 6 |
| Weapons | **14** — 7 base + 7 evolutions (projectile, orbit, nova, beam, chain, boomerang, radial) | 28 |
| Passives | **6** — Heat, Ash, Stride, Vitality, Grit (−6% damage taken/lvl), Tide (+12% Echo gain/lvl); max 5 | 6 |
| Enemies | **3 lesser + 3 bosses** — Shade, Runner, Brute; Kiln Warden (charge), Hollow Choir (volley), The Watcher (aimed) | done |
| Arenas | **4** — Dead Mound, Brick Kiln, Drowned Gate, Hollow Crown (own palette/props, stat & reward modifiers) | 4 |
| Talent tree | 60 nodes (persistent) | 60 nodes |
| Run length | 8:00 (bosses 2:30 / 5:15 / 7:00; surges 2:00 / 4:00 / 6:00) | 8:00 |
| Modes | Play (arena → Keeper), Daily seed, **Endless Night**, Talents, Settings, How-to-play, first-run onboarding | + more maps/characters |

### Keeper roster

| Keeper | HP | Speed | Power | Area | Magnet | Starter | Shard cost |
|---|---|---|---|---|---|---|---|
| Ash Keeper | 100 | 92 | 1.00× | 1.00× | 38 | Ember Dart | free |
| Brickwright | 130 | 82 | 1.15× | 1.12× | 34 | Brick Burst | 80 |
| Bell Dancer | 92 | 108 | 0.95× | 1.00× | 54 | Ash Ring | 160 |
| Glass Monk | 98 | 86 | 1.05× | 1.05× | 40 | Spark Chain | 240 |
| Tide Bearer | 112 | 88 | 1.00× | 1.10× | 52 | Cinder Axe | 320 |
| Cinder Acolyte | 80 | 112 | 1.22× | 1.00× | 40 | Shard Volley | 400 |

## Project layout

```
project.godot              Godot 4.8 config (GL Compatibility, 360x640 base, portrait, expand)
scenes/Main.tscn           single root Node2D + scripts/main.gd
scripts/dead_mound_data.gd data layer: arenas, characters, 14 weapons/evolutions, 6 passives, 6 enemies/bosses, talents, formulas
scripts/run_state.gd       pure deterministic run simulation (movement, spawns, weapon kinds, boss skills, pickups, upgrades)
scripts/meta_state.gd      persistent meta: shards, talents, unlocked keepers, arena wins/unlocks, best_depth, settings, onboarding, JSON save/load (v3)
scripts/main.gd            UI + input + run loop assembled in code (HUD, menu, arena/keeper select, overlays)
scripts/arena_view.gd      custom-drawn world: four arena themes, boss/shots/chain FX, shake, high-contrast outlines, menu ambience
scripts/capture_shots.gd   deterministic screenshot lane (720x1280, tall, iPad)
assets/heat_haze.gdshader  screen-texture heat-haze distortion for surges / deep layers
tools/gen_assets.py        deterministic 1024px app icon + 7 SFX WAVs + 16s looping night music
tools/make_store_shots.py  composes 6 iPhone + 6 iPad store screenshots from captures
tests/test_rules.gd        598-check rules/data/meta/endless/determinism suite
tests/test_playthrough.gd  146-check real-scene flow (menus, settings, onboarding, arena unlock, drag, pause, level-up, bosses, win/lose, endless bank)
shots/                     15 captured frames at 720x1280 (also shots-tall/, shots-ipad/)
store/shots/               iphone-01..06.png + ipad-01..06.png (1320x2868 / 2064x2752)
.github/workflows/ci.yml   Linux headless import, rules, playthrough, Xvfb captures, store compose
assets/                    generated icon + audio (regenerable)
export_presets.cfg         iOS export preset (bundle com.lixing.deadmound, team 98KA35Y747)
```

Captured frames (`shots/`): `01-menu`, `02-early-run`, `03-level-up`, `04-watcher`, `05-echo-tide`, `06-victory`, `07-talents`, `08-keepers`, `09-how-to`, `10-arena-select`, `11-brick-kiln` (Warden + Choir + Storm Loom/Ruin Wheel), `12-drowned-gate` (Nova Choir), `13-hollow-crown` (Watcher among the columns), `14-settings` (comfort options), `15-endless` (Endless Night deep layer under heat haze with Warden + Choir).

## Test & captures

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64

# rules + meta + endless + determinism (598 checks)
$GODOT --headless --path . -s res://tests/test_rules.gd

# main-scene flow test (146 checks; isolated capture save)
$GODOT --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd -- --capture

# captures -> shots/*.png (720x1280)
xvfb-run -a -s "-screen 0 720x1280x24" $GODOT --path . \
  --rendering-driver opengl3 --audio-driver Dummy \
  -s res://scripts/capture_shots.gd -- --capture

# tall iPhone (1320x2868) and iPad 13" (2064x2752) captures
DEADMOUND_SHOT_DIR=$PWD/shots-tall xvfb-run -a -s "-screen 0 1320x2868x24" $GODOT \
  --path . --resolution 1320x2868 --rendering-driver opengl3 --audio-driver Dummy \
  -s res://scripts/capture_shots.gd -- --capture
DEADMOUND_SHOT_DIR=$PWD/shots-ipad xvfb-run -a -s "-screen 0 2100x2800x24" $GODOT \
  --path . --resolution 2064x2752 --rendering-driver opengl3 --audio-driver Dummy \
  -s res://scripts/capture_shots.gd -- --capture

# regenerate icon + SFX, then compose store screenshots
python3 tools/gen_assets.py
python3 tools/make_store_shots.py shots-tall shots-ipad store/shots
```

## Adaptive layout

`window/stretch/aspect="expand"` with a 360×640 base keeps the UI anchored while the camera
shows more arena:

- **Phone 9:16** → 360×640 logical; camera follows the keeper, clamped to the 720×1280 world.
- **Tall iPhone (~19.5:9)** → 360×782 logical; same HUD anchors, taller camera view.
- **iPad 13" portrait** → 480×640 logical; camera shows wider arena; overlays stay centred at max 332 px.

All gameplay is drawn in code (`arena_view.gd`); only the app icon and SFX are generated files.
Capture/test runs set `--capture` to isolate the save and reset meta for repeatable screenshots.

## Balance notes

Headless kiting-bot sweep (zero talents, 0.05 s steps, greedy upgrade picker that sweeps nearby embers), 5 seeds per Keeper on the arena available to a fresh save: **20/30 runs won overall**, **11/15 (73%) in The Dead Mound** with the three starter Keepers, 9/15 across the three deeper arenas with zero meta progression. Tuning highlights for M1: enemies now settle on a contact ring rather than overlapping the keeper (so orbit weapons connect); Ash Ring/Halo orbit radius tightened to match; base weapons buffed ~10–25%; boss 1 charge slowed to 130 and held on a 5.2 s cadence; Choir HP 480; enemy damage drift softened to `1 + (t/60)·0.03`; level curve `7 + (level−1)·5`; Echo Tide heals 14. The sweep script was temporary and is not committed.

## Status

- **Done (M0):** vertical slice — 3 keepers, 4+4 weapons, 4 passives, Watcher, one arena, 60 talents, daily seed, save v1, 182 rules + 84 flow checks, 9 frames × 3 resolutions.
- **Done (M1):** 6 Keepers, 7 base + 7 evolved weapons (chain, boomerang, radial added), 6 passives (Grit, Tide), 3 bosses with distinct skills and shot patterns, 4 arenas with unlocks/modifiers/own themes, weighted upgrade pool, boss bar naming the active boss, arena-select overlay, save v2, 543 rules + 106 flow checks green, 13 frames × 3 resolutions, 6+6 store shots recomposed.
- **Done (M2):** Endless Night with Deep Layers and shard banking, hit-stop + screen shake + heat-haze shader + 16 s looping night track, persisted Settings (Reduce Motion, High Contrast, Large HUD, Haptics, Sound), first-run onboarding, save v3, **598 rules + 146 flow checks**, 15 frames × 3 resolutions, 6+6 store shots recomposed.
- **Next (Platform):** iOS export lane around the existing export preset (needs a macOS/Xcode runner), ASC app record, metadata, privacy questionnaire, supply (exclude mainland China), TestFlight, review submission.
- **Not started:** iOS archive/build pipeline wiring for this repo (preset is present; no CI export yet), ASC app record.
- **Portfolio context:** LowTide 1.0 (App ID 6848390054) is `WAITING_FOR_REVIEW`; Dead Mound is the next title in the Hidden Ones slate and has not been registered with Apple yet. Pages: https://lm203688.github.io/deadmound/