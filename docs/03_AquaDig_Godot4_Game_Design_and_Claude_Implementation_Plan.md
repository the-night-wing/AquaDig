# AquaDig / Digging Kittens
## Game Design Document + Godot 4 Implementation Plan for Claude

**Status:** Proposed design, ready for phased implementation  
**Date:** 2026-10-15  
**Primary platform:** Android; Windows/Linux/macOS desktop and possible Steam release later  
**Engine decision:** Port to Godot 4, GDScript, 2D, Compatibility renderer as the initial low-end Android baseline  
**Existing reference:** https://github.com/the-night-wing/AquaDig  
**Working title:** Digging Kittens (AquaDig is the project/repository name)  
**Tone:** Cozy, wholesome, gently comedic, with occasional sincere emotional stakes  
**Core split:** Primarily active mining/exploration, with a SMALL supporting idle economy

> IMPORTANT FOR CLAUDE: This is an implementation specification, not a request to implement the entire document in one giant change. Read the repository and this plan, implement one phase at a time, run tests, record what is complete, and preserve the current playable web prototype. Every number marked **initial tuning** is provisional and may be changed after device testing. Do not silently turn open design possibilities into mandatory MVP features.

---

# 1. Executive vision

## One-sentence pitch

A hardworking cat dad pilots a battered submarine into a mysterious ocean, mines treasure, befriends or outsmarts sea creatures, and gradually builds a better life for his family back in a cozy harbor town.

## Player fantasy

- You are **Miso**, a small cat dad with a huge responsibility and a submarine that sounds like a kettle.
- Your daughter dreams of a computer for school, a sturdier home, and eventually studying something bigger than the little harbor can offer.
- Every dive is a calculated risk: how far can you explore before oxygen, cargo, terrain, or territorial wildlife force you home?
- Every worthwhile discovery changes the household: a repaired roof, a desk lamp, a computer, a brighter room, a celebration at the dinner table.
- Your family is not a punishment mechanic. Progress is earned through care and persistence, not guilt.

## Pillars (in priority order)

1. **Digging must feel good.** Clear feedback, satisfying block breakage, valuable reveals, and upgrades that noticeably increase capability.
2. **Active dives matter.** Exploration finds rare items, secrets, maps, and progression gates that idle income cannot obtain.
3. **Family gives money emotional meaning.** Spending choices visibly affect the home and unlock dialogue, rather than only changing numbers.
4. **Cozy pressure, never stressful deadlines.** Oxygen creates tension during a dive; the home story should not punish a real-life absence.
5. **Short-session friendly.** Early runs can be 60-120 seconds; later dives expand naturally. Returning to base should be easy to understand.
6. **Readable 2D, performant on mid/low-end Android.** Procedural art is acceptable; no external sprite-sheet dependency.
7. **Optional monetization only after a good core game exists.** No forced ads in active exploration.

## Explicit non-goals for first playable MVP

- No 3D rendering, multiplayer, online account system, competitive PvP, complex crafting tree, full walkable town, dialogue AI, endless procedural universe, manual sprite creation pipeline, dozens of equipment slots, extensive combat, real-time bill deadlines, or subscription paywall.
- No requirement to install AdMob or Google Play Games Services before an Android debug build works.
- No requirement to use a backend for offline fishing or local progression.

---

# 2. What already exists in the source repository

Current repository at the time of design review is **Vite + TypeScript + native HTML5 Canvas 2D**, NOT Three.js. It has no runtime Three.js/game-engine dependency.

| Existing file | Existing responsibility | Required Godot equivalent |
|---|---|---|
| `src/game.ts` | 32 x 150 deterministic tile grid, movement/digging, ore, oxygen, cargo, upgrades, crab, treasure | `WorldModel`, `DiveSimulation`, `PlayerSub`, `UpgradeService`, `CreatureSystem` |
| `src/render.ts` | Programmatic shapes for sub/kitten/terrain/crab, water, particles, camera | Godot `Node2D`/`CanvasItem` drawing, camera, cached terrain chunks, `CPUParticles2D` initially |
| `src/main.ts` | Input, UI, pause, browser lifecycle, audio, event loop | Godot scenes, `InputMap`, signals, pause/lifecycle, audio manager |
| `src/style.css` | Responsive browser HUD and shop | Godot `Control` UI, anchors, containers, safe-area layout |
| `tests/game.test.ts` | Simulation regression tests | Godot GDScript tests covering parity and new economy |
| `README.md` | Run instructions and prototype limits | Update root README with web/Godot instructions; keep legacy instructions |

**Existing mechanics to preserve in the first port:**

- World dimensions: 32 wide x 150 high; deterministic seed `7241` as an example.
- Grid movement, digging left/right/down, **no digging upward**, but swimming upward through cleared space.
- Materials: water, sand, rock, copper, gold, bedrock. Bedrock is unbreakable.
- Starting oxygen: 100 seconds; starting cargo: 10 items; starting drill level: 1.
- Copper sells for 18 shells; gold sells for 55 shells.
- Existing drill / oxygen / cargo upgrades, capped at level 4 in prototype.
- Sell and upgrade while docked; drowning is avoided by a rescue buoy; banked money and upgrades persist, unbanked cargo is lost, excavated tunnels remain.
- Territorial crab near (approx.) x 21-25, y 24; dangerous treasure worth 250 shells once.
- Pause, touch buttons, deterministic generation, camera following player, underwater effects.

**Known missing production foundations:** no persistent saves, no real offline income, no story/home, no native exports/SDK integrations, limited replay content, one creature, mostly demo-scale economy.

**Migration rule:** Leave the web prototype working and implement in a new `/godot` directory. Do not delete or overwrite the original TypeScript app. Use the web version as a behavioral/visual reference and optional benchmark.

---

# 3. World, characters, lore, and tone

## Setting

The sleepy coastal cat town of **Shellhaven** sits above an enormous, unexplored seabed. Most residents fish, repair boats, and sell increasingly suspicious seafood. Below the harbor lie copper seams, old shipping lanes, shipwrecks, glowing caverns, and creatures that would rather be left alone.

An old family submarine named **The Teakettle** used to belong to Miso's grandfather. It is patched, tiny, surprisingly reliable, and equipped with an oversized drill. Miso repairs it when the family needs extra income. Nobody expects the kitten at the wheel to venture beyond the safe shallows.

The family does not face a cartoonishly cruel landlord or imminent homelessness. The emotional hook is practical: Miso wants to make life easier and give his daughter opportunities he never had.

## Principal cast (working names; keep data-driven)

| Character | Role | Personality / utility |
|---|---|---|
| **Miso** | Player; father | Caring, determined, somewhat clumsy, overly optimistic about improvised repairs |
| **Pip** | Daughter | Curious about technology, science, marine creatures; future computer recipient |
| **Luma** | Partner/mother | Clever household organizer; manages a small craft stall; delivers grounded comic lines and supportive advice |
| **Old Brine** | Harbor mechanic | Retired sailor cat; teaches upgrades and sells parts; complains affectionately about Miso's engineering |
| **Nori** | Fishing neighbor | Introduces passive nets and crab traps; can share fishing recipes/quirky rumors |
| **The Reef Guardian** | Territorial sea creature | Not evil: protects a nesting place and rare cache, leading to a discovery/avoidance puzzle |

Names are provisional, and the UI should pull character names from localization data rather than hard-code them into logic.

## Tonal rules

