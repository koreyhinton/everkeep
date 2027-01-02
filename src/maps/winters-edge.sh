#!/bin/bash

# Winter's Edge, the default map: its data only (a Map, the type from
# models.sh). Printed by main.sh and by the tests right after models.sh, so
# both compile against the same map. Prints Rust items only, no functions.

cat << 'EOF'

    // the default map: one spawn spot toward each corner of the world, with
    // room to build on every side of it
    const DEFAULT_MAP: Map = Map {
        name: "Winter's Edge",
        final_objective: "Clear the king's forest",
        intro: "As you enter the land surrounding the noxious woods, you break the royal family's seal on a message \
                meant for your arrival, unroll it, and read the words, words that are equally inspiring and troubling:",
        preamble: &[
            "\"New settlements are forming as far into the land as one can go, out to a place known in days past \
             as Winter's Edge. The royal family has sanctioned these settlements, in lands that once thrived before \
             the beasts arrived. These evil beas- nay, monsters! - have emerged from the deepest, uttermost, \
             uninhabitable pith of the forest to plunder and kill. The royal family applauds your bravery. May \
             divine protection be with you, and may the creatures of the Woods be condemned. Goodwill toward you, \
             as you go to a place where we cannot.\"",
        ],
        spawns: &[
            Vec2::new(700.0, 560.0),                     // top-left
            Vec2::new(WORLD_W - 700.0, 560.0),           // top-right
            Vec2::new(700.0, WORLD_H - 520.0),           // bottom-left
            Vec2::new(WORLD_W - 700.0, WORLD_H - 520.0), // bottom-right
        ],
        // trees along the edges, 2 or 3 deep, clear of the spawn spots, and
        // the king's forest in the middle: a ring of trees around three
        // clearings in a row (a lair in each), with a lane in from each
        // side. It keeps clear of the ground a base needs around every
        // spawn spot (the rival_script's, wherever its start spreads to),
        // with 16 rows or more for a base above it and below it.
        tiles: &[
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TT.................T...T...T..T.T....T...T..T.T...............TT",
            "TTT...........................................................TT",
            "TT............................................................TT",
            "TT...........................................................TTT",
            "TT............................................................TT",
            "TTT...........................................................TT",
            "TT...........................................................TTT",
            "TT............................................................TT",
            "TTT..........................................................TTT",
            "TT............................................................TT",
            "TTT...........................................................TT",
            "TT............................................................TT",
            "TT...........................................................TTT",
            "TT............................................................TT",
            "TTT...........................T..T............................TT",
            "TT............................T..T...........................TTT",
            "TT............................T..T............................TT",
            "TTT.................TTTTTTTTTTT..TTTTTTTTTTT.................TTT",
            "TT................TTTTTTTTTTTT....TTTTTTTTTTTT................TT",
            "TTT..............TTT......T..........T......TTT...............TT",
            "TT..FFFF.........TTT......T..........T......TTT.........FFFF..TT",
            "TT..F..F................................................F..F.TTT",
            "TT..F..F................................................F..F..TT",
            "TTT.FF.F.........TTT......T..........T......TTT.........F.FF..TT",
            "TT................TTT.....T..........T.....TTT...............TTT",
            "TT..................TTTTTTTTTTT..TTTTTTTTTTT..................TT",
            "TTT...........................T..T...........................TTT",
            "TT............................T..T............................TT",
            "TTT...........................T..T............................TT",
            "TT............................................................TT",
            "TT...........................................................TTT",
            "TT............................................................TT",
            "TTT...........................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TTT...........................................................TT",
            "TT............................FFFF............................TT",
            "TT............................F..F...........................TTT",
            "TT............................F..F............................TT",
            "TTT...........................FF.F............................TT",
            "TT...........................................................TTT",
            "TT............................................................TT",
            "TTT..........................................................TTT",
            "TT...............T..T...T.T....T..T....T.T..T.................TT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
        ],
        lairs: &[
            // the goblins' camp, in the west clearing
            Lair {
                pos: Vec2::new(1472.0, 1496.0),
                monsters: &[
                    (UnitKind::TorchGoblin, Vec2::new(56.0, -50.0)),
                    (UnitKind::TorchGoblin, Vec2::new(110.0, 40.0)),
                    (UnitKind::SpearGoblin, Vec2::new(-40.0, 60.0)),
                ],
                props: &[
                    (LairPropKind::GoblinHut, Vec2::new(-64.0, -56.0)),
                    (LairPropKind::SkullSpike, Vec2::new(-150.0, -40.0)),
                    (LairPropKind::Bones, Vec2::new(40.0, 90.0)),
                ],
            },
            // the heart of the forest, around the dead tree
            Lair {
                pos: Vec2::new(2048.0, 1516.0),
                monsters: &[
                    (UnitKind::Gnoll, Vec2::new(30.0, -10.0)),
                    (UnitKind::Gnoll, Vec2::new(150.0, -80.0)),
                    (UnitKind::TorchGoblin, Vec2::new(-30.0, 80.0)),
                    (UnitKind::SpearGoblin, Vec2::new(210.0, 50.0)),
                ],
                props: &[
                    (LairPropKind::DeadTree, Vec2::new(-160.0, 20.0)),
                    (LairPropKind::SkullSpike, Vec2::new(-60.0, -100.0)),
                    (LairPropKind::SkullSpike, Vec2::new(250.0, -100.0)),
                    (LairPropKind::Bones, Vec2::new(90.0, 40.0)),
                ],
            },
            // the bears' cave, in the east clearing
            Lair {
                pos: Vec2::new(2624.0, 1496.0),
                monsters: &[
                    (UnitKind::Bear, Vec2::new(-70.0, 40.0)),
                    (UnitKind::Bear, Vec2::new(80.0, 60.0)),
                ],
                props: &[
                    (LairPropKind::Cave, Vec2::new(0.0, -56.0)),
                    (LairPropKind::Bones, Vec2::new(130.0, 0.0)),
                    (LairPropKind::Bones, Vec2::new(10.0, 80.0)),
                ],
            },
        ],
        // three homesteads the monsters overran before the new settlements
        // came: a fence (its tiles above, 'F', broken open where its gate
        // was) around the scorched floor, the rubble, a skull and a bone
        landmarks: &[
            // west, between the two bases on the left
            (LairPropKind::Scorch, Vec2::new(384.0, 1480.0)),
            (LairPropKind::Rubble, Vec2::new(384.0, 1568.0)),
            (LairPropKind::Skull, Vec2::new(424.0, 1590.0)),
            (LairPropKind::Bones, Vec2::new(348.0, 1594.0)),
            // east, between the two on the right
            (LairPropKind::Scorch, Vec2::new(3712.0, 1480.0)),
            (LairPropKind::Rubble, Vec2::new(3712.0, 1568.0)),
            (LairPropKind::Skull, Vec2::new(3672.0, 1590.0)),
            (LairPropKind::Bones, Vec2::new(3748.0, 1594.0)),
            // south, between the two at the bottom
            (LairPropKind::Scorch, Vec2::new(2048.0, 2504.0)),
            (LairPropKind::Rubble, Vec2::new(2048.0, 2592.0)),
            (LairPropKind::Skull, Vec2::new(2088.0, 2614.0)),
            (LairPropKind::Bones, Vec2::new(2012.0, 2618.0)),
        ],
        entrances: &[
            Vec2::new(1088.0, 1536.0),  // west
            Vec2::new(3008.0, 1536.0), // east
            Vec2::new(2048.0, 1024.0),  // north
            Vec2::new(2048.0, 1984.0), // south
        ],
        // A keep beside its start, a house below it with two villagers (the
        // first free with the house), a second pawn, then (after a minute) a
        // second house and four more villagers (one free). Then a training
        // fieldhouse beside the keep, a barracks below that and a warrior,
        // and last the archers: the fieldhouse's upgrade, a guard tower
        // toward the forest, and the keep's two levels. Train steps count
        // villagers had, free or bought. Turns are 100 ms.
        // Nothing may stand on a step's site when its turn comes, or the
        // script waits forever: keep sites clear of where units step out (48
        // px below a building) and wait.
        rival_script: &[
            RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::MainHall, Vec2::new(250.0, 0.0)) },
            RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::House, Vec2::new(250.0, 330.0)) },
            RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Pawn) },
            RivalStep { turn: 600, order: RivalOrder::Build(BuildingKind::House, Vec2::new(-170.0, 330.0)) },
            RivalStep { turn: 600, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 600, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 600, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 600, order: RivalOrder::Train(UnitKind::Villager) },
            RivalStep { turn: 600, order: RivalOrder::Build(BuildingKind::Fieldhouse, Vec2::new(650.0, 0.0)) },
            RivalStep { turn: 600, order: RivalOrder::Build(BuildingKind::Barracks, Vec2::new(650.0, 330.0)) },
            RivalStep { turn: 600, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::Fieldhouse) },
            RivalStep { turn: 600, order: RivalOrder::Build(BuildingKind::Tower, Vec2::new(950.0, 330.0)) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::Tower) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
        ],
        // what comes out of the forest each night after a greedy player
        // (tuned in PR 5d; the balance_ tests in lockstep hold them): lairs
        // 0, 1 and 2 are the goblins' camp, the heart of the forest and the
        // bears' cave
        raids: &[
            Raid { night: 0, lair: 0, count: 2, boss: false, always: false },
            Raid { night: 1, lair: 0, count: 3, boss: false, always: false },
            Raid { night: 1, lair: 1, count: 2, boss: false, always: false },
            Raid { night: 2, lair: 0, count: 3, boss: false, always: false },
            Raid { night: 2, lair: 1, count: 3, boss: false, always: false },
            Raid { night: 2, lair: 2, count: 3, boss: false, always: false },
        ],
        // the Troll, in the heart of the forest: it stays there, never
        // raiding (no raid brings it), for the players to come and fight
        boss: Some(Boss { lair: 1, kind: UnitKind::Troll, offset: Vec2::new(100.0, 20.0), name: "The Troll" }),
        // clear the king's forest: every monster dead, the Troll among them
        objective: Objective::ClearAll,
    };

EOF
