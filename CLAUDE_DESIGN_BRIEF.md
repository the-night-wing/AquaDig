# AquaDig Game Description and Visual Design Brief

This brief is for Claude or a game designer proposing the visual identity, scene compositions, interfaces, and interaction design of AquaDig. Preserve the game's existing identity and systems while developing a coherent, polished presentation.

The central experience is an underwater digging adventure connected to a warm family home. You take the Teakettle out diving, gather useful things, return to Shellhaven, and turn your discoveries into improvements, family moments, and memories. The emotional reward is coming home with something that matters.

## How to interpret this brief

**Existing** describes features or text visible in the inspected home interface and its connections to game systems. **Design proposal** describes presentation that Claude should develop. A feature exposed by the home interface may still need validation in the running dive scene. Exact dive HUD layout, world generation, character anatomy, hazard behavior, equipment balance, biome names, and all story chapters are not specified here as verified facts.

The brief is intentionally self-contained so the designer can work without opening the Godot project. Proposed screens should be labeled where they add presentation beyond the existing interface.

## 1. Game identity

- Working title: **AquaDig**.
- Engine: **Godot**; the inspected interface is assembled through Godot Control nodes and GDScript.
- Home location: **Shellhaven**.
- Player's diving vehicle: **the Teakettle**.
- Named characters appearing in home interactions: **Miso, Pip, Luma, and Old Brine**. **Nori** is mentioned in Harbor Board copy. Grandpa is associated with a brass compass.
- The save-reset dialogue explicitly refers to the family as **hamsters**. Treat this as the character premise, while leaving exact proportions, clothing, colors, and relationships open for character design.
- Existing themes: underwater exploration, drilling, resource gathering, equipment progression, family care, home improvement, discoveries, optional idle production, and collecting memories.

### Emotional pillars

1. **Curiosity:** there is something interesting deeper down or beyond the current tunnel.
2. **Readable risk:** the player should understand when to continue and when to return.
3. **Belonging:** the harbor and family make returning feel worthwhile.
4. **Visible progress:** a dive changes more than a number; it contributes to the vehicle, home, or scrapbook.
5. **Gentle humor:** the world has personality without becoming a stream of jokes.
6. **Permission to take a break:** goals have no deadlines; optional activities do not punish missed days.

The interface says: “No deadlines. The family is happy to wait — and happier when you visit.” This is a product principle, not just flavor text. Avoid guilt, streak pressure, urgent sale styling, or portraying the family as disappointed when the player is absent.

## 2. Core player loop

1. Arrive at the home in Shellhaven.
2. See available shells, relevant scrap, and the current family goal.
3. Talk to family members, collect harbor production, or choose an upgrade.
4. Start a dive in the Teakettle.
5. Move and drill, find resources and discoveries, and explore deeper.
6. Return safely or encounter a rescue outcome.
7. Review what the trip contributed.
8. Spend resources on equipment, family goals, decorations, or harbor facilities.
9. See homecoming dialogue and collect memories.
10. Begin another dive with a new personal objective.

**Existing:** the home tracks dives, safe returns, rescues, deepest depth, mined ore, discoveries, upgrades, family progress, and a journal. The exact dive accounting and rescue losses should be confirmed before producing final outcome copy.

**Design proposal:** make this loop visually legible through three recurring motifs: a welcoming home, a recognizable little drilling vehicle, and tangible keepsakes brought back from the sea.

## 3. Overall visual direction to explore

Propose three distinct visual directions, then recommend one based on gameplay readability, emotional fit, and production effort. Possible starting directions, not established requirements:

- Illustrated storybook harbor with tactile paper interfaces and soft underwater gradients.
- Playful mechanical seaside world with brass fittings, worn painted metal, rounded machinery, and warm interiors.
- Clean stylized 2D adventure with strong silhouettes, restrained textures, and highly readable terrain.

Whichever direction wins, unify characters, terrain, vehicle, icons, menus, and narrative panels. A home screen that resembles a picture book and a dive screen that resembles an unrelated industrial simulator would weaken the experience.

