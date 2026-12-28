#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Projectiles Units Buildings MonstersKilled Blasts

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
    // One with a splash (a Shaman's hex) explodes where it lands, its
    // target there or not: every player's pawn and warrior but its target
    // within its splash of the ground under it takes its damage too, and a
    // Blast goes there (Blasts, aged a tick here and gone at BLAST_TICKS).
    for ${v}blast in ${!blasts}.iter_mut() {
        ${v}blast.ticks += 1;
    }
    ${!blasts}.retain(|blast| blast.ticks < BLAST_TICKS);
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
        if ${v}lands && ${v}shot.splash > 0.0 {
            let ${v}ground = ${v}shot.pos + vec2(0.0, BODY_HEIGHT);
            for ${v}other in ${!units}.iter_mut() {
                let ${v}caught = matches!(${v}other.kind, UnitKind::Pawn | UnitKind::Warrior)
                    && ${v}other.id != ${v}shot.target
                    && (${v}other.pos - ${v}ground).length() <= ${v}shot.splash;
                if ${v}caught {
                    let ${v}max_hp = UNIT_INFO[${v}other.kind as usize].max_hp;
                    ${v}other.wounds = (${v}other.wounds + ${v}shot.damage).min(${v}max_hp);
                    ${v}other.hit_by = Some(${v}shot.shooter);
                }
            }
            ${!blasts}.push(Blast { kind: ${v}shot.kind, pos: ${v}ground, ticks: 0 });
        }
        !${v}lands
    });

EOF
