#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings MonstersKilled Projectiles

cat << EOF

    // A sim step, each tick after fly.sh: the blows. Unit by unit in order,
    // one striking (update-fights.sh) whose cooldown is over hits its foe,
    // if it's still in reach: its UNIT_INFO damage, and the foe knows who
    // hit it (hit_by), and a monster's killing blow by a player's unit
    // counts for that player (MonstersKilled). A ranged kind (its UNIT_INFO
    // missile) throws instead: its missile goes in Projectiles, to hit when
    // it lands (fly.sh). A monster's foe can be a building, struck the same
    // way when its footprint is in reach: it takes the damage (and is
    // destroyed in update-buildings.sh). Then the dead (wounds up to their
    // max_hp, from blows or from what landed) are gone.
    for ${v}i in 0..${!units}.len() {
        ${!units}[${v}i].cooldown = ${!units}[${v}i].cooldown.saturating_sub(1);
        let ${v}info = &UNIT_INFO[${!units}[${v}i].kind as usize];
        let ${v}foe = ${!units}[${v}i].foe.and_then(|id| ${!units}.iter().position(|unit| unit.id == id));
        let ${v}ready = ${!units}[${v}i].striking && ${!units}[${v}i].cooldown == 0 && ${v}info.damage > 0;
        if let Some(${v}j) = ${v}foe.filter(|_| ${v}ready) {
            let ${v}in_reach = (${!units}[${v}j].pos - ${!units}[${v}i].pos).length() <= ${v}info.reach;
            let ${v}max_hp = UNIT_INFO[${!units}[${v}j].kind as usize].max_hp;
            if ${v}in_reach && ${!units}[${v}j].wounds < ${v}max_hp {
                ${!units}[${v}i].cooldown = ${v}info.cooldown;
                if let Some(${v}kind) = ${v}info.missile {
                    ${!projectiles}.push(Projectile {
                        kind: ${v}kind,
                        owner: ${!units}[${v}i].owner,
                        shooter: ${!units}[${v}i].id,
                        target: ${!units}[${v}j].id,
                        pos: ${!units}[${v}i].pos - vec2(0.0, THROW_HEIGHT),
                        to: ${!units}[${v}j].pos - vec2(0.0, BODY_HEIGHT),
                        damage: ${v}info.damage,
                    });
                } else {
                    ${!units}[${v}j].wounds = (${!units}[${v}j].wounds + ${v}info.damage).min(${v}max_hp);
                    ${!units}[${v}j].hit_by = Some(${!units}[${v}i].id);
                    let ${v}killer = ${!units}[${v}i].owner;
                    if ${!units}[${v}j].wounds >= ${v}max_hp && ${!units}[${v}j].owner == MONSTERS && ${v}killer < MONSTERS {
                        ${!monsters_killed}[${v}killer] += 1;
                    }
                }
            }
        }
        // a building it fights
        let ${v}site = ${!units}[${v}i].foe.and_then(|id| ${!buildings}.iter().position(|building| building.id == id));
        if let Some(${v}k) = ${v}site.filter(|_| ${v}ready) {
            let ${v}building = &mut ${!buildings}[${v}k];
            let ${v}hitbox = ${v}building.hitbox;
            let ${v}rect = Rect::new(${v}building.pos.x + ${v}hitbox.x, ${v}building.pos.y + ${v}hitbox.y, ${v}hitbox.w, ${v}hitbox.h);
            let ${v}pos = ${!units}[${v}i].pos;
            let ${v}gap = ${v}pos.clamp(vec2(${v}rect.x, ${v}rect.y), vec2(${v}rect.right(), ${v}rect.bottom())) - ${v}pos;
            let ${v}max_hp = BUILDING_INFO[${v}building.kind as usize].max_hp;
            if ${v}gap.length() <= ${v}info.reach && ${v}building.wounds < ${v}max_hp {
                ${!units}[${v}i].cooldown = ${v}info.cooldown;
                if let Some(${v}kind) = ${v}info.missile {
                    ${!projectiles}.push(Projectile {
                        kind: ${v}kind,
                        owner: ${!units}[${v}i].owner,
                        shooter: ${!units}[${v}i].id,
                        target: ${v}building.id,
                        pos: ${v}pos - vec2(0.0, THROW_HEIGHT),
                        to: ${v}building.pos + vec2(0.0, ${v}hitbox.y / 2.0),
                        damage: ${v}info.damage,
                    });
                } else {
                    ${v}building.wounds = (${v}building.wounds + ${v}info.damage).min(${v}max_hp);
                }
            }
        }
    }
    ${!units}.retain(|unit| unit.wounds < UNIT_INFO[unit.kind as usize].max_hp);

EOF