### Existing presentation cues

The home interface currently uses a dark background, teal or blue-green panels, a warm brown frame around the home illustration, accent-colored titles, muted explanatory text, rounded panels, and conventional buttons. The calendar uses cream paper cells with a yellow highlight for today. These are starting cues rather than a mandatory final palette.

### Proposed environmental contrast

- **Home:** warm, comfortable, inhabited, familiar materials, clear faces and gestures.
- **Harbor:** working seaside community; rope, timber, floats, useful contraptions, small signs of everyday life.
- **Underwater:** cooler values, atmospheric layers, depth cues, readable minerals and traversable space.
- **Deeper exploration:** stronger environmental change while keeping the vehicle and nearby gameplay readable.

Do not assume horror, combat, photorealism, pixel art, 3D rendering, or a fixed camera perspective. Recommend an art style and composition based on the game loop rather than treating those choices as settled.

## 4. Screen map and navigation

The existing home screen is the central hub. Most secondary destinations are modal panels over it rather than separate world scenes.

```text
Home in Shellhaven
├── Dive
│   ├── Start from dock
│   └── Choose discovered beacon, when Cable Winch permits
├── Family Goals
│   └── Home Touches decoration shop
├── Old Brine's Store
├── Idle Harbor
├── Harbor Board
├── Family Scrapbook
├── Trophies
├── Family Calendar
├── Settings
│   └── Erase save confirmation
└── Family dialogue and homecoming sequences

Dive → return or rescue → homecoming and progression → Home
```

A dedicated title screen, loading treatment, dive results composition, and polished onboarding can be proposed, but should be labeled as design additions until checked against the running game.

## 5. Scene by scene design requirements

### Scene A — Home in Shellhaven

**Purpose:** establish the family, show progress, and make the next dive inviting.

**Existing composition, from top to bottom:**

1. Header with “Shellhaven” and the shell balance.
2. Scrap balance appears when relevant to progress or already owned.
3. Current family chapter and goal, including progress toward its shell cost.
4. A large framed home illustration occupying expandable space.
5. A contextual hint beneath the illustration.
6. A prominent “Dive!” button.
7. Eight secondary destinations in a four-column grid: Family, Store, Harbor, Board, Scrapbook, Trophies, Calendar, Settings.

The home illustration responds to character taps and to a wall-calendar tap. It receives the current progress state and is redrawn as progress changes. Dialogue can trigger a small bounce for Pip, Luma, or Miso.

**Design proposal:** create an immediately understandable home illustration with identifiable family silhouettes, a visible calendar, and room for purchased improvements and decorations. Choose whether this is a cutaway interior, a harbor-facing house view, or another coherent composition. The Teakettle could be visible outside as a link to the next adventure; this is a proposal, not a verified current element.

The primary action should remain unmistakable. Menus should feel like things belonging to this world: a family notebook, a shop sign, a harbor ledger, a scrapbook, a wall calendar. Avoid making every destination compete equally with diving.

**Required states:** first visit; no currency; saving for a goal; enough shells but missing another requirement; goal ready; harbor storage full; a claimable board reward; all family goals completed.

When all family goals are complete, the interface says: “Every family goal complete. The Teakettle hums happily.” The home should remain an inviting place after the story progression ends.

### Scene B — Family dialogue and homecoming

**Purpose:** connect discoveries and purchases to characters and relationships.

**Existing:** dialogue overlays the home with a translucent dim layer and a bottom panel. It shows an optional scene title, speaker name, dialogue text, Next, and Skip. Clicking the surrounding dialogue surface also advances. Narration has no speaker name and uses a quieter text treatment. Speaker names receive individual colors.

**Design proposal:** keep the family visible and expressive behind or beside the dialogue. Develop portraits or pose changes if they help distinguish speakers. Use comfortable line lengths and enough room for localization. Design the sequence ending so the next actionable home state is obvious.

