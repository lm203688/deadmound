# The Hidden Ones: Dead Mound — One-Page GDD (v0.1, vertical slice)

**Pitch:** The Dead Mound was not burned by war — a silent pulse erased a whole city in one breath, and the embers remember. Hold the mound for eight minutes, chain echoes into a clearing tide, evolve four lines of fire, and face the Watcher before dawn.

**Series:** G01 of the second *Hidden Ones* slate (source hook: Mohenjo-daro / "the mound of the dead" as a failed resonance ignition). Companion to *Hidden Ones: Low Tide* (App ID 6848390054).

**Platform & business:** iPhone + iPad (portrait), Godot 4.8 (GL Compatibility), English-only UI, premium one-time purchase (price TBD; portfolio default $2.99–$3.99), no ads / IAP / accounts / analytics. Offline. Planned App Store availability: all territories except mainland China. Base 360×640, world 720×1280, nearest filtering.

## Core loop (30 seconds to fun)
1. **Move only.** Drag anywhere on the arena (touch) or WASD / arrows (desktop). All weapons fire automatically at the nearest echo.
2. **Collect embers** dropped by fallen enemies (magnet radius ~38 px). Embers fill the level bar and the 40-point Echo meter.
3. **Level up → choose 1 of 3.** Gifts: new weapon, weapon level (to Lv 5), passive rank, heal (fallback), or an evolution.
4. **Evolve:** base weapon Lv 5 + its partner passive at rank 2 → evolved weapon replaces it in the slot. Evolved weapons are never offered raw.
5. **Echo Tide:** at 40 Echo, wipe every non-boss enemy, deal 180 to the Watcher, heal 10 HP.
6. **Survive.** Surges at 2:00, 4:00, 6:00 (12 s density spike + ring burst). Watcher spawns at 7:00; kill it or reach 8:00.
7. **Meta:** shards from every run fund 6 talent branches × 10 ranks (60 nodes) and unlock two extra keepers. Daily Night replays a date-seeded run.

## Slice content (implemented)
| System | Content |
|---|---|
| Keepers | **Ash Keeper** (HP 100, speed 92, 1.00× dmg, 1.00× area, magnet 38; Ember Dart) · **Brickwright** (130 / 82 / 1.15× / 1.12× / 34; Brick Burst; 80 shards) · **Bell Dancer** (85 / 108 / 0.95× / 1.00× / 54; Ash Ring; 160 shards) |
| Weapons | Projectile **Ember Dart** → **Sun Lance** (3 lances, pierce 3, blast 24); Orbit **Ash Ring** → **Ash Halo** (5 orbs, 26 dmg); Nova **Brick Burst** → **Kiln Quake** (86 radius, 42 dmg); Beam **Kiln Beam** → **Cinder Crown** (380 length, 58 dmg). Base weapons scale 5 levels; max 5 weapon slots. |
| Passives | Heat (+12% dmg/lvl), Ash (+10% area/lvl), Stride (+6% speed, +14 pickup/lvl), Vitality (+18 max HP, heal 18/lvl). Max rank 5. |
| Enemies | Shade (14 HP, 34 spd, 6 dmg), Runner (9 HP, 58 spd, 5 dmg), Brute (60 HP, 24 spd, 12 dmg, 3 XP/3 Echo), **The Watcher** boss (900 HP, 26 spd, 16 dmg, 20 XP/10 Echo). HP scales with time: `1 + (t/60)·0.13 + (t/120)^1.35·0.05`; damage `1 + (t/60)·0.04`. |
| Run structure | 8:00 total. Spawn interval 1.35→0.32 s; 2× spawns after 4:00; surge = ×0.45 interval +4 extra per tick + 16–24 ring burst. Max 220 enemies alive. |
| Level curve | Threshold `8 + (level−1)·6` resonance; +6% max HP heal per level. |
| Echo Tide | 40 Echo → full-screen wipe of non-bosses (counts as kills, no drops), −180 boss HP, +10 HP, 0.6 s ring FX. |
| Talents | Might +4% dmg, Haste +2% speed, Reach +4% area, Vigor +6 max HP, Pull +5 pickup, Fortune +5% shards per rank. Cost `10 + rank·8 + (rank/3)·6`; 10 ranks each. |
| Meta save | `user://dead_mound_save.json` v1: shards, talent ranks, unlocked keepers, runs, victories, best time/kills, last keeper. Invalid data clamped on load. |
| Modes | Title, Play (keeper select), Daily Night (date seed), Echo Talents, How to Play, Pause, Level-up, Result. |
| Session | 8 minutes per run; 3–5 runs to unlock first keeper and see evolutions. |

## Controls & UX
- Touch drag anywhere in the arena creates a floating virtual stick (dead zone ~7 px, full throttle at 42 px). Desktop: WASD / arrows. Esc pauses; 1/2/3 pick level-up cards.
- HUD: HP bar, Echo meter, timer, level, kills, weapon list (★ marks evolved), passive list, boss bar, toast line.
- Mobile-first thumb reach: pause top-right, pause menu has Resume / Restart / Abandon. No mid-run menus except pause.
- Accessibility: large readable type at base sizes; enemy silhouettes distinct by shape (hooded shade, lean runner, square brute, many-eyed Watcher) as well as colour; hurt flash + low-HP red vignette. No flashing above ~3 Hz. Reduce-motion and color-blind audit are backlog items.

## Narrative frame
- **World:** a buried brick city under an ash mound; after dark the mound "breathes" and the burned residents rise as silhouettes.
- **Player:** a Keeper carrying an ember lantern (Ash Keeper), a kiln-brick shield (Brickwright), or a bronze bell (Bell Dancer).
- **Truth beats (later chapters):** the city was not destroyed by an enemy; its own resonance engine was fired once to hold "the hidden ones" below, and the Watcher is what remains of the keeper who turned the key. Every night you repeat the ignition and hold the door.
- **Tone:** gothic, warm embers against cold ash; no gore — defeated enemies burst into brick dust and embers. Designed for 12+.

