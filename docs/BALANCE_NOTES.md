# Balance notes (initial tuning, needs playtesting)

All numbers are placeholders from the spec unless noted. Measure shells per minute on real devices before tuning.

| Lever | Value | Where |
|---|---|---|
| Family goals | Lamp 150; computer 950 + 1 discovery; roof 1600 + 8 scrap; tuition 3000 + compass; house 6000 + 8 discoveries | `data/family_goals.json` |
| Idle Harbor | Five generators, six levels each, 6 h offline cap; see table below | `data/idle.json` |
| Objectives | 10–60 shells each, paid once | `data/objectives.json` |
| Daily board | 10–20 shells per task, 3 per day | `data/dailies.json` |
| Treasure | Crab cache 250; ferry bell 80 | `DiveSim` |
| Humor gifts | 5–15 shells, occasional | `data/humor.en.json` |
| Creature damage | Crab 15 s, eel 12 s, puffer 6 s; 2 s cooldowns | `DiveSim` |

## To measure on device

- [ ] Time to first upgrade and to the lamp goal (target: within the first few dives).
- [ ] Share of income from the net (target 10–20% for a moderately active player).
- [ ] Average dive length for the first 3 dives (target 60–120 s).
- [ ] Frame time: low-end ______ ms, mid-range ______ ms.


## Idle Harbor

| Generator | Base interval | Base capacity | Shells/unit | Scrap/unit | Build shells + scrap | Upgrade base |
|---|---|---|---|---|---|---|
| Fishing Net | 20 min | 6 | 6 | 0 | Free after first sale | 120 |
| Crab Catcher | 30 min | 5 | 14 | 1 per 2, remainder carried | 300 + 5, after lamp | 220 |
| Kelp Farm | 25 min | 8 | 9 | 0 | 450 + 4 | 260 |
| Salvage Magnet | 15 min | 8 | 0 | 1 | 650 + 12, after ferry | 380 |
| Junk Sifter | 40 min | 6 | 4 | 2 | 1500 + 30 | 700 |

At current level L, the next upgrade costs round(base × 1.7^(L−1)) shells and 2L scrap.
Capacity is base + 2(L−1); interval is round(base × 0.85^(L−1)), with a 60 s minimum.
All cap at level 6. Accrual settles at the old rate before an upgrade. Full storage discards extra time;
a clock rollback never grants or repeats production. Income-share analysis follows in M3.


## Desktop performance proxy (2026-10-16)

`tests/benchmark.gd`: all deep chunks generated in **210 ms**; shifting a 540×960 visible terrain
window at rows 250/800/1400/2400/3600 cost **6.36–6.90 ms/frame wall time** over 20 frames each.
This includes headless engine scheduling, so it is not a GPU frame-time result.
Mining a six-tile-wide path down the ocean produced **20,892 sparse modifications** and a
**504,948-byte** indented JSON save. Gates assert <5 s chunk generation and <2 MB save.
Phone frame times remain unmeasured until an authorized device is available.