**Tone examples from existing Miso dialogue:**

- “One more dive. Then dinner. Then one more dive.”
- “I'm not lost. I'm exploring with confidence.”
- “The drill is round so it hugs the rock. Gently. Violently. Gently.”
- “Somewhere down there is a sock with my name on it.”

These suggest affectionate absurdity and enthusiasm for exploration. Do not infer exact family relationships from the names alone.

### Scene C — Dive departure and beacon choice

**Existing:** a normal dive starts from the dock. If the Cable Winch is owned and beacons exist, the player first sees a “Where to?” panel. It offers the dock and discovered beacons, labeled with depth and biome name. The winch can lower the Teakettle directly to a beacon.

**Design proposal:** show these destinations on a compact illustrated depth chart, preserving the simple list as an accessible alternative. Clearly distinguish departure selection from placing a beacon during exploration. Use cable or winch imagery to explain why a deeper starting point is possible.

### Scene D — Underwater digging and exploration

**Purpose:** deliver the active exploration loop with clear movement, drilling, resource collection, and return decisions.

**Existing evidence from home references:** the player moves and drills; the game tracks depth in meters and mined ore; drill, oxygen, and cargo are upgrade categories; discoveries, artifacts, beacons, and persistent tunnels are referenced. A crab guards something shiny around 38 m to the east. Scrap is associated with old shipping lanes around 74 m. These depth clues are current hint text, not a complete map specification.

**Design proposal for the scene:**

- Make the Teakettle recognizable at gameplay scale and in silhouette.
- Separate open water, solid ground, mined passages, collectible resources, and interactive objects through shape and value as well as color.
- Give drilling a readable contact point, satisfying fragments, and a short collection response.
- Let the immediate play area remain clear even when background atmosphere gets denser with depth.
- Give unusual finds a distinct visual language so they do not disappear among ordinary resources.
- Communicate useful routes and the way home without removing discovery.
- Explain the difference between ordinary terrain, resource-bearing terrain, and any drill-gated terrain if the simulation supports those distinctions.

**Proposed HUD inventory to validate against the simulation:** oxygen status, cargo usage, current depth, gathered value or resources, return guidance, pause, and contextual controls. Show only supported systems. Exact oxygen depletion, cargo capacity, upgrades, and danger thresholds must come from the dive implementation before final numbers or copy are designed.

**Required concepts:** calm exploration, drilling contact, valuable pickup, cargo approaching capacity, oxygen warning, deep discovery, beacon interaction, and return to dock. Treat these as requested design states, not confirmation that every visual state already exists.

### Scene E — Return, rescue, and dive summary

**Existing:** progression distinguishes safe returns from rescues and records dive statistics.

**Design proposal:** provide a compact, readable outcome treatment: result, resources retained, discoveries, deepest point, progress toward relevant goals, and Continue Home. Do not invent penalties or promise exact retained resources. Rescue should be understandable and compassionate, consistent with the game's family tone.

Homecoming dialogue and a summary should complement each other. Avoid forcing players through multiple panels repeating the same rewards. Let an important discovery receive more attention than an ordinary trip.

### Scene F — Family Goals

**Existing:** a scrollable sequence of chapter cards. A locked card shows the chapter and “???”. An available card shows its title, description, shell cost, additional requirements, and a “Give to Family” action. Completed cards say “Done! Look around the house.” The action is enabled only when the goal is ready.

Additional requirements exposed by the interface include reaching a depth, finding the bath plug, collecting a number of discoveries, obtaining scrap, and finding Grandpa's brass compass. A roof-related goal is referenced. Exact chapter order, full goal titles, and costs are not enumerated here.

**Design proposal:** make family goals feel like wishes or shared plans. Clearly separate shell affordability from other requirements so a player understands why a purchase is unavailable. On completion, connect the card to a visible change at home and a family reaction. A completion celebration should be warm and brief.

### Scene G — Home Touches

**Existing:** optional decorations with a name, description, cost, and owned state. These do not count toward the story. Successful purchases can trigger family bounces and progress notices.

