#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Buildings Units Projectiles

cat << EOF

    // A sim step, each tick: the archers on buildings (each of a building's
    // upgrades that shoots: a guard tower's, a hall's levels 2 and 3). Once
    // a building's reload is over, all its archers shoot at the monster
    // nearest it within ARCHER_RANGE of its footprint (the first, by unit
    // order, of those as near; as a monster reaches a building, so ranged
    // monsters can't outrange it), an arrow each from where it stands, and reload for
    // ARCHER_COOLDOWN ticks. The arrows fly in fly.sh. Aim is the monster it
    // last shot at, kept only while there is one in range.
    for ${v}building in ${!buildings}.iter_mut() {
        ${v}building.reload = ${v}building.reload.saturating_sub(1);
        let mut ${v}best = f32::MAX;
        let mut ${v}near: Option<(u32, Vec2)> = None;
        let ${v}hitbox = ${v}building.hitbox;
        let ${v}corner = ${v}building.pos + vec2(${v}hitbox.x, ${v}hitbox.y);
        for ${v}unit in ${!units}.iter().filter(|unit| unit.owner == MONSTERS) {
            let ${v}dist = (${v}unit.pos - ${v}unit.pos.clamp(${v}corner, ${v}corner + vec2(${v}hitbox.w, ${v}hitbox.h))).length();
            if ${v}dist <= ARCHER_RANGE && ${v}dist < ${v}best {
                ${v}best = ${v}dist;
                ${v}near = Some((${v}unit.id, ${v}unit.pos));
            }
        }
        let ${v}archers = BUILDING_INFO[${v}building.kind as usize].upgrades[..${v}building.level].iter().filter(|upgrade| upgrade.shoots);
        if ${v}near.is_none() {
            ${v}building.aim = None;
        }
        if let Some((${v}target, ${v}at)) = ${v}near.filter(|_| ${v}building.reload == 0) {
            for ${v}archer in ${v}archers {
                ${!projectiles}.push(Projectile {
                    kind: ProjectileKind::Arrow,
                    owner: ${v}building.owner,
                    shooter: ${v}building.id,
                    target: ${v}target,
                    pos: ${v}building.pos + ${v}archer.archer - vec2(0.0, THROW_HEIGHT),
                    to: ${v}at - vec2(0.0, BODY_HEIGHT),
                    damage: ARCHER_DAMAGE,
                    splash: 0.0,
                });
                ${v}building.reload = ARCHER_COOLDOWN;
                ${v}building.aim = Some(${v}target);
            }
        }
    }

EOF
