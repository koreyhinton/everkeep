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

    // a village house's footprint and its 128x192 texture (House1-3)
    const HOUSE_HITBOX: Rect = Rect::new(-64.0, -96.0, 128.0, 96.0);
    const HOUSE_TEXTURE_OFFSET: Vec2 = Vec2::new(-64.0, -192.0);
    const HOUSE_TEXTURE_SIZE: Vec2 = Vec2::new(128.0, 192.0);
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

    // economy
    const START_GOLD: u32 = 500;
    const HALL_COST: u32 = 200;
    const PAWN_COST: u32 = 50;
    const HOUSE_COST: u32 = 100;
    const VILLAGER_COST: u32 = 75;
    // each villager pays its lord TRIBUTE gold every TRIBUTE_TURNS turns (10 s)
    const TRIBUTE: u32 = 10;
    const TRIBUTE_TURNS: u32 = 100;
    // a house holds this many villagers, one with each tool
    const HOUSE_VILLAGERS: usize = 4;
    // a slaughtered sheep comes back to its yard after this many turns (10 s)
    const SHEEP_AWAY_TURNS: u32 = 100;
    // a villager works its chore this many turns (3 s), then rests at home
    // this many (1 s)
    const WORK_TURNS: u32 = 30;
    const REST_TURNS: u32 = 10;

    // building and training take sim ticks (60 a second)
    const HALL_BUILD_TICKS: u32 = 20 * 60;
    const PAWN_TRAIN_TICKS: u32 = 5 * 60;
    const HOUSE_BUILD_TICKS: u32 = 10 * 60;
    const VILLAGER_TRAIN_TICKS: u32 = 5 * 60;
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
    const OBJ_BUILD_HOUSE: u32 = 1 << 2;
    const OBJ_BUY_VILLAGER: u32 = 1 << 3;
    // the rest of the "get to a warrior" flow: listed, but nothing completes
    // these yet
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
        House, // a village house
    }

    // every kind, in the order the HUD's Build buttons list them
    const BUILDING_KINDS: [BuildingKind; 2] = [BuildingKind::MainHall, BuildingKind::House];

    impl BuildingKind {
        fn label(self) -> &'static str {
            match self {
                BuildingKind::MainHall => "Main Hall",
                BuildingKind::House => "Village House",
            }
        }
        // its HUD button, for a selected pawn
        fn build_label(self) -> &'static str {
            match self {
                BuildingKind::MainHall => "Build Main Hall",
                BuildingKind::House => "Build Village House",
            }
        }
        fn cost(self) -> u32 {
            match self {
                BuildingKind::MainHall => HALL_COST,
                BuildingKind::House => HOUSE_COST,
            }
        }
        fn build_ticks(self) -> u32 {
            match self {
                BuildingKind::MainHall => HALL_BUILD_TICKS,
                BuildingKind::House => HOUSE_BUILD_TICKS,
            }
        }
        // the kind of building its owner needs, finished, before building it
        fn needs(self) -> Option<BuildingKind> {
            match self {
                BuildingKind::MainHall => None,
                BuildingKind::House => Some(BuildingKind::MainHall),
            }
        }
        // what it trains, and how long one takes
        fn trains(self) -> UnitKind {
            match self {
                BuildingKind::MainHall => UnitKind::Pawn,
                BuildingKind::House => UnitKind::Villager,
            }
        }
        // taking it down (selling it) takes half as long as building it
        fn sell_ticks(self) -> u32 {
            self.build_ticks() / 2
        }
        fn train_ticks(self) -> u32 {
            match self {
                BuildingKind::MainHall => PAWN_TRAIN_TICKS,
                BuildingKind::House => VILLAGER_TRAIN_TICKS,
            }
        }
        // its footprint, relative to its bottom-center position
        fn hitbox(self) -> Rect {
            match self {
                BuildingKind::MainHall => HALL_HITBOX,
                BuildingKind::House => HOUSE_HITBOX,
            }
        }
        // the ground it needs clear around it, footprint included
        fn clearance(self) -> Rect {
            match self {
                BuildingKind::MainHall => HALL_HITBOX,
                BuildingKind::House => HOUSE_YARD,
            }
        }
        // its picture's top-left, relative to its bottom-center position, and
        // the picture's size
        fn texture_offset(self) -> Vec2 {
            match self {
                BuildingKind::MainHall => HALL_TEXTURE_OFFSET,
                BuildingKind::House => HOUSE_TEXTURE_OFFSET,
            }
        }
        fn texture_size(self) -> Vec2 {
            match self {
                BuildingKind::MainHall => HALL_TEXTURE_SIZE,
                BuildingKind::House => HOUSE_TEXTURE_SIZE,
            }
        }
        // its picture in the building textures, per owner: [Castle, House1,
        // House2, House3]; a house's variant picks one of the three
        fn texture_index(self, variant: u8) -> usize {
            match self {
                BuildingKind::MainHall => 0,
                BuildingKind::House => 1 + (variant as usize % 3),
            }
        }
    }

    #[derive(Clone, Copy, Debug, PartialEq)]
    enum UnitKind {
        Pawn,     // the player's builder: selectable, takes orders
        Villager, // works around its house on its own and pays tribute
    }

    // a villager's tool, and so its chore: a pickaxe mines its yard's gold
    // stone, an axe chops its tree, a knife slaughters its sheep (they carry
    // gold, wood or meat home), and a hammer mends the house. A house's
    // villagers each have a different tool.
    #[derive(Clone, Copy, Debug, PartialEq)]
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
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum Chore {
        ToWork,
        Working,
        ToHome,
        Resting,
    }

    // a yard's props, around its house
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum PropKind {
        Tree,
        Gold,
        Sheep,
    }

    struct Prop {
        kind: PropKind,
        pos: Vec2,   // its base, world space
        house: u32,  // the house whose yard it's in
        variant: u8, // which tree or gold stone picture
        away: u32,   // a slaughtered sheep: turns until it's back (0 when it's here)
    }

    impl Prop {
        // trees and gold stones block the ground at their base; sheep don't
        fn blocks(&self) -> bool {
            self.kind != PropKind::Sheep
        }
    }

    // whether player can put a building of this kind at pos (its
    // bottom-center): the ground it needs clear (its footprint, and a
    // house's yard) is in the world, with no tree, building or yard prop on
    // it and no unit standing in the footprint, and the player has the
    // finished building it needs. apply-commands.sh checks every order with
    // it, and update-placement.sh colors the ghost by it, so they agree.
    fn can_place(
        kind: BuildingKind,
        pos: Vec2,
        player: usize,
        units: &[Unit],
        buildings: &[Building],
        grid: &PathGrid,
    ) -> bool {
        let hitbox = kind.hitbox();
        let rect = Rect::new(pos.x + hitbox.x, pos.y + hitbox.y, hitbox.w, hitbox.h);
        let clearance = kind.clearance();
        let area = Rect::new(pos.x + clearance.x, pos.y + clearance.y, clearance.w, clearance.h);
        let in_world = area.x >= 0.0 && area.y >= 0.0 && area.right() <= WORLD_W && area.bottom() <= WORLD_H;
        // the area's cells, none blocked (trees, buildings, yard props: a
        // building blocks every cell its footprint touches)
        let mut on_trees = false;
        let ax1 = ((area.right() / CELL).ceil().max(0.0) as usize).min(grid.w);
        let ay1 = ((area.bottom() / CELL).ceil().max(0.0) as usize).min(grid.h);
        for cy in (area.y / CELL).floor().max(0.0) as usize..ay1 {
            for cx in (area.x / CELL).floor().max(0.0) as usize..ax1 {
                on_trees = on_trees || grid.blocked[cy * grid.w + cx];
            }
        }
        // no unit standing in the footprint's cells
        let x0 = (rect.x / CELL).floor().max(0.0);
        let y0 = (rect.y / CELL).floor().max(0.0);
        let x1 = (rect.right() / CELL).ceil().max(0.0);
        let y1 = (rect.bottom() / CELL).ceil().max(0.0);
        let on_unit = units.iter().any(|unit| {
            let cx = (unit.pos.x / CELL).floor();
            let cy = (unit.pos.y / CELL).floor();
            cx >= x0 && cx < x1 && cy >= y0 && cy < y1
        });
        let needs_met = match kind.needs() {
            None => true,
            Some(need) => buildings.iter().any(|building| building.kind == need && building.owner == player && building.finished()),
        };
        in_world && !on_trees && !on_unit && needs_met
    }

    // the sim's random numbers: SplitMix64, the same on every platform and
    // Rust version. World::rng carries its state, so every player's picks
    // (a house's picture and yard, a villager's tool) agree.
    fn next_random(rng: &mut u64) -> u64 {
        *rng = rng.wrapping_add(0x9E3779B97F4A7C15);
        let mut z = *rng;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58476D1CE4E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D049BB133111EB);
        z ^ (z >> 31)
    }

    // the pawn sprite sheets (Units/<color> Units/Pawn/Pawn_<name>.png), with
    // their frame counts; pawn_sheet picks one for a unit
    const PAWN_SHEETS: [(&str, u32); 20] = [
        ("Idle", 8),
        ("Run", 6),
        ("Interact Hammer", 3),
        ("Idle Axe", 8),
        ("Idle Hammer", 8),
        ("Idle Knife", 8),
        ("Idle Pickaxe", 8),
        ("Run Axe", 6),
        ("Run Hammer", 6),
        ("Run Knife", 6),
        ("Run Pickaxe", 6),
        ("Interact Axe", 6),
        ("Interact Knife", 4),
        ("Interact Pickaxe", 6),
        ("Idle Gold", 8),
        ("Idle Wood", 8),
        ("Idle Meat", 8),
        ("Run Gold", 6),
        ("Run Wood", 6),
        ("Run Meat", 6),
    ];

    // the sheet a unit draws (an index into PAWN_SHEETS): working, it uses
    // its tool (a builder hammers); carrying, it holds its load; otherwise it
    // runs or stands, holding its tool if it has one
    fn pawn_sheet(unit: &Unit) -> usize {
        let tool = unit.tool as usize; // 0 none, then axe, hammer, knife, pickaxe
        let load = match unit.tool {
            Tool::Pickaxe => 0, // gold
            Tool::Axe => 1,     // wood
            _ => 2,             // meat
        };
        if unit.working {
            match unit.tool {
                Tool::Axe => 11,
                Tool::Knife => 12,
                Tool::Pickaxe => 13,
                _ => 2,
            }
        } else if unit.carrying {
            if unit.running { 17 + load } else { 14 + load }
        } else if tool > 0 {
            if unit.running { 6 + tool } else { 2 + tool }
        } else {
            unit.running as usize
        }
    }

    // what a HUD button does when clicked
    #[derive(Clone, Copy, Debug, PartialEq)]
    enum HudAction {
        Build(BuildingKind), // start placing it (a pawn is selected)
        TrainPawn(u32),      // at this hall
        BuyVillager(u32),    // at this house
        Sell(u32),           // this building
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
        working: bool,       // building or working its chore (drawn with its tool)
        kind: UnitKind,
        // a villager's: its tool, its house, where it is in its round (and
        // the turns left in this part), whether it's carrying its load home,
        // and the turns until its next tribute
        tool: Tool,
        home: Option<u32>,
        chore: Chore,
        timer: u32,
        carrying: bool,
        tribute: u32,
    }

    impl Unit {
        // a pawn of owner's, standing at pos
        fn new(id: u32, owner: usize, pos: Vec2) -> Unit {
            Unit {
                id,
                owner,
                pos,
                target: pos,
                dir: Vec2::ZERO,
                speed: UNIT_SPEED,
                hitbox: UNIT_HITBOX,
                selected: false,
                flip: false,
                running: false,
                frame: Rect::new(0.0, 0.0, 0.0, 0.0),
                path: vec![],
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
            }
        }
        // whether its owner can select it and give it orders (villagers work
        // on their own)
        fn selectable(&self) -> bool {
            self.kind == UnitKind::Pawn
        }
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
        training: u32, // ticks left on the unit it's training, 0 when idle
        variant: u8,   // which picture, for a kind that has several (a house)
        // ticks left taking it down, once sold (0 when it isn't); when it's
        // down, it's gone and its owner gets back what it cost
        selling: u32,
    }

    impl Building {
        // owner's building of this kind, just placed (not built yet)
        fn new(id: u32, owner: usize, kind: BuildingKind, pos: Vec2) -> Building {
            Building {
                id,
                owner,
                kind,
                pos,
                hitbox: kind.hitbox(),
                selected: false,
                seen: false,
                built: 0,
                training: 0,
                variant: 0,
                selling: 0,
            }
        }
        fn finished(&self) -> bool {
            self.built >= self.kind.build_ticks()
        }
    }

    // Everything the sim changes (units, buildings, props, gold, next_id,
    // objectives, grid, rng) changes only in the sim snippets, the same way on every player's
    // machine. The rest is this player's own: selection, placing, the drag,
    // the view, the fog (explored, and each building's seen), and whether
    // the quest bubble is open.
    struct World {
        units: Vec<Unit>,
        buildings: Vec<Building>,
        props: Vec<Prop>, // the houses' yards
        gold: [u32; 2], // per player
        me: usize,      // this player's index
        placing: Option<BuildingKind>,
        placing_ok: bool, // the building being placed can go under the mouse (else the ghost is red)
        drag_start: Option<Vec2>, // screen space
        view: Vec2,               // world position of the screen's top-left
        next_id: u32,             // the id of the next unit or building
        outbox: Vec<Command>,     // this player's orders, not yet applied
        objectives: [u32; 2],     // per player: the OBJ_ bits they've completed
        grid: PathGrid,           // GRID_W x GRID_H cells: trees and halls block them
        explored: Vec<bool>,      // FOG_W x FOG_H fog cells this player has seen
        objectives_open: bool,    // the quest bubble lists every objective, not just the next
        rng: u64,                 // the sim's random numbers (next_random), from the seed
    }

    // An order. On the wire: {"op":"move","units":[0,1],"x":740,"y":300}.
    // Positions are whole world pixels, so both players apply the same values.
    #[derive(Clone, Debug, PartialEq, serde::Serialize, serde::Deserialize)]
    #[serde(tag = "op", rename_all = "snake_case")]
    enum Command {
        // pawns: the builders, who walk over and build it
        PlaceBuilding { kind: BuildingKind, x: i32, y: i32, pawns: Vec<u32> },
        TrainPawn { hall: u32 },
        BuyVillager { house: u32 },
        // take a building down (it's gone, and its cost back, after
        // kind.sell_ticks()); a house's villagers leave with it, their cost
        // back too
        SellBuilding { building: u32 },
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