**Design proposal:** show a thumbnail or small preview of the decoration, its location in the home, price, and owned status. If an interactive preview is too expensive, use a simple before-and-after card. Keep the distinction between optional decoration and family-story progress clear.

### Scene H — Old Brine's Store

**Existing:** a dedicated store panel opens from Home. Drill, oxygen, and cargo upgrades are referenced by contextual hints; the Cable Winch is a named gadget used for beacon departures. Full store inventory and balancing are outside this brief's verified scope.

**Design proposal:** make Old Brine's store feel like a useful harbor workshop. Organize equipment by function with current capability, next benefit, resource cost, and purchase state. Use tangible diagrams or vehicle parts where they explain upgrades better than a generic level number. Avoid a premium-currency storefront appearance.

Design purchased, affordable, unaffordable, locked, and maximum-level states where supported. Do not invent new upgrade categories merely to fill space.

### Scene I — Idle Harbor

**Existing:** facilities produce resources while the player is away, with a stated maximum of six hours and limited storage. The interface supports Collect All, individual collection, unlock requirements, shell and scrap construction costs, levels, upgrade costs, production units, stored quantity versus capacity, a next-production countdown, Full, and Fully upgraded. Some facilities can yield scrap as well as shells.

The fishing net is explicitly referenced, including the hint: “The fishing net is full. Collect it before the fish unionize.” The full facility catalog is not listed here.

**Design proposal:** represent facilities as recognizable little harbor workstations. Each card should answer: what is this, what does it produce, how much is stored, and what can I do now? Make a full container look ready to collect, not like an emergency. Explain the six-hour cap once without a pressure countdown.

### Scene J — Harbor Board

**Existing:** optional daily neighborhood jobs with title, description, progress, reward, and claimed state. Rewards are claimed manually. The home button displays a count of claimable jobs.

Existing copy says: “Small optional jobs pinned up by the neighbors. New ones every day. Skip them, and nothing happens. Nobody keeps a streak.”

**Design proposal:** use pinned notes, doodles, or familiar neighbor signatures. Show incomplete, ready, and claimed tasks distinctly. Do not introduce streak meters, missed-day penalties, or urgent red notifications.

### Scene K — Family Scrapbook

**Existing:** statistics for dives, safe returns, rescues, deepest depth, mined ore, and discoveries; an objective completion count; up to three active objectives with descriptions and shell rewards; and journal memories displayed newest first. An empty scrapbook says: “Empty for now. Every good memory starts with a dive.”

**Design proposal:** use a keepsake album with readable entries, sketches, stamps, artifact illustrations, and small family comments. Preserve quick access to objective progress. If separate tabs for Memories, Discoveries, and Statistics improve clarity, label that organization as a proposal rather than an existing structure.

### Scene L — Trophies

**Existing:** unlocked count, a scrollable achievement list, locked and unlocked states, numerical progress where applicable, and secret achievements that display “???” and “A secret. Keep exploring.”

**Design proposal:** give trophies a coherent icon family and small celebratory moments. Hidden achievements should remain hidden until earned. Keep this visually distinct from story goals and daily jobs.

### Scene M — Family Calendar

**Existing:** month navigation, a Monday-first seven-column calendar, a highlight for today, family-visit markers, and keepsake stamps for completed Harbor Board jobs. Beneath the grid are family visits, the pinned family goal, today's board tasks, and recent memories.

Family visits show a date, title, description, and one of Upcoming, Visit with shell reward, or Visited. Past visits remain available. A pinned goal explicitly has no deadline: “it's a plan, not a bill.”

**Design proposal:** make this a friendly wall calendar rather than an attendance tracker. Replace text symbols with readable small icons, while retaining a legend. Let past unclaimed visits feel available and welcoming. Ensure the month grid fits small screens and does not shrink date labels into illegibility.

### Scene N — Settings and pause

