#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Command Player Units Buildings Props Gold NextId Grid Rng SitePos Placeable

cat << EOF

    // Apply one of a player's commands to the sim. Every player runs this
    // with the same commands in the same order, so it may only depend on them
    // and on the sim state. Commands come from the network: positions are
    // clamped, and a player can only order their own units and buildings,
    // with their own gold. A PlaceBuilding's SitePos is its position,
    // clamped into the world, and Placeable says the ground there is clear
    // and its needs are built (main.sh checks it with can-place.sh first).
    // Grid is the pathfinding grid: a building blocks the cells under its
    // footprint from the moment it's placed, and a Move (or a new building
    // in the way) marks units to get a new path (main.sh finds paths after
    // the commands). Building and training then take ticks, in
    // update-buildings.sh. Rng is the sim's random numbers (models.sh's
    // SplitMix64 steps): a new house's picture and the layout of its yard
    // come from it.
    match ${!command} {
        // the map's already settled (agree-map.sh): nothing for the sim
        Command::MapAgree { .. } => {}
        Command::PlaceBuilding { kind: ${v}kind, pawns: ${v}pawns, .. } => {
            let ${v}info = &BUILDING_INFO[*${v}kind as usize];
            let ${v}hitbox = ${v}info.hitbox;
            let ${v}pos: Vec2 = ${!site_pos};
            let ${v}rect = Rect::new(
                ${v}pos.x + ${v}hitbox.x,
                ${v}pos.y + ${v}hitbox.y,
                ${v}hitbox.w,
                ${v}hitbox.h,
            );
            // the footprint's cells, blocked once it's placed
            let ${v}x0 = (${v}rect.x / CELL).floor().max(0.0) as usize;
            let ${v}y0 = (${v}rect.y / CELL).floor().max(0.0) as usize;
            let ${v}x1 = ((${v}rect.right() / CELL).ceil().max(0.0) as usize).min(${!grid}.w);
            let ${v}y1 = ((${v}rect.bottom() / CELL).ceil().max(0.0) as usize).min(${!grid}.h);
            // the builders: this player's own pawns, each named once
            let mut ${v}builders: Vec<u32> = vec![];
            for ${v}id in ${v}pawns.iter() {
                let ${v}mine = ${!units}
                    .iter()
                    .any(|unit| unit.id == *${v}id && unit.owner == ${!player} && unit.kind == UnitKind::Pawn);
                if ${v}mine && !${v}builders.contains(${v}id) {
                    ${v}builders.push(*${v}id);
                }
            }
            // the ground clear and what it needs built (Placeable, as the
            // ghost shows it), a pawn to build it, and the gold
            if ${!placeable} && !${v}builders.is_empty() && ${!gold}[${!player}] >= ${v}info.cost {
                ${!gold}[${!player}] -= ${v}info.cost;
                let ${v}id = ${!next_id};
                let mut ${v}building = Building {
                    id: ${v}id,
                    owner: ${!player},
                    kind: *${v}kind,
                    pos: ${v}pos,
                    hitbox: ${v}hitbox,
                    ..NEW_BUILDING
                };
                ${!next_id} += 1;
                // the site is reserved from now on
                for ${v}cy in ${v}y0..${v}y1 {
                    for ${v}cx in ${v}x0..${v}x1 {
                        ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx] = true;
                    }
                }
                // a house: one of three pictures, and a yard with a tree,
                // a gold stone and a sheep in three of its four slots
                // (shuffled), or, on a plot (a house of the player's
                // NEIGHBOR_GAP to its left or right, exactly), its
                // neighbor's picture (the older one's, with one each side),
                // and its yard in a row in front of it (ROW_YARD_SLOTS,
                // shuffled); the tree and the stone block the ground
                if *${v}kind == BuildingKind::House {
                    // its six random picks, in order: the picture, the
                    // slot shuffle (3), the tree's and the stone's pictures
                    let mut ${v}picks = [0u64; 6];
                    for ${v}pick in ${v}picks.iter_mut() {
                        ${!rng} = ${!rng}.wrapping_add(RNG_GAMMA);
                        let mut ${v}z = (${!rng} ^ (${!rng} >> 30)).wrapping_mul(RNG_MIX1);
                        ${v}z = (${v}z ^ (${v}z >> 27)).wrapping_mul(RNG_MIX2);
                        *${v}pick = ${v}z ^ (${v}z >> 31);
                    }
                    let ${v}plot_neighbor = ${!buildings}.iter().find(|building| {
                        building.owner == ${!player}
                            && building.kind == BuildingKind::House
                            && (building.pos == ${v}pos + vec2(NEIGHBOR_GAP, 0.0) || building.pos == ${v}pos - vec2(NEIGHBOR_GAP, 0.0))
                    });
                    let ${v}on_plot = ${v}plot_neighbor.is_some();
                    ${v}building.variant = ${v}plot_neighbor.map_or((${v}picks[0] % 3) as u8, |neighbor| neighbor.variant);
                    let mut ${v}slots: Vec<Vec2> = if ${v}on_plot { ROW_YARD_SLOTS.to_vec() } else { YARD_SLOTS.to_vec() };
                    for ${v}i in (1..${v}slots.len()).rev() {
                        let ${v}j = (${v}picks[${v}slots.len() - ${v}i] % (${v}i as u64 + 1)) as usize;
                        ${v}slots.swap(${v}i, ${v}j);
                    }
                    for (${v}prop_kind, ${v}slot) in [PropKind::Tree, PropKind::Gold, PropKind::Sheep].into_iter().zip(${v}slots) {
                        let ${v}variant = match ${v}prop_kind {
                            PropKind::Tree => 2 + (${v}picks[4] % 2) as u8, // Tree3 or Tree4
                            PropKind::Gold => (${v}picks[5] % 6) as u8,
                            PropKind::Sheep => 0,
                        };
                        let ${v}prop = Prop { kind: ${v}prop_kind, pos: ${v}pos + ${v}slot, house: ${v}id, variant: ${v}variant, away: 0 };
                        if ${v}prop.kind != PropKind::Sheep {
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
                // the builders line up beside it, 3 to a row, on the side
                // their middle is farthest outside of (below it on a tie),
                // so they needn't walk around it to start (say, a tower put
                // in a gap from the inside): along the side from its middle,
                // and rows going out from it
                let ${v}feet: Vec<Vec2> = ${!units}.iter().filter(|unit| ${v}builders.contains(&unit.id)).map(|unit| unit.pos).collect();
                let ${v}middle = ${v}feet.iter().copied().sum::<Vec2>() / ${v}feet.len().max(1) as f32;
                let ${v}sides = [
                    (${v}middle.y - ${v}rect.bottom(), vec2(${v}rect.center().x, ${v}rect.bottom()), vec2(1.0, 0.0), vec2(0.0, 1.0)),
                    (${v}rect.y - ${v}middle.y, vec2(${v}rect.center().x, ${v}rect.y), vec2(1.0, 0.0), vec2(0.0, -1.0)),
                    (${v}rect.x - ${v}middle.x, vec2(${v}rect.x, ${v}rect.center().y), vec2(0.0, 1.0), vec2(-1.0, 0.0)),
                    (${v}middle.x - ${v}rect.right(), vec2(${v}rect.right(), ${v}rect.center().y), vec2(0.0, 1.0), vec2(1.0, 0.0)),
                ];
                let mut ${v}side = ${v}sides[0];
                for ${v}other in ${v}sides {
                    if ${v}other.0 > ${v}side.0 {
                        ${v}side = ${v}other;
                    }
                }
                let (_, ${v}edge, ${v}along, ${v}out) = ${v}side;
                for (${v}i, ${v}builder) in ${v}builders.iter().enumerate() {
                    let ${v}spot = ${v}edge
                        + ${v}along * ((${v}i % 3) as f32 - 1.0) * MOVE_SPACING
                        + ${v}out * (CELL / 2.0 + (${v}i / 3) as f32 * MOVE_SPACING);
                    for ${v}unit in ${!units}.iter_mut() {
                        if ${v}unit.id == *${v}builder {
                            ${v}unit.target = ${v}spot.clamp(Vec2::ZERO, vec2(WORLD_W, WORLD_H));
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
                    && ${v}building.built >= BUILDING_INFO[${v}building.kind as usize].build_ticks
                    && ${v}building.training == 0
                    && ${v}building.upgrading == 0
                    && ${v}building.selling == 0;
                if ${v}ready && ${!gold}[${!player}] >= PAWN_COST {
                    ${!gold}[${!player}] -= PAWN_COST;
                    ${v}building.training = PAWN_TRAIN_TICKS;
                }
            }
        }
        Command::TrainWarrior { barracks: ${v}barracks } => {
            // a finished barracks of this player's, not already training,
            // starts on a warrior (update-buildings.sh brings it out)
            for ${v}building in ${!buildings}.iter_mut() {
                let ${v}ready = ${v}building.id == *${v}barracks
                    && ${v}building.owner == ${!player}
                    && ${v}building.kind == BuildingKind::Barracks
                    && ${v}building.built >= BUILDING_INFO[${v}building.kind as usize].build_ticks
                    && ${v}building.training == 0
                    && ${v}building.selling == 0;
                if ${v}ready && ${!gold}[${!player}] >= WARRIOR_COST {
                    ${!gold}[${!player}] -= WARRIOR_COST;
                    ${v}building.training = WARRIOR_TRAIN_TICKS;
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
                    && ${v}building.built >= BUILDING_INFO[${v}building.kind as usize].build_ticks
                    && ${v}building.training == 0
                    && ${v}building.selling == 0
                    && ${v}living < HOUSE_VILLAGERS;
                if ${v}ready && ${!gold}[${!player}] >= VILLAGER_COST {
                    ${!gold}[${!player}] -= VILLAGER_COST;
                    ${v}building.training = VILLAGER_TRAIN_TICKS;
                }
            }
        }
        Command::Upgrade { building: ${v}upgraded } => {
            // a finished, idle building of this player's with an upgrade
            // left starts on it (update-buildings.sh finishes it), once the
            // player has what it needs: a finished building of that kind,
            // at that level
            let ${v}next = ${!buildings}
                .iter()
                .find(|building| {
                    building.id == *${v}upgraded
                        && building.owner == ${!player}
                        && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                        && building.training == 0
                        && building.upgrading == 0
                        && building.selling == 0
                })
                .and_then(|building| BUILDING_INFO[building.kind as usize].upgrades.get(building.level));
            if let Some(${v}next) = ${v}next {
                let ${v}needs_met = ${v}next.needs.is_none_or(|(${v}kind, ${v}level)| {
                    ${!buildings}.iter().any(|building| {
                        building.kind == ${v}kind
                            && building.owner == ${!player}
                            && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                            && building.level >= ${v}level
                    })
                });
                if ${v}needs_met && ${!gold}[${!player}] >= ${v}next.cost {
                    ${!gold}[${!player}] -= ${v}next.cost;
                    for ${v}building in ${!buildings}.iter_mut() {
                        if ${v}building.id == *${v}upgraded {
                            ${v}building.upgrading = ${v}next.ticks;
                        }
                    }
                }
            }
        }
        Command::SellBuilding { building: ${v}sold } => {
            // a building of this player's, not training, upgrading or
            // already coming down, starts coming down (update-buildings.sh sends
            // its bought villagers away, takes it away and pays back): its
            // sell_ticks, plus VILLAGER_SELL_TICKS for each villager living
            // there but the free one, who stays until it's down. It stops
            // going up meanwhile.
            let ${v}residents = (${!units}.iter().filter(|unit| unit.home == Some(*${v}sold)).count() as u32).saturating_sub(1);
            for ${v}building in ${!buildings}.iter_mut() {
                let ${v}sellable = ${v}building.id == *${v}sold
                    && ${v}building.owner == ${!player}
                    && ${v}building.training == 0
                    && ${v}building.upgrading == 0
                    && ${v}building.selling == 0;
                if ${v}sellable {
                    ${v}building.selling =
                        (BUILDING_INFO[${v}building.kind as usize].sell_ticks + ${v}residents * VILLAGER_SELL_TICKS).max(1);
                    ${v}building.sell_total = ${v}building.selling;
                }
            }
        }
        Command::CancelSell { building: ${v}kept } => {
            // a building of this player's that's coming down stands again:
            // whatever hasn't left or been paid back yet stays as it was
            for ${v}building in ${!buildings}.iter_mut() {
                if ${v}building.id == *${v}kept && ${v}building.owner == ${!player} {
                    ${v}building.selling = 0;
                    ${v}building.sell_total = 0;
                }
            }
        }
        Command::Move { units: ${v}ids, x: ${v}x, y: ${v}y } | Command::AttackMove { units: ${v}ids, x: ${v}x, y: ${v}y } => {
            // an attack-move's warriors fight what they meet on the way
            // (update-fights.sh), and go on to where it sent them
            let ${v}fights = matches!(${!command}, Command::AttackMove { .. });
            let ${v}at = vec2(
                (*${v}x).clamp(0, WORLD_W as i32) as f32,
                (*${v}y).clamp(0, WORLD_H as i32) as f32,
            );
            // this player's pawns and warriors go. Sent onto one of their
            // unfinished buildings, pawns go back to building it; anywhere
            // else, they stop
            let ${v}site = ${!buildings}
                .iter()
                .find(|building| {
                    building.owner == ${!player}
                        && building.built < BUILDING_INFO[building.kind as usize].build_ticks
                        && building.selling == 0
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
                    if ${v}unit.id == *${v}id && ${v}unit.owner == ${!player} && ${v}unit.kind != UnitKind::Villager {
                        ${v}unit.target = ${v}target;
                        ${v}unit.path.clear();
                        ${v}unit.repath = true;
                        ${v}unit.builds = ${v}site.filter(|_| ${v}unit.kind == UnitKind::Pawn);
                        // walking under orders: no fighting on the way,
                        // unless a warrior's attack-moving
                        let ${v}heading = Some(${v}target).filter(|_| ${v}fights && ${v}unit.kind == UnitKind::Warrior);
                        ${v}unit.foe = None;
                        ${v}unit.striking = false;
                        ${v}unit.marching = ${v}heading.is_none();
                        ${v}unit.heading = ${v}heading;
                    }
                }
            }
        }
        Command::Attack { units: ${v}ids, target: ${v}target } => {
            // a monster that's there: this player's warriors set on it (and
            // its pawns walk to it); anything else, nothing
            let ${v}at = ${!units}.iter().find(|unit| unit.id == *${v}target && unit.owner == MONSTERS).map(|unit| unit.pos);
            if let Some(${v}at) = ${v}at {
                for ${v}unit in ${!units}.iter_mut() {
                    let ${v}ordered = ${v}ids.contains(&${v}unit.id)
                        && ${v}unit.owner == ${!player}
                        && matches!(${v}unit.kind, UnitKind::Pawn | UnitKind::Warrior);
                    if ${v}ordered {
                        let ${v}warrior = ${v}unit.kind == UnitKind::Warrior;
                        ${v}unit.target = ${v}at;
                        ${v}unit.chase_at = ${v}at;
                        ${v}unit.path.clear();
                        ${v}unit.repath = true;
                        ${v}unit.builds = None;
                        ${v}unit.foe = if ${v}warrior { Some(*${v}target) } else { None };
                        ${v}unit.striking = false;
                        ${v}unit.marching = !${v}warrior;
                        ${v}unit.heading = None;
                    }
                }
            }
        }
    }

EOF
