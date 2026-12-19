#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units DeltaT Grid

cat << EOF

    // walk each unit through its path's waypoints, then to its target. A
    // step never takes it from an open cell into a blocked one (a unit
    // pushed off its path, by separate-units.sh, can find a tree's corner
    // in its way): it slides along x or y alone instead. If it can't do
    // either (wedged in a corner), it asks for a new path (repath), found
    // at the next turn. One already in a blocked cell (a hall put up on it)
    // can walk out.
    for ${v}unit in ${!units}.iter_mut() {
        let ${v}next = ${v}unit.path.first().copied().unwrap_or(${v}unit.target);
        let ${v}to_next = ${v}next - ${v}unit.pos;
        if ${v}to_next.length() <= ${v}unit.speed * ${!delta_t} {
            // close enough to arrive this step: snap instead of overshooting,
            // and head for the next waypoint, if any
            ${v}unit.pos = ${v}next;
            let ${v}waypoint = !${v}unit.path.is_empty();
            if ${v}waypoint {
                ${v}unit.path.remove(0);
            } else {
                ${v}unit.dir = Vec2::ZERO;
            }
            ${v}unit.running = ${v}waypoint;
        } else {
            ${v}unit.dir = ${v}to_next.normalize();
            let ${v}step = ${v}unit.dir * (${v}unit.speed * ${!delta_t});
            let ${v}from = ${v}unit.pos;
            let ${v}tries = [${v}from + ${v}step, ${v}from + vec2(${v}step.x, 0.0), ${v}from + vec2(0.0, ${v}step.y)];
            let ${v}from_open = !${!grid}.blocked[((${v}from.y / CELL) as usize).min(${!grid}.h - 1) * ${!grid}.w
                + ((${v}from.x / CELL) as usize).min(${!grid}.w - 1)];
            let mut ${v}moved = false;
            for ${v}try in ${v}tries {
                let ${v}open = !${!grid}.blocked[((${v}try.y / CELL) as usize).min(${!grid}.h - 1) * ${!grid}.w
                    + ((${v}try.x / CELL) as usize).min(${!grid}.w - 1)];
                if !${v}moved && (${v}open || !${v}from_open) {
                    ${v}unit.pos = ${v}try;
                    ${v}moved = true;
                }
            }
            if !${v}moved {
                ${v}unit.repath = true;
            }
            ${v}unit.running = true;
            if ${v}unit.dir.x < 0.0 {
                ${v}unit.flip = true;
            } else if ${v}unit.dir.x > 0.0 {
                ${v}unit.flip = false;
            }
        }
    }

EOF
