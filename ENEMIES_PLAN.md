# Enemies plan

Monsters from the Tiny Swords Enemy Pack, for the map's final objective. On Winter's Edge that's "Clear the king's forest". The game ends when the monsters are all killed or the player is destroyed.

This comes after `RIVALS_PLAN.md`'s PRs 3, 4a and 5, with 4b (archers and towers) before combat. It needs:
- villagers and houses for the monsters to raid (PR 3)
- warriors (PR 4a) and archers (PR 4b) to fight with
- the end-game stats (PR 5), which "monsters killed" belongs to

Phone play (Rivals PR 6) is done. PR 2b (Melee) adds an Attack button beside its Move button, once warriors can fight (see Combat's orders).

Combat is three PRs, each playable on its own: 2b (Melee) fights hand to hand, so a warrior can clear a camp; 2c (Ranged) adds projectiles, the archers' shooting and attack-move; and 2d (Buildings under attack) lets monsters burn down buildings, which Raids (PR 3) need.

## The assets

The Enemy Pack is paid art, so like the free pack it isn't committed. Its `Enemy Pack` folder goes in `assets/` (see the README).

Each monster is one faction, with no team colors. Each has `_Idle`, `_Run` (or `_Walk`) and `_Attack` sheets, plus an `_Avatar` for the HUD. Some have more:
- Ranged: the Slingshot Gnome (`Acorn_Projectile`), the Gnoll (`Gnoll_Throw` and `Gnoll_Bone`) and the Hex Shaman (`_Projectile`, `_Explosion`).
- The Troll has a big attack in three parts: `_Windup`, `_Attack`, `_Recovery`.

`Extra/` has lair props:
- `Goblin Hut`, `Gnome Buildings`, `Cave`
- `Skull decorations`, `Dead Tree`, `Wooden Fence`
- `Troll Dead` and other death and hit sheets

Free-pack pieces:
- the archer's `Arrow.png`
- `Particle FX` (explosions and fire, for burning buildings)
- the warrior's `Attack1`/`Attack2`/`Guard` sheets
- the bars, for health

**A starting roster for Winter's Edge** (others come later, map by map):
- **Torch Goblin** and **Spear Goblin**: common, melee.
- **Gnoll**: ranged, throws bones.
- **Bear**: a tough melee brute.
- **Troll**: the boss, deep in the forest, with the windup, attack and recovery big hit.

## The king's forest

- **The map:** Winter's Edge gets a forest in the middle. It's a thick ring of trees around a few clearings, with **3 or 4 entry points**: gaps in the ring that the monsters come out through and the player goes in by. Trees already block walking and building (`'T'` tiles), so the ring and gaps are just tile rows.
- **Room for the bases:** the forest keeps clear of the ground the rival's build order uses from every spawn spot, rather than the build order bending around the forest. Moving the rival's buildings in would free only a sliver of ground (its houses' yards are what reach furthest), and a player starts at the same spots and needs the same room. A lockstep test checks it, so a new `rival_script` step has to fit too. The map grew to 64 x 48 tiles in Rivals PR 4b, with the forest kept its size, which leaves 16 rows or more for a base above and below it.
- **New `Map` fields:**
  - `lairs`: the monster camps inside the forest. Each is a position, a list of monsters, and props such as a goblin hut, a cave, skulls and dead trees.
  - `entrances`: the gaps' positions, for raid routes and the minimap.
- **The lairs so far:** the goblins' camp (west), the bears' cave (east), and gnolls and goblins around a dead tree in the middle, where the Troll goes in PR 5.
- **A third side:** monsters are units owned by `MONSTERS` (2), next to players 0 and 1. They run in the same lockstep sim, so every machine agrees on them. Gold and objectives stay per player.
- **Fog:** monsters show only in sight, like rival units, and lairs stay drawn once seen.

## Units take up space

Today units ignore each other: each walks straight along its path, through and onto any other unit. Fights need bodies, so this comes before Combat. Monsters stay in the same `world.units` list, so one rule covers every side.

- **Keeping apart:** a new sim snippet runs after `update-units.sh` each tick. It pushes overlapping units apart, in a fixed order (so it's lockstep), and never into a blocked cell.
- **Enemies are solid:** units can't walk through the other side. The two players' units are one side, like teammates: rivals don't block each other's space or paths, and push past each other like their own units do, so a group can't jam one of the forest's 2-tile lanes. Only monsters (and, to a monster, the players' units) are solid.
- **Finding paths:** enemies standing still block the cells their bodies reach into, but only in a copy of the grid used for finding paths (`block-enemies.sh`). `world.grid` stays terrain and buildings: moving units never go in a grid, or every step would mean new paths for everyone.
- **Never pushed:** villagers, and pawns busy building.
- **Melee** units (PR 2b) stop at their reach instead of walking onto their target.
- **Tests:** determinism, no overlap after a group's move (and no jitter: it comes to rest), a group getting through a forest lane, and the rival's script still finishing from every start.
- **Done in PR 2a:** `separate-units.sh` pushes overlapping units apart (UNIT_RADIUS 20 px), the other side's all at once and the same side's by TEAM_PUSH a tick. A walking unit slides past its own side's units standing still, pushing them aside, while a monster standing still can't be pushed by a walking unit. A unit pushed while standing (or near its target) stops where it's pushed, so crowds come to rest. A step never takes a walking unit into a blocked cell (`update-units.sh` slides it along the edge), since being pushed off its path could otherwise cut a tree's corner.

## Combat

- **Health:**
  - Units, buildings and monsters have `hp` and a `max_hp`.
  - A health bar (the free pack's bar) shows over anything damaged.
  - At 0, a unit dies: removed, with a death animation where the pack has one. A building is destroyed: it burns (`Particle FX`), is removed, and its cells free up.
- **Attacks:** a damage, a reach (melee or ranged), a cooldown in ticks, and a target. Ranged attacks fly as projectiles (arrows, acorns, bones, spells) and hit when they land.
- **Warriors:** controllable, with moving and attacking as separate orders, as in most RTS games, so a player can choose not to fight:
  - **Move** (right-click the ground, or the HUD's Move then a tap): walk there without stopping to fight, even when hit on the way. For slipping past a camp, pulling a hurt warrior back, or getting into position first.
  - **Attack** (right-click a monster): go to it and fight it until it's dead (or out of sight).
  - **Attack-move** (the HUD's Attack button, or the A key on desktop, then a click on the ground): walk there and fight whatever is met on the way, then go on.
  - **Idle** (no order, or arrived): attack monsters that come in reach, and fight back when hit.
  - **On a phone:** two HUD buttons, Move and Attack, each followed by a tap on the map or minimap (Attack on a monster attacks it; on the ground, it's an attack-move). Still no gestures. This replaces Phone play's planned single Move/Attack button.
  - Each is a `Command` (`Move`, and an `Attack { units, target }` or `AttackMove { units, x, y }`), applied in `apply-command.sh` like the rest.
  - **Sneaking:** Move means "don't start fights", not "unseen", but a unit walking under a Move order wakes a lair only from half its alert radius (see Raids), so a careful path can slip past one.
- **Archers** on guard towers and on keep levels 2 and 3 shoot the nearest monster in range by themselves. Archer units, if any, do the same.
- **Pawns and villagers** don't fight. Near a monster, villagers flee to their house.
- **Villagers die only with their house.** A player can't select or order a villager, so they couldn't protect one, and killing a player's first villager early would cut off their only income. Monsters can chase villagers and scare them home, but can't hurt them: they attack the house instead. When a house is destroyed, every villager living there dies with it. Raids threaten a player's income through their houses, which warriors and towers can defend.
- **Done in PR 2b (Melee):** `update-fights.sh` (who fights whom, and walking into reach) and `strike.sh` (the blows and the dead) run each tick around `update-units.sh` and `separate-units.sh`. A unit's health is its kind's `UNIT_INFO` `max_hp` less its `wounds`. Two choices made on the way:
  - "Out of sight" for a warrior's foe is out of its owner's sight: no unit of theirs within `SIGHT_RANGE` of it. The fog of war is local, so the sim works it out from units alone (buildings' sight comes with 2d).
  - A selection with warriors in it is a fighting group: the HUD offers Move and Attack, not the Build buttons, which only show for pawns alone. Both rows wouldn't fit a phone's HUD, and an Attack sends the group's pawns walking along.
- **Lockstep:**
  - Every attack, hit and death happens in the sim, in a fixed order (by id), using the sim's RNG from Rivals PR 3 for any randomness.
  - Projectiles are sim objects too, in the checksum.
  - Drawing only reads.

## Raids: when monsters come out

Monsters sit in their lairs until one of two things happens:

1. **They're bothered.** A player unit or building comes within a lair's alert radius (250 px, or 125 px for a unit walking under a Move order), or one of its monsters is hit. The whole lair then attacks the nearest of that player's units in sight. Monsters that chase too far from their lair lose interest and go back, so pulling a few at a time works.
2. **A raid begins.** Each map has a **raid script**, a list of `(tick, lair, how many, target)`. When a raid comes due, that many monsters leave the lair through the nearest entrance. They head for the nearest player village house (or the keep, once there are no houses) and fight what they meet. Raids get bigger as the game goes on, so the player can't wait forever.

Timed raids are the simpler of the two, and they make sure the monsters come to the player. The "bothered" rule is what lets the player go into the forest and fight on their own terms. Both are per tick and deterministic.

**Online,** both players are on the same team against the monsters. Each raid picks one player's village as its target (alternating, or the nearer one), so neither player gets every raid.

## Winning, losing and the stats

- **Winning:** killing every monster completes objective 8 (`OBJ_MAP_FINAL`) and ends the game in victory. The monsters are everyone's, so it completes for both players at once. The end screen offers Continue, to play on in the same game.
- **Losing:** a player whose main hall (every hall) is destroyed is out. Online, the other player plays on. The game is lost if both are out, or offline if you are.
- **The end screen:** Rivals PR 5's stats screen, with **monsters killed** filled in. That's counted per player, for the player whose warrior or archer struck the killing blow. Houses and villagers protected count only those still standing.

## Map files

Maps should become files of their own, so that new ones could be added without a new build, and perhaps sold as DLC if the game is published. **What a DLC map sells is the map itself:** its layout, and what's set on it (its lairs, raids, story and objective). It never sells access to enemies: every monster, building and lair prop is part of the game for everyone, and a DLC map only arranges them. Everything about a map is already in one `Map` value (name, preamble, spawns, tiles, lairs, entrances, rival script, final objective), but Winter's Edge is a constant in `src/models.sh` and `main.sh` names `DEFAULT_MAP` throughout. Two steps:

1. **A source file per map** (PR 5, with the second map), still compiled in. Nothing changes in play.
2. **Data files, loaded while the game runs** (PR 6), such as JSON. It waits for Raids and the second map, which still change what a map holds.
   - `Map`'s fields are `&'static` today, so they become owned (`String`, `Vec`).
   - **Online,** the lockstep sims only agree if both players have the identical map, so the match settles on a map and compares a hash of each player's copy before it starts.
   - **The limits of a map file:** it can only use the monsters, lair props and buildings the game already has. A new kind needs code and art, so it comes to everyone in a new version of the game, never as part of a DLC map.
   - **The art's license** (`assets/TINY_SWORDS_LICENSE.txt`) allows commercial projects, but not redistributing, reselling or repackaging the assets. So a map file holds only map data and names the game's own art, never a copy of the packs' pictures.
   - **In the browser,** a map file is fetched like the art, so it loads before the game starts.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests (fast unit tests for each new snippet, so `tests/mutate.sh` stays quick), a mutant for each new rule, and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [x] | 1. The king's forest | <ul><li>Load the Enemy Pack, with README steps for unzipping it.</li><li>Winter's Edge's forest: a ring of trees around clearings, with 3–4 entrances.</li><li>`Map::lairs` and `Map::entrances`.</li><li>The `MONSTERS` side: monsters placed at their lairs at reset, idle-animated, under the fog, and on the minimap.</li><li>Lair props.</li><li>No fighting yet.</li></ul> |
| [x] | 2a. Units take up space | <ul><li>Units are pushed apart when they overlap, and monsters can't be walked through (the two players' units are one side: they don't block each other).</li><li>Paths go around enemies standing still.</li><li>No fighting yet.</li></ul> |
| [x] | 2b. Melee | <ul><li>`hp` and `max_hp` for units and monsters, with health bars over anyone hurt.</li><li>Melee attacks: damage, reach and cooldown.</li><li>A unit at 0 hp dies and is removed.</li><li>Warriors' Attack order (`Command::Attack { units, target }`): right-click a monster, or on a phone the HUD's Attack button and then a tap on a monster. Idle warriors hit monsters in reach.</li><li>Monsters fight back when bothered (the alert radius, 250 px or 125 px under a Move order, or being hit), and go home past a leash distance.</li><li>"Monsters killed" counted.</li><li>A warrior can clear the goblins' camp.</li></ul> |
| [ ] | 2c. Ranged | <ul><li>Projectiles in the sim and the checksum: arrows, acorns, bones.</li><li>Archers on towers and keep levels shoot the nearest monster in range.</li><li>Ranged monsters (the Gnoll's bones).</li><li>Attack-move (`Command::AttackMove`): the A key or the Attack button, then a click on the ground.</li></ul> |
| [ ] | 2d. Buildings under attack | <ul><li>`hp` for buildings, with health bars.</li><li>Monsters attack buildings.</li><li>A destroyed building burns (`Particle FX`), is removed, and frees its grid cells.</li><li>Villagers flee to their house, and die only with it.</li></ul> |
| [ ] | 3. Raids | <ul><li>Each map's raid script: `(tick, lair, count, target)`.</li><li>Raiders leave through the nearest entrance and march on the nearest village house, then the keep.</li><li>Raids grow over time.</li><li>Online, raids alternate targets between the players.</li><li>A warning when a raid starts: a HUD message and a minimap ping.</li></ul> |
| [x] | 4a. Victory | <ul><li>Objective 8 completes for both players when every monster is dead (and at least one was killed, so a map without monsters is never won).</li><li>The end screen: Victory, with both players' stats and monsters killed, and Continue (play on) or Main menu.</li><li>Defeat when a player has nothing left (no units, no buildings): the end screen with Main menu only.</li></ul> |
| [ ] | 4b. Defeat | <ul><li>A player whose halls are all destroyed is out; the game is lost when no player is left.</li><li>The offline rival's build order also defends itself.</li></ul> |
| [ ] | 5. The boss and more monsters | <ul><li>The Troll boss (windup, attack, recovery) in the forest's heart.</li><li>The Hex Shaman (spell projectile and explosion) and the Slingshot Gnome.</li><li>Tuning: hp, damage and raid sizes.</li><li>A second map with a different final objective and layout (for example "Fend off the monsters who have breached the outer gates": lairs outside a walled town, raids through its gates) to check the map fields hold up.</li><li>Each map in its own source file (Winter's Edge moves from `src/models.sh` to `src/maps/winters-edge.sh`), still compiled in: step 1 of Map files.</li></ul> |
| [ ] | 6. Map files | <ul><li>Maps loaded from data files while the game runs (step 2 of Map files), so a new map needs no new build.</li><li>A map picker before a game, and `main.sh` using the picked map instead of `DEFAULT_MAP`.</li><li>A map file is checked when it's loaded: a bad one is refused with a message, never a crash.</li><li>Online, both players agree on the map, and the match is refused if their copies differ.</li></ul> |

## Decisions

Nothing is open right now. Add new questions here as they come up.

- **Rebuilding:** a destroyed house's ground is free again, and a new house there (or anywhere) is an ordinary one: it costs the usual gold and brings its one free villager. The villagers who died don't come back; the rest are bought again.
- **Villager deaths:** monsters can't kill a villager on its own, only by destroying its house, which takes all its villagers with it. "Villagers protected" counts the villagers still living, so a lost house's villagers no longer count. Nothing extra is subtracted.
- **Losing every house:** a player whose houses are all destroyed, with under a house's cost in gold, has no income left and can't rebuild. That's a way to lose to the monsters (not a build-order mistake), so no stipend: the player still plays on with what they have.
- **Sneaking:** yes: units walking under a Move order count with half the alert radius. Units attacking, attack-moving or standing idle, and buildings, count with all of it.
- **Alert radius:** 250 px, to tune. The rival's closest house can stand about 270 px from a monster, so much more than 250 would let its ordinary base wake the goblins' camp.
- **Paths through the forest:** units take the shortest path, even through the lairs. The clearings connect, so a long Move between opposite corners can cross them: that's the player's risk, avoided by moving in steps around the forest. No pathfinding changes.
- **Friendly fire:** none: archers and warriors never hurt either player's units.
- **Difficulty:** one setting for now, tuned on Winter's Edge. Easy and hard can come later.
