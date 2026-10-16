# AquaDig — Digging Kittens

A cozy 2D mining game in **Godot 4.7.2 (GDScript, Compatibility renderer)**. Miso the cat dad pilots
the Teakettle, a little yellow submarine with a **round burr drill**. He digs for copper, gold and odd
junk, avoids a territorial crab, and spends what he earns on his family's home. All art is procedural; there are no sprites.

Design spec: [docs/03_AquaDig_Godot4_Game_Design_and_Claude_Implementation_Plan.md](docs/03_AquaDig_Godot4_Game_Design_and_Claude_Implementation_Plan.md)

## Run

Open the folder in Godot 4.7.2 and press Play (main scene `res://scenes/main.tscn`, portrait 540×960).

- Desktop: WASD / arrow keys move and drill (no drilling upward), **E** docks at the surface, **Esc** pauses.
- Touch: left and right arrows sit under the left thumb, up and down under the right thumb.

## Tests

```bash
godot --headless --path . -s res://tests/run_tests.gd
```

745 checks cover world determinism, digging rules, oxygen and rescue, cargo, the one-time treasure,
frame-rate independence, crab cooldown, upgrades, family goals, offline fishing-net math (caps and
clock rollback), save/backup recovery, the humor event chains, pufferfish and eel behavior, the wreck and scrap, the objectives, the daily board (date refresh, clock rollback, single claim), and achievements (unlock once, sync queue).

## What's implemented (phases P0–P6 of the spec)

| Area | Notes |
|---|---|
| Dive | Port of the prototype: 32×4000 world from seed 7241 (same mulberry32 sequence), sand/rock/copper/gold/bedrock, and curio tiles that hold funny junk. Oxygen 100 s, cargo 10, crab chamber, and a 250-shell treasure plus Grandpa's compass. The sim runs at a fixed 60 Hz step. |
| Home | A drawn house that visibly changes for each of the 5 family goals (no deadlines, and a delayed goal only adds a cosmetic line of dialogue). Includes a dialogue player, scrapbook and settings. |
| Economy | Drill, oxygen, cargo and hull upgrades use data-defined curves, capped at level 15 (hull 10). Shells only go to the family through an explicit "Give to Family" button. |
| Idle | Five harbor generators catch fish/crabs, grow kelp and salvage scrap. Six levels each, data-defined unlock requirements, 6 h offline cap, individual or bulk collection. |
| Humor | `data/humor.en.json` holds "while you were in the depths" news at the dock (including gag chains and follow-ups), radio chatter during dives, rescue quips and curio descriptions. Effects only ever give small amounts of shells or cosmetic home props (hamster cage, medal, pager). |
| Creatures (P5) | Pufferfish drift in pockets; get close and they puff up, block the way and hurt on contact, then calm down once you back off. Electric eels guard tunnels: they spark as a warning, then zap anything within about 3 tiles that has a clear line of sight, so hiding behind rock is safe. |
| Wreck & scrap (P5) | The sunken ferry sits around 74 m: wreck planks, scrap metal and a brass bell worth 80 shells, found once. The roof goal now costs 8 scrap. |
| Objectives | 13 one-time objectives in `data/objectives.json`, triggered by game events, with idempotent rewards. They appear in the HUD and the Scrapbook. |
| Harbor Board (P6) | Three optional tasks per local calendar date with small rewards. No streaks; an earlier date (clock set back) never re-rolls the board; each task pays once. |
| Trophies (P6) | 22 local achievements derived from game state, unlocking once and queued in `pending_sync` for a future Play Games adapter (`scripts/platform/platform_achievements.gd`, IDs in `data/play_achievement_ids.json`). |
| Polish (P6) | Procedural music loops for the harbor and the depths (toggle in Settings), floating "+18" pickup text, queued HUD notices, and a heartbeat below 15% oxygen. |
| Lantern Grotto | Below 146 m it goes dark, with a headlight around the sub (canvas shader). Glowing lantern crystals are worth 120 shells. Lantern jellyfish drift and sting (8 s, with a cooldown). The Sonar Ping gadget (350 shells, Q or the PING button) reveals ore and creatures nearby. Comes with new objectives, achievements, story beats and jokes. |
| Lift Bag | A 500-shell gadget: once per dive, below 20 m, press L or the LIFT button to float home and keep your cargo. This removes the long-return-trip tax on deep dives (spec §10). |
| The Deep Quiet | An ancient machine at the bottom (about 268 m). Drill out three hidden pressure valves (226–252 m) and the sealed round door opens. Inside is the Heart of the Sea (1000 shells), with the story finale. |
| Save | Schema v2 `user://save.json`, validated temp write and backup recovery, v1 migration, malformed-field sanitization. Sparse mined tunnels persist; an unfinished dive resumes paused. |

The deeper ocean has chapter floors at rows 600/1200/2000/3000, harder ores, heat, bombs, cable beacons, air canisters and a full store. The bath plug waits near 8 km.

Additional checks: `godot --headless --path . -s res://tests/smoke.gd` loads all scripts and constructs each screen; `tests/benchmark.gd` measures chunks, terrain windows and a heavily mined save.

P7 prep is done: an app icon, boot splash, export presets (Android debug APK and Windows), a Play Games adapter skeleton, and release docs in `docs/`. Not yet: installing export templates, an on-device test, a signed AAB, and the real Play Games plugin. See [docs/ANDROID_RELEASE_CHECKLIST.md](docs/ANDROID_RELEASE_CHECKLIST.md).

## Layout

```
scenes/        main.tscn (switches screens), home.tscn, dive.tscn
scripts/core   game.gd (autoload Game), progress.gd, save_service.gd, content.gd, time_source.gd
scripts/world  world_model.gd          scripts/dive  dive_sim.gd (rules) + views
scripts/home   home_view.gd, home_painter.gd
scripts/story  humor.gd                scripts/audio sfx.gd (autoload Sfx, synthesized)
data/          family_goals.json, dialogue.en.json, humor.en.json
tests/         run_tests.gd
```