**Existing settings:** Music, Sound effects, Reduce screen shake, Story conversations, Local debug analytics, desktop control help, and save reset. Escape is documented as pause during play; the pause menu's exact contents are not established by the inspected home interface.

**Design proposal:** group audio, comfort, story, and technical preferences clearly. Keep debug language visually subordinate to player-facing preferences. Respect reduced-shake settings in proposed effects. Make pause readable over underwater backgrounds.

### Scene O — Erase save confirmation

**Existing:** a separate confirmation explains that shells, upgrades, tunnels, goals, and the scrapbook will be erased, with a “Yes, erase everything” action and Close.

**Design proposal:** use a plain explanation and clearly separated cancel and destructive actions. This is a utility interaction, not a comic reward scene.

## 6. Controls and input

**Existing desktop help:** WASD or arrow keys to move and drill; E to dock; Escape to pause. The first-dive hint says to hold DOWN to drill. Character and calendar interactions are pointer/tap driven in the home interface.

Do not change or silently reinterpret the drilling controls in mockups. A final controls diagram needs validation in the running dive scene.

**Design proposal:** explore a portrait layout because the current home stacks content vertically and uses substantial buttons. Portrait orientation and touch controls are proposals to validate, not confirmed platform requirements. Provide a wider desktop adaptation that preserves reading order and does not simply stretch every panel.

For touch concepts, explain placement, thumb reach, visibility, and how controls avoid covering the vehicle. Confirm the actual input model before presenting a virtual joystick or directional buttons as final.

## 7. Visual feedback and motion

Build a small, reusable feedback language:

| Event | Proposed feedback |
| --- | --- |
| Drill contact | Local debris, mechanical response, clear contact highlight |
| Resource pickup | Short motion toward the relevant counter and restrained sound |
| New discovery | Distinct silhouette, brief highlight, memorable reveal |
| Goal ready | Gentle emphasis on the current goal and its destination |
| Family gift | Character reaction and a visible home change |
| Upgrade purchase | Before-and-after part or capability cue |
| Harbor collection | Facility response and a readable resource gain |
| New memory | A small keepsake arriving in the scrapbook |
| Warning | Clear icon and text, supported by sound without depending on it |

These are design proposals. Favor short motions that explain cause and effect. Reduced screen shake should preserve necessary information through other cues.

## 8. Audio direction

**Existing:** the home requests harbor music. UI actions reference click, buy, pickup, and treasure sounds. Settings include separate music and sound-effect toggles.

**Design proposal:** contrast gentle home ambience with muffled underwater sound and a recognizable drill rhythm. Valuable discoveries can use a shared musical motif that returns in homecoming moments. Avoid making repeated drilling or warning sounds tiring. Audio must supplement visual information rather than carry it alone.

## 9. UI system and accessibility

Create a reusable system for primary and secondary buttons, cards, modal panels, scrollable lists, resource counters, progress indicators, requirement chips, dialogue, notifications, toggles, and icons.

Specify typography hierarchy, color tokens, spacing, corner treatment, focus states, disabled states, pressed states, and selection states. Keep body text comfortable on a small display. Allow long goal titles and translated dialogue to wrap naturally. Use icons with labels where meaning could be ambiguous.

Warnings, affordable purchases, completed objectives, and discoveries must not depend only on color. Maintain text contrast over scene art. Distinguish disabled because unaffordable from disabled because already owned or still locked. For keyboard/controller concepts, show focus behavior and logical navigation rather than assuming pointer input everywhere.

## 10. Content and progression principles

- Shells are the main visible spending currency; scrap is an additional material.
- Family goals and equipment compete for attention and resources, so their benefits must be understandable.
- Decorations are explicitly optional and mood-focused.
- Deeper exploration is linked to materials, discoveries, artifacts, and family requirements.
- Beacons and the Cable Winch support later departures from deeper locations.
- The scrapbook records what happened; trophies recognize accomplishments; the board offers optional daily activities; the calendar holds visits and memories.
- Completion of the family goals should leave space for continued exploration.

