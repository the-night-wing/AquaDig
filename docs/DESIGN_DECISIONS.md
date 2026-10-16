# Design decisions

Defaults chosen where the spec (`03_…Implementation_Plan.md`) left a choice open, plus the product owner's later direction.

| Topic | Decision | Why |
|---|---|---|
| Project location | Godot project at the **repo root**; the web prototype was removed by the owner | Owner reset the repo to the Godot port |
| Orientation | **Portrait** 540×960, `canvas_items` stretch, `expand` aspect | Descending is the core fantasy (spec §7 recommendation) |
| Drill | **Round burr drill** that spins, with rounded knobs, never a pointed chisel | Owner requirement |
| Art | Procedural `_draw()` only, with no sprites or audio files. Sound and music are synthesized at startup | Owner requirement / spec §15 |
| Tone | Cozy with humor turned up. The "while you were in the depths" news includes the owner's pregnancy gags, written as misunderstandings (Nori misspeaks; the punchline is a pager, a fish pie or 11 hamsters) | Owner direction; keeps it light and never at a child's expense |
| Humor effects | News gives only small shell gifts or cosmetic flags (hamster cage, medal, pager) and never takes anything away | Spec §4: no penalties or guilt |
| Tile rendering | Chunk-free custom `_draw` of the visible window only, redrawn when the camera's tile window or a tile changes | Simple and cheap; spec §16 allows either approach |
| Simulation | `DiveSim` is pure rules at a fixed 60 Hz step; views only read state and drain events | Frame-rate independence and testability |
| Dock flow | Selling happens automatically on docking, with a summary; family spending is always an explicit "Give to Family" | Spec §4 rule 4 |
| Mid-dive save | Resume the same dive, **paused** | Spec §16 recommendation |
| Backgrounding | Pause on Android pause / Back / focus loss (focus loss only on mobile; desktop alt-tab doesn't pause) | Prevents oxygen loss off-screen without annoying desktop users |
| Story time | Milestones only, with no calendar days. The daily board uses the real local date and is fully optional | Spec §5 |
| Roof requirement | 1600 shells + **8 scrap** from the sunken ferry and old shipping lanes | Spec chapter table |
| Scrap | Banked building/upgrade material; explicit sale for 5 shells in the Store | Spec: "roof/workshop materials" |
| Creatures | Pufferfish: proximity → telegraphed inflate → blocks a 3×3 area and pricks with a cooldown → deflates once left alone. Eel: rest → spark telegraph → zap within 3.2 tiles **only with line of sight** | Distinct counterplay per spec §8 (wait/route around; hide behind rock) |
| Objectives / dailies / achievements | All fed by one `Game.game_event()` router. Achievements are derived from state and lifetime counters | Spec §11–12 idempotency |
| Monetization | None | Spec §18: only after fun and retention are validated |

| Ocean depth | 32×4000 tiles, about 8 km; deterministic 64-row chunks with sparse saved overrides | Owner requested near-endless but finite exploration |
| Chapter floors | Bedrock rows 600/1200/2000/3000 break with bombs; side walls and machine walls remain protected | Owner request; long-term chapter gates |
| Deep travel | Cable beacons and Winch provide safe return and next-dive starting points; Lift Bag and air canisters remain optional | Makes multi-hour descent achievable without repeating the whole journey |
| Idle Harbor | Five generators rather than the spec's one net, six upgrades, capped 6 h accrual | Owner requested idle nets/catchers that catch scrap |
| Harbor unlocks | Data requirements: first sale for net, lamp for Crab Catcher, ferry discovery for Magnet | Progression gates are shared between UI and domain rules |
| Save compatibility | One migration per schema step; sanitize partial data, reject future schemas, never back up a corrupt primary | Avoid lost catches, unsafe typed-array loops and destroyed backups |
| Calendar direction | Optional dated family events with small rewards, never penalties or required attendance | Owner selected this design on 2026-10-16 |
