# Enemies plan

Monsters from the Tiny Swords Enemy Pack, for the map's final objective. On Winter's Edge that's "Clear the king's forest". The game ends when the monsters are all killed or the player is destroyed.

This comes after `RIVALS_PLAN.md`'s PRs 3, 4a and 5, with 4b (archers and towers) before combat. It needs:
- villagers and houses for the monsters to raid (PR 3)
- warriors (PR 4a) and archers (PR 4b) to fight with
- the end-game stats (PR 5), which "monsters killed" belongs to

Phone play (Rivals PR 6) is done. PR 2b (Melee) adds an Attack button beside its Move button, once warriors can fight (see Combat's orders).

Combat is three PRs, each playable on its own: 2b (Melee) fights hand to hand, so a warrior can clear a camp; 2c (Ranged) adds projectiles, the archers' shooting and attack-move; and 2d (Buildings under attack) lets monsters burn down buildings, which Raids (PR 3b) need. PR 3a first moves Winter's Edge into a source file of its own, so the raid script starts out there. Raids are then two PRs: 3b (the raids themselves) and 3c (Nights: how a night looks and sounds).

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
- **The lairs so far:** the goblins' camp (west), the bears' cave (east), and gnolls and goblins around a dead tree in the middle, where the Troll waits (PR 5a).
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
  - "Out of sight" for a warrior's foe is out of its owner's sight: no unit of theirs within `SIGHT_RANGE` of it. The fog of war is local, so the sim works it out from units alone (and their buildings, since 2d).
  - A selection with warriors in it is a fighting group: the HUD offers Move and Attack, not the Build buttons, which only show for pawns alone. Both rows wouldn't fit a phone's HUD, and an Attack sends the group's pawns walking along.
- **Done in PR 2c (Ranged):** `world.projectiles` holds what's in flight. `shoot.sh` fires the buildings' archers and `strike.sh` throws a ranged kind's missile (its `UNIT_INFO` `missile`), and `fly.sh` moves them each tick and lands them. Attack-move is `Command::AttackMove`, with a warrior's `heading`. Choices made on the way:
  - What flies follows its target and always hits it when it lands: no misses, and nothing else is hit (no friendly fire). If the target dies first, it lands where the target last was and hits nothing.
  - A building's archers shoot together, one reload (`ARCHER_COOLDOWN`) for the building, at the monster nearest the building within `ARCHER_RANGE` (320 px). The upgraded fieldhouse's archer is a trainer and doesn't shoot.
  - An attack-moving warrior takes on monsters within `ATTACK_MOVE_SIGHT` (250 px, the alert radius), then goes on, and the order ends where it was sent. Its pawns only walk.
  - A gnoll throws from 240 px. A hit wakes its lair, as a blow does, so a tower's arrow wakes the lair it hits; until PR 2d, though, monsters can't fight back against a building, so a guard tower in range of a lair picks it off.
  - On a keyboard, A presses the HUD's Attack button, so it's offered only when Attack is.
- **Done in PR 2d (Buildings under attack):** a building's health is its `BUILDING_INFO` `max_hp` less its `wounds`, and a monster's `foe` can be a building. `update-buildings.sh` destroys a building at its max_hp the way a sold one comes down, and leaves a `Ruin` (`world.ruins`) burning; `draw-damage.sh` draws the health bars, the flames and the ruins (Particle FX's `Fire_01` and `Explosion_01`). Choices made on the way:
  - Hit points: main hall 1200, village house 300, fieldhouse and barracks 500, tower 400, the same going up as finished. Tuning comes in PR 5.
  - A building within `ALERT_RADIUS` of a lair's monster (from its footprint) bothers the lair, as the Raids section has it. A bothered monster goes for a pawn or warrior in its sight first; with none, the building that shot it (if in its `MONSTER_SIGHT`), else the nearest building in sight. It keeps that building while it's in sight, but turns on a pawn or warrior that hits it, so warriors can pull monsters off a house. So the 2c tower cheese is gone: a tower that shoots a lair draws the lair onto it.
  - Reach to a building is to its footprint's nearest point, and a monster walks to that point (its path ends at the nearest open cell).
  - A destroyed building pays nothing back, its yard goes with it, and every villager living in it dies. It burns for `RUIN_TICKS` (4 s) as a `Ruin`, sim state in the checksum, though only drawn. A building also burns while under half its hp (drawing only).
  - A villager flees from a monster within `FLEE_RADIUS` (250 px) of it or of its house: it drops its chore, goes home, and rests there while a monster is near the house. Villagers aren't hidden inside: they wait at the door.
  - The offline rival's buildings stay out of `ALERT_RADIUS` of every monster from every start (checked by the lockstep test), so it never draws a lair out.
- **Lockstep:**
  - Every attack, hit and death happens in the sim, in a fixed order (by id), using the sim's RNG from Rivals PR 3 for any randomness.
  - Projectiles are sim objects too, in the checksum.
  - Drawing only reads.

## Raids: when monsters come out

Monsters sit in their lairs until one of two things happens:

1. **They're bothered.** A player unit or building comes within a lair's alert radius (250 px, or 125 px for a unit walking under a Move order), or one of its monsters is hit. The whole lair then attacks the nearest of that player's units in sight. Monsters that chase too far from their lair lose interest and go back, so pulling a few at a time works.
2. **A raid begins.** Each map has a **raid script**, a list of raids, each `(night, lair, count)`: the night it can come in, the lair it leaves from, and its base size. Each night has a **lure**, a number of villagers (the standard nights below). When a raid fires, new monsters spawn at its lair and take the shortest path to their target (the forest's ring brings them out through whichever entrance faces it), but only while that lair still has a monster of its own left: clearing a lair stops its raids, so the forest can still be cleared and the game won. Raiders fight to the death, with no leash, and never rejoin a lair. They attack only their target's buildings; once the target has none, they turn on the other player's, and with neither having any they go back to where they came out and stand there. They head for the target player's nearest village house (or the keep, once there are no houses) and fight what they meet.

Raids make sure a greedy player meets the monsters at home. The "bothered" rule is what lets the player go into the forest and fight on their own terms. Both are per tick and deterministic.

### Raids go after greed

Villagers are a player's only income, and nothing else caps how many a player can have, so an economy-only strategy would otherwise keep growing for free. Raids answer it: the monsters go after the wealth.

- **A player's greed** is the most villagers they had at any time during the night, not the count when it fires. Selling a house pays back everything, so a count taken at the moment would let a player sell just before a raid and rebuild after it.
- **The target** is the greedier player, if their greed is over the night's lure (strictly more than it). If both are over it with the same greed, `world.rng` picks one.
- **No one over the lure:** no raid, and no new monsters that night. Every raid is conditional: there are no mandatory raids, so staying lean is always safe.
- **When it fires:** the first tick a player's greed goes over the lure during its night, at most once. If no one does, it never fires.
- **Its size grows with greed:** `count + (greed − lure) / RAID_GREED` monsters (one more for every `RAID_GREED` villagers over, rounded down; 3 to start, so a village with no army yet isn't wiped out) (none extra when greed is under the lure), so every house past the lure needs defending too. A fixed size could be held off by a couple of towers while the economy kept growing.
- **The lure is a soft population cap.** A player who stays at it has a steady income and never draws a raid; going past it costs defense. Each night has its own lure, so later nights can allow more (say 8 villagers early and 16 later).
- **Raids still grow over time,** through later nights' counts, so a player can't wait forever.
- **Nights and dawns:** raids come only at **night**, with a short **dawn** between each two nights, when no raid can come. Dawns are short so they're a breather, not a free window to grow in.
- **Standard nights:** every map of a size has the same nights: how many, how long, the dawns between them, and each night's lure. The first night falls at 7 minutes, nights last 4 minutes with 1-minute dawns between, and there are 3 scripted nights, with lures of 8, then 12, then 16 villagers; after them a night falls every 5 minutes for ever, each lure 4 higher (PR 5e). A player learns them once ("drop to 8 to be lean") and it holds on every map. Maps differ in what comes out of the forest: which lairs, how many, and how fast the raids grow. A big map can have its own standard nights, set once here for every big map.
- **Lean or Gluttonous:** the HUD shows each player their own state: **Lean** (greed at or under this night's lure) or **Gluttonous** (over it), like an upkeep level, never the lure itself. It follows the rule the raids use: once Gluttonous in a night, a player stays Gluttonous until dawn, since selling then doesn't lower their greed. At dawn it shows their current count against the next night's lure. So the skill is reading the state and deciding before night falls: selling down to lean costs the night's tribute and the time to buy back at dawn, for the chance of not drawing a raid. There's no "Hunted" state for the greedier of two gluttonous players: the raid shows who it went after, and the other player can scout to find out.
- **Night feels dangerous:** the view darkens at night, and the music crossfades to a darker track, and back at dawn: "Dark Fantasy Gothic Dungeon - Medieval RPG OST" by Tommaso Motteran (from "Corrupted Kingdoms — Dark Fantasy Music Collection", https://freemusicarchive.org/music/tommaso-motteran/corrupted-kingdoms-dark-fantasy-music-collection/dark-fantasy-gothic-dungeon-medieval-rpg-ost/), licensed CC BY 4.0 like Crusade, in its own license file and not committed. The tint, the music and the HUD state are drawing only, computed from the tick and sim state, like the fog: local, and never in commands or the checksum. The warning when a raid starts still says a raid is coming; night only says one might.
- **No jitter:** nights are the same every game. Since the screen shows night, dawn and each player's state, knowing the map only tells a player what they can already see.
- **Offline,** the rival's build order stays under the lure (6 villagers on Winter's Edge), so a player who goes past it draws the raids. A rival build order that grows past the lure has to build its defenses first.
- Greed is counted from sim state only, so it stays in lockstep.

**Online,** both players are on the same team against the monsters, and the greedier player draws the raids, which also helps the one behind catch up.

## Winning, losing and the stats

- **Winning:** killing every monster completes objective 8 (`OBJ_MAP_FINAL`) and ends the game in victory. The monsters are everyone's, so it completes for both players at once. The end screen offers Continue, to play on in the same game.
- **Losing:** a player whose main hall (every hall) is destroyed is out. Online, the other player plays on. The game is lost if both are out, or offline if you are.
- **The end screen:** Rivals PR 5's stats screen, with **monsters killed** filled in. That's counted per player, for the player whose warrior or archer struck the killing blow. Houses and villagers protected count only those still standing.

## Bosses and map objectives

- **Each map has its own boss.** Winter's Edge's is the **Troll**, in the forest's heart (lair 1, the gnolls and goblins around the dead tree). Another map's boss can be any monster kind: every monster is part of the game for everyone, and a map only arranges them.
- **The Troll's big hit** comes in three parts, from its sheets: `_Windup` (the player sees it coming), `_Attack`, then `_Recovery` (it's open to a counter). `Extra/`'s `Troll Dead` sheet is its death.
- **Whether the boss raids is a map setting.** On one map it stays and guards its lair; on another it comes with the final raid. On Winter's Edge it stays in its lair.
- **Each map has its own objective kind,** not only its own wording: clear the forest (every monster dead, as `update-objectives.sh` checks today), clear one lair (its monsters, the boss among them), or survive (still standing after the last night). Today `Map.final_objective` is only the wording, and the rule is hard-coded. Winter's Edge stays "Clear the king's forest".
- **As map data** (PR 5a):
  - the boss: `Map.boss`, a `Boss` (its lair, kind, place in the lair and name), a monster of its own beside the lair's monster list, so a raid (whose monsters are the list's kinds) never makes another
  - its raiding: a flag on a `Raid` row (`boss: bool`, "this raid brings its lair's boss"), so a map wanting it on the final raid sets it on that row; a raiding boss is a raider like the rest, with its big hit
  - the objective: an enum (`ClearAll`, `ClearLair(lair)`, `Survive`), `Map.objective`, read by `update-objectives.sh`, with `final_objective` its wording
- **Decided in PR 5a:**
  - the Troll's numbers (kept in PR 5d's tuning): 1500 hp, 80 damage, 90 px reach, a 1 s windup and a 1.5 s recovery
  - the big hit splashes: its foe takes it, and every pawn and warrior within 64 px of where it lands (a building it's striking takes it too, but the splash spreads only to units)
  - stepping out of reach during the windup dodges it: the blow lands only on a foe still in reach, and splashes at its reach toward it. Winding up, the Troll stands its ground.
  - a boss that doesn't raid wakes like any lair monster (ALERT_RADIUS and the leash)
  - showing it's the boss: a big bar with its name across the top while it's awake and in sight, a banner when it first wakes ("The Troll is coming..." for a raid that brings it), and its death sheet where it falls in sight
  - the split: 5a the boss and the map settings, 5b the Shaman and the Gnome, 5c the second map, then 5d the tuning
- **Decided in PR 5b:**
  - the Hex Shaman and the Slingshot Gnome live on the second map, not Winter's Edge, which keeps its roster
  - the Shaman's hex explodes where it lands (its target there or not), splashing every pawn and warrior within 56 px (the Troll's rule), and leaves a blast drawn there; the Gnome's acorns hit only their target
  - the second map's objective is to survive the nights ("Fend off the monsters who breached the outer gates")
- **Decided in PR 5c:**
  - the second map, **The Outer Gates**: a walled town in the middle, its fence (a new `'F'` tile, drawn with `Extra/`'s Wooden Fence, blocking like a tree) with a 2-tile gate in each side, the four spawns inside it, and three lairs outside it: the gnomes' village (Slingshot Gnomes, with the Gnome Hut and Gnome Tower), the shamans' skull circle (Hex Shamans and Spear Goblins) and the den (goblins and a bear)
  - its boss is the **Minotaur**, in the den: a heavy brute with plain blows (4000 hp, raised from 900 after a playtest, where 9 warriors beat it too easily; 45 damage, 80 px reach; tuned in PR 5d), brought by the den's raid on the last night. Its pack has no death sheet, so it falls like the other monsters.
  - **some raids always come:** a raid row with `always` comes at its night's first tick whatever the greed, after the greedier player (a tie picked by the sim's random numbers), at its count plus any greed bonus, while its lair lives. Without them, a lean player would win a survive map by waiting, and the Minotaur would never come. Greed-only rows still come on top.
  - **offline Play asks which map** (`MAPS`, in `src/maps/index.sh`); online plays Winter's Edge until both players can agree on a map (PR 6)
  - the tuning, against both maps, is a PR of its own (5d)
- **Decided in PR 5e:**
  - the schedule lives in one sim snippet, `which-night.sh` (the latest night begun and the next), called before `update-raids.sh` and `update-objectives.sh` each tick and before `night-state.sh` each frame; the sim's clock counts up just before it, in `main.sh` (no longer in `update-raids.sh`)
  - `world.raided` is a list of the raids that came (`RaidSent`: night, row, tick, target), since a row can now come once a night
  - `Objective::Survive(n)` outlasts n nights; The Outer Gates' is 3
  - Winter's Edge's repeated raids stay greed-only (its last night's rows are), so a lean player is never raided there; The Outer Gates' always come
  - the economy harness: a lean player (each map's rival script without its warriors, a level 2 hall, its houses filled, then warriors back to back) played to each dusk. On the old 6-minute first night it had put everything into the town's defenses and had no warrior on the way, and a town with no warrior loses 2 houses to the first night's gnomes, so **the first night falls at 7 minutes** (7-11, 12-16, 17-21): by then the first warrior is in training. After that the economy is ahead (10 warriors by night 2's dusk, 19 by night 3's, against 4 and 9 needed)
  - the endless curve stays as decided in 5d: past the script, The Outer Gates' raids grow by 3 monsters a night (6 warriors hold night 4, 9 hold night 5, and more each night), while a lean player's income only grows with the lure if they add houses, so a long game ends eventually
  - the costs, build and train times, `RAID_GREED` and the lures are unchanged: the harness shows them inside their bands
  - left for later: only a finished hall keeping a player in; the Bear first in the den's raids
- **Decided in PR 5f:**
  - only a player's own finished houses make neighbors, and only exactly on the plot (positions are whole numbers, and placing snaps onto a plot); a rival's house next door does nothing, online or off
  - a neighbor house's villagers pay every 8 s (`NEIGHBOR_TRIBUTE_TURNS`) and work and rest a fifth faster; one neighbor or two, the same
  - who has a neighbor is its own small sim snippet, `neighbor-houses.sh`, worked out from the buildings each time and never stored (so nothing new in the checksum), called before `update-villagers.sh` each turn and before the HUD's snippets each frame
  - the plots a ghost can snap onto come from `house-plots.sh`, kept by `main.sh` only where `can-place.sh` passes, then `snap-plot.sh` snaps within `SNAP_RADIUS` (half a yard); a yard's props leave the plot beside it clear, whatever the yard and wherever the house stands against the grid
  - double-clicking one of your buildings selects all of yours of its kind on screen (a double tap on a phone), so bulk buying is a gesture away
  - a bulk click sends one command per free selected building, in order, as far as the gold goes (the sim turns away the rest); the button is greyed out only when none is free, and its bar follows the one free soonest
  - after the first playtest: plots are two houses' widths apart (256), not a yard; a house on a plot gets a row yard (its three props in a row in front), so only its footprint and the row must be clear, and the row clears its neighbors' props by a cell, so a house fits between two others
  - the speed-up shows: a neighbor house's villagers walk a quarter faster (`NEIGHBOR_SPEED`, a unit's `speed`, now in the checksum) and animate at that pace (`anim-pace.sh`), and every tribute paid pops a gold "+10", on a dark shadow, over its house (`watch-tribute.sh`, `draw-tribute.sh`, local)
  - after the second playtest: a villager pays as it gets home with its load (a hammer, as it finishes mending), so the "+10" comes with the delivery; its round was stretched to about 10 s (8 s with a neighbor) to keep income the same, the sheep comes back within the knife's rest, and the HUD's gold bar reckons each villager's next payment from where it is in its round. Buy Villager buys in the houses with a neighbor first, and a double click selects every unit of its kind on screen too
  - a house on a plot takes its neighbor's picture (the six random picks are still made, so the rest of a seed's game is unchanged), and `draw-world.sh` links each pair of neighbors with a short wooden fence behind them
  - the offline rival's build is unchanged (its houses aren't neighbors), so the balance bands don't move
- **Decided for PR 5f** (after 5e):
  - why: filling one house to 4 before building the next is the best economy (a villager in an empty spot is 75 gold and 5 s, a new house 100 gold, 10 s and a pawn's time, and tribute is per villager, so 2 half-full houses earn what 1 full house does); more houses already buy faster and spread a raid's risk, but nothing shows it
  - the answer is the WC2 idea, a tighter village works faster: neighbor plots, left and right, where only a house on a plot counts (never trees or other buildings), with faster tribute (8 s, 25% more) for a house with a neighbor. Two half-full neighbors out-earn one full house, while a lone house stays the cheapest to fill.
  - buying in bulk: the HUD's train and buy buttons act on every selected building of their kind
  - rejected: greed weighted by how full houses are (too confusing), a discount for buying several villagers at once, and raiders going for the fullest house
- **Decided in PR 5d:**
  - the tuning is split in two: 5d the fights (monster hp and damage, lair and raid sizes, the offline rival), then 5e the nights (lures, `RAID_GREED`, repeating nights, costs and build times)
  - the numbers come from the fight harness (the `balance_` tests) and playtests. From the first playtest: Winter's Edge's goblins and gnolls were far too easy and its bears a little; the Troll's hp is about right, but it got stuck (set on a pawn it couldn't reach, it ignored the warrior hitting it); with the Minotaur at 4000 hp, 9 warriors still beat it too easily, because it was shoved past its leash and hit all the way home
  - the monsters: Torch Goblin 170 hp and 18 damage (from 50 and 6), Spear Goblin 200 and 22 (60 and 8), Gnoll 130 and 20 (40 and 6), Bear 400 and 30 (300 and 25), Slingshot Gnome 130 and 16 (40 and 5), Hex Shaman 150 and 25 (70 and 15); the Troll and the Minotaur unchanged
  - the bands the harness holds: the goblins' camp beats 1 warrior and falls to 2; the bears' cave and the heart (without the Troll) beat 2 and fall to 3; the Troll beats 4 and falls to 6; The Outer Gates' gnomes beat 1 and fall to 2, its skull circle beats 3 and falls to 4, its den beats 2 and falls to 3, and the Minotaur beats 6 and falls to 9, costing 2 to 5
  - the Troll stays brutal: its splash punishes warriors bunched around it
  - the nights: a lean player is never raided on Winter's Edge; on The Outer Gates a lean town with its hall at level 2 and a manned tower holds the raids that always come with 2 warriors the first night, 4 the second and 9 the last (the Minotaur's), losing at most a house. A greedy town with no warriors loses houses every night.
  - The Outer Gates' raids that always come are smaller now that their monsters are stronger: the second night 2 gnomes and 1 shaman, the last night 2 gnomes, 1 shaman, and the Minotaur with 1 goblin
  - the offline rival on The Outer Gates trains warriors as its gold comes in, ten by the last night, and lives through all three nights from every start
  - **repeating nights** (for 5e): endless, scripted per map. After a map's scripted nights, a night falls every 5 minutes, each lure 4 higher, and the map's last night's raids come again, each 1 bigger than the time before. A map's `Survive` objective names how many nights to outlast (The Outer Gates: 3).

