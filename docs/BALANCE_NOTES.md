# Balance notes (initial tuning, needs playtesting)

All numbers are placeholders from the spec unless noted. Measure shells per minute on real devices before tuning.

| Lever | Value | Where |
|---|---|---|
| Family goals | Lamp 150; computer 950 + 1 discovery; roof 1600 + 8 scrap; tuition 3000 + compass; house 6000 + 8 discoveries | `data/family_goals.json` |
| Fishing net | 1 fish/20 min (15 min upgraded), cap 6 (10 upgraded), 4 h offline cap, 6 shells/fish | `Progress` constants |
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