- 70% cozy and warmly funny, 20% curious/adventurous, 10% earnest emotional beats (not rigid quotas).
- Comedy comes from Miso's overconfidence, strange ocean discoveries, cat behavior, and small-town jokes.
- Story stakes are grounded: bills, school projects, a leaky roof, a broken radio. Avoid distressing failure screens.
- Creatures are territorial, hungry, or curious, not intrinsically evil; combat can be mostly nonlethal (stun, repel, lure, dodge).
- No dark tragedy, abandonment, death of family members, real-money-gated story resolutions, or manipulative guilt when players leave the game.

## Example scene snippets (draft copy)

**First repaired sub**  
Pip: "Does it actually go underwater?"  
Miso: "Of course. Getting it back up is the interesting part."  
Luma: "Please make the interesting part happen every time."

**Computer milestone**  
Pip: "It has enough memory to run my school project!"  
Miso: "Then it has more memory than your father."  
Pip: "You still remember where the sea is."  
Miso: "Most mornings."

**Missed aspirational target / delayed upgrade**  
Pip: "It's okay, Dad. I can finish the project at the library this week."  
Miso: "I know. But I have an idea."  
Luma: "That sentence has historically cost us three propellers."

---

# 4. Narrative progression: family goals rather than harsh deadlines

## Chosen design decision

**Story milestones have no hard real-time deadlines and no permanent failure.** Missing a personally planned goal can trigger an alternate conversation or recovery task, but cannot destroy the family, lock out the story, or require starting over.

A family purchase is a **visible accomplishment**, not a debt meter ticking down in the background.

## Proposed chapters (initial tuning only)

| Chapter | Home goal | Indicative requirement | Unlock / narrative reward |
|---|---|---|---|
| Prologue: First Paycheck | Get The Teakettle seaworthy | First copper haul / first sale | Father comes home; family introduction; basic upgrades |
| 1. A Little Light | Repair Pip's study lamp and schoolbag | 150 shells | New room details; Pip talks about her school project |
| 2. Lines and Letters | Buy a modest second-hand computer | 950 shells + one surfaced discovery | Visible computer on desk, Pip's new animations, school dialogue |
| 3. Rainy Tuesdays | Repair the leaky roof | 1,600 shells + 8 scrap | Roof and room improve; new photo in family album |
| 4. The Deep Scholarship | Fund Pip's future learning course/tuition | 3,000 shells + a rare artifact | Emotional family dinner scene; deeper expedition route |
| 5. A Home for Tomorrow | Upgrade the small house/workshop | 6,000 shells + rare blueprint | New harbor visuals, new home vignette, soft story ending |

**Balance note:** These are prototype scale placeholders, not promises of reasonable time-to-complete. Tune after measuring shells/minute and the value of player-chosen upgrades. Chapter 2 must not be priced to require dozens of repetitive early dives.

## Family goal rules

1. Each major family milestone has a visible cost, short description, progress indicator, and optional material requirement.
2. Goals unlock sequentially for the main story; optional home decorations may be purchased independently.
3. Player can save toward a family goal or buy gameplay upgrades. Neither choice is labeled wrong.
4. When affordable, a family goal requires a deliberate **Give to Family** button; do not automatically spend earned money.
5. Completing a milestone changes at least one visible element in the home and plays a brief scene.
6. Story conversations should be skippable and replayable in a scrapbook/journal.
7. If a player delays a goal, optional dialogue may acknowledge the wait, but the goal never expires and there is no resource penalty.
8. A missed *self-selected plan* may show a kind recovery beat (for example, Pip uses the library computer). This is **narrative variation**, not a failing state.
9. Add a settings option to reduce/skip story dialogues for players mostly interested in mining.

## Make story consequences concrete without hard deadlines

Use narrative states, not punishment timers:

- `NOT_DISCOVERED`: goal not yet known.
- `ACTIVE`: visible goal, progress accumulating.
- `READY`: cost met; player can purchase/complete.
- `DELAYED_VARIANT_SEEN`: an optional alternative dialogue was shown after several meaningful harbor visits or when the next appropriate story beat fires.
- `COMPLETED`: upgrade and celebration persist forever.

The `DELAYED_VARIANT_SEEN` state is cosmetic. It must never lower family happiness, deduct shells, expire a goal, or prevent completion. Do not add a numerical family stress/happiness bar in MVP.

---

# 5. The calendar question: decouple time from expeditions

## Rejected approaches

- **One expedition = one in-game day:** unsuitable because early trips are short and cargo is small; encourages absurd passage of time.
- **Bills due after N real days:** punishes players who do not log in; contradicts cozy design.
- **Required daily streaks:** pressures players and clashes with the game's family-centered theme.

## Recommended solution: three different concepts

### A. Story journal: progression by milestones, not clock time (MVP)

Use a visual **Family Calendar / Scrapbook** that stores important moments, e.g. "The first haul," "Pip's new lamp," "The computer arrived," "A crab in the rocks." Date labels can be **Chapter 1 / Memory 3** or season-themed notes, not simulated elapsed days.

Story progression occurs when gameplay/event conditions are satisfied. Multiple short dives can happen before a new journal entry. This is the only story-time system required for MVP.

### B. Optional real-world daily objectives (post-core MVP)

Three lightweight optional tasks rotate once per **local calendar date**. Example: "Break 20 rock tiles," "Catch 2 fish," "Finish one dive with at least 20% oxygen." Tasks are not required to see the family story and have no punishment if skipped.

- Refresh at local calendar-date change on app launch/resume (not once per dive).
- Persist task date + progress + claimed status. One reward per task per date.
- Use timezone-aware logic and guard against accidental repeat claims on clock changes.
- Treat offline/system clocks as untrusted for high-value rewards; keep rewards small and cap them.
- No mandatory streak bonuses. At most, optional non-punitive weekly collections such as collecting any four stamps in a week.

### C. Cosmetic day/night cycle (optional later)

The harbor can gradually change lighting after roughly **10-15 minutes of active play**, or between completed story scenes. This has no economy/deadline effect. It is not the authoritative daily objective clock.

**Implementation decision:** Build A in the story MVP. Add B after basic gameplay and saves. Do not implement C until a real player test indicates it adds value.

---

# 6. Main game loop

## Active dive loop

1. At the family home / harbor, view family goal, upgrades and optional fishing-net collection.
2. Buy an upgrade or choose a small expedition objective.
3. Launch the submarine into the current depth region.
4. Drill left/right/down; navigate open tunnels to return upward.
5. Gather ore; discover hidden chambers, wrecks, and creature nests.
6. Manage oxygen, cargo and risk. Decide whether to push deeper or retreat.
7. Return to harbor; sell resources; unlock story, upgrades and discoveries.
8. Make visible progress toward the next family purchase.

## Session expectations (hypotheses for playtesting)

- First 3 dives: 60-120 seconds each; learning and early rewards.
- Early game: 2-4 minutes as upgrades expand oxygen/cargo.
- Later game: 3-6 minute purposeful dives, potentially longer with chosen equipment.
- Goal: the player should encounter a meaningful new choice/discovery within the first 5 minutes, not just hold Down on identical rock.
- Must support pausing/resuming and short interruptions on mobile.

## Run ending

- **Return safely:** keep all ore, sell at dock, record stats.
- **Rescue after oxygen depletion:** no death. Lose unbanked ordinary cargo; banked currency, upgrades, opened tunnels and completed objectives persist. Potentially keep story-critical discoveries to avoid soft locks.
- **Enemy encounter:** enemies primarily drain oxygen/damage hull; a dedicated hull mechanic can be introduced later. Never create an unavoidable game-over spiral.

## Combat/avoidance

