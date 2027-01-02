# EverKeep





https://github.com/user-attachments/assets/e5fbcfe3-342c-4f16-a1ff-845d4024c533





Plan: RTS game using [github.com/koreyhinton/sharecmd](https://github.com/koreyhinton/sharecmd) game server, macroquad game engine, https://pixelfrog-assets.itch.io/tiny-swords game assets.

Art: the game art isn't included in this repo because [its license](assets/TINY_SWORDS_LICENSE.txt) doesn't allow redistribution. Download the free Tiny Swords pack from https://pixelfrog-assets.itch.io/tiny-swords and unzip it into `assets/`. The monsters come from the paid Enemy Pack, sold on the same page, which the game also needs to start: unzip it and move its `Enemy Pack` folder into `assets/` (so `assets/Enemy Pack/Bear/Bear_Idle.png` exists). The ruined homesteads' collapsed house comes from the older **Update 010** version of the free pack: unzip that into `assets/` too, so `assets/Tiny Swords (Update 010)/Factions/Knights/Buildings/House/House_Destroyed.png` exists. Without it the game still starts, and the homesteads just have no rubble drawn.

Music: the game includes "[Crusade](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100884)" by Kevin MacLeod ([incompetech.com](https://incompetech.com)), licensed under [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/) (see [assets/CRUSADE_LICENSE.txt](assets/CRUSADE_LICENSE.txt)), and "[Epic Battle](https://freemusicarchive.org/music/butterflystudio/epic-battle/epic-battle/)" by butterflystudio, licensed under [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/) (see [assets/EPIC_BATTLE_LICENSE.txt](assets/EPIC_BATTLE_LICENSE.txt)), and, for the nights, "[Dark Fantasy Gothic Dungeon - Medieval RPG OST](https://freemusicarchive.org/music/tommaso-motteran/corrupted-kingdoms-dark-fantasy-music-collection/dark-fantasy-gothic-dungeon-medieval-rpg-ost/)" by Tommaso Motteran, from "Corrupted Kingdoms — Dark Fantasy Music Collection", licensed under [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/) (see [assets/NIGHT_LICENSE.txt](assets/NIGHT_LICENSE.txt)). None of the tracks is included in this repo. Download each from its page, convert it to Ogg Vorbis (macroquad doesn't play MP3), and save it in `assets/Music/` as `Crusade.ogg`, `Epic_Battle.ogg` and `Dark_Fantasy.ogg`, for example with `ffmpeg -i Crusade.mp3 -c:a libvorbis -q:a 5 assets/Music/Crusade.ogg`. The game plays on without a track that's missing.

# Gameplay

A starter RTS. Press Space (or Play) and pick a map to start (Winter's Edge, The Outer Gates, or any map file in `maps/`: see [Making a map](#making-a-map); quick matches online play Winter's Edge, and a friend's match plays the map its host picks), and Escape (or the **II** button in the top-right corner) to pause. Before each game, the map's story is told: how you came by its letter, on a dark strip over the grass, and the letter itself on a parchment below; click (or press Space or Enter) to begin.

- You start with one pawn and 500 gold, shown in the HUD along the bottom. The map has a spawn spot near each corner, and each game shuffles which players (or the offline rival) start at which.
- Select a pawn (or several) and the HUD offers **Build Main Hall** (bottom-right, 200 gold): a see-through hall follows the mouse, turning red where it can't go (on trees, units or other buildings, off the world's edge, or for a house, without room for its yard or a finished hall). Left-click to place it, or right-click (or its button, now **Cancel Placing**) to cancel. To build on ground the HUD covers, move the mouse to the bottom edge of the map (just above the HUD) and the view scrolls down until the spot comes up, or keep the mouse where it is and pan down with the keys; the minimap also moves the view without cancelling. The site is paid for and reserved at once; the selected pawns walk over and build it from the side they come from (so a tower put in a gap from the inside is built from the inside), hammering, which takes 20 seconds of work. It's drawn see-through, with a progress bar over it, until it's finished. A pawn sent elsewhere stops building; right-click the site to send it back.
- With a finished hall, your pawns can also **Build Village House** (100 gold, 10 seconds). Each house gets one of three pictures and a yard with a tree, a gold stone and a sheep, picked at random, so a house needs its yard clear too: open ground, away from trees and other buildings. A finished house brings out its first villager for free, so a house always means an income. Each house has a **plot** on its left and its right, two houses' widths along: placing a house, your free plots show as faint gold outlines, and the ghost snaps onto one near the mouse, glowing gold. A house on a plot makes the two **neighbors** (only your own finished houses count), takes its neighbor's picture, so a row looks like a set, with a short wooden fence linking each pair behind them, and has a row yard: its tree, gold stone and sheep in a row in front of it, so only its own ground and that row must be clear, and it fits between two houses too.
- Select a finished house and **Buy Villager** (75 gold, 5 seconds) for more; a house holds 4, each with a different tool (in a random order). A villager works on its own (you can't select or order it): with a pickaxe it mines the yard's gold stone, with an axe it chops the tree, and with a knife it slaughters the sheep, carrying the gold, wood or meat home (the sheep is back in its yard a couple of seconds later), and with a hammer it mends the house. Each villager pays you 10 gold for your protection each time it gets home with its load (a hammer, each time it's done mending), about every 10 seconds, or about every 8 in a house with a neighbor (one neighbor or two, the same), where it works and rests a fifth faster and walks a quarter faster, so a row of houses bustles; a selected house with a neighbor says so. A villager that runs home from a monster before it's done brings nothing. Whenever one of your villagers pays, a gold "+10" floats up from its house. So two half-full neighbors earn more than one full house, while a lone house stays the cheapest to fill.
- **Several at once:** double-click one of your buildings or units to select every one of yours of that kind on screen (a double tap on a phone). With several houses selected, **Buy Villager** buys one in each that has room and isn't busy, as far as your gold goes, the houses with a neighbor first; **Train Pawn** and **Train Warrior** do the same with several halls or barracks. The button is greyed out only when none of them can.
- Built something by mistake? Select it and **Sell**: it comes down over half its build time (under a progress bar), and then you get back everything it cost, upgrades included. A village house takes 2 seconds longer for each villager you bought living there: they leave first, one at a time, and each pays back what it cost as it goes; the free one stays until the house is down, and goes with it. Changed your mind? **Cancel Sell** stops it, and the building is back as it was (its builders go back to work); villagers who already left stay gone, and you keep the gold they paid back. A building can't be sold while it's training or upgrading.
- With a finished village house, your pawns can **Build Fieldhouse** (a training fieldhouse, 250 gold, 15 seconds), and with a finished fieldhouse, **Build Barracks** (300 gold, 20 seconds). Select a finished barracks and **Train Warrior** (250 gold, 15 seconds). A warrior is selected and moved like a pawn, but can't build: it fights (see **Fighting**, below). Select pawns and warriors together and they're a fighting group: the HUD offers Move and Attack, not the Build buttons.
- **Archers** come with upgrades, and stand on (or in) the building rather than being units you can select. Select a finished fieldhouse and **Upgrade Fieldhouse** (200 gold, 10 seconds): an archer moves into its yard, and your other buildings can have archers too. With a finished hall, your pawns can **Build Tower** (150 gold, 15 seconds); select the finished tower and **Man Tower** (100 gold, 5 seconds) to put an archer on top, making it a guard tower. Your main hall can **Upgrade to Level 2** (400 gold, 20 seconds) for one archer, then **Upgrade to Level 3** (600 gold, 25 seconds) for a second. A building can't train or be sold while it upgrades. A guard tower's archer and the hall's archers shoot the nearest monster within 320 px of the building's walls, all together (farther than any monster can throw), once a second (see **Fighting**); the fieldhouse's archer is a trainer and doesn't shoot.
- Click your finished hall (or drag a box over it) to select it, then **Train Pawn** (50 gold). The pawn takes 5 seconds, under a progress bar, then steps out next to the hall. A hall trains one pawn at a time, so the button is greyed out (as any button is when you can't afford it) until it's done. A greyed-out button that's on its way fills a bar along its bottom: the slowest of what it waits for, whether that's the gold (at your villagers' income), its building finishing what it's training or upgrading, or what it needs being built or upgraded. A plain grey button, with no bar, isn't coming yet: what it needs isn't started, you have no income to reach its cost, or its house is full.
- Click a unit to select it, or drag a box over units to select every one it touches (units win over buildings; clicking empty ground clears the selection), and right-click to move them. Once one of them walks near the screen's edge, the view glides over to center them (a group on its middle) and keeps them centered while they walk and stay selected (villagers walking their rounds never move it), and the minimap in the HUD's bottom-left shows the whole world and where you're looking.
- On the minimap, right-click to send your selected units anywhere in the world (the view follows them as they walk), and left-click or drag to look somewhere else. On a keyboard, the arrow keys or **W**, **A**, **S** and **D** pan the view (two at once diagonally); while you pan, the view stops following your units.
- **On a phone** (no right-click): with your pawns selected, tap **Move**, then tap the map or the minimap to send them there (tap **Cancel Move** to change your mind). With warriors selected, tap **Attack**, then a monster, to set them on it, or the ground to attack-move there. The HUD, the objectives bubble and the stats panel shrink to fit a small screen.
- **The offline rival** (red) starts like you, with a pawn and 500 gold, and follows the map's build order: on Winter's Edge, a main hall beside where it started, a village house with two villagers, a second pawn, after a minute a second house and four more villagers, then a fieldhouse, a barracks and a warrior, and last its archers: the fieldhouse's upgrade, a guard tower toward the forest, and the hall's two levels. It pays, waits for what it needs, and lives off its villagers' tribute, just as you do. Its warriors defend it: when a monster comes within 400 px of one of its buildings, they set on it, and with none left near, they go back to where the rival started.
- **Stats:** the **Stats** button in the top-left opens the king's town appraiser's comparison of you and the rival: villagers protected, houses protected, monsters killed (by your warriors' and archers' killing blows), and city value (what everything you have standing cost, plus 100 a villager). Click anywhere to close it.
- **The king's forest** fills the middle of Winter's Edge: a ring of trees around three clearings, with a way in from each side (marked on the minimap once you've explored it). Each clearing is a monsters' lair: the goblins' camp in the west, the bears' cave in the east, and gnolls and goblins around the dead tree in the middle, where the Troll waits. Monsters only show while in sight, like rival units, and as purple dots on the minimap. They stay at their lairs until bothered (see **Fighting**).
- **Overrun homesteads:** three ruined homesteads on Winter's Edge, one between each pair of bases on its left, right and bottom, are all that's left of the settlers the monsters overran before: a broken fence around a scorched floor, the rubble of a house, a skull and a bone. They're only scenery: the fence and the rubble block walking and building like the trees, and there's a way into each yard where its gate was.
- **The Troll**, Winter's Edge's boss, stays in the heart of the forest (it never raids) and wakes like the other monsters there. It has 1500 hp, and it winds up each blow for a second before swinging its club for 80 damage. Step out of its reach while it winds up and the blow misses. It lands all the same, and hits every pawn and warrior within 64 px of where it lands, so keep your warriors spread out. While it's awake and in sight, its health shows in a big bar across the top of the screen, and a banner says when it first wakes. Where it falls in sight, its body lies for a while. Each map sets its own boss, whether its raids bring the boss along, and its final objective: clear every monster (Winter's Edge's), clear one lair, or survive the nights.
- **The Outer Gates**, the second map: a town walled in by a wooden fence, with a gate in the middle of each side, a monastery in its very middle (scenery: no one's, so the monsters leave it alone and no one has to defend it, but it can't be built on or walked through), and the four spawn spots inside it. The monsters camp outside: the gnomes' village (Slingshot Gnomes, by their hut and tower) and the shamans' skull circle (Hex Shamans and spear goblins) to the north, and the den (goblins and a bear) to the south, where the **Minotaur** waits, a heavy brute with 4000 hp: it takes about nine warriors. The fence blocks walking and building like the trees, so raids come in through the gates. Here some raids **always come**, every night, greedy or not (more come after a greedy player, as on Winter's Edge), and on the third night the den's raid brings the Minotaur. A hall at level 2 and a manned tower hold the first night with a warrior or two, the second with four, and the Minotaur's with about nine; after it, the nights that keep coming take six warriors, then nine, and more each night. On this map the offline rival trains warriors as its gold comes in, to live through the nights. The final objective is to survive three nights: still standing at the third dawn, with a main hall built along the way, you've won (and the nights go on if you play on).
- **The Hex Shaman and the Slingshot Gnome** come with The Outer Gates. The Gnome fires acorns from its slingshot. The Shaman casts a hex that explodes where it lands, hitting every pawn and warrior within 56 px, so spread your warriors out against it as you would against the Troll.
- **Fighting:** right-click a monster (or, on a phone, tap **Attack** and then the monster) to set your selected warriors on it: they walk up and strike it until it's dead, or out of your sight. Every swing and throw is timed to its picture: a blow lands (and the health bar drops) as the swing connects, a thrown bone, acorn or hex leaves the hand at its release, and the one killed fades out where it fell as the killing blow lands. A foe that steps out of reach mid-swing dodges it. Pawns sent with them only walk there: pawns don't fight. A warrior with no orders strikes a monster that comes within reach, and hits back when it's hit. A warrior walking under a Move order (a right-click on the ground) doesn't stop to fight, even when it's hit, so you can pull a hurt one back. Anyone hurt shows a health bar; at none left, they die.
- **Attack-move:** press **Q** (or the HUD's **Attack**), then click the ground (or the minimap): your warriors walk there and take on any monster within 250 px on the way, then carry on. Pawns sent with them only walk.
- **Arrows and bones:** archers' arrows and the gnolls' bones fly, and hit when they land. A gnoll stands off and throws from up to 240 px away; a warrior it hits goes after it. A monster hit by an arrow wakes its lair, and a kill by your archers counts toward your monsters killed.
- **Monsters** stay at their lairs until bothered: when one of your pawns or warriors comes within 250 px of one of a lair's monsters (125 px walking under a Move order, so you can sneak past), or one of your buildings does, or one of them is hit, the whole lair sets on your nearest units. A monster led more than 500 px from its lair gives up and walks back, though it still fights back at whoever hits it from within its reach. A monster set on someone it can't get to turns on whoever's hitting it. Villagers are never fought. It takes two warriors to clear the goblins' camp, and three for the bears' cave or the gnolls and goblins at the heart of the forest; a boss holds its ground, so warriors crowding it can't shove it around.
- **Buildings under attack:** a bothered monster with no pawn or warrior in its sight goes for your buildings instead: the one that shot it, else the nearest. Hit it while it's at a building and it turns on whoever hit it. A hurt building shows a health bar, and burns once it's down to half (main hall 1200 hp, a village house 300, a fieldhouse or barracks 500, a tower 400). At none left it's destroyed: it blows up and burns out, its ground is free, nothing is paid back, and a house's villagers all die with it. So a guard tower within range of a lair draws the lair out onto it.
- **Villagers flee:** a villager with a monster within 250 px of it, or of its house, drops its work and runs home, and stays in until the monster's gone. Monsters never hurt villagers, only their houses.
- **Raids:** the night falls at 7, 12 and 17 minutes, for 4 minutes each, with a minute of dawn between, and then goes on falling every 5 minutes for as long as you play. Each night has a **lure**: 8 villagers the first night, then 12, then 16, and 4 more each night after. Stay at or under it and the forest leaves you alone. Have more villagers than that at any time during a night (selling a house afterwards doesn't take it back) and the night's raids come for you: new monsters out of their lairs, one more for every 3 villagers you're over, marching on your nearest village house (then your keep), fighting any pawn or warrior they meet. Online, they go after the greedier of the two players (a tie is picked at random), and they never go after the other player's buildings until the target has none left, though they fight back at a tower that shoots them, and break through any building walling off their target, whoever's. With the near gates plugged, they go round the fence to an open one. Raiders fight to the death, with no leash, but a lair you've cleared sends no more raids. A banner says when a raid has come and whose village it's after, and a ring on the minimap marks the lair it came from. After the third night, the third night's raids come again every night, each one monster bigger than the time before. The offline rival stays at 6 villagers, so it never draws a raid itself.
- **Under attack:** whenever any of your buildings, pawns or warriors is hit, a red dot pulses on the minimap where it happened (for 5 seconds after the last hit there), so a fight at a side gate doesn't go unnoticed. When an attack starts after 20 seconds of quiet, a horn sounds and a banner says "Your village is under attack!" for a few seconds. A long fight sounds the horn only once.
- **Nights:** the map darkens over the 20 seconds before a night falls and lightens over the 20 seconds after dawn (the HUD and the minimap stay bright), and the battle music crossfades into the night's. Beside your gold, the HUD says whether you're **Lean** (green) or **Gluttonous** (red), with a countdown: "night in 1:23" by day, against the coming night's lure, and "dawn in 2:40" at night, held for the rest of the night once you've gone over. On a phone it moves down to the hint's line. There's always a next night to count down to.
- The map is edged with trees. Units walk around trees and halls (A* pathfinding, from orc's pathfinding library), and a unit sent into the trees stops at their edge. Units take up space: a group spreads out where it stops, and a unit walks past your own (or the rival's) units, nudging them aside, but can't walk through a monster, and finds its way around any monster standing still. A hall can't be built on trees, on a unit (other than the pawns you're building it with, who step out to build it), or hanging off the world's edge, and new pawns step out onto open ground.
- **Fog of war:** ground you've never explored is black, and ground you've explored but can't see right now is dimmed. Your units and halls see 300 px around them, with soft edges. Rival units only show while in sight; rival buildings stay drawn once you've seen them. The minimap shows the same fog.
- **Objectives** are listed in the bubble in the top-right, under the map's name (Winter's Edge or The Outer Gates). The bubble starts closed, showing only the next objective you haven't done; click its **+** to list them all, and **-** to close it again. The first is to build a main hall, checked off once one of yours is finished. The second is to find the rival's main hall: once it comes into the sight of one of your units or halls, it's checked off, for you only. Offline, that's the hall the rival builds near its start. Next comes the path to a warrior: building a village house and buying a villager (checked off as you do them), then a training fieldhouse, a barracks and a warrior, and last the map's own final objective (on Winter's Edge, "Clear the king's forest"; on The Outer Gates, "Fend off the monsters who breached the outer gates"). On Winter's Edge, the map's final objective is checked off for both players once the last monster is killed, the Troll among them.
- **The end of the game:** when the forest is clear, the end screen says so (**Victory**) and shows both players' stats. **Continue** plays on in the same game, and **Main menu** leaves it (online, your friend's game then ends too). Once you've finished a main hall, losing your last one (burned down by monsters, or sold) puts you **out**; before your first, you're out only with nothing left, no units and no buildings (say your only pawn walked into a lair). Out, your village falls: every building of yours burns down to a ruin, its villagers with it, and your pawns and warriors are gone. It's **Defeat**, with only **Main menu**. Offline the game waits behind the end screen. Online, the other player plays on alone: a banner tells them "The other village has fallen", and their game leaves the match and goes on offline, so they can still clear the forest. (If both players are out, both have lost.)
- **Pausing, saving and leaving:** the pause screen offers **Resume** (or Space, or Escape again), **Save game** and **Leave game**. Leaving asks first (**Stay**, **Save and leave** or **Leave**; Escape stays), so a stray press never loses a game. Online the match plays on while you're paused, and there's no saving.
- **Saved games:** **Save game** writes the game to a file of your choosing (the system's save dialog on desktop; in the browser it downloads, named for its map and how far in it is), as many as you like, from any map. **Load game** on the main menu opens one (the system's file dialog, or the browser's file chooser) and the game picks up paused, exactly where it was: the sim's state (its checksum the same), the ground you'd explored and your view. A file that isn't a save, a save from another version of the game, or a damaged one is refused with a message. A save names its map (and a hash of it), so a save on a map file that's since gone, or changed, is refused too.

## Multiplayer

Two players can play over [sharecmd](https://github.com/koreyhinton/sharecmd)'s lockstep server. Every order (placing a hall, training a pawn, moving) is a command. Each client sends its commands for a turn to the server, and both clients run both players' commands on the same turn. With the same seed from the server, both simulations stay in step. The HUD shows a checksum of the game state, which should match in both windows.

Start the server from a sharecmd checkout (its `build.sh` also needs `../orc`):

```bash
./build.sh
go run . -mode server -addr :8080
```

Then start two clients:

```bash
cargo run -- --server http://localhost:8080
```

Choose **Multiplayer** in each, then one of:

- **Quick match** pairs you with whoever is waiting, or waits for the next player.
- **Play with a friend** asks which map to play, then starts a private match and shows its 5-character join code while it waits (up to 10 minutes, by default). **Cancel** (or Escape) stops waiting.
- **Enter code** joins a friend's match, on the map they picked (its story is told once the match starts). Type the code on the keyboard or tap the on-screen keys; a code never has the easily mixed up 0, O, 1, I or L. If your copy of their map differs from theirs, or you don't have it, the match ends before it starts and both of you are told why.

A friend's match needs a sharecmd server recent enough to have join codes; with an older one, the game says it needs updating.

The Multiplayer button only shows on desktop when `--server` is given. In the browser it connects to port 8080 on the page's host, or to `?server=URL`.

The websocket and HTTP code comes from orc's Rust ws library (`ORC_WS`, set in `orc-env.sh`), adapted from sharecmd's Rust demo client. Paths come from orc's pathfinding library (`ORC_PATHFINDING`), whose A* breaks ties the same way on every machine, so both players' units take the same paths.

## Making a map

A map is a file of data, in [RON](https://github.com/ron-rs/ron), in the `maps/` folder next to the game: every `*.ron` file there joins the map pick when the game starts. Winter's Edge (`maps/winters-edge.ron`) and The Outer Gates (`maps/outer-gates.ron`) are map files too, built into the game so it always has them; copy one to start from. A map only arranges what the game already has: its monsters, lair props, landmarks and buildings, by name (`TorchGoblin`, `GoblinHut`, `Monastery`, and a building in the rival's script lowercase, as `main_hall` or `house`). It names the game's art, never a copy of it, so a map file is safe to share.

```ron
Map(
    name: "My Map",                          // its name in the pick, and its own: no two maps share one
    final_objective: "Clear the valley",     // the objectives bubble's last line
    intro: "...", preamble: ["..."],         // the story told before the game
    spawns: [Vec2(700.0, 560.0), ...],       // where players start: at least 2
    tiles: ["TT....", ...],                  // a row per 64 px: T a tree, F a fence, . open
    lairs: [Lair(pos: Vec2(..), monsters: [(TorchGoblin, Vec2(56.0, -50.0))], props: [(GoblinHut, Vec2(..))])],
    landmarks: [(Monastery, Vec2(2048.0, 1600.0))],
    entrances: [Vec2(..)],                   // marked on the minimap
    rival_script: [RivalStep(turn: 0, order: Build(main_hall, Vec2(250.0, 0.0))), ...],
    raids: [Raid(night: 0, lair: 0, count: 2, boss: false, always: false)],
    boss: Some(Boss(lair: 1, kind: Troll, offset: Vec2(100.0, 20.0), name: "The Troll")),
    objective: ClearAll,                     // or ClearLair(n), or Survive(n)
)
```

The world is 4096 by 3072 px. `//` comments are fine anywhere. When the game starts, a map file that can't be played is left out, and the map pick says why, naming the file: it doesn't parse (with RON's line and column), it has no name or another map's, fewer than 2 spawns, more rows than fit the world, something outside the world, a lair holding a pawn or a warrior, a boss or raid from a lair it doesn't have, a raid on a night past the third, an objective of a lair it doesn't have or of surviving no nights, or a rival training what no building trains.

Online, a friend's match plays the map its host picks, if the friend has an identical copy of it (the game compares a hash of each copy's data, so comments and spacing don't matter); if not, the match ends before it starts and each player is told why. In the browser, the game fetches the map files listed in `maps/index.json`, which `build-web.sh` writes.

## Build and run

`src/main.rs` is generated, so run the generator first, then start the game with cargo. The generator expects [orc](https://github.com/koreyhinton/orc) to be cloned next to this repo (`../orc`). The orc library versions it asks for are set in `orc-env.sh`; if the build fails with `invalid orc animation version specified`, check out the orc version that matches, or update `orc-env.sh` (and the code) to the version you have.

```bash
./build.sh
cargo run
```

## Tests

```bash
./test.sh
```

`test.sh` runs `build.sh`, generates each `tests/*.test.sh` into a `tests/*.rs` file (gitignored, like `main.rs`), then runs `cargo test`. Like the build, it expects orc at `../orc`. The tests don't open a window or need the game art: they stub out macroquad's draw calls and check what would have been drawn.

To run one test, run `./test.sh` once to generate the test files, then pass a name filter to cargo:

```bash
cargo test --test lockstep same_seed
```

### Mutation tests

```bash
./tests/mutate.sh                   # every mutant (CI runs them all, in shards)
./tests/mutate.sh --changed         # only the mutants your changes against main can affect
./tests/mutate.sh --name ghost      # only mutants whose name matches; add --list to just list them
./tests/mutate.sh --shard 0/4       # every 4th mutant, from the first: 0/4 to 3/4 cover them all
```

These check the inverse: that the tests fail when the game is wrong. Each mutant is a copy of the scripts with one `sed` edit. It either removes a snippet entirely (as if it were never written, the state the tests were first written against) or adds one bug, such as a hall that costs nothing or a minimap that ignores units. Tests run against each copy, and every mutant must make at least one test fail. A mutant that survives means a gap in the tests; the script prints which test killed each mutant. It shares `target/` with the normal build. Add a mutant to `tests/mutate.sh` when you add a feature.

To keep it quick, a mutant runs only the test binaries that cover the files it edits (`tests_for` in `tests/mutate.sh`), and skips the slow tests (`RN_SLOW`, the full flow). So each mutant needs a fast test that kills it, often a small unit test file that inlines just the snippets it covers, such as `tests/hud.test.sh` or `tests/preamble.test.sh`. A few integration mutants (marked `all`) run every test, the full flow included. The whole suite takes a few minutes; locally, `--changed` is usually enough, and CI runs it all.

On Linux, the `audio` feature needs ALSA's development files to build (`sudo apt install libasound2-dev`).

CI (`.github/workflows/rust.yml`) checks out orc's `main` next to this repo and runs `./test.sh` and `./tests/mutate.sh` on pushes and pull requests to `main`. The mutants are split across 4 jobs running side by side (`--shard`), and the built dependencies are cached from `main`.

## Web build

Add the wasm target once with rustup, then build. `build-web.sh` runs the generator, builds `everkeep.wasm`, and copies it and orc ws's browser plugin (`orc_ws.js`) next to `index.html`, and lists the map files in `maps/` beside the built-in ones in `maps/index.json`.

```bash
rustup target add wasm32-unknown-unknown
./build-web.sh
python3 -m http.server
```

Then open http://localhost:8000. Opening `index.html` straight from disk won't work because browsers block loading the wasm file from `file://`.

License: code is AGPL-3.0 (see LICENSE). Game art and music are not covered and remain under their own licenses (see [assets/TINY_SWORDS_LICENSE.txt](assets/TINY_SWORDS_LICENSE.txt), [assets/CRUSADE_LICENSE.txt](assets/CRUSADE_LICENSE.txt), [assets/EPIC_BATTLE_LICENSE.txt](assets/EPIC_BATTLE_LICENSE.txt) and [assets/NIGHT_LICENSE.txt](assets/NIGHT_LICENSE.txt)).

## Macroquad book game

Before the RTS, this repo was used to work through the macroquad book, which produced a small shooter game. It can be referenced as a simple, complete example of the code style used here. See [macroquad_book_changelog.md](macroquad_book_changelog.md) for the commits, the chapter each one covers, and how to check out and run the finished game.
