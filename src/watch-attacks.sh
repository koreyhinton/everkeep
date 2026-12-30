#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Me Ticks SeenWounds Attacks AttackLast AttackAlarm Horn

cat << EOF

    // Local, each frame after the sim: is this player (Me) being attacked?
    // A building or unit of theirs whose wounds went up since they were last
    // seen (SeenWounds) was hit: the minimap pings there (Attacks), a hit
    // within ATTACK_MERGE of a ping renewing it, and a ping goes
    // ATTACK_PING_TICKS after its last hit. A hit after ATTACK_QUIET_TICKS
    // without one (AttackLast) is a new attack: the alarm goes off
    // (AttackAlarm, for draw-attack-warning.sh's banner) and the horn sounds
    // (Horn, this frame). Timed by the sim's clock (Ticks), so a pause stops
    // it too; one first seen already hurt isn't a hit.
    ${!horn} = false;
    let mut ${v}seen: Vec<(u32, u32)> = vec![];
    let mut ${v}hit_at: Vec<Vec2> = vec![];
    let ${v}things = ${!units}
        .iter()
        .filter(|unit| unit.owner == ${!me})
        .map(|unit| (unit.id, unit.wounds, unit.pos))
        .chain(${!buildings}.iter().filter(|building| building.owner == ${!me}).map(|building| (building.id, building.wounds, building.pos)));
    for (${v}id, ${v}wounds, ${v}pos) in ${v}things {
        let ${v}before = ${!seen_wounds}.iter().find(|seen| seen.0 == ${v}id).map(|seen| seen.1);
        if ${v}before.is_some_and(|before| ${v}wounds > before) {
            ${v}hit_at.push(${v}pos);
        }
        ${v}seen.push((${v}id, ${v}wounds));
    }
    ${!seen_wounds} = ${v}seen;
    for ${v}at in ${v}hit_at.iter() {
        let ${v}near = ${!attacks}.iter_mut().find(|ping| ping.0.distance(*${v}at) <= ATTACK_MERGE);
        match ${v}near {
            Some(${v}ping) => ${v}ping.1 = ${!ticks},
            None => ${!attacks}.push((*${v}at, ${!ticks})),
        }
    }
    ${!attacks}.retain(|ping| ${!ticks}.saturating_sub(ping.1) < ATTACK_PING_TICKS);
    if !${v}hit_at.is_empty() {
        if ${!attack_last}.is_none_or(|last| ${!ticks}.saturating_sub(last) >= ATTACK_QUIET_TICKS) {
            ${!attack_alarm} = Some(${!ticks});
            ${!horn} = true;
        }
        ${!attack_last} = Some(${!ticks});
    }

EOF
