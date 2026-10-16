# AquaDig roadmap

Written 2026-10-16, picking up after commit `54250db` ("8 km ocean with biomes, bombs, beacons, store and scrap economy").
Each milestone ends with passing tests, an in-game check through the godot-ai MCP, and a commit on `main`.

## Where we are

| Area | State |
|---|---|
| Spec phases P0–P6 | Done |
| P7 (release) | Groundwork only: icon, splash, export presets, debug APK, Play Games adapter skeleton |
| Extras | Lantern Grotto, Lift Bag, Deep Quiet machine, onboarding tips, decorations, Family Calendar |
| Owner requests from the last session | Proper store ✅ · near-endless ocean you can still reach the bottom of ✅ · bombs that break bedrock floors but not side walls ✅ · scrap in the top soil ✅ · **idle nets / crab catchers that catch scrap 🟡 half done** |
| Tests | 431 checks pass (`godot --headless --path . -s res://tests/run_tests.gd`) |

### Uncommitted work in the tree

`scripts/core/progress.gd` and the new `data/idle.json` turn the single fishing net into five data-driven idle generators:
Fishing Net, Crab Catcher, Kelp Farm, Salvage Magnet and Junk Sifter. The accrual, claim, unlock and upgrade logic is written.
The UI, saving and migration aren't.

### Known problems (fix first)

1. **The home screen doesn't compile.** `home_view.gd:410-418` still calls the removed `net_upgrade_available`,
   `buy_net_upgrade` and `Progress.NET_UPGRADE_COST` (confirmed with `--check-only`), so the game can't open the home screen.
   The tests didn't catch it because `run_tests.gd` never loads UI scripts.
2. **The four new generators aren't saved.** `Progress.to_dict()` only writes `"net"`, not the `idle` dictionary.
3. **Old saves load an unlocked net at level 0.** `capacity_level` and `efficiency_level` are dropped on load, so the next
   upgrade costs about 0.59× its base price and no scrap. This needs a schema v2 migration.
4. `free_after_first_sale` in `idle.json` isn't read anywhere. The net's unlock is still hard-coded at `game.gd:165`.
5. Out-of-date copy and docs: "up to 4 hours" (`home_view.gd:420`) when the cap is now 6 h, the net dialogue uses
   `Progress.FISH_VALUE` instead of the generator's own price, and the README and `BALANCE_NOTES.md` still describe the
   150-row world, the 4 h cap and 220 tests.

### Content gaps

- **Rows 200–4000 (400 m down to 8 km, about 95% of the ocean) are procedural only.** The Abyssal Plain, Magma Vents,
  Sunken Kingdom, Trench and Bottom of Everything have no story beats, jokes, objectives or achievements of their own, and
  no landmarks apart from the bath plug at the very bottom.
- **Family goals end at the house (6000 shells),** but deep ore pays far more, so late-game shells have nowhere meaningful to go.
- **No pacing data.** No one has measured how long it takes to reach 8 km, or whether income stalls between the drill-tier gates.

---

## M1 — Finish the Idle Harbor ✅

Goal: all five generators work end to end, and their earnings stay small compared with diving (spec §9: 10–20% of income).

- **Save:** serialize the whole `idle` dictionary and bump `SCHEMA_VERSION` to 2. Migrate a v1 `net` with
  `level = 1 + capacity_level + efficiency_level`, keeping `stored`, `remainder`, `last_utc` and `lifetime`.
- **Unlock rules as data:** replace `free_after_first_sale` with `requires` (`first_sale` for the net, the sunken ferry
  found for the Salvage Magnet as spec §9 asks, a family-goal milestone for the Crab Catcher), and have `Game` read it.
- **Harbor panel** (replaces the Net panel in `home_view.gd`): one row per generator showing stored/capacity, time to the
  next unit, Collect, Upgrade (shells + scrap) and Unlock (its price, or the requirement still missing), plus "Collect all".
  The home button shows the total stored.
- **Dock drawing** (`home_painter.gd`, procedural): a crab cage on a rope, kelp lines, a crane with the magnet, and Pip's
  squeaky drum, each with a "full" cue.
- **Content:** claim lines from each owner (Nori, Luma, Old Brine, Pip), one or two "while you were in the depths" items
  per generator, a few objectives and achievements (first crab, "all five built"), and dailies `requires_net` → `requires_idle`.
- **Copy:** the 6 h cap; prices taken from `idle.json`.
- **Tests:** accrual per generator, `scrap_carry`, the upgrade cost curve and max level, unlock gating and cost deduction,
  a save round trip with all five, the v1 → v2 migration, and "Collect all" paying once.
- **Smoke test:** load every script under `scripts/` and instantiate `main`, `home` and `dive` headless. That would have
  caught problem 1.

Rough income at max level before storage caps (worth checking against active diving in M3): about 170 shells/h and
18 scrap/h across all five. A full 6 h fill pays about 530 shells and 57 scrap.

**Done when:** tests pass, a screenshot shows the Harbor panel and the dock drawing, and `BALANCE_NOTES.md` has the per-generator table.

## M2 — Hardening and docs ✅

- Save fuzzing: partial, corrupt and wrong-type dictionaries load safely or fall back to the backup. Add a small
  migration helper so later schema bumps are one function each.
