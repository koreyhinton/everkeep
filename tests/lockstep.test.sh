#!/bin/bash

# Prints the lockstep tests as one Rust file (test.sh writes it to
# tests/lockstep.rs).
#
# Online, every player runs the sim on their own machine. They stay in step
# only if the sim is deterministic: the same seed and the same commands on
# the same turns must give the same world on every machine. These tests run
# the game's sim steps (world-reset, can-place and apply-command, find-path and
# apply-path, update-villagers, update-units, update-buildings,
# update-objectives, world-checksum) the way
# main.sh's tick loop does, and check the rules that keep a command from the
# network from cheating or crashing the sim, and units out of trees and
# halls. They
# also check the messages exchanged with sharecmd's lockstep server
# (net-turn-msg.sh out, net-recv.sh in).

: "${NSMAP:?set NSMAP (see test.sh)}"

cd "$(dirname "${BASH_SOURCE[0]}")/../src" || exit 1

v=mn_
# maps
export ${v}reset_World=world
export ${v}reset_Map=map
export ${v}reset_Seed=seed
export ${v}canapply_Kind=*site_kind
export ${v}canapply_Pos=site_pos
export ${v}canapply_Player=player
export ${v}canapply_Units=world.units
export ${v}canapply_Buildings=world.buildings
export ${v}canapply_Grid=world.grid
export ${v}canapply_Builders=site_builders
export ${v}canapply_Ok=placeable
export ${v}apply_Command=cmd
export ${v}apply_SitePos=site_pos
export ${v}apply_Placeable=placeable
export ${v}apply_Player=player
export ${v}apply_Units=world.units
export ${v}apply_Buildings=world.buildings
export ${v}apply_Gold=world.gold
export ${v}apply_NextId=world.next_id
export ${v}apply_Grid=world.grid
export ${v}apply_Props=world.props
export ${v}apply_Rng=world.rng
export ${v}rival_Script=script
export ${v}rival_Turn=turn
export ${v}rival_Player=1
export ${v}rival_Start=world.start[1]
export ${v}rival_Units=world.units
export ${v}rival_Buildings=world.buildings
export ${v}rival_Out=world.out
export ${v}rival_Orders=rival_cmds
export ${v}vill_Units=world.units
export ${v}vill_Buildings=world.buildings
export ${v}vill_Props=world.props
export ${v}vill_Gold=world.gold
export ${v}vill_Neighbors=${v}simneighbors_Neighbors
export ${v}simneighbors_Buildings=world.buildings
export ${v}enemies_Units=world.units
export ${v}enemies_Grid=world.grid
export ${v}enemies_Owner=world.units[unit_i].owner
export ${v}path_Grid=${v}enemies_Blocked
export ${v}path_Start=path_start
export ${v}path_Goal=path_goal
export ${v}path_Path=path_cells
export ${v}path_Found=path_found
export ${v}applypath_Unit=world.units[unit_i]
export ${v}applypath_Cells=path_cells
export ${v}applypath_Found=path_found
export ${v}applypath_Grid=${v}enemies_Blocked
export ${v}unblock_Grid=${v}enemies_Blocked
export ${v}unblock_Start=path_start
export ${v}units_Units=world.units
export ${v}units_DeltaT=TICK_SECS
export ${v}units_Grid=world.grid
export ${v}sep_Units=world.units
export ${v}sep_Grid=world.grid
export ${v}fights_Units=world.units
export ${v}fights_Buildings=world.buildings
export ${v}strike_Units=world.units
export ${v}strike_Buildings=world.buildings
export ${v}strike_MonstersKilled=world.monsters_killed
export ${v}strike_Projectiles=world.projectiles
export ${v}shoot_Buildings=world.buildings
export ${v}shoot_Units=world.units
export ${v}shoot_Projectiles=world.projectiles
export ${v}fly_Projectiles=world.projectiles
export ${v}fly_Units=world.units
export ${v}fly_Buildings=world.buildings
export ${v}fly_MonstersKilled=world.monsters_killed
export ${v}fly_Blasts=world.blasts
export ${v}defeat_Units=world.units
export ${v}defeat_Buildings=world.buildings
export ${v}defeat_Out=world.out
export ${v}defeat_HadHall=world.had_hall
export ${v}defeat_Ticks=world.ticks
export ${v}simnight_Ticks=world.ticks
export ${v}simnight_Next=_sim_next_night
export ${v}raids_Last=${v}simnight_Last
export ${v}obj_Last=${v}simnight_Last
export ${v}raids_Units=world.units
export ${v}raids_Raids="playing().raids"
export ${v}raids_Lairs="playing().lairs"
export ${v}raids_Ticks=world.ticks
export ${v}raids_Greed=world.greed
export ${v}raids_Raided=world.raided
export ${v}raids_Rng=world.rng
export ${v}raids_NextId=world.next_id
export ${v}raids_Grid=world.grid
export ${v}bld_Units=world.units
export ${v}bld_Buildings=world.buildings
export ${v}bld_Grid=world.grid
export ${v}bld_NextId=world.next_id
export ${v}bld_Props=world.props
export ${v}bld_Gold=world.gold
export ${v}bld_Rng=world.rng
export ${v}bld_Ruins=world.ruins
export ${v}obj_Units=world.units
export ${v}obj_Buildings=world.buildings
export ${v}obj_Objectives=world.objectives
export ${v}obj_MonstersKilled=world.monsters_killed
export ${v}obj_Objective="playing().objective"
export ${v}obj_Ticks=world.ticks
export ${v}obj_Out=world.out
export ${v}obj_HadHall=world.had_hall
export ${v}sum_World=world
export ${v}sum_Checksum=checksum
export ${v}msg_Commands=commands
export ${v}msg_NextSend=next_send
export ${v}msg_TurnMsg=turn_msg
export ${v}recv_Text=text
export ${v}recv_Confirmed=confirmed
export ${v}recv_Started=started
export ${v}recv_EndReason=end_reason
export ${v}save_World=world
export ${v}save_MapName=map_name
export ${v}save_MapHash=map_hash
export ${v}readsave_Known=known
export ${v}lshash_Map=map
export ${v}lshash_Hash=hash
export ${v}save_Tick=tick
export ${v}save_Turn=turn
export ${v}save_Confirmed=confirmed
export ${v}save_Text=text
export ${v}readsave_Text=text
export ${v}readsave_Read=read
export ${v}applysave_Save=save
export ${v}applysave_World=world
export ${v}applysave_Tick=tick
export ${v}applysave_Turn=turn
export ${v}applysave_Confirmed=confirmed

cat << EOF
// Code generated by tests/lockstep.test.sh. DO NOT EDIT.
#![allow(non_snake_case)]
// the game's models cover more than these tests use
#![allow(dead_code)]

use macroquad::prelude::*;
use std::collections::BTreeMap;
use std::ops::RangeInclusive;

EOF

# the game's constants and types, and orc pathfinding's PathGrid
./models.sh
# and the built-in maps, read from their files: DEFAULT_MAP, OUTER_GATES, MAPS
../tests/built-in-maps.sh ${v}
${ORC_PATHFINDING}/models.sh "${ORC_PATHFINDING_VERSION}" || exit 1

cat << EOF

fn screen_width() -> f32 {
    800.0
}

fn screen_height() -> f32 {
    600.0
}

// the default map with nothing in the middle: trees along the edges, no
// forest and no monsters. For tests about the game's rules, which shouldn't
// depend on how a map is laid out.
const OPEN_ROWS: [&str; 48] = {
    let mut rows = ["TT............................................................TT"; 48];
    rows[0] = "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT";
    rows[1] = rows[0];
    rows[46] = rows[0];
    rows[47] = rows[0];
    rows
};
static OPEN_GROUND: std::sync::LazyLock<Map> = std::sync::LazyLock::new(|| Map {
    tiles: OPEN_ROWS.iter().map(|row| row.to_string()).collect(),
    lairs: vec![],
    entrances: vec![],
    ..DEFAULT_MAP.clone()
});

// a new game on open ground
fn new_world(seed: u64) -> World {
    new_world_on(&OPEN_GROUND, seed)
}

thread_local! {
    static PLAYING: std::cell::Cell<&'static Map> = std::cell::Cell::new(&DEFAULT_MAP);
}

// the map whose raids and objective the sim plays by in this test (each
// test runs on a thread of its own): Winter's Edge, unless the test starts
// a game with new_game_on
fn playing() -> &'static Map {
    PLAYING.with(|map| map.get())
}

// a new game on this map, the sim playing by its raids and objective too
fn new_game_on(map: &'static Map, seed: u64) -> World {
    PLAYING.with(|playing| playing.set(map));
    new_world_on(map, seed)
}

// the map without the raids that always come (Raid::always), so a long
// test of something else plays out with no raid unless someone's greedy
fn greed_raids_only(map: &Map) -> &'static Map {
    let raids: Vec<Raid> = map.raids.iter().filter(|raid| !raid.always).cloned().collect();
    Box::leak(Box::new(Map { raids, ..map.clone() }))
}

// a new game on this map
fn new_world_on(map: &Map, seed: u64) -> World {
    let mut world = NEW_WORLD;
    ` ./world-reset.sh ${v}reset_ `
    world
}

// new_world, but the rival (player 1) has no pawn: an idle, finished hall
// stands where it started, with its cells blocked (it takes the pawn's id).
// For tests about something else, with a rival hall to find or walk around.
fn rival_hall_world(seed: u64) -> World {
    let mut world = new_world(seed);
    let at = world.units.iter().position(|unit| unit.owner == 1).unwrap();
    let pawn = world.units.remove(at);
    let mut hall = Building {
        id: pawn.id,
        owner: 1,
        kind: BuildingKind::MainHall,
        pos: pawn.pos,
        hitbox: HALL_HITBOX,
        ..NEW_BUILDING
    };
    hall.built = HALL_BUILD_TICKS;
    let rect = Rect::new(pawn.pos.x + HALL_HITBOX.x, pawn.pos.y + HALL_HITBOX.y, HALL_HITBOX.w, HALL_HITBOX.h);
    for cy in (rect.y / CELL).floor() as usize..((rect.bottom() / CELL).ceil() as usize).min(GRID_H) {
        for cx in (rect.x / CELL).floor() as usize..((rect.right() / CELL).ceil() as usize).min(GRID_W) {
            world.grid.blocked[cy * GRID_W + cx] = true;
        }
    }
    world.buildings.push(hall);
    world
}

// main.sh's tick loop, with every turn's commands already confirmed:
// apply both players' commands at each turn and find the paths they need,
// then step the units and buildings and check the objectives each tick
fn run_turns(world: &mut World, confirmed: BTreeMap<u32, [Vec<Command>; 2]>, turns: u32) {
    run_turns_watching(world, confirmed, turns, |_| {});
}

// run_turns, calling watch after every tick
fn run_turns_watching(
    world: &mut World,
    confirmed: BTreeMap<u32, [Vec<Command>; 2]>,
    turns: u32,
    watch: impl FnMut(&World),
) {
    run_turns_with_rival(world, confirmed, turns, &[], 0, watch);
}

// run_turns_watching, with player 1 as the offline rival following script
// (rival-orders.sh, as main.sh's offline loopback does), its turns counted
// from first_turn
fn run_turns_with_rival(
    world: &mut World,
    mut confirmed: BTreeMap<u32, [Vec<Command>; 2]>,
    turns: u32,
    script: &[RivalStep],
    first_turn: u32,
    mut watch: impl FnMut(&World),
) {
    for tick in 0..turns * TICKS_PER_TURN {
        if tick % TICKS_PER_TURN == 0 {
            let mut turn_cmds = confirmed.remove(&(tick / TICKS_PER_TURN)).unwrap_or_default();
            let turn = first_turn + tick / TICKS_PER_TURN;
            let mut rival_cmds: Vec<Command> = vec![];
            ` ./rival-orders.sh ${v}rival_ `
            turn_cmds[1].extend(rival_cmds);
            for player in 0..2usize {
                for cmd in turn_cmds[player].iter() {
                    let mut site_pos = Vec2::ZERO;
                    let mut placeable = false;
                    if let Command::PlaceBuilding { kind: site_kind, x, y, pawns: site_builders } = cmd {
                        site_pos = vec2((*x).clamp(0, WORLD_W as i32) as f32, (*y).clamp(0, WORLD_H as i32) as f32);
                        ` ./can-place.sh ${v}canapply_ `
                    }
                    ` ./apply-command.sh ${v}apply_ `
                }
            }
            ` ./neighbor-houses.sh ${v}simneighbors_ `
            ` ./update-villagers.sh ${v}vill_ `
            for unit_i in 0..world.units.len() {
                if world.units[unit_i].repath {
                ` ./block-enemies.sh ${v}enemies_ `
                    let unit_pos = world.units[unit_i].pos;
                    let unit_target = world.units[unit_i].target;
                    let mut path_start = ((unit_pos.x / CELL) as usize, (unit_pos.y / CELL) as usize);
                    let path_goal = ((unit_target.x / CELL) as usize, (unit_target.y / CELL) as usize);
                    ` ./leave-blocked.sh ${v}unblock_ `
                    ` ${ORC_PATHFINDING}/snippets/find-path.sh ${v}path_ `
                    ` ./apply-path.sh ${v}applypath_ `
                }
            }
        }
        ` ./update-fights.sh ${v}fights_ `
        ` ./update-units.sh ${v}units_ `
        ` ./separate-units.sh ${v}sep_ `
        ` ./shoot.sh ${v}shoot_ `
        ` ./fly.sh ${v}fly_ `
        ` ./strike.sh ${v}strike_ `
        ` ./update-buildings.sh ${v}bld_ `
        ` ./update-defeat.sh ${v}defeat_ `
        world.ticks += 1;
        ` ./which-night.sh ${v}simnight_ `
        ` ./update-raids.sh ${v}raids_ `
        ` ./update-objectives.sh ${v}obj_ `
        watch(world);
    }
}

// x moved this far toward the middle of the world, so a hall placed there
// isn't pushed into the trees along the edge
fn inward(x: f32, by: f32) -> i32 {
    (if x < WORLD_W / 2.0 { x + by } else { x - by }) as i32
}

// an order to build a hall at (x, y), by these pawns
fn place(x: i32, y: i32, pawns: &[u32]) -> Command {
    Command::PlaceBuilding { kind: BuildingKind::MainHall, x, y, pawns: pawns.to_vec() }
}

// a finished hall of owner's, with its id and blocked cells, as world-reset.sh
// puts up the offline rival's: for tests about something other than building
// it (its id is the world's next_id)
fn finished_hall(world: &mut World, owner: usize, pos: Vec2) -> u32 {
    finished(world, owner, BuildingKind::MainHall, pos)
}

// a finished building of owner's, with no yard: its id is the world's next_id
fn finished(world: &mut World, owner: usize, kind: BuildingKind, pos: Vec2) -> u32 {
    let id = world.next_id;
    let mut building = Building { id, owner, kind, pos, hitbox: BUILDING_INFO[kind as usize].hitbox, ..NEW_BUILDING };
    building.built = BUILDING_INFO[kind as usize].build_ticks;
    world.buildings.push(building);
    world.next_id += 1;
    let hitbox = BUILDING_INFO[kind as usize].hitbox;
    let rect = Rect::new(pos.x + hitbox.x, pos.y + hitbox.y, hitbox.w, hitbox.h);
    for cy in (rect.y / CELL).floor() as usize..(rect.bottom() / CELL).ceil() as usize {
        for cx in (rect.x / CELL).floor() as usize..(rect.right() / CELL).ceil() as usize {
            world.grid.blocked[cy * world.grid.w + cx] = true;
        }
    }
    id
}

fn checksum_of(world: &World) -> u32 {
    let mut checksum: u32;
    ` ./world-checksum.sh ${v}sum_ `
    checksum
}

// a short match: each player's pawn builds a hall (a walk, then 200
// turns), the hall trains a pawn (50 turns), and both pawns move out
fn a_match(world: &World) -> BTreeMap<u32, [Vec<Command>; 2]> {
    let p0 = world.units.iter().find(|unit| unit.owner == 0).unwrap().pos;
    let p1 = world.units.iter().find(|unit| unit.owner == 1).unwrap().pos;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(1, [
        vec![place(inward(p0.x, 300.0), p0.y as i32, &[0])],
        vec![place(inward(p1.x, 300.0), p1.y as i32, &[1])],
    ]);
    // ids: 0 and 1 are the starting pawns, 2 and 3 the halls, 4 and 5 the new pawns
    confirmed.insert(240, [vec![Command::TrainPawn { hall: 2 }], vec![Command::TrainPawn { hall: 3 }]]);
    confirmed.insert(300, [
        vec![Command::Move { units: vec![0, 4], x: 1600, y: 1200 }],
        vec![Command::Move { units: vec![1, 5], x: 1700, y: 1250 }],
    ]);
    confirmed
}

#[test]
fn the_same_seed_and_commands_give_the_same_world() {
    let mut a = new_world(42);
    let mut b = new_world(42);
    assert_eq!(checksum_of(&a), checksum_of(&b), "the same seed spawned different worlds");

    let (match_a, match_b) = (a_match(&a), a_match(&b));
    run_turns(&mut a, match_a, 400);
    run_turns(&mut b, match_b, 400);

    assert_eq!(a.buildings.len(), 2, "both halls should be built");
    assert!(a.buildings.iter().all(|building| building.built >= BUILDING_INFO[building.kind as usize].build_ticks), "both halls should be finished");
    assert_eq!(a.units.len(), 4, "both pawns should be trained");
    assert_eq!(a.gold, [START_GOLD - HALL_COST - PAWN_COST; 2]);
    for unit in a.units.iter() {
        assert_eq!(unit.pos, unit.target, "unit {} didn't stop at its target", unit.id);
    }
    assert_eq!(checksum_of(&a), checksum_of(&b), "the same commands gave different worlds");
}

#[test]
fn a_different_seed_spawns_a_different_world() {
    assert_ne!(checksum_of(&new_world(1)), checksum_of(&new_world(2)));
}

#[test]
fn a_player_cant_move_the_other_players_units() {
    let mut world = new_world(7);
    let theirs = world.units.iter().find(|unit| unit.owner == 1).unwrap().pos;
    let mut confirmed = BTreeMap::new();
    // player 0 orders player 1's pawn (id 1)
    confirmed.insert(0, [vec![Command::Move { units: vec![1], x: 100, y: 100 }], vec![]]);
    run_turns(&mut world, confirmed, 10);
    assert_eq!(world.units[1].pos, theirs);
    assert_eq!(world.units[1].target, theirs);
}

#[test]
fn a_player_cant_train_at_the_other_players_hall() {
    let mut world = new_world(7);
    let theirs = finished_hall(&mut world, 1, vec2(1600.0, 1200.0));
    let mut confirmed = BTreeMap::new();
    // player 0 trains at player 1's hall
    confirmed.insert(0, [vec![Command::TrainPawn { hall: theirs }], vec![]]);
    run_turns(&mut world, confirmed, 60);
    assert_eq!(world.units.len(), 2);
    assert_eq!(world.buildings[0].training, 0);
    assert_eq!(world.gold[0], START_GOLD);
}

// a builder lines up on the side of the site it comes from, just outside
// its footprint and within BUILD_REACH of it (so one inside a gate builds a
// tower in it from the inside): below it, above it, left of it or right of
// it (in an open cell: a spot in one the footprint blocks moves out)
#[test]
fn builders_line_up_on_their_side_of_the_site() {
    let site = vec2(1500.0, 1200.0);
    let rect = Rect::new(site.x + HALL_HITBOX.x, site.y + HALL_HITBOX.y, HALL_HITBOX.w, HALL_HITBOX.h);
    let cases: [(&str, Vec2, fn(Rect, Vec2) -> bool); 4] = [
        ("below", vec2(1500.0, 1500.0), |rect, at| at.y > rect.bottom() && at.x > rect.x && at.x < rect.right()),
        ("above", vec2(1500.0, 800.0), |rect, at| at.y < rect.y && at.x > rect.x && at.x < rect.right()),
        ("left", vec2(1000.0, 1150.0), |rect, at| at.x < rect.x && at.y > rect.y && at.y < rect.bottom()),
        ("right", vec2(2000.0, 1150.0), |rect, at| at.x > rect.right() && at.y > rect.y && at.y < rect.bottom()),
    ];
    for (side, from, on_side) in cases {
        let mut world = rival_hall_world(7);
        let pawn = world.units.iter_mut().find(|unit| unit.id == 0).unwrap();
        (pawn.pos, pawn.target) = (from, from);
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [vec![place(site.x as i32, site.y as i32, &[0])], vec![]]);
        run_turns(&mut world, confirmed, 1);
        assert!(world.buildings.iter().any(|building| building.owner == 0 && building.pos == site), "the hall wasn't placed ({side})");
        let target = world.units.iter().find(|unit| unit.id == 0).unwrap().target;
        assert!(on_side(rect, target), "a builder from {side} was sent to {target:?}, not {side} the site {rect:?}");
        let nearest = target.clamp(rect.point(), rect.point() + rect.size());
        assert!(target.distance(nearest) <= BUILD_REACH, "a builder from {side} was sent out of reach, to {target:?}");
    }
}

// a house can go on the plot beside another, and between two others,
// whatever their yards came out as and wherever they stand against the
// grid: a house on a plot has a row yard, clear of its neighbors' props
#[test]
fn a_house_can_go_on_the_plot_beside_another() {
    for seed in 1..16u64 {
        let mut world = new_world(seed);
        finished_hall(&mut world, 0, vec2(600.0, 600.0));
        let first = vec2(1500.0 + seed as f32 * 7.0, 1500.0);
        let pawn = world.units.iter().find(|unit| unit.owner == 0 && unit.kind == UnitKind::Pawn).unwrap().id;
        let house = |at: Vec2| Command::PlaceBuilding { kind: BuildingKind::House, x: at.x as i32, y: at.y as i32, pawns: vec![pawn] };
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [vec![house(first)], vec![]]);
        confirmed.insert(1, [vec![house(first + vec2(NEIGHBOR_GAP, 0.0)), house(first - vec2(NEIGHBOR_GAP, 0.0))], vec![]]);
        run_turns(&mut world, confirmed, 2);
        let houses = world.buildings.iter().filter(|building| building.kind == BuildingKind::House).count();
        assert_eq!(houses, 3, "seed {seed}: a house on a plot beside the one at {first:?} was refused");
        // and between two others: two plots out, then the one between
        let mut confirmed = BTreeMap::new();
        let far = first + vec2(3.0 * NEIGHBOR_GAP, 0.0);
        confirmed.insert(0, [vec![house(far)], vec![]]);
        confirmed.insert(1, [vec![house(first + vec2(2.0 * NEIGHBOR_GAP, 0.0))], vec![]]);
        run_turns(&mut world, confirmed, 2);
        let houses = world.buildings.iter().filter(|building| building.kind == BuildingKind::House).count();
        assert_eq!(houses, 5, "seed {seed}: a house between two others was refused");
    }
}

// a house on a plot has its neighbor's picture and a row yard: its tree,
// gold stone and sheep in a row in front of it; a house on its own keeps
// its yard's side slots
#[test]
fn a_house_on_a_plot_has_a_row_yard() {
    for seed in 1..8u64 {
        let mut world = new_world(seed);
        finished_hall(&mut world, 0, vec2(600.0, 600.0));
        let pawn = world.units.iter().find(|unit| unit.owner == 0 && unit.kind == UnitKind::Pawn).unwrap().id;
        let house = |at: Vec2| Command::PlaceBuilding { kind: BuildingKind::House, x: at.x as i32, y: at.y as i32, pawns: vec![pawn] };
        let first = vec2(1500.0, 1500.0);
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [vec![house(first)], vec![]]);
        confirmed.insert(1, [vec![house(first + vec2(NEIGHBOR_GAP, 0.0))], vec![]]);
        run_turns(&mut world, confirmed, 2);
        let yard = |id: u32, at: Vec2| -> Vec<Vec2> { world.props.iter().filter(|prop| prop.house == id).map(|prop| prop.pos - at).collect() };
        let ids: Vec<u32> = world.buildings.iter().filter(|building| building.kind == BuildingKind::House).map(|building| building.id).collect();
        assert!(yard(ids[0], first).iter().all(|slot| YARD_SLOTS.contains(slot)), "seed {seed}: a lone house's yard isn't in its slots");
        let row = yard(ids[1], first + vec2(NEIGHBOR_GAP, 0.0));
        assert_eq!(row.len(), 3, "seed {seed}: a row house has {} props", row.len());
        assert!(row.iter().all(|slot| ROW_YARD_SLOTS.contains(slot)), "seed {seed}: a row house's yard isn't a row: {row:?}");
        let variants: Vec<u8> = world.buildings.iter().filter(|building| building.kind == BuildingKind::House).map(|building| building.variant).collect();
        assert_eq!(variants[1], variants[0], "seed {seed}: a row house doesn't match its neighbor's picture");
    }
}

// several builders line up along their side, 3 to a row, from its middle:
// along the top for builders mostly above it, by their middle (the first
// of them comes from its left)
#[test]
fn builders_line_up_along_their_side() {
    let site = vec2(1500.0, 1200.0);
    let top = site.y + HALL_HITBOX.y - CELL / 2.0;
    let mut world = rival_hall_world(7);
    let pawn = world.units.iter_mut().find(|unit| unit.id == 0).unwrap();
    let left = vec2(1000.0, 1150.0);
    (pawn.pos, pawn.target) = (left, left);
    let from = vec2(1500.0, 600.0);
    for id in [50, 51] {
        let pos = from + vec2(40.0 * (id - 49) as f32, 0.0);
        world.units.push(Unit { id, owner: 0, pos, target: pos, ..NEW_PAWN });
    }
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(site.x as i32, site.y as i32, &[0, 50, 51])], vec![]]);
    run_turns(&mut world, confirmed, 1);
    let target = |id| world.units.iter().find(|unit| unit.id == id).unwrap().target;
    assert_eq!(
        [target(0), target(50), target(51)],
        [vec2(site.x - MOVE_SPACING, top), vec2(site.x, top), vec2(site.x + MOVE_SPACING, top)],
        "the builders didn't line up along the top"
    );
}