## Art & audio direction
- **Palette:** void `#0a080c`, ash ground `#141118`, brick `#4a2f2c`, ember `#ff8a3d` / hot `#ffc06a`, cream `#f2e6cf`, teal `#74d6c4` (echo/tide), danger `#e2483d`, Watcher violet `#3c2a4d`.
- **Art:** all gameplay is drawn in code with Godot canvas primitives (`arena_view.gd`) at crisp nearest-neighbour 2× on the 720×1280 capture lane: layered ash tiles, deterministic cracks, tombstone props, brick border, warm player light, glowing arms, silhouettes with glowing eyes. Icon is a generated 1024² emblem (mound + stone arch + Watcher eye, `tools/gen_assets.py`).
- **VFX:** nova/blast/surge/echo-tide rings, beam glow lines, death dust puffs, low-HP edge pulse, surge red tint, drifting menu embers.
- **Audio (slice):** 7 procedural SFX (`hit`, `pickup`, `levelup`, `echo`, `hurt`, `boss`, `victory`) synthesized in Python; no licensed assets. Sound toggle mutes Master bus. Full soundtrack target: industrial drums + tabla + low drone that accelerates with kill density, bell theme on boss (not in slice).

## Technical architecture
- **Engine:** Godot 4.8, GL Compatibility, `canvas_items` stretch, `expand` aspect, portrait. Base 360×640, window override 720×1280.
- **Data layer (`dead_mound_data.gd`):** constants, palette, characters, weapons (levels resolved by `weapon_at_level`), passives, enemies, talent table, growth/spawn formulas, FNV-1a seed hash + daily seed.
- **Rules layer (`run_state.gd`):** pure `RefCounted`, seeded `RandomNumberGenerator`, fixed `step(dt, move_dir)`; no engine nodes. Spawning, weapon firing (projectile/orbit/nova/beam), collisions, pickups, level thresholds, 3-choice roll + apply, evolutions, surges, boss, Echo Tide, end-of-run shard formula, event queue. All randomness flows through one RNG in deterministic order.
- **Meta layer (`meta_state.gd`):** shards, talents, unlocks, bests, JSON save/load with clamping, bonuses for run start.
- **Presentation (`main.gd` + `arena_view.gd`):** main builds HUD/menu/overlays in code, owns mode state machine (`menu / playing / levelup / paused / result / characters / talents / howto`), input and audio; arena draws camera-clamped world + entities + FX + menu backdrop.
- **Engine config gotcha:** `project.godot` reads `window/size/window_width_override` etc.; tests run headless with `-s`.
- **Tests:** `tests/test_rules.gd` — 182 checks: data integrity, 60 talent nodes, daily seed determinism, movement/clamping, spawning, damage/drop/pickup, contact damage, level-up + multi-level choice queue, apply/validate, heal, echo clear + boss chunk, surge schedule, evolution, passives, boss spawn/kill/victory, defeat, 8-minute buffed timeline, seeded determinism + divergence, meta buy/unlock/caps/forged save/reset. `tests/test_playthrough.gd` — 84 checks driving the real `Main.tscn`: boot state, sound toggle, how-to + Esc, keeper select → run start, touch drag move/stop, live simulation, forced level-up via pickup + key 1, pause freeze/resume, boss spawn → kill → result, single-record guard, run-again, defeat, talents purchase, keeper unlock/insufficient, talent bonus applied, daily seed, pause abandon, resize hook.
- **Capture & CI:** `scripts/capture_shots.gd` drives deterministic states (menu, early run, level-up, evolved build vs Watcher, Echo Tide, victory, talents, keepers, how-to) at 720×1280, 1320×2868 and 2064×2752; `.github/workflows/ci.yml` downloads Godot 4.8, imports, runs both suites, captures all three canvases under Xvfb, composes store shots, uploads artifacts.
- **iOS export preset:** `export_presets.cfg` (bundle `com.lixing.deadmound`, team `98KA35Y747`, v1.0 build 1, min iOS 16.0, export-project-only). Archive/upload pipeline not wired yet.

## Tuning & validation
- Headless kiting-bot sweep (3 keepers × 5 seeds): 12/15 wins after tuning (initial pass was 2/15; changes: contact damage reduced to 6/5/12/16, contact cooldown 0.8→0.85 s, +6% max-HP heal on level-up, +10 HP on Echo Tide). Deaths cluster at 2:00 and 4:00 surges.
- Full 8-minute buffed run test verifies spawned timeline without null errors; boss typically dies ~438–451 s with an evolved 4-weapon build (4–5 s into the boss phase).

## Roadmap (slice → 1.0)
1. **M1 content:** add 2 keepers, 2 base weapons + evolutions (target 12+ weapons for premium price), 2 bosses, 2 arena variants (brick kiln / river gate), post-8:00 endless mode.
2. **Feel/polish:** hit-stop + screen shake (off under reduced motion), heat-haze shader on surge, dynamic drum/drone music track, weapon evolution banners, first-run onboarding card.
3. **Accessibility/settings:** reduce-motion, high-contrast silhouette toggle, larger HUD scale, haptics; persistent sound toggle; resume-mid-run? (decide).
4. **Platform:** iOS export lane → Simulator screenshots → real-device pass → ASC app record, metadata, privacy questionnaire, supply (exclude mainland China), TestFlight internal, review submission.
5. **Portfolio ops:** GitHub Pages landing + privacy + support, 6 iPhone + 6 iPad store shots (already composed for the slice), daily seed validation.