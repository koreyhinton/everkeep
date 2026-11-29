#!/bin/bash

# The game's constants and types, printed by main.sh and by the tests, so
# both compile the snippets against the same definitions. Prints Rust items
# only (no imports); it uses macroquad's Vec2 and Rect, and serde paths.

cat << 'EOF'

    // the world's size, in pixels; the view scrolls over it
    const WORLD_W: f32 = 3200.0;
    const WORLD_H: f32 = 2400.0;

    // the map's tiles, and the pathfinding grid's cells (2 x 2 to a tile)
    const TILE: f32 = 64.0;
    const CELL: f32 = 32.0;
    const GRID_W: usize = (WORLD_W / CELL) as usize;
    const GRID_H: usize = (WORLD_H / CELL) as usize;
    // a tree's trunk stands this far above its picture's bottom, so it looks
    // rooted in its tile
    const TREE_BASE: f32 = 24.0;

    // A map: where players' bases can start, and its tiles. world-reset.sh
    // shuffles the spawn spots with the game's seed and gives player n the
    // n-th one, so a map needs at least 2.
    struct Map {
        name: &'static str, // shown above the objectives
        // the last objective, worded to fit where this map's enemies are
        final_objective: &'static str,
        // the story shown before a game on this map, one entry per paragraph
        preamble: &'static [&'static str],
        spawns: &'static [Vec2],
        // one row of TILE-sized tiles per string, from the world's top-left:
        // 'T' is a tree (blocks walking and building), anything else grass.
        // Tiles past the world's edge are ignored.
        tiles: &'static [&'static str],
    }

    // the default map: one spawn spot near each corner of the world, inset
    // so a hall and its spread fit inside
    const DEFAULT_MAP: Map = Map {
        name: "Winter's Edge",
        final_objective: "Clear the king's forest",
        preamble: &[
            "As you enter the land surrounding the noxious woods, you break the royal family's seal on a message \
             meant for your arrival, unroll it, and read the words, words that are equally inspiring and troubling:",
            "\"New settlements are forming as far into the land as one can go, out to a place known in days past \
             as Winter's Edge. The royal family has sanctioned these settlements, in lands that once thrived before \
             the beasts arrived. These evil beas- nay, monsters! - have emerged from the deepest, uttermost, \
             uninhabitable pith of the forest to plunder and kill. The royal family applauds your bravery. May \
             divine protection be with you, and may the creatures of the Woods be condemned. Goodwill toward you, \
             as you go to a place where we cannot.\"",
        ],
        spawns: &[
            Vec2::new(500.0, 400.0),                     // top-left
            Vec2::new(WORLD_W - 500.0, 400.0),           // top-right
            Vec2::new(500.0, WORLD_H - 300.0),           // bottom-left
            Vec2::new(WORLD_W - 500.0, WORLD_H - 300.0), // bottom-right
        ],
        // trees along the edges, 2 or 3 deep, clear of the spawn spots
        tiles: &[
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TT..............T...T..T.T...T..T.T.............TT",
            "TTT.............................................TT",
            "TT..............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT..............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT..............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT..............................................TT",
            "TT.............................................TTT",
            "TT..............................................TT",
            "TTT.............................................TT",
            "TT................T..T.T...T..T.T...............TT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
        ],
    };

    // the unit's body, relative to its feet
    const UNIT_HITBOX: Rect = Rect::new(-24.0, -64.0, 48.0, 64.0);
    const UNIT_SPEED: f32 = 200.0;
    // spacing between units in a group move
    const MOVE_SPACING: f32 = 48.0;

    // a main hall's footprint, relative to its bottom-center position, and
    // its 320x256 texture's offset from that position
    const HALL_HITBOX: Rect = Rect::new(-128.0, -112.0, 256.0, 112.0);
    const HALL_TEXTURE_OFFSET: Vec2 = Vec2::new(-160.0, -256.0);
    const HALL_TEXTURE_SIZE: Vec2 = Vec2::new(320.0, 256.0);

    // a left press and release closer than this (screen pixels) is a click,
    // not a drag
    const DRAG_THRESHOLD: f32 = 5.0;

    // economy
    const START_GOLD: u32 = 500;
    const HALL_COST: u32 = 200;
    const PAWN_COST: u32 = 50;

    // building and training take sim ticks (60 a second)
    const HALL_BUILD_TICKS: u32 = 20 * 60;
    const PAWN_TRAIN_TICKS: u32 = 5 * 60;
    // a builder works on a building while its feet are this close to the
    // building's footprint
    const BUILD_REACH: f32 = 48.0;

    // the HUD is a strip along the bottom of the screen; the minimap sits in
    // its bottom-left
    const HUD_H: f32 = 120.0;
    // the view scrolls to keep a walking unit this far inside its edges
    const SCROLL_MARGIN: f32 = 120.0;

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
    // the "get to a warrior" flow: listed, but nothing completes these yet
    const OBJ_BUILD_HOUSE: u32 = 1 << 2;
    const OBJ_BUY_VILLAGER: u32 = 1 << 3;
    const OBJ_BUILD_FIELDHOUSE: u32 = 1 << 4;
    const OBJ_BUILD_BARRACKS: u32 = 1 << 5;
    const OBJ_TRAIN_WARRIOR: u32 = 1 << 6;
    // the map's final objective (its text is Map::final_objective); nothing
    // completes it until there are enemies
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
    enum BuildingKind {
        MainHall,
    }

    impl BuildingKind {
        fn label(self) -> &'static str {
            match self {
                BuildingKind::MainHall => "Main Hall",
            }
        }
        fn cost(self) -> u32 {
            match self {
                BuildingKind::MainHall => HALL_COST,
            }
        }
        fn build_ticks(self) -> u32 {
            match self {
                BuildingKind::MainHall => HALL_BUILD_TICKS,
            }
        }
        // its footprint, relative to its bottom-center position
        fn hitbox(self) -> Rect {
            match self {
                BuildingKind::MainHall => HALL_HITBOX,
            }
        }
        // its picture's top-left, relative to its bottom-center position, and
        // the picture's size
        fn texture_offset(self) -> Vec2 {
            match self {
                BuildingKind::MainHall => HALL_TEXTURE_OFFSET,
            }
        }
        fn texture_size(self) -> Vec2 {
            match self {
                BuildingKind::MainHall => HALL_TEXTURE_SIZE,
            }
        }
    }

    // what a HUD button does when clicked
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum HudAction {
        Build(BuildingKind), // start placing it (a pawn is selected)
        TrainPawn(u32),      // at this hall
    }

    // a HUD button, from hud-buttons.sh: update-hud.sh clicks it and
    // draw-hud.sh draws it
    struct HudButton {
        rect: Rect,
        label: &'static str,
        action: HudAction,
        enabled: bool, // greyed out (and clicks do nothing) when false
    }

    struct Unit {
        id: u32,
        owner: usize, // player 0 (blue) or 1 (red)
        pos: Vec2,    // feet, world space
        target: Vec2,
        dir: Vec2,
        speed: f32,
        hitbox: Rect,
        selected: bool, // local to this player, not part of the sim
        flip: bool,
        running: bool,
        frame: Rect, // source rect in the sprite sheet; zero-sized until animated
        // the waypoints to walk through before target, from apply-path.sh
        path: Vec<Vec2>,
        repath: bool, // target changed: main.sh finds a new path this turn
        builds: Option<u32>, // the building it's been sent to build
        working: bool,       // building this tick (drawn hammering)
    }

    struct Building {
        id: u32,
        owner: usize,
        kind: BuildingKind,
        pos: Vec2, // bottom-center, world space
        hitbox: Rect,
        selected: bool,
        seen: bool, // local: this player has seen it (rival buildings stay drawn once seen)
        built: u32,    // construction ticks done; finished at kind.build_ticks()
        training: u32, // ticks left on the pawn it's training, 0 when idle
    }

    impl Building {
        fn finished(&self) -> bool {
            self.built >= self.kind.build_ticks()
        }
    }

    // Everything the sim changes (units, buildings, gold, next_id, objectives,
    // grid) changes only in the sim snippets, the same way on every player's
    // machine. The rest is this player's own: selection, placing, the drag,
    // the view, the fog (explored, and each building's seen), and whether
    // the quest bubble is open.
    struct World {
        units: Vec<Unit>,
        buildings: Vec<Building>,
        gold: [u32; 2], // per player
        me: usize,      // this player's index
        placing: Option<BuildingKind>,
        drag_start: Option<Vec2>, // screen space
        view: Vec2,               // world position of the screen's top-left
        next_id: u32,             // the id of the next unit or building
        outbox: Vec<Command>,     // this player's orders, not yet applied
        objectives: [u32; 2],     // per player: the OBJ_ bits they've completed
        grid: PathGrid,           // GRID_W x GRID_H cells: trees and halls block them
        explored: Vec<bool>,      // FOG_W x FOG_H fog cells this player has seen
        objectives_open: bool,    // the quest bubble lists every objective, not just the next
    }

    // An order. On the wire: {"op":"move","units":[0,1],"x":740,"y":300}.
    // Positions are whole world pixels, so both players apply the same values.
    #[derive(Clone, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    #[serde(tag = "op", rename_all = "snake_case")]
    enum Command {
        // pawns: the builders, who walk over and build it
        PlaceBuilding { kind: BuildingKind, x: i32, y: i32, pawns: Vec<u32> },
        TrainPawn { hall: u32 },
        Move { units: Vec<u32>, x: i32, y: i32 },
    }

    // sharecmd's lockstep server: the reply to POST /match
    #[derive(serde::Deserialize)]
    struct MatchResp {
        match_id: String,
        player: usize,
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
