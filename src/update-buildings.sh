#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Props Grid NextId Rng Gold Ruins

cat << EOF

    // A sim step: buildings go up and train, a tick at a time. Units and
    // buildings are Vecs, worked through in order, so every player's sim
    // agrees.
    // - Building: an unfinished building gains a tick while one of its
    //   owner's units sent to build it (builds) stands still within
    //   BUILD_REACH of its footprint. Those units are working (this tick);
    //   once it's finished, they're free again.
    //   A house, once finished, brings out its first villager for free.
    // - Training: a building's training counts down, and at 0 what it
    //   trains steps out just in front of it: a hall's pawn, a barracks'
    //   warrior, or a house's villager, who lives there and gets a random
    //   tool (from Rng), one nobody in the house has yet.
    // - Upgrading: a building's upgrading counts down, and at 0 it's a level
    //   up (with that level's archer, which is only drawn).
    // - Selling: a building coming down counts down its selling. A house's
    //   bought villagers leave first, one every VILLAGER_SELL_TICKS (the
    //   last one in Units first), each paying back VILLAGER_COST as it
    //   goes; its free villager (the one left) stays. When it's down it's
    //   gone, with its free villager and its yard's props (their ground
    //   freed, and its own), and its owner gets back what it cost, its
    //   upgrades too. Its
    //   builders are free again.
    // - Destroyed: a building whose wounds reach its BUILDING_INFO max_hp
    //   (from the monsters, strike.sh and fly.sh) is gone the same way, at
    //   once and paying nothing back, and with every villager living in it.
    //   It leaves a Ruin, burning for RUIN_TICKS.
    // (A villager's working is its chore's, from update-villagers.sh.)
    for ${v}unit in ${!units}.iter_mut() {
        if ${v}unit.kind == UnitKind::Pawn {
            ${v}unit.working = false;
        }
    }
    for ${v}ruin in ${!ruins}.iter_mut() {
        ${v}ruin.ticks = ${v}ruin.ticks.saturating_sub(1);
    }
    ${!ruins}.retain(|ruin| ruin.ticks > 0);
    // (its id, and whether it was destroyed rather than sold)
    let mut ${v}down: Vec<(u32, bool)> = vec![];
    for ${v}building in ${!buildings}.iter_mut() {
        if ${v}building.wounds >= BUILDING_INFO[${v}building.kind as usize].max_hp {
            ${v}down.push((${v}building.id, true));
        } else if ${v}building.selling > 0 {
            ${v}building.selling -= 1;
            // a villager's turn to leave: each VILLAGER_SELL_TICKS step down
            // to the building's own sell_ticks. There's one step for each
            // bought villager (apply-command.sh), so the free one is left.
            let ${v}base = BUILDING_INFO[${v}building.kind as usize].sell_ticks;
            let ${v}leaves = ${v}building.selling >= ${v}base
                && (${v}building.selling - ${v}base) % VILLAGER_SELL_TICKS == 0;
            let ${v}leaving = ${!units}.iter().rposition(|unit| unit.home == Some(${v}building.id));
            if let (true, Some(${v}i)) = (${v}leaves, ${v}leaving) {
                ${!units}.remove(${v}i);
                ${!gold}[${v}building.owner] += VILLAGER_COST;
            }
            if ${v}building.selling == 0 {
                ${v}down.push((${v}building.id, false));
            }
        }
    }
    for (${v}id, ${v}destroyed) in ${v}down {
        if let Some(${v}i) = ${!buildings}.iter().position(|building| building.id == ${v}id) {
            let ${v}gone = ${!buildings}.remove(${v}i);
            // sold, its bought villagers have all left by now (and it
            // couldn't train more while coming down), and its free villager
            // goes with it; destroyed, they all do
            if ${v}destroyed {
                ${!ruins}.push(Ruin { owner: ${v}gone.owner, pos: ${v}gone.pos, hitbox: ${v}gone.hitbox, ticks: RUIN_TICKS });
            } else {
                ${!gold}[${v}gone.owner] += BUILDING_INFO[${v}gone.kind as usize].cost;
                ${!gold}[${v}gone.owner] +=
                    BUILDING_INFO[${v}gone.kind as usize].upgrades[..${v}gone.level].iter().map(|upgrade| upgrade.cost).sum::<u32>();
            }
            ${!units}.retain(|unit| unit.home != Some(${v}id));
            for ${v}unit in ${!units}.iter_mut() {
                if ${v}unit.builds == Some(${v}id) {
                    ${v}unit.builds = None;
                }
            }
            // free its ground, and its yard's trees' and gold stones'
            let mut ${v}freed: Vec<Rect> = vec![Rect::new(
                ${v}gone.pos.x + ${v}gone.hitbox.x,
                ${v}gone.pos.y + ${v}gone.hitbox.y,
                ${v}gone.hitbox.w,
                ${v}gone.hitbox.h,
            )];
            for ${v}prop in ${!props}.iter().filter(|prop| prop.house == ${v}id && prop.kind != PropKind::Sheep) {
                ${v}freed.push(Rect::new(
                    ${v}prop.pos.x + PROP_BLOCK.x,
                    ${v}prop.pos.y + PROP_BLOCK.y,
                    PROP_BLOCK.w,
                    PROP_BLOCK.h,
                ));
            }
            for ${v}rect in ${v}freed {
                for ${v}cy in (${v}rect.y / CELL).floor().max(0.0) as usize..((${v}rect.bottom() / CELL).ceil().max(0.0) as usize).min(${!grid}.h) {
                    for ${v}cx in (${v}rect.x / CELL).floor().max(0.0) as usize..((${v}rect.right() / CELL).ceil().max(0.0) as usize).min(${!grid}.w) {
                        ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx] = false;
                    }
                }
            }
            ${!props}.retain(|prop| prop.house != ${v}id);
        }
    }
    // (owner, where it wants to step out, what, its house if a villager)
    let mut ${v}spawns: Vec<(usize, Vec2, UnitKind, u32)> = vec![];
    for ${v}building in ${!buildings}.iter_mut() {
        if ${v}building.built < BUILDING_INFO[${v}building.kind as usize].build_ticks && ${v}building.selling == 0 {
            let ${v}rect = Rect::new(
                ${v}building.pos.x + ${v}building.hitbox.x,
                ${v}building.pos.y + ${v}building.hitbox.y,
                ${v}building.hitbox.w,
                ${v}building.hitbox.h,
            );
            let mut ${v}any = false;
            for ${v}unit in ${!units}.iter_mut() {
                // the gap from the unit's feet to the footprint, 0 inside it
                let ${v}dx = (${v}rect.x - ${v}unit.pos.x).max(${v}unit.pos.x - ${v}rect.right()).max(0.0);
                let ${v}dy = (${v}rect.y - ${v}unit.pos.y).max(${v}unit.pos.y - ${v}rect.bottom()).max(0.0);
                let ${v}at_work = ${v}unit.builds == Some(${v}building.id)
                    && ${v}unit.owner == ${v}building.owner
                    && ${v}unit.pos == ${v}unit.target
                    && vec2(${v}dx, ${v}dy).length() <= BUILD_REACH;
                if ${v}at_work {
                    ${v}unit.working = true;
                    ${v}any = true;
                }
            }
            if ${v}any {
                ${v}building.built += 1;
            }
            if ${v}building.built >= BUILDING_INFO[${v}building.kind as usize].build_ticks {
                for ${v}unit in ${!units}.iter_mut() {
                    if ${v}unit.builds == Some(${v}building.id) {
                        ${v}unit.builds = None;
                    }
                }
                // a house's free villager
                if ${v}building.kind == BuildingKind::House {
                    ${v}spawns.push((${v}building.owner, ${v}building.pos + vec2(0.0, 48.0), UnitKind::Villager, ${v}building.id));
                }
            }
        }
    }

    for ${v}building in ${!buildings}.iter_mut() {
        if ${v}building.upgrading > 0 {
            ${v}building.upgrading -= 1;
            if ${v}building.upgrading == 0 {
                ${v}building.level += 1;
            }
        }
    }
    for ${v}building in ${!buildings}.iter_mut() {
        if let (true, Some(${v}trains)) = (${v}building.training > 0, BUILDING_INFO[${v}building.kind as usize].trains) {
            ${v}building.training -= 1;
            if ${v}building.training == 0 {
                // just in front of the building, spread a little so units
                // trained one after another don't stack
                let ${v}spread = ((${!next_id} + ${v}spawns.len() as u32) % 5) as f32 - 2.0;
                ${v}spawns.push((
                    ${v}building.owner,
                    ${v}building.pos + vec2(${v}spread * 40.0, 48.0),
                    ${v}trains,
                    ${v}building.id,
                ));
            }
        }
    }
    for (${v}owner, ${v}want, ${v}kind, ${v}from) in ${v}spawns {
        // on the nearest open cell to that spot (by distance, then index),
        // never under a building or in the trees: the spot itself if its
        // cell is open, else that cell's center
        let ${v}want = ${v}want.clamp(Vec2::ZERO, vec2(WORLD_W - 1.0, WORLD_H - 1.0));
        let ${v}want_x = ((${v}want.x / CELL) as usize).min(${!grid}.w.saturating_sub(1));
        let ${v}want_y = ((${v}want.y / CELL) as usize).min(${!grid}.h.saturating_sub(1));
        let mut ${v}best = (usize::MAX, usize::MAX);
        let mut ${v}spot: Option<Vec2> = None;
        for ${v}cy in ${v}want_y.saturating_sub(8)..(${v}want_y + 9).min(${!grid}.h) {
            for ${v}cx in ${v}want_x.saturating_sub(8)..(${v}want_x + 9).min(${!grid}.w) {
                let ${v}i = ${v}cy * ${!grid}.w + ${v}cx;
                let ${v}d = ${v}cx.abs_diff(${v}want_x).pow(2) + ${v}cy.abs_diff(${v}want_y).pow(2);
                if !${!grid}.blocked[${v}i] && (${v}d, ${v}i) < ${v}best {
                    ${v}best = (${v}d, ${v}i);
                    ${v}spot = Some(if ${v}d == 0 {
                        ${v}want
                    } else {
                        vec2((${v}cx as f32 + 0.5) * CELL, (${v}cy as f32 + 0.5) * CELL)
                    });
                }
            }
        }
        if let Some(${v}pos) = ${v}spot {
            let mut ${v}unit = Unit { id: ${!next_id}, owner: ${v}owner, pos: ${v}pos, target: ${v}pos, kind: ${v}kind, ..NEW_PAWN };
            if ${v}kind == UnitKind::Villager {
                let ${v}free: Vec<Tool> = TOOLS
                    .into_iter()
                    .filter(|tool| !${!units}.iter().any(|unit| unit.home == Some(${v}from) && unit.tool == *tool))
                    .collect();
                let ${v}choices = if ${v}free.is_empty() { TOOLS.to_vec() } else { ${v}free };
                // one random pick (models.sh's SplitMix64 step)
                ${!rng} = ${!rng}.wrapping_add(RNG_GAMMA);
                let mut ${v}z = (${!rng} ^ (${!rng} >> 30)).wrapping_mul(RNG_MIX1);
                ${v}z = (${v}z ^ (${v}z >> 27)).wrapping_mul(RNG_MIX2);
                let ${v}pick = ${v}z ^ (${v}z >> 31);
                ${v}unit.tool = ${v}choices[(${v}pick % ${v}choices.len() as u64) as usize];
                ${v}unit.home = Some(${v}from);
                ${v}unit.chore = Chore::Resting;
                ${v}unit.timer = REST_TURNS;
                ${v}unit.tribute = TRIBUTE_TURNS;
            }
            ${!units}.push(${v}unit);
            ${!next_id} += 1;
        }
    }

EOF
