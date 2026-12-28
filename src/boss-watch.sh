#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Light Ticks BossWoke BossShown BossLast BossFell

cat << EOF

    // Local, each frame after the fog: the map's boss (Unit::boss) as this
    // player sees it. It's in sight where its feet's fog cell is at least
    // half lit (Light, as draw-world.sh), and awake with a foe or a blow
    // wound up. Its big bar shows (BossShown) while it's both, and BossWoke
    // keeps the tick it first was, for its banner. BossLast keeps where it
    // stands while in sight; once it's gone from there, it fell there
    // (BossFell, at Ticks). Out of sight, it's forgotten, so a boss dying
    // unseen leaves no body.
    let ${v}boss = ${!units}.iter().find(|unit| unit.boss);
    ${!boss_shown} = false;
    if let Some(${v}unit) = ${v}boss {
        let ${v}cell = ((${v}unit.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((${v}unit.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        let ${v}in_sight = ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5;
        let ${v}awake = ${v}unit.foe.is_some() || ${v}unit.winding > 0;
        ${!boss_shown} = ${v}in_sight && ${v}awake;
        if ${!boss_shown} && ${!boss_woke}.is_none() {
            ${!boss_woke} = Some(${!ticks});
        }
        ${!boss_last} = Some((${v}unit.pos, ${v}unit.flip, ${v}unit.kind)).filter(|_| ${v}in_sight);
    } else if let Some((${v}pos, ${v}flip, ${v}kind)) = ${!boss_last}.take() {
        ${!boss_fell} = Some((${v}pos, ${v}flip, ${v}kind, ${!ticks}));
    }

EOF
