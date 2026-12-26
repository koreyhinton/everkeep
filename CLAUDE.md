# everkeep

An RTS game in Rust with macroquad. The Rust source is generated: bash scripts print Rust code, assembled with [orc](https://github.com/koreyhinton/orc) (cloned at `../orc`).

## Build and run

```bash
./build.sh   # runs src/main.sh, formats with rustfmt, writes src/main.rs
cargo run
```

- `src/main.rs` is generated and gitignored. Never edit it; edit the `.sh` files and run `./build.sh`.
- `build.sh` keeps the last good `main.rs` if rustfmt fails.
- `main.sh` prints `#![allow(non_snake_case)]` because orc names like `mn_join_Post` aren't snake case.
- `./test.sh` generates `tests/*.test.sh` into `tests/*.rs` (gitignored) and runs `cargo test`. Run `. ./orc-env.sh` before generating one test file by hand.
- `tests/mutate.sh` checks that the tests fail when a snippet is missing or broken; every mutant must be killed. Locally, run `--changed` (only the mutants your changes against `main` can affect) or `--name <pattern>`, with `--list` to see what would run; CI runs them all. A mutant runs only the test binaries `tests_for` maps its files to, without the slow tests in `RN_SLOW`, so give each new mutant a fast test that kills it (a small unit test file inlining just its snippets, like `tests/hud.test.sh`, when the big `rts_flow` is the only other option). Mark a mutant `all` only when it should be caught by the full flow. Every mutant runs all the fast tests in its binaries, so keep them fast (well under a second): a long play-through goes in `RN_SLOW`, with a small test for each rule it checks.
- `src/models.sh` prints the game's constants and types (World, Unit, Command, ...). `main.sh` and the tests both print it, so snippets compile against the same definitions everywhere.
- Each map's data is a file of its own in `src/maps/` (Winter's Edge is `src/maps/winters-edge.sh`, its `DEFAULT_MAP`), printed right after `src/models.sh` by `main.sh` and every test. A map file holds data only, like a model file (`orc check` doesn't look in `src/maps/`, so keep `fn` out by hand); the `Map` type and its parts stay in `src/models.sh`, shared by every map.
- Models hold no behavior: no `fn`, `impl` methods or constructors (`orc check` fails on them; run `../orc/lib/src/main/bash/com/koreyhinton/cli/orc check`). Per-kind facts are data tables (`BUILDING_INFO[kind as usize].cost`), new values come from default consts (`Unit { id, owner, pos, target: pos, ..NEW_PAWN }`, `NEW_BUILDING`, `NEW_WORLD`), and anything that computes or decides is a snippet `main.sh` calls (`can-place.sh`, `unit-sheet.sh`).

## Assembling code with orc

- `src/main.sh` is the app. It prints the program and inlines snippets with backticks: `` ` ./update-units.sh ${v}units_ ` ``.
- Snippets (`src/*.sh`) print straight-line Rust that works anywhere it's inlined. Follow orc's rules in `../orc/CLAUDE.md`.
- `v` is the bash namespace variable. `main.sh` sets `v=${1:-mn_}`, and each snippet takes its namespace as `v=$1`.
- Map a snippet's inputs to Rust names in `main.sh` with exports (`export ${v}units_Units=world.units`). Inside the snippet, bind them with `. ${NSMAP}/bind ${v} Units DeltaT` and use them as `${!units}`, `${!delta_t}`.
- Outputs left unmapped get the namespaced name (`mn_join_Post`).
- In `main.sh` (not the tests), when every name a snippet binds would map to a variable made only for that call, skip the exports and give those variables the snippet's namespaced names (`let ${v}my_Input = ...` before `` ` ./my-snippet.sh ${v}my_ ` ``), so the call site shows which snippet they feed. Keep exports for anything else the program uses (`world.units`).
- App snippets don't need orc's interface header comment. That's only for reusable snippets added to the orc library.
- orc libraries used: animation (`ORC_ANIMATE`), the Rust ws client (`ORC_WS`) and A* pathfinding (`ORC_PATHFINDING`), all set in `orc-env.sh`. Their `models.sh` run between heredocs in `main.sh` (and pathfinding's in the tests too, since `World` holds a `PathGrid`) so a version mismatch stops the build.
- Snippets never call other snippets, so `main.sh` calls `block-enemies.sh` (the grid with the other side's standing units in it), `leave-blocked.sh` (a unit standing in a blocked cell, under a building put up on it, paths from the nearest open cell), orc's `find-path.sh` on that grid, then `apply-path.sh`, for each unit marked `repath` after a turn's commands, and, each tick, `update-fights.sh` (who fights whom, and walking into reach) before `update-units.sh`, then `separate-units.sh`, `shoot.sh` (the buildings' archers), `fly.sh` (what's in flight lands), then `strike.sh` (the blows, the throws and the dead), and runs `can-place.sh` before `apply-command.sh` for each building order (and for the ghost under the mouse). The tests repeat those loops.
- Snippets drive loops with flags, not `return`, `break` or `continue`.

## The sim is lockstep

Multiplayer runs both players' sims on each machine (see README "Multiplayer"), so they must stay identical.

- Input snippets only push `Command`s to `world.outbox`. `apply-command.sh` (one command at a time, after `can-place.sh` checks a building order's site) is the only place that changes units, buildings, gold or `next_id`, except for `update-buildings.sh`, which builds and trains a tick at a time (and adds a trained pawn, villager or warrior). `update-villagers.sh` runs each villager's round and pays its tribute, once a turn after the commands. A building's upgrades (an upgraded fieldhouse, a manned tower, a hall's levels) are rows in its `BUILDING_INFO` `upgrades`, bought in order by `Command::Upgrade`; their archers are drawn on the building (`draw-world.sh`), not units. Those whose upgrade `shoots` fire arrows (`shoot.sh`), and a ranged kind's strike (its `UNIT_INFO` `missile`, a gnoll's bone) is thrown (`strike.sh`): both go in `world.projectiles`, sim objects in the checksum, which `fly.sh` lands. A monster's `foe` can be a building's id (units and buildings share `next_id`), reached at its footprint's nearest point: its blows (`strike.sh`) and what it throws (`fly.sh`) add to the building's `wounds`, and `update-buildings.sh` destroys a building at its `BUILDING_INFO` `max_hp` the way a sold one comes down, but paying nothing back, taking every villager living in it, and leaving a `Ruin` in `world.ruins` (sim state, in the checksum) burning for `RUIN_TICKS`; `draw-damage.sh` draws the health bars, the flames and the ruins. Random picks (a house's picture and yard, a villager's tool) come from `world.rng` through the SplitMix64 step that `models.sh` describes (`RNG_GAMMA`), never anything else. `update-objectives.sh` is the only place that sets `world.objectives`, each player's completed `OBJ_` bits. `world.grid` (the pathfinding grid) starts from the map's trees and its lairs' props in `world-reset.sh`, and `apply-command.sh` blocks a new building's cells and its yard's trees and gold stones. A unit standing on a site blocks it (but the pawns sent to build it: `can-place.sh`'s `Builders`), so keep `rival_script` sites clear of where units step out and wait, or the script waits forever. Offline, `main.sh` loops the outbox straight back as the current turn's commands, alongside the rival's: `rival-orders.sh` turns the map's `rival_script` into player 1's commands each turn, from sim state only.
- Sim snippets (`rival-orders.sh`, `can-place.sh`, `apply-command.sh`, `update-villagers.sh`, `block-enemies.sh`, `leave-blocked.sh`, orc's `find-path.sh`, `apply-path.sh`, `update-fights.sh`, `update-units.sh`, `separate-units.sh`, `shoot.sh`, `fly.sh`, `strike.sh`, `update-buildings.sh`, `update-objectives.sh`, `world-reset.sh`) run in fixed `TICK_SECS` steps and may only depend on commands and sim state: no frame time, mouse, screen size (except `world-reset.sh`'s starting view), clock or `HashMap` order.
- Selection, placing, moving and attacking (`world.moving`, `world.attacking`, after the HUD's Move or Attack), whether the end screen has shown (`world.outcome_seen`, from `outcome.sh`), the drag, the view (whether it's following the units walking, `world.following`, and what keeps it on its spot when the window is resized, `world.view_size`, `view_aim` and `view_shown`, all from `update-scroll.sh`), whether the quest bubble or the stats panel is open (`world.objectives_open`, `world.stats_open`), the stats themselves (`count-stats.sh`, computed from sim state for the panel) and the fog of war (`update-fog.sh`, `draw-fog.sh`, `world.explored`, `Building::seen`) are local and never go through commands or the checksum. Each player computes only their own fog, every frame.
- Monsters are units owned by `MONSTERS` (2), placed at the map's `lairs` by `world-reset.sh`, each with its `lair` index and its `post` (where it goes back to). A unit's health is `UNIT_INFO[kind].max_hp` less its `wounds`, so a new unit from `..NEW_PAWN` starts unhurt whatever its kind. A test that makes a monster by hand sets its `post` to where it stands, or it walks off to (0, 0). For units taking up space, both players' units are one side and the monsters the other: only the other side is solid and blocks paths. The per-player arrays (`gold`, `objectives`, `start`, stats) have only two entries, so never index them with a unit's `owner` unless it can't be a monster.
- `tests/lockstep.test.sh` checks determinism and the command rules.

## The multiplayer screens

- The multiplayer menu, the Enter code screen and the notices (waiting, the match ended) draw their own buttons, since the main menu's `root_ui()` skin is too big for a phone. `main.sh` builds `menu_buttons` for the current state just before drawing (empty on other screens); `press-button.sh` clicks the ones drawn last frame and `draw-menu-buttons.sh` draws them. `tests/join.test.sh` checks them at phone sizes.
- Close the websocket with `ws-close.sh`, never by only setting `ws.state`: in the browser it calls `everkeep_ws_close`, a small plugin in `index.html`, since orc ws has no close. A socket left open would send its old match's messages into the next one.

## Don't use `v` as a name

`bind` turns each name into a lowercase shell variable (`Vel` becomes `vel`). A bind name of `V` would create a shell variable `v` and overwrite the namespace, so later `${v}...` names in that snippet would come out wrong.

- Don't bind a name that lowercases to `v`, or to anything else the snippet uses in bash (`priv`, `bind_*`).
- Don't name a Rust variable `v`. Use a descriptive name such as `vel`, so it maps to a bind name that's safe.
