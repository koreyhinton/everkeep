#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Unit

cat << EOF

    // the sheet the Unit draws (Unit::sheet, an index into UNIT_SHEETS, or
    // into MONSTER_SHEETS for a monster: its three, standing, running and
    // striking). A warrior strikes, runs or stands. A pawn or villager working uses its tool (a
    // builder hammers); carrying, it holds its load; otherwise it runs or
    // stands, holding its tool if it has one
    let ${v}tool = ${!unit}.tool as usize; // 0 none, then axe, hammer, knife, pickaxe
    let ${v}load = match ${!unit}.tool {
        Tool::Pickaxe => 0, // gold
        Tool::Axe => 1,     // wood
        _ => 2,             // meat
    };
    ${!unit}.sheet = if ${!unit}.owner == MONSTERS {
        let ${v}doing = if ${!unit}.striking { 2 } else { ${!unit}.running as usize };
        (${!unit}.kind as usize - UnitKind::TorchGoblin as usize) * 3 + ${v}doing
    } else if ${!unit}.kind == UnitKind::Warrior && ${!unit}.striking {
        WARRIOR_ATTACK_SHEET
    } else if ${!unit}.kind == UnitKind::Warrior {
        20 + ${!unit}.running as usize
    } else if ${!unit}.working {
        match ${!unit}.tool {
            Tool::Axe => 11,
            Tool::Knife => 12,
            Tool::Pickaxe => 13,
            _ => 2,
        }
    } else if ${!unit}.carrying {
        if ${!unit}.running { 17 + ${v}load } else { 14 + ${v}load }
    } else if ${v}tool > 0 {
        if ${!unit}.running { 6 + ${v}tool } else { 2 + ${v}tool }
    } else {
        ${!unit}.running as usize
    };

EOF
