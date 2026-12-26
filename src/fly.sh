#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Projectiles Units Buildings MonstersKilled

cat << EOF

    // A sim step, each tick before strike.sh: what's in flight (arrows from
    // shoot.sh, a gnoll's bones from strike.sh) flies a tick, in order. Each
    // heads for its target's body (BODY_HEIGHT above its feet) while the
    // target's there, at its PROJECTILE_INFO speed. Reaching it, it lands:
    // it's gone, and a target still standing takes its damage and knows who
    // shot it (hit_by), and a monster's killing blow by a player's arrow
    // counts for that player (MonstersKilled). A building it's thrown at
    // (by a monster, at a building it fights, which stays put) takes its
    // damage. The dead are removed in
    // strike.sh, and what's destroyed in update-buildings.sh.
    ${!projectiles}.retain_mut(|${v}shot| {
        let ${v}target = ${!units}.iter_mut().find(|unit| unit.id == ${v}shot.target);
        let ${v}site = ${!buildings}.iter_mut().find(|building| building.id == ${v}shot.target);
        if let Some(${v}unit) = ${v}target.as_ref() {
            ${v}shot.to = ${v}unit.pos - vec2(0.0, BODY_HEIGHT);
        }
        let ${v}step = PROJECTILE_INFO[${v}shot.kind as usize].speed * TICK_SECS;
        let ${v}left = ${v}shot.to - ${v}shot.pos;
        let ${v}lands = ${v}left.length() <= ${v}step;
        ${v}shot.pos = if ${v}lands { ${v}shot.to } else { ${v}shot.pos + ${v}left.normalize() * ${v}step };
        if let Some(${v}unit) = ${v}target.filter(|_| ${v}lands) {
            let ${v}max_hp = UNIT_INFO[${v}unit.kind as usize].max_hp;
            if ${v}unit.wounds < ${v}max_hp {
                ${v}unit.wounds = (${v}unit.wounds + ${v}shot.damage).min(${v}max_hp);
                ${v}unit.hit_by = Some(${v}shot.shooter);
                if ${v}unit.wounds >= ${v}max_hp && ${v}unit.owner == MONSTERS && ${v}shot.owner < MONSTERS {
                    ${!monsters_killed}[${v}shot.owner] += 1;
                }
            }
        }
        if let Some(${v}building) = ${v}site.filter(|_| ${v}lands) {
            let ${v}max_hp = BUILDING_INFO[${v}building.kind as usize].max_hp;
            ${v}building.wounds = (${v}building.wounds + ${v}shot.damage).min(${v}max_hp);
        }
        !${v}lands
    });

EOF
