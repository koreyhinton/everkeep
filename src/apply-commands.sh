#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Commands Player Units Buildings Props Gold NextId Grid Rng

cat << EOF

    // Apply one player's commands to the sim. Every player runs this with the
    // same commands in the same order, so it may only depend on them and on
    // the sim state. Commands come from the network: positions are clamped,
    // and a player can only order their own units and buildings, with their
    // own gold. Grid is the pathfinding grid: a building blocks the cells
    // under its footprint from the moment it's placed, and a Move (or a new
    // building in the way) marks units to get a new path (main.sh finds paths
    // after the commands). Building and training then take ticks, in
    // update-buildings.sh. Rng is the sim's random numbers: a new house's
    // picture and the layout of its yard come from it.
    for ${v}cmd in ${!commands}.iter() {
        match ${v}cmd {
            Command::PlaceBuilding { kind: ${v}kind, x: ${v}x, y: ${v}y, pawns: ${v}pawns } => {
                let ${v}hitbox = ${v}kind.hitbox();
                let ${v}pos = vec2(
                    (*${v}x).clamp(0, WORLD_W as i32) as f32,
                    (*${v}y).clamp(0, WORLD_H as i32) as f32,
                );
                let ${v}rect = Rect::new(
                    ${v}pos.x + ${v}hitbox.x,
                    ${v}pos.y + ${v}hitbox.y,
                    ${v}hitbox.w,
                    ${v}hitbox.h,
                );
                // the ground it needs clear: its footprint, and a house's
                // yard around it
                let ${v}clearance = ${v}kind.clearance();
                let ${v}area = Rect::new(
                    ${v}pos.x + ${v}clearance.x,
                    ${v}pos.y + ${v}clearance.y,
                    ${v}clearance.w,
                    ${v}clearance.h,
                );
                let ${v}on_building = ${!buildings}.iter().any(|building| {
                    Rect::new(
                        building.pos.x + building.hitbox.x,
                        building.pos.y + building.hitbox.y,
                        building.hitbox.w,
                        building.hitbox.h,
                    )
                    .overlaps(&${v}area)
                });
                // that ground's cells: all in the world, none blocked (by a
                // tree, a building or a yard's props), and no unit standing
                // in the footprint's
                let ${v}in_world = ${v}area.x >= 0.0
                    && ${v}area.y >= 0.0
                    && ${v}area.right() <= WORLD_W
                    && ${v}area.bottom() <= WORLD_H;
                let ${v}x0 = (${v}rect.x / CELL).floor().max(0.0) as usize;
                let ${v}y0 = (${v}rect.y / CELL).floor().max(0.0) as usize;
                let ${v}x1 = ((${v}rect.right() / CELL).ceil().max(0.0) as usize).min(${!grid}.w);
                let ${v}y1 = ((${v}rect.bottom() / CELL).ceil().max(0.0) as usize).min(${!grid}.h);
                let mut ${v}on_trees = false;
                let ${v}ax1 = ((${v}area.right() / CELL).ceil().max(0.0) as usize).min(${!grid}.w);
                let ${v}ay1 = ((${v}area.bottom() / CELL).ceil().max(0.0) as usize).min(${!grid}.h);
                for ${v}cy in (${v}area.y / CELL).floor().max(0.0) as usize..${v}ay1 {
                    for ${v}cx in (${v}area.x / CELL).floor().max(0.0) as usize..${v}ax1 {
                        ${v}on_trees = ${v}on_trees || ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx];
                    }
                }
                // what it needs first: a finished building of this player's
                let ${v}needs_met = match ${v}kind.needs() {
                    None => true,
                    Some(${v}need) => ${!buildings}.iter().any(|building| {
                        building.kind == ${v}need && building.owner == ${!player} && building.finished()
                    }),
                };
                let ${v}on_unit = ${!units}.iter().any(|unit| {
                    let cx = (unit.pos.x / CELL).floor();
                    let cy = (unit.pos.y / CELL).floor();
                    cx >= ${v}x0 as f32 && cx < ${v}x1 as f32 && cy >= ${v}y0 as f32 && cy < ${v}y1 as f32
                });
                // the builders: this player's own pawns, each named once
                let mut ${v}builders: Vec<u32> = vec![];
                for ${v}id in ${v}pawns.iter() {
                    let ${v}mine = ${!units}
                        .iter()
                        .any(|unit| unit.id == *${v}id && unit.owner == ${!player} && unit.selectable());
                    if ${v}mine && !${v}builders.contains(${v}id) {
                        ${v}builders.push(*${v}id);
                    }
                }
                let ${v}blocked = ${v}on_building || !${v}in_world || ${v}on_trees || ${v}on_unit;
                if !${v}blocked && ${v}needs_met && !${v}builders.is_empty() && ${!gold}[${!player}] >= ${v}kind.cost() {
                    ${!gold}[${!player}] -= ${v}kind.cost();
                    let ${v}id = ${!next_id};
                    let mut ${v}building = Building::new(${v}id, ${!player}, *${v}kind, ${v}pos);
                    ${!next_id} += 1;
                    // the site is reserved from now on
                    for ${v}cy in ${v}y0..${v}y1 {
                        for ${v}cx in ${v}x0..${v}x1 {
                            ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx] = true;
                        }
                    }
                    // a house: one of three pictures, and a yard with a tree,
                    // a gold stone and a sheep in three of its four slots
                    // (shuffled); the tree and the stone block the ground
                    if *${v}kind == BuildingKind::House {
                        ${v}building.variant = (next_random(&mut ${!rng}) % 3) as u8;
                        let mut ${v}slots = YARD_SLOTS;
                        for ${v}i in (1..${v}slots.len()).rev() {
                            let ${v}j = (next_random(&mut ${!rng}) % (${v}i as u64 + 1)) as usize;
                            ${v}slots.swap(${v}i, ${v}j);
                        }
                        for (${v}prop_kind, ${v}slot) in [PropKind::Tree, PropKind::Gold, PropKind::Sheep].into_iter().zip(${v}slots) {
                            let ${v}variant = match ${v}prop_kind {
                                PropKind::Tree => 2 + (next_random(&mut ${!rng}) % 2) as u8, // Tree3 or Tree4
                                PropKind::Gold => (next_random(&mut ${!rng}) % 6) as u8,
                                PropKind::Sheep => 0,
                            };
                            let ${v}prop = Prop { kind: ${v}prop_kind, pos: ${v}pos + ${v}slot, house: ${v}id, variant: ${v}variant };
                            if ${v}prop.blocks() {
                                let ${v}block = Rect::new(
                                    ${v}prop.pos.x + PROP_BLOCK.x,
                                    ${v}prop.pos.y + PROP_BLOCK.y,
                                    PROP_BLOCK.w,
                                    PROP_BLOCK.h,
                                );
                                for ${v}cy in (${v}block.y / CELL) as usize..((${v}block.bottom() / CELL).ceil() as usize).min(${!grid}.h) {
                                    for ${v}cx in (${v}block.x / CELL) as usize..((${v}block.right() / CELL).ceil() as usize).min(${!grid}.w) {
                                        ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx] = true;
                                    }
                                }
                            }
                            ${!props}.push(${v}prop);
                        }
                    }
                    ${!buildings}.push(${v}building);
                    // walking units may have a path through it now
                    for ${v}unit in ${!units}.iter_mut() {
                        if ${v}unit.pos != ${v}unit.target {
                            ${v}unit.repath = true;
                        }
                    }
                    // the builders line up in front of it, 3 to a row
                    for (${v}i, ${v}builder) in ${v}builders.iter().enumerate() {
                        let ${v}offset = vec2(
                            ((${v}i % 3) as f32 - 1.0) * MOVE_SPACING,
                            CELL / 2.0 + (${v}i / 3) as f32 * MOVE_SPACING,
                        );
                        for ${v}unit in ${!units}.iter_mut() {
                            if ${v}unit.id == *${v}builder {
                                ${v}unit.target = (${v}pos + ${v}offset).clamp(Vec2::ZERO, vec2(WORLD_W, WORLD_H));
                                ${v}unit.path.clear();
                                ${v}unit.repath = true;
                                ${v}unit.builds = Some(${v}id);
                            }
                        }
                    }
                }
            }
            Command::TrainPawn { hall: ${v}hall } => {
                // a finished hall of this player's, not already training,
                // starts on a pawn (update-buildings.sh brings it out)
                for ${v}building in ${!buildings}.iter_mut() {
                    let ${v}ready = ${v}building.id == *${v}hall
                        && ${v}building.owner == ${!player}
                        && ${v}building.kind == BuildingKind::MainHall
                        && ${v}building.finished()
                        && ${v}building.training == 0;
                    if ${v}ready && ${!gold}[${!player}] >= PAWN_COST {
                        ${!gold}[${!player}] -= PAWN_COST;
                        ${v}building.training = PAWN_TRAIN_TICKS;
                    }
                }
            }
            Command::BuyVillager { house: ${v}house } => {
                // a finished house of this player's, not already training,
                // with room for one more (HOUSE_VILLAGERS live in a house),
                // starts on a villager (update-buildings.sh brings it out)
                let ${v}living = ${!units}.iter().filter(|unit| unit.home == Some(*${v}house)).count();
                for ${v}building in ${!buildings}.iter_mut() {
                    let ${v}ready = ${v}building.id == *${v}house
                        && ${v}building.owner == ${!player}
                        && ${v}building.kind == BuildingKind::House
                        && ${v}building.finished()
                        && ${v}building.training == 0
                        && ${v}living < HOUSE_VILLAGERS;
                    if ${v}ready && ${!gold}[${!player}] >= VILLAGER_COST {
                        ${!gold}[${!player}] -= VILLAGER_COST;
                        ${v}building.training = VILLAGER_TRAIN_TICKS;
                    }
                }
            }
            Command::Move { units: ${v}ids, x: ${v}x, y: ${v}y } => {
                let ${v}at = vec2(
                    (*${v}x).clamp(0, WORLD_W as i32) as f32,
                    (*${v}y).clamp(0, WORLD_H as i32) as f32,
                );
                // sent onto one of this player's unfinished buildings, the
                // units go back to building it; anywhere else, they stop
                let ${v}site = ${!buildings}
                    .iter()
                    .find(|building| {
                        building.owner == ${!player}
                            && !building.finished()
                            && Rect::new(
                                building.pos.x + building.hitbox.x,
                                building.pos.y + building.hitbox.y,
                                building.hitbox.w,
                                building.hitbox.h,
                            )
                            .contains(${v}at)
                    })
                    .map(|building| building.id);
                // a group spreads into a 3-wide grid around the point
                let ${v}count = ${v}ids.len().min(${!units}.len());
                for (${v}i, ${v}id) in ${v}ids[..${v}count].iter().enumerate() {
                    let ${v}offset = vec2(
                        ((${v}i % 3) as f32 - 1.0) * MOVE_SPACING,
                        (${v}i / 3) as f32 * MOVE_SPACING,
                    );
                    let ${v}target = (${v}at + ${v}offset).clamp(Vec2::ZERO, vec2(WORLD_W, WORLD_H));
                    for ${v}unit in ${!units}.iter_mut() {
                        if ${v}unit.id == *${v}id && ${v}unit.owner == ${!player} && ${v}unit.selectable() {
                            ${v}unit.target = ${v}target;
                            ${v}unit.path.clear();
                            ${v}unit.repath = true;
                            ${v}unit.builds = ${v}site;
                        }
                    }
                }
            }
        }
    }

EOF