#[test]
fn nothing_is_built_or_trained_without_the_gold() {
    let mut world = rival_hall_world(7);
    let mut confirmed = BTreeMap::new();
    // two halls use 400 of the 500 gold; the third can't be paid for
    confirmed.insert(0, [vec![
        place(800, 800, &[0]),
        place(1400, 800, &[0]),
        place(2000, 800, &[0]),
    ], vec![]]);
    run_turns(&mut world, confirmed, 1);
    assert_eq!(world.buildings.iter().filter(|building| building.owner == 0).count(), 2);
    assert_eq!(world.gold[0], START_GOLD - 2 * HALL_COST);

    // 60 gold and two finished halls: one pawn, not two
    let mut world = rival_hall_world(7);
    world.gold[0] = PAWN_COST + 10;
    let first = finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    let second = finished_hall(&mut world, 0, vec2(2000.0, 1200.0));
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::TrainPawn { hall: first }, Command::TrainPawn { hall: second }], vec![]]);
    run_turns(&mut world, confirmed, 60);
    assert_eq!(world.units.len(), 2, "one pawn should be trained");
    assert_eq!(world.gold[0], 10);
}

#[test]
fn halls_cant_overlap() {
    let mut world = rival_hall_world(7);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![
        place(800, 800, &[0]),
        place(850, 820, &[0]),
    ], vec![]]);
    run_turns(&mut world, confirmed, 1);
    assert_eq!(world.buildings.iter().filter(|building| building.owner == 0).count(), 1);
    assert_eq!(world.gold[0], START_GOLD - HALL_COST);
}

#[test]
fn extreme_values_are_clamped_to_the_world() {
    let mut world = rival_hall_world(7);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![
        Command::Move { units: vec![0; 100_000], x: i32::MAX, y: i32::MIN },
        place(i32::MIN, i32::MAX, &[0]),
    ], vec![]]);
    run_turns(&mut world, confirmed, 1);
    let unit = &world.units[0];
    assert!((0.0..=WORLD_W).contains(&unit.target.x) && (0.0..=WORLD_H).contains(&unit.target.y));
    // the corner it's clamped to is off the world's edge (and in the trees)
    assert!(world.buildings.iter().all(|building| building.owner != 0), "a hall was built off the world's edge");
    assert_eq!(world.gold[0], START_GOLD);
}

// the world position of a building's hitbox
fn footprint(building: &Building) -> Rect {
    Rect::new(
        building.pos.x + building.hitbox.x,
        building.pos.y + building.hitbox.y,
        building.hitbox.w,
        building.hitbox.h,
    )
}

// the spawn spot a position was spread from (up to 100 px each way)
fn spot_of(pos: Vec2) -> usize {
    DEFAULT_MAP
        .spawns
        .iter()
        .position(|spot| (pos.x - spot.x).abs() <= 100.0 && (pos.y - spot.y).abs() <= 100.0)
        .unwrap_or_else(|| panic!("{pos:?} isn't near any spawn spot"))
}

#[test]
fn both_players_start_with_a_pawn_where_they_start() {
    for seed in 0..16 {
        let world = new_world(seed);
        assert!(world.buildings.is_empty(), "a game should start with no buildings");
        for owner in 0..2 {
            let pawns: Vec<&Unit> = world.units.iter().filter(|unit| unit.owner == owner).collect();
            assert_eq!(pawns.len(), 1, "seed {seed}: player {owner} should start with one pawn");
            assert_eq!(pawns[0].pos, world.start[owner], "seed {seed}: World::start isn't where player {owner}'s pawn started");
            assert_eq!(pawns[0].pos, pawns[0].pos.round(), "a pawn should start on whole pixels");
        }
        assert_eq!(world.objectives, [0, 0]);
    }
}

#[test]
fn players_start_at_different_spawn_spots() {
    for seed in 0..32 {
        let world = new_world(seed);
        let spots: Vec<usize> = world.units.iter().map(|unit| spot_of(unit.pos)).collect();
        assert_eq!(spots.len(), 2);
        assert_ne!(spots[0], spots[1], "seed {seed}: both players start at the same spot");
    }
}

#[test]
fn every_spawn_spot_gets_used() {
    let mut used = [[false; 4]; 2];
    for seed in 0..64 {
        let world = new_world(seed);
        for unit in world.units.iter() {
            used[unit.owner][spot_of(unit.pos)] = true;
        }
    }
    assert_eq!(used, [[true; 4]; 2], "some player never starts at some spot");
}

#[test]
fn the_same_seed_picks_the_same_spots() {
    for seed in [3, 9, 27] {
        let a = new_world(seed);
        let b = new_world(seed);
        let spots = |world: &World| world.units.iter().map(|unit| unit.pos).collect::<Vec<Vec2>>();
        assert_eq!(spots(&a), spots(&b));
    }
}

#[test]
fn walking_to_the_rival_hall_completes_the_objective() {
    let mut world = rival_hall_world(7);
    let hall = world.buildings[0].pos;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::Move { units: vec![0], x: hall.x as i32, y: hall.y as i32 + 100 }], vec![]]);
    // a few turns in, the pawn is still on its way
    run_turns(&mut world, confirmed, 5);
    assert_eq!(world.objectives[0] & OBJ_FIND_RIVAL_HALL, 0, "found the hall before getting near it");
    run_turns(&mut world, BTreeMap::new(), 250);
    assert_eq!(world.units[0].pos, world.units[0].target, "the pawn didn't arrive");
    assert_ne!(world.objectives[0] & OBJ_FIND_RIVAL_HALL, 0, "walking to the rival hall didn't find it");
    assert_eq!(world.objectives[1] & OBJ_FIND_RIVAL_HALL, 0, "the rival found its own hall");
}

#[test]
fn far_away_doesnt_complete() {
    let mut world = rival_hall_world(7);
    run_turns(&mut world, BTreeMap::new(), 20);
    assert_eq!(world.objectives, [0, OBJ_BUILD_HALL]);
}

// a Move that puts a lone unit at x (its group grid puts the first unit
// MOVE_SPACING left of the point)
fn move_to(x: f32, y: f32) -> BTreeMap<u32, [Vec<Command>; 2]> {
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::Move { units: vec![0], x: (x + MOVE_SPACING).round() as i32, y: y.round() as i32 }], vec![]]);
    confirmed
}

#[test]
fn the_objective_needs_a_unit_within_sight_range() {
    // every seed's rival corner: walk out level with the hall, on the side
    // facing the middle of the world, then sideways toward it
    for seed in 0..16 {
        let mut world = rival_hall_world(seed);
        let rect = footprint(&world.buildings[0]);
        let side = if rect.center().x < WORLD_W / 2.0 { 1.0 } else { -1.0 };
        let edge = if side > 0.0 { rect.right() } else { rect.x };
        let y = rect.bottom();
        run_turns(&mut world, move_to(edge + side * 900.0, y), 200);
        assert_eq!(world.units[0].pos, world.units[0].target, "seed {seed}: the pawn didn't arrive");
        run_turns(&mut world, move_to(edge + side * (SIGHT_RANGE + 20.0), y), 60);
        assert_eq!(world.units[0].pos, world.units[0].target, "seed {seed}: the pawn didn't arrive");
        assert_eq!(world.objectives[0] & OBJ_FIND_RIVAL_HALL, 0, "seed {seed}: found the hall from outside sight range");
        // then step inside it
        run_turns(&mut world, move_to(edge + side * (SIGHT_RANGE - 20.0), y), 20);
        assert_ne!(
            world.objectives[0] & OBJ_FIND_RIVAL_HALL,
            0,
            "seed {seed}: didn't find the hall from inside sight range"
        );
    }
}

#[test]
fn own_hall_doesnt_count() {
    let mut world = new_world(7);
    let p0 = world.units.iter().find(|unit| unit.owner == 0).unwrap().pos;
    let mut confirmed = BTreeMap::new();
    // player 0 builds right next to their own pawn
    confirmed.insert(0, [vec![place(inward(p0.x, 200.0), p0.y as i32, &[0])], vec![]]);
    run_turns(&mut world, confirmed, 10);
    assert_eq!(world.buildings.len(), 1);
    assert_eq!(world.objectives, [0, 0], "a player found their own hall");
}

#[test]
fn the_objective_is_lockstep() {
    let mut a = new_world(42);
    let mut b = new_world(42);
    let p0 = a.units.iter().find(|unit| unit.owner == 0).unwrap().pos;
    let hall = (inward(p0.x, 300.0), p0.y as i32);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(hall.0, hall.1, &[0])], vec![]]);
    // player 1's pawn (id 1) walks over to player 0's hall
    confirmed.insert(1, [vec![], vec![Command::Move { units: vec![1], x: hall.0, y: hall.1 + 100 }]]);
    let checksum_before = checksum_of(&a);
    run_turns(&mut a, confirmed.clone(), 200);
    run_turns(&mut b, confirmed, 200);
    assert_eq!(a.objectives[0] & OBJ_FIND_RIVAL_HALL, 0, "player 0 found a hall");
    assert_ne!(a.objectives[1] & OBJ_FIND_RIVAL_HALL, 0, "player 1 didn't find player 0's hall");
    assert_eq!(a.objectives, b.objectives);
    assert_eq!(checksum_of(&a), checksum_of(&b));
    assert_ne!(checksum_of(&a), checksum_before);
}

// a hall sees too: two halls built within sight of each other find each
// other, with every unit far away
#[test]
fn a_hall_finds_the_rival_hall_in_its_sight() {
    let mut a = new_world(42);
    let mut b = new_world(42);
    // footprints 1472..1728 and 1928..2184: a 200 px gap
    for world in [&mut a, &mut b] {
        finished_hall(world, 0, vec2(1600.0, 1200.0));
        finished_hall(world, 1, vec2(2056.0, 1200.0));
    }
    run_turns(&mut a, BTreeMap::new(), 2);
    run_turns(&mut b, BTreeMap::new(), 2);
    assert_eq!(a.buildings.len(), 2, "both halls should be built");
    for unit in a.units.iter() {
        assert!(unit.pos.distance(vec2(1800.0, 1150.0)) > 600.0, "a pawn is near the halls");
    }
    assert_eq!(a.objectives, [OBJ_FIND_RIVAL_HALL | OBJ_BUILD_HALL; 2], "the halls didn't find each other");
    assert_eq!(checksum_of(&a), checksum_of(&b));
}

#[test]
fn building_a_hall_completes_the_objective_for_its_owner_only() {
    let mut a = new_world(42);
    let mut b = new_world(42);
    run_turns(&mut a, BTreeMap::new(), 5);
    assert_eq!(a.objectives, [0, 0], "built a hall without building one");
    let p1 = a.units.iter().find(|unit| unit.owner == 1).unwrap().pos;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![], vec![place(inward(p1.x, 200.0), p1.y as i32, &[1])]]);
    run_turns(&mut a, confirmed.clone(), 250);
    run_turns(&mut b, BTreeMap::new(), 5);
    run_turns(&mut b, confirmed, 250);
    assert_eq!(a.buildings.len(), 1, "the hall wasn't built");
    assert_eq!(a.objectives[1] & OBJ_BUILD_HALL, OBJ_BUILD_HALL, "building a hall didn't complete the objective");
    assert_eq!(a.objectives[0] & OBJ_BUILD_HALL, 0, "the rival's hall counts as this player's");
    assert_eq!(checksum_of(&a), checksum_of(&b));
}

#[test]
fn the_checksum_covers_objectives() {
    let world = new_world(42);
    let before = checksum_of(&world);
    let mut found = new_world(42);
    found.objectives[1] = OBJ_FIND_RIVAL_HALL;
    assert_ne!(checksum_of(&found), before, "objectives aren't in the checksum");
}

#[test]
fn the_checksum_covers_the_raids() {
    let before = checksum_of(&new_world(42));
    let mut later = new_world(42);
    later.ticks += 1;
    assert_ne!(checksum_of(&later), before, "the sim's age isn't in the checksum");
    let mut greedy = new_world(42);
    greedy.greed[1] = 9;
    assert_ne!(checksum_of(&greedy), before, "greed isn't in the checksum");
    let mut raided = new_world(42);
    let sent = RaidSent { night: 0, row: 1, tick: 5, target: 1 };
    raided.raided = vec![sent];
    assert_ne!(checksum_of(&raided), before, "a raid that came isn't in the checksum");
    for (what, changed) in [
        ("target", RaidSent { target: 0, ..sent }),
        ("tick", RaidSent { tick: 6, ..sent }),
        ("row", RaidSent { row: 0, ..sent }),
        ("night", RaidSent { night: 3, ..sent }),
    ] {
        let mut other = new_world(42);
        other.raided = vec![changed];
        assert_ne!(checksum_of(&raided), checksum_of(&other), "a raid's {what} isn't in the checksum");
    }
    let mut raider = new_world(42);
    raider.units[0].raiding = Some(1);
    assert_ne!(checksum_of(&raider), before, "a raider isn't in the checksum");
}

// who's out, and who's had a hall, are sim state
#[test]
fn the_checksum_covers_defeat() {
    let before = checksum_of(&new_world(42));
    for player in 0..2usize {
        let mut out = new_world(42);
        out.out[player] = Some(7);
        assert_ne!(checksum_of(&out), before, "player {player} out isn't in the checksum");
        let mut later = new_world(42);
        later.out[player] = Some(8);
        assert_ne!(checksum_of(&later), checksum_of(&out), "when player {player} went out isn't in the checksum");
        let mut had = new_world(42);
        had.had_hall[player] = true;
        assert_ne!(checksum_of(&had), before, "player {player}'s had hall isn't in the checksum");
    }
}

// a player's hall burning down puts them out and their village falls, the
// same on two sims, while the rival plays on
#[test]
fn a_fall_is_the_same_on_every_machine() {
    let play = || {
        let mut world = new_world_on(&DEFAULT_MAP, 9);
        let start = world.start[0];
        let hall = finished_hall(&mut world, 0, start + vec2(0.0, -200.0));
        run_rival(&mut world, &DEFAULT_MAP.rival_script, 0, 5);
        assert_eq!(world.had_hall, [true, false]);
        assert_eq!(world.out, [None, None]);
        let burning = world.buildings.iter_mut().find(|building| building.id == hall).unwrap();
        burning.wounds = BUILDING_INFO[burning.kind as usize].max_hp;
        run_rival(&mut world, &DEFAULT_MAP.rival_script, 5, 5);
        assert!(world.out[0].is_some(), "player 0 isn't out with their only hall burned down");
        assert_eq!(world.out[1], None, "the rival went out");
        assert!(!world.units.iter().any(|unit| unit.owner == 0), "player 0's units outlived their village");
        assert!(!world.buildings.iter().any(|building| building.owner == 0), "player 0's buildings outlived their village");
        assert!(world.buildings.iter().any(|building| building.owner == 1), "the rival stopped building");
        checksum_of(&world)
    };
    assert_eq!(play(), play(), "a fall isn't deterministic");
}

// warriors sent at the Troll in the heart, with its big hits wound up,
// landing and splashing: the same on two sims
#[test]
fn a_fight_with_the_troll_is_the_same_on_every_machine() {
    let play = || {
        let mut world = new_world_on(&DEFAULT_MAP, 9);
        let troll = world.units.iter().find(|unit| unit.boss).map(|unit| (unit.id, unit.pos)).unwrap();
        // the heart's other monsters gone, and four warriors beside the Troll
        world.units.retain(|unit| unit.owner != MONSTERS || unit.boss);
        let mut warriors = vec![];
        for i in 0..4 {
            let id = world.next_id;
            let pos = troll.1 + vec2(-120.0, -45.0 + 30.0 * i as f32);
            world.units.push(Unit { id, owner: 0, kind: UnitKind::Warrior, pos, target: pos, ..NEW_PAWN });
            world.next_id += 1;
            warriors.push(id);
        }
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [vec![Command::Attack { units: warriors.clone(), target: troll.0 }], vec![]]);
        run_turns(&mut world, confirmed, 60);
        let the_troll = world.units.iter().find(|unit| unit.boss);
        let hurt = world.units.iter().filter(|unit| warriors.contains(&unit.id) && unit.wounds > 0).count();
        let alive = world.units.iter().filter(|unit| warriors.contains(&unit.id)).count();
        assert!(the_troll.is_none_or(|unit| unit.wounds > 0), "the warriors never hurt the Troll");
        assert!(hurt + (4 - alive) >= 2, "the Troll's splash didn't catch two warriors");
        checksum_of(&world)
    };
    assert_eq!(play(), play(), "a fight with the Troll isn't deterministic");
}

// a Hex Shaman and a Slingshot Gnome throwing at bunched-up warriors, the
// hexes exploding among them: the same on two sims
#[test]
fn a_fight_with_a_shaman_is_the_same_on_every_machine() {
    let play = || {
        let mut world = world_with(&OPEN_GROUND, &[
            (MONSTERS, UnitKind::HexShaman, vec2(1700.0, 1200.0)),
            (MONSTERS, UnitKind::SlingshotGnome, vec2(1700.0, 1260.0)),
            (0, UnitKind::Warrior, vec2(1400.0, 1200.0)),
            (0, UnitKind::Warrior, vec2(1400.0, 1230.0)),
            (0, UnitKind::Warrior, vec2(1400.0, 1170.0)),
        ]);
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [vec![Command::Attack { units: vec![2, 3, 4], target: 0 }], vec![]]);
        let mut blasts = 0;
        run_turns_watching(&mut world, confirmed, 40, |world| blasts = blasts.max(world.blasts.len()));
        assert!(blasts > 0, "no hex exploded");
        let hurt = world.units.iter().filter(|unit| unit.owner == 0 && unit.wounds > 0).count();
        let dead = 3 - world.units.iter().filter(|unit| unit.owner == 0).count();
        assert!(hurt + dead >= 2, "the hexes hurt only one warrior");
        checksum_of(&world)
    };
    assert_eq!(play(), play(), "a fight with a Shaman isn't deterministic");
}

// a raid on the map, its raiders marching out of the forest: the same on
// two sims
#[test]
fn raids_are_the_same_on_every_machine() {
    let play = || {
        let mut world = new_world_on(&DEFAULT_MAP, 9);
        // well into the first night, with player 0 greedy since dusk
        world.ticks = NIGHTS[0].from + 10;
        world.greed[0] = NIGHTS[0].lure + 2 * RAID_GREED;
        let start = world.start[0];
        finished_hall(&mut world, 0, start + vec2(0.0, -200.0));
        let next_id = world.next_id;
        // 10 s: out on the march (in 30, they'd have brought the hall down
        // and gone home)
        run_turns(&mut world, BTreeMap::new(), 100);
        assert!(world.raided.iter().any(|sent| sent.row == 0), "the first night's raid didn't come");
        let raiders: Vec<&Unit> = world.units.iter().filter(|unit| unit.raiding.is_some()).collect();
        assert_eq!(raiders.len() as u32, DEFAULT_MAP.raids[0].count + 2);
        // the raid's monsters are all it added
        assert_eq!((world.next_id - next_id) as usize, raiders.len());
        assert!(raiders.iter().any(|unit| (unit.pos - unit.post).length() > 200.0), "the raiders didn't set out");
        checksum_of(&world)
    };
    assert_eq!(play(), play(), "raids aren't deterministic");
}

// two sims through the fourth night (past the script) on The Outer Gates
// agree, and its raids came: the last night's, each one bigger
#[test]
fn the_nights_past_the_script_stay_in_lockstep() {
    let fourth = NIGHTS.last().unwrap().from + NIGHT_EVERY;
    let play = || {
        let mut world = new_game_on(&OUTER_GATES, 9);
        world.ticks = fourth - 10;
        run_turns(&mut world, BTreeMap::new(), 30);
        world
    };
    let (a, b) = (play(), play());
    assert_eq!(checksum_of(&a), checksum_of(&b), "two sims split in the fourth night");
    let tonight: Vec<&RaidSent> = a.raided.iter().filter(|sent| sent.night == NIGHTS.len()).collect();
    let repeated = OUTER_GATES.raids.iter().filter(|raid| raid.night == NIGHTS.len() - 1 && raid.always).count();
    assert_eq!(tonight.len(), repeated, "the last night's raids didn't all come again: {tonight:?}");
    assert!(tonight.iter().all(|sent| sent.tick == fourth));
}

// a new game starts the clock and the raids over
#[test]
fn a_new_game_starts_the_raids_over() {
    let mut world = new_world_on(&DEFAULT_MAP, 3);
    world.ticks = NIGHTS[1].from;
    world.greed = [9, 4];
    world.raided = vec![RaidSent { night: 0, row: 0, tick: 5, target: 0 }];
    world.out = [Some(4), None];
    world.had_hall = [true, true];
    let map = &DEFAULT_MAP;
    let seed = 3u64;
    ` ./world-reset.sh ${v}reset_ `
    assert_eq!((world.ticks, world.greed), (0, [0; 2]), "a new game kept the last one's clock or greed");
    assert!(world.raided.is_empty(), "a new game kept the last one's raids");
    assert_eq!((world.out, world.had_hall), ([None; 2], [false; 2]), "a new game kept the last one's defeat");
}

// the offline rival's script never draws a raid by itself: its houses
// can't hold more villagers than the first night's lure
#[test]
fn the_rival_stays_lean() {
    let houses = DEFAULT_MAP.rival_script.iter().filter(|step| matches!(step.order, RivalOrder::Build(BuildingKind::House, _))).count();
    assert!(houses * HOUSE_VILLAGERS <= NIGHTS[0].lure as usize, "the rival's {houses} houses can hold more than the lure");
}

// ---- building and training ----

// the pawn walks over and builds the hall: a tick at a time once it stands
// still in reach, for HALL_BUILD_TICKS ticks; then it's finished, the pawn
// is free, and the objective is done. It can't train until it's finished.
#[test]
fn a_pawn_walks_over_and_builds_the_hall() {
    let mut world = rival_hall_world(7);
    let p0 = world.units[0].pos;
    let at = (inward(p0.x, 400.0), p0.y as i32);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(at.0, at.1, &[0])], vec![]]);
    // training at the hall before it's finished does nothing
    confirmed.insert(1, [vec![Command::TrainPawn { hall: 2 }], vec![]]);
    let mut first: Option<u32> = None;
    let mut last = 0;
    let mut tick = 0;
    run_turns_watching(&mut world, confirmed, 260, |world| {
        let hall = world.buildings.iter().find(|building| building.owner == 0).unwrap();
        let pawn = &world.units[0];
        if hall.built > last {
            assert_eq!(pawn.pos, pawn.target, "built on tick {tick} while the pawn was walking");
            assert!(pawn.working, "built on tick {tick} without the pawn working");
            first.get_or_insert(tick);
            last = hall.built;
        }
        if hall.built < BUILDING_INFO[hall.kind as usize].build_ticks {
            assert_eq!(world.objectives[0] & OBJ_BUILD_HALL, 0, "the hall counted as built on tick {tick}, before it was");
        }
        tick += 1;
    });
    let hall = world.buildings.iter().find(|building| building.owner == 0).unwrap();
    assert_eq!(hall.pos, vec2(at.0 as f32, at.1 as f32));
    assert!(hall.built >= BUILDING_INFO[hall.kind as usize].build_ticks, "the hall wasn't finished");
    let first = first.expect("the hall was never worked on");
    assert!(first > 10, "the hall went up before the pawn walked over (tick {first})");
    assert_eq!(world.gold[0], START_GOLD - HALL_COST, "training at the unfinished hall cost gold");
    assert_eq!(hall.training, 0, "the unfinished hall started training");
    assert_eq!(world.units.len(), 1);
    let pawn = &world.units[0];
    assert_eq!(pawn.builds, None, "the pawn is still a builder once the hall is finished");
    assert!(!pawn.working);
    assert_ne!(world.objectives[0] & OBJ_BUILD_HALL, 0, "the finished hall didn't complete the objective");
}

// the building takes exactly HALL_BUILD_TICKS ticks of work
#[test]
fn building_takes_the_halls_build_time() {
    let mut world = rival_hall_world(7);
    let p0 = world.units[0].pos;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(inward(p0.x, 300.0), p0.y as i32, &[0])], vec![]]);
    let mut worked = 0;
    let mut finished_after: Option<u32> = None;
    run_turns_watching(&mut world, confirmed, 260, |world| {
        worked += world.units[0].working as u32;
        if finished_after.is_none() && world.buildings.iter().any(|building| building.owner == 0 && building.built >= BUILDING_INFO[building.kind as usize].build_ticks) {
            finished_after = Some(worked);
        }
    });
    assert_eq!(finished_after, Some(HALL_BUILD_TICKS), "the hall should take HALL_BUILD_TICKS ticks of work");
}

// a builder that's sent away stops building, and isn't a builder any more;
// one standing out of reach doesn't build; sent back onto the site, it
// finishes the job
#[test]
fn building_stops_when_the_pawn_leaves_and_resumes_when_sent_back() {
    let mut world = rival_hall_world(7);
    let p0 = world.units[0].pos;
    let at = vec2(inward(p0.x, 300.0) as f32, p0.y);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(at.x as i32, at.y as i32, &[0])], vec![]]);
    run_turns(&mut world, confirmed, 40);
    let built = world.buildings.iter().find(|building| building.owner == 0).unwrap().built;
    assert!(built > 0, "the pawn didn't start building");

    // sent 500 px away, it's no longer a builder, and the hall waits
    let away = vec2(at.x, at.y + 500.0);
    run_turns(&mut world, move_unit(0, away), 60);
    assert_eq!(world.units[0].builds, None, "a pawn sent elsewhere still builds");
    let hall = world.buildings.iter().find(|building| building.owner == 0).unwrap();
    assert!(hall.built < built + 30, "the hall kept going up with its pawn away ({} from {built})", hall.built);
    let paused = hall.built;

    // a builder standing out of reach doesn't build
    let id = hall.id;
    world.units[0].builds = Some(id);
    run_turns(&mut world, BTreeMap::new(), 20);
    assert_eq!(world.buildings.iter().find(|building| building.id == id).unwrap().built, paused, "built from out of reach");

    // a Move onto the site sends it back to work
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::Move { units: vec![0], x: at.x as i32, y: at.y as i32 - 50 }], vec![]]);
    run_turns(&mut world, confirmed, 260);
    assert!(world.buildings.iter().find(|building| building.id == id).is_some_and(|building| building.built >= BUILDING_INFO[building.kind as usize].build_ticks), "sent back, the pawn didn't finish the hall");
}