- **Decided in PR 6:**
  - the maps are RON files (`maps/*.ron`), so they keep their `//` layout notes and read much like the Rust they were; Winter's Edge and The Outer Gates are map files too, built into the game (`include_str!`) so it always has them, and any other map file in `maps/` joins the map pick (in the browser, those `maps/index.json` lists)
  - a map file that can't be played is left out, and the map pick says why, naming the file
  - online, a friend's match plays its host's pick, if the one joining has an identical copy (compared by a hash of its data, so comments and spacing don't count); otherwise the match ends before it starts, telling each player why. A quick match plays Winter's Edge. The players settle it in the match's turn 0 (`Command::MapAgree`), so both decide the same way from the same commands
  - a save names its map by name and hash (save version 2), so a save on a map that's gone or changed is refused with a message

## Map files

Maps should become files of their own, so that new ones could be added without a new build, and perhaps sold as DLC if the game is published. **What a DLC map sells is the map itself:** its layout, and what's set on it (its lairs, raids, story and objective). It never sells access to enemies: every monster, building and lair prop is part of the game for everyone, and a DLC map only arranges them. Everything about a map is already in one `Map` value (name, preamble, spawns, tiles, lairs, entrances, rival script, final objective), but each map is still a constant compiled in (Winter's Edge's `DEFAULT_MAP`, The Outer Gates' `OUTER_GATES`, listed in `MAPS`). Two steps:

1. **A source file per map** (PR 3a, before Raids), still compiled in. Nothing changes in play. Raids add the map's biggest field yet, its raid script, so it starts out in the map's own file instead of growing `src/models.sh`, and the second map (PR 5) gets a file of its own beside it.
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
| [x] | 2c. Ranged | <ul><li>Projectiles in the sim and the checksum: arrows and bones (acorns come with the Slingshot Gnome, in PR 5).</li><li>Archers on towers and keep levels shoot the nearest monster in range.</li><li>Ranged monsters (the Gnoll's bones).</li><li>Attack-move (`Command::AttackMove`): the A key or the Attack button, then a click on the ground.</li></ul> |
| [x] | 2d. Buildings under attack | <ul><li>`hp` for buildings, with health bars.</li><li>Monsters attack buildings.</li><li>A destroyed building burns (`Particle FX`), is removed, and frees its grid cells.</li><li>Villagers flee to their house, and die only with it.</li></ul> |
| [x] | 3a. A source file per map | <ul><li>Winter's Edge moves from `src/models.sh` to `src/maps/winters-edge.sh`, still compiled in: step 1 of Map files.</li><li>`main.sh` and the tests print it after `src/models.sh`, as they print the models.</li><li>Nothing changes in play: the lockstep tests and the checksum stay the same.</li></ul> |
| [x] | 3b. Raids | <ul><li>Each map's raid script: `(night, lair, count)`, and the standard nights, each with its lure.</li><li>Raids go after greed: the player with the most villagers over the night's lure (their most during the night). No one over it: no raid, and no new monsters.</li><li>Raiders spawn at their lair, only while it has a monster of its own left.</li><li>A raid's size grows with how far its target is over the lure (`RAID_GREED`).</li><li>Raiders leave through the nearest entrance and march on the target's nearest village house, then the keep.</li><li>Raids grow over time, through later nights.</li><li>A warning when a raid starts: a HUD message and a minimap ping.</li></ul> |
| [x] | 3c. Nights | <ul><li>The view darkens at night and lightens at dawn (`night-state.sh`, `draw-night.sh`), the map area only.</li><li>The HUD shows each player Lean or Gluttonous, with a countdown to dusk or dawn: by day against the coming night's lure, at night from the night's greed. After the third night there are no more nights for now (repeating ones can come with PR 5's tuning).</li><li>The night music, crossfaded in at dusk and out at dawn, with its license file and README steps.</li><li>All drawing only: local, never in commands or the checksum.</li></ul> |
| [x] | 4a. Victory | <ul><li>Objective 8 completes for both players when every monster is dead (and at least one was killed, so a map without monsters is never won).</li><li>The end screen: Victory, with both players' stats and monsters killed, and Continue (play on) or Main menu.</li><li>Defeat when a player has nothing left (no units, no buildings): the end screen with Main menu only.</li></ul> |
| [x] | 4b. Defeat | <ul><li>A player whose halls are all destroyed is out (`update-defeat.sh`, in the checksum): once they've had a finished hall, their last one gone, destroyed or sold; before that, nothing left. Their village falls: every building to a ruin, their units gone. The game is lost when no player is left.</li><li>Online, the survivor plays on alone: its game stops sending turns, takes back those it sent, and leaves the match for an offline game (`solo-switch.sh`), with a banner (`draw-fallen.sh`).</li><li>The offline rival defends itself: its warriors set on a monster within `RIVAL_GUARD_RADIUS` of its buildings, then go back to where it started (`rival-orders.sh`).</li><li>Helping a partner isn't free: a raider fights back at any building that shoots it, whoever's, and one walled off from its target (as near as it can get, still out of reach) breaks through the nearest building in its way (`update-fights.sh`).</li></ul> |
| [x] | 5a. The boss | <ul><li>The Troll boss (windup, attack, recovery) in the forest's heart: its big hit dodged out of reach and splashing, its big bar, its banner, and its body where it falls.</li><li>The map settings for it (see "Bosses and map objectives"): each map's boss, whether it raids, and its objective kind (clear all, clear a lair, survive), each tested on small test maps.</li></ul> |
| [x] | 5b. More monsters | <ul><li>The Hex Shaman (its hex explodes where it lands, splashing) and the Slingshot Gnome (its acorns).</li><li>For the second map: tested on test maps, not on Winter's Edge.</li></ul> |
| [x] | 5c. A second map | <ul><li>The Outer Gates (`src/maps/outer-gates.sh`, beside Winter's Edge's): a walled town with a gate in each side, lairs outside it, raids through its gates, won by surviving the nights ("Fend off the monsters who breached the outer gates"), with the Hex Shaman and the Slingshot Gnome.</li><li>The fence tile (`'F'`), the Gnome Hut and Gnome Tower lair props, and its boss, the Minotaur, which comes with the last night's raid.</li><li>Raids that always come (`Raid.always`), whatever the greed.</li><li>Offline Play asks which map (`MAPS`); the sim, the briefing and the drawing use the picked map.</li><li>The map checks (the rival's room, guard range, the ways in, the rival script) run on every map.</li></ul> |
| [x] | 5d. Tuning the fights | <ul><li>The fight harness: slow `balance_` tests in `tests/lockstep.test.sh` playing set fights on both maps (each lair, each boss alone, each night's raids against a town, and the offline rival through The Outer Gates' nights), printing how each went (`cargo test --test lockstep balance -- --nocapture`) and holding each inside its band.</li><li>The stuck Troll: a monster whose foe is out of its reach (somewhere it can't get to) turns on the pawn or warrior hitting it.</li><li>A monster going home fights back at whoever hits it from within its reach; a boss holds its ground against the players' units (it can't be shoved off past its leash); a building's archers measure their range from its footprint, as a monster's reach is to it, so ranged monsters can't outrange a tower.</li><li>The monsters' hp and damage, The Outer Gates' raid sizes, and the offline rival's warriors there.</li></ul> |
| [x] | 5e. Tuning the nights | <ul><li>Endless nights: after the scripted `NIGHTS`, one every `NIGHT_EVERY` (5 minutes), its lure `LURE_STEP` (4) higher, and the last scripted night's raids again each night, one bigger each time (`which-night.sh`, the schedule in one place; `world.raided` a list of `RaidSent`).</li><li>`Objective::Survive(n)`: The Outer Gates is won at the third dawn.</li><li>The economy harness (`balance_economy`: a lean player's purse at each dusk) and the nights' bands past the script; the first night moved to 7 minutes.</li></ul> |
| [x] | 5f. The village economy | <ul><li>Neighbor houses: each house has a plot on its left and right, two houses' widths along (`NEIGHBOR_GAP`, 256). A house built on one makes the two neighbors, takes its neighbor's picture, gets a row yard (its props in a row in front), and is linked to it by a short fence; a neighbor house's villagers work and rest a fifth faster and walk a quarter faster (one neighbor or two, it doesn't stack). Worked out from the buildings (`neighbor-houses.sh`), never stored.</li><li>Villagers pay as they get home with their load (a hammer as it finishes mending), about every 10 s (8 s with a neighbor), and a shadowed "+10" pops over the house (`watch-tribute.sh`, `draw-tribute.sh`, local); neighbor villagers animate at their pace (`anim-pace.sh`).</li><li>Placing a house shows the free plots and snaps the ghost onto one near the mouse (`house-plots.sh`, `snap-plot.sh`, local), glowing gold; a selected house with a neighbor says so on the HUD.</li><li>Buy Villager (neighbor houses first), Train Pawn and Train Warrior act on every selected building of their kind, one command each; a double click selects every unit or building of its kind on screen.</li></ul> |
| [x] | 6. Map files | <ul><li>Maps loaded from data files while the game runs (step 2 of Map files), so a new map needs no new build.</li><li>The map pick online (offline Play already asks, PR 5c): the players agree on the map before the match starts.</li><li>A map file is checked when it's loaded: a bad one is refused with a message, never a crash.</li><li>Online, both players agree on the map, and the match is refused if their copies differ.</li></ul> |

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