Initial progression emphasizes scouting and terrain use, not a shoot-'em-up. A crab might block a treasure corridor; player can drill around it, wait for patrol, use a decoy, or later unlock a limited nonlethal stun pulse. Creature territories should generate risk/reward decisions.

---

# 7. Diving mechanics and world design

## Terrain and minerals

Start with legacy behaviors and progressively add depth-based differentiation.

| Terrain / resource | Behavior | Gameplay role | MVP? |
|---|---|---|---|
| Water | Free movement | Navigation and oxygen consumption | Yes |
| Sand | Easy drill | Onboarding and shortcuts | Yes |
| Rock | Slower drill | Baseline mining resistance | Yes |
| Copper | Common saleable ore | Early income / upgrades | Yes |
| Gold | Valuable, slower to drill | Reward for deeper risk | Yes |
| Bedrock | Impassable | Navigation puzzles / level bounds | Yes |
| Scrap metal | Salvage from wrecks | Roof/workshop materials; low sale value | Next content pass |
| Iron | Middle-tier ore | Better equipment materials | Later |
| Crystal | Deep, rare deposit | Special module / story gate | Later |
| Glowing coral / fossils | Decorative/collectible | Exploration and family scrapbook | Later |

Resources must serve different purposes; avoid adding six differently colored ores that are just currency.

## Depth regions

| Region | Mood | Primary content | New hazard/lesson |
|---|---|---|---|
| Shallows (starting area) | Bright, safe, inviting | Sand, copper, tiny fish, first upgrades | Movement, oxygen, returning to harbor |
| Copper Gardens | Kelp and rocky tunnels | Copper seams, gold pockets, territorial crab | Route planning, detours, risk/reward |
| Old Shipping Lanes | Rusty wrecks, scrap | Shipwreck compartments, keys, scrap | Narrow passages, oxygen economy |
| The Lantern Grotto | Bioluminescent caves | Crystals, unknown artifacts, gentle mysteries | Darkness and navigation |
| Deep Quiet (later) | Strange deep ocean | Significant discovery, ancient machinery | Boss-like environmental puzzle |

Implement the first two regions initially. Further areas should be designed as content packs, not required for MVP.

## Map persistence and generation

- Store `world_seed` and sparse modified-tile overrides or chunk diffs, NOT a separate Node per tile.
- Preserve excavated tunnels between expeditions, matching the reference prototype.
- Future regions may use stable region-specific seeds and generated chambers.
- Place critical story items in accessible authored positions with procedural decoration around them.
- Do not regenerate collected treasure because a chunk unloads/reloads.
- Include safeguards that the starting route is navigable and at least one starter copper vein exists.

## Controls

- Android: on-screen directional pad (or test a virtual stick), large enough for reliable thumb interaction; drilling works by holding a direction.
- Desktop: WASD and arrow keys; Escape to pause; optional gamepad mapping later.
- No accidental control activation when tapping HUD.
- Place control layout in settings only after testing one good default.
- Camera should favor vertical visibility while descending, with readable near-field tiles and clear upward return paths.

## Orientation recommendation to validate early

**Propose portrait-first on Android**, because descending is the primary fantasy and portrait supports a vertical view. This is a hypothesis, not a finalized art direction. During the technical prototype, compare portrait (9:16) and landscape (16:9) on a real phone. Choose one orientation before completing the HUD. Desktop may use a separately responsive layout or letterbox. Do not support both orientations in MVP unless test results justify the extra UI complexity.

---

# 8. Creature and enemy system

Enemies should be **distinct behavioral challenges**, not simply more health.

| Creature | Depth | Behavior | Player counterplay | Priority |
|---|---|---|---|---|
| Territorial Crab | Copper Gardens | Patrols a protected chamber; contact costs oxygen | Wait, route around, bait away | Existing / port first |
| Curious Pufferfish | Shallows | Inflates and blocks a narrow passage when disturbed | Back away, wait, take alternate path | First new enemy |
| Electric Eel | Mid-depth | Periodic electrical pulse with telegraph | Hide behind rock, time crossing | First new enemy |
| Burrowing Sand Worm | Shipping Lanes | Disturbs tiles / approaches vibration | Pause drill, change route | Later |
| Giant Hermit Crab | Mid-depth | Mobile shell/temporary obstacle | Use terrain, stun pulse, lure | Later elite |
| Lantern Jellyfish | Grotto | Floating contact zone; slowly drifts | Observe drift, use sonar | Later |
| Salvage Octopus | Wreck | Guards useful parts, steals loose scrap if approached | Decoy, diversion, optional puzzle | Later |
| Reef Guardian | Special encounter | Protects an artifact/nesting site | Multi-path nonlethal encounter | Optional chapter boss |

## Enemy system requirements

- Behavior modeled as state machines: IDLE/PATROL/ALERT/ATTACK/COOLDOWN/RETURN, as applicable.
- Show telegraphs for damaging behavior; collision should not feel random.
- Spawn only when region is unlocked; no forced enemy wave timers.
- Offscreen creatures should use simplified updates, not full costly pathfinding.
- Use grid-aware path decisions or limited waypoint graphs. Avoid generalized expensive full-world A* every frame.
- Damage cooldown and feedback so one overlap does not instantly remove all oxygen.
- Defeating/repelling creatures should be nonlethal, and most encounters avoidable.

## Combat progression (after exploration works)

- **Sonar Ping:** briefly reveals caves, hidden minerals and creature positions.
- **Noise Decoy:** attracts a creature away from treasure.
- **Stun Pulse:** limited charges, short duration, no killing.
- **Reinforced Hull:** reduces collision penalties.

Do not create weapon inventories, projectile upgrade trees, or traditional combat loot in the first content milestone.

---

# 9. Idle income: support the adventure, never replace it

## Hard rule

Idle should contribute roughly **10-20% of ordinary shell earnings for a moderately active player** (initial tuning hypothesis), and it must NOT produce unique artifacts, map breakthroughs, story keys, or boss rewards. Do not make fishing the dominant way to afford the computer.

## Launch idle feature: harbor fishing net

Narrative: Nori lends Miso a patched fishing net to hang beside the dock. The family can sell ordinary catches while Miso is exploring or away from the game.

- Unlock after first successful sale or at the start of Chapter 1.
- Start with **one net**; collect accumulated catch manually via a clear dock button.
- Fish production advances using saved timestamps; no background process or network required.
- Net has a storage cap and stops producing when full. Player can upgrade capacity or rate later.
- Fish sell for shells, or can be donated to an optional family dinner quest.
- Unclaimed fish are not lost when a player skips a day; only the storage cap limits output.
- No persistent real-world notification pressure.

### Initial fishing balancing values (PLACEHOLDERS)

| Parameter | Initial value | Reason |
|---|---:|---|
| Net 1 rate | 1 fish / 20 minutes | A slow, clearly secondary income |
| Fish sale value | 6 shells | Does not outcompete copper/gold diving |
| Storage capacity | 6 fish | ~2 hours to fill |
| Offline accrual cap | 4 hours elapsed | Prevent huge gaps and clock abuse |
| Unlock cost | Free story reward | Establish automation without a paywall |
| Net capacity upgrade | 120 shells | Convenience, not huge profit |
| Net efficiency upgrade | 200 shells | Modest improvement |

These should be playtested relative to real shells earned per minute; if net rewards feel irrelevant or compulsory, rebalance.

### Offline reward algorithm

For MVP, store production as a fixed-point integer or elapsed-seconds remainder so short sessions do not lose fractional progress.

