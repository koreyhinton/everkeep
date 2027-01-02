#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} World Map Seed

cat << EOF

    // a new game: START_GOLD and one pawn each, for both players (offline,
    // player 1 is the rival, which follows the Map's rival_script). Seed
    // (shared by the server online) shuffles the Map's spawn spots, so every
    // player sees the same layout: player 0 starts at the first spot, player
    // 1 at the second, each spread up to 100 px (World::start). The random
    // numbers (models.sh's SplitMix64 steps) carry on in World::rng, for the
    // sim's later picks. The pathfinding grid starts from the Map's trees
    // and its lairs' huts, caves and dead trees, and its landmarks. The
    // monsters stand at their lairs, after the players' pawns, and the map's
    // boss (Map::boss) last.
    ${!world}.units.clear();
    ${!world}.buildings.clear();
    ${!world}.props.clear();
    ${!world}.projectiles.clear();
    ${!world}.ruins.clear();
    ${!world}.blasts.clear();
    ${!world}.gold = [START_GOLD; 2];
    ${!world}.placing = None;
    ${!world}.drag_start = None;
    ${!world}.outbox.clear();
    ${!world}.next_id = 0;
    ${!world}.objectives = [0; 2];
    ${!world}.monsters_killed = [0; 2];
    // no raids yet: the clock starts
    ${!world}.ticks = 0;
    ${!world}.greed = [0; 2];
    ${!world}.raided.clear();
    // everyone plays, and no one has had a hall
    ${!world}.out = [None; 2];
    ${!world}.had_hall = [false; 2];
    ${!world}.moving = false;
    ${!world}.attacking = false;
    ${!world}.following = false;
    ${!world}.stats_open = false;
    ${!world}.outcome_seen = false;
    ${!world}.boss_woke = None;
    ${!world}.boss_shown = false;
    ${!world}.boss_last = None;
    ${!world}.boss_fell = None;
    ${!world}.seen_wounds.clear();
    ${!world}.seen_tribute.clear();
    ${!world}.tribute_pops.clear();
    ${!world}.seen_units.clear();
    ${!world}.fading.clear();
    ${!world}.attacks.clear();
    ${!world}.attack_last = None;
    ${!world}.attack_alarm = None;
    ${!world}.explored = vec![false; FOG_W * FOG_H];

    // the grid: each tree or fence tile blocks its cells
    ${!world}.grid = PathGrid { w: GRID_W, h: GRID_H, blocked: vec![false; GRID_W * GRID_H] };
    let ${v}per_tile = (TILE / CELL) as usize;
    for (${v}row, ${v}line) in ${!map}.tiles.iter().enumerate() {
        for (${v}col, ${v}tile) in ${v}line.chars().enumerate() {
            for ${v}cy in ${v}row * ${v}per_tile..(${v}row + 1) * ${v}per_tile {
                for ${v}cx in ${v}col * ${v}per_tile..(${v}col + 1) * ${v}per_tile {
                    if (${v}tile == 'T' || ${v}tile == 'F') && ${v}cx < GRID_W && ${v}cy < GRID_H {
                        ${!world}.grid.blocked[${v}cy * GRID_W + ${v}cx] = true;
                    }
                }
            }
        }
    }
    // and the lairs' props and the map's landmarks that block the ground
    let ${v}placed = ${!map}
        .lairs
        .iter()
        .flat_map(|lair| lair.props.iter().map(move |(kind, offset)| (*kind, lair.pos + *offset)))
        .chain(${!map}.landmarks.iter().copied());
    for (${v}kind, ${v}pos) in ${v}placed {
        let ${v}block = LAIR_PROP_INFO[${v}kind as usize].block;
        let ${v}at = ${v}pos + ${v}block.point();
        if ${v}block.w > 0.0 {
            for ${v}cy in (${v}at.y / CELL) as usize..((${v}at.y + ${v}block.h) / CELL).ceil() as usize {
                for ${v}cx in (${v}at.x / CELL) as usize..((${v}at.x + ${v}block.w) / CELL).ceil() as usize {
                    ${!world}.grid.blocked[${v}cy * GRID_W + ${v}cx] = true;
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
        ${!world}.start[${v}owner] = ${v}pos;
        ${!world}.units.push(Unit { id: ${!world}.next_id, owner: ${v}owner, pos: ${v}pos, target: ${v}pos, ..NEW_PAWN });
        ${!world}.next_id += 1;
    }

    // the monsters at their lairs (their posts, where they go back to),
    // each facing its lair's middle
    for (${v}lair_i, ${v}lair) in ${!map}.lairs.iter().enumerate() {
        for (${v}kind, ${v}offset) in ${v}lair.monsters.iter() {
            let ${v}pos = ${v}lair.pos + *${v}offset;
            ${!world}.units.push(Unit {
                id: ${!world}.next_id,
                owner: MONSTERS,
                kind: *${v}kind,
                pos: ${v}pos,
                target: ${v}pos,
                flip: ${v}offset.x > 0.0,
                lair: ${v}lair_i,
                post: ${v}pos,
                ..NEW_PAWN
            });
            ${!world}.next_id += 1;
        }
    }
    // and the map's boss, in its lair, after them
    if let Some(${v}boss) = &${!map}.boss {
        if let Some(${v}lair) = ${!map}.lairs.get(${v}boss.lair) {
            let ${v}pos = ${v}lair.pos + ${v}boss.offset;
            ${!world}.units.push(Unit {
                id: ${!world}.next_id,
                owner: MONSTERS,
                kind: ${v}boss.kind,
                pos: ${v}pos,
                target: ${v}pos,
                flip: ${v}boss.offset.x > 0.0,
                lair: ${v}boss.lair,
                post: ${v}pos,
                boss: true,
                ..NEW_PAWN
            });
            ${!world}.next_id += 1;
        }
    }

    ${!world}.rng = ${v}rng;

    // start with this player's pawn in the middle of the map area
    let ${v}mine = ${!world}.units.iter().find(|unit| unit.owner == ${!world}.me).map(|unit| unit.pos);
    let ${v}area = vec2(screen_width(), screen_height() - HUD_H);
    ${!world}.view = (${v}mine.unwrap_or(Vec2::ZERO) - ${v}area / 2.0)
        .clamp(Vec2::ZERO, (vec2(WORLD_W, WORLD_H) - ${v}area).max(Vec2::ZERO));
    // (the size it's set for, so update-scroll.sh doesn't shift it for a
    // window resized since the last game)
    ${!world}.view_size = ${v}area;

EOF
