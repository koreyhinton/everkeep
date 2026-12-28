#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Out HadHall Ticks

cat << EOF

    // A sim step, each tick after update-buildings.sh: who's out. A player
    // who's had a finished hall is out once no hall of theirs stands
    // (destroyed or sold; one going up counts as standing); before that,
    // once they have no units and no buildings. Out (Out, the tick), their
    // village falls: every building of theirs is wounded to its max_hp, so
    // update-buildings.sh brings it down next tick as a ruin, with its
    // villagers, and their pawns and warriors are gone.
    for ${v}player in 0..2usize {
        let ${v}finished_hall = ${!buildings}.iter().any(|building| {
            building.owner == ${v}player
                && building.kind == BuildingKind::MainHall
                && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
        });
        if ${v}finished_hall {
            ${!had_hall}[${v}player] = true;
        }
        let ${v}hall = ${!buildings}.iter().any(|building| building.owner == ${v}player && building.kind == BuildingKind::MainHall);
        let ${v}anything = ${!units}.iter().any(|unit| unit.owner == ${v}player)
            || ${!buildings}.iter().any(|building| building.owner == ${v}player);
        let ${v}falls = ${!out}[${v}player].is_none() && ((${!had_hall}[${v}player] && !${v}hall) || !${v}anything);
        if ${v}falls {
            ${!out}[${v}player] = Some(${!ticks});
            for ${v}building in ${!buildings}.iter_mut().filter(|building| building.owner == ${v}player) {
                ${v}building.wounds = BUILDING_INFO[${v}building.kind as usize].max_hp;
            }
            // villagers go with their houses (any without one go now)
            ${!units}.retain(|unit| unit.owner != ${v}player || (unit.kind == UnitKind::Villager && unit.home.is_some()));
        }
    }

EOF
