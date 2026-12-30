#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Grid

cat << EOF

    // A sim step, after update-units.sh: units take up space. Each pair of
    // units closer than 2 * UNIT_RADIUS is pushed apart, pair by pair in
    // the units' order, so every player's sim agrees.
    // - Sides: both players' units are one side (rivals don't block each
    //   other), and the monsters are the other.
    // - Who gives way: villagers and working pawns never do. Otherwise,
    //   between two units on the same side, a walking unit doesn't give way
    //   to one standing still (it slides past, pushing that one aside), and
    //   between the two sides, one standing still doesn't give way to a
    //   walking one (it can't be walked through). Two that are both walking,
    //   or both standing, share it. A boss never gives way to the other
    //   side: the players' units always do.
    // - How far: the other side's overlap is pushed apart all at once, the
    //   same side's by TEAM_PUSH of it a tick.
    // - Never into a blocked cell or out of the world: a push that would
    //   go there slides along one axis instead, or doesn't happen.
    // - A unit pushed while standing still stays where it was pushed, and
    //   one pushed on the last leg of its walk within 2 * UNIT_RADIUS of its
    //   target stops there (its spot is taken), so units come to rest
    //   instead of walking back into each other. Not a unit sent to build,
    //   which has to stand at its site.
    let ${v}count = ${!units}.len();
    for ${v}i in 0..${v}count {
        for ${v}j in (${v}i + 1)..${v}count {
            let ${v}gap = ${!units}[${v}j].pos - ${!units}[${v}i].pos;
            let ${v}dist = ${v}gap.length();
            let ${v}overlap = 2.0 * UNIT_RADIUS - ${v}dist;
            if ${v}overlap > 0.0 {
                // the way from i to j; units on the same spot part along x
                let ${v}away = if ${v}dist > 0.001 { ${v}gap / ${v}dist } else { Vec2::X };
                let ${v}enemies = (${!units}[${v}i].owner == MONSTERS) != (${!units}[${v}j].owner == MONSTERS);
                let ${v}anchored_i = ${!units}[${v}i].kind == UnitKind::Villager || ${!units}[${v}i].working;
                let ${v}anchored_j = ${!units}[${v}j].kind == UnitKind::Villager || ${!units}[${v}j].working;
                let ${v}walking_i = ${!units}[${v}i].dir != Vec2::ZERO;
                let ${v}walking_j = ${!units}[${v}j].dir != Vec2::ZERO;
                let ${v}yields_i = !${v}anchored_i
                    && if ${v}enemies {
                        !${!units}[${v}i].boss && (${v}anchored_j || ${!units}[${v}j].boss || !(!${v}walking_i && ${v}walking_j))
                    } else {
                        !(${v}walking_i && !${v}walking_j)
                    };
                let ${v}yields_j = !${v}anchored_j
                    && if ${v}enemies {
                        !${!units}[${v}j].boss && (${v}anchored_i || ${!units}[${v}i].boss || !(!${v}walking_j && ${v}walking_i))
                    } else {
                        !(${v}walking_j && !${v}walking_i)
                    };
                let ${v}yielders = ${v}yields_i as u8 + ${v}yields_j as u8;
                let ${v}part = if ${v}enemies { 1.0 } else { TEAM_PUSH };
                let ${v}each = if ${v}yielders > 0 { ${v}overlap * ${v}part / ${v}yielders as f32 } else { 0.0 };
                let ${v}pushes = [
                    (${v}i, -${v}away * ${v}each * ${v}yields_i as u8 as f32),
                    (${v}j, ${v}away * ${v}each * ${v}yields_j as u8 as f32),
                ];
                for (${v}k, ${v}by) in ${v}pushes {
                    let ${v}from = ${!units}[${v}k].pos;
                    // the whole push, or else along x or y alone, whichever
                    // first lands in an open cell inside the world
                    let ${v}tries = [${v}from + ${v}by, ${v}from + vec2(${v}by.x, 0.0), ${v}from + vec2(0.0, ${v}by.y)];
                    let mut ${v}to = ${v}from;
                    let mut ${v}found = ${v}by == Vec2::ZERO;
                    for ${v}try in ${v}tries {
                        let ${v}inside = ${v}try.x >= 0.0
                            && ${v}try.y >= 0.0
                            && ((${v}try.x / CELL) as usize) < ${!grid}.w
                            && ((${v}try.y / CELL) as usize) < ${!grid}.h;
                        let ${v}open = ${v}inside
                            && !${!grid}.blocked[(${v}try.y / CELL) as usize * ${!grid}.w + (${v}try.x / CELL) as usize];
                        if !${v}found && ${v}open {
                            ${v}to = ${v}try;
                            ${v}found = true;
                        }
                    }
                    let ${v}unit = &mut ${!units}[${v}k];
                    if ${v}to != ${v}from {
                        let ${v}last_leg = ${v}unit.path.is_empty();
                        let ${v}standing = ${v}unit.dir == Vec2::ZERO;
                        let ${v}near = (${v}unit.target - ${v}to).length() < 2.0 * UNIT_RADIUS;
                        ${v}unit.pos = ${v}to;
                        if ${v}unit.builds.is_none() && ${v}last_leg && (${v}standing || ${v}near) {
                            ${v}unit.target = ${v}to;
                        }
                    }
                }
            }
        }
    }

EOF
