# Porting parity (TypeScript prototype → Godot)

| Prototype rule | Godot | Notes |
|---|---|---|
| 32×150 world, seed 7241, mulberry32 RNG | `WorldModel.generate()` | **Same sequence**: 32-bit `imul` is emulated without overflow, so the base layout matches bit for bit |
| Seabed row 6, surface `y ≤ 4`, start (16,4) | Same constants | |
| Sand 0.24 s, rock 0.78, copper 0.65 (18 shells), gold 1.1 (55), bedrock ∞ | `WorldModel.INFO` | |
| Drill speed `1 + (lvl-1)*1.6`; oxygen `100 + (lvl-1)*65`; cargo `10 + (lvl-1)*8` | `Progress` | |
| Upgrade cost `base * lvl²` (drill 80, oxygen 100, cargo 65), cap 4 | `Progress.upgrade_cost` | Bought at the home Workshop, not at the surface |
| Move cooldown 0.14 s, break cooldown 0.08 s | `DiveSim` | |
| No upward drilling; swim up through water | `DiveSim.update` | |
| Oxygen drains only underwater; refills at the surface | Same | Also paused while the game is paused or backgrounded |
| Rescue at 0 oxygen: lose cargo, keep shells, upgrades and tunnels | `Game.finish_dive` | Animated buoy tow, then the home screen |
| Crab x = 22.5 + sin(phase)*2.8, −15 s oxygen, 2 s cooldown | `DiveSim._update_crab` | Added a claws-up "alert" telegraph |
| Crab chamber 19–26 × 21–25, bedrock floor, treasure (25,24) = 250 once | Same | Treasure also grants Grandpa's compass artifact (tuition goal) |
| Sell at the surface | Auto-sell on **Dock** (button or E/Enter) | Moves the player to the home hub |

## Additions beyond the prototype

Applied with a separate RNG so the base layout stays at parity: curio tiles, scrap, extra gold below row 60, an authored
starter curio, pufferfish pockets, eel tunnels, and the sunken ferry wreck (rows 42–47).