// a building needs one of the player's own pawns to build it: none, or only
// the rival's, and nothing is placed or paid for
#[test]
fn a_building_needs_a_pawn_of_its_own() {
    let mut world = new_world(7);
    let theirs = world.units[1].target;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(1600, 1200, &[]), place(1600, 1200, &[1]), place(1600, 1200, &[99])], vec![]]);
    run_turns(&mut world, confirmed, 2);
    assert!(world.buildings.is_empty(), "a building was placed without a pawn of its own");
    assert_eq!(world.gold, [START_GOLD; 2]);
    assert_eq!(world.units[1].target, theirs, "player 0 sent player 1's pawn to build");
    assert_eq!(world.units[1].builds, None);
}

// training takes PAWN_TRAIN_TICKS, one pawn at a time: a second order while
// it's training does nothing, and the hall can train again after
#[test]
fn training_takes_time_one_pawn_at_a_time() {
    let mut world = rival_hall_world(7);
    let hall = finished_hall(&mut world, 0, vec2(1600.0, 1200.0));
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::TrainPawn { hall }, Command::TrainPawn { hall }], vec![]]);
    let mut out_at: Option<u32> = None;
    let mut tick = 0;
    run_turns_watching(&mut world, confirmed, 60, |world| {
        if out_at.is_none() && world.units.len() > 1 {
            out_at = Some(tick);
        }
        tick += 1;
    });
    // ordered on tick 0, counted down from that tick on
    assert_eq!(out_at, Some(PAWN_TRAIN_TICKS - 1), "the pawn should take PAWN_TRAIN_TICKS");
    let distance = world.units[1].pos.distance(vec2(1600.0, 1200.0));
    assert!(distance < 200.0, "the new pawn is {distance} px from the hall, not alongside it");
    assert_eq!(world.units.len(), 2, "the busy hall trained a second pawn");
    assert_eq!(world.gold[0], START_GOLD - PAWN_COST, "the busy hall took gold for a second pawn");

    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::TrainPawn { hall }], vec![]]);
    run_turns(&mut world, confirmed, 60);
    assert_eq!(world.units.len(), 3, "the hall didn't train again");
}

#[test]
fn the_checksum_covers_building_and_training() {
    let world = rival_hall_world(7);
    let before = checksum_of(&world);
    let mut changed = rival_hall_world(7);
    changed.buildings[0].built -= 1;
    assert_ne!(checksum_of(&changed), before, "a building's progress isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.buildings[0].training = 3;
    assert_ne!(checksum_of(&changed), before, "a building's training isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.buildings[0].level = 1;
    assert_ne!(checksum_of(&changed), before, "a building's level isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.buildings[0].upgrading = 3;
    assert_ne!(checksum_of(&changed), before, "a building's upgrade isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.units[0].builds = Some(1);
    assert_ne!(checksum_of(&changed), before, "a unit's building isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.buildings[0].selling = 3;
    assert_ne!(checksum_of(&changed), before, "a building coming down isn't in the checksum");
    let mut changed = rival_hall_world(7);
    changed.buildings[0].sell_total = 3;
    assert_ne!(checksum_of(&changed), before, "a building's take-down time isn't in the checksum");
}

// the sim's other per-player state: where each started (the rival builds
// around it) and the monsters each has killed
#[test]
fn the_checksum_covers_starts_and_monsters_killed() {
    let before = checksum_of(&new_world(7));
    let mut changed = new_world(7);
    changed.start[1].x += 1.0;
    assert_ne!(checksum_of(&changed), before, "where a player started isn't in the checksum");
    let mut changed = new_world(7);
    changed.monsters_killed[0] = 1;
    assert_ne!(checksum_of(&changed), before, "monsters killed aren't in the checksum");
}

// ---- the village ----

// an order to build a village house at (x, y), by these pawns
fn place_house(x: i32, y: i32, pawns: &[u32]) -> Command {
    Command::PlaceBuilding { kind: BuildingKind::House, x, y, pawns: pawns.to_vec() }
}

// player 0's orders on turn 0
fn orders(commands: Vec<Command>) -> BTreeMap<u32, [Vec<Command>; 2]> {
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [commands, vec![]]);
    confirmed
}

const HOUSE_AT: Vec2 = Vec2::new(1600.0, 1200.0);

// offline, with player 0's finished hall at (1000, 1200) and a house (with
// its yard) placed at HOUSE_AT by pawn 0, then finished by it (the pawn put
// at its spot for the last tick), so it has its free villager; the house's id
fn village(seed: u64) -> (World, u32) {
    let mut world = rival_hall_world(seed);
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    run_turns(&mut world, orders(vec![place_house(HOUSE_AT.x as i32, HOUSE_AT.y as i32, &[0])]), 1);
    let house = world.buildings.iter_mut().find(|building| building.kind == BuildingKind::House).expect("the house wasn't placed");
    house.built = HOUSE_BUILD_TICKS - 1;
    let id = house.id;
    let pawn = world.units.iter_mut().find(|unit| unit.id == 0).unwrap();
    pawn.pos = pawn.target;
    pawn.path.clear();
    run_turns(&mut world, BTreeMap::new(), 1);
    assert_eq!(world.units.iter().filter(|unit| unit.home == Some(id)).count(), 1, "the house didn't bring its free villager");
    (world, id)
}

// runs turns until house has a new villager (buying one first), and returns it
fn buy_villager(world: &mut World, house: u32) -> usize {
    let before = world.units.len();
    run_turns(world, orders(vec![Command::BuyVillager { house }]), VILLAGER_TRAIN_TICKS / TICKS_PER_TURN + 1);
    assert_eq!(world.units.len(), before + 1, "no villager came out of the house");
    world.units.len() - 1
}

// no tribute from here on: every villager rests at home for ever
fn no_tribute(world: &mut World) {
    for unit in world.units.iter_mut().filter(|unit| unit.kind == UnitKind::Villager) {
        unit.chore = Chore::Resting;
        unit.timer = 1_000_000;
        unit.carrying = false;
        unit.target = unit.pos;
        unit.path.clear();
    }
}

// a village house needs a finished main hall of the player's own
#[test]
fn a_house_needs_a_finished_main_hall() {
    let mut world = new_world(7);
    let at = (1600, 1200);
    run_turns(&mut world, orders(vec![place_house(at.0, at.1, &[0])]), 1);
    assert!(world.buildings.is_empty(), "a house went up without a hall");
    // the rival's finished hall doesn't count, nor an unfinished one
    finished_hall(&mut world, 1, vec2(2400.0, 1800.0));
    let mine = finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    let hall = world.buildings.iter_mut().find(|building| building.id == mine).unwrap();
    hall.built = 0;
    run_turns(&mut world, orders(vec![place_house(at.0, at.1, &[0])]), 1);
    assert_eq!(world.buildings.len(), 2, "a house went up without a finished hall of the player's");
    assert_eq!(world.gold[0], START_GOLD);
    world.buildings.iter_mut().find(|building| building.id == mine).unwrap().built = HALL_BUILD_TICKS;
    run_turns(&mut world, orders(vec![place_house(at.0, at.1, &[0])]), 1);
    assert_eq!(world.buildings.len(), 3, "the house didn't go up with a finished hall");
    assert_eq!(world.gold[0], START_GOLD - HOUSE_COST);
}

// a house comes with a yard: a tree, a gold stone and a sheep in three of
// its slots; the tree and the stone block the ground, the sheep doesn't
#[test]
fn a_house_gets_a_yard_with_a_tree_gold_and_a_sheep() {
    let (world, house) = village(7);
    let building = world.buildings.iter().find(|building| building.id == house).unwrap();
    assert!(building.variant < 3, "house picture {} isn't House1-3", building.variant);
    assert_eq!(world.props.len(), 3);
    let kinds: Vec<PropKind> = world.props.iter().map(|prop| prop.kind).collect();
    assert_eq!(kinds, [PropKind::Tree, PropKind::Gold, PropKind::Sheep]);
    let mut slots = vec![];
    for prop in world.props.iter() {
        assert_eq!(prop.house, house);
        let slot = YARD_SLOTS.iter().position(|slot| HOUSE_AT + *slot == prop.pos);
        assert!(slot.is_some(), "{:?} at {:?} isn't in a yard slot", prop.kind, prop.pos);
        slots.push(slot);
        let base = prop.pos - vec2(0.0, 8.0);
        assert_eq!(blocked_at(&world, base), prop.kind != PropKind::Sheep, "{:?}'s ground blocked: {}", prop.kind, blocked_at(&world, base));
    }
    slots.sort();
    slots.dedup();
    assert_eq!(slots.len(), 3, "two props share a slot");
    assert!(matches!(world.props[0].variant, 2 | 3), "the tree isn't Tree3 or Tree4");
    assert!(world.props[1].variant < 6, "the gold stone isn't one of six");
}

// a house needs its whole yard clear: next to the trees along the map's
// edge, where a hall would fit, it doesn't go up
#[test]
fn a_house_needs_a_clear_yard() {
    let mut world = rival_hall_world(7);
    finished_hall(&mut world, 0, vec2(2000.0, 1200.0));
    // there the edge's trees reach x = 128; the house's footprint starts at
    // 236, but its yard at 108
    run_turns(&mut world, orders(vec![place_house(300, 1200, &[0])]), 1);
    assert!(world.buildings.iter().all(|building| building.kind != BuildingKind::House), "a house went up with trees in its yard");
    assert!(world.props.is_empty());
    assert_eq!(world.gold[0], START_GOLD);
    run_turns(&mut world, orders(vec![place(300, 1200, &[0])]), 1);
    assert_eq!(world.buildings.len(), 3, "a hall should fit there");
}

// a house's picture and yard come from the seed: the same on every machine
// with the same seed, and not the same for every seed
#[test]
fn a_houses_picture_and_yard_follow_the_seed() {
    let layout = |world: &World| {
        let house = world.buildings.iter().find(|building| building.kind == BuildingKind::House).unwrap();
        (house.variant, world.props.iter().map(|prop| (prop.pos, prop.variant)).collect::<Vec<_>>())
    };
    let (a, _) = village(3);
    let (b, _) = village(3);
    assert_eq!(layout(&a), layout(&b), "the same seed gave different houses");
    assert_eq!(checksum_of(&a), checksum_of(&b));
    // each pick varies on its own: the picture, which slots the props take,
    // and a new villager's tool
    let mut pictures = vec![];
    let mut slots = vec![];
    let mut tools = vec![];
    for seed in 0..12 {
        let (mut world, house) = village(seed);
        pictures.push(world.buildings.iter().find(|building| building.id == house).unwrap().variant);
        slots.push(world.props.iter().map(|prop| prop.pos - HOUSE_AT).collect::<Vec<_>>());
        let i = buy_villager(&mut world, house);
        tools.push(world.units[i].tool);
    }
    pictures.dedup();
    assert!(pictures.len() > 1, "every seed gave the same house picture");
    assert!(slots.iter().any(|layout| *layout != slots[0]), "every seed laid the yard out the same");
    assert!(tools.iter().any(|tool| *tool != tools[0]), "every villager got the same tool");
}

// a finished house sells villagers, one at a time, up to HOUSE_VILLAGERS
// (its free one too); each lives there, and each has a different tool
#[test]
fn a_house_sells_up_to_four_villagers_one_with_each_tool() {
    let (mut world, house) = village(7);
    world.gold[0] = 1000;
    for n in 1..HOUSE_VILLAGERS {
        let i = buy_villager(&mut world, house);
        // no tribute in this test: only what villagers cost
        no_tribute(&mut world);
        let villager = &world.units[i];
        assert_eq!(villager.kind, UnitKind::Villager);
        assert_eq!(villager.owner, 0);
        assert_eq!(villager.home, Some(house));
        assert_ne!(villager.tool, Tool::None, "the villager has no tool");
        assert_eq!(world.gold[0], 1000 - n as u32 * VILLAGER_COST);
    }
    let mut tools: Vec<String> = world.units.iter().filter(|unit| unit.home == Some(house)).map(|unit| format!("{:?}", unit.tool)).collect();
    tools.sort();
    assert_eq!(tools, ["Axe", "Hammer", "Knife", "Pickaxe"], "the house's villagers don't have one of each tool");
    run_turns(&mut world, orders(vec![Command::BuyVillager { house }]), 60);
    assert_eq!(world.units.iter().filter(|unit| unit.home == Some(house)).count(), HOUSE_VILLAGERS, "a fifth villager moved in");
    assert_eq!(world.gold[0], 1000 - (HOUSE_VILLAGERS as u32 - 1) * VILLAGER_COST, "a full house took gold");

    // an unfinished house sells none, nor a busy one
    let (mut world, house) = village(7);
    world.buildings.iter_mut().find(|building| building.id == house).unwrap().built = 0;
    let before = world.units.len();
    run_turns(&mut world, orders(vec![Command::BuyVillager { house }]), 60);
    assert_eq!(world.units.len(), before, "an unfinished house sold a villager");
    let (mut world, house) = village(7);
    run_turns(&mut world, orders(vec![Command::BuyVillager { house }, Command::BuyVillager { house }]), 1);
    assert_eq!(world.gold[0], START_GOLD - HOUSE_COST - VILLAGER_COST, "a busy house sold a second villager");
}

// villagers work on their own: they can't be moved, or sent to build
#[test]
fn villagers_take_no_orders() {
    let (mut world, house) = village(7);
    let i = buy_villager(&mut world, house);
    let id = world.units[i].id;
    run_turns(&mut world, orders(vec![Command::Move { units: vec![id], x: 300, y: 300 }]), 1);
    assert!(world.units[i].target.distance(vec2(300.0, 300.0)) > 200.0, "a villager was moved");
    let buildings = world.buildings.len();
    run_turns(&mut world, orders(vec![place(2400, 1200, &[id])]), 1);
    assert_eq!(world.buildings.len(), buildings, "a villager was sent to build");
    assert_eq!(world.units[i].builds, None);
}

// each tool's round: to its chore (a pickaxe's gold stone, an axe's tree, a
// knife's sheep, a hammer's house), working it facing it, carrying the load
// home (a hammer carries nothing), resting, and again
#[test]
fn a_villager_works_its_chore_and_carries_the_load_home() {
    for (tool, works) in [(Tool::Pickaxe, Some(PropKind::Gold)), (Tool::Axe, Some(PropKind::Tree)), (Tool::Knife, Some(PropKind::Sheep)), (Tool::Hammer, None)] {
        let (mut world, house) = village(7);
        let i = buy_villager(&mut world, house);
        world.units[i].tool = tool;
        let chore_at = match works {
            Some(kind) => world.props.iter().find(|prop| prop.kind == kind).unwrap().pos,
            None => HOUSE_AT,
        };
        let mut seen = vec![];
        let mut worked = false;
        let mut carried = false;
        run_turns_watching(&mut world, BTreeMap::new(), 300, |world| {
            let unit = &world.units[i];
            if seen.last() != Some(&unit.chore) {
                seen.push(unit.chore);
            }
            if unit.working {
                worked = true;
                assert!(unit.pos.distance(chore_at) < 140.0, "{tool:?}: working at {:?}, far from its chore at {chore_at:?}", unit.pos);
                assert_eq!(unit.flip, chore_at.x < unit.pos.x, "{tool:?}: working with its back to its chore");
                assert_eq!(unit.pos, unit.target, "{tool:?}: working while walking");
            }
            if unit.carrying {
                carried = true;
                assert_eq!(unit.chore, Chore::ToHome, "{tool:?}: carrying while not headed home");
            }
            if unit.chore == Chore::Resting && unit.pos == unit.target {
                assert!(unit.pos.distance(HOUSE_AT) < 120.0, "{tool:?}: resting away from home, at {:?}", unit.pos);
            }
        });
        assert!(worked, "{tool:?}: the villager never worked");
        assert_eq!(carried, tool != Tool::Hammer, "{tool:?}: carrying home");
        let round = [Chore::Resting, Chore::ToWork, Chore::Working, Chore::ToHome];
        let first = seen.windows(4).position(|w| w == round);
        assert!(first.is_some(), "{tool:?}: never went through a full round: {seen:?}");
        assert!(seen.len() >= 8, "{tool:?}: didn't start a second round: {seen:?}");
    }
}

// the butcher (a knife) slaughters the sheep: it's away from when the meat
// is carried off until SHEEP_AWAY_TURNS turns later, not drawn or worked in
// the meantime, then back for the next round
#[test]
fn the_butcher_slaughters_the_sheep_and_it_comes_back() {
    let (mut world, house) = village(7);
    let i = buy_villager(&mut world, house);
    world.units[i].tool = Tool::Knife;
    let sheep = world.props.iter().position(|prop| prop.kind == PropKind::Sheep).unwrap();
    let mut slaughtered: Option<u32> = None;
    let mut back: Option<u32> = None;
    let mut worked_again = false;
    let mut tick = 0;
    run_turns_watching(&mut world, BTreeMap::new(), 400, |world| {
        let turn = tick / TICKS_PER_TURN;
        let away = world.props[sheep].away;
        let butcher = &world.units[i];
        if slaughtered.is_none() && butcher.carrying {
            assert!(away > 0, "the butcher carried meat off with the sheep still there");
            slaughtered = Some(turn);
        }
        if away > 0 {
            assert!(!butcher.working, "the butcher worked a sheep that's away (turn {turn})");
        } else if slaughtered.is_some() && back.is_none() {
            back = Some(turn);
        }
        if back.is_some() && butcher.working {
            worked_again = true;
        }
        tick += 1;
    });
    let (slaughtered, back) = (slaughtered.expect("the butcher never slaughtered the sheep"), back.expect("the sheep never came back"));
    assert_eq!(back - slaughtered, SHEEP_AWAY_TURNS, "the sheep should be away SHEEP_AWAY_TURNS turns");
    assert!(worked_again, "the butcher didn't go back to the sheep once it was back");
}

// a house, once its pawn finishes it, brings out its first villager for
// free: living there, with a tool
#[test]
fn a_finished_house_brings_a_free_villager() {
    let mut world = rival_hall_world(7);
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    run_turns(&mut world, orders(vec![place_house(HOUSE_AT.x as i32, HOUSE_AT.y as i32, &[0])]), 1);
    let house = world.buildings.iter().find(|building| building.kind == BuildingKind::House).unwrap().id;
    assert!(world.units.iter().all(|unit| unit.kind != UnitKind::Villager), "a villager came before the house was built");
    run_turns(&mut world, BTreeMap::new(), 2 * HOUSE_BUILD_TICKS / TICKS_PER_TURN);
    let villagers: Vec<&Unit> = world.units.iter().filter(|unit| unit.kind == UnitKind::Villager).collect();
    assert_eq!(villagers.len(), 1, "the finished house didn't bring one villager");
    assert_eq!(villagers[0].home, Some(house));
    assert_eq!(villagers[0].owner, 0);
    assert_ne!(villagers[0].tool, Tool::None, "the free villager has no tool");
    assert_eq!(world.gold[0], START_GOLD - HOUSE_COST, "the free villager cost gold");
}

// each villager pays TRIBUTE for each load it carries home (the free one
// too), about every TRIBUTE_TURNS over its rounds; in a house with a
// neighbor, about every NEIGHBOR_TRIBUTE_TURNS. One whose house is gone
// pays nothing.
#[test]
fn villagers_pay_tribute() {
    for neighbor in [false, true] {
        let (mut world, house) = village(7);
        buy_villager(&mut world, house);
        let i = buy_villager(&mut world, house);
        if neighbor {
            let at = world.buildings.iter().find(|building| building.id == house).unwrap().pos + vec2(NEIGHBOR_GAP, 0.0);
            let id = world.next_id;
            world.next_id += 1;
            let hitbox = BUILDING_INFO[BuildingKind::House as usize].hitbox;
            world.buildings.push(Building { id, owner: 0, kind: BuildingKind::House, pos: at, hitbox, built: HOUSE_BUILD_TICKS, ..NEW_BUILDING });
        }
        // three villagers, over ten rounds
        let gold = world.gold[0];
        let every = if neighbor { NEIGHBOR_TRIBUTE_TURNS } else { TRIBUTE_TURNS };
        run_turns(&mut world, BTreeMap::new(), 10 * every);
        let paid = (world.gold[0] - gold) / TRIBUTE;
        println!("neighbor {neighbor}: {paid} tributes from 3 villagers in {} turns", 10 * every);
        assert!((27..=33).contains(&paid), "with a neighbor ({neighbor}), 3 villagers paid {paid} times in 10 rounds, not about 30");
        world.units[i].home = Some(999);
        let gold = world.gold[0];
        run_turns(&mut world, BTreeMap::new(), 10 * every);
        let paid = (world.gold[0] - gold) / TRIBUTE;
        assert!((18..=22).contains(&paid), "with a neighbor ({neighbor}), a villager with no house paid: {paid} times from 2");
    }
}

// building a house, and buying a villager, complete objectives 3 and 4,
// for that player only; the house's free villager isn't bought
#[test]
fn a_house_and_a_villager_complete_their_objectives() {
    let mut world = rival_hall_world(7);
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    run_turns(&mut world, orders(vec![place_house(HOUSE_AT.x as i32, HOUSE_AT.y as i32, &[0])]), 1);
    assert_eq!(world.objectives[0] & OBJ_BUILD_HOUSE, 0, "an unfinished house counted");
    let (mut world, house) = village(7);
    assert_ne!(world.objectives[0] & OBJ_BUILD_HOUSE, 0, "the finished house didn't count");
    assert_eq!(world.objectives[0] & OBJ_BUY_VILLAGER, 0, "the free villager counted as bought");
    buy_villager(&mut world, house);
    assert_ne!(world.objectives[0] & OBJ_BUY_VILLAGER, 0, "buying a villager didn't count");
    assert_eq!(world.objectives[1] & (OBJ_BUILD_HOUSE | OBJ_BUY_VILLAGER), 0, "the rival got player 0's village");
}

#[test]
fn the_checksum_covers_the_village() {
    let (mut world, house) = village(7);
    let i = buy_villager(&mut world, house);
    let before = checksum_of(&world);
    let changes: [(&str, fn(&mut World, usize)); 9] = [
        ("the rng", |world, _| world.rng ^= 1),
        ("a sheep's time away", |world, _| world.props[2].away += 1),
        ("a prop", |world, _| world.props[0].pos.x += 1.0),
        ("a house's picture", |world, _| world.buildings.last_mut().unwrap().variant ^= 1),
        ("a villager's tool", |world, i| world.units[i].tool = if world.units[i].tool == Tool::Axe { Tool::Knife } else { Tool::Axe }),
        ("a villager's chore", |world, i| world.units[i].chore = if world.units[i].chore == Chore::Working { Chore::ToHome } else { Chore::Working }),
        ("a villager's load", |world, i| world.units[i].carrying = !world.units[i].carrying),
        ("a villager's tribute", |world, i| world.units[i].tribute += 1),
        ("a villager's speed", |world, i| world.units[i].speed = NEIGHBOR_SPEED),
    ];
    for (what, change) in changes {
        let (mut changed, house) = village(7);
        buy_villager(&mut changed, house);
        assert_eq!(checksum_of(&changed), before);
        change(&mut changed, i);
        assert_ne!(checksum_of(&changed), before, "{what} isn't in the checksum");
    }
    world.units[i].home = None;
    assert_ne!(checksum_of(&world), before, "a villager's house isn't in the checksum");
}

// ---- selling ----

// a sold house takes sell_ticks to come down, plus VILLAGER_SELL_TICKS for
// each bought villager: they leave one at a time, the last trained first,
// each paying back VILLAGER_COST as it goes. Its free villager stays until
// it's down, and goes with it, paying nothing back. Then the house is gone, with its
// yard, its ground (and its tree's and stone's) is free, and its owner gets
// back what the house cost.
#[test]
fn a_sold_house_comes_down_and_pays_back_it_and_its_villagers() {
    let (mut world, house) = village(7);
    let free = world.units.iter().find(|unit| unit.home == Some(house)).unwrap().id;
    let first_i = buy_villager(&mut world, house);
    let first = world.units[first_i].id;
    let second_i = buy_villager(&mut world, house);
    let second = world.units[second_i].id;
    // no tribute in this test: only what's paid back
    no_tribute(&mut world);
    let gold = world.gold[0];
    let blocking: Vec<Vec2> = world.props.iter().filter(|prop| prop.kind != PropKind::Sheep).map(|prop| prop.pos - vec2(0.0, 8.0)).collect();
    let mut gone_at: Option<u32> = None;
    let mut left_at: Vec<(u32, u32)> = vec![]; // (tick, villager id)
    let mut living = vec![first, second];
    let mut tick = 0;
    let turns = (HOUSE_BUILD_TICKS / 2 + 2 * VILLAGER_SELL_TICKS) / TICKS_PER_TURN + 2;
    run_turns_watching(&mut world, orders(vec![Command::SellBuilding { building: house }]), turns, |world| {
        living.retain(|id| {
            let here = world.units.iter().any(|unit| unit.id == *id);
            if !here {
                left_at.push((tick, *id));
            }
            here
        });
        let standing = world.buildings.iter().any(|building| building.id == house);
        if standing {
            let paid = gold + left_at.len() as u32 * VILLAGER_COST;
            assert!(world.units.iter().any(|unit| unit.id == free), "on tick {tick}, the free villager left before the house came down");
            assert_eq!(world.gold[0], paid, "on tick {tick}, with {} villagers gone", left_at.len());
        } else if gone_at.is_none() {
            gone_at = Some(tick);
        }
        tick += 1;
    });
    assert_eq!(
        left_at,
        vec![(VILLAGER_SELL_TICKS - 1, second), (2 * VILLAGER_SELL_TICKS - 1, first)],
        "the villagers should leave one every VILLAGER_SELL_TICKS, the last trained first"
    );
    assert_eq!(
        gone_at,
        Some(HOUSE_BUILD_TICKS / 2 + 2 * VILLAGER_SELL_TICKS - 1),
        "the house should take sell_ticks, and VILLAGER_SELL_TICKS a bought villager, to come down"
    );
    assert_eq!(world.gold[0], gold + HOUSE_COST + 2 * VILLAGER_COST, "selling didn't pay back just the house and its bought villagers");
    assert!(world.props.is_empty(), "the sold house's yard is still there");
    assert!(world.units.iter().all(|unit| unit.kind != UnitKind::Villager), "the sold house's villagers stayed");
    assert!(!blocked_at(&world, HOUSE_AT - vec2(0.0, 40.0)), "the sold house's ground is still blocked");
    for pos in blocking {
        assert!(!blocked_at(&world, pos), "a sold yard's prop still blocks {pos:?}");
    }
}

// a building whose wounds reach its max_hp is destroyed: gone at once, with
// every villager living in it and its yard, its ground freed, nothing paid
// back, and a ruin left burning for RUIN_TICKS
#[test]
fn a_destroyed_house_is_gone_with_its_villagers() {
    let (mut world, house) = village(7);
    buy_villager(&mut world, house);
    // no tribute in this test
    no_tribute(&mut world);
    let gold = world.gold[0];
    let max_hp = BUILDING_INFO[BuildingKind::House as usize].max_hp;
    let i = world.buildings.iter().position(|building| building.id == house).unwrap();
    let pos = world.buildings[i].pos;
    world.buildings[i].wounds = max_hp - 1;
    run_turns(&mut world, BTreeMap::new(), 1);
    assert!(world.buildings.iter().any(|building| building.id == house), "the house fell short of its max_hp");
    world.buildings[i].wounds = max_hp;
    run_turns(&mut world, BTreeMap::new(), 1);
    assert!(world.buildings.iter().all(|building| building.id != house), "the destroyed house still stands");
    assert!(world.units.iter().all(|unit| unit.kind != UnitKind::Villager), "the destroyed house's villagers lived on");
    assert!(world.props.is_empty(), "the destroyed house's yard is still there");
    assert!(!blocked_at(&world, pos - vec2(0.0, 40.0)), "the destroyed house's ground is still blocked");
    assert_eq!(world.gold[0], gold, "a destroyed house paid something back");
    assert_eq!(world.ruins.len(), 1, "the destroyed house left no ruin");
    assert_eq!((world.ruins[0].owner, world.ruins[0].pos, world.ruins[0].hitbox), (0, pos, HOUSE_HITBOX));
    assert!(world.ruins[0].ticks > RUIN_TICKS - TICKS_PER_TURN - 1, "the ruin burned down {} ticks", RUIN_TICKS - world.ruins[0].ticks);
    run_turns(&mut world, BTreeMap::new(), RUIN_TICKS / TICKS_PER_TURN);
    assert!(world.ruins.is_empty(), "the ruin burned past RUIN_TICKS");
}

// a villager with a monster within FLEE_RADIUS of it, or of its house, drops
// its chore and goes home; with one near its house, it rests there until
// the monster's gone
#[test]
fn villagers_flee_home_from_monsters() {
    for near_house in [false, true] {
        let (mut world, house) = village(7);
        let i = buy_villager(&mut world, house);
        world.units[i].tool = Tool::Pickaxe;
        let mut waited = 0;
        while world.units[i].chore != Chore::Working && waited < 300 {
            run_turns(&mut world, BTreeMap::new(), 1);
            waited += 1;
        }
        assert_eq!(world.units[i].chore, Chore::Working, "the villager never got to work");
        let home = world.buildings.iter().find(|building| building.id == house).unwrap().pos;
        let away = (world.units[i].pos - home).normalize();
        // past FLEE_RADIUS of the other: beyond the villager from its house,
        // or beyond the house from it
        let at = if near_house { home - away * (FLEE_RADIUS - 20.0) } else { world.units[i].pos + away * (FLEE_RADIUS - 20.0) };
        let id = world.next_id;
        world.next_id += 1;
        world.units.push(Unit { id, owner: MONSTERS, kind: UnitKind::TorchGoblin, pos: at, target: at, post: at, ..NEW_PAWN });
        run_turns(&mut world, BTreeMap::new(), 1);
        let villager = world.units.iter().find(|unit| unit.kind == UnitKind::Villager && unit.tool == Tool::Pickaxe).unwrap();
        assert_eq!(villager.chore, Chore::ToHome, "near the house {near_house}: the villager didn't flee");
        assert!(!villager.working, "near the house {near_house}: the villager fled still working");
        assert_eq!(villager.target, home + vec2(0.0, 24.0), "near the house {near_house}: the villager didn't head home");
        if !near_house {
            continue;
        }
        // it stays home while the monster's there (held still, so it stays):
        // once resting, it rests on
        let mut rested = false;
        for _ in 0..3 * REST_TURNS {
            if let Some(goblin) = world.units.iter_mut().find(|unit| unit.id == id) {
                goblin.pos = at;
                goblin.target = at;
                goblin.path.clear();
                goblin.foe = None;
            }
            run_turns(&mut world, BTreeMap::new(), 1);
            let villager = world.units.iter().find(|unit| unit.kind == UnitKind::Villager && unit.tool == Tool::Pickaxe).unwrap();
            assert!(!rested || villager.chore == Chore::Resting, "the villager set out from home with a monster about: {:?}", villager.chore);
            rested = villager.chore == Chore::Resting;
        }
        let villager = world.units.iter().find(|unit| unit.kind == UnitKind::Villager && unit.tool == Tool::Pickaxe).unwrap();
        assert_eq!(villager.chore, Chore::Resting, "near the house {near_house}: the villager left home with a monster about");
        world.units.retain(|unit| unit.id != id);
        run_turns(&mut world, BTreeMap::new(), REST_TURNS + 1);
        let villager = world.units.iter().find(|unit| unit.kind == UnitKind::Villager && unit.tool == Tool::Pickaxe).unwrap();
        assert_ne!(villager.chore, Chore::Resting, "near the house {near_house}: the villager stayed home once the monster was gone");
    }
}

// only the player's own building sells, only once, and not while it's
// training; a hall coming down trains no pawns
#[test]
fn selling_rules() {
    let mut world = new_world(7);
    let theirs = finished_hall(&mut world, 1, vec2(2400.0, 1800.0));
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: theirs }]), 2);
    assert_eq!(world.buildings[0].selling, 0, "player 0 sold player 1's hall");

    let mine = finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    let at = world.buildings.iter().position(|building| building.id == mine).unwrap();
    run_turns(&mut world, orders(vec![Command::TrainPawn { hall: mine }, Command::SellBuilding { building: mine }]), 1);
    assert_eq!(world.buildings[at].selling, 0, "a training hall was sold");
    run_turns(&mut world, BTreeMap::new(), PAWN_TRAIN_TICKS / TICKS_PER_TURN + 1);

    run_turns(&mut world, orders(vec![Command::SellBuilding { building: mine }]), 1);
    let selling = world.buildings[at].selling;
    assert!(selling > 0, "the hall wasn't sold");
    let gold = world.gold[0];
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: mine }, Command::TrainPawn { hall: mine }]), 1);
    assert_eq!(world.buildings[at].selling, selling - TICKS_PER_TURN, "selling again started over");
    assert_eq!(world.buildings[at].training, 0, "a hall coming down trains");
    assert_eq!(world.gold[0], gold);
}

