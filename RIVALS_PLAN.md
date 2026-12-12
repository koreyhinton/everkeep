# Rivals plan

Get the free pack's buildings and units in order before the enemies come (see
`ENEMIES_PLAN.md`). Both players are lords of smaller keeps who pay tribute to
the same king. They don't fight each other; they compete on score.

## Skipped: building the keep on high ground

The free pack's tilemaps (`Terrain/Tileset/Tilemap_color*.png`) have cliffs and
stairs, but the ground today is one grass tile drawn under the whole view.
High ground would need all of this:

- an elevation layer in `Map`
- cliff edges picked to match the tiles around them
- stairs as the only way between levels, in the pathfinding grid
- a placement check

That's a feature of its own, so it's skipped for now. It could come back later
as its own branch. If it does, each map's spawn would put the starting pawn some
distance from its high ground, and the player would have to find the high ground
and walk the pawn there to build the keep.

Without high ground, every building, the keep included, can go anywhere that
isn't blocked (by trees, buildings, units or the world's edge).

## Tech tree

Player-controlled units are the **pawn** (builder) and the **warrior**.
**Villagers** and **archers** are like NPCs: the player buys them, but can't
select them or give them orders.

```
pawn ─builds─▶ keep (main hall) ─▶ keep lvl 2 (1 archer on top) ─▶ keep lvl 3 (2 archers)
                 │                     ▲
                 ├─▶ training fieldhouse ─upgrade─▶ upgraded fieldhouse (archer inside)
                 │        │                            │
                 │        └─▶ barracks ─trains─▶ warrior
                 │                                     │
                 ├─▶ tower ─────────── man with archer ◀┘  (guard tower)
                 │
                 └─▶ village house ─buys─▶ villager
```

- **Keep (main hall):** free pack `Castle.png`. A pawn has to build it, so a pawn
  must be selected for the Build buttons to show.
- **Training fieldhouse:** `Archery.png`. Needs a keep.
- **Upgraded training fieldhouse:** the same building with an archer drawn
  inside or on it, since the pack has no upgraded sprite.
- **Barracks:** `Barracks.png`. Needs a training fieldhouse.
- **Warrior:** `Warrior/`. Trained at a barracks. It's expensive, so it takes
  several villagers' tribute to afford.
- **Tower:** `Tower.png`. Needs a keep.
- **Guard tower:** a tower manned with an archer on top. It needs the tower
  itself and an upgraded training fieldhouse.
- **Keep level 2:** one archer on top. Needs a keep and an upgraded training
  fieldhouse.
- **Keep level 3:** two archers on top. Needs keep level 2.
- **Village house:** `House1`, `House2` or `House3`, picked at random. Placing
  one also scatters sheep, gold stones and trees around it.
- **Villager:** bought at a village house. It's a pawn with a random tool:
  - pickaxe: mines the gold stones
  - axe: chops the trees
  - knife: tends the sheep (meat)
  - hammer: repairs around the house

  Villagers walk between the house and their work, carrying gold, wood or
  meat. These resources aren't tracked. Only the villager counts: each one pays
  the lord tribute (gold every so often) for protection.

Archers on keeps, towers and fieldhouses are only drawn for now. They shoot once
there are enemies.

### Building and training take time

- **Buildings:** placing a building sends the selected pawn to the site. The
  building goes up once the pawn gets there and finishes building it. The site
  is reserved (blocked, and the gold is spent) from the moment it's placed.
- **Units, villagers and upgrades** (fieldhouse upgrade, manning a tower, keep
  levels) also take time. Each building works on one thing at a time.
  - No queue: the button stays greyed out while the building is busy.
- **Progress:** a bar over the building, from the pack's
  `UI Elements/UI Elements/Bars/SmallBar_Base.png` and `SmallBar_Fill.png`. The
  fill is cropped to how far along it is.
- **Times** count in sim ticks (`TICK_SECS`), never frame time, so both players
  finish on the same tick.

### Costs and times (starting numbers, to tune)

| Thing | Gold | Time |
| --- | --- | --- |
| Pawn | 50 (today) | 5 s |
| Keep | 200 (today) | 20 s |
| Village house | 100 | 10 s |
| Villager (up to 4 per house) | 75, pays 10 every 10 s | 5 s |
| Training fieldhouse (needs a village house) | 250 | 15 s |
| Upgrade fieldhouse | 200 | 10 s |
| Barracks | 300 | 20 s |
| Warrior | 250 | 15 s |
| Tower | 150 | 15 s |
| Man tower (archer) | 100 | 5 s |
| Keep level 2 | 400 | 20 s |
| Keep level 3 | 600 | 25 s |