```text
At save:
  store last_accounted_utc, production_remainder_seconds, stored_fish,
        net_level, storage_cap, save_schema_version

At app resume / load / when opening the net:
  now = current_utc
  elapsed = clamp(now - last_accounted_utc, 0, MAX_OFFLINE_SECONDS)
  total_seconds = production_remainder_seconds + elapsed
  possible_fish = floor(total_seconds / seconds_per_fish)
  fish_added = min(possible_fish, capacity - stored_fish)
  stored_fish += fish_added
  if storage became full:
      freeze useful production at capacity; do not bank invisible overflow
  else:
      production_remainder_seconds = total_seconds % seconds_per_fish
  last_accounted_utc = now
  persist atomically
```

**Implementation caution:** The precise remainder behavior when the net becomes full must be explicitly specified and tested. Recommended: clear the remainder once full; after collecting, a new production interval begins at collection time. On a backward clock jump, award zero elapsed and retain a monotonic-safe reference; never allow duplicate claims. For offline time exceeding the cap, use only capped elapsed; once evaluated, advance the timestamp to the current time.

### Future idle ideas (ranked)

1. **Crab traps:** slow, more valuable catch; unlock in Chapter 3. Distinct storage/claim animation. Never out-earn active rare deposits.
2. **Kelp garden:** grows low-value kelp used for a small household recipe/cosmetic; mostly thematic, optional.
3. **Salvage magnet on pier:** collects a few scrap items with time; capped and only after player first discovers a shipwreck.
4. **Basic mining drone:** mines *common* ore in an already explored area, but no story-critical gems and no free new tunnel excavation; later feature.
5. **Fish smokehouse / market stall:** turns common fish into slightly more valuable products; avoid crafting-chain micromanagement unless people enjoy idle loop.

**Do NOT implement all five in MVP.** One good fishing net first; possibly crab trap as the second idle system if retention supports it.

---

# 10. Economy, spending, and upgrade paths

## Currency

Use one primary soft currency: **Shells**. Resources can be directly sold at the dock. Rare story collectibles are separate and not purchasable with ad rewards.

## Why there are two spending loops

- **Expedition investments:** faster drill, longer oxygen supply, larger cargo, sonar. These increase earning capability and access.
- **Family spending:** visible home improvements and chapter progress. These deliver emotional payoff, unique dialogue and optional quality-of-life bonuses.

Avoid requiring one exact optimal spending sequence. A player who upgrades the drill first should not permanently miss the family story; a player who saves for a school item should not become unable to mine later.

## Existing upgrades and initial extensions

| Upgrade | Effect | Status |
|---|---|---|
| Drill | Faster terrain breakage; visible drill improvements | Port existing |
| Oxygen | Longer dives | Port existing |
| Cargo | More saleable resources per trip | Port existing |
| Sonar | Reveals nearby veins/chambers for a short time | Later |
| Hull | Damage resistance from creatures | Later |
| Quiet Drill | Lowers detection from territorial creatures | Later |
| Net Storage | More fish retained passively | Idle MVP upgrade |
| Net Efficiency | Slightly faster net production | Idle MVP upgrade |

For first port, preserve the existing upgrade formula and behavior, then place costs and effects into data resources so balancing does not require editing UI logic. Track player progression metrics before expanding upgrade caps beyond four.

## Economy safeguards

- Track earnings-per-minute from active diving separately from offline income.
- Ensure the first meaningful upgrade can be afforded within roughly the first few successful runs (hypothesis).
- Avoid a long return journey tax: revisit oxygen duration, fast return options and depth-specific extraction points after playtesting.
- Surface safe-return probability and average trip duration in local debug analytics.
- Never require watching an advertisement to complete a family milestone.
- Keep source of income auditable for testing: ore sales, treasures, net earnings, quests, bonuses.

---

# 11. Goals and objectives

Objectives are optional prompts that diversify gameplay; the family story is the primary long-term motivation.

## Objective types

- **Tutorial tasks:** Dig first sand block, gather copper, return safely, buy one upgrade, deploy first net.
- **Expedition contracts:** Recover 3 copper, inspect a shipwreck, scan a cavern, discover a route around a crab, reach a safe depth.
- **Daily harbor board (post-MVP):** 3 small optional tasks refreshed by real-world calendar date.
- **Family milestones:** Home goals described above.
- **Collection progress:** Fish species journal, artifacts, discoveries, creature observations.
- **Optional weekly postcard:** A low-pressure stamp collection, not a login streak.

## Sample objectives

| ID | Objective | Completion | Suggested reward |
|---|---|---|---|
| `FIRST_ORE` | A Shiny Beginning | Mine first copper ore | Story unlock / small shells |
| `SAFE_RETURN` | Home Before Supper | Return with 3+ pieces of ore | Shells |
| `UPGRADE_DRILL` | A Better Pointy Bit | Purchase first drill upgrade | Cosmetic sub detail |
| `CRAB_DETOUR` | Respect the Neighbors | Get treasure without taking crab damage | Shells + journal entry |
| `FISH_CLAIM` | Catch of the Day | Claim first idle fish | Shells / tutorial completion |
| `DEEP_40` | The Quiet Below | Reach 40m | Sonar note / new encounter |
| `RETURN_25_PERCENT` | Plenty of Air | Return from a dive with >= 25% oxygen | Shells |
| `DAILY_20_ROCK` | Rock Collector | Break 20 rock tiles today | Small shells |
| `DAILY_2_FISH` | Fresh Catch | Collect 2 fish today | Small shells |

## Objective architecture

- Objectives are data-defined and consume **domain events**, not UI button clicks.
- Event examples: `tile_mined`, `dive_started`, `dive_completed`, `fish_claimed`, `upgrade_purchased`, `depth_reached`, `treasure_found`, `story_milestone_completed`, `enemy_avoided`.
- Track unique objective IDs, progress values, active date/key, and claimed flags.
- Reward claims must be idempotent; refreshing, double-tapping, or reloading cannot duplicate them.
- Objectives must not block a player from freely exploring.

---

# 12. Google Play achievements and internal achievements

Achievements should work locally even when Google Play Games Services sign-in is unavailable. Android platform reporting is an optional adapter to a canonical local achievement registry.

## Achievement catalog (proposal)

| Key | Display name | Trigger | Visibility |
|---|---|---|---|
| `first_dive` | Tiny Captain | Start first dive | Visible |
| `first_copper` | Pocket Change | Mine first copper | Visible |
| `first_gold` | All That Glitters | Mine first gold | Visible |
| `first_safe_return` | Back for Dinner | Complete first safe return | Visible |
| `first_rescue` | Nine Lives, One Buoy | Be rescued once | Visible |
| `first_upgrade` | Better Than Duct Tape | Buy first equipment upgrade | Visible |
| `first_fish` | Passive Aggressive Fishing | Claim first net fish | Visible |
| `fish_100` | The Net Result | Claim 100 lifetime fish | Visible / incremental |
| `ore_100` | Little Miner | Mine 100 ore tiles lifetime | Visible / incremental |
| `dives_25` | Frequent Flier, Bad Swimmer | Complete 25 dives | Visible / incremental |
| `depth_40` | Below the Kelp | Reach 40m | Visible |
| `depth_100` | Pressure? What Pressure? | Reach 100m | Visible |
| `crab_no_damage` | Claws for Concern | Recover guarded treasure without crab hit | Hidden |
| `first_secret` | Curious Paws | Find secret chamber | Hidden |
| `lamp_complete` | Bright Idea | Buy Pip's lamp | Visible |
| `computer_complete` | Ctrl + Cat | Buy Pip's computer | Visible |
| `roof_complete` | No More Indoor Rain | Repair family roof | Visible |
| `tuition_complete` | The Big Dream | Fund learning milestone | Visible |
| `house_complete` | Home Is Where the Purr Is | Finish main family home arc | Visible |
| `artifact_collection` | Museum of Odd Things | Find specified rare artifacts | Hidden / later |