Do not add energy timers, gacha, premium currencies, paid continues, ads, multiplayer, combat systems, or live-service obligations without a separate product decision. They are not part of the established design scope.

## 11. Requested design deliverables

### First pass

1. A concise interpretation of the game and its intended emotional experience.
2. Three visual directions with palette, typography, material treatment, character style, environment style, UI approach, and production implications.
3. One recommended direction with a clear rationale.
4. A screen map distinguishing world scenes, overlays, and optional new presentation.

### Main mockups

Prioritize these screens in one consistent direction:

1. Shellhaven home, early in progression.
2. The same home after meaningful family improvements.
3. Active underwater digging with a proposed HUD.
4. An underwater warning or return-decision state.
5. A family dialogue moment.
6. Family Goals with mixed locked, active, ready, and completed states.
7. Old Brine's Store.
8. Idle Harbor.
9. Family Scrapbook.
10. Family Calendar.

Then cover the board, trophies, departure choice, settings, pause, reset confirmation, and proposed dive outcomes with smaller layouts or annotated wireframes.

### Asset and implementation handoff

Provide character turnaround or silhouette concepts; Teakettle views; environment layers; terrain/resource readability samples; icon inventory; modular UI components; feedback and animation notes; font recommendations and licensing considerations; and export guidance appropriate for Godot.

Separate essential assets from optional polish. Avoid assuming a specific rendering pipeline before the visual direction is chosen.

## 12. Open decisions for the designer

Recommend answers without presenting them as current facts:

- Best art style and camera composition for exploration.
- Character proportions, outfits, palette, and exact family relationships to confirm with the author.
- Home illustration composition and how upgrades appear within it.
- Target device orientation and desktop adaptation.
- How much underwater information belongs in the HUD versus the world.
- How the drill, oxygen, and cargo upgrades become visually identifiable.
- How discoveries, ordinary resources, artifacts, and scrap differ at a glance.
- Whether journals and collections need separate views.
- How to integrate summaries and family dialogue without excessive clicking.
- Which screens can share components to keep production manageable.

Do not invent a complete biome catalog, full chapter list, enemy roster, monetization model, or exact progression balance. If proposing additional content, explicitly identify it as an extension.

## 13. Ready to paste prompt for Claude

> Act as a senior game art director and UI/UX designer. Use this AquaDig brief to propose a coherent visual design for an underwater digging adventure about a hamster family in Shellhaven and their diving vehicle, the Teakettle.
>
> Preserve the existing loop: prepare at home, dive and drill for resources and discoveries, return, improve equipment and the family home, and collect memories. Preserve the gentle humor and low-pressure approach: family goals have no deadlines, daily jobs are optional, and past calendar visits remain available.
>
> Start with three genuinely different visual directions and recommend one. Then develop a consistent set of scene concepts and interface mockups. Prioritize the home, underwater gameplay, family dialogue, family goals, workshop store, idle harbor, scrapbook, and calendar. Include the secondary screens and important empty, locked, ready, full, completed, and warning states.
>
> Describe composition, visual hierarchy, palette, typography, character treatment, environmental storytelling, interaction feedback, motion, and asset needs. Explain how each major screen supports the player's next decision. Connect underwater rewards to visible family progress.
>
> Distinguish established features from your proposals. Do not invent exact mechanics, costs, family relationships, biomes, or story chapters as if they already exist. Recommend device layouts and input presentation as design choices to validate. Keep proposed work realistic for a Godot game and identify a manageable first production pass.
>
> The result should be a game-specific art direction and interface system, with concrete scene compositions and reusable components, rather than a generic dashboard or an unrelated new game.

## Source reference

The detailed existing screen descriptions were derived from `scripts/home/home_view.gd`. It exposes home navigation and connections to the home painter, store, progression, world/depth helpers, family calendar, objectives, achievements, audio, and dialogue content. The full dive scene and complete content catalogs should be checked before locking exact gameplay presentation or producing a final asset list.