// selling a building still going up stops it going up, frees its builders,
// and pays its whole cost back once it's down
#[test]
fn selling_a_building_going_up_cancels_it() {
    let mut world = rival_hall_world(7);
    let p0 = world.units[0].pos;
    run_turns(&mut world, orders(vec![place(inward(p0.x, 300.0), p0.y as i32, &[0])]), 40);
    let hall = world.buildings.iter().find(|building| building.owner == 0).unwrap();
    let (id, built) = (hall.id, hall.built);
    assert!(built > 0, "the pawn didn't start building");
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: id }]), 1);
    let built = world.buildings.iter().find(|building| building.id == id).unwrap().built;
    // its pawn stays its builder, standing in reach, but doesn't build
    run_turns(&mut world, BTreeMap::new(), 10);
    let hall = world.buildings.iter().find(|building| building.id == id).unwrap();
    assert_eq!(hall.built, built, "a sold hall kept going up");
    assert!(!world.units[0].working, "the pawn works on a sold hall");
    run_turns(&mut world, BTreeMap::new(), HALL_BUILD_TICKS / 2 / TICKS_PER_TURN);
    assert!(world.buildings.iter().all(|building| building.id != id), "the sold hall didn't come down");
    assert_eq!(world.gold[0], START_GOLD, "the sold hall's cost didn't come back");
    assert_eq!(world.units[0].builds, None, "the pawn still builds the hall that came down");
}

// cancelling a sale: a hall going up stands again, and its pawn (still its
// builder) goes back to building it; only the owner can cancel
#[test]
fn a_cancelled_sale_goes_back_to_building() {
    let mut world = rival_hall_world(7);
    let p0 = world.units[0].pos;
    run_turns(&mut world, orders(vec![place(inward(p0.x, 300.0), p0.y as i32, &[0])]), 40);
    let id = world.buildings.iter().find(|building| building.owner == 0).unwrap().id;
    let at = world.buildings.iter().position(|building| building.id == id).unwrap();
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: id }]), 10);
    let built = world.buildings[at].built;
    let mut theirs = BTreeMap::new();
    theirs.insert(0, [vec![], vec![Command::CancelSell { building: id }]]);
    run_turns(&mut world, theirs, 1);
    assert!(world.buildings[at].selling > 0, "the other player cancelled the sale");
    run_turns(&mut world, orders(vec![Command::CancelSell { building: id }]), 1);
    assert_eq!(world.buildings[at].selling, 0, "the sale wasn't cancelled");
    run_turns(&mut world, BTreeMap::new(), 10);
    assert!(world.buildings[at].built > built, "the hall didn't go back to going up");
    assert_eq!(world.gold[0], START_GOLD - HALL_COST, "cancelling paid something back");
    // and it can be sold again, from the start
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: id }]), 1);
    assert_eq!(world.buildings[at].selling, HALL_BUILD_TICKS / 2 - TICKS_PER_TURN, "selling again didn't start over");
}

// cancelling a house's sale partway: the villager already gone stays gone
// (and paid back), the rest stay home and go on working, and the house
// stands, back to normal (it can buy villagers again)
#[test]
fn a_cancelled_house_sale_keeps_what_hasnt_left() {
    let (mut world, house) = village(7);
    let first_i = buy_villager(&mut world, house);
    let first = world.units[first_i].id;
    let second_i = buy_villager(&mut world, house);
    let second = world.units[second_i].id;
    no_tribute(&mut world);
    let gold = world.gold[0];
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: house }]), VILLAGER_SELL_TICKS / TICKS_PER_TURN + 1);
    assert!(world.units.iter().all(|unit| unit.id != second), "the last villager didn't leave");
    assert_eq!(world.gold[0], gold + VILLAGER_COST, "the villager who left wasn't paid back");
    run_turns(&mut world, orders(vec![Command::CancelSell { building: house }]), 1);
    run_turns(&mut world, BTreeMap::new(), 2 * HOUSE_BUILD_TICKS / TICKS_PER_TURN);
    let at = world.buildings.iter().position(|building| building.id == house).expect("the house came down anyway");
    assert_eq!(world.buildings[at].selling, 0);
    assert!(world.units.iter().any(|unit| unit.id == first && unit.home == Some(house)), "the first villager left too");
    assert_eq!(world.gold[0], gold + VILLAGER_COST, "cancelling paid back more");
    buy_villager(&mut world, house);
}

// a house with only its free villager comes down in its own sell_ticks, its
// villager with it, paying back only the house. Cancelled once every bought
// villager has left, the free one is still home.
#[test]
fn a_houses_free_villager_stays_until_its_down() {
    let (mut world, house) = village(7);
    let free = world.units.iter().find(|unit| unit.home == Some(house)).unwrap().id;
    no_tribute(&mut world);
    let gold = world.gold[0];
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: house }]), 1);
    let at = world.buildings.iter().position(|building| building.id == house).unwrap();
    assert_eq!(world.buildings[at].sell_total, HOUSE_BUILD_TICKS / 2, "the free villager added to the sell time");
    run_turns(&mut world, BTreeMap::new(), HOUSE_BUILD_TICKS / 2 / TICKS_PER_TURN - 2);
    assert!(world.units.iter().any(|unit| unit.id == free), "the free villager left before the house came down");
    run_turns(&mut world, BTreeMap::new(), 2);
    assert!(world.buildings.iter().all(|building| building.id != house), "the house didn't come down");
    assert!(world.units.iter().all(|unit| unit.id != free), "the free villager stayed after the house came down");
    assert_eq!(world.gold[0], gold + HOUSE_COST, "selling paid back the free villager");

    let (mut world, house) = village(7);
    let free = world.units.iter().find(|unit| unit.home == Some(house)).unwrap().id;
    buy_villager(&mut world, house);
    no_tribute(&mut world);
    let gold = world.gold[0];
    run_turns(&mut world, orders(vec![Command::SellBuilding { building: house }]), HOUSE_BUILD_TICKS / 2 / TICKS_PER_TURN);
    run_turns(&mut world, orders(vec![Command::CancelSell { building: house }]), 1);
    assert!(world.buildings.iter().any(|building| building.id == house), "the house came down");
    assert!(world.units.iter().any(|unit| unit.id == free && unit.home == Some(house)), "the cancelled house lost its free villager");
    assert_eq!(world.gold[0], gold + VILLAGER_COST, "the cancelled sale didn't pay back just the bought villager");
}

// ---- the warrior path ----

// an order to build kind at (x, y), by these pawns
fn place_kind(kind: BuildingKind, x: i32, y: i32, pawns: &[u32]) -> Command {
    Command::PlaceBuilding { kind, x, y, pawns: pawns.to_vec() }
}

// a warrior of owner's at pos: its id is the world's next_id
fn warrior(world: &mut World, owner: usize, pos: Vec2) -> u32 {
    let id = world.next_id;
    world.units.push(Unit { id, owner, pos, target: pos, kind: UnitKind::Warrior, ..NEW_PAWN });
    world.next_id += 1;
    id
}

// a training fieldhouse needs a finished village house, and a barracks a
// finished training fieldhouse, each the player's own
#[test]
fn a_fieldhouse_needs_a_house_and_a_barracks_a_fieldhouse() {
    let mut world = rival_hall_world(7);
    world.gold[0] = 5000;
    let count = |world: &World, kind: BuildingKind| world.buildings.iter().filter(|building| building.kind == kind).count();
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Fieldhouse, 1600, 1200, &[0])]), 1);
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Fieldhouse, 1600, 1200, &[0])]), 1);
    assert_eq!(count(&world, BuildingKind::Fieldhouse), 0, "a fieldhouse went up without a house");
    finished(&mut world, 0, BuildingKind::House, vec2(1000.0, 1600.0));
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Barracks, 2000, 1200, &[0])]), 1);
    assert_eq!(count(&world, BuildingKind::Barracks), 0, "a barracks went up without a fieldhouse");
    // the rival's finished fieldhouse doesn't count, nor an unfinished one
    finished(&mut world, 1, BuildingKind::Fieldhouse, vec2(2400.0, 1800.0));
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Fieldhouse, 1600, 1200, &[0])]), 1);
    assert_eq!(count(&world, BuildingKind::Fieldhouse), 2, "a fieldhouse didn't go up with a finished house");
    assert_eq!(world.gold[0], 5000 - FIELDHOUSE_COST, "the fieldhouse wasn't paid for");
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Barracks, 2000, 1200, &[0])]), 1);
    assert_eq!(count(&world, BuildingKind::Barracks), 0, "a barracks went up without a finished fieldhouse of the player's");
    let mine = world.buildings.iter_mut().find(|building| building.kind == BuildingKind::Fieldhouse && building.owner == 0).unwrap();
    mine.built = FIELDHOUSE_BUILD_TICKS;
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Barracks, 2000, 1200, &[0])]), 1);
    assert_eq!(count(&world, BuildingKind::Barracks), 1, "a barracks didn't go up with a finished fieldhouse");
    assert_eq!(world.gold[0], 5000 - FIELDHOUSE_COST - BARRACKS_COST, "the barracks wasn't paid for");
}

// a finished barracks trains a warrior for WARRIOR_COST, in
// WARRIOR_TRAIN_TICKS, one at a time; a hall, a fieldhouse, an unfinished
// barracks or the rival's don't
#[test]
fn a_barracks_trains_a_warrior() {
    let mut world = rival_hall_world(7);
    world.gold[0] = 5000;
    let hall = finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 800.0));
    let rivals = finished(&mut world, 1, BuildingKind::Barracks, vec2(2400.0, 1800.0));
    let barracks = finished(&mut world, 0, BuildingKind::Barracks, vec2(1600.0, 1200.0));
    world.buildings.iter_mut().find(|building| building.id == barracks).unwrap().built = 0;
    let not_these = vec![
        Command::TrainWarrior { barracks: hall },
        Command::TrainWarrior { barracks: fieldhouse },
        Command::TrainWarrior { barracks: rivals },
        Command::TrainWarrior { barracks },
    ];
    run_turns(&mut world, orders(not_these), WARRIOR_TRAIN_TICKS / TICKS_PER_TURN + 1);
    assert_eq!(world.gold[0], 5000, "a warrior was paid for somewhere it can't be trained");
    assert!(world.units.iter().all(|unit| unit.kind != UnitKind::Warrior), "a warrior came out somewhere it can't be trained");

    world.buildings.iter_mut().find(|building| building.id == barracks).unwrap().built = BARRACKS_BUILD_TICKS;
    let mut out_at: Option<u32> = None;
    let mut tick = 0;
    let twice = orders(vec![Command::TrainWarrior { barracks }, Command::TrainWarrior { barracks }]);
    run_turns_watching(&mut world, twice, WARRIOR_TRAIN_TICKS / TICKS_PER_TURN + 1, |world| {
        if out_at.is_none() && world.units.iter().any(|unit| unit.kind == UnitKind::Warrior) {
            out_at = Some(tick);
        }
        tick += 1;
    });
    assert_eq!(out_at, Some(WARRIOR_TRAIN_TICKS - 1), "the warrior should take WARRIOR_TRAIN_TICKS");
    assert_eq!(world.gold[0], 5000 - WARRIOR_COST, "the warrior wasn't paid for once");
    let warriors: Vec<&Unit> = world.units.iter().filter(|unit| unit.kind == UnitKind::Warrior).collect();
    assert_eq!(warriors.len(), 1, "the busy barracks trained a second warrior");
    assert_eq!(warriors[0].owner, 0);
    let distance = warriors[0].pos.distance(vec2(1600.0, 1200.0));
    assert!(distance < 200.0, "the warrior is {distance} px from the barracks, not alongside it");
}

// a fieldhouse trains nothing (its upgrade's archer isn't a unit), even if it's told to
#[test]
fn a_fieldhouse_trains_nothing() {
    let mut world = rival_hall_world(7);
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    world.buildings.iter_mut().find(|building| building.id == fieldhouse).unwrap().training = 1;
    let before = world.units.len();
    run_turns(&mut world, BTreeMap::new(), 1);
    assert_eq!(world.units.len(), before, "a fieldhouse trained a unit");
}

// a warrior takes move orders like a pawn, but doesn't build: it isn't sent
// to a new site, and sent onto an unfinished one, it just goes there
#[test]
fn warriors_move_but_dont_build() {
    let mut world = rival_hall_world(7);
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    let fighter = warrior(&mut world, 0, vec2(1600.0, 1500.0));
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::House, 1600, 1200, &[fighter])]), 1);
    assert!(
        world.buildings.iter().all(|building| building.kind != BuildingKind::House),
        "a house went up with only a warrior to build it"
    );
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::House, 1600, 1200, &[0, fighter])]), 1);
    assert!(world.buildings.iter().any(|building| building.kind == BuildingKind::House), "the pawn's house wasn't placed");
    let unit = |world: &World, id: u32| world.units.iter().find(|unit| unit.id == id).unwrap().builds;
    assert_eq!(unit(&world, fighter), None, "the warrior was sent to build");
    run_turns(&mut world, orders(vec![Command::Move { units: vec![fighter], x: 1600, y: 1150 }]), 1);
    let moved = world.units.iter().find(|unit| unit.id == fighter).unwrap();
    // (its target moves to the open ground next to the site)
    let off = moved.target.distance(vec2(1600.0, 1150.0));
    assert!(off < 150.0, "the warrior didn't take the move order: its target is {off} px off");
    assert_eq!(moved.builds, None, "a warrior sent onto a site was set to build it");
    assert_ne!(unit(&world, 0), None, "the pawn wasn't sent to build its house");
}

// a finished fieldhouse, a finished barracks and a warrior complete
// objectives 5, 6 and 7, for their owner only
#[test]
fn the_warrior_path_completes_its_objectives() {
    let mut world = rival_hall_world(7);
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 800.0));
    world.buildings.iter_mut().find(|building| building.id == fieldhouse).unwrap().built = 0;
    let barracks = finished(&mut world, 0, BuildingKind::Barracks, vec2(1600.0, 1200.0));
    world.buildings.iter_mut().find(|building| building.id == barracks).unwrap().built = 0;
    run_turns(&mut world, BTreeMap::new(), 1);
    let path = OBJ_BUILD_FIELDHOUSE | OBJ_BUILD_BARRACKS | OBJ_TRAIN_WARRIOR;
    assert_eq!(world.objectives[0] & path, 0, "unfinished buildings counted");
    world.buildings.iter_mut().find(|building| building.id == fieldhouse).unwrap().built = FIELDHOUSE_BUILD_TICKS;
    run_turns(&mut world, BTreeMap::new(), 1);
    assert_eq!(world.objectives[0] & path, OBJ_BUILD_FIELDHOUSE, "the finished fieldhouse didn't count, or counted for more");
    world.buildings.iter_mut().find(|building| building.id == barracks).unwrap().built = BARRACKS_BUILD_TICKS;
    run_turns(&mut world, BTreeMap::new(), 1);
    assert_eq!(world.objectives[0] & path, OBJ_BUILD_FIELDHOUSE | OBJ_BUILD_BARRACKS, "the finished barracks didn't count");
    warrior(&mut world, 0, vec2(1600.0, 1500.0));
    run_turns(&mut world, BTreeMap::new(), 1);
    assert_eq!(world.objectives[0] & path, path, "the warrior didn't count");
    assert_eq!(world.objectives[1] & path, 0, "the rival got player 0's warrior path");
}

// ---- archers and towers ----

fn building(world: &mut World, id: u32) -> &mut Building {
    world.buildings.iter_mut().find(|building| building.id == id).unwrap()
}

fn upgrade(building: u32) -> BTreeMap<u32, [Vec<Command>; 2]> {
    orders(vec![Command::Upgrade { building }])
}

// the turns an upgrade of this many ticks takes, and one more
fn turns_for(ticks: u32) -> u32 {
    ticks / TICKS_PER_TURN + 1
}

#[test]
fn a_tower_needs_a_finished_main_hall() {
    let mut world = rival_hall_world(7);
    let towers = |world: &World| world.buildings.iter().filter(|building| building.kind == BuildingKind::Tower).count();
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Tower, 1600, 1200, &[0])]), 1);
    assert_eq!(towers(&world), 0, "a tower went up without a hall");
    finished_hall(&mut world, 0, vec2(1000.0, 1200.0));
    run_turns(&mut world, orders(vec![place_kind(BuildingKind::Tower, 1600, 1200, &[0])]), 1);
    assert_eq!(towers(&world), 1, "a tower didn't go up with a finished hall");
    assert_eq!(world.gold[0], START_GOLD - TOWER_COST, "the tower wasn't paid for");
}

// an upgrade is paid for once, takes its ticks, and puts the building a
// level up; there's no more after the last one
#[test]
fn a_fieldhouse_upgrades_once() {
    let mut world = rival_hall_world(7);
    world.gold[0] = 5000;
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    let mut up_at: Option<u32> = None;
    let mut tick = 0;
    let twice = orders(vec![Command::Upgrade { building: fieldhouse }, Command::Upgrade { building: fieldhouse }]);
    run_turns_watching(&mut world, twice, turns_for(FIELDHOUSE_UPGRADE_TICKS), |world| {
        tick += 1;
        if up_at.is_none() && world.buildings.iter().any(|building| building.id == fieldhouse && building.level == 1) {
            up_at = Some(tick);
        }
    });
    assert_eq!(up_at, Some(FIELDHOUSE_UPGRADE_TICKS), "the upgrade should take FIELDHOUSE_UPGRADE_TICKS");
    assert_eq!(world.gold[0], 5000 - FIELDHOUSE_UPGRADE_COST, "the upgrade wasn't paid for once");
    run_turns(&mut world, upgrade(fieldhouse), turns_for(FIELDHOUSE_UPGRADE_TICKS));
    assert_eq!(building(&mut world, fieldhouse).level, 1, "a fieldhouse upgraded past its last level");
    assert_eq!(world.gold[0], 5000 - FIELDHOUSE_UPGRADE_COST, "an upgrade past the last level was paid for");
}

// only the player's own finished building, with the gold
#[test]
fn an_upgrade_needs_a_finished_building_of_the_players_and_the_gold() {
    let mut world = rival_hall_world(7);
    let rivals = finished(&mut world, 1, BuildingKind::Fieldhouse, vec2(2400.0, 1800.0));
    let mine = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    run_turns(&mut world, upgrade(rivals), 1);
    assert_eq!(building(&mut world, rivals).upgrading, 0, "a player upgraded the rival's building");
    building(&mut world, mine).built = 0;
    run_turns(&mut world, upgrade(mine), 1);
    assert_eq!(building(&mut world, mine).upgrading, 0, "an unfinished building started upgrading");
    building(&mut world, mine).built = FIELDHOUSE_BUILD_TICKS;
    world.gold[0] = FIELDHOUSE_UPGRADE_COST - 1;
    run_turns(&mut world, upgrade(mine), 1);
    assert_eq!(building(&mut world, mine).upgrading, 0, "an upgrade started without the gold");
    world.gold[0] = FIELDHOUSE_UPGRADE_COST;
    run_turns(&mut world, upgrade(mine), 1);
    assert_ne!(building(&mut world, mine).upgrading, 0, "an upgrade with just enough gold didn't start");
}

