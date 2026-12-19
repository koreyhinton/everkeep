#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Grid Owner Blocked

cat << EOF

    // A sim step, before finding a path for a unit of Owner's: Blocked (a
    // PathGrid, declared here) is Grid with the cells under every unit on
    // the other side that's standing still blocked too (each cell its body,
    // UNIT_RADIUS around its feet, reaches into), so paths go around them.
    // Both players' units are one side and the monsters the other, so
    // rivals never block each other's paths. Grid itself stays terrain and
    // buildings: units come and go, so they're only in this copy.
    let mut ${!blocked} = PathGrid { w: ${!grid}.w, h: ${!grid}.h, blocked: ${!grid}.blocked.clone() };
    for ${v}unit in ${!units}.iter() {
        let ${v}enemy = (${v}unit.owner == MONSTERS) != (${!owner} == MONSTERS);
        if ${v}enemy && ${v}unit.dir == Vec2::ZERO {
            // (a negative coordinate saturates to cell 0)
            let ${v}x0 = ((${v}unit.pos.x - UNIT_RADIUS) / CELL) as usize;
            let ${v}y0 = ((${v}unit.pos.y - UNIT_RADIUS) / CELL) as usize;
            let ${v}x1 = (((${v}unit.pos.x + UNIT_RADIUS) / CELL) as usize).min(${!blocked}.w - 1);
            let ${v}y1 = (((${v}unit.pos.y + UNIT_RADIUS) / CELL) as usize).min(${!blocked}.h - 1);
            for ${v}cy in ${v}y0..=${v}y1 {
                for ${v}cx in ${v}x0..=${v}x1 {
                    ${!blocked}.blocked[${v}cy * ${!blocked}.w + ${v}cx] = true;
                }
            }
        }
    }

EOF
