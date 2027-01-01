#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Me Now SeenTribute TributePops

cat << EOF

    // Local, each frame: Me's villagers paying their tribute. A villager's
    // tribute count goes back up when it pays (update-villagers.sh), so one
    // above what it was last frame (SeenTribute) has just paid: a "+10"
    // pops up from its house (TributePops: where, and when, Now, from
    // get_time), for draw-tribute.sh, until TRIBUTE_POP_SECS have passed.
    let mut ${v}seen: Vec<(u32, u32)> = vec![];
    for ${v}unit in ${!units}.iter().filter(|unit| unit.owner == ${!me} && unit.kind == UnitKind::Villager) {
        let ${v}house = ${!buildings}.iter().find(|building| Some(building.id) == ${v}unit.home);
        let ${v}before = ${!seen_tribute}.iter().find(|(id, _)| *id == ${v}unit.id).map(|(_, tribute)| *tribute);
        if let (Some(${v}house), Some(${v}before)) = (${v}house, ${v}before) {
            if ${v}unit.tribute > ${v}before {
                ${!tribute_pops}.push((${v}house.pos, ${!now}));
            }
        }
        ${v}seen.push((${v}unit.id, ${v}unit.tribute));
    }
    ${!seen_tribute} = ${v}seen;
    ${!tribute_pops}.retain(|(_, at)| ${!now} - at < TRIBUTE_POP_SECS);

EOF