// a tower's archer, and a hall's, come from an upgraded fieldhouse of the
// player's own
#[test]
fn archers_need_an_upgraded_fieldhouse() {
    for kind in [BuildingKind::Tower, BuildingKind::MainHall] {
        let mut world = rival_hall_world(7);
        world.gold[0] = 5000;
        let archers = finished(&mut world, 0, kind, vec2(1600.0, 1200.0));
        let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 800.0));
        let rivals = finished(&mut world, 1, BuildingKind::Fieldhouse, vec2(2400.0, 1800.0));
        building(&mut world, rivals).level = 1;
        run_turns(&mut world, upgrade(archers), 1);
        assert_eq!(building(&mut world, archers).upgrading, 0, "a {kind:?} got an archer without an upgraded fieldhouse of the player's");
        building(&mut world, fieldhouse).level = 1;
        run_turns(&mut world, upgrade(archers), 1);
        assert_ne!(building(&mut world, archers).upgrading, 0, "a {kind:?} got no archer with an upgraded fieldhouse");
    }
}

#[test]
fn a_hall_has_three_levels() {
    let mut world = rival_hall_world(7);
    world.gold[0] = 5000;
    let hall = finished_hall(&mut world, 0, vec2(1600.0, 1200.0));
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 800.0));
    building(&mut world, fieldhouse).level = 1;
    run_turns(&mut world, upgrade(hall), turns_for(HALL_2_TICKS));
    assert_eq!((building(&mut world, hall).level, world.gold[0]), (1, 5000 - HALL_2_COST));
    run_turns(&mut world, upgrade(hall), turns_for(HALL_3_TICKS));
    assert_eq!((building(&mut world, hall).level, world.gold[0]), (2, 5000 - HALL_2_COST - HALL_3_COST));
    run_turns(&mut world, upgrade(hall), 1);
    assert_eq!(building(&mut world, hall).upgrading, 0, "a level 3 hall started a fourth");
}

// a building does one thing at a time: while it upgrades it doesn't train or
// come down, and while it does either it doesn't upgrade
#[test]
fn a_busy_building_doesnt_upgrade_and_an_upgrading_one_is_busy() {
    let start = |world: &mut World| {
        world.gold[0] = 5000;
        let fieldhouse = finished(world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 800.0));
        building(world, fieldhouse).level = 1;
        finished_hall(world, 0, vec2(1600.0, 1200.0))
    };
    let mut world = rival_hall_world(7);
    let hall = start(&mut world);
    let all = vec![Command::Upgrade { building: hall }, Command::TrainPawn { hall }, Command::SellBuilding { building: hall }];
    run_turns(&mut world, orders(all), 1);
    let busy = building(&mut world, hall);
    assert!(busy.upgrading > 0 && busy.training == 0 && busy.selling == 0, "an upgrading hall did something else too");
    for other in [Command::TrainPawn { hall: 0 }, Command::SellBuilding { building: 0 }] {
        let mut world = rival_hall_world(7);
        let hall = start(&mut world);
        let other = match other {
            Command::TrainPawn { .. } => Command::TrainPawn { hall },
            _ => Command::SellBuilding { building: hall },
        };
        run_turns(&mut world, orders(vec![other.clone(), Command::Upgrade { building: hall }]), 1);
        assert_eq!(building(&mut world, hall).upgrading, 0, "a hall upgraded during {other:?}");
    }
}

#[test]
fn selling_a_building_pays_back_its_upgrades() {
    let mut world = rival_hall_world(7);
    let fieldhouse = finished(&mut world, 0, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    building(&mut world, fieldhouse).level = 1;
    let sell = orders(vec![Command::SellBuilding { building: fieldhouse }]);
    run_turns(&mut world, sell, turns_for(BUILDING_INFO[BuildingKind::Fieldhouse as usize].sell_ticks));
    assert!(world.buildings.iter().all(|building| building.id != fieldhouse), "the fieldhouse didn't come down");
    assert_eq!(world.gold[0], START_GOLD + FIELDHOUSE_COST + FIELDHOUSE_UPGRADE_COST);
}

// ---- the offline rival ----

// the rival (player 1) follows script from from_turn, for turns
fn run_rival(world: &mut World, script: &[RivalStep], from_turn: u32, turns: u32) {
    run_turns_with_rival(world, BTreeMap::new(), turns, script, from_turn, |_| {});
}

// where a rival's step offset lands, from where it started: toward the middle
fn rival_spot(world: &World, offset: Vec2) -> Vec2 {
    let start = world.start[1];
    let flip = vec2(
        if start.x > WORLD_W / 2.0 { -1.0 } else { 1.0 },
        if start.y > WORLD_H / 2.0 { -1.0 } else { 1.0 },
    );
    (start + offset * flip).round()
}

// the map's script starts with a keep beside where the rival started, toward
// the middle of the world, from any corner; its pawn goes to build it, and
// it pays for it
#[test]
fn the_rival_puts_its_keep_beside_its_start_toward_the_middle() {
    let mut corners = [false; 4];
    for seed in 0..16 {
        let mut world = new_world(seed);
        run_rival(&mut world, &DEFAULT_MAP.rival_script, 0, 1);
        let hall = world.buildings.iter().find(|building| building.owner == 1).expect("the rival placed no keep");
        assert_eq!(hall.kind, BuildingKind::MainHall);
        assert_eq!(hall.pos, rival_spot(&world, vec2(250.0, 0.0)), "seed {seed}: the keep isn't toward the middle");
        assert_eq!(world.gold[1], START_GOLD - HALL_COST, "the rival's keep wasn't paid for");
        let pawn = world.units.iter().find(|unit| unit.owner == 1).unwrap();
        assert_eq!(pawn.builds, Some(hall.id), "the rival's pawn wasn't sent to build its keep");
        assert!(world.buildings.iter().all(|building| building.owner == 1), "the rival built for player 0");
        corners[spot_of(world.start[1])] = true;
    }
    assert_eq!(corners, [true; 4], "some corner was never tried");
}

const LATE_KEEP: &[RivalStep] = &[RivalStep { turn: 20, order: RivalOrder::Build(BuildingKind::MainHall, Vec2::new(250.0, 0.0)) }];

// a step waits for its turn
#[test]
fn the_rival_waits_for_a_steps_turn() {
    let mut world = new_world(3);
    run_rival(&mut world, LATE_KEEP, 0, 20);
    assert!(world.buildings.is_empty(), "the rival built before its step's turn");
    run_rival(&mut world, LATE_KEEP, 20, 1);
    assert_eq!(world.buildings.len(), 1, "the rival didn't build on its step's turn");
}

const KEEP_THEN_HOUSE: &[RivalStep] = &[
    RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::MainHall, Vec2::new(250.0, 0.0)) },
    RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::House, Vec2::new(250.0, 330.0)) },
];

// a house waits for its keep to be finished and its pawn to be free: the
// pawn isn't pulled off the keep, and once the keep is up it builds the house
#[test]
fn the_rival_waits_on_what_a_step_needs() {
    let mut world = new_world(5);
    run_rival(&mut world, KEEP_THEN_HOUSE, 0, 100);
    assert_eq!(world.buildings.len(), 1, "the rival placed its house before its keep was up");
    let keep = world.buildings[0].id;
    assert!(world.buildings[0].built > 0, "the rival's keep isn't going up");
    let pawn = world.units.iter().find(|unit| unit.owner == 1).unwrap();
    assert_eq!(pawn.builds, Some(keep), "the rival's pawn was pulled off its keep");
    run_rival(&mut world, KEEP_THEN_HOUSE, 100, 250);
    assert!(world.buildings[0].built >= HALL_BUILD_TICKS, "the rival's keep didn't finish");
    let house = world.buildings.iter().find(|building| building.kind == BuildingKind::House).expect("the rival didn't build its house");
    assert_eq!(house.owner, 1);
    assert_eq!(house.pos, rival_spot(&world, vec2(250.0, 330.0)));
    assert_eq!(world.gold[1], START_GOLD - HALL_COST - HOUSE_COST);
}

const TWO_PAWNS: &[RivalStep] = &[
    RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Pawn) },
    RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Pawn) },
];

// training steps count the pawn it started with: two steps train two more,
// one at a time, and then it stops
#[test]
fn the_rival_trains_until_each_step_is_done() {
    let mut world = new_world(5);
    let at = rival_spot(&world, vec2(250.0, 0.0));
    finished_hall(&mut world, 1, at);
    run_rival(&mut world, TWO_PAWNS, 0, 1);
    assert_eq!(world.gold[1], START_GOLD - PAWN_COST, "the rival didn't pay for one pawn");
    run_rival(&mut world, TWO_PAWNS, 1, 3 * PAWN_TRAIN_TICKS / TICKS_PER_TURN);
    let pawns = world.units.iter().filter(|unit| unit.owner == 1 && unit.kind == UnitKind::Pawn).count();
    assert_eq!(pawns, 3, "the rival should have its pawn and two trained");
    assert_eq!(world.gold[1], START_GOLD - 2 * PAWN_COST);
    assert_eq!(world.buildings[0].training, 0, "the rival trained past its script");
}

const TWO_HOUSES: &[RivalStep] = &[
    RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::House, Vec2::new(250.0, 330.0)) },
    RivalStep { turn: 0, order: RivalOrder::Build(BuildingKind::House, Vec2::new(650.0, 330.0)) },
];

// with its keep already up, a second house still waits for the pawn
// building the first: it isn't pulled off it
#[test]
fn the_rival_doesnt_pull_a_busy_pawn() {
    let mut world = new_world(5);
    let at = rival_spot(&world, vec2(250.0, 0.0));
    finished_hall(&mut world, 1, at);
    run_rival(&mut world, TWO_HOUSES, 0, 60);
    let houses: Vec<&Building> = world.buildings.iter().filter(|building| building.kind == BuildingKind::House).collect();
    assert_eq!(houses.len(), 1, "the rival placed its second house while its pawn built the first");
    let pawn = world.units.iter().find(|unit| unit.owner == 1).unwrap();
    assert_eq!(pawn.builds, Some(houses[0].id), "the rival's pawn was pulled off its first house");
    run_rival(&mut world, TWO_HOUSES, 60, 2 * HOUSE_BUILD_TICKS / TICKS_PER_TURN);
    assert_eq!(world.buildings.iter().filter(|building| building.kind == BuildingKind::House).count(), 2, "the second house never came");
}

const ONE_VILLAGER: &[RivalStep] = &[RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Villager) }];

// a villager in training counts toward its step: one step buys one
// villager, even with another house free
#[test]
fn the_rival_counts_what_its_training() {
    let mut world = new_world(5);
    let hall = rival_spot(&world, vec2(250.0, 0.0));
    finished_hall(&mut world, 1, hall);
    for offset in [vec2(250.0, 330.0), vec2(650.0, 330.0)] {
        let at = rival_spot(&world, offset);
        finished(&mut world, 1, BuildingKind::House, at);
    }
    run_rival(&mut world, ONE_VILLAGER, 0, 2 * VILLAGER_TRAIN_TICKS / TICKS_PER_TURN);
    let villagers = world.units.iter().filter(|unit| unit.owner == 1 && unit.kind == UnitKind::Villager).count();
    assert_eq!(villagers, 1, "one step bought more than one villager");
    assert_eq!(world.gold[1], START_GOLD - VILLAGER_COST);
}

// a villager step passes over a full house for one with room (apply-command
// would refuse the full one, and the script would wait forever)
#[test]
fn the_rival_buys_a_villager_at_a_house_with_room() {
    let mut world = new_world(5);
    let hall = rival_spot(&world, vec2(250.0, 0.0));
    finished_hall(&mut world, 1, hall);
    let full = rival_spot(&world, vec2(250.0, 330.0));
    let full = finished(&mut world, 1, BuildingKind::House, full);
    let room = rival_spot(&world, vec2(650.0, 330.0));
    let room = finished(&mut world, 1, BuildingKind::House, room);
    let at = world.buildings.iter().find(|building| building.id == full).unwrap().pos;
    for _ in 0..HOUSE_VILLAGERS {
        let id = world.next_id;
        world.units.push(Unit { id, owner: 1, kind: UnitKind::Villager, pos: at, target: at, home: Some(full), ..NEW_PAWN });
        world.next_id += 1;
    }
    let steps: Vec<RivalStep> = (0..=HOUSE_VILLAGERS).map(|_| RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Villager) }).collect();
    run_rival(&mut world, &steps, 0, 2 * VILLAGER_TRAIN_TICKS / TICKS_PER_TURN);
    let living = |house: u32| world.units.iter().filter(|unit| unit.home == Some(house)).count();
    assert_eq!((living(full), living(room)), (HOUSE_VILLAGERS, 1), "the rival didn't buy its villager at the house with room");
}

const ONE_WARRIOR: &[RivalStep] = &[RivalStep { turn: 0, order: RivalOrder::Train(UnitKind::Warrior) }];

// a warrior step trains one at a finished barracks
#[test]
fn the_rival_trains_a_warrior_at_its_barracks() {
    let mut world = new_world(5);
    let hall = rival_spot(&world, vec2(250.0, 0.0));
    finished_hall(&mut world, 1, hall);
    let barracks = rival_spot(&world, vec2(650.0, 330.0));
    finished(&mut world, 1, BuildingKind::Barracks, barracks);
    run_rival(&mut world, ONE_WARRIOR, 0, 2 * WARRIOR_TRAIN_TICKS / TICKS_PER_TURN);
    let warriors = world.units.iter().filter(|unit| unit.owner == 1 && unit.kind == UnitKind::Warrior).count();
    assert_eq!(warriors, 1, "the rival's barracks didn't train its warrior");
    assert_eq!(world.gold[1], START_GOLD - WARRIOR_COST);
}

// the map's whole script plays out: a keep, two houses with six villagers
// between them (no more than HOUSE_VILLAGERS a house), a second pawn, a
// training fieldhouse, a barracks and a warrior, and a
// tower, paid for (in time) by the
// villagers' tribute. It's deterministic.
// (Slow: tests/mutate.sh runs it only for a mutant marked "all", so each of
// the script's rules also has a small test of its own above.)
#[test]
fn the_maps_rival_script_plays_out() {
    let play = |map: &'static Map, seed: u64| {
        let map = greed_raids_only(map);
        let mut world = new_game_on(map, seed);
        let mut turn = 0;
        let done = |world: &World| {
            let count = |kind: BuildingKind| world.buildings.iter().filter(|building| {
                building.owner == 1 && building.kind == kind && building.built >= BUILDING_INFO[kind as usize].build_ticks
            }).count();
            let units = |kind: UnitKind| world.units.iter().filter(|unit| unit.owner == 1 && unit.kind == kind).count();
            count(BuildingKind::MainHall) == 1
                && count(BuildingKind::House) == 2
                && count(BuildingKind::Fieldhouse) == 1
                && count(BuildingKind::Barracks) == 1
                && count(BuildingKind::Tower) == 1
                && units(UnitKind::Pawn) == 2
                && units(UnitKind::Villager) == 6
                && units(UnitKind::Warrior) == 1
        };
        while !done(&world) && turn < 6000 {
            run_rival(&mut world, &map.rival_script, turn, 100);
            turn += 100;
        }
        assert!(done(&world), "{}, seed {seed}: the rival's script didn't play out in 10 minutes", map.name);
        for house in world.buildings.iter().filter(|building| building.kind == BuildingKind::House) {
            let living = world.units.iter().filter(|unit| unit.home == Some(house.id)).count();
            assert!(living <= HOUSE_VILLAGERS, "a rival house holds {living} villagers");
        }
        let second = rival_spot(&world, vec2(-170.0, 330.0));
        assert!(world.buildings.iter().any(|building| building.pos == second), "the second house isn't where the script puts it");
        assert_ne!(world.objectives[1] & OBJ_BUY_VILLAGER, 0, "the rival's villagers don't count for its objectives");
        assert_ne!(world.objectives[1] & OBJ_TRAIN_WARRIOR, 0, "the rival's warrior doesn't count for its objectives");
        assert!(world.units.iter().filter(|unit| unit.owner == 0).count() == 1, "the rival's script touched player 0");
        assert!(world.raided.is_empty(), "the rival's script drew a raid");
        (turn, checksum_of(&world))
    };
    for map in MAPS.iter() {
        assert_eq!(play(map, 2), play(map, 2), "{}: the rival's script isn't deterministic", map.name);
    }
}

// an Upgrade step orders that building's next upgrade until it's had as many
// as the script asks for, each kind counted on its own
#[test]
fn the_rival_upgrades_until_each_step_is_done() {
    const ARCHERS: &[RivalStep] = &[
        RivalStep { turn: 0, order: RivalOrder::Upgrade(BuildingKind::Fieldhouse) },
        RivalStep { turn: 0, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
        RivalStep { turn: 0, order: RivalOrder::Upgrade(BuildingKind::MainHall) },
    ];
    let mut world = rival_hall_world(7);
    world.gold[1] = 5000;
    let hall = world.buildings[0].id;
    let fieldhouse = finished(&mut world, 1, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    run_rival(&mut world, ARCHERS, 0, 2);
    assert!(building(&mut world, fieldhouse).upgrading > 0, "the rival didn't start its first upgrade");
    assert_eq!(building(&mut world, hall).upgrading, 0, "the hall upgraded before its archers had a fieldhouse");
    run_rival(&mut world, ARCHERS, 2, turns_for(FIELDHOUSE_UPGRADE_TICKS) + turns_for(HALL_2_TICKS) + turns_for(HALL_3_TICKS) + 5);
    assert_eq!((building(&mut world, fieldhouse).level, building(&mut world, hall).level), (1, 2));
    assert_eq!(world.gold[1], 5000 - FIELDHOUSE_UPGRADE_COST - HALL_2_COST - HALL_3_COST);

    // asked for one of the hall's two levels, it stops there: the
    // fieldhouse's upgrade doesn't count toward the hall's
    let mut world = rival_hall_world(7);
    world.gold[1] = 5000;
    let hall = world.buildings[0].id;
    finished(&mut world, 1, BuildingKind::Fieldhouse, vec2(1600.0, 1200.0));
    run_rival(&mut world, &ARCHERS[..2], 0, turns_for(FIELDHOUSE_UPGRADE_TICKS) + turns_for(HALL_2_TICKS) + turns_for(HALL_3_TICKS) + 5);
    assert_eq!(building(&mut world, hall).level, 1, "the rival didn't stop at the level it was asked for");
}

// The whole script, archers and all, from starts all over the map's spread:
// nothing the rival has built or trained may get in the way of a later step.
// (Slow: tests/mutate.sh runs it only for a mutant marked "all".)
#[test]
fn the_maps_rival_script_plays_out_from_every_start() {
    for (map, seed) in MAPS.iter().flat_map(|map| (0..6).map(move |seed| (greed_raids_only(map), seed))) {
        let mut world = new_game_on(map, seed);
        let mut turn = 0;
        let level = |world: &World, kind: BuildingKind| world.buildings.iter().find(|building| building.kind == kind).map_or(0, |building| building.level);
        while level(&world, BuildingKind::MainHall) < 2 && turn < 9000 {
            run_rival(&mut world, &map.rival_script, turn, 100);
            turn += 100;
        }
        let levels = [BuildingKind::Fieldhouse, BuildingKind::Tower, BuildingKind::MainHall].map(|kind| level(&world, kind));
        assert_eq!(levels, [1, 1, 2], "{}, seed {seed}, started at {:?}: the script got stuck with {} buildings", map.name, world.start[1], world.buildings.len());
        // its archers leave the forest alone: none can reach a monster
        let archers = world.buildings.iter().filter(|building| {
            building.owner == 1 && BUILDING_INFO[building.kind as usize].upgrades[..building.level].iter().any(|upgrade| upgrade.shoots)
        });
        for building in archers {
            let rect = footprint(building);
            let edge = |at: Vec2| at.distance(at.clamp(vec2(rect.x, rect.y), vec2(rect.right(), rect.bottom())));
            let nearest = world.units.iter().filter(|unit| unit.owner == MONSTERS).map(|unit| edge(unit.pos)).fold(f32::MAX, f32::min);
            assert!(nearest > ARCHER_RANGE, "seed {seed}: the rival's {:?} can shoot a monster {nearest} px away", building.kind);
        }
        assert_eq!(world.monsters_killed, [0, 0], "seed {seed}: the rival's script killed monsters");
        // and its buildings don't wake a lair (within ALERT_RADIUS of a
        // monster's footprint gap), so none is attacked
        for building in world.buildings.iter().filter(|building| building.owner == 1) {
            let hitbox = building.hitbox;
            let rect = Rect::new(building.pos.x + hitbox.x, building.pos.y + hitbox.y, hitbox.w, hitbox.h);
            let nearest = world
                .units
                .iter()
                .filter(|unit| unit.owner == MONSTERS)
                .map(|unit| (unit.pos.clamp(vec2(rect.x, rect.y), vec2(rect.right(), rect.bottom())) - unit.pos).length())
                .fold(f32::MAX, f32::min);
            assert!(nearest > ALERT_RADIUS, "seed {seed}: the rival's {:?} wakes a lair {nearest} px away", building.kind);
            assert_eq!(building.wounds, 0, "seed {seed}: the rival's {:?} was attacked", building.kind);
        }
    }
}

// ---- balance: set fights on the real maps ----
//
// Slow (tests/mutate.sh's RN_SLOW skips every balance_ test): they play
// fights for the tuning, each printing how it went (cargo test balance --
// --nocapture) and holding the numbers inside their bands.

// which of a lair's monsters a bout is against
#[derive(Clone, Copy, PartialEq)]
enum Against {
    Lair,   // all of them, its boss among them
    NoBoss, // all but the map's boss
    Boss,   // the boss alone
}

// how a bout went
#[derive(Debug)]
struct Bout {
    won: bool,   // every monster in it dead
    secs: f32,   // how long it took (to the win, the loss or 3 minutes)
    lost: usize, // warriors dead
    left: usize, // monsters still standing
}

// count warriors of player 0's, at the map's entrance nearest the lair,
// attack-moving on it: until one side is gone, or 3 minutes have passed
fn bout(map: &'static Map, lair: usize, against: Against, count: usize) -> Bout {
    let mut world = new_game_on(map, 7);
    world.units.retain(|unit| {
        unit.owner == MONSTERS
            && unit.lair == lair
            && match against {
                Against::Lair => true,
                Against::NoBoss => !unit.boss,
                Against::Boss => unit.boss,
            }
    });
    let home = map.lairs[lair].pos;
    let start = *map.entrances.iter().min_by(|a, b| a.distance(home).total_cmp(&b.distance(home))).unwrap();
    let mut ids = vec![];
    for i in 0..count {
        let id = world.next_id;
        let pos = start + vec2((i % 3) as f32 * 30.0 - 30.0, (i / 3) as f32 * 30.0 - 30.0);
        world.units.push(Unit { id, owner: 0, kind: UnitKind::Warrior, pos, target: pos, ..NEW_PAWN });
        world.next_id += 1;
        ids.push(id);
    }
    let monsters = |world: &World| world.units.iter().filter(|unit| unit.owner == MONSTERS).count();
    let alive = |world: &World| world.units.iter().filter(|unit| ids.contains(&unit.id)).count();
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::AttackMove { units: ids.clone(), x: home.x as i32, y: home.y as i32 }], vec![]]);
    run_turns(&mut world, confirmed, 10);
    let mut turns = 10;
    while monsters(&world) > 0 && alive(&world) > 0 && turns < 1800 {
        run_turns(&mut world, BTreeMap::new(), 10);
        turns += 10;
    }
    Bout {
        won: monsters(&world) == 0,
        secs: (turns * TICKS_PER_TURN) as f32 * TICK_SECS,
        lost: count - alive(&world),
        left: monsters(&world),
    }
}

fn report(name: &str, count: usize, bout: &Bout) {
    let how = if bout.won { "won" } else { "lost" };
    println!("balance: {name}, {count} warriors: {how} in {:.0} s, {} warriors lost, {} monsters left", bout.secs, bout.lost, bout.left);
}

