#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units

cat << EOF

    // A sim step, each tick before update-units.sh: who fights whom, and
    // walking into reach. Everything is decided from where the units stood
    // at the start of the tick, unit by unit in order, so every player's sim
    // agrees. (strike.sh then deals the blows.)
    // - A lair is bothered when one of its monsters was hit, or one of the
    //   players' pawns or warriors is within ALERT_RADIUS of one of its
    //   monsters (half that walking under a Move order). Its monsters
    //   without a foe then each take the nearest pawn or warrior in
    //   MONSTER_SIGHT. Villagers are never fought.
    // - A monster past LEASH from its post gives up and goes back, fighting
    //   nothing on the way. One with no foe left goes back too.
    // - A warrior keeps its foe until it's dead or out of its owner's sight
    //   (no unit of theirs within SIGHT_RANGE of it, as the fog shows it,
    //   but from the sim's units only).
    //   Not under a Move order (marching), one without a foe fights back
    //   when hit, or takes on a monster in its reach, or, under an
    //   attack-move order (heading), within ATTACK_MOVE_SIGHT. After each
    //   fight an attack-move goes on to its heading, and it's done there.
    // - With a foe in reach a unit stands and strikes (striking), facing
    //   it; out of reach it walks to it: a new path (at the next turn) once
    //   the foe has moved on from where it set out for, else straight on.
    let ${v}snap: Vec<(u32, usize, UnitKind, Vec2, bool)> =
        ${!units}.iter().map(|unit| (unit.id, unit.owner, unit.kind, unit.pos, unit.marching)).collect();
    let ${v}lairs = ${!units}.iter().filter(|unit| unit.owner == MONSTERS).map(|unit| unit.lair + 1).max().unwrap_or(0);
    let mut ${v}bothered = vec![false; ${v}lairs];
    for ${v}monster in ${!units}.iter().filter(|unit| unit.owner == MONSTERS) {
        let ${v}near = ${v}snap.iter().any(|(_, owner, kind, pos, marching)| {
            let ${v}alert = if *marching { ALERT_RADIUS / 2.0 } else { ALERT_RADIUS };
            *owner != MONSTERS
                && matches!(kind, UnitKind::Pawn | UnitKind::Warrior)
                && (*pos - ${v}monster.pos).length() < ${v}alert
        });
        if ${v}near || ${v}monster.hit_by.is_some() {
            ${v}bothered[${v}monster.lair] = true;
        }
    }
    for ${v}unit in ${!units}.iter_mut() {
        let ${v}info = &UNIT_INFO[${v}unit.kind as usize];
        let ${v}monster = ${v}unit.owner == MONSTERS;
        let ${v}warrior = ${v}unit.kind == UnitKind::Warrior && !${v}monster;
        let ${v}had_foe = ${v}unit.foe.is_some();
        // its foe, if it's still there and still worth fighting: a monster's
        // in its MONSTER_SIGHT, a warrior's in its owner's sight
        let ${v}keep = ${v}unit.foe.and_then(|id| ${v}snap.iter().find(|other| other.0 == id)).is_some_and(|other| {
            let ${v}seen = ${v}snap.iter().any(|mine| mine.1 == ${v}unit.owner && (mine.3 - other.3).length() <= SIGHT_RANGE);
            if ${v}monster { (other.3 - ${v}unit.pos).length() <= MONSTER_SIGHT } else { ${v}seen }
        });
        if !${v}keep || !(${v}monster || ${v}warrior) {
            ${v}unit.foe = None;
        }
        if ${v}warrior && ${v}unit.marching && ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
            ${v}unit.marching = false;
        }
        if ${v}monster && ${v}unit.returning && (${v}unit.post - ${v}unit.pos).length() <= 2.0 * UNIT_RADIUS {
            ${v}unit.returning = false;
            ${v}unit.target = ${v}unit.pos;
            ${v}unit.path.clear();
        }
        let ${v}leashed = ${v}monster && (${v}unit.post - ${v}unit.pos).length() > LEASH;
        if ${v}monster && !${v}unit.returning && !${v}leashed && ${v}unit.foe.is_none() && ${v}bothered[${v}unit.lair] {
            let mut ${v}best = MONSTER_SIGHT;
            for (${v}id, ${v}owner, ${v}kind, ${v}pos, _) in ${v}snap.iter() {
                let ${v}dist = (*${v}pos - ${v}unit.pos).length();
                let ${v}prey = *${v}owner != MONSTERS && matches!(${v}kind, UnitKind::Pawn | UnitKind::Warrior);
                if ${v}prey && ${v}dist <= ${v}best {
                    ${v}best = ${v}dist;
                    ${v}unit.foe = Some(*${v}id);
                }
            }
        }
        let ${v}homeless = ${v}monster && ${v}unit.foe.is_none() && (${v}unit.post - ${v}unit.pos).length() > 2.0 * UNIT_RADIUS;
        if ${v}monster && !${v}unit.returning && (${v}leashed || (${v}homeless && ${v}had_foe)) {
            ${v}unit.foe = None;
            ${v}unit.returning = true;
            ${v}unit.target = ${v}unit.post;
            ${v}unit.chase_at = ${v}unit.post;
            ${v}unit.path.clear();
            ${v}unit.repath = true;
        }
        if ${v}warrior && !${v}unit.marching && ${v}unit.foe.is_none() {
            let ${v}hitter = ${v}unit.hit_by.filter(|id| ${v}snap.iter().any(|other| other.0 == *id && other.1 == MONSTERS));
            let mut ${v}best = if ${v}unit.heading.is_some() { ATTACK_MOVE_SIGHT } else { ${v}info.reach };
            let mut ${v}near: Option<u32> = None;
            for (${v}id, ${v}owner, _, ${v}pos, _) in ${v}snap.iter() {
                let ${v}dist = (*${v}pos - ${v}unit.pos).length();
                if *${v}owner == MONSTERS && ${v}dist <= ${v}best {
                    ${v}best = ${v}dist;
                    ${v}near = Some(*${v}id);
                }
            }
            ${v}unit.foe = ${v}hitter.or(${v}near);
            if ${v}unit.foe.is_some() {
                ${v}unit.builds = None;
                ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
            }
        }
        if let Some(${v}heading) = ${v}unit.heading.filter(|_| ${v}warrior && ${v}unit.foe.is_none()) {
            if ${v}had_foe {
                ${v}unit.target = ${v}heading;
                ${v}unit.path.clear();
                ${v}unit.repath = true;
            } else if ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
                ${v}unit.heading = None;
            }
        }
        // into reach, or striking
        ${v}unit.striking = false;
        if let Some(${v}foe_pos) = ${v}unit.foe.and_then(|id| ${v}snap.iter().find(|other| other.0 == id)).map(|other| other.3) {
            if (${v}foe_pos - ${v}unit.pos).length() <= ${v}info.reach {
                ${v}unit.striking = true;
                ${v}unit.target = ${v}unit.pos;
                ${v}unit.path.clear();
                ${v}unit.flip = ${v}foe_pos.x < ${v}unit.pos.x;
            } else if (${v}foe_pos - ${v}unit.chase_at).length() > UNIT_RADIUS {
                ${v}unit.target = ${v}foe_pos;
                ${v}unit.chase_at = ${v}foe_pos;
                ${v}unit.path.clear();
                ${v}unit.repath = true;
            } else if ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
                ${v}unit.target = ${v}foe_pos;
            }
        }
        ${v}unit.hit_by = None;
    }

EOF
