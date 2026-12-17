# The Hidden Ones: Dead Mound

A gothic **survivor-like** vertical slice in **Godot 4.8** for iPhone / iPad. Eight minutes, one arena, auto-firing weapons, a three-choice level-up every level, four evolvable weapon lines, an Echo Tide screen-clear, and one boss: **The Watcher**.

Part of the *Hidden Ones* anthology (G01). Design source: [`../hidden-ones-design.md`](../hidden-ones-design.md).

## Run

1. Install Godot 4.8+ (standard build).
2. Open `project.godot`, or from this folder: `godot --path .`
3. Move by **dragging on the arena** (touch) or **WASD / arrow keys** (desktop). Weapons fire automatically. Esc pauses.

Persistent progress autosaves to `user://dead_mound_save.json`. Test/capture runs with `--capture` use a separate file and never touch a player's save.

## The loop

- **Survive 8:00.** Kill shades, runners and brutes; they drop embers (XP + Echo).
- **Level up → choose 1 of 3** gifts: new weapon, weapon level, passive, heal, or an **evolution**.
- **Evolve:** raise a weapon to Lv 5 and take its partner passive to rank 2. New weapons are only offered at base tier.
  - Ember Dart + Heat → **Sun Lance**
  - Ash Ring + Ash → **Ash Halo**
  - Brick Burst + Stride → **Kiln Quake**
  - Kiln Beam + Heat → **Cinder Crown**
- **Echo Tide:** fill 40 Echo to wipe every lesser enemy, deal 180 to the boss, and heal 10 HP.
- **Surges** hit at 2:00, 4:00 and 6:00 (12 seconds of faster, denser spawns and a ring burst).
- **The Watcher** rises at 7:00. Kill it, or outlast the night to 8:00.
- **Meta:** runs pay shards. Six talent branches × 10 ranks (60 nodes) and two unlockable keepers persist between runs.
- **Daily Night:** same seed for everyone on the same date (`DEADMOUNDYYYY-MM-DD`).
- **Input / inclusivity:** English-only UI, no ads, no IAP, no accounts, no analytics, no blood/gore (enemies burst into brick dust). Designed for 12+.

## Slice content

| Item | Vertical slice (implemented) | Full G01 target |
|---|---|---|
| Keepers | 3 (Ash Keeper, Brickwright, Bell Dancer) | 6 |
| Weapons | 8 (4 base + 4 evolutions) | 28 |
| Passives | 4 (Heat, Ash, Stride, Vitality; max 5) | more |
| Enemies | 3 + 1 boss (Shade, Runner, Brute, The Watcher) | more + 3 bosses |
| Arena | 1 (The Dead Mound, 720×1280 world, 360×640 camera base) | 4 variants |
| Talent tree | 60 nodes (persistent) | 60 nodes |
| Run length | 8:00 (boss 7:00; surges 2:00/4:00/6:00) | 8:00 |
| Modes | Play, Daily seed, Talents, Keepers, How-to-play | + more maps/characters |

## Project layout

```
project.godot              Godot 4.8 config (GL Compatibility, 360x640 base, portrait, expand)
scenes/Main.tscn           single root Node2D + scripts/main.gd
scripts/dead_mound_data.gd data layer: characters, weapons/evolutions, passives, enemies, talents, formulas
scripts/run_state.gd       pure deterministic run simulation (movement, spawns, weapons, pickups, upgrades)
scripts/meta_state.gd      persistent meta: shards, talents, unlocked keepers, JSON save/load
scripts/main.gd            UI + input + run loop assembled in code (HUD, menu, overlays)
scripts/arena_view.gd      custom-drawn arena, entities, FX and menu ambience
scripts/capture_shots.gd   deterministic screenshot lane (720x1280, tall, iPad)
tools/gen_assets.py        deterministic 1024px app icon + 7 procedural SFX WAVs
tools/make_store_shots.py  composes 6 iPhone + 6 iPad store screenshots from captures
tests/test_rules.gd        182-check rules/data/meta/determinism suite
tests/test_playthrough.gd  84-check real-scene flow (menus, drag, pause, level-up, boss, win/lose)
shots/                     9 captured frames at 720x1280 (also shots-tall/, shots-ipad/)
store/shots/               iphone-01..06.png + ipad-01..06.png (1320x2868 / 2064x2752)
.github/workflows/ci.yml   Linux headless import, rules, playthrough, Xvfb captures, store compose
assets/                    generated icon + audio (regenerable)
export_presets.cfg         iOS export preset (bundle com.lixing.deadmound, team 98KA35Y747)
```

## Test & captures

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64

# rules + meta + determinism (182 checks)
$GODOT --headless --path . -s res://tests/test_rules.gd

# main-scene flow test (84 checks; isolated capture save)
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

Headless kiting-bot sweep (3 keepers × 5 seeds, 0.05 s steps, greedy upgrade picker): **12/15 runs
won** at the slice tuning (enemy contact: shade 6, runner 5, brute 12, watcher 16; 6% max-HP heal
per level; +10 HP per Echo Tide). Losses cluster around the 2:00 / 4:00 surges, which is the
intended difficulty spike. The sweep is a sanity check, not a committed test.

## Status

- **Done (slice/M0):** complete 8-minute run loop, 3 keepers, 4 base + 4 evolved weapons, 4 passives,
  3 enemies + Watcher boss, surges, Echo Tide, 60-node talent tree, Daily seed, persistent save,
  procedural icon + SFX, 182 rules checks + 84 flow checks green, 9 frames × 3 resolutions,
  6+6 store screenshots composed and reviewed.
- **Next (M1 → 1.0):** more weapons/evolutions, 2 more keepers, 2 more bosses, arena variants,
  balance pass, heat-haze shader, real-device pass, then App Store Connect setup, TestFlight and review.
- **Not started:** iOS archive/build pipeline wiring for this repo (preset is present; no CI export yet),
  ASC app record, privacy policy / support pages, final store copy.
- **Portfolio context:** LowTide 1.0 (App ID 6848390054) is `WAITING_FOR_REVIEW`; Dead Mound is the
  next title in the Hidden Ones slate and has not been registered with Apple yet.