// each lair (and each boss alone) beats a few warriors, and falls to a
// few more, who lose no more than so many of theirs
#[test]
fn balance_lairs() {
    // the fight, the most warriors that lose it, the fewest that win it,
    // and how many of those it can cost
    let fights: [(&str, &'static Map, usize, Against, usize, usize, RangeInclusive<usize>); 8] = [
        ("Winter's Edge, the goblins' camp", &DEFAULT_MAP, 0, Against::Lair, 1, 2, 0..=1),
        ("Winter's Edge, the bears' cave", &DEFAULT_MAP, 2, Against::Lair, 2, 3, 1..=2),
        ("Winter's Edge, the heart without the Troll", &DEFAULT_MAP, 1, Against::NoBoss, 2, 3, 1..=2),
        ("Winter's Edge, the Troll", &DEFAULT_MAP, 1, Against::Boss, 4, 6, 1..=3),
        ("The Outer Gates, the gnomes' village", &OUTER_GATES, 0, Against::Lair, 1, 2, 0..=1),
        ("The Outer Gates, the skull circle", &OUTER_GATES, 1, Against::Lair, 3, 4, 0..=2),
        ("The Outer Gates, the den without the Minotaur", &OUTER_GATES, 2, Against::NoBoss, 2, 3, 1..=2),
        ("The Outer Gates, the Minotaur", &OUTER_GATES, 2, Against::Boss, 6, 9, 2..=5),
    ];
    for (name, map, lair, against, loses, wins, costs) in fights {
        let lost = bout(map, lair, against, loses);
        report(name, loses, &lost);
        let won = bout(map, lair, against, wins);
        report(name, wins, &won);
        assert!(!lost.won, "{name}: {loses} warriors won");
        assert!(won.won, "{name}: {wins} warriors lost");
        assert!(costs.contains(&won.lost), "{name}: {wins} warriors won losing {}, not {costs:?}", won.lost);
    }
}

// how a night went for player 0's town
#[derive(Debug)]
struct Siege {
    raiders: usize,      // how many came
    houses_lost: usize,  // of its three
    hall_stands: bool,   // its hall
    warriors_lost: usize,
    raiders_left: usize, // still about at the end
}

// player 0's town, alone on the map (player 1 has nothing; past the
// script, the map's boss has fallen, on the last scripted night), at the
// night's first tick: a hall at level 2 at its start, a manned tower, three houses
// and count warriors, with this greed since dusk. Played to the end of the
// night, or until the raiders are all dead, with player 0 defending as a
// player would: every second its idle warriors are sent together at the
// raider nearest the town, within 700 px of it.
fn siege(map: &'static Map, night: usize, greed: u32, count: usize) -> Siege {
    let mut world = new_game_on(map, 7);
    world.units.retain(|unit| unit.owner == MONSTERS && !(unit.boss && night >= NIGHTS.len()));
    world.buildings.clear();
    let start = world.start[0];
    let hall = finished_hall(&mut world, 0, start + vec2(0.0, -200.0));
    world.buildings.iter_mut().for_each(|building| building.level = 1);
    finished(&mut world, 0, BuildingKind::Tower, start + vec2(220.0, -60.0));
    world.buildings.last_mut().unwrap().level = 1;
    let mut houses = vec![];
    for at in [vec2(-260.0, -60.0), vec2(-260.0, 120.0), vec2(0.0, 160.0)] {
        houses.push(finished(&mut world, 0, BuildingKind::House, start + at));
    }
    let mut ids = vec![];
    for i in 0..count {
        let id = world.next_id;
        let pos = start + vec2((i % 3) as f32 * 30.0 - 30.0, (i / 3) as f32 * 30.0 + 20.0);
        world.units.push(Unit { id, owner: 0, kind: UnitKind::Warrior, pos, target: pos, ..NEW_PAWN });
        world.next_id += 1;
        ids.push(id);
    }
    world.ticks = nth_night(night).from - 1;
    run_turns(&mut world, BTreeMap::new(), 1);
    world.greed[0] = greed;
    let raiders = |world: &World| world.units.iter().filter(|unit| unit.raiding.is_some()).count();
    let end = nth_night(night).to;
    while world.ticks < end && (world.ticks < nth_night(night).from + 120 || raiders(&world) > 0) {
        let idle: Vec<u32> = world.units.iter().filter(|unit| ids.contains(&unit.id) && unit.foe.is_none()).map(|unit| unit.id).collect();
        let near = world
            .units
            .iter()
            .filter(|unit| unit.raiding.is_some() && unit.pos.distance(start) < 700.0)
            .min_by(|a, b| a.pos.distance(start).total_cmp(&b.pos.distance(start)));
        let commands = match near {
            Some(raider) if !idle.is_empty() => vec![Command::Attack { units: idle, target: raider.id }],
            _ => vec![],
        };
        run_turns(&mut world, orders(commands), 10);
    }
    Siege {
        raiders: world.raided.len(),
        houses_lost: houses.iter().filter(|id| !world.buildings.iter().any(|building| building.id == **id)).count(),
        hall_stands: world.buildings.iter().any(|building| building.id == hall),
        warriors_lost: count - world.units.iter().filter(|unit| ids.contains(&unit.id)).count(),
        raiders_left: raiders(&world),
    }
}

fn tell(name: &str, night: usize, how: &str, count: usize, siege: &Siege) {
    println!(
        "balance: {name}, night {}, {how}, {count} warriors: {} raids came, {} houses lost, hall {}, {} warriors lost, {} raiders left",
        night + 1,
        siege.raiders,
        siege.houses_lost,
        if siege.hall_stands { "stands" } else { "fell" },
        siege.warriors_lost,
        siege.raiders_left
    );
}

// the nights: a lean player is never raided on Winter's Edge, and holds
// The Outer Gates' raids that always come with a hall, a tower and a few
// warriors (2, then 4, then 9 for the Minotaur's night; past the script, 6
// and then 9 with the Minotaur fallen), losing at most a house. A greedy
// player with no warriors loses houses every night.
#[test]
fn balance_nights() {
    for (name, map, defense) in [("Winter's Edge", &DEFAULT_MAP, [0, 0, 0, 0, 0]), ("The Outer Gates", &OUTER_GATES, [2, 4, 9, 6, 9])] {
        for night in 0..NIGHTS.len() + 2 {
            let lure = nth_night(night).lure;
            let lean = siege(map, night, lure, defense[night]);
            tell(name, night, "lean", defense[night], &lean);
            assert!(lean.hall_stands && lean.houses_lost <= 1, "{name}, night {}: a lean town fell: {lean:?}", night + 1);
            assert_eq!(lean.raiders_left, 0, "{name}, night {}: the raiders outlasted a lean town", night + 1);
            if defense[night] == 0 {
                assert_eq!(lean.raiders, 0, "{name}, night {}: a lean player was raided", night + 1);
            }
            let greedy = siege(map, night, lure + 2 * RAID_GREED, 0);
            tell(name, night, "greedy", 0, &greedy);
            assert!(greedy.houses_lost >= 1, "{name}, night {}: a greedy town with no warriors lost no houses", night + 1);
        }
    }
}

// the offline rival, following its script on The Outer Gates, lives
// through all three nights' raids that always come (player 0 has nothing
// for them, so every raid ends up at the rival's), from every start
#[test]
fn balance_the_rival_outlasts_the_outer_gates() {
    for seed in 0..4 {
        let mut world = new_game_on(&OUTER_GATES, seed);
        let mut turn = 0;
        let mut worst = (usize::MAX, 0);
        let dawn = NIGHTS.last().unwrap().to;
        while world.ticks < dawn && world.out[1].is_none() {
            run_rival(&mut world, &OUTER_GATES.rival_script, turn, 100);
            turn += 100;
            let rival = |kind: BuildingKind| world.buildings.iter().filter(|building| building.owner == 1 && building.kind == kind).count();
            worst = (worst.0.min(rival(BuildingKind::House)), worst.1.max(world.units.iter().filter(|unit| unit.raiding.is_some()).count()));
        }
        let halls = world.buildings.iter().filter(|building| building.owner == 1 && building.kind == BuildingKind::MainHall).count();
        println!("balance: the rival on The Outer Gates, seed {seed}: out {:?}, {halls} halls, fewest houses {}, most raiders at once {}", world.out[1], worst.0, worst.1);
        assert!(world.out[1].is_none() && halls == 1, "seed {seed}: the rival fell to the raids");
    }
}

// night n's times and lure, past the script too (which-night.sh's rule:
// one every NIGHT_EVERY after the last of NIGHTS, each lure LURE_STEP up)
fn nth_night(n: usize) -> Night {
    let last = NIGHTS.len() - 1;
    if n <= last {
        NIGHTS[n]
    } else {
        let k = (n - last) as u32;
        let from = NIGHTS[last].from + k * NIGHT_EVERY;
        Night { from, to: from + NIGHT_TICKS, lure: NIGHTS[last].lure + k * LURE_STEP }
    }
}

// a player's economy at a moment: gold, villagers, warriors (and those in
// training at a barracks), and their finished buildings (halls, houses,
// barracks, towers)
#[derive(Debug, Clone, Copy)]
struct Purse {
    gold: u32,
    villagers: usize,
    warriors: usize,
    training: usize,
    halls: usize,
    houses: usize,
    barracks: usize,
    towers: usize,
}

fn purse(world: &World, player: usize) -> Purse {
    let units = |kind: UnitKind| world.units.iter().filter(|unit| unit.owner == player && unit.kind == kind).count();
    let built = |kind: BuildingKind| {
        world.buildings.iter().filter(|building| building.owner == player && building.kind == kind && building.built >= BUILDING_INFO[kind as usize].build_ticks).count()
    };
    Purse {
        gold: world.gold[player],
        villagers: units(UnitKind::Villager),
        warriors: units(UnitKind::Warrior),
        training: world.buildings.iter().filter(|building| building.owner == player && building.kind == BuildingKind::Barracks && building.training > 0).count(),
        halls: built(BuildingKind::MainHall),
        houses: built(BuildingKind::House),
        barracks: built(BuildingKind::Barracks),
        towers: built(BuildingKind::Tower),
    }
}

// a lean player's build on a map: its rival's script without the
// warriors (the hall, houses, barracks, tower and upgrades where the map
// puts them), but with its hall at level 2 as siege's town has it (one
// upgrade), its houses filled (2 more villagers), then warriors back to
// back, so every coin past the build goes on them
fn lean_build(map: &Map) -> &'static [RivalStep] {
    let mut hall_upgrades = 0;
    let mut steps: Vec<RivalStep> = vec![];
    for step in map.rival_script.iter() {
        let keep = match step.order {
            RivalOrder::Train(UnitKind::Warrior) => false,
            RivalOrder::Upgrade(BuildingKind::MainHall) => {
                hall_upgrades += 1;
                hall_upgrades == 1
            }
            _ => true,
        };
        if keep {
            steps.push(RivalStep { turn: step.turn, order: step.order });
        }
    }
    let last = steps.last().map_or(0, |step| step.turn);
    for _ in 0..2 {
        steps.push(RivalStep { turn: last, order: RivalOrder::Train(UnitKind::Villager) });
    }
    for _ in 0..40 {
        steps.push(RivalStep { turn: last, order: RivalOrder::Train(UnitKind::Warrior) });
    }
    Box::leak(steps.into_boxed_slice())
}

// the economy: a lean player (lean_build, played as the rival, player 1;
// player 0 has nothing, so on The Outer Gates every raid is after it)
// from the start to each night's dusk, the scripted ones and two after,
// its purse printed at each. It stays under every night's lure, lives
// through The Outer Gates' raids, and has the warriors a town with its
// defenses needs each Outer Gates night (balance_nights_report: 1, 4 and 9)
// by that night's dusk (one in training counts: it's ready before the
// raiders reach town).
// (Past the script its purse can stall: a step counts as done only while
// it has what the step asks for, so a tower lost in a raid sends the script
// back to rebuild it, and with no pawn left it waits there, banking gold.)
#[test]
fn balance_economy() {
    for (name, map, needs) in [("Winter's Edge", &DEFAULT_MAP, [0, 0, 0]), ("The Outer Gates", &OUTER_GATES, [1, 4, 9])] {
        let script = lean_build(map);
        let mut world = new_game_on(map, 2);
        world.units.retain(|unit| unit.owner != 0);
        let mut turn = 0;
        for n in 0..NIGHTS.len() + 2 {
            let dusk = nth_night(n).from;
            while world.ticks < dusk && world.out[1].is_none() {
                run_rival(&mut world, script, turn, 10);
                turn += 10;
            }
            let lean = purse(&world, 1);
            println!("balance: economy, {name}, dusk of night {} (lure {}): {lean:?}, out {:?}", n + 1, nth_night(n).lure, world.out[1]);
            if n < NIGHTS.len() {
                assert!(world.out[1].is_none(), "{name}: the lean player fell before night {}", n + 1);
                assert!(lean.villagers as u32 <= nth_night(n).lure, "{name}: the lean player is greedy at night {}'s dusk", n + 1);
                // one in training is ready before the raiders reach town
                let ready = lean.warriors + lean.training;
                assert!(ready >= needs[n], "{name}: the lean player has {ready} warriors at night {}'s dusk, short of {}", n + 1, needs[n]);
            }
        }
    }
}

// the same for more warriors and both ways, only to print (cargo test
// balance_nights_report -- --ignored --nocapture, BALANCE_MAP to choose)
#[test]
#[ignore]
fn balance_nights_report() {
    let only = std::env::var("BALANCE_MAP").ok();
    for (name, map) in [("Winter's Edge", &DEFAULT_MAP), ("The Outer Gates", &OUTER_GATES)] {
        if only.as_ref().is_some_and(|only| !name.contains(only.as_str())) {
            continue;
        }
        for night in 0..NIGHTS.len() + 3 {
            let lure = nth_night(night).lure;
            for (how, greed) in [("lean", lure), ("greedy", lure + 2 * RAID_GREED)] {
                for count in [0, 1, 2, 4, 6, 9] {
                    tell(name, night, how, count, &siege(map, night, greed, count));
                }
            }
        }
    }
}

// ---- terrain and pathfinding ----

// whether the cell under a world point is blocked (off the grid counts)
fn blocked_at(world: &World, pos: Vec2) -> bool {
    let (cx, cy) = ((pos.x / CELL).floor(), (pos.y / CELL).floor());
    cx < 0.0 || cy < 0.0 || cx as usize >= world.grid.w || cy as usize >= world.grid.h
        || world.grid.blocked[cy as usize * world.grid.w + cx as usize]
}

fn move_unit(id: u32, to: Vec2) -> BTreeMap<u32, [Vec<Command>; 2]> {
    let mut confirmed = BTreeMap::new();
    // a lone unit stops MOVE_SPACING left of the point (its group grid)
    confirmed.insert(0, [vec![Command::Move { units: vec![id], x: (to.x + MOVE_SPACING) as i32, y: to.y as i32 }], vec![]]);
    confirmed
}

#[test]
fn the_grid_has_the_maps_trees() {
    // (without its lairs and landmarks, whose props block the ground too),
    // the trees and the fences
    let map = Map { lairs: vec![], landmarks: vec![], ..DEFAULT_MAP.clone() };
    let world = new_world_on(&map, 3);
    assert_eq!((world.grid.w, world.grid.h), (GRID_W, GRID_H));
    for (row, line) in map.tiles.iter().enumerate() {
        for (col, tile) in line.chars().enumerate() {
            let center = vec2((col as f32 + 0.5) * TILE, (row as f32 + 0.5) * TILE);
            if center.y < WORLD_H {
                assert_eq!(blocked_at(&world, center), tile == 'T' || tile == 'F', "tile ({col}, {row}) is '{tile}'");
            }
        }
    }
}

// ---- the king's forest ----

// where a map's lairs' monsters and props stand, world space
fn lair_spots<T: Copy>(lairs: &[Lair], of: impl Fn(&Lair) -> &[(T, Vec2)]) -> Vec<(T, Vec2)> {
    lairs.iter().flat_map(|lair| of(lair).iter().map(|(kind, offset)| (*kind, lair.pos + *offset)).collect::<Vec<_>>()).collect()
}

// the cells reachable from a point, stepping to the sides (not diagonally)
fn reachable(world: &World, from: Vec2) -> Vec<bool> {
    let mut seen = vec![false; GRID_W * GRID_H];
    let mut todo = vec![((from.x / CELL) as usize, (from.y / CELL) as usize)];
    while let Some((cx, cy)) = todo.pop() {
        let open = cx < GRID_W && cy < GRID_H && !world.grid.blocked[cy * GRID_W + cx] && !seen[cy * GRID_W + cx];
        if open {
            seen[cy * GRID_W + cx] = true;
            todo.extend([(cx + 1, cy), (cx.wrapping_sub(1), cy), (cx, cy + 1), (cx, cy.wrapping_sub(1))]);
        }
    }
    seen
}

fn cell_of(pos: Vec2) -> usize {
    (pos.y / CELL) as usize * GRID_W + (pos.x / CELL) as usize
}

// the map's monsters are there from the start, theirs alone, on open ground,
// and stay put
#[test]
fn monsters_stand_at_their_lairs() {
    for map in MAPS.iter() {
        let mut world = new_game_on(map, 4);
        // the lairs' monsters, then the map's boss in its lair
        let mut expected = lair_spots(&map.lairs, |lair| &lair.monsters);
        assert!(!expected.is_empty(), "{} has no monsters", map.name);
        let boss = map.boss.clone().unwrap_or_else(|| panic!("{} has no boss", map.name));
        expected.push((boss.kind, map.lairs[boss.lair].pos + boss.offset));
        let monsters = |world: &World| -> Vec<(UnitKind, Vec2)> {
            world.units.iter().filter(|unit| unit.owner == MONSTERS).map(|unit| (unit.kind, unit.pos)).collect()
        };
        assert_eq!(monsters(&world), expected, "{}", map.name);
        for (kind, pos) in &expected {
            assert!(!blocked_at(&world, *pos), "{}: the {kind:?} at {pos:?} stands in a tree, a fence or a lair's prop", map.name);
        }
        let mut ids: Vec<u32> = world.units.iter().map(|unit| unit.id).collect();
        ids.dedup();
        assert_eq!(ids, (0..world.next_id).collect::<Vec<u32>>(), "{}: units share ids, or the next one is taken", map.name);
        run_turns(&mut world, BTreeMap::new(), 50);
        assert_eq!(monsters(&world), expected, "{}: monsters wandered off", map.name);
    }
}

// The stuck Troll (a playtest): set on a pawn it can't reach (walled in
// by trees), it still turns on the warrior hitting it, and fights back.
#[test]
fn a_monster_fights_back_at_whoever_hits_it_while_its_foe_is_out_of_reach() {
    let pocket = vec2(27.5, 18.5) * TILE;
    let troll = pocket + vec2(-170.0, 0.0);
    let mut world = world_with(&POCKET_GROUND, &[
        (MONSTERS, UnitKind::Troll, troll),
        (0, UnitKind::Pawn, pocket),
        (0, UnitKind::Warrior, troll + vec2(-250.0, 160.0)),
    ]);
    // the pawn (nearer) wakes the Troll and is its foe; then the warrior
    // comes at it from the south-west
    run_turns(&mut world, BTreeMap::new(), 5);
    assert_eq!(world.units[0].foe, Some(1), "the Troll didn't set on the walled-in pawn");
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::Attack { units: vec![2], target: 0 }], vec![]]);
    run_turns(&mut world, confirmed, 60);
    let warrior = world.units.iter().find(|unit| unit.id == 2);
    assert!(warrior.is_none_or(|unit| unit.wounds > 0), "the Troll never fought back at the warrior hitting it");
    assert!(world.units[0].wounds > 0, "the warrior never hit the Troll");
}

// Winter's Edge's boss: the Troll, in the heart of the forest (lair 1),
// the one boss, staying home: no raid brings it, so it never raids
#[test]
fn the_troll_waits_in_the_heart_of_the_forest() {
    let world = new_world_on(&DEFAULT_MAP, 4);
    let bosses: Vec<&Unit> = world.units.iter().filter(|unit| unit.boss).collect();
    assert_eq!(bosses.len(), 1);
    let troll = bosses[0];
    assert_eq!(troll.kind, UnitKind::Troll);
    assert_eq!(troll.owner, MONSTERS);
    assert_eq!(troll.lair, 1);
    assert_eq!(troll.post, troll.pos);
    assert_eq!(troll.raiding, None);
    assert!((troll.pos - DEFAULT_MAP.lairs[1].pos).length() < 200.0, "the Troll stands outside the heart at {:?}", troll.pos);
    assert!(world.units.iter().filter(|unit| !unit.boss).all(|unit| unit.kind != UnitKind::Troll), "a Troll that isn't the boss");
    assert!(DEFAULT_MAP.raids.iter().all(|raid| !raid.boss), "a raid brings the Troll");
    assert_eq!(DEFAULT_MAP.objective, Objective::ClearAll);
}

// The Outer Gates' boss: the Minotaur, in the den (lair 2), until the last
// night's raid, which always comes, brings it. The map is won by
// surviving.
#[test]
fn the_minotaur_waits_in_its_den_until_the_last_night() {
    let world = new_game_on(&OUTER_GATES, 4);
    let bosses: Vec<&Unit> = world.units.iter().filter(|unit| unit.boss).collect();
    assert_eq!(bosses.len(), 1);
    let minotaur = bosses[0];
    assert_eq!((minotaur.kind, minotaur.owner, minotaur.lair), (UnitKind::Minotaur, MONSTERS, 2));
    assert_eq!(minotaur.post, minotaur.pos);
    assert_eq!(minotaur.raiding, None);
    assert!((minotaur.pos - OUTER_GATES.lairs[2].pos).length() < 200.0, "the Minotaur stands outside its den at {:?}", minotaur.pos);
    assert_eq!(OUTER_GATES.objective, Objective::Survive(3));
    let last = NIGHTS.len() - 1;
    let bringing: Vec<&Raid> = OUTER_GATES.raids.iter().filter(|raid| raid.boss).collect();
    assert_eq!(bringing.len(), 1, "one raid brings the Minotaur");
    assert_eq!((bringing[0].night, bringing[0].lair, bringing[0].always), (last, 2, true));
}

// a lean town is still raided every night, from every lair a raid that
// always comes names, and the last night's brings the Minotaur
#[test]
fn a_lean_town_is_still_raided_every_night() {
    for (night, times) in NIGHTS.iter().enumerate() {
        let mut world = new_game_on(&OUTER_GATES, 6);
        world.ticks = times.from - 1;
        let monsters = world.units.iter().filter(|unit| unit.owner == MONSTERS).count();
        run_turns(&mut world, BTreeMap::new(), 1);
        assert_eq!(world.greed, [0, 0], "night {night}: someone's greedy");
        for (i, raid) in OUTER_GATES.raids.iter().enumerate() {
            let came = world.raided.iter().any(|sent| sent.row == i);
            assert_eq!(came, raid.night == night && raid.always, "night {night}, raid {i}");
        }
        let raiders = world.units.iter().filter(|unit| unit.raiding.is_some()).count();
        let expected: u32 = OUTER_GATES.raids.iter().filter(|raid| raid.night == night && raid.always).map(|raid| raid.count + raid.boss as u32).sum();
        assert!(expected > 0, "night {night}: no raid always comes");
        assert_eq!(raiders as u32, expected, "night {night}: the wrong number raiding");
        assert_eq!(world.units.iter().filter(|unit| unit.owner == MONSTERS).count() as u32, monsters as u32 + expected - (night == NIGHTS.len() - 1) as u32);
        let minotaur = world.units.iter().find(|unit| unit.boss).unwrap();
        assert_eq!(minotaur.raiding.is_some(), night == NIGHTS.len() - 1, "night {night}: the Minotaur");
    }
}

// The Outer Gates' monastery: in the very middle of the town, blocking the
// ground like a lair's hut, and only scenery: no building in the sim, so
// it's no one's, and nothing raids or defends it. Winter's Edge has none.
#[test]
fn the_towns_monastery_stands_in_its_middle() {
    assert!(DEFAULT_MAP.landmarks.iter().all(|(kind, _)| *kind != LairPropKind::Monastery));
    assert_eq!(OUTER_GATES.landmarks.len(), 1);
    let (kind, pos) = OUTER_GATES.landmarks[0];
    assert_eq!(kind, LairPropKind::Monastery);
    assert!((pos.x - WORLD_W / 2.0).abs() < 1.0 && (pos.y - WORLD_H / 2.0).abs() < 2.0 * TILE, "the monastery isn't in the middle: {pos:?}");
    let world = new_game_on(&OUTER_GATES, 4);
    let block = LAIR_PROP_INFO[kind as usize].block;
    assert!(block.w > 0.0 && block.h > 0.0);
    for corner in [vec2(block.x + 4.0, block.y + 4.0), vec2(block.right() - 4.0, block.bottom() - 4.0)] {
        assert!(blocked_at(&world, pos + corner), "the monastery's ground at {:?} is open", pos + corner);
    }
    assert!(!blocked_at(&world, pos + vec2(0.0, 2.0 * CELL)), "the ground in front of the monastery is blocked");
    assert!(world.buildings.is_empty(), "the monastery is a building in the sim");
    // and with nothing to take or defend, a lean town's raid ignores it
    let mut world = new_game_on(&OUTER_GATES, 6);
    world.ticks = NIGHTS[0].from - 1;
    run_turns(&mut world, BTreeMap::new(), 120);
    assert!(world.buildings.is_empty() && world.ruins.is_empty());
}

// Winter's Edge has three homesteads the monsters overran: each a fence
// around its rubble, broken open in one place, with a scorched floor, a
// skull and a bone. The fence and the rubble block the ground (they're only
// scenery: no building in the sim); the floor, the skull, the bone and the
// way in through the gap don't
#[test]
fn winters_edge_has_three_overrun_homesteads() {
    let world = new_game_on(&DEFAULT_MAP, 4);
    let rubble: Vec<Vec2> = DEFAULT_MAP.landmarks.iter().filter(|(kind, _)| *kind == LairPropKind::Rubble).map(|(_, pos)| *pos).collect();
    assert_eq!(rubble.len(), 3, "Winter's Edge's overrun homesteads");
    let tile = |col: i32, row: i32| DEFAULT_MAP.tiles[row as usize].as_bytes()[col as usize];
    for pos in rubble {
        let (col, row) = ((pos.x / TILE) as i32, (pos.y / TILE) as i32);
        // its yard is open, and fenced all round but for one gap
        assert_eq!(tile(col, row), b'.', "the rubble at {pos:?} stands on a fence or a tree");
        let mut ring = vec![];
        for dy in -2..=1 {
            for dx in -2..=1 {
                if dy == -2 || dy == 1 || dx == -2 || dx == 1 {
                    ring.push(tile(col + dx, row + dy));
                }
            }
        }
        let gaps = ring.iter().filter(|tile| **tile == b'.').count();
        assert_eq!(gaps, 1, "the fence round the rubble at {pos:?} has {gaps} gaps: {:?}", String::from_utf8_lossy(&ring));
        // the rubble blocks its ground, in the middle of the yard
        assert!(blocked_at(&world, pos - vec2(0.0, 8.0)), "the rubble at {pos:?} doesn't block");
        // and the floor, the skull and the bone round it don't
        for (kind, at) in DEFAULT_MAP.landmarks.iter().filter(|(kind, at)| *kind != LairPropKind::Rubble && at.distance(pos) < 2.0 * TILE) {
            let block = LAIR_PROP_INFO[*kind as usize].block;
            assert!(block.w == 0.0 && block.h == 0.0, "a homestead's {kind:?} blocks");
            assert!(!blocked_at(&world, *at - vec2(0.0, 4.0)) || *kind == LairPropKind::Scorch, "the ground under a homestead's {kind:?} at {at:?} is blocked");
        }
    }
    assert!(world.buildings.is_empty(), "a homestead is a building in the sim");
}

