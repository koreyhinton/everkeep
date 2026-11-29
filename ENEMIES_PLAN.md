# Enemies plan

Monsters from the Tiny Swords Enemy Pack, for the map's final objective. On Winter's Edge that's "Clear the king's forest". The game ends when the monsters are all killed or the player is destroyed.

This comes after `RIVALS_PLAN.md`'s PRs 3–5. It needs:
- villagers and houses for the monsters to raid (PR 3)
- warriors and archers to fight with (PR 4)
- the end-game stats (PR 5), which "monsters killed" belongs to

Phone play (Rivals PR 6) can land any time. Its Move/Attack button gets its "Attack" here.

## The assets

The Enemy Pack is paid art, so like the free pack it isn't committed. Unzip `assets/purchased/Tiny Swords (Enemy Pack).zip` into `assets/`, and say so in the README.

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
- **New `Map` fields:**
  - `lairs`: the monster camps inside the forest. Each is a position, a list of monsters, and props such as a goblin hut, a cave, skulls and dead trees.
  - `entrances`: the gaps' positions, for raid routes and the minimap.
- **A third side:** monsters are units owned by `MONSTERS` (2), next to players 0 and 1. They run in the same lockstep sim, so every machine agrees on them. Gold and objectives stay per player.
- **Fog:** monsters show only in sight, like rival units, and lairs stay drawn once seen.

## Combat

- **Health:**
  - Units, buildings and monsters have `hp` and a `max_hp`.
  - A health bar (the free pack's bar) shows over anything damaged.
  - At 0, a unit dies: removed, with a death animation where the pack has one. A building is destroyed: it burns (`Particle FX`), is removed, and its cells free up.
- **Attacks:** a damage, a reach (melee or ranged), a cooldown in ticks, and a target. Ranged attacks fly as projectiles (arrows, acorns, bones, spells) and hit when they land.
- **Warriors:** controllable.
  - Right-clicking a monster attacks it.
  - Right-clicking ground (or "Move/Attack" on a phone) walks there and fights whatever is met on the way.
  - Idle, they attack monsters that come in reach.
- **Archers** on guard towers and on keep levels 2 and 3 shoot the nearest monster in range by themselves. Archer units, if any, do the same.
- **Pawns and villagers** don't fight. Near a monster, villagers flee to their house, or to the keep if their house is gone.
- **Lockstep:**
  - Every attack, hit and death happens in the sim, in a fixed order (by id), using the sim's RNG from Rivals PR 3 for any randomness.
  - Projectiles are sim objects too, in the checksum.
  - Drawing only reads.

## Raids: when monsters come out

Monsters sit in their lairs until one of two things happens:

1. **They're bothered.** A player unit or building comes within a lair's alert radius, or one of its monsters is hit. The whole lair then attacks the nearest of that player's units in sight. Monsters that chase too far from their lair lose interest and go back, so pulling a few at a time works.
2. **A raid begins.** Each map has a **raid script**, a list of `(tick, lair, how many, target)`. When a raid comes due, that many monsters leave the lair through the nearest entrance. They head for the nearest player village house (or the keep, once there are no houses) and fight what they meet. Raids get bigger as the game goes on, so the player can't wait forever.

Timed raids are the simpler of the two, and they make sure the monsters come to the player. The "bothered" rule is what lets the player go into the forest and fight on their own terms. Both are per tick and deterministic.

**Online,** both players are on the same team against the monsters. Each raid picks one player's village as its target (alternating, or the nearer one), so neither player gets every raid.

## Winning, losing and the stats

- **Winning:** killing every monster completes objective 8 (`OBJ_MAP_FINAL`) and ends the game in victory.
- **Losing:** a player whose main hall (every hall) is destroyed is out. Online, the other player plays on. The game is lost if both are out, or offline if you are.
- **The end screen:** Rivals PR 5's stats screen, with **monsters killed** filled in. That's counted per player, for the player whose warrior or archer struck the killing blow. Houses and villagers protected count only those still standing.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests (fast unit tests for each new snippet, so `tests/mutate.sh` stays quick), a mutant for each new rule, and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [ ] | 1. The king's forest | <ul><li>Load the Enemy Pack, with README steps for unzipping it.</li><li>Winter's Edge's forest: a ring of trees around clearings, with 3–4 entrances.</li><li>`Map::lairs` and `Map::entrances`.</li><li>The `MONSTERS` side: monsters placed at their lairs at reset, idle-animated, under the fog, and on the minimap.</li><li>Lair props.</li><li>No fighting yet.</li></ul> |
| [ ] | 2. Combat | <ul><li>`hp` for units, buildings and monsters, with health bars.</li><li>Attacks: damage, reach and cooldown, melee and ranged.</li><li>Projectiles in the sim: arrows, acorns, bones.</li><li>Death and destruction (freed grid cells, fire).</li><li>Warriors attack: right-click a monster, attack-move, and attack in reach when idle.</li><li>Archers on towers and keeps shoot.</li><li>Monsters fight back when bothered (alert radius, being hit), and give up and go home past a leash distance.</li><li>Villagers flee.</li><li>"Monsters killed" counted.</li></ul> |
| [ ] | 3. Raids | <ul><li>Each map's raid script: `(tick, lair, count, target)`.</li><li>Raiders leave through the nearest entrance and march on the nearest village house, then the keep.</li><li>Raids grow over time.</li><li>Online, raids alternate targets between the players.</li><li>A warning when a raid starts: a HUD message and a minimap ping.</li></ul> |
| [ ] | 4. Victory and defeat | <ul><li>Objective 8 completes when every monster is dead, and the game ends in victory.</li><li>A player whose halls are all destroyed is out; the game is lost when no player is left.</li><li>The end screen shows Rivals PR 5's stats with monsters killed.</li><li>The offline rival's build order also defends itself.</li></ul> |
| [ ] | 5. The boss and more monsters | <ul><li>The Troll boss (windup, attack, recovery) in the forest's heart.</li><li>The Hex Shaman (spell projectile and explosion) and the Slingshot Gnome.</li><li>Tuning: hp, damage and raid sizes.</li><li>A second map with a different final objective and layout (for example "Fend off the monsters who have breached the outer gates": lairs outside a walled town, raids through its gates) to check the map fields hold up.</li></ul> |

## Open questions

- **Rebuilding:** can a destroyed house be rebuilt, and do its villagers come back?
- **Villager deaths:** do villagers killed by monsters count against "villagers protected", or just not count?
- **Friendly fire:** none, assumed: archers and warriors never hurt either player's units.
- **Difficulty:** one setting for now, tuned on Winter's Edge. Easy and hard can come later.
