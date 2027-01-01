#!/bin/bash

# The Outer Gates, the second map: its data only (a Map, the type from
# models.sh). Printed by main.sh and by the tests right after Winter's Edge,
# so both compile against the same map. Prints Rust items only, no
# functions.

cat << 'EOF'

    // a walled town, its four spawn spots inside it, toward its corners,
    // and the monsters camped outside its fence: won by surviving the
    // nights (Objective::Survive), whose raids come whatever the greed
    const OUTER_GATES: Map = Map {
        name: "The Outer Gates",
        final_objective: "Fend off the monsters who breached the outer gates",
        intro: "You have scarcely secured the king's forest at Winter's Edge, and not yet taken a moment's rest, \
                when a rider from the king arrives, near as weary as you: mud to the knees, and his horse no better. \
                He presses a sealed letter into your hands, already turning his mount for the road back home, and \
                glances back as if bidding you to follow:",
        preamble: &[
            "\"Valiant knight of the realm, ye have fought bravely to rid the forest at Winter's Edge of its beasts, \
             for our new settlements there. But evil has now made camp by the outermost town of our own homeland. \
             The outer gates have fallen, and it won't be long before the beasts are in the town: gnomes and \
             shamans lurk nearby, and something larger, a beast known only from legend, keeps its den to the south. \
             The town's fence is old, and was never meant to hold against so many. Hold them back anyway, night after \
             night. Endure, though the most fearsome of them come at last, and the realm will forever remember your \
             service to the crown, and the town that would not fall.\"",
        ],
        spawns: &[
            Vec2::new(850.0, 1100.0),                     // top-left
            Vec2::new(WORLD_W - 850.0, 1100.0),           // top-right
            Vec2::new(850.0, WORLD_H - 1100.0),           // bottom-left
            Vec2::new(WORLD_W - 850.0, WORLD_H - 1100.0), // bottom-right
        ],
        // trees along the edges, 2 deep, and the town's fence ('F') inside
        // them: rows 10 and 37 and columns 4 and 59, with a 2-tile gate in
        // the middle of each side. The bands outside it are the monsters':
        // the gnomes and the shamans above the town, the den below. Every
        // spawn spot's base (the rival_script's, wherever its start spreads
        // to) keeps clear of the fence and out of guard range of the lairs.
        tiles: &[
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTT................TT......................T...............TTTT",
            "TTT..........................................................TTT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT..FFFFFFFFFFFFFFFFFFFFFFFFFFF..FFFFFFFFFFFFFFFFFFFFFFFFFFF..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..F......................................................F..TT",
            "TT..FFFFFFFFFFFFFFFFFFFFFFFFFFF..FFFFFFFFFFFFFFFFFFFFFFFFFFF..TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TT............................................................TT",
            "TTT..........................................................TTT",
            "TTTT..........TT..................................T.........TTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
        ],
        lairs: &[
            // the gnomes' village, above the town's west half
            Lair {
                pos: Vec2::new(1000.0, 330.0),
                monsters: &[
                    (UnitKind::SlingshotGnome, Vec2::new(-70.0, 60.0)),
                    (UnitKind::SlingshotGnome, Vec2::new(60.0, 70.0)),
                    (UnitKind::SlingshotGnome, Vec2::new(0.0, 100.0)),
                ],
                props: &[
                    (LairPropKind::GnomeHut, Vec2::new(-130.0, 0.0)),
                    (LairPropKind::GnomeTower, Vec2::new(120.0, -10.0)),
                ],
            },
            // the shamans' skull circle, above the town's east half
            Lair {
                pos: Vec2::new(3100.0, 330.0),
                monsters: &[
                    (UnitKind::HexShaman, Vec2::new(-50.0, 40.0)),
                    (UnitKind::HexShaman, Vec2::new(50.0, 40.0)),
                    (UnitKind::SpearGoblin, Vec2::new(-90.0, 100.0)),
                    (UnitKind::SpearGoblin, Vec2::new(90.0, 100.0)),
                ],
                props: &[
                    (LairPropKind::SkullSpike, Vec2::new(-140.0, -20.0)),
                    (LairPropKind::SkullSpike, Vec2::new(140.0, -20.0)),
                    (LairPropKind::Bones, Vec2::new(0.0, -40.0)),
                ],
            },
            // the den, below the town (its boss is the Minotaur)
            Lair {
                pos: Vec2::new(2700.0, 2720.0),
                monsters: &[
                    (UnitKind::TorchGoblin, Vec2::new(-110.0, 20.0)),
                    (UnitKind::TorchGoblin, Vec2::new(110.0, 20.0)),
                    (UnitKind::Bear, Vec2::new(-170.0, 100.0)),
                ],
                props: &[(LairPropKind::Cave, Vec2::new(0.0, -60.0)), (LairPropKind::Bones, Vec2::new(150.0, 90.0))],
            },
        ],
        // the neutral monastery in the very middle of the town
        landmarks: &[(LairPropKind::Monastery, Vec2::new(2048.0, 1600.0))],
        // the town's four gates, which the raids come through
        entrances: &[
            Vec2::new(288.0, 1536.0),  // west
            Vec2::new(3808.0, 1536.0), // east
            Vec2::new(2048.0, 672.0),  // north
            Vec2::new(2048.0, 2400.0), // south
        ],
        // Winter's Edge's build order, but its tower beside the fieldhouse,
        // which keeps the middle of the town clear for the monastery: it fits
        // the town from every spawn spot. Nothing may stand on a step's site when its turn comes, or
        // the script waits forever: keep sites clear of where units step
        // out (48 px below a building) and wait.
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
            RivalStep { turn: 600, order: RivalOrder::Build(BuildingKind::Tower, Vec2::new(950.0, 0.0)) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::Tower) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
            RivalStep { turn: 600, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
            // warriors for the nights, as the gold comes in, ten by the
            // Minotaur's (17 min)
            RivalStep { turn: 4800, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 6000, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 6000, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 7800, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 7800, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 7800, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 8700, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 8700, order: RivalOrder::Train(UnitKind::Warrior) },
            RivalStep { turn: 8700, order: RivalOrder::Train(UnitKind::Warrior) },
        ],
        // tuned in PR 5d (the balance_ tests in lockstep hold them): a lean
        // town with a level-2 hall and a manned tower holds them with 2,
        // then 4, then 9 warriors. Lairs 0, 1 and 2 are the
        // gnomes' village, the skull circle and the den. Each night some
        // always come; more come after a greedy player; and on the last
        // night the den's raid brings the Minotaur
        raids: &[
            Raid { night: 0, lair: 0, count: 2, boss: false, always: true },
            Raid { night: 0, lair: 1, count: 1, boss: false, always: false },
            Raid { night: 1, lair: 0, count: 2, boss: false, always: true },
            Raid { night: 1, lair: 1, count: 1, boss: false, always: true },
            Raid { night: 1, lair: 2, count: 2, boss: false, always: false },
            Raid { night: 2, lair: 0, count: 2, boss: false, always: true },
            Raid { night: 2, lair: 1, count: 1, boss: false, always: true },
            Raid { night: 2, lair: 2, count: 1, boss: true, always: true },
        ],
        // the Minotaur, in the den, until the last night's raid brings it
        boss: Some(Boss { lair: 2, kind: UnitKind::Minotaur, offset: Vec2::new(0.0, 110.0), name: "The Minotaur" }),
        // still standing after 3 nights
        objective: Objective::Survive(3),
    };

EOF
