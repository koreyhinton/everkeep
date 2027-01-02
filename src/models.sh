#!/bin/bash

# The game's constants and types, printed by main.sh and by the tests, so
# both compile the snippets against the same definitions. Prints Rust items
# only (no imports); it uses macroquad's Vec2 and Rect, and serde paths.

cat << 'EOF'

    // the world's size, in pixels (64 x 48 tiles); the view scrolls over it
    const WORLD_W: f32 = 4096.0;
    const WORLD_H: f32 = 3072.0;

    // the map's tiles, and the pathfinding grid's cells (2 x 2 to a tile)
    const TILE: f32 = 64.0;
    const CELL: f32 = 32.0;
    const GRID_W: usize = (WORLD_W / CELL) as usize;
    const GRID_H: usize = (WORLD_H / CELL) as usize;
    // a tree's trunk stands this far above its picture's bottom, so it looks
    // rooted in its tile
    const TREE_BASE: f32 = 24.0;

    // a fence tile's picture (Enemy Pack/Extra/Wooden Fence's 4 x 3 sheet of
    // 64 px pieces): its column and row, by which of its sides have fence
    // next to them, as bits: left 1, right 2, up 4, down 8 (draw-world.sh)
    const FENCE_PIECES: [(u32, u32); 16] = [
        (1, 2), // alone: a post
        (1, 2), // left: a run's end post
        (2, 2), // right: a run's end post
        (1, 0), // left and right: a run
        (0, 1), // up: a run's end
        (3, 2), // up and left: the bottom-right corner
        (0, 2), // up and right: the bottom-left corner
        (1, 0), // left, right and up
        (0, 1), // down: a run's end
        (3, 0), // down and left: the top-right corner
        (0, 0), // down and right: the top-left corner
        (1, 0), // left, right and down
        (0, 1), // up and down: a run
        (3, 1), // up, down and left
        (0, 1), // up, down and right
        (1, 0), // all four
    ];

    // the maps built into the game (maps/, include_str!'d by main.sh):
    // Winter's Edge first, which online games play; a file of the same name
    // in maps/ beside the game isn't read again
    const BUILT_IN_MAPS: [&str; 2] = ["winters-edge.ron", "outer-gates.ron"];
    // a map file's extension
    const MAP_EXT: &str = "ron";

    // A map (a data file, maps/*.ron, read by read-map.sh): where players'
    // bases can start, and its tiles. world-reset.sh
    // shuffles the spawn spots with the game's seed and gives player n the
    // n-th one, so a map needs at least 2.
    #[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
    struct Map {
        name: String, // shown above the objectives, and it names the map (unique)
        // the last objective, worded to fit where this map's enemies are
        final_objective: String,
        // the story shown before a game on this map (draw-preamble.sh): its
        // narration, over the grass (empty for none), then the note it
        // leads to, on a parchment, one entry per paragraph
        intro: String,
        preamble: Vec<String>,
        spawns: Vec<Vec2>,
        // one row of TILE-sized tiles per string, from the world's top-left:
        // 'T' is a tree and 'F' a fence (both block walking and building),
        // anything else grass.
        // Tiles past the world's edge are ignored.
        tiles: Vec<String>,
        // the monsters' camps. Their monsters are there from the start
        // (world-reset.sh)
        lairs: Vec<Lair>,
        // props of the map's own, outside any lair (The Outer Gates'
        // monastery), by their bottom-center in world space: drawn and
        // blocking the ground like a lair's, and nothing more, no one's to
        // take or to defend
        landmarks: Vec<(LairPropKind, Vec2)>,
        // the ways into the forest, where monsters come out and players go
        // in (marked on the minimap)
        entrances: Vec<Vec2>,
        // the offline rival's build order, in order (rival-orders.sh)
        rival_script: Vec<RivalStep>,
        // its raids, each in one of the standard NIGHTS (update-raids.sh)
        raids: Vec<Raid>,
        // its boss, if it has one (world-reset.sh places it in its lair)
        boss: Option<Boss>,
        // how its final objective (final_objective, OBJ_MAP_FINAL) is done
        // (update-objectives.sh)
        objective: Objective,
    }

    // a map's boss: a monster of its own, beside its lair's (Lair::monsters,
    // which a raid's monsters are drawn from, so a raid never brings another),
    // at its lair's pos plus offset, and its name for the HUD
    #[derive(Clone, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    struct Boss {
        lair: usize,
        kind: UnitKind,
        offset: Vec2,
        name: String,
    }

    // how a map's final objective is done, for both players: every monster
    // dead, every monster of one lair dead (its raiders too), or each player
    // still in (not out) once this many nights are over (which-night.sh's
    // schedule, so past the scripted NIGHTS too). (Winter's Edge clears
    // all, The Outer Gates survives 3; ClearLair is for maps to come, and
    // the tests'.)
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    #[allow(dead_code)]
    enum Objective {
        ClearAll,
        ClearLair(usize),
        Survive(usize),
    }

    // a raid: new monsters from a lair, after the greedier player, if one
    // goes over the night's lure (update-raids.sh). night is an index into
    // NIGHTS, lair one into the map's lairs, and count its size before the
    // greed bonus (a monster more per RAID_GREED villagers over the lure).
    // The rows of the last of NIGHTS come again every night after it, each
    // one bigger than the time before.
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    struct Raid {
        night: usize,
        lair: usize,
        count: u32,
        boss: bool, // the lair's boss comes along too (Map::boss)
        // it comes at its night's start whatever the greed (a map whose
        // objective is to survive needs raids a lean player can't avoid)
        always: bool,
    }

    // a raid that's come (World::raided): its night (counted from the first,
    // past NIGHTS too), its row in the map's raids, the tick it came and its
    // target
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    struct RaidSent {
        night: usize,
        row: usize,
        tick: u32,
        target: usize,
    }

    // a night, when raids can come: its first tick and the tick it ends
    // (world.ticks), and its lure, the most villagers a player can have
    // during it without drawing its raids. Between nights is a dawn.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Night {
        from: u32,
        to: u32,
        lure: u32,
    }

    // ticks in a minute of play
    const MINUTE_TICKS: u32 = 3600;
    // the scripted nights, the same on every map of this size: 7-11, 12-16
    // and 17-21 minutes, with a dawn of a minute between each two (the
    // first at 7, so a lean player who builds a town's defenses can also
    // train its first warrior by then). Then the
    // nights go on (which-night.sh): one every NIGHT_EVERY after the last,
    // NIGHT_TICKS long, its lure LURE_STEP higher than the one before.
    const NIGHTS: [Night; 3] = [
        Night { from: 7 * MINUTE_TICKS, to: 11 * MINUTE_TICKS, lure: 8 },
        Night { from: 12 * MINUTE_TICKS, to: 16 * MINUTE_TICKS, lure: 12 },
        Night { from: 17 * MINUTE_TICKS, to: 21 * MINUTE_TICKS, lure: 16 },
    ];
    const NIGHT_EVERY: u32 = 5 * MINUTE_TICKS;
    const NIGHT_TICKS: u32 = NIGHTS[0].to - NIGHTS[0].from;
    const LURE_STEP: u32 = 4;
    // a raid gets one more monster for every this many villagers its target
    // is over the lure (rounded down): enough to punish greed, not so many
    // that a village with no army yet is wiped out
    const RAID_GREED: u32 = 3;
    // how long a raid's warning shows (draw-raid-warning.sh, draw-minimap.sh)
    const RAID_WARNING_TICKS: u32 = 5 * 60;
    // being attacked (watch-attacks.sh, local): a hit on one of this
    // player's buildings or units pings the minimap there for
    // ATTACK_PING_TICKS after its last hit (hits within ATTACK_MERGE px share
    // a ping), and an attack after ATTACK_QUIET_TICKS without one sounds the
    // horn and shows a banner for ATTACK_BANNER_TICKS
    const ATTACK_PING_TICKS: u32 = 5 * 60;
    const ATTACK_MERGE: f32 = 200.0;
    const ATTACK_QUIET_TICKS: u32 = 20 * 60;
    const ATTACK_BANNER_TICKS: u32 = 4 * 60;
    // how long the banner says the other village has fallen
    // (draw-fallen.sh)
    const FALLEN_BANNER_TICKS: u32 = 6 * 60;
    // the boss (draw-boss.sh): its banner on waking shows this long, its big
    // bar is this wide at most (and its name over it), and its body lies
    // where it fell this long
    const BOSS_BANNER_TICKS: u32 = 4 * 60;
    const BOSS_BAR_W: f32 = 480.0;
    const BOSS_CORPSE_TICKS: u32 = 30 * 60;
    // the view darkens over this long before a night, and lightens over
    // this long after it (night-state.sh, draw-night.sh), to NIGHT_TINT
    // over the map area at its darkest
    const NIGHT_FADE_TICKS: u32 = 20 * 60;
    const NIGHT_TINT: Color = Color::new(0.03, 0.05, 0.2, 0.45);
    // the music crossfades between the battle's and the night's over this
    // long at dusk and dawn (music-mix.sh)
    const MUSIC_FADE_SECS: f32 = 3.0;
    // the smallest the night's state is drawn after the gold in the HUD;
    // on a screen with less room, it goes on the hint's line (draw-hud.sh)
    const HUD_UPKEEP_MIN: f32 = 16.0;

    // a monsters' camp: what's in it, by how far from its middle
    #[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
    struct Lair {
        pos: Vec2, // its middle, world space
        monsters: Vec<(UnitKind, Vec2)>,
        props: Vec<(LairPropKind, Vec2)>, // by their bottom-center
    }

    // its index into LAIR_PROP_INFO (kind as usize)
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum LairPropKind {
        GoblinHut = 0,
        Cave = 1,
        DeadTree = 2,
        SkullSpike = 3,
        Bones = 4,
        GnomeHut = 5,
        GnomeTower = 6,
        Monastery = 7, // a landmark (Map::landmarks), no lair's
        // what's left of a homestead the monsters overran (landmarks too)
        Rubble = 8,
        Skull = 9,
        Scorch = 10,
    }

    // what each lair prop is: one entry per LairPropKind, in its order
    struct LairPropInfo {
        picture: &'static str, // assets/<picture>.png
        frames: u32,           // side by side in the picture
        // a frame's top-left, relative to the prop's bottom-center, and size
        offset: Vec2,
        size: Vec2,
        // the ground it blocks, relative to its bottom-center (none if empty)
        block: Rect,
        // a picture not everyone has (from an older art pack): without it,
        // the game starts anyway and the prop isn't drawn (it still blocks)
        optional: bool,
    }

    const LAIR_PROP_INFO: [LairPropInfo; 11] = [
        LairPropInfo {
            picture: "Enemy Pack/Extra/Goblin Hut/Goblin Hut",
            frames: 16,
            offset: Vec2::new(-96.0, -230.0),
            size: Vec2::new(192.0, 256.0),
            block: Rect::new(-64.0, -64.0, 128.0, 64.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Cave/Cave_Idle",
            frames: 8,
            offset: Vec2::new(-96.0, -170.0),
            size: Vec2::new(192.0, 192.0),
            block: Rect::new(-64.0, -64.0, 128.0, 64.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Dead Tree/Dead Tree",
            frames: 1,
            offset: Vec2::new(-192.0, -290.0),
            size: Vec2::new(384.0, 320.0),
            block: Rect::new(-96.0, -96.0, 192.0, 96.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Skull decorations/Skull Spike_02",
            frames: 1,
            offset: Vec2::new(-32.0, -105.0),
            size: Vec2::new(64.0, 128.0),
            block: Rect::new(0.0, 0.0, 0.0, 0.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Skull decorations/Bones_01",
            frames: 1,
            offset: Vec2::new(-32.0, -48.0),
            size: Vec2::new(64.0, 64.0),
            block: Rect::new(0.0, 0.0, 0.0, 0.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Gnome Buildings/Gnome Hut",
            frames: 1,
            offset: Vec2::new(-64.0, -148.0),
            size: Vec2::new(128.0, 192.0),
            block: Rect::new(-48.0, -48.0, 96.0, 48.0),
            optional: false,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Gnome Buildings/Gnome Tower",
            frames: 1,
            offset: Vec2::new(-64.0, -230.0),
            size: Vec2::new(128.0, 256.0),
            block: Rect::new(-48.0, -48.0, 96.0, 48.0),
            optional: false,
        },
        // the neutral one, in the yellow no player has
        LairPropInfo {
            picture: "Buildings/Yellow Buildings/Monastery",
            frames: 1,
            offset: Vec2::new(-96.0, -310.0),
            size: Vec2::new(192.0, 320.0),
            block: Rect::new(-72.0, -80.0, 144.0, 80.0),
            optional: false,
        },
        // a collapsed house, from the older Tiny Swords pack (Update 010),
        // unzipped into assets/ beside the current one
        LairPropInfo {
            picture: "Tiny Swords (Update 010)/Factions/Knights/Buildings/House/House_Destroyed",
            frames: 1,
            offset: Vec2::new(-64.0, -164.0),
            size: Vec2::new(128.0, 192.0),
            block: Rect::new(-56.0, -40.0, 112.0, 40.0),
            optional: true,
        },
        LairPropInfo {
            picture: "Enemy Pack/Extra/Skull decorations/Bones_03",
            frames: 1,
            offset: Vec2::new(-32.0, -48.0),
            size: Vec2::new(64.0, 64.0),
            block: Rect::new(0.0, 0.0, 0.0, 0.0),
            optional: false,
        },
        // the scorched floor a house stood on: the terrain's shadow, placed
        // by its top (where its dark patch starts) rather than its bottom,
        // so it's drawn under everything standing on it
        LairPropInfo {
            picture: "Terrain/Tileset/Shadow",
            frames: 1,
            offset: Vec2::new(-96.0, -48.0),
            size: Vec2::new(192.0, 192.0),
            block: Rect::new(0.0, 0.0, 0.0, 0.0),
            optional: false,
        },
    ];

    // a step of the offline rival's build order: from turn on, rival-orders.sh
    // gives the order each turn until it's done (it waits on gold, on what
    // it needs built, and on a free pawn), then moves on to the next step
    #[derive(Clone, Copy, Debug, serde::Serialize, serde::Deserialize)]
    struct RivalStep {
        turn: u32,
        order: RivalOrder,
    }

    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum RivalOrder {
        // put up a building, at this offset from where the rival started,
        // mirrored toward the middle of the world (x and y each flip when
        // the start is past the middle), by a pawn that isn't building
        Build(BuildingKind, Vec2),
        // a pawn at a finished hall, a villager at a finished house with
        // room, or a warrior at a finished barracks (the rival starts with
        // one pawn)
        Train(UnitKind),
        // a building of this kind's next upgrade
        Upgrade(BuildingKind),
    }

    // the unit's body, relative to its feet
    const UNIT_HITBOX: Rect = Rect::new(-24.0, -64.0, 48.0, 64.0);
    const UNIT_SPEED: f32 = 200.0;
    // spacing between units in a group move
    const MOVE_SPACING: f32 = 48.0;
    // the offline rival's warriors set on a monster this close to one of
    // its buildings (rival-orders.sh), and with none, go back to where it
    // started, unless they're headed within RIVAL_GUARD_SLACK of it already
    const RIVAL_GUARD_RADIUS: f32 = 400.0;
    const RIVAL_GUARD_SLACK: f32 = 4.0 * MOVE_SPACING;
    // a unit's body, for keeping units apart (separate-units.sh): two units
    // closer than twice this overlap. Under half MOVE_SPACING, so a group's
    // spots don't overlap.
    const UNIT_RADIUS: f32 = 20.0;
    // how much of an overlap between two units on the same side (both
    // players' units, or two monsters) is pushed apart each tick: a part of
    // it, so they slide past each other. The other side's units are pushed
    // apart all the way, so they can't be walked through.
    const TEAM_PUSH: f32 = 0.25;

    // a main hall's footprint, relative to its bottom-center position, and
    // its 320x256 texture's offset from that position
    const HALL_HITBOX: Rect = Rect::new(-128.0, -112.0, 256.0, 112.0);
    const HALL_TEXTURE_OFFSET: Vec2 = Vec2::new(-160.0, -256.0);
    const HALL_TEXTURE_SIZE: Vec2 = Vec2::new(320.0, 256.0);

    // a village house's footprint and its 128x192 texture (House1-3)
    const HOUSE_HITBOX: Rect = Rect::new(-64.0, -96.0, 128.0, 96.0);
    const HOUSE_TEXTURE_OFFSET: Vec2 = Vec2::new(-64.0, -192.0);
    const HOUSE_TEXTURE_SIZE: Vec2 = Vec2::new(128.0, 192.0);
    // a training fieldhouse's and a barracks' footprint, and their 192x256
    // textures (Archery, Barracks)
    const FIELDHOUSE_HITBOX: Rect = Rect::new(-80.0, -112.0, 160.0, 112.0);
    const FIELDHOUSE_TEXTURE_OFFSET: Vec2 = Vec2::new(-96.0, -256.0);
    const FIELDHOUSE_TEXTURE_SIZE: Vec2 = Vec2::new(192.0, 256.0);
    const BARRACKS_HITBOX: Rect = Rect::new(-80.0, -112.0, 160.0, 112.0);
    const BARRACKS_TEXTURE_OFFSET: Vec2 = Vec2::new(-96.0, -256.0);
    const BARRACKS_TEXTURE_SIZE: Vec2 = Vec2::new(192.0, 256.0);
    // a tower's footprint, and its 128x256 texture
    const TOWER_HITBOX: Rect = Rect::new(-56.0, -96.0, 112.0, 96.0);
    const TOWER_TEXTURE_OFFSET: Vec2 = Vec2::new(-64.0, -256.0);
    const TOWER_TEXTURE_SIZE: Vec2 = Vec2::new(128.0, 256.0);
    // a house's yard, relative to its bottom-center: room for its tree, gold
    // stone and sheep, in YARD_SLOTS. It must be clear (in the world, and no
    // trees or buildings) for the house to go up.
    const HOUSE_YARD: Rect = Rect::new(-192.0, -96.0, 384.0, 192.0);
    const YARD_SLOTS: [Vec2; 4] = [
        Vec2::new(-128.0, 0.0),
        Vec2::new(128.0, 0.0),
        Vec2::new(-96.0, 80.0),
        Vec2::new(96.0, 80.0),
    ];
    // a yard's tree or gold stone blocks this rect around its base
    const PROP_BLOCK: Rect = Rect::new(-32.0, -32.0, 64.0, 32.0);

    // a left press and release closer than this (screen pixels) is a click,
    // not a drag
    const DRAG_THRESHOLD: f32 = 5.0;
    // a second click on the same building this soon after the first (in
    // seconds) is a double click: every building of its kind on screen
    // (update-select.sh)
    const DOUBLE_CLICK_SECS: f64 = 0.35;

    // economy
    const START_GOLD: u32 = 500;
    const HALL_COST: u32 = 200;
    const PAWN_COST: u32 = 50;
    const HOUSE_COST: u32 = 100;
    const VILLAGER_COST: u32 = 75;
    const FIELDHOUSE_COST: u32 = 250;
    const BARRACKS_COST: u32 = 300;
    const WARRIOR_COST: u32 = 250;
    const TOWER_COST: u32 = 150;
    // the upgrades, each with its archer
    const FIELDHOUSE_UPGRADE_COST: u32 = 200;
    const MAN_TOWER_COST: u32 = 100;
    const HALL_2_COST: u32 = 400;
    const HALL_3_COST: u32 = 600;
    // each villager pays its lord TRIBUTE gold for each load it carries
    // home (a hammer's, each time it's done mending its house)
    const TRIBUTE: u32 = 10;
    // a house holds this many villagers, one with each tool. The first
    // comes free when the house is finished (so a house always means an
    // income); the rest are bought. Selling the house sends the bought ones
    // away first, each paying back VILLAGER_COST; the free one stays until
    // the house is down, and goes with it.
    const HOUSE_VILLAGERS: usize = 4;
    // a slaughtered sheep comes back to its yard after this many turns
    // (1.9 s), so it's back before its villager has walked home and rested
    // (even a neighbor house's, quicker), and the knife's round is no
    // longer than the others'
    const SHEEP_AWAY_TURNS: u32 = NEIGHBOR_REST_TURNS;
    // taking down a house takes this many more ticks (2 s) for each bought
    // villager living there: they leave one at a time, each paying back
    // VILLAGER_COST as it goes, and then the house comes down
    const VILLAGER_SELL_TICKS: u32 = 2 * 60;
    // a villager works its chore this many turns (6 s), then rests at home
    // this many (2.4 s); its walks there and back take about
    // ROUND_WALK_TURNS each, so a round, and a tribute, comes about every
    // TRIBUTE_TURNS (10 s; the HUD's gold bar reckons with these)
    const WORK_TURNS: u32 = 60;
    const REST_TURNS: u32 = 24;
    const ROUND_WALK_TURNS: u32 = 8;
    const TRIBUTE_TURNS: u32 = REST_TURNS + WORK_TURNS + 2 * ROUND_WALK_TURNS;
    // a house has a plot on its left and its right, two houses' widths
    // along (the older house's side prop between them): another finished
    // house of its owner's standing on one (exactly) makes the two
    // neighbors, and a neighbor house's villagers work a fifth faster:
    // resting and working a fifth faster and walking a quarter faster, so
    // a tribute about every 8 s (one neighbor or two, the same; worked out by
    // neighbor-houses.sh, never stored)
    const NEIGHBOR_GAP: f32 = 256.0;
    const NEIGHBOR_WORK_TURNS: u32 = WORK_TURNS * 4 / 5;
    const NEIGHBOR_REST_TURNS: u32 = REST_TURNS * 4 / 5;
    const NEIGHBOR_SPEED: f32 = UNIT_SPEED * 1.25;
    const NEIGHBOR_WALK_TURNS: u32 = ROUND_WALK_TURNS * 4 / 5;
    // the fence linking two neighbors runs along the gap between them, its
    // top this far above the houses' feet, by their backs (drawn in
    // draw-world.sh)
    const NEIGHBOR_FENCE_Y: f32 = -96.0;
    const NEIGHBOR_TRIBUTE_TURNS: u32 = NEIGHBOR_REST_TURNS + NEIGHBOR_WORK_TURNS + 2 * NEIGHBOR_WALK_TURNS;
    // a house built on a plot (beside a house of its owner's) has a row
    // yard: its tree, gold stone and sheep in a row in front of it
    // (ROW_YARD_SLOTS, shuffled), none at its sides, so only its footprint
    // and ROW_YARD (the row's ground) must be clear. The row clears the
    // older house's side prop and front props by a cell (CELL), so a house
    // fits between two others too.
    const ROW_YARD_SLOTS: [Vec2; 3] = [Vec2::new(-64.0, 80.0), Vec2::new(0.0, 80.0), Vec2::new(64.0, 80.0)];
    const ROW_YARD: Rect = Rect::new(-96.0, 48.0, 192.0, 32.0);
    // the ground a row house takes, footprint and row, as a plot shows it
    // (draw-placement.sh)
    const ROW_HOUSE_GROUND: Rect = Rect::new(-96.0, -96.0, 192.0, 176.0);
    // placing a house, the ghost snaps onto a free plot this close to the
    // mouse (in the world): a house's width and a half (snap-plot.sh)
    const SNAP_RADIUS: f32 = 96.0;
    // a villager's "+10" floats up from its house for this long (seconds)
    // when it pays (watch-tribute.sh, draw-tribute.sh)
    const TRIBUTE_POP_SECS: f64 = 1.2;
    // a unit gone (killed, or its house fallen) fades out where it was
    // over this long (watch-deaths.sh, draw-world.sh)
    const FADE_SECS: f64 = 0.6;
    // its shadow's offset, down and right (pixels)
    const TRIBUTE_SHADOW: f32 = 2.0;

    // building and training take sim ticks (60 a second)
    const HALL_BUILD_TICKS: u32 = 20 * 60;
    const PAWN_TRAIN_TICKS: u32 = 5 * 60;
    const HOUSE_BUILD_TICKS: u32 = 10 * 60;
    const VILLAGER_TRAIN_TICKS: u32 = 5 * 60;
    const FIELDHOUSE_BUILD_TICKS: u32 = 15 * 60;
    const BARRACKS_BUILD_TICKS: u32 = 20 * 60;
    const WARRIOR_TRAIN_TICKS: u32 = 15 * 60;
    const TOWER_BUILD_TICKS: u32 = 15 * 60;
    const FIELDHOUSE_UPGRADE_TICKS: u32 = 10 * 60;
    const MAN_TOWER_TICKS: u32 = 5 * 60;
    const HALL_2_TICKS: u32 = 20 * 60;
    const HALL_3_TICKS: u32 = 25 * 60;
    // a builder works on a building while its feet are this close to the
    // building's footprint
    const BUILD_REACH: f32 = 48.0;

    // the HUD is a strip along the bottom of the screen; the minimap sits in
    // its bottom-left
    const HUD_H: f32 = 120.0;
    // the height of a HUD button's progress bar (draw-hud.sh)
    const HUD_BAR_H: f32 = 5.0;
    // the HUD's text (gold, what's selected) starts right of the minimap, and
    // keeps at least HUD_TEXT_W of room left of the buttons
    const HUD_TEXT_LEFT: f32 = 8.0 + (HUD_H - 16.0) * WORLD_W / WORLD_H + 20.0;
    const HUD_TEXT_W: f32 = 170.0;
    // a walking unit this far inside the edges starts the view following
    // it (update-scroll.sh), and never walks closer to them
    const SCROLL_MARGIN: f32 = 120.0;
    // the view, following a walking group (update-scroll.sh), closes this
    // share of the gap to centering them each second (scaled by the frame)
    const FOLLOW_EASE: f32 = 4.0;
    // while placing a building, the mouse in a band along the map's bottom
    // edge (PLACING_EDGE above the HUD, and the HUD's empty top 8 px) scrolls
    // the view down at PLACING_SCROLL px a second, so a spot under the HUD
    // can be brought up to place on (placing-scroll.sh)
    const PLACING_EDGE: f32 = 24.0;
    const PLACING_SCROLL: f32 = 600.0;
    // an arrow key or W, A, S or D held pans the view this many px a second
    // that way (key-scroll.sh)
    const KEY_SCROLL: f32 = 600.0;

    // a unit sees this far from its feet, and a hall from its footprint
    const SIGHT_RANGE: f32 = 300.0;

    // fog of war, this player's own (never part of the sim): a FOG_CELL grid
    // over the world. Light fades from 1 to 0 over FOG_FADE, centered on
    // SIGHT_RANGE. Explored ground out of sight is dimmed to FOG_DIM; ground
    // never explored is black.
    const FOG_CELL: f32 = 16.0;
    const FOG_W: usize = (WORLD_W / FOG_CELL) as usize;
    const FOG_H: usize = (WORLD_H / FOG_CELL) as usize;
    const FOG_FADE: f32 = 48.0;
    const FOG_DIM: f32 = 0.55;

    // objectives: each one is a bit in World::objectives
    const OBJ_FIND_RIVAL_HALL: u32 = 1 << 0;
    const OBJ_BUILD_HALL: u32 = 1 << 1;
    const OBJ_BUILD_HOUSE: u32 = 1 << 2;
    const OBJ_BUY_VILLAGER: u32 = 1 << 3;
    // the rest of the "get to a warrior" flow
    const OBJ_BUILD_FIELDHOUSE: u32 = 1 << 4;
    const OBJ_BUILD_BARRACKS: u32 = 1 << 5;
    const OBJ_TRAIN_WARRIOR: u32 = 1 << 6;
    // the map's final objective (its text is Map::final_objective): every
    // monster killed, which completes it for both players at once
    // (update-objectives.sh), and the game is won (outcome.sh)
    const OBJ_MAP_FINAL: u32 = 1 << 7;
    // every objective but the map's final one, in the order the quest bubble
    // lists them; the bubble adds the map's final objective last
    const OBJECTIVES: [(u32, &str); 7] = [
        (OBJ_BUILD_HALL, "Build a main hall"),
        (OBJ_FIND_RIVAL_HALL, "Find the rival's main hall"),
        (OBJ_BUILD_HOUSE, "Build a village house"),
        (OBJ_BUY_VILLAGER, "Purchase a villager"),
        (OBJ_BUILD_FIELDHOUSE, "Build a training fieldhouse"),
        (OBJ_BUILD_BARRACKS, "Build a barracks"),
        (OBJ_TRAIN_WARRIOR, "Train a warrior at the barracks"),
    ];

    // lockstep: 60 sim ticks a second, 6 ticks (100 ms) a turn, and orders run
    // INPUT_DELAY turns after they're given
    const TICK_SECS: f32 = 1.0 / 60.0;
    const TICKS_PER_TURN: u32 = 6;
    const INPUT_DELAY: u32 = 2;

    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    #[serde(rename_all = "snake_case")]
    // its index into BUILDING_INFO (kind as usize)
    enum BuildingKind {
        MainHall = 0,
        House = 1,      // a village house
        Fieldhouse = 2, // a training fieldhouse
        Barracks = 3,
        Tower = 4,
    }

    // every kind, in the order the HUD's Build buttons list them
    const BUILDING_KINDS: [BuildingKind; 5] =
        [BuildingKind::MainHall, BuildingKind::House, BuildingKind::Fieldhouse, BuildingKind::Barracks, BuildingKind::Tower];

    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum UnitKind {
        Pawn,     // the player's builder: selectable, takes orders
        Villager, // works around its house on its own and pays tribute
        Warrior,  // selectable and takes orders like a pawn, but doesn't build
        // the monsters, owned by MONSTERS: they stand at their lairs until
        // bothered (update-fights.sh). In MONSTER_SHEETS's order.
        TorchGoblin,
        SpearGoblin,
        Gnoll,
        Bear,
        Troll, // Winter's Edge's boss (Map::boss)
        SlingshotGnome,
        HexShaman,
        Minotaur, // The Outer Gates' boss (Map::boss)
    }

    // how each kind of unit fights: one entry per UnitKind, in its order
    // (UNIT_INFO[kind as usize]). A kind's blows come every swing_hit
    // (or windup) plus cooldown ticks. Tuned in PR 5d against both maps: two
    // warriors clear the goblins' camp, three the bears' cave, about six the
    // Troll and nine the Minotaur (the balance_ tests in lockstep hold them).
    struct UnitInfo {
        max_hp: u32,
        damage: u32,   // a strike's; 0 for a kind that doesn't fight
        reach: f32,    // from its feet to its foe's, to strike
        // ticks from a blow landing (or a throw leaving) to the next swing
        // starting: its recovery
        cooldown: u32,
        // what it throws or shoots at its foe, for a ranged kind: its
        // strike flies (fly.sh) and hits when it lands. None strikes by hand.
        missile: Option<ProjectileKind>,
        // a big hit (strike.sh): the ticks from starting a blow to it
        // landing (0 strikes at once), and how far around where it lands
        // it hits the players' pawns and warriors too (0 for none)
        windup: u32,
        splash: f32,
        // an ordinary swing (strike.sh): the ticks from starting it to the
        // blow landing (or the throw leaving), at its striking sheet's hit
        // frame (frame 2 at 10 frames a second is 12 ticks), so the health
        // bar drops, and the dead fall, as the swing connects
        swing_hit: u32,
    }

    const UNIT_INFO: [UnitInfo; 11] = [
        UnitInfo { max_hp: 60, damage: 0, reach: 0.0, cooldown: 0, missile: None, windup: 0, splash: 0.0, swing_hit: 0 },     // Pawn
        UnitInfo { max_hp: 60, damage: 0, reach: 0.0, cooldown: 0, missile: None, windup: 0, splash: 0.0, swing_hit: 0 },     // Villager
        UnitInfo { max_hp: 200, damage: 20, reach: 60.0, cooldown: 28, missile: None, windup: 0, splash: 0.0, swing_hit: 12 }, // Warrior
        UnitInfo { max_hp: 170, damage: 18, reach: 60.0, cooldown: 48, missile: None, windup: 0, splash: 0.0, swing_hit: 12 },   // TorchGoblin
        UnitInfo { max_hp: 200, damage: 22, reach: 70.0, cooldown: 48, missile: None, windup: 0, splash: 0.0, swing_hit: 12 },   // SpearGoblin
        UnitInfo { max_hp: 130, damage: 20, reach: 240.0, cooldown: 45, missile: Some(ProjectileKind::Bone), windup: 0, splash: 0.0, swing_hit: 30 }, // Gnoll
        UnitInfo { max_hp: 400, damage: 30, reach: 64.0, cooldown: 39, missile: None, windup: 0, splash: 0.0, swing_hit: 36 }, // Bear
        // the boss: a big hit, wound up for a second (dodged by getting out
        // of reach), splashing, then a long recovery (its cooldown)
        UnitInfo { max_hp: 1500, damage: 80, reach: 90.0, cooldown: 90, missile: None, windup: 60, splash: 64.0, swing_hit: 0 }, // Troll
        UnitInfo { max_hp: 130, damage: 16, reach: 260.0, cooldown: 24, missile: Some(ProjectileKind::Acorn), windup: 0, splash: 0.0, swing_hit: 36 }, // SlingshotGnome
        // its hex explodes where it lands, splashing (fly.sh)
        UnitInfo { max_hp: 150, damage: 25, reach: 280.0, cooldown: 84, missile: Some(ProjectileKind::Hex), windup: 0, splash: 56.0, swing_hit: 36 }, // HexShaman
        // a heavy brute, with plain blows
        UnitInfo { max_hp: 4000, damage: 45, reach: 80.0, cooldown: 34, missile: None, windup: 0, splash: 0.0, swing_hit: 36 }, // Minotaur
    ];

    // what flies: an archer's arrow, a gnoll's bone. In
    // PROJECTILE_INFO's order.
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum ProjectileKind {
        Arrow,
        Bone,
        Acorn, // the Slingshot Gnome's
        Hex,   // the Hex Shaman's spell, which explodes
    }

    struct ProjectileInfo {
        picture: &'static str, // under assets/, frames side by side
        frames: u32,           // a bone spins; an arrow points where it flies
        size: f32,             // a (square) frame's
        speed: f32,            // px a second
        // what's drawn where it lands, for one that explodes (its splash,
        // fly.sh's Blast): a sheet under assets/, its frames and frame size
        blast: Option<(&'static str, u32, f32)>,
    }

    const PROJECTILE_INFO: [ProjectileInfo; 4] = [
        ProjectileInfo { picture: "Units/Blue Units/Archer/Arrow.png", frames: 1, size: 64.0, speed: 700.0, blast: None },
        ProjectileInfo { picture: "Enemy Pack/Gnoll/Gnoll_Bone.png", frames: 4, size: 64.0, speed: 420.0, blast: None },
        ProjectileInfo { picture: "Enemy Pack/Slingshot Gnome/Acorn_Projectile.png", frames: 4, size: 64.0, speed: 520.0, blast: None },
        ProjectileInfo {
            picture: "Enemy Pack/Hex Shaman/Hex Shaman_Projectile.png",
            frames: 3,
            size: 128.0,
            speed: 360.0,
            blast: Some(("Enemy Pack/Hex Shaman/Hex Shaman_Explosion.png", 9, 128.0)),
        },
    ];

    // an explosion where a splashing projectile landed (fly.sh), drawn only
    // (draw-projectiles.sh) for BLAST_TICKS: ticks is its age. Sim state
    // all the same, like a Ruin.
    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Blast {
        kind: ProjectileKind,
        pos: Vec2,
        ticks: u32,
    }
    // a blast's 9 frames at 10 a second
    const BLAST_TICKS: u32 = 54;

    // something in flight (fly.sh): it flies at its target's body each tick
    // and hits it when it gets there (damage, and hit_by its shooter). If
    // the target's gone, it lands where the target last was and hits nothing
    // (but its splash). One with a splash (its thrower's UNIT_INFO splash)
    // explodes where it lands, hitting the players' pawns and warriors
    // within it too.
    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Projectile {
        kind: ProjectileKind,
        owner: usize, // its shooter's side: a kill counts for a player
        shooter: u32, // the unit, or the building whose archer shot it
        target: u32,  // a unit
        pos: Vec2,    // world space
        to: Vec2,     // where it's headed: its target's body, as last seen
        damage: u32,
        splash: f32,
    }

    // a projectile flies at a unit's body, this far above its feet, and
    // leaves a thrower or an archer from this far above theirs
    const BODY_HEIGHT: f32 = 32.0;
    const THROW_HEIGHT: f32 = 48.0;

    // the archers on a guard tower and on a hall's levels 2 and 3 (an
    // upgrade's shoots, in BUILDING_INFO) shoot the nearest monster within
    // ARCHER_RANGE of the building, all together, every ARCHER_COOLDOWN
    // ticks (shoot.sh). Each arrow does ARCHER_DAMAGE.
    const ARCHER_RANGE: f32 = 320.0;
    const ARCHER_DAMAGE: u32 = 8;
    const ARCHER_COOLDOWN: u32 = 60;
    // an archer draws its bow (the shoot sheet) for this long after a shot
    const ARCHER_SHOOT_TICKS: u32 = 24;

    // a warrior under an attack-move order (Command::AttackMove) takes on
    // monsters this close as it goes, and then goes on
    const ATTACK_MOVE_SIGHT: f32 = 250.0;

    // a lair is bothered (all its monsters set on the nearest of the
    // players' pawns and warriors in MONSTER_SIGHT, else their buildings)
    // by one of them coming this close to one of its monsters, or half as
    // close walking under a Move order (sneaking), or a building this close
    // (to its footprint), or by one of its monsters being hit
    const ALERT_RADIUS: f32 = 250.0;
    const MONSTER_SIGHT: f32 = 400.0;
    // a monster this far from its post gives up its fight and goes home
    const LEASH: f32 = 500.0;
    // a villager with a monster this close to it, or to its house, goes
    // home and stays there until it's gone (update-villagers.sh)
    const FLEE_RADIUS: f32 = 250.0;

    // the monsters' side: the owner of every monster, next to players 0 and
    // 1. It has no gold, objectives or stats, so it's no index into them.
    const MONSTERS: usize = 2;

    // one of a building's upgrades. A building takes them in order (its
    // Building::level is how many it has), and each one brings an archer.
    struct UpgradeInfo {
        label: &'static str, // its HUD button
        name: &'static str,  // what the building is called once it's done
        cost: u32,
        ticks: u32,
        // the building its owner needs, finished and at least at this level
        needs: Option<(BuildingKind, usize)>,
        // its archer's feet, relative to the building's bottom-center, and
        // whether it faces left (when it has nothing to shoot at)
        archer: Vec2,
        archer_flip: bool,
        // its archer shoots at monsters (shoot.sh); the upgraded
        // fieldhouse's is a trainer and doesn't
        shoots: bool,
    }

    // what each building kind is: one entry per BuildingKind, indexed by
    // kind as usize (MainHall 0, House 1, Fieldhouse 2, Barracks 3, Tower 4), so keep
    // it in the enum's order
    struct BuildingInfo {
        label: &'static str,
        build_label: &'static str, // its HUD button, for a selected pawn
        cost: u32,
        // the damage it takes to destroy it (Building::wounds), going up or
        // finished
        max_hp: u32,
        build_ticks: u32,
        // taking it down (selling it) takes half as long as building it, plus
        // VILLAGER_SELL_TICKS for each bought villager living in it
        sell_ticks: u32,
        // the kind of building its owner needs, finished, before building it
        needs: Option<BuildingKind>,
        // what it trains (if anything), and how long one takes
        trains: Option<UnitKind>,
        train_ticks: u32,
        upgrades: &'static [UpgradeInfo],
        // its footprint, relative to its bottom-center position
        hitbox: Rect,
        // the ground it needs clear around it, footprint included
        clearance: Rect,
        // its picture's top-left, relative to its bottom-center position, and
        // the picture's size
        texture_offset: Vec2,
        texture_size: Vec2,
        // its pictures in the building textures, per owner: [Castle, House1,
        // House2, House3, Archery, Barracks, Tower]. The first one, and how many it has; a building's
        // variant picks one of them.
        texture: usize,
        textures: usize,
    }

    const BUILDING_INFO: [BuildingInfo; 5] = [
        BuildingInfo {
            label: "Main Hall",
            build_label: "Build Main Hall",
            cost: HALL_COST,
            max_hp: 1200,
            build_ticks: HALL_BUILD_TICKS,
            sell_ticks: HALL_BUILD_TICKS / 2,
            needs: None,
            trains: Some(UnitKind::Pawn),
            train_ticks: PAWN_TRAIN_TICKS,
            // an archer on the left turret, then on the right one too
            upgrades: &[
                UpgradeInfo {
                    label: "Upgrade to Level 2",
                    name: "Main Hall Lvl 2",
                    cost: HALL_2_COST,
                    ticks: HALL_2_TICKS,
                    needs: Some((BuildingKind::Fieldhouse, 1)),
                    archer: Vec2::new(-98.0, -150.0),
                    archer_flip: true,
                    shoots: true,
                },
                UpgradeInfo {
                    label: "Upgrade to Level 3",
                    name: "Main Hall Lvl 3",
                    cost: HALL_3_COST,
                    ticks: HALL_3_TICKS,
                    needs: None,
                    archer: Vec2::new(90.0, -150.0),
                    archer_flip: false,
                    shoots: true,
                },
            ],
            hitbox: HALL_HITBOX,
            clearance: HALL_HITBOX,
            texture_offset: HALL_TEXTURE_OFFSET,
            texture_size: HALL_TEXTURE_SIZE,
            texture: 0,
            textures: 1,
        },
        BuildingInfo {
            label: "Village House",
            build_label: "Build Village House",
            cost: HOUSE_COST,
            max_hp: 300,
            build_ticks: HOUSE_BUILD_TICKS,
            sell_ticks: HOUSE_BUILD_TICKS / 2,
            needs: Some(BuildingKind::MainHall),
            trains: Some(UnitKind::Villager),
            train_ticks: VILLAGER_TRAIN_TICKS,
            upgrades: &[],
            hitbox: HOUSE_HITBOX,
            clearance: HOUSE_YARD,
            texture_offset: HOUSE_TEXTURE_OFFSET,
            texture_size: HOUSE_TEXTURE_SIZE,
            texture: 1,
            textures: 3,
        },
        BuildingInfo {
            label: "Training Fieldhouse",
            build_label: "Build Fieldhouse",
            cost: FIELDHOUSE_COST,
            max_hp: 500,
            build_ticks: FIELDHOUSE_BUILD_TICKS,
            sell_ticks: FIELDHOUSE_BUILD_TICKS / 2,
            // a village first, so a player always has an income before the
            // military's costs (a house brings a villager)
            needs: Some(BuildingKind::House),
            trains: None,
            train_ticks: 0,
            // an archer in its yard, by the targets: it lets archers man
            // towers and keeps
            upgrades: &[UpgradeInfo {
                label: "Upgrade Fieldhouse",
                name: "Upgraded Fieldhouse",
                cost: FIELDHOUSE_UPGRADE_COST,
                ticks: FIELDHOUSE_UPGRADE_TICKS,
                needs: None,
                archer: Vec2::new(-31.0, -60.0),
                archer_flip: false,
                shoots: false,
            }],
            hitbox: FIELDHOUSE_HITBOX,
            clearance: FIELDHOUSE_HITBOX,
            texture_offset: FIELDHOUSE_TEXTURE_OFFSET,
            texture_size: FIELDHOUSE_TEXTURE_SIZE,
            texture: 4,
            textures: 1,
        },
        BuildingInfo {
            label: "Barracks",
            build_label: "Build Barracks",
            cost: BARRACKS_COST,
            max_hp: 500,
            build_ticks: BARRACKS_BUILD_TICKS,
            sell_ticks: BARRACKS_BUILD_TICKS / 2,
            needs: Some(BuildingKind::Fieldhouse),
            trains: Some(UnitKind::Warrior),
            train_ticks: WARRIOR_TRAIN_TICKS,
            upgrades: &[],
            hitbox: BARRACKS_HITBOX,
            clearance: BARRACKS_HITBOX,
            texture_offset: BARRACKS_TEXTURE_OFFSET,
            texture_size: BARRACKS_TEXTURE_SIZE,
            texture: 5,
            textures: 1,
        },
        BuildingInfo {
            label: "Tower",
            build_label: "Build Tower",
            cost: TOWER_COST,
            max_hp: 400,
            build_ticks: TOWER_BUILD_TICKS,
            sell_ticks: TOWER_BUILD_TICKS / 2,
            needs: Some(BuildingKind::MainHall),
            trains: None,
            train_ticks: 0,
            upgrades: &[UpgradeInfo {
                label: "Man Tower",
                name: "Guard Tower",
                cost: MAN_TOWER_COST,
                ticks: MAN_TOWER_TICKS,
                needs: Some((BuildingKind::Fieldhouse, 1)),
                archer: Vec2::new(0.0, -148.0),
                archer_flip: false,
                shoots: true,
            }],
            hitbox: TOWER_HITBOX,
            clearance: TOWER_HITBOX,
            texture_offset: TOWER_TEXTURE_OFFSET,
            texture_size: TOWER_TEXTURE_SIZE,
            texture: 6,
            textures: 1,
        },
    ];

    // a villager's tool, and so its chore: a pickaxe mines its yard's gold
    // stone, an axe chops its tree, a knife slaughters its sheep (they carry
    // gold, wood or meat home), and a hammer mends the house. A house's
    // villagers each have a different tool.
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum Tool {
        None,
        Axe,
        Hammer,
        Knife,
        Pickaxe,
    }

    const TOOLS: [Tool; 4] = [Tool::Axe, Tool::Hammer, Tool::Knife, Tool::Pickaxe];

    // where a villager is in its round: walking to its chore, working it,
    // carrying home, resting there
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum Chore {
        ToWork,
        Working,
        ToHome,
        Resting,
    }

    // a yard's props, around its house
    #[derive(Clone, Copy, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    enum PropKind {
        Tree,
        Gold,
        Sheep,
    }

    // a yard's tree and gold stone block the ground at their base; its sheep
    // doesn't
    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Prop {
        kind: PropKind,
        pos: Vec2,   // its base, world space
        house: u32,  // the house whose yard it's in
        variant: u8, // which tree or gold stone picture
        away: u32,   // a slaughtered sheep: turns until it's back (0 when it's here)
    }

    // the sim's random numbers: SplitMix64, the same on every platform and
    // Rust version. World::rng carries its state, so every player's picks
    // (a house's picture and yard, a villager's tool) agree. Each sim snippet
    // that picks steps it the same way:
    //     rng = rng.wrapping_add(RNG_GAMMA);
    //     z = (rng ^ (rng >> 30)).wrapping_mul(RNG_MIX1);
    //     z = (z ^ (z >> 27)).wrapping_mul(RNG_MIX2);
    //     pick = z ^ (z >> 31);
    const RNG_GAMMA: u64 = 0x9E3779B97F4A7C15;
    const RNG_MIX1: u64 = 0xBF58476D1CE4E5B9;
    const RNG_MIX2: u64 = 0x94D049BB133111EB;

    // the unit sprite sheets (Units/<color> Units/<name>.png), with their
    // frame counts: the pawn's, then the warrior's and the archer's. unit-sheet.sh picks one
    // for a unit (Unit::sheet).
    const UNIT_SHEETS: [(&str, u32); 25] = [
        ("Pawn/Pawn_Idle", 8),
        ("Pawn/Pawn_Run", 6),
        ("Pawn/Pawn_Interact Hammer", 3),
        ("Pawn/Pawn_Idle Axe", 8),
        ("Pawn/Pawn_Idle Hammer", 8),
        ("Pawn/Pawn_Idle Knife", 8),
        ("Pawn/Pawn_Idle Pickaxe", 8),
        ("Pawn/Pawn_Run Axe", 6),
        ("Pawn/Pawn_Run Hammer", 6),
        ("Pawn/Pawn_Run Knife", 6),
        ("Pawn/Pawn_Run Pickaxe", 6),
        ("Pawn/Pawn_Interact Axe", 6),
        ("Pawn/Pawn_Interact Knife", 4),
        ("Pawn/Pawn_Interact Pickaxe", 6),
        ("Pawn/Pawn_Idle Gold", 8),
        ("Pawn/Pawn_Idle Wood", 8),
        ("Pawn/Pawn_Idle Meat", 8),
        ("Pawn/Pawn_Run Gold", 6),
        ("Pawn/Pawn_Run Wood", 6),
        ("Pawn/Pawn_Run Meat", 6),
        ("Warrior/Warrior_Idle", 8),
        ("Warrior/Warrior_Run", 6),
        ("Archer/Archer_Idle", 6),
        ("Warrior/Warrior_Attack1", 4),
        ("Archer/Archer_Shoot", 8),
    ];
    // the archers on upgraded buildings aren't units, only drawn (draw-world.sh)
    const ARCHER_SHEET: usize = 22;

    // UNIT_SHEETS play at this many frames a second
    const UNIT_SHEET_FPS: f32 = 10.0;

    // the warrior's swing, in UNIT_SHEETS
    const WARRIOR_ATTACK_SHEET: usize = 23;

    // a building's archer drawing its bow, in UNIT_SHEETS
    const ARCHER_SHOOT_SHEET: usize = 24;

    // the monsters' sprite sheets (Enemy Pack/<name>.png), with their frame
    // counts, the size of a (square) frame and frames a second (a windup
    // plays once through its UNIT_INFO windup), for each monster in
    // UnitKind's order from TorchGoblin (MONSTER_SHEET_FIRST): standing,
    // running and striking, and for a kind with a big hit (its UNIT_INFO
    // windup), standing, running, winding up, the blow and recovering. A
    // monster's Unit::sheet is an index into this.
    const MONSTER_SHEETS: [(&str, u32, f32, f32); 26] = [
        ("Torch Goblin/Torch Goblin_Idle", 8, 192.0, 10.0),
        ("Torch Goblin/Torch Goblin_Run", 6, 192.0, 10.0),
        ("Torch Goblin/Torch Goblin_Attack", 8, 192.0, 10.0),
        ("Spear Goblin/Spear Goblin_Idle", 8, 256.0, 10.0),
        ("Spear Goblin/Spear Goblin_Run", 6, 256.0, 10.0),
        ("Spear Goblin/Spear Goblin_Attack Fast", 7, 256.0, 10.0),
        ("Gnoll/Gnoll_Idle", 6, 192.0, 10.0),
        ("Gnoll/Gnoll_Walk", 8, 192.0, 10.0),
        ("Gnoll/Gnoll_Throw", 8, 192.0, 10.0),
        ("Bear/Bear_Idle", 8, 256.0, 10.0),
        ("Bear/Bear_Run", 5, 256.0, 10.0),
        ("Bear/Bear_Attack", 9, 256.0, 10.0),
        ("Troll/Troll_Idle", 12, 384.0, 10.0),
        ("Troll/Troll_Walk", 10, 384.0, 10.0),
        ("Troll/Troll_Windup", 5, 384.0, 5.0),
        ("Troll/Troll_Attack", 6, 384.0, 10.0),
        ("Troll/Troll_Recovery", 10, 384.0, 10.0),
        ("Slingshot Gnome/Slingshot Gnome_Idle", 10, 192.0, 10.0),
        ("Slingshot Gnome/Slingshot Gnome_Run", 6, 192.0, 10.0),
        ("Slingshot Gnome/Slingshot Gnome_Shoot", 9, 192.0, 10.0),
        ("Hex Shaman/Hex Shaman_Idle", 8, 192.0, 10.0),
        ("Hex Shaman/Hex Shaman_Run", 4, 192.0, 10.0),
        ("Hex Shaman/Hex Shaman_Attack", 10, 192.0, 10.0),
        ("Minotaur/Minotaur_Idle", 16, 320.0, 10.0),
        ("Minotaur/Minotaur_Walk", 8, 320.0, 10.0),
        ("Minotaur/Minotaur_Attack", 12, 320.0, 10.0),
    ];
    // each monster kind's first sheet in MONSTER_SHEETS, from TorchGoblin
    const MONSTER_SHEET_FIRST: [usize; 8] = [0, 3, 6, 9, 12, 17, 20, 23];
    // a big hit's blow is drawn this long after it lands (its sheet's 6
    // frames at 10 a second), then its recovery
    const BIG_HIT_BLOW_TICKS: u32 = 36;
    // a monster kind's death, drawn where it fell (draw-boss.sh): sheets
    // drawn over each other (Enemy Pack/<name>.png), from TorchGoblin; none
    // for most, which just vanish
    const MONSTER_DEATHS: [&[&str]; 8] = [
        &[],
        &[],
        &[],
        &[],
        &["Extra/Troll Dead/Troll_Dead", "Extra/Troll Dead/Troll_ClubPart1", "Extra/Troll Dead/Troll_ClubPart2"],
        &[],
        &[],
        &[],
    ];
    // a death's sheets: their frames (all the same), and a frame's size
    const DEATH_FRAMES: u32 = 10;
    const DEATH_FRAME: f32 = 384.0;

    // what a HUD button does when clicked
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum HudAction {
        Build(BuildingKind), // start placing it (a pawn is selected)
        TrainPawn,           // at each of its button's targets (halls)
        TrainWarrior,        // at each of its button's targets (barracks)
        BuyVillager,         // at each of its button's targets (houses)
        Upgrade(u32),        // this building, to its next level
        Sell(u32),           // this building
        CancelSell(u32),     // stop taking this building down
        CancelPlacing,       // stop placing a building (there's no right-click on a phone)
        Move,                // the next left click on the map or minimap moves the selection there
        Attack,              // the next left click on a monster sets the selection on it; on the ground, attack-moves there
    }

    // how this player's game ended (outcome.sh), for the end screen
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum Outcome {
        Won,  // the map's final objective is done: the forest is clear
        Lost, // they have nothing left: no units and no buildings
    }

    // the end screen's statistics, in the order the stats panel and the end
    // screen list them (count-stats.sh's Stats fields, in this order)
    const STATS_LABELS: [&str; 4] = ["Villagers protected", "Houses protected", "Monsters killed", "City value"];

    // the end-game statistics, per player, from count-stats.sh
    #[derive(Clone, Copy, Debug, Default, PartialEq)]
    struct Stats {
        villagers: u32,       // villagers protected: living
        houses: u32,          // houses protected: standing, finished
        monsters_killed: u32, // by their warriors' killing blows
        // city value, by the king's town appraiser: what everything still
        // standing cost (buildings, finished or not, and units), plus
        // VILLAGER_APPRAISAL a villager
        city_value: u32,
    }

    const VILLAGER_APPRAISAL: u32 = 100;

    // a HUD button, from hud-buttons.sh: update-hud.sh clicks it and
    // draw-hud.sh draws it
    struct HudButton {
        rect: Rect,
        label: &'static str,
        action: HudAction,
        enabled: bool, // greyed out (and clicks do nothing) when false
        // how far a greyed-out button has come to being ready (0 to 1),
        // drawn as a bar along its bottom; None when it isn't on its way
        progress: Option<f32>,
        // the buildings it acts on, one command each (Train Pawn, Train
        // Warrior and Buy Villager: every free one selected)
        targets: Vec<u32>,
    }

    // macroquad's Rect as a save writes it (serde's remote derive: the sim's
    // hitboxes are Rects, which have no serde of their own)
    #[derive(serde::Serialize, serde::Deserialize)]
    #[serde(remote = "Rect")]
    struct RectDef {
        x: f32,
        y: f32,
        w: f32,
        h: f32,
    }

    // a unit as it was last drawn, fading out after it's gone (a local
    // copy: where, whose, its sheet, frame and facing, and when it went,
    // get_time)
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Fading {
        pos: Vec2,
        owner: usize,
        sheet: usize,
        frame: Rect,
        flip: bool,
        at: f64,
    }

    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Unit {
        id: u32,
        owner: usize, // player 0 (blue) or 1 (red), or MONSTERS
        pos: Vec2,    // feet, world space
        target: Vec2,
        dir: Vec2,
        speed: f32,
        #[serde(with = "RectDef")]
        hitbox: Rect,
        #[serde(skip)]
        selected: bool, // local to this player, not part of the sim (nor a save)
        flip: bool,
        running: bool,
        #[serde(skip)]
        frame: Rect, // source rect in the sprite sheet; zero-sized until animated
        sheet: usize, // local: the sheet it draws (UNIT_SHEETS, or MONSTER_SHEETS), from unit-sheet.sh
        // the waypoints to walk through before target, from apply-path.sh
        path: Vec<Vec2>,
        repath: bool, // target changed: main.sh finds a new path this turn
        builds: Option<u32>, // the building it's been sent to build
        working: bool,       // building or working its chore (drawn with its tool)
        kind: UnitKind,
        // a villager's: its tool, its house, where it is in its round (and
        // the turns left in this part), whether it's carrying its load home,
        // and how many tributes it's paid (watch-tribute.sh watches it)
        tool: Tool,
        home: Option<u32>,
        chore: Chore,
        timer: u32,
        carrying: bool,
        tribute: u32,
        // fighting (update-fights.sh, strike.sh): the damage it's taken (it
        // dies at its UNIT_INFO max_hp), the unit it's fighting, the ticks
        // until it can strike again, and whether its foe is in reach (it
        // stands and strikes, drawn with its attack sheet)
        wounds: u32,
        foe: Option<u32>,
        cooldown: u32,
        striking: bool,
        // the ticks left winding up a big hit (its UNIT_INFO windup), 0 when
        // not: it lands when this reaches 0 (strike.sh)
        winding: u32,
        // a map's boss (Map::boss), placed by world-reset.sh
        boss: bool,
        // where its foe was when it last set out after it (a new path only
        // once the foe has moved on from there)
        chase_at: Vec2,
        hit_by: Option<u32>, // the unit that struck it this tick
        // walking under a Move order: it doesn't stop to fight, and wakes a
        // lair only from half as far
        marching: bool,
        // a monster's lair (its index in the map's lairs) and its place
        // there, and whether it's given up a fight and is going back
        lair: usize,
        post: Vec2,
        returning: bool,
        // a warrior's attack-move: where it's going, fighting what it meets
        // on the way (None once it's there, or under another order)
        heading: Option<Vec2>,
        // a raider's target player (update-raids.sh spawned it): it goes
        // after their buildings, never rests and has no leash
        raiding: Option<usize>,
    }

    // a new pawn's fields: fill in its id, owner, pos and target (its pos)
    //     Unit { id, owner, pos, target: pos, ..NEW_PAWN }
    // A warrior is one with kind: UnitKind::Warrior. Pawns and warriors are
    // selectable and take orders (villagers work on their own); only pawns
    // build. A monster is one with its kind and owner: MONSTERS.
    const NEW_PAWN: Unit = Unit {
        id: 0,
        owner: 0,
        pos: Vec2::ZERO,
        target: Vec2::ZERO,
        dir: Vec2::ZERO,
        speed: UNIT_SPEED,
        hitbox: UNIT_HITBOX,
        selected: false,
        flip: false,
        running: false,
        frame: Rect::new(0.0, 0.0, 0.0, 0.0),
        sheet: 0,
        path: Vec::new(),
        repath: false,
        builds: None,
        working: false,
        kind: UnitKind::Pawn,
        tool: Tool::None,
        home: None,
        chore: Chore::Resting,
        timer: 0,
        carrying: false,
        tribute: 0,
        wounds: 0,
        foe: None,
        cooldown: 0,
        striking: false,
        chase_at: Vec2::ZERO,
        hit_by: None,
        marching: false,
        lair: 0,
        post: Vec2::ZERO,
        returning: false,
        heading: None,
        raiding: None,
        winding: 0,
        boss: false,
    };

    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Building {
        id: u32,
        owner: usize,
        kind: BuildingKind,
        pos: Vec2, // bottom-center, world space
        #[serde(with = "RectDef")]
        hitbox: Rect,
        #[serde(skip)]
        selected: bool,
        seen: bool, // local: this player has seen it (rival buildings stay drawn once seen)
        built: u32,    // construction ticks done; finished at its BUILDING_INFO build_ticks
        training: u32, // ticks left on the unit it's training, 0 when idle
        level: usize,   // how many of its BUILDING_INFO upgrades it has
        upgrading: u32, // ticks left on its next upgrade, 0 when there's none under way
        variant: u8,   // which picture, for a kind that has several (a house)
        // ticks left taking it down, once sold (0 when it isn't); when it's
        // down, it's gone and its owner gets back what it cost. A house's
        // villagers leave (and pay back) first, one every VILLAGER_SELL_TICKS.
        selling: u32,
        sell_total: u32, // selling's ticks when it was sold, for the progress bar
        // its archers (shoot.sh): the ticks until they can shoot again, and
        // the monster they last shot at (None once there's none in range)
        reload: u32,
        aim: Option<u32>,
        // the damage monsters have done it: destroyed at its BUILDING_INFO
        // max_hp (update-buildings.sh)
        wounds: u32,
    }

    // a building just placed (not built yet): fill in its id, owner, kind,
    // pos and hitbox (its BUILDING_INFO hitbox)
    //     Building { id, owner, kind, pos, hitbox: BUILDING_INFO[kind as usize].hitbox, ..NEW_BUILDING }
    // It's finished once built reaches its BUILDING_INFO build_ticks.
    const NEW_BUILDING: Building = Building {
        id: 0,
        owner: 0,
        kind: BuildingKind::MainHall,
        pos: Vec2::ZERO,
        hitbox: HALL_HITBOX,
        selected: false,
        seen: false,
        built: 0,
        training: 0,
        level: 0,
        upgrading: 0,
        variant: 0,
        selling: 0,
        sell_total: 0,
        reload: 0,
        aim: None,
        wounds: 0,
    };

    // where a destroyed building stood, burning for RUIN_TICKS (drawn only:
    // its ground is free at once)
    #[derive(Clone, serde::Serialize, serde::Deserialize)]
    struct Ruin {
        owner: usize,
        pos: Vec2,
        #[serde(with = "RectDef")]
        hitbox: Rect,
        ticks: u32, // left burning
    }
    const RUIN_TICKS: u32 = 4 * 60;

    // Everything the sim changes (units, buildings, props, gold, next_id,
    // objectives, grid, rng, start, monsters_killed, projectiles, ruins, the
    // raids' and defeat's state) changes only in the sim
    // snippets, the same way on every player's machine. The rest is this
    // player's own: selection, placing, moving, attacking, the drag, the view, the fog
    // (explored, and each building's seen), and whether the quest bubble and
    // the stats panel are open.
    struct World {
        units: Vec<Unit>,
        buildings: Vec<Building>,
        props: Vec<Prop>, // the houses' yards
        projectiles: Vec<Projectile>, // in flight (fly.sh)
        ruins: Vec<Ruin>,             // destroyed buildings, still burning
        blasts: Vec<Blast>,           // explosions where spells landed
        gold: [u32; 2], // per player
        me: usize,      // this player's index
        placing: Option<BuildingKind>,
        placing_ok: bool, // the building being placed can go under the mouse (else the ghost is red)
        // where the building being placed goes (in the world): under the
        // mouse, or snapped onto a plot beside a house (snap-plot.sh), and
        // whether it's snapped, and the free plots, for draw-placement.sh
        // (all local)
        ghost_pos: Vec2,
        ghost_snapped: bool,
        plots: Vec<Vec2>,
        // the building last clicked, and when (get_time), for a double click
        // (update-select.sh; local)
        last_click: Option<(u32, f64)>,
        drag_start: Option<Vec2>, // screen space
        view: Vec2,               // world position of the screen's top-left
        next_id: u32,             // the id of the next unit or building
        outbox: Vec<Command>,     // this player's orders, not yet applied
        objectives: [u32; 2],     // per player: the OBJ_ bits they've completed
        grid: PathGrid,           // GRID_W x GRID_H cells: trees and halls block them
        explored: Vec<bool>,      // FOG_W x FOG_H fog cells this player has seen
        objectives_open: bool,    // the quest bubble lists every objective, not just the next
        rng: u64,                 // the sim's random numbers (RNG_GAMMA), from the seed
        start: [Vec2; 2],         // per player: where their pawn started (the rival builds around it)
        monsters_killed: [u32; 2], // per player: the monsters their warriors and archers have killed
        // the raids (update-raids.sh): the sim's age (counted up a tick at a
        // time just before which-night.sh), each player's most villagers
        // this night, and each raid that's come, in order
        ticks: u32,
        greed: [u32; 2],
        raided: Vec<RaidSent>,
        // defeat (update-defeat.sh): per player, the tick they went out
        // (None while they play on), and whether they've had a finished hall
        out: [Option<u32>; 2],
        had_hall: [bool; 2],
        moving: bool,             // local: Move was pressed, so the next left click orders a move
        attacking: bool,          // local: Attack was pressed, so the next left click on a monster orders an attack
        stats_open: bool,         // local: the stats panel is showing
        outcome_seen: bool,       // local: the end screen has shown (Continue plays on without it)
        following: bool,          // local: the view is centering the selected units walking (update-scroll.sh)
        panning: bool,            // local: a key is panning the view this frame (key-scroll.sh), so it follows no one
        // local, this player being attacked (watch-attacks.sh): each of its
        // buildings' and units' wounds as last seen (id, wounds), the
        // minimap's pings (where, and the tick of its last hit), the tick of
        // the last hit, and the tick the alarm (banner and horn) last went off
        seen_wounds: Vec<(u32, u32)>,
        // this player's villagers' tribute counts as last seen, and the
        // "+10"s popping up from houses whose villagers just paid (where,
        // and when), from watch-tribute.sh for draw-tribute.sh (local)
        seen_tribute: Vec<(u32, u32)>,
        tribute_pops: Vec<(Vec2, f64)>,
        // the units this player saw last frame, as drawn, and those gone
        // since, fading out where they fell (watch-deaths.sh, for
        // draw-world.sh; local)
        seen_units: Vec<(u32, Fading)>,
        fading: Vec<Fading>,
        attacks: Vec<(Vec2, u32)>,
        attack_last: Option<u32>,
        attack_alarm: Option<u32>,
        // local, the map's boss as this player has seen it (boss-watch.sh):
        // the tick it was first seen awake (for its banner), whether its big
        // bar shows (awake and in sight), where it stood (and its facing and
        // kind) while in sight, and where it fell in sight, and when
        boss_woke: Option<u32>,
        boss_shown: bool,
        boss_last: Option<(Vec2, bool, UnitKind)>,
        boss_fell: Option<(Vec2, bool, UnitKind, u32)>,
        // local, for keeping the view on its spot when the window is resized
        // (update-scroll.sh): the map area's size the view was set for, where
        // the view would be without the world's edges, and the view as
        // update-scroll.sh last left it (so it knows when it's moved since)
        view_size: Vec2,
        view_aim: Vec2,
        view_shown: Vec2,
    }

    // A saved offline game (save-game.sh writes it as JSON, read-save.sh
    // reads it back and apply-save.sh puts it in the world): the sim's state,
    // all the checksum covers, and main.sh's lockstep counters, so a loaded
    // game plays on exactly as it would have; and this player's own explored
    // fog and view. Selection, pings and the other local state start afresh.
    // Bump SAVE_VERSION whenever its shape changes (tests/save.test.sh holds
    // a snapshot of its fields), so an older save is refused, never misread.
    #[derive(serde::Serialize, serde::Deserialize)]
    struct Save {
        game: String, // SAVE_GAME, so another file is refused
        version: u32,
        map: String,   // its map's name
        map_hash: u32, // and its hash (map-hash.sh): loaded only on the same map
        tick: u32,
        turn: u32,
        confirmed: Vec<(u32, [Vec<Command>; 2])>,
        units: Vec<Unit>,
        buildings: Vec<Building>,
        props: Vec<Prop>,
        projectiles: Vec<Projectile>,
        ruins: Vec<Ruin>,
        blasts: Vec<Blast>,
        gold: [u32; 2],
        next_id: u32,
        objectives: [u32; 2],
        blocked: Vec<bool>, // world.grid's cells
        rng: u64,
        start: [Vec2; 2],
        monsters_killed: [u32; 2],
        ticks: u32,
        greed: [u32; 2],
        raided: Vec<RaidSent>,
        out: [Option<u32>; 2],
        had_hall: [bool; 2],
        me: usize,
        explored: Vec<bool>,
        view: Vec2,
        outcome_seen: bool,
    }
    const SAVE_GAME: &str = "everkeep";
    const SAVE_VERSION: u32 = 2;
    // a save file's extension (the file pickers' filter)
    const SAVE_EXT: &str = "everkeep";

    // an empty world, before world-reset.sh
    const NEW_WORLD: World = World {
        units: Vec::new(),
        buildings: Vec::new(),
        props: Vec::new(),
        projectiles: Vec::new(),
        ruins: Vec::new(),
        blasts: Vec::new(),
        gold: [START_GOLD; 2],
        me: 0,
        placing: None,
        placing_ok: false,
        ghost_pos: Vec2::ZERO,
        ghost_snapped: false,
        plots: Vec::new(),
        last_click: None,
        drag_start: None,
        view: Vec2::ZERO,
        next_id: 0,
        outbox: Vec::new(),
        objectives: [0; 2],
        grid: PathGrid { w: 0, h: 0, blocked: Vec::new() },
        explored: Vec::new(),
        objectives_open: false,
        rng: 0,
        start: [Vec2::ZERO; 2],
        monsters_killed: [0; 2],
        ticks: 0,
        greed: [0; 2],
        raided: Vec::new(),
        out: [None; 2],
        had_hall: [false; 2],
        moving: false,
        attacking: false,
        stats_open: false,
        outcome_seen: false,
        following: false,
        panning: false,
        seen_wounds: Vec::new(),
        seen_tribute: Vec::new(),
        tribute_pops: Vec::new(),
        seen_units: Vec::new(),
        fading: Vec::new(),
        attacks: Vec::new(),
        attack_last: None,
        attack_alarm: None,
        boss_woke: None,
        boss_shown: false,
        boss_last: None,
        boss_fell: None,
        view_size: Vec2::ZERO,
        view_aim: Vec2::ZERO,
        view_shown: Vec2::ZERO,
    };

    // An order. On the wire: {"op":"move","units":[0,1],"x":740,"y":300}.
    // Positions are whole world pixels, so both players apply the same values.
    #[derive(Clone, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    #[serde(tag = "op", rename_all = "snake_case")]
    enum Command {
        // pawns: the builders, who walk over and build it
        PlaceBuilding { kind: BuildingKind, x: i32, y: i32, pawns: Vec<u32> },
        TrainPawn { hall: u32 },
        TrainWarrior { barracks: u32 },
        BuyVillager { house: u32 },
        // a building's next upgrade: a fieldhouse's, a tower's archer, or a
        // hall's next level
        Upgrade { building: u32 },
        // take a building down (it's gone, and its cost back, its upgrades' too, after its
        // BUILDING_INFO sell_ticks, plus VILLAGER_SELL_TICKS for each of a
        // house's bought villagers, who leave first, one at a time, their
        // cost back too; its free villager goes with it). Its builders stay its builders, idle until it's cancelled.
        SellBuilding { building: u32 },
        // stop taking it down: it stands again as it was, and its builders
        // go back to work. Villagers already gone (and paid back) stay gone.
        CancelSell { building: u32 },
        Move { units: Vec<u32>, x: i32, y: i32 },
        // warriors fight this monster until it's dead or out of their sight;
        // the rest of units (pawns) walk to it, as a Move
        Attack { units: Vec<u32>, target: u32 },
        // warriors walk there (spread as a Move) and fight the monsters they
        // meet on the way, then go on; the rest of units (pawns) only walk
        AttackMove { units: Vec<u32>, x: i32, y: i32 },
        // online, each player's one command in the match's turn 0: the map
        // its host picked (a friend's match) and every map it has, by name
        // and hash, for agree-map.sh to settle the map both play. The sim
        // does nothing with it.
        MapAgree { pick: Option<(String, u32)>, have: Vec<(String, u32)> },
    }

    // sharecmd's lockstep server: the reply to POST /match
    #[derive(serde::Deserialize)]
    struct MatchResp {
        match_id: String,
        player: usize,
        #[serde(default)]
        code: String, // a private match's join code, empty for a quick match
    }

    // a private match's join code, as sharecmd's server picks them: the
    // letters leave out the ones easily mixed up (0 and O, 1, I and L)
    const CODE_LETTERS: &str = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
    const CODE_LENGTH: usize = 5;

    // which match to ask the server for, from the multiplayer menu
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum JoinBy {
        Quick,   // whoever is waiting
        Private, // a new match, for a friend with its code
        Code,    // a friend's match, by its code
    }

    // what a button on the multiplayer screens does
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum MenuAction {
        Join(JoinBy),
        PickMap(usize), // play offline on maps[it] (main.sh's)
        Letter(char), // type it in the code
        Erase,        // the code's last letter
        Submit,       // join with the code
        Back,         // leave the screen (Cancel, while waiting for a friend; the end screen's Main menu)
        Continue,     // the end screen's Continue: play on
        Pause,        // the HUD's pause button
        Resume,       // the pause screen's: play on
        Save,         // save the game (offline)
        Leave,        // ask to leave the game
        Stay,         // don't leave after all
        ConfirmLeave, // leave the game
        SaveAndLeave, // save, then leave (offline)
    }

    // a button on the multiplayer screens (mp-menu-buttons.sh,
    // code-buttons.sh or notice-buttons.sh): press-button.sh clicks it and
    // draw-menu-buttons.sh draws it
    struct MenuButton {
        rect: Rect,
        label: String,
        action: MenuAction,
        enabled: bool, // greyed out (and clicks do nothing) when false
    }

    // sharecmd's lockstep server: "start", "turn" or "end"
    #[derive(serde::Deserialize)]
    struct ServerMsg {
        #[serde(rename = "type")]
        kind: String,
        #[serde(default)]
        turn: u32,
        // "turn": each player's commands, kept as raw JSON so one unknown
        // command can't break the whole turn (null when a player sent none)
        #[serde(default)]
        all: [Option<Vec<serde_json::Value>>; 2],
        #[serde(default)]
        player: usize,
        #[serde(default)]
        seed: i64,
        #[serde(default)]
        reason: String,
    }

    // this player's commands for one turn
    #[derive(serde::Serialize)]
    struct CmdsMsg<'a> {
        #[serde(rename = "type")]
        kind: &'static str,
        turn: u32,
        cmds: &'a [Command],
    }

EOF