// the town's fence blocks walking and building like the trees, but for
// its gates
#[test]
fn the_towns_fence_blocks_the_ground_but_for_its_gates() {
    let world = new_world_on(&OUTER_GATES, 4);
    let mut fences = 0;
    for (row, line) in OUTER_GATES.tiles.iter().enumerate() {
        for (col, tile) in line.chars().enumerate() {
            let at = vec2(col as f32 + 0.5, row as f32 + 0.5) * TILE;
            if tile == 'F' {
                fences += 1;
                assert!(blocked_at(&world, at), "the fence at row {row}, column {col} lets units through");
            }
        }
    }
    assert!(fences > 100, "the town has no fence");
    for gate in &OUTER_GATES.entrances {
        for corner in [vec2(-1.0, -1.0), vec2(1.0, -1.0), vec2(-1.0, 1.0), vec2(1.0, 1.0)] {
            assert!(!blocked_at(&world, *gate + corner * 0.5 * CELL), "the gate at {gate:?} is shut");
        }
    }
}

#[test]
fn a_lairs_huts_cave_and_dead_tree_block_the_ground() {
    for map in MAPS.iter() {
        let world = new_world_on(map, 4);
        for (kind, pos) in lair_spots(&map.lairs, |lair| &lair.props) {
            let blocks = matches!(
                kind,
                LairPropKind::GoblinHut | LairPropKind::Cave | LairPropKind::DeadTree | LairPropKind::GnomeHut | LairPropKind::GnomeTower
            );
            assert_eq!(blocked_at(&world, pos - vec2(0.0, 8.0)), blocks, "{}: the {kind:?} at {pos:?}", map.name);
        }
    }
}

// The forest keeps clear of the ground the rival builds on, wherever it
// starts: every Build step of its script, from every spawn spot, however far
// the start spreads (world-reset.sh's 100 px each way). A player starts at
// the same spots, so it keeps the same room for them.
#[test]
fn the_forest_leaves_every_start_room_for_the_rivals_base() {
    for (map, spawn) in MAPS.iter().flat_map(|map| map.spawns.iter().map(move |spawn| (map, spawn))) {
        let world = new_world_on(map, 4);
        for spread in (0..11 * 11).map(|i| vec2((i % 11) as f32 * 20.0 - 100.0, (i / 11) as f32 * 20.0 - 100.0)) {
            let start = *spawn + spread;
            let flip = vec2(if start.x > WORLD_W / 2.0 { -1.0 } else { 1.0 }, if start.y > WORLD_H / 2.0 { -1.0 } else { 1.0 });
            for step in &map.rival_script {
                if let RivalOrder::Build(kind, offset) = step.order {
                    let at = start + offset * flip + BUILDING_INFO[kind as usize].clearance.point();
                    let size = BUILDING_INFO[kind as usize].clearance.size();
                    let clear = ((at.y / CELL) as usize..((at.y + size.y) / CELL).ceil() as usize)
                        .all(|cy| ((at.x / CELL) as usize..((at.x + size.x) / CELL).ceil() as usize).all(|cx| !world.grid.blocked[cy * GRID_W + cx]));
                    assert!(clear, "{}, started at {start:?}: the rival's {kind:?} has something in its way", map.name);
                }
            }
        }
    }
}

// The rival's base is out of its guard's reach of every lair (its
// buildings' clearance, from every start), so its warriors (rival-orders.sh)
// only set on monsters that come to it, never on a lair minding its own.
#[test]
fn the_rivals_base_is_out_of_guard_range_of_the_lairs() {
    for (map, spawn) in MAPS.iter().flat_map(|map| map.spawns.iter().map(move |spawn| (map, spawn))) {
        let monsters = lair_spots(&map.lairs, |lair| &lair.monsters);
        for spread in (0..11 * 11).map(|i| vec2((i % 11) as f32 * 20.0 - 100.0, (i / 11) as f32 * 20.0 - 100.0)) {
            let start = *spawn + spread;
            let flip = vec2(if start.x > WORLD_W / 2.0 { -1.0 } else { 1.0 }, if start.y > WORLD_H / 2.0 { -1.0 } else { 1.0 });
            for step in &map.rival_script {
                if let RivalOrder::Build(kind, offset) = step.order {
                    let at = start + offset * flip;
                    let clearance = BUILDING_INFO[kind as usize].clearance;
                    let rect = Rect::new(at.x + clearance.x, at.y + clearance.y, clearance.w, clearance.h);
                    for (_, pos) in monsters.iter() {
                        let near = vec2(pos.x.clamp(rect.x, rect.right()), pos.y.clamp(rect.y, rect.bottom()));
                        let dist = (*pos - near).length();
                        assert!(dist > RIVAL_GUARD_RADIUS, "{}, started at {start:?}: the rival's {kind:?} is {dist} from a lair's monster at {pos:?}", map.name);
                    }
                }
            }
        }
    }
}

// every lair can be walked to from every spawn spot, but only through the
// map's entrances (Winter's Edge's forest's, The Outer Gates' town's gates)
#[test]
fn the_maps_entrances_are_the_only_ways_in() {
    for map in MAPS.iter() {
        let mut world = new_world_on(map, 4);
        let monsters = lair_spots(&map.lairs, |lair| &lair.monsters);
        for spawn in &map.spawns {
            let open = reachable(&world, *spawn);
            assert!(monsters.iter().all(|(_, pos)| open[cell_of(*pos)]), "{}: a lair can't be reached from {spawn:?}", map.name);
            assert!(map.entrances.iter().all(|pos| open[cell_of(*pos)]), "{}: an entrance can't be reached from {spawn:?}", map.name);
        }
        // each entrance is a gap of 2 tiles: closed off, the lairs are shut away
        for entrance in &map.entrances {
            for i in 0..16 {
                world.grid.blocked[cell_of(*entrance + vec2((i % 4) as f32 - 1.5, (i / 4) as f32 - 1.5) * CELL)] = true;
            }
        }
        for spawn in &map.spawns {
            let open = reachable(&world, *spawn);
            assert!(monsters.iter().all(|(_, pos)| !open[cell_of(*pos)]), "{}: there's another way to the lairs from {spawn:?}", map.name);
        }
    }
}

#[test]
fn a_hall_isnt_built_off_the_worlds_edge() {
    let mut world = rival_hall_world(5);
    // no trees, so only the world's edge is in the way
    world.grid.blocked.iter_mut().for_each(|cell| *cell = false);
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(60, 1200, &[0])], vec![]]);
    run_turns(&mut world, confirmed, 1);
    assert!(world.buildings.iter().all(|building| building.owner != 0), "a hall was built hanging off the world's edge");
}

#[test]
fn a_pawn_sent_into_the_trees_stops_at_their_edge() {
    for seed in 0..8 {
        let mut world = rival_hall_world(seed);
        // the world's top-left corner is deep in the trees
        run_turns_watching(&mut world, move_unit(0, vec2(10.0, 10.0)), 200, |world| {
            assert!(!blocked_at(world, world.units[0].pos), "seed {seed}: the pawn walked into the trees at {:?}", world.units[0].pos);
        });
        let unit = &world.units[0];
        assert_eq!(unit.pos, unit.target, "seed {seed}: the pawn didn't arrive");
        assert!(unit.pos.x < 6.0 * TILE && unit.pos.y < 6.0 * TILE, "seed {seed}: stopped at {:?}, not near the corner", unit.pos);
    }
}

#[test]
fn a_pawn_walks_around_a_hall_never_under_it() {
    let mut world = rival_hall_world(5);
    // a hall in the middle, and the pawn sent from one side of it to the other
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(1600, 1250, &[0])], vec![]]);
    run_turns(&mut world, confirmed, 1);
    let hall = footprint(world.buildings.iter().find(|building| building.owner == 0).expect("the hall wasn't built"));
    run_turns(&mut world, move_unit(0, vec2(1350.0, 1200.0)), 200);
    assert_eq!(world.units[0].pos, vec2(1350.0, 1200.0));
    run_turns_watching(&mut world, move_unit(0, vec2(1850.0, 1200.0)), 60, |world| {
        assert!(!hall.contains(world.units[0].pos), "the pawn walked under the hall at {:?}", world.units[0].pos);
    });
    assert_eq!(world.units[0].pos, vec2(1850.0, 1200.0), "the pawn didn't get around the hall");
}

#[test]
fn a_path_across_open_ground_is_a_straight_line() {
    let mut world = rival_hall_world(5);
    run_turns(&mut world, move_unit(0, vec2(1600.0, 1200.0)), 200);
    run_turns(&mut world, move_unit(0, vec2(2100.0, 1500.0)), 1);
    assert!(world.units[0].path.is_empty(), "waypoints across open ground: {:?}", world.units[0].path);
}

#[test]
fn a_new_hall_in_the_way_reroutes_walking_units() {
    let mut world = new_world(5);
    run_turns(&mut world, move_unit(0, vec2(1200.0, 1200.0)), 200);
    // the pawn sets off east, then player 1 puts a hall up in its way
    let mut confirmed = move_unit(0, vec2(2000.0, 1200.0));
    confirmed.insert(1, [vec![], vec![place(1700, 1250, &[1])]]);
    run_turns(&mut world, confirmed, 2);
    assert!(world.units[0].running, "the pawn should be on its way when the hall goes up");
    let hall = footprint(world.buildings.iter().find(|building| building.owner == 1).expect("the hall wasn't placed"));
    run_turns_watching(&mut world, BTreeMap::new(), 60, |world| {
        assert!(!hall.contains(world.units[0].pos), "the pawn walked under the new hall at {:?}", world.units[0].pos);
    });
    assert_eq!(world.units[0].pos, vec2(2000.0, 1200.0), "the pawn didn't get around the new hall");
}

// not on trees, nor on a unit other than its builders: here a second pawn,
// and one of the rival's, neither of them sent to build it
#[test]
fn a_hall_isnt_built_on_trees_or_on_a_unit() {
    let mut world = rival_hall_world(5);
    let other = vec2(1400.0, 1700.0);
    world.units.push(Unit { id: world.next_id, owner: 0, pos: other, target: other, ..NEW_PAWN });
    world.next_id += 1;
    let rivals = vec2(2200.0, 1700.0);
    let rival_id = world.next_id;
    world.units.push(Unit { id: rival_id, owner: 1, pos: rivals, target: rivals, ..NEW_PAWN });
    world.next_id += 1;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![
        // in the trees along the top edge
        place(1600, 150, &[0]),
        // on the second pawn, built by the first
        place(other.x as i32, other.y as i32 + 20, &[0]),
        // on the rival's pawn (the rival's own pawn can't build it)
        place(rivals.x as i32, rivals.y as i32 + 20, &[0, rival_id]),
    ], vec![]]);
    run_turns(&mut world, confirmed, 1);
    assert!(world.buildings.iter().all(|building| building.owner != 0), "a hall was built on trees or a unit");
    assert_eq!(world.gold[0], START_GOLD);
}

// a hall can go right where its builder stands: the pawn walks out of the
// footprint and builds it
#[test]
fn a_hall_goes_on_the_pawn_building_it() {
    let mut world = rival_hall_world(5);
    let pawn = world.units[0].pos;
    run_turns(&mut world, orders(vec![place(pawn.x as i32, pawn.y as i32 + 20, &[0])]), 1);
    let hall = world.buildings.iter().find(|building| building.owner == 0).expect("the hall wasn't placed on its builder");
    assert_eq!(world.gold[0], START_GOLD - HALL_COST);
    let (hall, id) = (footprint(hall), hall.id);
    assert!(hall.contains(pawn), "the pawn didn't start under the hall");
    run_turns(&mut world, BTreeMap::new(), 20);
    assert!(!hall.contains(world.units[0].pos), "the pawn stayed under its hall at {:?}", world.units[0].pos);
    run_turns(&mut world, BTreeMap::new(), HALL_BUILD_TICKS / TICKS_PER_TURN + 1);
    let built = world.buildings.iter().find(|building| building.id == id).unwrap().built;
    assert_eq!(built, HALL_BUILD_TICKS, "the pawn didn't build its hall");
}

// a hall put up with its pawn deep under it (no open cell next to it): the
// pawn walks out and builds it from outside
#[test]
fn a_pawn_deep_under_its_hall_walks_out() {
    let mut world = rival_hall_world(5);
    let pawn = world.units[0].pos;
    run_turns(&mut world, orders(vec![place(pawn.x as i32, pawn.y as i32 + 60, &[0])]), 1);
    let hall = world.buildings.iter().find(|building| building.owner == 0).expect("the hall wasn't placed on its builder");
    let (rect, id) = (footprint(hall), hall.id);
    assert!(blocked_at(&world, pawn + vec2(0.0, CELL)), "the pawn should be deep under the hall");
    run_turns(&mut world, BTreeMap::new(), 20);
    assert!(!rect.contains(world.units[0].pos), "the pawn stayed under its hall at {:?}", world.units[0].pos);
    assert!(!blocked_at(&world, world.units[0].pos), "the pawn is on a blocked cell at {:?}", world.units[0].pos);
    run_turns(&mut world, BTreeMap::new(), HALL_BUILD_TICKS / TICKS_PER_TURN + 10);
    let built = world.buildings.iter().find(|building| building.id == id).unwrap().built;
    assert_eq!(built, HALL_BUILD_TICKS, "the pawn didn't build its hall");
    assert!(!rect.contains(world.units[0].pos), "the pawn built from under its hall");
}

#[test]
fn a_new_pawn_never_appears_under_a_hall() {
    let mut world = rival_hall_world(5);
    // a finished hall, then another going up just below it, where the first
    // one's pawns would step out
    let first = finished_hall(&mut world, 0, vec2(1200.0, 1000.0));
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![place(1200, 1152, &[0])], vec![]]);
    confirmed.insert(1, [vec![Command::TrainPawn { hall: first }], vec![]]);
    run_turns(&mut world, confirmed, 60);
    let halls: Vec<&Building> = world.buildings.iter().filter(|building| building.owner == 0).collect();
    assert_eq!(halls.len(), 2, "both halls should be built");
    let pawn = world.units.last().unwrap();
    assert_eq!(world.units.len(), 2, "the pawn wasn't trained");
    assert!(!blocked_at(&world, pawn.pos), "the new pawn is on a blocked cell at {:?}", pawn.pos);
    assert!(halls.iter().all(|hall| !footprint(hall).contains(pawn.pos)), "the new pawn is under a hall at {:?}", pawn.pos);
}

#[test]
fn paths_are_the_same_on_every_machine() {
    let mut a = new_world(11);
    let mut b = new_world(11);
    let mut confirmed = a_match(&a);
    // and orders into the trees, and across the map
    confirmed.insert(20, [
        vec![Command::Move { units: vec![0], x: 5, y: 5 }],
        vec![Command::Move { units: vec![1], x: 3190, y: 2390 }],
    ]);
    let mut sums = vec![];
    run_turns_watching(&mut a, confirmed.clone(), 320, |world| sums.push(checksum_of(world)));
    let mut i = 0;
    run_turns_watching(&mut b, confirmed, 320, |world| {
        assert_eq!(checksum_of(world), sums[i], "the worlds differ after tick {i}");
        i += 1;
    });
}

#[test]
fn the_checksum_covers_unit_positions() {
    let before = checksum_of(&rival_hall_world(5));
    let mut moved = rival_hall_world(5);
    moved.units[0].pos.x += 1.0;
    assert_ne!(checksum_of(&moved), before, "a unit's position isn't in the checksum");
    let mut sent = rival_hall_world(5);
    sent.units[0].target.y += 1.0;
    assert_ne!(checksum_of(&sent), before, "a unit's target isn't in the checksum");
}

#[test]
fn the_checksum_covers_paths() {
    let mut world = rival_hall_world(5);
    run_turns(&mut world, move_unit(0, vec2(10.0, 10.0)), 1);
    let before = checksum_of(&world);
    world.units[0].path.push(vec2(1.0, 2.0));
    assert_ne!(checksum_of(&world), before, "a unit's path isn't in the checksum");
}

#[test]
fn a_turn_message_is_what_the_server_expects() {
    let commands = vec![Command::Move { units: vec![0, 4], x: 740, y: 300 }];
    let mut next_send: u32 = 7;
    ` ./net-turn-msg.sh ${v}msg_ `
    assert_eq!(
        turn_msg,
        r#"{"type":"cmds","turn":7,"cmds":[{"op":"move","units":[0,4],"x":740,"y":300}]}"#
    );
    assert_eq!(next_send, 8);
}

#[test]
fn server_messages_start_confirm_turns_and_end() {
    let mut confirmed: BTreeMap<u32, [Vec<Command>; 2]> = BTreeMap::new();
    let mut started: Option<(usize, i64)> = None;
    let mut end_reason: Option<String> = None;
    let messages = [
        r#"{"type":"start","player":1,"seed":99}"#,
        // player 1 sent nothing (null); an unknown command is skipped
        r#"{"type":"turn","turn":3,"all":[[{"op":"place_building","kind":"main_hall","x":5,"y":6,"pawns":[0]},{"op":"dance"}],null]}"#,
        r#"not json"#,
        r#"{"type":"end","reason":"player 0 left"}"#,
    ];
    for message in messages {
        let text = Some(message.to_string());
        ` ./net-recv.sh ${v}recv_ `
    }
    assert_eq!(started, Some((1, 99)));
    assert_eq!(confirmed.get(&3), Some(&[vec![place(5, 6, &[0])], vec![]]));
    assert_eq!(end_reason, Some("player 0 left".to_string()));
}

// ---- units take up space ----

// open ground with a wall of trees across row 20, but for a 2-tile gap in
// its middle, like the forest's entrances
const WALL_ROWS: [&str; 48] = {
    let mut rows = OPEN_ROWS;
    rows[20] = "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT..TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT";
    rows
};
static WALL_GROUND: std::sync::LazyLock<Map> =
    std::sync::LazyLock::new(|| Map { tiles: WALL_ROWS.iter().map(|row| row.to_string()).collect(), ..OPEN_GROUND.clone() });

// open ground with a pocket in it: one open tile (column 27, row 18)
// walled in by trees, which no one can walk into or out of
const POCKET_ROWS: [&str; 48] = {
    let mut rows = OPEN_ROWS;
    rows[17] = "TT........................TTT.................................TT";
    rows[18] = "TT........................T.T.................................TT";
    rows[19] = "TT........................TTT.................................TT";
    rows
};
static POCKET_GROUND: std::sync::LazyLock<Map> =
    std::sync::LazyLock::new(|| Map { tiles: POCKET_ROWS.iter().map(|row| row.to_string()).collect(), ..OPEN_GROUND.clone() });

// a world on map with only these units, ids from 0
fn world_with(map: &Map, units: &[(usize, UnitKind, Vec2)]) -> World {
    let mut world = new_world_on(map, 3);
    world.units.clear();
    for (i, (owner, kind, pos)) in units.iter().enumerate() {
        // a monster stands at its post, as world-reset.sh puts it
        world.units.push(Unit { id: i as u32, owner: *owner, kind: *kind, pos: *pos, target: *pos, post: *pos, ..NEW_PAWN });
    }
    world.next_id = units.len() as u32;
    world
}

fn group_move(units: Vec<u32>, x: i32, y: i32) -> BTreeMap<u32, [Vec<Command>; 2]> {
    let mut confirmed = BTreeMap::new();
    confirmed.insert(0, [vec![Command::Move { units, x, y }], vec![]]);
    confirmed
}

#[test]
fn a_path_goes_around_a_standing_monster() {
    // the bear stands right on the warrior's straight line. The warrior's
    // path goes around it, never into it, so close that even walking under
    // a Move order it wakes the bear (the lair's alert radius, halved)
    let bear = vec2(1600.0, 1200.0);
    let mut world = world_with(&OPEN_GROUND, &[
        (0, UnitKind::Warrior, vec2(1200.0, 1200.0)),
        (MONSTERS, UnitKind::Bear, bear),
    ]);
    let mut closest = f32::MAX;
    let mut detour: f32 = 0.0;
    let mut woke = false;
    run_turns_watching(&mut world, group_move(vec![0], 2000 + MOVE_SPACING as i32, 1200), 30, |world| {
        let bear_now = world.units.iter().find(|unit| unit.owner == MONSTERS).unwrap();
        woke = woke || bear_now.foe.is_some();
        if !woke {
            closest = closest.min(world.units[0].pos.distance(bear));
            detour = detour.max((world.units[0].pos.y - 1200.0).abs());
        }
    });
    assert!(woke, "walking past at arm's length didn't wake the bear");
    assert!(detour > UNIT_RADIUS, "the warrior's path didn't go around the bear (it strayed {detour} from the line)");
    assert!(closest > 2.0 * UNIT_RADIUS - 0.01, "came within {closest} of the bear");
}

#[test]
fn a_group_squeezes_through_a_two_tile_gap() {
    // six units bunched together, jostling through the gap: they all get
    // through, never pushed into the trees, and come to rest
    let y = 16.0 * TILE;
    let at = |i: usize| vec2(1990.0 + 12.0 * (i % 3) as f32, y + 12.0 * (i / 3) as f32);
    let mut world = world_with(&WALL_GROUND, &[
        (0, UnitKind::Warrior, at(0)),
        (0, UnitKind::Warrior, at(1)),
        (0, UnitKind::Warrior, at(2)),
        (0, UnitKind::Pawn, at(3)),
        (1, UnitKind::Pawn, at(4)),
        (1, UnitKind::Pawn, at(5)),
    ]);
    let mut confirmed = group_move((0..4).collect(), 2048, 26 * TILE as i32);
    confirmed.get_mut(&0).unwrap()[1] = vec![Command::Move { units: vec![4, 5], x: 2048, y: 26 * TILE as i32 + 96 }];
    let mut in_trees = vec![];
    run_turns_watching(&mut world, confirmed, 60, |world| {
        for unit in world.units.iter() {
            if world.grid.blocked[(unit.pos.y / CELL) as usize * GRID_W + (unit.pos.x / CELL) as usize] {
                in_trees.push(unit.id);
            }
        }
    });
    assert!(in_trees.is_empty(), "pushed into the trees: {in_trees:?}");
    for unit in world.units.iter() {
        assert!(unit.pos.y > 21.0 * TILE, "unit {} is stuck at {}", unit.id, unit.pos);
        assert!(!unit.running, "unit {} hasn't come to rest", unit.id);
    }
}

#[test]
fn units_taking_up_space_is_lockstep() {
    // both players' groups cross through each other and by a goblin, two
    // of them starting on the same spot
    let start = |seed| {
        let mut world = world_with(&OPEN_GROUND, &[
            (0, UnitKind::Warrior, vec2(1200.0, 1000.0)),
            (0, UnitKind::Pawn, vec2(1210.0, 1040.0)),
            (0, UnitKind::Pawn, vec2(1210.0, 1040.0)),
            (1, UnitKind::Warrior, vec2(2000.0, 1010.0)),
            (1, UnitKind::Pawn, vec2(2010.0, 1050.0)),
            (MONSTERS, UnitKind::TorchGoblin, vec2(1600.0, 1030.0)),
        ]);
        world.rng = seed;
        let mut confirmed = BTreeMap::new();
        confirmed.insert(0, [
            vec![Command::Move { units: vec![0, 1, 2], x: 2000, y: 1000 }],
            vec![Command::Move { units: vec![3, 4], x: 1200, y: 1040 }],
        ]);
        (world, confirmed)
    };
    let (mut a, confirmed_a) = start(5);
    let (mut b, confirmed_b) = start(5);
    let mut seen_a: Vec<Vec<Vec2>> = vec![];
    let mut seen_b: Vec<Vec<Vec2>> = vec![];
    run_turns_watching(&mut a, confirmed_a, 40, |world| seen_a.push(world.units.iter().map(|unit| unit.pos).collect()));
    run_turns_watching(&mut b, confirmed_b, 40, |world| seen_b.push(world.units.iter().map(|unit| unit.pos).collect()));
    assert!(seen_a == seen_b);
    assert_eq!(checksum_of(&a), checksum_of(&b));
}

// an Attack order sets this player's warriors on a monster, and sends its
// pawns walking there; not the other player's units, and nothing for a
// target that isn't a monster
#[test]
fn an_attack_sets_only_your_warriors_on_a_monster() {
    let goblin = vec2(1600.0, 1200.0);
    let start = || world_with(&OPEN_GROUND, &[
        (0, UnitKind::Warrior, vec2(1400.0, 1200.0)),
        (0, UnitKind::Pawn, vec2(1400.0, 1300.0)),
        (1, UnitKind::Warrior, vec2(1400.0, 1100.0)),
        (MONSTERS, UnitKind::TorchGoblin, goblin),
    ]);
    let attack = |target| orders(vec![Command::Attack { units: vec![0, 1, 2], target }]);
    let mut world = start();
    run_turns(&mut world, attack(3), 1);
    assert_eq!(world.units[0].foe, Some(3), "the warrior wasn't set on the goblin");
    assert!(!world.units[0].marching);
    assert_eq!((world.units[1].foe, world.units[1].marching), (None, true), "the pawn should walk there, not fight");
    assert!(world.units[1].target.distance(goblin) < UNIT_RADIUS * 3.0, "the pawn isn't headed for the goblin");
    assert_eq!(world.units[2].foe, None, "player 0 ordered player 1's warrior");
    // a target that isn't a monster: nothing
    for target in [2, 1, 99] {
        let mut world = start();
        run_turns(&mut world, attack(target), 1);
        assert!(world.units.iter().filter(|unit| unit.owner != MONSTERS).all(|unit| unit.foe.is_none()), "an attack on unit {target} set someone on it");
    }
    // a Move ends the fight
    let mut world = start();
    let mut confirmed = attack(3);
    confirmed.insert(2, [vec![Command::Move { units: vec![0], x: 1000, y: 1200 }], vec![]]);
    run_turns(&mut world, confirmed, 3);
    assert_eq!((world.units[0].foe, world.units[0].marching), (None, true), "a Move didn't end the warrior's fight");
}

