#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings MonstersKilled Stats

cat << EOF

    // each player's end-game statistics (Stats, per player), from the sim's
    // state: villagers protected (living), houses protected (standing and
    // finished), monsters killed, and the city's value: what everything
    // still standing cost, buildings (finished or not, and their finished
    // upgrades) and units, plus
    // VILLAGER_APPRAISAL a villager
    ${!stats} = [Stats::default(); 2];
    for ${v}unit in ${!units}.iter() {
        let ${v}owner = ${v}unit.owner.min(1);
        match ${v}unit.kind {
            UnitKind::Villager => {
                ${!stats}[${v}owner].villagers += 1;
                ${!stats}[${v}owner].city_value += VILLAGER_COST + VILLAGER_APPRAISAL;
            }
            UnitKind::Warrior => ${!stats}[${v}owner].city_value += WARRIOR_COST,
            UnitKind::Pawn => ${!stats}[${v}owner].city_value += PAWN_COST,
            // the monsters are nobody's
            UnitKind::TorchGoblin | UnitKind::SpearGoblin | UnitKind::Gnoll | UnitKind::Bear | UnitKind::Troll | UnitKind::SlingshotGnome | UnitKind::HexShaman | UnitKind::Minotaur => {}
        }
    }
    for ${v}building in ${!buildings}.iter() {
        let ${v}owner = ${v}building.owner.min(1);
        let ${v}info = &BUILDING_INFO[${v}building.kind as usize];
        if ${v}building.kind == BuildingKind::House && ${v}building.built >= ${v}info.build_ticks {
            ${!stats}[${v}owner].houses += 1;
        }
        ${!stats}[${v}owner].city_value += ${v}info.cost;
        ${!stats}[${v}owner].city_value += ${v}info.upgrades[..${v}building.level].iter().map(|upgrade| upgrade.cost).sum::<u32>();
    }
    for ${v}player in 0..2 {
        ${!stats}[${v}player].monsters_killed = ${!monsters_killed}[${v}player];
    }

EOF