Achievements must be granted from game state and checked against lifetime counters. Avoid achievements that require real-world streaks, watching ads, buying IAP, or deliberately distressing the family.

## Google Play integration plan

1. Implement `AchievementService` with local `unlocked`, `progress`, and `pending_platform_sync` state.
2. Create a `PlatformAchievements` interface (`unlock`, `increment_or_set_progress`, `show_ui`, `is_available`).
3. Desktop/editor uses a harmless local/mock adapter.
4. Android uses a compatible Godot Play Game Services plugin after verifying version compatibility and OAuth/signing setup.
5. Platform sign-in is optional and must never block starting or saving the game.
6. Queue idempotent unlocks when offline; sync after successful sign-in. Avoid double-incrementing counter achievements: prefer storing total local progress and reconciling carefully with the plugin's supported APIs.
7. Add a Play Console achievement-ID mapping file; do not hard-code Google IDs throughout gameplay.
8. Test achievements on a signed install from an internal/closed Play testing track.

Reference candidate: https://github.com/godot-sdk-integrations/godot-play-game-services (currently a Godot 4.3+ integration; verify latest release vs pinned Godot version).

---

# 13. Family home: a visible progression screen

## Scope

The family home is a cozy **2D scene with clickable hotspots**, NOT a fully explorable town. Keep it visually readable and quick to visit between dives.

## Rooms and upgrade feedback

| Area | Initial state | After family spending |
|---|---|---|
| Pip's desk | Small table, handwritten notes, dim lamp | Working lamp, computer, school drawings |
| Roof/window | Drips during rain, visible repair patches | Fixed shingles, clean window, cozy lighting |
| Living area | Worn furnishings, family photo | Better rug, books, decorations |
| Workshop corner | Old tools and submarine blueprint | Ordered tools, repaired parts shelf |
| Family table | Plain supper | Celebration dinners and story moments |

## MVP implementation

- One home background scene drawn with simple Godot 2D shapes or procedural textures.
- Layered objects/visibility groups keyed to milestone state.
- Pip and Luma are 2D figures with minimal idle animation (blink, tail sway, tiny bob), built procedurally if no images exist.
- Home menu: **Talk**, **Family Goals**, **Scrapbook**, **Dive**, **Settings**.
- Completing a purchase immediately changes the visible environment and plays a short scene.

## Dialogue data format

Store conversations in simple structured data (JSON or Godot Resources) with `id`, `speaker`, `text_key`, `conditions`, `once`, and `next`. Prevent irreversible blocking if a line is missing. Use localization keys from day one even if only English ships initially.

---

# 14. User interface and flows

## Main navigation

`Home / Harbor` -> `Dive` -> `Return/Sell` -> `Upgrades` -> `Home`  
Optional from home: `Fishing Net`, `Objectives`, `Scrapbook`, `Achievements`, `Settings`.

## In-dive HUD

- Oxygen gauge; make low oxygen noticeable without flashing aggressively.
- Cargo used/max.
- Current depth and objective hint.
- Pause button; sonar if unlocked.
- Directional touch controls with comfortable hit targets (aim for at least ~44-48 device-independent points).
- Brief toast for discovered minerals or creature warnings.
- No persistent family task checklist covering the action view.

## Home/harbor interface

- Family scene with one active goal surfaced clearly.
- Currency and a short "What next?" recommendation.
- Enter dive; sell (if required); equipment; fishing net collection.
- Family goals are their own sheet/scene, not buried beneath a scrollable game view.

## Accessibility and quality

- Options: music/SFX toggles, sound volumes, reduced screen shake, haptic enable/disable, accessible high-contrast outlines, language-ready text, larger touch targets.
- Android Back opens pause or closes current overlay; it must not silently terminate a dive.
- No mandatory online connection.
- Save on appropriate milestones/background transitions; resume gracefully after process kill.
- Keep tutorials short and dismissible.
- Desktop keyboard/gamepad controls should coexist with mobile without branching core game logic.

---

# 15. Audio and visual direction

## Art

- 2D, chunky silhouettes, warm simple shapes, few highlights, readable contrast.
- Kitten father is visibly a kitten-sized cartoon cat inside a small yellow submarine; family characters should share the same shape language.
- Retain programmatically drawn concept art initially. Godot `Node2D._draw()`, `draw_*` APIs, `Line2D`, `Polygon2D`, `AnimationPlayer`, and simple tweens are acceptable.
- No requirement to create PNG sprites before implementation. Optimize recurrent complicated drawings by caching procedurally generated textures/atlases when needed.
- Distinct mineral silhouettes and visual language; don't distinguish copper/gold only by very subtle colors.
- World lighting can use simple color overlay / depth-gradient first; avoid heavy real-time lights on the Compatibility renderer until measured.

## Animation

- Miso/sub: 2-4 motions (idle bob, propeller rotation, drill active, small hit reaction).
- Creatures: simple movement, readable windup, cooldown animation, friendly retreat.
- Home: blink, head turn, tail sway, one celebratory family interaction.
- Effects: particles on tile break, ore sparkle, bubbles, dust, low-oxygen warning.
- Use object pooling or capped particle bursts; start with modest counts, measure before raising them.

## Sound

- Background: gentle dock ambience, subtle underwater drone, short family music cues.
- SFX: drilling by material, mineral pick-up, bubbles, crab warning, purchase, celebration, rescued buoy.
- Optional subtle vibration on collision/treasure if Android support is available.
- Respect mute settings and app backgrounding; do not autoplay loud audio.

---

# 16. Godot technical architecture

## Project decisions