With these numbers, a warrior costs about 1000 gold in prerequisites plus 250,
against a start of 500. That's what makes villagers necessary.

## Objectives

1. Build a main hall
2. Find the rival's main hall (done today)
3. Build a village house
4. Purchase a villager
5. Build a training fieldhouse
6. Build a barracks
7. Train a warrior at the barracks
8. *The map's final objective.* On Winter's Edge it's "Clear the king's forest".

Objectives 3–7 are the "get to a warrior" flow. Objective 8's text comes from a
new `Map` field, so each map can phrase it to fit where its enemies are, for
example:

- "Fend off the monsters who have breached the outer gates"
- "Find the wandering beasts and keep your city safe"

This branch only adds the text. Completing objective 8, and the forest itself,
belong to `ENEMIES_PLAN.md`.

## End-game statistics

Shown for both players side by side:

- villagers protected
- houses protected
- monsters killed (0 until enemies exist)
- city value, according to the king's town appraiser: the gold spent on
  everything still standing (buildings, upgrades, units), plus 100 per villager

The game ends when the monsters are destroyed or the player is. That needs
enemies, so this branch only keeps the counts in the sim and shows them on a
stats screen you can open (or at the end of an offline test).

## Lockstep notes

- Every new order is a `Command`:
  - `PlaceBuilding { kind, x, y, pawn }`
  - `Train { building, kind }`
  - `Upgrade { building }`: the building's next upgrade, whether that's the
    fieldhouse's, manning a tower or a keep's next level (its `upgrades` in
    `BUILDING_INFO`)
- All costs, prerequisite checks and spawning happen in `apply-command.sh`.
- Random picks (house sprite, villager tool, the resources scattered around a
  house) come from the RNG stored in `World` (`World::rng`), which is in the
  checksum. `HashMap` order and the frame clock must not be used.
- Villager wandering and tribute run in fixed ticks in the sim, like
  `update-units.sh`.
- Sheep, gold stones and trees scattered around a house block the pathfinding
  grid, the same way map trees do. The house's placement check has to leave
  room for them.
- A building's or unit's progress lives in the sim (and the checksum); only the
  bar is drawn locally.
- Add a test and a mutant (`tests/mutate.sh`) for each prerequisite, cost and
  objective.

## Order of work

The PR checklist at the bottom splits the work into PRs, in order.

## Decisions

- **Building is done by a pawn,** which walks to the site and builds over time.
  Everything else that's bought also takes time, with a progress bar.
- **Rivals can't attack each other.** Warriors and archers only fight monsters.
- **The offline rival follows a scripted build order set by each map,** a new
  `Map` field. It runs as `Command`s through the same sim, at given ticks, so it
  pays, waits on prerequisites and gets scored like a player. For example, on
  Winter's Edge: keep, house, villager, ...
- **A house holds 4 villagers,** one with each tool.
- **City value** is the gold spent on everything still standing, plus a value
  per villager (see End-game statistics).
- **Left out for now:** the Monastery, Monk and Lancer.
- **Villagers and archers can't be selected or ordered.** Pawns and warriors
  can, like pawns today.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests, a mutant