// a fight on the default map: three warriors sent into the goblins' camp, by
// its entrance from the west, clear it, the same way on every machine
#[test]
fn three_warriors_clear_the_goblins_camp() {
    let camp = DEFAULT_MAP.lairs[0].pos;
    let goblins = DEFAULT_MAP.lairs[0].monsters.len() as u32;
    let start = || {
        let mut world = new_world_on(&DEFAULT_MAP, 7);
        let id = world.next_id;
        for i in 0..3 {
            let at = camp + vec2(-200.0, 120.0 + 40.0 * i as f32);
            world.units.push(Unit { id: id + i, owner: 0, kind: UnitKind::Warrior, pos: at, target: at, ..NEW_PAWN });
        }
        world.next_id += 3;
        let first = world.units.iter().find(|unit| unit.owner == MONSTERS && unit.lair == 0).unwrap().id;
        (world, orders(vec![Command::Attack { units: vec![id, id + 1, id + 2], target: first }]), id)
    };
    let (mut a, confirmed, id) = start();
    let (mut b, confirmed_b, _) = start();
    run_turns(&mut a, confirmed, 600);
    run_turns(&mut b, confirmed_b, 600);
    assert_eq!(checksum_of(&a), checksum_of(&b), "the fight played out differently");
    assert!(a.units.iter().all(|unit| unit.owner != MONSTERS || unit.lair != 0), "goblins are left in the camp");
    assert_eq!(a.monsters_killed, [goblins, 0]);
    let warriors: Vec<&Unit> = a.units.iter().filter(|unit| (id..id + 3).contains(&unit.id)).collect();
    assert!(!warriors.is_empty(), "the warriors all died");
    assert!(warriors.len() < 2 || warriors.iter().any(|unit| unit.wounds > 0), "the goblins never fought back");
    // the other lairs slept through it
    assert!(a.units.iter().filter(|unit| unit.owner == MONSTERS).all(|unit| unit.wounds == 0 && unit.foe.is_none()));
}

#[test]
fn the_checksum_covers_fighting() {
    let with_tower = |world: &mut World| {
        finished(world, 0, BuildingKind::Tower, vec2(1000.0, 1200.0));
        world.projectiles.push(Projectile { pos: vec2(0.0, 1.0), ..ARROW });
        world.units[0].heading = Some(vec2(5.0, 5.0));
        world.ruins.push(Ruin { owner: 0, pos: vec2(1.0, 1.0), hitbox: HOUSE_HITBOX, ticks: 5 });
        world.blasts.push(Blast { kind: ProjectileKind::Hex, pos: vec2(1.0, 1.0), ticks: 5 });
    };
    let mut world = world_with(&OPEN_GROUND, &[(0, UnitKind::Warrior, vec2(1400.0, 1200.0)), (MONSTERS, UnitKind::Bear, vec2(1600.0, 1200.0))]);
    with_tower(&mut world);
    let base = checksum_of(&world);
    let changes: [(&str, fn(&mut World)); 32] = [
        ("a projectile's splash", |world| world.projectiles[0].splash = 4.0),
        ("a blast", |world| world.blasts.push(Blast { kind: ProjectileKind::Hex, pos: vec2(1.0, 1.0), ticks: 5 })),
        ("a blast's kind", |world| world.blasts[0].kind = ProjectileKind::Bone),
        ("a blast's x", |world| world.blasts[0].pos.x += 1.0),
        ("a blast's y", |world| world.blasts[0].pos.y += 1.0),
        ("a blast's ticks", |world| world.blasts[0].ticks += 1),
        ("wounds", |world| world.units[0].wounds = 5),
        ("winding", |world| world.units[1].winding = 5),
        ("boss", |world| world.units[1].boss = true),
        ("foe", |world| world.units[0].foe = Some(1)),
        ("cooldown", |world| world.units[0].cooldown = 3),
        ("striking", |world| world.units[0].striking = true),
        ("marching", |world| world.units[0].marching = true),
        ("hit_by", |world| world.units[1].hit_by = Some(0)),
        ("returning", |world| world.units[1].returning = true),
        ("post", |world| world.units[1].post.x += 1.0),
        ("no heading", |world| world.units[0].heading = None),
        ("a heading's x", |world| world.units[0].heading = Some(vec2(6.0, 5.0))),
        ("a heading's y", |world| world.units[0].heading = Some(vec2(5.0, 6.0))),
        ("a projectile", |world| world.projectiles.push(ARROW)),
        ("a projectile's x", |world| world.projectiles[0].pos.x += 1.0),
        ("a projectile's y", |world| world.projectiles[0].pos.y += 1.0),
        ("a projectile's target", |world| world.projectiles[0].target = 0),
        ("a projectile's damage", |world| world.projectiles[0].damage += 1),
        ("a building's reload", |world| world.buildings[0].reload = 3),
        ("a building's aim", |world| world.buildings[0].aim = Some(1)),
        ("a building's wounds", |world| world.buildings[0].wounds = 3),
        ("a ruin", |world| world.ruins.push(Ruin { owner: 0, pos: vec2(1.0, 1.0), hitbox: HOUSE_HITBOX, ticks: 5 })),
        ("a ruin's owner", |world| world.ruins[0].owner = 1),
        ("a ruin's x", |world| world.ruins[0].pos.x += 1.0),
        ("a ruin's y", |world| world.ruins[0].pos.y += 1.0),
        ("a ruin's ticks", |world| world.ruins[0].ticks += 1),
    ];
    for (what, change) in changes {
        let mut changed = world_with(&OPEN_GROUND, &[(0, UnitKind::Warrior, vec2(1400.0, 1200.0)), (MONSTERS, UnitKind::Bear, vec2(1600.0, 1200.0))]);
        with_tower(&mut changed);
        change(&mut changed);
        assert_ne!(checksum_of(&changed), base, "the checksum doesn't cover {what}");
    }
}

// an arrow in flight, for the checksum tests
const ARROW: Projectile = Projectile {
    kind: ProjectileKind::Arrow,
    owner: 0,
    shooter: 9,
    target: 1,
    pos: Vec2::ZERO,
    to: Vec2::ZERO,
    damage: ARCHER_DAMAGE,
    splash: 0.0,
};

// an attack-move sends the player's warriors there spread as a Move,
// fighting on the way (not marching, heading there); its pawns only walk
// (marching), and the other player's units don't go. A later Move or Attack
// ends it.
#[test]
fn an_attack_move_sends_your_warriors_fighting() {
    let start = || world_with(&OPEN_GROUND, &[
        (0, UnitKind::Warrior, vec2(1400.0, 1200.0)),
        (0, UnitKind::Pawn, vec2(1400.0, 1300.0)),
        (1, UnitKind::Warrior, vec2(1400.0, 1100.0)),
        (MONSTERS, UnitKind::Bear, vec2(3000.0, 2500.0)),
    ]);
    let attack_move = orders(vec![Command::AttackMove { units: vec![0, 1, 2], x: 1800, y: 1200 }]);
    let mut world = start();
    run_turns(&mut world, attack_move.clone(), 1);
    let warrior = &world.units[0];
    assert!(!warrior.marching, "an attack-moving warrior marches");
    assert_eq!(warrior.heading, Some(warrior.target), "the warrior isn't heading where it's going");
    assert!(warrior.target.distance(vec2(1800.0, 1200.0)) <= MOVE_SPACING * 1.5, "the warrior isn't sent there: {}", warrior.target);
    let pawn = &world.units[1];
    assert_eq!((pawn.marching, pawn.heading), (true, None), "the pawn should only walk there");
    assert!(pawn.target.distance(vec2(1800.0, 1200.0)) <= MOVE_SPACING * 1.5, "the pawn isn't sent there");
    assert_eq!((world.units[2].heading, world.units[2].target), (None, vec2(1400.0, 1100.0)), "player 0 ordered player 1's warrior");
    // a later Move or Attack ends it
    for later in [Command::Move { units: vec![0], x: 1000, y: 1200 }, Command::Attack { units: vec![0], target: 3 }] {
        let mut world = start();
        let mut confirmed = attack_move.clone();
        confirmed.insert(2, [vec![later.clone()], vec![]]);
        run_turns(&mut world, confirmed, 3);
        assert_eq!(world.units[0].heading, None, "{later:?} didn't end the attack-move");
    }
}

// player 0's hall ringed by player 1's towers (flush, their cells blocked)
// and a raider after player 0 outside: it paths as near as it can, breaks
// through the nearest tower, then goes through the gap to the hall
#[test]
fn a_raider_breaks_through_a_wall_to_its_target() {
    let hall_at = vec2(1600.0, 1200.0);
    let mut world = world_with(&OPEN_GROUND, &[(MONSTERS, UnitKind::TorchGoblin, hall_at + vec2(0.0, 400.0))]);
    world.units[0].raiding = Some(0);
    let hall = finished_hall(&mut world, 0, hall_at);
    let mut wall: Vec<u32> = vec![];
    for i in 0..5 {
        let x = hall_at.x - 200.0 + 100.0 * i as f32;
        wall.push(finished(&mut world, 1, BuildingKind::Tower, vec2(x, hall_at.y - 112.0)));
        wall.push(finished(&mut world, 1, BuildingKind::Tower, vec2(x, hall_at.y + 96.0)));
    }
    for side in [-200.0, 200.0] {
        wall.push(finished(&mut world, 1, BuildingKind::Tower, vec2(hall_at.x + side, hall_at.y)));
        wall.push(finished(&mut world, 1, BuildingKind::Tower, vec2(hall_at.x + side, hall_at.y - 16.0)));
    }
    run_turns(&mut world, BTreeMap::new(), 60);
    let wounds = |world: &World, id: u32| world.buildings.iter().find(|building| building.id == id).map_or(0, |building| building.wounds);
    assert_eq!(wounds(&world, hall), 0, "the raider got through a closed wall");
    let struck: Vec<u32> = wall.iter().copied().filter(|id| wounds(&world, *id) > 0).collect();
    assert_eq!(struck.len(), 1, "the raider didn't break through one piece of the wall: {struck:?}");
    // that piece down, it goes through the gap
    let piece = world.buildings.iter_mut().find(|building| building.id == struck[0]).unwrap();
    piece.wounds = BUILDING_INFO[piece.kind as usize].max_hp;
    run_turns(&mut world, BTreeMap::new(), 120);
    assert!(wounds(&world, hall) > 0, "the raider didn't go through the gap to the hall");
}

// The Outer Gates with the town's bottom and east gates plugged by towers
// (the east one leaves a cell open) and the Minotaur raiding from just
// outside the bottom fence, under player 0's hall, whose archers shoot it:
// its way in goes away from the hall, past MONSTER_SIGHT, and it gets there
// all the same rather than turning back and forth at the fence
#[test]
fn a_raider_goes_around_the_fence_to_its_target() {
    let hall_at = vec2(3180.0, 2300.0);
    let mut world = world_with(&OUTER_GATES, &[(MONSTERS, UnitKind::Minotaur, vec2(3250.0, 2470.0))]);
    world.units[0].raiding = Some(0);
    world.units[0].boss = true;
    let hall = finished_hall(&mut world, 0, hall_at);
    let manned = world.buildings.iter_mut().find(|building| building.id == hall).unwrap();
    manned.level = BUILDING_INFO[BuildingKind::MainHall as usize].upgrades.len();
    finished(&mut world, 0, BuildingKind::Tower, vec2(2048.0, 2440.0));
    finished(&mut world, 0, BuildingKind::Tower, vec2(3808.0, 1600.0));
    run_turns(&mut world, BTreeMap::new(), 400);
    let wounds = world.buildings.iter().find(|building| building.id == hall).unwrap().wounds;
    let at = world.units.first().map(|unit| unit.pos);
    assert!(wounds > 0, "the Minotaur never reached the hall (it's at {at:?})");
}

// a new game has nothing in flight from the last one
#[test]
fn a_new_game_has_nothing_in_flight() {
    let mut world = new_world(3);
    world.projectiles.push(ARROW);
    world.ruins.push(Ruin { owner: 0, pos: vec2(1.0, 1.0), hitbox: HOUSE_HITBOX, ticks: 5 });
    world.blasts.push(Blast { kind: ProjectileKind::Hex, pos: vec2(1.0, 1.0), ticks: 5 });
    world.boss_woke = Some(5);
    world.boss_shown = true;
    world.boss_last = Some((vec2(1.0, 1.0), false, UnitKind::Troll));
    world.boss_fell = Some((vec2(1.0, 1.0), false, UnitKind::Troll, 5));
    let map = &DEFAULT_MAP;
    let seed = 3u64;
    ` ./world-reset.sh ${v}reset_ `
    assert!(world.projectiles.is_empty(), "an arrow outlived its game");
    assert!(world.ruins.is_empty(), "a ruin outlived its game");
    assert!(world.blasts.is_empty(), "a blast outlived its game");
    assert_eq!(world.boss_woke, None, "the boss woke last game");
    assert!(!world.boss_shown, "the boss's bar outlived its game");
    assert_eq!(world.boss_last, None, "the boss was seen last game");
    assert_eq!(world.boss_fell, None, "the boss's body outlived its game");
}

// the map's final objective: once the last monster is killed, the forest is
// clear for both players; not before, and never on a map without monsters
#[test]
fn killing_every_monster_clears_the_forest_for_both() {
    let mut world = world_with(&OPEN_GROUND, &[
        (0, UnitKind::Warrior, vec2(1400.0, 1200.0)),
        (MONSTERS, UnitKind::Gnoll, vec2(1460.0, 1200.0)),
        (MONSTERS, UnitKind::Gnoll, vec2(2400.0, 1200.0)),
    ]);
    run_turns(&mut world, BTreeMap::new(), 60);
    assert_eq!(world.units.iter().filter(|unit| unit.owner == MONSTERS).count(), 1, "the first gnoll wasn't killed");
    assert_eq!(world.objectives.map(|done| done & OBJ_MAP_FINAL), [0, 0], "the forest is clear with a gnoll left");
    run_turns(&mut world, orders(vec![Command::Attack { units: vec![0], target: 2 }]), 200);
    assert!(world.units.iter().all(|unit| unit.owner != MONSTERS), "the second gnoll wasn't killed");
    assert_eq!(world.objectives.map(|done| done & OBJ_MAP_FINAL), [OBJ_MAP_FINAL; 2], "the forest isn't clear for both");

    let mut world = world_with(&OPEN_GROUND, &[(0, UnitKind::Warrior, vec2(1400.0, 1200.0))]);
    run_turns(&mut world, BTreeMap::new(), 10);
    assert_eq!(world.objectives.map(|done| done & OBJ_MAP_FINAL), [0, 0], "a map without monsters is clear");
}
// ---- the save game (save-game.sh, read-save.sh, apply-save.sh) ----

// a map's hash (map-hash.sh)
fn hash_of(map: &Map) -> u32 {
    ` ./map-hash.sh ${v}lshash_ `
    hash
}

// the maps the game knows, by name and hash, as main.sh keeps them
fn known_maps() -> Vec<(String, u32)> {
    MAPS.iter().map(|map| (map.name.clone(), hash_of(map))).collect()
}

// a world saved as main.sh saves it (on MAPS[map_index]), with its lockstep
// counters
fn save_text(world: &World, map_index: usize, tick: u32, turn: u32, confirmed: &BTreeMap<u32, [Vec<Command>; 2]>) -> String {
    let map_name = MAPS[map_index].name.as_str();
    let map_hash = hash_of(MAPS[map_index]);
    ` ./save-game.sh ${v}save_ `
    text
}

// a save's text read back, by a game with these maps
fn read_save_knowing(text: &str, known: Vec<(String, u32)>) -> Result<Save, String> {
    ` ./read-save.sh ${v}readsave_ `
    read
}

// a save's text read back, by a game with the built-in maps
fn read_save(text: &str) -> Result<Save, String> {
    read_save_knowing(text, known_maps())
}

// a save loaded as main.sh loads it: a fresh world on its map (from
// another seed, which the save must override), the save put in it
fn load_save(text: &str) -> Result<(World, u32, u32, BTreeMap<u32, [Vec<Command>; 2]>), String> {
    let save = read_save(text)?;
    let map: &'static Map = MAPS.iter().copied().find(|map| map.name == save.map).unwrap();
    let seed = 987_654_321;
    let mut world = NEW_WORLD;
    world.me = save.me;
    ` ./world-reset.sh ${v}reset_ `
    let mut tick = 0;
    let mut turn = 0;
    let mut confirmed: BTreeMap<u32, [Vec<Command>; 2]> = BTreeMap::new();
    ` ./apply-save.sh ${v}applysave_ `
    Ok((world, tick, turn, confirmed))
}

// a game on Winter's Edge a while in: both halls up (the rival's by its
// script), houses and fights about, and an order still to come
fn a_game_under_way() -> (World, BTreeMap<u32, [Vec<Command>; 2]>) {
    let mut world = new_game_on(&DEFAULT_MAP, 5);
    let p0 = world.units.iter().find(|unit| unit.owner == 0).unwrap().pos;
    let mut confirmed = BTreeMap::new();
    confirmed.insert(1, [vec![place(inward(p0.x, 300.0), p0.y as i32, &[0])], vec![]]);
    run_turns_with_rival(&mut world, confirmed, 260, &DEFAULT_MAP.rival_script, 0, |_| {});
    world.units[0].selected = true;
    world.explored[7] = true;
    world.view = vec2(321.0, 123.0);
    let mut later = BTreeMap::new();
    later.insert(270, [vec![Command::Move { units: vec![0], x: 1600, y: 1200 }], vec![]]);
    (world, later)
}

// a saved and loaded game has the checksum it was saved with, and plays on
// exactly as the one saved does; this player's explored fog and view come
// back, its selection doesn't
#[test]
fn a_loaded_game_plays_on_as_the_saved_one() {
    let (mut world, confirmed) = a_game_under_way();
    assert!(world.buildings.len() >= 2, "no halls up to save");
    let text = save_text(&world, 0, 260 * TICKS_PER_TURN, 259, &confirmed);
    let (mut loaded, tick, turn, loaded_confirmed) = load_save(&text).expect("the save didn't load");
    assert_eq!(checksum_of(&loaded), checksum_of(&world), "the loaded game's checksum differs");
    assert_eq!((tick, turn), (260 * TICKS_PER_TURN, 259), "the lockstep counters");
    assert_eq!(loaded_confirmed, confirmed, "the turns still to come");
    assert_eq!(loaded.grid.blocked, world.grid.blocked, "the grid");
    assert_eq!(loaded.explored, world.explored, "the explored fog");
    assert_eq!(loaded.view, vec2(321.0, 123.0), "the view");
    assert!(loaded.units.iter().all(|unit| !unit.selected), "the selection was saved");
    assert!(
        loaded.units.iter().zip(world.units.iter()).all(|(a, b)| a.hitbox == b.hitbox) && loaded.buildings.iter().zip(world.buildings.iter()).all(|(a, b)| a.hitbox == b.hitbox && a.seen == b.seen),
        "the hitboxes or the buildings seen"
    );
    run_turns_with_rival(&mut world, confirmed.clone(), 60, &DEFAULT_MAP.rival_script, 260, |_| {});
    run_turns_with_rival(&mut loaded, loaded_confirmed, 60, &DEFAULT_MAP.rival_script, 260, |_| {});
    assert_eq!(checksum_of(&loaded), checksum_of(&world), "the loaded game went its own way");
}

// a save remembers its map: one on The Outer Gates loads there
#[test]
fn a_save_loads_on_its_map() {
    let world = new_game_on(&OUTER_GATES, 3);
    let text = save_text(&world, 1, 0, 0, &BTreeMap::new());
    let (loaded, ..) = load_save(&text).unwrap();
    assert_eq!(read_save(&text).unwrap().map, OUTER_GATES.name);
    assert_eq!(checksum_of(&loaded), checksum_of(&world));
}

// anything but a save of this version that fits this game is refused, each
// with its reason
#[test]
fn a_bad_save_is_refused_with_its_reason() {
    let world = new_world_on(&DEFAULT_MAP, 1);
    let good: serde_json::Value = serde_json::from_str(&save_text(&world, 0, 0, 0, &BTreeMap::new())).unwrap();
    let with = |key: &str, value: serde_json::Value| {
        let mut save = good.clone();
        save[key] = value;
        save.to_string()
    };
    let not_a_save = "That file isn't an everkeep save.".to_string();
    let damaged = "That save is damaged.".to_string();
    assert!(read_save(&good.to_string()).is_ok(), "a good save was refused");
    assert_eq!(read_save("not json at all").err(), Some(not_a_save.clone()));
    assert_eq!(read_save("{\"hello\": 1}").err(), Some(not_a_save.clone()));
    assert_eq!(read_save(&with("game", "another game".into())).err(), Some(not_a_save));
    assert_eq!(
        read_save(&with("version", (SAVE_VERSION + 1).into())).err(),
        Some(format!("That save is from another version of everkeep (save v{}, this game v{}).", SAVE_VERSION + 1, SAVE_VERSION))
    );
    assert_eq!(read_save(&with("map", 0.into())).err(), Some(damaged.clone()), "a map by its place in the list (v1)");
    assert_eq!(read_save(&with("me", 2.into())).err(), Some(damaged.clone()), "a player out of range");
    assert_eq!(read_save(&with("blocked", serde_json::json!([true]))).err(), Some(damaged.clone()), "a grid of the wrong size");
    assert_eq!(read_save(&with("explored", serde_json::json!([true]))).err(), Some(damaged.clone()), "a fog of the wrong size");
    assert_eq!(read_save(&with("units", "none".into())).err(), Some(damaged), "a field that doesn't read");
}

// a save names its map, with its hash: a game without that map refuses it,
// as does one whose copy of it has changed since
#[test]
fn a_save_needs_its_own_map() {
    let world = new_game_on(&OUTER_GATES, 3);
    let text = save_text(&world, 1, 0, 0, &BTreeMap::new());
    let winter = (DEFAULT_MAP.name.clone(), hash_of(&DEFAULT_MAP));
    let gates = (OUTER_GATES.name.clone(), hash_of(&OUTER_GATES));
    assert!(read_save_knowing(&text, vec![winter.clone(), gates.clone()]).is_ok());
    assert_eq!(
        read_save_knowing(&text, vec![winter.clone()]).err(),
        Some("That save's map, The Outer Gates, isn't in this game.".to_string())
    );
    assert_eq!(
        read_save_knowing(&text, vec![winter, (gates.0, gates.1 ^ 1)]).err(),
        Some("That save's map, The Outer Gates, has changed since it was saved.".to_string())
    );
}

// every key a save holds, as paths ("units[].pos"), an array's keys from
// its first entry
fn key_paths(value: &serde_json::Value, at: &str, paths: &mut Vec<String>) {
    match value {
        serde_json::Value::Object(fields) => {
            for (key, field) in fields {
                let path = if at.is_empty() { key.clone() } else { format!("{at}.{key}") };
                paths.push(path.clone());
                key_paths(field, &path, paths);
            }
        }
        serde_json::Value::Array(items) => {
            if let Some(first) = items.first() {
                key_paths(first, &format!("{at}[]"), paths);
            }
        }
        _ => {}
    }
}

// the save's shape as of SAVE_VERSION. A change to it (a field added,
// taken away or renamed in Save or a type it holds) fails this test: bump
// SAVE_VERSION (so older saves are refused with a message, not misread),
// then record the new shape here.
#[test]
fn the_saves_shape_is_its_versions() {
    let mut world = new_world_on(&DEFAULT_MAP, 1);
    // one of everything, so each type's fields show
    world.projectiles.push(Projectile { kind: ProjectileKind::Bone, owner: 0, shooter: 1, target: 2, pos: Vec2::ZERO, to: Vec2::ONE, damage: 3, splash: 0.0 });
    world.ruins.push(Ruin { owner: 0, pos: Vec2::ZERO, hitbox: Rect::new(0.0, 0.0, 1.0, 1.0), ticks: 1 });
    world.blasts.push(Blast { kind: ProjectileKind::Hex, pos: Vec2::ZERO, ticks: 1 });
    world.raided.push(RaidSent { night: 0, row: 0, tick: 1, target: 0 });
    world.props.push(Prop { kind: PropKind::Tree, pos: Vec2::ZERO, house: 0, variant: 0, away: 0 });
    world.buildings.push(Building { id: 99, ..NEW_BUILDING });
    let text = save_text(&world, 0, 0, 0, &BTreeMap::new());
    let mut paths = vec![];
    key_paths(&serde_json::from_str(&text).unwrap(), "", &mut paths);
    paths.sort();
    let shape = paths.join("\n");
    assert_eq!(SAVE_VERSION, 2, "a new version: record its shape below");
    assert_eq!(shape, SAVE_SHAPE_V2.trim(), "the save's shape changed: bump SAVE_VERSION and record it");
}

// version 2: a save names its map, with its hash (map_hash), not its place
// in the list
const SAVE_SHAPE_V2: &str = "
blasts
blasts[].kind
blasts[].pos
blasts[].ticks
blocked
buildings
buildings[].aim
buildings[].built
buildings[].hitbox
buildings[].hitbox.h
buildings[].hitbox.w
buildings[].hitbox.x
buildings[].hitbox.y
buildings[].id
buildings[].kind
buildings[].level
buildings[].owner
buildings[].pos
buildings[].reload
buildings[].seen
buildings[].sell_total
buildings[].selling
buildings[].training
buildings[].upgrading
buildings[].variant
buildings[].wounds
confirmed
explored
game
gold
greed
had_hall
map
map_hash
me
monsters_killed
next_id
objectives
out
outcome_seen
projectiles
projectiles[].damage
projectiles[].kind
projectiles[].owner
projectiles[].pos
projectiles[].shooter
projectiles[].splash
projectiles[].target
projectiles[].to
props
props[].away
props[].house
props[].kind
props[].pos
props[].variant
raided
raided[].night
raided[].row
raided[].target
raided[].tick
rng
ruins
ruins[].hitbox
ruins[].hitbox.h
ruins[].hitbox.w
ruins[].hitbox.x
ruins[].hitbox.y
ruins[].owner
ruins[].pos
ruins[].ticks
start
tick
ticks
turn
units
units[].boss
units[].builds
units[].carrying
units[].chase_at
units[].chore
units[].cooldown
units[].dir
units[].flip
units[].foe
units[].heading
units[].hit_by
units[].hitbox
units[].hitbox.h
units[].hitbox.w
units[].hitbox.x
units[].hitbox.y
units[].home
units[].id
units[].kind
units[].lair
units[].marching
units[].owner
units[].path
units[].pos
units[].post
units[].raiding
units[].repath
units[].returning
units[].running
units[].sheet
units[].speed
units[].striking
units[].target
units[].timer
units[].tool
units[].tribute
units[].winding
units[].working
units[].wounds
version
view
";
EOF