- **Engine:** Pin a specific stable Godot 4.x release in a repository `TOOLS.md` / `README.md`. Do not auto-upgrade engine or plugins during implementation.
- **Language:** GDScript (not C#) to simplify mobile, desktop, and possible web exports.
- **Rendering:** Start with Godot's Compatibility renderer for older Android devices; validate supported effects. Test Mobile renderer only if required by a proven visual feature.
- **Platform:** Android first. Desktop is a continuous secondary smoke-test target.
- **Gameplay:** Deterministic, frame-rate-independent simulation where practical; keep logic separate from drawing/UI.
- **World:** Lightweight tile grid/chunks, never thousands of heavyweight per-tile Nodes.
- **Data:** Game content, progression costs, objectives, dialogue, achievements in data resources/JSON rather than monolithic scripts.
- **Offline features:** Work without network and without background services. Reconcile elapsed time when foregrounded.
- **Extensibility:** Platform-specific services (ads, achievements, billing, analytics) behind adapters; no SDK calls in core game logic.

## Suggested repository layout

```text
AquaDig/
  README.md
  02_aqua_dig_full_concept.md
  src/                         # Existing web prototype; preserve
  tests/                       # Existing TypeScript tests; preserve
  godot/
    project.godot
    export_presets.cfg         # No signing secrets
    README.md
    scenes/
      boot/Boot.tscn
      harbor/Harbor.tscn
      home/FamilyHome.tscn
      dive/DiveWorld.tscn
      ui/DiveHUD.tscn
      ui/ShopPanel.tscn
      ui/GoalPanel.tscn
      ui/CalendarBoard.tscn
      ui/DialoguePanel.tscn
      ui/PauseMenu.tscn
    scripts/
      core/GameState.gd
      core/EventBus.gd
      core/SaveService.gd
      core/TimeService.gd
      core/ContentRegistry.gd
      world/WorldGenerator.gd
      world/WorldModel.gd
      world/ChunkRenderer.gd
      dive/DiveSimulation.gd
      dive/PlayerSub.gd
      dive/CreatureController.gd
      dive/CreatureSystem.gd
      economy/UpgradeService.gd
      economy/EconomyService.gd
      economy/FishingNetService.gd
      story/StoryService.gd
      story/DialogueService.gd
      objectives/ObjectiveService.gd
      achievements/AchievementService.gd
      platform/PlatformAchievements.gd
      platform/AndroidPlayGames.gd
      platform/AdsService.gd
      platform/PurchasesService.gd
      visuals/ProceduralSub.gd
      visuals/ProceduralCharacters.gd
    data/
      world_regions.json
      minerals.json
      upgrades.json
      family_goals.json
      dialogue.en.json
      objectives.json
      achievements.json
    tests/
      TestRunner.gd
      test_world.gd
      test_movement.gd
      test_oxygen.gd
      test_economy.gd
      test_save_load.gd
      test_offline_fishing.gd
      test_objectives.gd
      test_achievements.gd
    docs/
      PORTING_PARITY.md
      DESIGN_DECISIONS.md
      BALANCE_NOTES.md
      ANDROID_RELEASE_CHECKLIST.md
```

File/scene names are guidance, not a requirement to create empty files upfront. Prefer cohesive components and avoid singleton sprawl.

## System contracts

- `GameState`: durable run/meta state; owns no rendering code.
- `DiveSimulation`: applies time steps and command/input intents; publishes domain events.
- `WorldModel`: tile data, collision, modified-tile tracking, region seeds.
- `EconomyService`: checks affordability, applies costs/rewards atomically, records source of earnings.
- `FishingNetService`: advances capped production and handles exactly-once claims.
- `StoryService`: manages milestone states, prerequisites, and unlocked conversations.
- `ObjectiveService`: processes events, updates progress, awards only once.
- `AchievementService`: local authoritative unlock state + platform sync queue.
- `SaveService`: serialize/deserialize versioned game state; verification, backup/recovery.
- `TimeService`: injected time source, real date for optional dailies, UTC seconds for offline production. Makes time tests deterministic.
- `PlatformServices`: no-op/mock in editor and desktop, Android native plugins loaded conditionally.

## Physics/rendering guidance

- Represent tiles in arrays/packed arrays or chunk structures; use integer grid positions for mining/collision.
- Use a `TileMapLayer` with atlas textures **or** chunk-batched `Node2D` custom drawing depending on measured performance; choose and document one. Tile visuals may be generated at startup as textures so no hand-made sprites are required.
- Render only visible chunks; mark changed chunks dirty after excavation.
- Prefer small fixed physics steps and delta-based timers. Do not tie oxygen consumption to draw frame rate.
- Use simple collisions for creatures; apply cooldowns and telegraphs.
- Distinguish game-simulation pause from offline time accounting; backgrounding must not continue active oxygen loss.
- Performance target: stable 60 FPS on chosen mid-tier test device, functional 30 FPS fallback on older devices. Targets are aspirational and must be measured, not claimed.

## Save contract

Suggested top-level schema:

```json
{
  "schema_version": 1,
  "world_seed": 7241,
  "modified_tiles": [],
  "player": {"x": 16, "y": 4, "facing": "right"},
  "banked_shells": 0,
  "cargo": [],
  "equipment_levels": {"drill": 1, "oxygen": 1, "cargo": 1},
  "dive_stats": {"dives": 0, "deepest_m": 0, "ore_mined": 0},
  "treasures_collected": [],
  "family_goal_state": {},
  "journal_entries_seen": [],
  "objectives": {},
  "achievements": {"unlocked": [], "progress": {}, "pending_sync": []},
  "fishing_net": {
    "level": 1,
    "stored_fish": 0,
    "remainder_seconds": 0,
    "last_accounted_utc": 0
  },
  "calendar_dailies": {"local_date_key": "", "tasks": []},
  "preferences": {"music": true, "sfx": true, "reduced_shake": false}
}
```

This is an example model, not literal final serializer syntax. Save in `user://` using a versioned format, validation, and temporary-file + backup/atomic replacement strategy suitable for the platform. Save on milestones, purchases, fish claims, safe return, pause/background, and appropriate autosave cadence. If saving mid-dive, document whether the game resumes mid-dive or safely docks on relaunch; **recommended MVP behavior: resume the same paused dive with persisted oxygen/cargo/position**, then test interruption and crash recovery.

---

# 17. Mobile performance requirements

## Required checks

- Test on a real budget/older Android phone, not just a desktop editor or flagship.
- Validate portrait/landscape before UI scope expands.
- Measure frame time (average and high percentile), memory, battery/heat, first launch, time-to-enter-dive and pause/resume.
- Stress case: 10,000 world tiles stored (not all drawn), ~30-50 active/nearby enemies in a synthetic test, and ~200-500 short-lived particles. These are test loads, not content guarantees.
- Use frustum/chunk culling, bounded particle counts, lightweight animation, efficient collision queries, and no repeated global pathfinding per enemy.
- Avoid frequent large allocations in main loops, excessive per-frame `queue_redraw()` calls on static world data, and numerous independent `Node2D` tiles.
- Prefer simple depth tint/ambient gradients over expensive stacked lights/shaders for low-end settings.
- Add optional quality presets or adaptive limits ONLY when profiling reveals a need.

## Device behavior tests

- Incoming call / app background / resume: no oxygen loss while paused.
- Android Back key: overlay back or pause; no surprise app exit.
- Rapid repeated touch input / multitouch / gesture edge cases.
- Screen inset, navigation bar, different DPI, aspect ratios and font scaling.
- App killed from recent apps then resumed: save restores correctly.
- No network / airplane mode: story, saves, fishing and achievements still operate locally.

---

# 18. Monetization approach (AFTER fun/retention validation)

## Design principles

- Free-to-play possible, but no monetization dependency for game completion.
- **No forced interstitials during dives** and no forced ad on every return.
- Do not interrupt story scenes with ads.
- No energy meter, arbitrary playtime wall, pay-to-complete family goal, or dark-pattern family distress monetization.
- Because the visuals feature kittens/family, choose Google Play audience settings carefully and follow relevant child-directed/families policies as applicable. Do not assume a childlike art style automatically defines the app's legal audience.

## Candidate rewarded ad placements

1. Voluntary **double fishing-net claim** (one claim only; grant only after reward callback).
2. Voluntary **small post-dive sale bonus** with sensible caps (test whether it pressures players into ad-watching; omit if it does).
3. Optional sonar clue after a safe return, never necessary to complete story.

For a story-forward game, **start with only one rewarded placement** (probably optional double net claim) and measure usability before expanding.

## IAP possibilities

- Cosmetic submarine/kitten skins and a small supporter pack; no statistical power required.
- Do not advertise a "remove ads" purchase while the game has no forced ads: players gain little or no value from that offer.
- If paid boosts are later introduced, do not put family essentials behind them.
- Use a first-party-compatible Godot Google Play Billing plugin; validate purchases, acknowledgements, refunds, and restored entitlements, preferably with secure validation appropriate to product type.

## Native integration timing

- Build working Android APK first.
- Once stable, enable Android Gradle build template and test plugin compatibility with the exact pinned Godot version.
- Godot Play Games integration: https://github.com/godot-sdk-integrations/godot-play-game-services
- Godot AdMob candidate: https://github.com/poingstudios/godot-admob-plugin (check Godot 4.5+ plugin version requirement).
- First-party billing documentation: https://docs.godotengine.org/en/stable/tutorials/platform/android/android_in_app_purchases.html
- For ads: consent management, privacy disclosures, developer data-safety form, regional requirements, test ad IDs during development.

---

# 19. Analytics without a backend

For development, start with a **local opt-in/debug event log** rather than an always-connected analytics service.

Events/counters to instrument:

- Session started / ended; first dive started; dives completed; rescues.
- Duration per dive; return oxygen; cargo fill rate; average depth.
- Tile types mined; ore per minute; shells earned per minute.
- Money spent on gameplay equipment vs family purchases.
- Fishing claims and fish-to-active-income ratio.
- Tutorial steps completed; time to first upgrade; time to first home milestone.
- Story scene completion/skips; family goal progress.
- Frame-time spikes and approximate memory information in diagnostic builds.

If real analytics/remote configuration is later required, integrate a privacy-conscious provider through a separate adapter. Never block core gameplay on analytics/network errors.

## Early playtest questions

1. Does drilling still feel enjoyable after 5-10 minutes?
2. Do players understand that upward mining is forbidden, and can they safely retrace tunnels?
3. Is returning to dock rewarding or tedious?
4. Does buying Pip's first room upgrade feel more satisfying than a numerical drill upgrade?
5. Does the fish net feel like a pleasant bonus rather than an obligation?
6. Are creatures readable/avoidable rather than frustrating random damage?
7. Do players voluntarily start another dive after finishing one?
8. Is the house sufficiently visible to support the family story?

---

# 20. Phased implementation roadmap for Claude

**Priority hierarchy:** P0/P1 native port and parity -> P2 persistence -> P3 home/story -> P4 fishing idle -> P5 creatures/objectives -> P6 polish/content -> P7 platform features/monetization/release.

For each phase: (a) implement only named features, (b) update docs and tests, (c) run headless tests/editor check, (d) build Android smoke test when relevant, (e) report done/not done and discovered blockers, (f) request the next phase instead of silently implementing everything.

## P0 - Godot project bootstrap and Android smoke build

**Deliverables**

- Create `godot/` Godot 4 stable project; record exact engine version and renderer.
- Configurable screen design; basic input map; placeholder harbor/dive transitions.
- Procedurally draw a recognizable submarine/kitten and small patch of seabed.
- Set up export templates / Android SDK paths via instructions (do not commit local absolute paths or signing secrets).
- Android debug APK can launch on a physical device. Windows desktop run works.
- Test runner and `godot/README.md` with run/build commands.

**Acceptance:** Open project without import errors; main scene loads on desktop; install and launch APK on Android; touch input responds; no external sprite artwork necessary.

## P1 - Gameplay parity with TypeScript prototype

**Deliverables**

- Port seeded 32x150 world with material values and representative authored starter terrain.
- Movement, digging limitations, oxygen, cargo, selling, upgrades and rescue.
- Crab patrol, damage cooldown and one-time treasure.
- Camera follow, HUD, simple particles and synthesized/basic sound.
- Add parity tests for the existing TypeScript assertions.
- Document known differences in `PORTING_PARITY.md`.

**Acceptance:** Every existing core gameplay rule is playable and regression tested; repeated world seeds match expected structure/intent (cross-language RNG sequence need not be bit-for-bit identical unless explicitly implemented); return/sell/upgrade/rescue works; gameplay doesn't depend on frame rate.

## P2 - Durable progression and lifecycle

**Deliverables**

- Versioned save/load with corruption handling and backup.
- Modified tiles, treasure, equipment, shells, cargo, active dive position, highest depth and lifetime stats persisted.
- Android background/pause/resume; safe recovery after process kill.
- Settings saved and loaded.

**Acceptance:** Save a dive, close app, relaunch, and continue without losing paid-for upgrades or duplicating treasure; corrupt primary save uses validated backup/fallback; backgrounding cannot drain oxygen.

## P3 - Family home, story, and scrapbook (emotional vertical slice)

**Deliverables**

- Home scene with Miso, Pip, Luma and visible furniture/upgrade layers.
- First two family goals: lamp/schoolbag and computer; price/cost data.
- Short dialogue system with skippable text and replay journal.
- No hard deadlines; delayed-goal dialogue variant may appear without penalty.
- Purchase transaction and visible home state persistence.

**Acceptance:** A player can complete at least two family milestones; room visibly changes; game can be ignored for a week without family penalty; dialogue remains accessible and story progress survives reload.

## P4 - The first true idle system: fishing net

**Deliverables**

- Unlock one fishing net from a story beat.
- Time-based offline production; capacity; claim; sell; one or two small upgrades.
- UI integrated into harbor; basic catching animation and short family reaction.
- Injected time source and tests of offline math/clock edge cases.

**Acceptance:** Simulated 20m yields 1 fish at base rate; 2h fills 6-cap; 8h does not exceed 4h accrual cap or full capacity; repeated claim without more time yields zero; relaunch does not duplicate fish; future/backward device time does not yield unbounded currency.

## P5 - More creatures, quests and discovery

**Deliverables**

- Pufferfish and electric eel with visible telegraphs and distinct counters.
- One new chamber or small wreck; new scrap collectible.
- One story-relevant secret/collectible for the computer or roof goal as required by balance.
- Simple expedition objectives fed by domain events.
- Nonlethal sonar/decoy mechanic only if needed to make encounter fun.

**Acceptance:** Enemies cannot spam damage continuously; alternative paths work; tasks complete via real game events; no duplicate objective rewards; slow devices remain playable.

## P6 - Daily board, achievements registry and polish

**Deliverables**

- Optional 3-task daily board keyed to real local calendar date; no mandatory streaks.
- Local achievement registry with catalog, counters and sync queue.
- Dialogue, UI/layout, accessibility, audio and particle improvements.
- More varied ore/depth art only where player tests identify repetition.
- Basic profiling and low-end quality settings if required.

**Acceptance:** Quests reset at date boundary, not on each expedition; airplane mode works; achievements unlock only once; no gameplay is gated behind login; device frame-time tests recorded.

## P7 - Native Android platform services and release readiness

**Deliverables**

- Play Games achievements plugin adapter and signed testing-track validation.
- Optional AdMob rewarded integration with proper consent and test ads; one placement initially.
- Optional cosmetics/IAP only if intended for launch.
- Android AAB, app icon/splash, accessibility/UX pass, privacy policy/data safety checks, target API/store policy checks, screenshots and store listing.
- Build verification on at least one lower-end and one mid-range Android device; desktop regression smoke test.

**Acceptance:** A signed internal-test AAB installs and launches; native SDK failures do not crash or block the offline game; rewarded claim is at most once per earned reward; Google Play achievement sync is idempotent; Google Play billing is tested only if implemented; no debug keys or credentials committed.

---

# 21. Minimum releasable feature set (scope gate)

Do not call the project MVP-ready until all of the following exist:

- [ ] Native Android Godot build and desktop test build.
- [ ] Satisfying mining, oxygen, cargo, return and sell loop.
- [ ] Persistent excavated map, upgrades and banked shells.
- [ ] At least two meaningful depth regions and two creature behaviors.
- [ ] Family home with at least two visible emotional milestones.
- [ ] One functioning idle fishing net with capped offline math.
- [ ] Clear onboarding, pause/resume, safe rescue and readable touchscreen controls.
- [ ] Basic objective prompts plus local achievement tracking.
- [ ] Performance measured on real Android hardware.
- [ ] No dependency on networking, paid services, or ads to play.

**Not required for first external playtest:** Play Games SDK, ads, billing, full six-chapter story, every creature, every region, permanent leaderboards, online saves.

**Not required for 1.0 unless validated:** Additional idle businesses, crafting tree, advanced weapons, full town, quest streaks, PvP, deep procedural animation framework.

---

# 22. Testing matrix and nonnegotiable regressions

## World/movement

- Same seed produces repeatable world; bounds are closed by bedrock; critical starter resources and path are available.
- Dig left/right/down; cannot dig upward; can return through cleared tunnels.
- Bedrock never breaks at any valid upgrade level.
- A full cargo blocks collecting additional ore, but allows appropriate safe movement.
- One ore tile pays once; a collected treasure cannot be collected again after save/load.

## Oxygen/rescue

- Oxygen drains only underwater and while unpaused.
- Rescue resets oxygen and returns to surface, retaining banked progress and removing unbanked ore.
- Creature contact respects cooldown and never applies untelegraphed many-times-per-frame damage.
- Frame rate changes do not change effective oxygen consumption/drill completion timing beyond tolerance.

## Economy/story

- Cannot buy upgrade without enough shells or beyond cap.
- Cannot sell same cargo twice or complete same story milestone twice.
- Goal purchases and state saves are atomic from player perspective.
- Every completed family goal changes at least one visible home element.
- No missed real-time bill/deadline causes story loss or family distress.

## Idle and calendar

- Offline fish accrued exactly once; save/reload does not multiply production.
- Cap/clock changes handled; no negative fish or giant rewards.
- Dailies reset by date change, not number of dives; claim flags survive reload.
- Long absence preserves story progress and does not punish the player.

## Platform and persistence

- Save schema migration from older versions works or fails safely with backup.
- Optional SDK failure leaves core game playable.
- Android back, multitouch, background and process kill do not corrupt saves.
- Offline achievement unlock is captured and synchronized later at most once.
- Profiler captures actionable metrics on intended hardware.

---

# 23. Major risks and mitigation

| Risk | Why it matters | Mitigation |
|---|---|---|
| Port consumes time, gameplay does not improve | Engine change alone does not make a fun game | P1 exact parity, P3 family vertical slice before lots of content |
| Manual drilling becomes repetitive | Most frequent player action | Strong feedback, changing block properties, meaningful exploration, early upgrades |
| Returning to surface feels tedious | Short oxygen/cargo early | Optimize routes, tune map depth, consider later emergency extraction |
| Story is emotionally manipulative | Family pressure may feel unfair | No real deadlines, no guilt/stress meter, positive delayed variants |
| Idle nets dominate income | Undermines action | Keep earnings small and capped; no rare material output |
| Too much content before a playable build | Large task scope and fragile AI handoffs | Strict phase gates, small commits, tests per phase |
| Godot plugin incompatibility | Android SDK/engine versions move | Pin versions, add native integrations late, use adapters, test signed builds |
| Procedural visuals grow difficult to maintain | Complex animations by drawing code | Refactor repeated shapes into reusable nodes/cached textures; adopt sprites only when beneficial |
| Low-end performance | Android fragmentation | Compatibility renderer, chunk draw culling, profiling, quality fallback |
| Real-world time spoofing | Offline/quest rewards exploit | Small capped rewards, claim guards, no competitive stakes; server verification only if necessary |
| Family story is linear after ending | Retention stalls | Optional finds, collections and challenge caves later, not MVP feature overload |

---

# 24. Decisions fixed by the product owner

1. **Godot 4 port**, Android primary with cross-platform desktop later.
2. **2D** game; procedural programmatic art is acceptable and desirable initially.
3. **Tone:** cozy/wholesome + gentle comedy, occasional sincere moments.
4. **Father character:** kitten/cat father dives to help wife/partner and daughter live better.
5. **Family home must be visible and upgradable.**
6. **Active-first gameplay:** mining, exploration, territorial creatures and optional encounters.
7. **Idle = small supplementary earnings**, initially fishing with a net.
8. **Family milestones without hard deadlines**, with optional dialogue/story consequences of delay but no irreversible failure.
9. **Do not advance a story day after each expedition.** Early dives are short; story progression and real-world daily tasks are independent.
10. **Achievements/objectives** included; native Google Play integration later after stable build.

# 25. Decisions deliberately left open for playtesting

- Final public name and localization languages.
- Portrait vs landscape on mobile (portrait-first prototype recommended, decide at P0).
- Exactly how long early/late dives should be.
- Whether to add hull health in addition to oxygen.
- Whether the player eventually gets torpedoes or stays with avoidance/stuns.
- Whether a small fishing/trap chain is worth adding after the first net.
- Whether optional cosmetics/rewarded ads will be used at launch.
- Whether deep story mysteries become an ending, sequel hook or endless mode.

**Claude should use listed defaults for implementation where necessary, note the choice in `DESIGN_DECISIONS.md`, and avoid escalating open decisions into large commitments without evidence.**

---

# 26. Suggested first prompt to give Claude

```text
You are the lead Godot 4 developer for AquaDig / Digging Kittens.

Read AquaDig_Godot4_Game_Design_and_Claude_Implementation_Plan.md fully and inspect
https://github.com/the-night-wing/AquaDig (or the local checkout).

Task: Implement ONLY P0 (Godot bootstrap and Android smoke-build foundation),
plus the minimal scaffolding genuinely needed for P0. Do not start implementing
later phases. Keep the current TypeScript web prototype untouched.

Requirements:
- Create a Godot 4 GDScript project under /godot.
- Choose and pin a compatible stable Godot release; prefer the Compatibility
  renderer for older Android devices. Document the exact version.
- Generate a procedural 2D submarine with a kitten, and a simple seabed scene,
  without requiring manually drawn PNG sprites.
- Basic mobile touch control and desktop keyboard control.
- Add a small automated test runner and instructions to run headless checks.
- Configure Android debug export as far as local tooling allows, documenting any
  steps needing a physical device/SDK path and avoiding stored secrets.
- Document porting architecture and acceptance evidence in a concise report.

At the end, report:
1. Files changed;
2. What is actually playable;
3. Commands/tests run and their results;
4. Desktop/Android verification evidence and blockers;
5. Explicit remaining items for P1.

Do not claim that Android builds or device behavior work unless verified.
```

## How to continue after P0

At each completed phase, ask Claude to implement the **next numbered phase only**, refer to the acceptance criteria above, require tests and a brief handoff. This keeps the project auditable and prevents attractive features from displacing the playable game.

---

# 27. Technical reference links (verify against pinned versions)

- Godot 4 stable Android export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Godot 4 Android Gradle exports / plugin needs: https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html
- Google Android developer guide for Godot export: https://developer.android.com/games/engines/godot/godot-export
- Godot system requirements and Compatibility renderer: https://docs.godotengine.org/en/stable/about/system_requirements.html
- Godot 2D custom drawing and redraw: https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html
- Google Play Games plugin: https://github.com/godot-sdk-integrations/godot-play-game-services
- Godot first-party Android Billing guidance: https://docs.godotengine.org/en/stable/tutorials/platform/android/android_in_app_purchases.html
- Candidate Godot AdMob plugin: https://github.com/poingstudios/godot-admob-plugin
- Current web prototype: https://github.com/the-night-wing/AquaDig

---

**End of GDD / Claude handoff.**
