# M3 pacing estimate

## Result

The planning scenario reaches row 3996 in **25 active hours**, with each floor chapter modeled below **7 hours**. This is a scenario budget, not observed play telemetry or a route simulation. The largest uncertainty is player path choice, mining detours, and safe-return behavior.

Run the estimator:

`C:\Program Files (x86)\Godot\Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/pacing.gd`

## Assumptions and limits

The script reads the current store definitions and calculates the max-upgrade and gadget/supply costs. It mirrors Progress' oxygen and drill-speed formulas. It uses a planning route with 65% solid tiles, a 0.14-second movement cooldown, 0.08-second break cooldown, one oxygen unit drained per second, and a retraced water tunnel for return. The oxygen-range estimate uses Magma drill time and its 1.75× heat drain, without coolant. Creatures, damage, caves, lateral detours, and rescue losses are excluded.

The band time budgets are explicit scenario inputs: 1.5, 2, 4, 5, 6, and 6.5 hours, totaling 25 hours. Each band is checked against a 7-hour bound. The estimator makes those budgets reproducible and reviewable, but does not infer them from a complete procedural route. Treat the total as a playtest target.

Cargo value uses the current ore values and biome probabilities, assuming an 18-slot hold (cargo level 2) filled with ore. Gross shells/hour assumes one full hold sold per active hour. These rates exclude scrap, curios, treasures, and all spending. Scrap is a separate progression resource; it is reserved for upgrades and supplies, with sale at 5 shells per unit only when surplus. The optional stock of 12 bombs, 6 beacons and 6 air cans costs 1,020 shells and 24 scrap. Four floor crossings need at least four bombs.

The floor rows at 600, 1200, 2000, and 3000 are hard travel gates. The return estimate assumes a placed cable beacon; the first route to each beacon must still fit oxygen, and beacons cost 60 shells and 2 scrap each. Economic affordability does not establish that a player can safely reach the next ore band.

## Current curve cost

Maxing all four equipment upgrades costs **291,425 shells** and the script prints the exact scrap requirement. All four gadgets add **4,550 shells**. A full optional supply inventory adds **1,020 shells** and 24 scrap, for **296,995 shells** total. Maxing every upgrade is optional and is not necessary to reach the bottom.

No store curve or ore-value change is proposed from this scenario. The existing early upgrade prices remain intact; the current curve gives a clear total sink, while deeper ore prices increase cargo value substantially.

## Idle income

The roadmap's max-generator estimate is about 170 shells/hour and 18 scrap/hour before storage caps. A full six-hour claim is about 530 shells and 57 scrap. A moderate early harbor with the net, crab catcher, and kelp farm at level 1 has nominal output around 71 shells/hour before caps. Against a scenario early/mid dive rate of about 700 shells/hour, idle supplies roughly 9% of combined income. At deep ore rates its share falls further. The estimate is close to the intended 10–20% range early, so no idle-rate adjustment is recommended.

## Late family goals

Proposed prices for the five floor-linked goals, applied by the main implementation owner:

| Milestone | Price |
|---|---:|
| Family boat after row 600 | 5,000 |
| Pip's workshop after row 1,200 | 12,000 |
| Luma's greenhouse after row 2,000 | 25,000 |
| Community library after row 3,000 | 50,000 |
| Harbor homecoming after row 3,996 | 100,000 |

These are progressive deep-shell sinks. They do not replace bomb, drill-tier, or oxygen requirements.

## Follow-up

Real playtests should replace the scenario time inputs with measured dive length, deepest row, cargo fullness, safe-return rate, supplies consumed, and shells/min by band. Revisit the 25-hour target if chapter bounds fail or early income falls below the modeled progression needs.