- Performance: a headless benchmark for chunk generation and terrain drawing at deep rows, and the save-file size after
  heavy mining. Use desktop frame time as a stand-in until a phone is available.
- Bring the docs up to date: README (8 km ocean, store, harbor, test count), `DESIGN_DECISIONS.md` (bedrock floors, bombs,
  beacons, scrap economy, and five idle generators where the spec suggested one, at the owner's request), and
  `BALANCE_NOTES.md` (store curves).

## M3 — Pacing for the 8 km descent

The owner's direction: almost endless, but you can reach the bottom "after some long time".

> **Model rule (owner's call): pacing and balance tuning are never done by the top-tier models.** Hand the estimator runs,
> curve tweaks in `store.json` / ore values, and the number-crunching in this milestone to a cheaper model (Sonnet or
> Haiku), as a subagent or a separate session. The top-tier model may write the estimator's harness and assertions, and
> review the result, but it doesn't do the tuning itself. The same applies to any later balance pass (idle rates in M1,
> family-goal prices in M4).

- A headless pacing estimator (a test script): for each set of upgrade levels, compute oxygen range in rows, drill time per
  rock tier, and cargo value per trip, giving shells per hour by depth band. Add up the total cost of maxing the store and
  the estimated hours to the bottom.
- Default target (my call, easy to change): the bottom in about 25 hours of active play, with each bedrock floor
  (600, 1200, 2000, 3000) working as a chapter gate.
- Tune `store.json` curves and ore values so there's no stretch where income stalls (for example, a rock tier that needs a
  drill level you can't yet afford from the ore above it).
- A local debug analytics overlay (spec §19): shells/min from diving vs. idle, dive length and safe-return rate, toggled in Settings.

**Done when:** the estimator asserts bounds (each biome reachable within a set number of hours after the previous one) and
`BALANCE_NOTES.md` records the curve.

## M4 — Deep-ocean content

For each of the five deep biomes:

- A **landmark** authored into its chunk rows (ideas: a whale-fall skeleton on the Abyssal Plain, a crab "sauna" in the
  Magma Vents, a cat-king throne room in the Sunken Kingdom, a lost satellite in the Trench). The bath plug already covers the bottom.
- One **creature or creature variant** with its own counterplay (spec §8).
- 6–10 **jokes** (radio chatter and news from home), 2–3 **objectives**, 2 **achievements**, plus an arrival story beat
  and a journal entry.
- **Family goals 6–10** tied to the floors (for example a family boat, Pip's workshop, Luma's greenhouse), so deep
  shells keep turning into visible changes at home.

## M5 — Family Calendar redesign (needs your input)

You said the current calendar wasn't the design you had in mind. Ideas, if one fits:

- **A.** A weekly page with optional dated family events (say, "Pip's school play on Saturday") that give bonus dialogue
  and small rewards, never penalties.
- **B.** A planner where you pin your own goals to dates.
- **C.** Something else: a sketch or a description is enough.

(The spec rules out real deadlines and an in-game day passing after each dive, so either would need your explicit go-ahead.)

## M6 — Device test and release (blocked on you)

- **Phone:** accept the USB-debugging prompt (adb showed the device as `unauthorized`). Then I run
  `docs/ANDROID_RELEASE_CHECKLIST.md` and record frame times.
- **Signing and store:** you create the release keystore (never committed), a privacy-policy URL and the Play Console
  app. I set up the Gradle AAB build, adaptive icons, the target API level and store screenshots.
- **GitHub:** local `main` no longer shares history with `origin/main` because of the squash, so publishing it means a
  force push. That's your call.

## M7 — Later, only if playtests ask for it

- The Play Games achievements plugin, and at most one rewarded-ad placement (a double idle claim) with consent (spec §18).
- Localization (strings already live in `*.en.json`).
- A cosmetic day/night cycle, a mining drone (spec idle idea 4), a fish smokehouse.
- Low-end quality settings, if device frame times call for them.

---

## Order

M1 → M2 → M3 → M4 run back to back without check-ins, with M3's tuning delegated to a cheaper model (see the M3 model rule). M5 starts once you describe the calendar you want. M6 waits for the
phone, keys or push approval. M7 comes after real playtests.

## Open questions

1. What should the Family Calendar look like? (M5)
2. May I force-push the squashed `main` to GitHub? (M6)
3. Is about 25 hours to reach 8 km the right ballpark? (M3; I'll use it unless you say otherwise.)


## Execution log — 2026-10-16

- M1 implemented: five-generator Harbor panel, prerequisite gates, full idle serialization with v1 migration,
  owner claim dialogue, harbor news, objectives/achievements and dock equipment/full cues.
- Validation: 484 rule checks pass; `tests/smoke.gd` loads every gameplay script and constructs main/home/dive.
  Live godot-ai check confirmed the Harbor panel with all five generators built and 33 stored units.
- M5 owner decision: optional dated family events with small rewards. Proceed without further questions.
- M3 pacing delegated to the available cheaper Luna model, following the roadmap's model rule.

- M2 implemented: schema migration helper, wrong-type sanitization, future-version rejection and backup preservation;
  745 checks pass. Desktop benchmark: 210 ms deep chunk generation, 6.36–6.90 ms/window frame wall time,
  505 KB save after 20,892 modified tiles. README, balance notes and design decisions updated.