for each new rule (`tests/mutate.sh`), and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [x] | 1. Objectives | <ul><li>All 8 objectives listed in order, in a bubble that starts closed (only the next objective) and opens with its +/- toggle.</li><li>"Build a main hall" is checked off when you own one.</li><li>Each map's final objective text (`Map::final_objective`).</li><li>This plan.</li></ul> |
| [x] | 2. Building over time | <ul><li>A general `BuildingKind`, and the HUD's buttons depend on what's selected: a pawn shows the Build buttons, a building shows its own. A button is greyed out while its prerequisite is missing or the building is busy.</li><li>A `PlaceBuilding` command: the site is reserved and paid for, and the selected pawn walks there and builds it over sim ticks.</li><li>Training takes ticks, starting with pawns, one at a time per building.</li><li>The progress bar (`SmallBar_Base`/`SmallBar_Fill`) over anything in progress.</li><li>The checksum covers construction and training.</li><li>The map's preamble, read before a game.</li><li>Faster mutation tests: <code>--changed</code>/<code>--name</code>/<code>--list</code>, and each mutant runs only the tests for its files.</li></ul> |
| [x] | 3. The village | <ul><li>Cleanups from the macroquad review of PR 2 (below, done).</li><li>An RNG kept in `World` (in the checksum) for random picks.</li><li>Village house: a random `House1`–`3`, with sheep, gold stones and trees scattered around it that block the grid, and a placement check that leaves room for them.</li><li>Villagers: up to 4 a house, each with a different tool (pickaxe, axe, knife or hammer). They work in the sim, can't be selected, and carry gold, wood or meat.</li><li>Tribute income per villager.</li><li>Objectives 3 and 4.</li><li>Also done: selling a building (a house's villagers leave first, one at a time, each paying back), with Cancel Sell; and the orc review's restructure (models hold only types and data, and snippets run straight through).</li></ul> |
| [x] | 4a. The warrior path | <ul><li>Training fieldhouse (no upgrade yet, so it trains nothing). It needs a finished village house, so the military's costs come after an income.</li><li>A finished village house brings its first villager for free, so an early build-order mistake can't leave a player with no income and no way back (it stays through a sale until the house is down, paying nothing back, and "Purchase a villager" needs a second one).</li><li>Barracks, and warriors: controllable (selected and moved like pawns, but they don't build), with run and idle animations and no attacks yet.</li><li>Their prerequisite checks and costs, and their part of city value.</li><li>Objectives 5–7.</li><li>The offline rival's build order goes on to a fieldhouse, a barracks and a warrior.</li><li>The HUD fits a pawn's four Build buttons and Move, in three rows when there are more than four.</li></ul> |
| [x] | 4b. Archers and towers | <ul><li>The fieldhouse upgrade (200 gold, 10 s, an `Upgrade { building }` command), with an archer drawn inside it.</li><li>Tower (150 gold, 15 s, needs a keep), and manning it with an archer (the same `Upgrade` command, 100 gold, 5 s, needs an upgraded fieldhouse) to make a guard tower.</li><li>Keep levels 2 and 3 (400 and 600 gold, 20 and 25 s), with 1 and 2 archers drawn on top.</li><li>The prerequisite checks and costs for all of them, and their part of city value.</li><li>The offline rival's build order using them, with its base a block around its keep rather than a row.</li><li>Also done: a larger Winter's Edge (64 x 48 tiles, from 50 x 37.5), with the king's forest the same size and the new room given to the bases, since the forest had left them only about 12 rows of tiles.</li><li>The archers are drawn only. They shoot from Enemies PR 2b (Combat).</li></ul> |
| [x] | 5. Rival and score | <ul><li>Each map's scripted build order for the offline rival, run as commands at set ticks (Winter's Edge first).</li><li>End-game stats counted in the sim: villagers protected, houses protected, monsters killed (0 for now) and city value.</li><li>A stats screen comparing both players.</li><li>Done together with PR 6. The offline rival now starts with a pawn, like a player, instead of an idle hall, and builds its keep first. Its build order uses the village for now; the military's buildings and units join it with PR 4.</li></ul> |
| [x] | 6. Phone play | <ul><li>Keep it simple, with no special touch gestures.</li><li>A single HUD button gives the selected units a move order: <b>Move</b> for pawns, <b>Move/Attack</b> once warriors can fight. Tap it, then tap the map or the minimap to send them there. It stands in for right-click.</li><li>Tapping to select, and the minimap to look around, already work as left clicks.</li><li>Check that the HUD and the bubble fit a phone-sized screen.</li><li>Done together with PR 5. Also: while placing, its Build button becomes <b>Cancel Placing</b> (the other right-click), and the HUD's buttons and text, the bubble and the stats panel shrink to fit a small screen (checked at 844x390 and 667x375). Attack waits for warriors: Enemies PR 2b adds it as its own button beside Move (moving and attacking are separate orders).</li></ul> |

### Cleanups from the macroquad review of PR 2

Done on the `village` branch, ahead of PR 3's village work.

- [x] **The main menu changed the game state while drawing.** Its window moved into the update match's `MainMenu` arm (macroquad's `root_ui()` holds its drawing until `next_frame()`). `draw-ui.sh` was renamed `update-menu.sh`, since it handles input.
- [x] **The HUD's buttons were worked out in the draw block.** The second `hud-buttons.sh` call now runs after the update, next to `update-fog.sh`. The draw only reads `hud_buttons`.
- [x] **"Paused" was drawn after the draw match.** It's drawn in the match's `Paused` arm.
- [x] **Four tests had no mutant that kills them.** Each has one now:
  - `draw_before_the_first_update_draws_nothing`
  - `the_same_seed_picks_the_same_spots`
  - `online_starts_without_halls`
  - `trees_off_screen_arent_drawn`
- [x] **Duplicate and slow tests:**
  - `a_pawn_walks_around_a_hall_in_its_way` (rts_flow) was deleted, as it repeats lockstep's `a_pawn_walks_around_a_hall_never_under_it`.
  - The 20 s `right_click_on_the_minimap_walks_units_across_the_world` was deleted. Its order is covered by `right_click_on_the_minimap_orders_units_there`, and following a walking unit by `the_view_scrolls_to_follow_a_walking_unit` and the flow test.
