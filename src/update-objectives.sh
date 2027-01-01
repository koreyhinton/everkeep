#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Objectives MonstersKilled Objective Ticks Last Out HadHall

cat << EOF

    // A sim step: check each player's objectives. A player has built a main
    // hall, or a village house, once they own a finished one, and bought a
    // villager once a house of theirs has two (the first is free). Then the
    // path to a warrior: a finished fieldhouse, a finished barracks, and a
    // warrior of their own.
    for ${v}player in 0..2usize {
        if ${!buildings}
            .iter()
            .any(|building| building.kind == BuildingKind::MainHall && building.owner == ${v}player && building.built >= BUILDING_INFO[building.kind as usize].build_ticks)
        {
            ${!objectives}[${v}player] |= OBJ_BUILD_HALL;
        }
        if ${!buildings}
            .iter()
            .any(|building| building.kind == BuildingKind::House && building.owner == ${v}player && building.built >= BUILDING_INFO[building.kind as usize].build_ticks)
        {
            ${!objectives}[${v}player] |= OBJ_BUILD_HOUSE;
        }
        // (a house's first villager is free, so buying one makes two)
        let ${v}bought = ${!buildings}.iter().any(|building| {
            building.owner == ${v}player && ${!units}.iter().filter(|unit| unit.kind == UnitKind::Villager && unit.home == Some(building.id)).count() >= 2
        });
        if ${v}bought {
            ${!objectives}[${v}player] |= OBJ_BUY_VILLAGER;
        }
        if ${!buildings}
            .iter()
            .any(|building| building.kind == BuildingKind::Fieldhouse && building.owner == ${v}player && building.built >= BUILDING_INFO[building.kind as usize].build_ticks)
        {
            ${!objectives}[${v}player] |= OBJ_BUILD_FIELDHOUSE;
        }
        if ${!buildings}
            .iter()
            .any(|building| building.kind == BuildingKind::Barracks && building.owner == ${v}player && building.built >= BUILDING_INFO[building.kind as usize].build_ticks)
        {
            ${!objectives}[${v}player] |= OBJ_BUILD_BARRACKS;
        }
        if ${!units}.iter().any(|unit| unit.kind == UnitKind::Warrior && unit.owner == ${v}player) {
            ${!objectives}[${v}player] |= OBJ_TRAIN_WARRIOR;
        }
    }

    // The map's final objective, by its kind (Objective). Clearing: no
    // monster left (ClearAll), or none of one lair's, its raiders too
    // (ClearLair), and at least one killed (so a map without monsters is
    // never won). The monsters are everyone's, so it completes for both
    // players. Surviving: once its number of nights is over (Ticks past the
    // end of the last of them, by which-night.sh's Last), for each player
    // still in (not Out) who has had a finished hall (HadHall): a player who
    // never built one, a pawn hidden away, hasn't survived anything.
    let ${v}killed = ${!monsters_killed}.iter().sum::<u32>() > 0;
    let ${v}cleared = match ${!objective} {
        Objective::ClearAll => ${v}killed && !${!units}.iter().any(|unit| unit.owner == MONSTERS),
        Objective::ClearLair(${v}lair) => ${v}killed && !${!units}.iter().any(|unit| unit.owner == MONSTERS && unit.lair == ${v}lair),
        Objective::Survive(_) => false,
    };
    if ${v}cleared {
        ${!objectives}[0] |= OBJ_MAP_FINAL;
        ${!objectives}[1] |= OBJ_MAP_FINAL;
    }
    let ${v}outlasted = match ${!objective} {
        Objective::Survive(${v}nights) => ${!last}.is_some_and(|(n, night)| n + 1 > ${v}nights || (n + 1 == ${v}nights && ${!ticks} >= night.to)),
        _ => false,
    };
    if ${v}outlasted {
        for ${v}player in 0..2usize {
            if ${!out}[${v}player].is_none() && ${!had_hall}[${v}player] {
                ${!objectives}[${v}player] |= OBJ_MAP_FINAL;
            }
        }
    }
    // A player finds the rival's (finished or not)
    // main hall when it comes into their sight: within SIGHT_RANGE of one of
    // their units (from its feet) or buildings (from its footprint), measured
    // to the hall's footprint, as update-fog.sh draws it. Units and buildings
    // are Vecs, checked in order, so every player's sim agrees.
    for ${v}player in 0..2usize {
        if ${!objectives}[${v}player] & OBJ_FIND_RIVAL_HALL == 0 {
            let mut ${v}eyes: Vec<Rect> = vec![];
            for ${v}unit in ${!units}.iter() {
                if ${v}unit.owner == ${v}player {
                    ${v}eyes.push(Rect::new(${v}unit.pos.x, ${v}unit.pos.y, 0.0, 0.0));
                }
            }
            for ${v}building in ${!buildings}.iter() {
                if ${v}building.owner == ${v}player {
                    ${v}eyes.push(Rect::new(
                        ${v}building.pos.x + ${v}building.hitbox.x,
                        ${v}building.pos.y + ${v}building.hitbox.y,
                        ${v}building.hitbox.w,
                        ${v}building.hitbox.h,
                    ));
                }
            }
            let ${v}found = ${!buildings}.iter().any(|building| {
                let ${v}rect = Rect::new(
                    building.pos.x + building.hitbox.x,
                    building.pos.y + building.hitbox.y,
                    building.hitbox.w,
                    building.hitbox.h,
                );
                building.kind == BuildingKind::MainHall
                    && building.owner != ${v}player
                    && ${v}eyes.iter().any(|eye| {
                        // the gap between the rects, 0 if they touch
                        let ${v}dx = (eye.x - ${v}rect.right()).max(${v}rect.x - eye.right()).max(0.0);
                        let ${v}dy = (eye.y - ${v}rect.bottom()).max(${v}rect.y - eye.bottom()).max(0.0);
                        vec2(${v}dx, ${v}dy).length() <= SIGHT_RANGE
                    })
            });
            if ${v}found {
                ${!objectives}[${v}player] |= OBJ_FIND_RIVAL_HALL;
            }
        }
    }

EOF
