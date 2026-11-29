#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} World Map Players Seed

cat << EOF

    // a new game: START_GOLD each, and one pawn for each of the first
    // Players players (1 offline, 2 online). Seed (shared by the server
    // online) shuffles the Map's spawn spots, so every player sees the same
    // layout: player 0 starts at the first spot, player 1 at the second,
    // each spread up to 100 px. The random numbers (models.sh's SplitMix64
    // steps) carry on in World::rng, for the sim's later picks. Offline there's no rival, so an
    // idle red hall stands at player 1's spot, for the first objective (find
    // the rival's main hall).
    // The pathfinding grid starts from the Map's trees, and halls block the
    // cells under their footprint.
    ${!world}.units.clear();
    ${!world}.buildings.clear();
    ${!world}.props.clear();
    ${!world}.gold = [START_GOLD; 2];
    ${!world}.placing = None;
    ${!world}.drag_start = None;
    ${!world}.outbox.clear();
    ${!world}.next_id = 0;
    ${!world}.objectives = [0; 2];
    ${!world}.explored = vec![false; FOG_W * FOG_H];

    // the grid: each tree tile blocks its cells
    ${!world}.grid = PathGrid { w: GRID_W, h: GRID_H, blocked: vec![false; GRID_W * GRID_H] };
    let ${v}per_tile = (TILE / CELL) as usize;
    for (${v}row, ${v}line) in ${!map}.tiles.iter().enumerate() {
        for (${v}col, ${v}tile) in ${v}line.chars().enumerate() {
            for ${v}cy in ${v}row * ${v}per_tile..(${v}row + 1) * ${v}per_tile {
                for ${v}cx in ${v}col * ${v}per_tile..(${v}col + 1) * ${v}per_tile {
                    if ${v}tile == 'T' && ${v}cx < GRID_W && ${v}cy < GRID_H {
                        ${!world}.grid.blocked[${v}cy * GRID_W + ${v}cx] = true;
                    }
                }
            }
        }
    }
    let mut ${v}rng: u64 = ${!seed} as u64;
    // the random picks, in order: the spawn spot shuffle (one fewer than the
    // spots), then each owner's x and y spread
    let ${v}spawn_count = ${!map}.spawns.len();
    let mut ${v}picks: Vec<u64> = vec![0; ${v}spawn_count - 1 + 4];
    for ${v}pick in ${v}picks.iter_mut() {
        ${v}rng = ${v}rng.wrapping_add(RNG_GAMMA);
        let mut ${v}z = (${v}rng ^ (${v}rng >> 30)).wrapping_mul(RNG_MIX1);
        ${v}z = (${v}z ^ (${v}z >> 27)).wrapping_mul(RNG_MIX2);
        *${v}pick = ${v}z ^ (${v}z >> 31);
    }

    // shuffle the spawn spots (Fisher-Yates)
    let mut ${v}spots: Vec<usize> = (0..${v}spawn_count).collect();
    for ${v}i in (1..${v}spots.len()).rev() {
        let ${v}z = ${v}picks[${v}spawn_count - 1 - ${v}i];
        ${v}spots.swap(${v}i, (${v}z % (${v}i as u64 + 1)) as usize);
    }

    for ${v}owner in 0..2usize {
        // whole pixels, like a placed hall
        let mut ${v}offset = [0.0f32; 2];
        for ${v}axis in 0..2 {
            let ${v}z = ${v}picks[${v}spawn_count - 1 + ${v}owner * 2 + ${v}axis];
            ${v}offset[${v}axis] = (${v}z % 200) as f32 - 100.0;
        }
        let ${v}pos = ${!map}.spawns[${v}spots[${v}owner]] + vec2(${v}offset[0], ${v}offset[1]);
        let ${v}playing = ${v}owner < ${!players} as usize;
        if ${v}playing {
            ${!world}.units.push(Unit { id: ${!world}.next_id, owner: ${v}owner, pos: ${v}pos, target: ${v}pos, ..NEW_PAWN });
        } else {
            let mut ${v}hall = Building {
                id: ${!world}.next_id,
                owner: ${v}owner,
                kind: BuildingKind::MainHall,
                pos: ${v}pos,
                hitbox: HALL_HITBOX,
                ..NEW_BUILDING
            };
            ${v}hall.built = HALL_BUILD_TICKS; // already standing
            ${!world}.buildings.push(${v}hall);
            // its footprint's cells
            let ${v}x0 = ((${v}pos.x + HALL_HITBOX.x) / CELL).floor().max(0.0) as usize;
            let ${v}y0 = ((${v}pos.y + HALL_HITBOX.y) / CELL).floor().max(0.0) as usize;
            let ${v}x1 = (((${v}pos.x + HALL_HITBOX.right()) / CELL).ceil().max(0.0) as usize).min(GRID_W);
            let ${v}y1 = (((${v}pos.y + HALL_HITBOX.bottom()) / CELL).ceil().max(0.0) as usize).min(GRID_H);
            for ${v}cy in ${v}y0..${v}y1 {
                for ${v}cx in ${v}x0..${v}x1 {
                    ${!world}.grid.blocked[${v}cy * GRID_W + ${v}cx] = true;
                }
            }
        }
        ${!world}.next_id += 1;
    }

    ${!world}.rng = ${v}rng;

    // start with this player's pawn in the middle of the map area
    let ${v}mine = ${!world}.units.iter().find(|unit| unit.owner == ${!world}.me).map(|unit| unit.pos);
    let ${v}area = vec2(screen_width(), screen_height() - HUD_H);
    ${!world}.view = (${v}mine.unwrap_or(Vec2::ZERO) - ${v}area / 2.0)
        .clamp(Vec2::ZERO, (vec2(WORLD_W, WORLD_H) - ${v}area).max(Vec2::ZERO));

EOF
