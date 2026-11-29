#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Grid NextId

cat << EOF

    // A sim step: buildings go up and train, a tick at a time. Units and
    // buildings are Vecs, worked through in order, so every player's sim
    // agrees.
    // - Building: an unfinished building gains a tick while one of its
    //   owner's units sent to build it (builds) stands still within
    //   BUILD_REACH of its footprint. Those units are working (this tick);
    //   once it's finished, they're free again.
    // - Training: a building's training counts down, and at 0 a pawn steps
    //   out just in front of it.
    for ${v}unit in ${!units}.iter_mut() {
        ${v}unit.working = false;
    }
    for ${v}building in ${!buildings}.iter_mut() {
        if !${v}building.finished() {
            let ${v}rect = Rect::new(
                ${v}building.pos.x + ${v}building.hitbox.x,
                ${v}building.pos.y + ${v}building.hitbox.y,
                ${v}building.hitbox.w,
                ${v}building.hitbox.h,
            );
            let mut ${v}any = false;
            for ${v}unit in ${!units}.iter_mut() {
                // the gap from the unit's feet to the footprint, 0 inside it
                let ${v}dx = (${v}rect.x - ${v}unit.pos.x).max(${v}unit.pos.x - ${v}rect.right()).max(0.0);
                let ${v}dy = (${v}rect.y - ${v}unit.pos.y).max(${v}unit.pos.y - ${v}rect.bottom()).max(0.0);
                let ${v}at_work = ${v}unit.builds == Some(${v}building.id)
                    && ${v}unit.owner == ${v}building.owner
                    && ${v}unit.pos == ${v}unit.target
                    && vec2(${v}dx, ${v}dy).length() <= BUILD_REACH;
                if ${v}at_work {
                    ${v}unit.working = true;
                    ${v}any = true;
                }
            }
            if ${v}any {
                ${v}building.built += 1;
            }
            if ${v}building.finished() {
                for ${v}unit in ${!units}.iter_mut() {
                    if ${v}unit.builds == Some(${v}building.id) {
                        ${v}unit.builds = None;
                    }
                }
            }
        }
    }

    let mut ${v}spawns: Vec<(usize, Vec2)> = vec![]; // (owner, where it wants to step out)
    for ${v}building in ${!buildings}.iter_mut() {
        if ${v}building.training > 0 {
            ${v}building.training -= 1;
            if ${v}building.training == 0 {
                // just in front of the hall, spread a little so pawns
                // trained one after another don't stack
                let ${v}spread = ((${!next_id} + ${v}spawns.len() as u32) % 5) as f32 - 2.0;
                ${v}spawns.push((${v}building.owner, ${v}building.pos + vec2(${v}spread * 40.0, 48.0)));
            }
        }
    }
    for (${v}owner, ${v}want) in ${v}spawns {
        // on the nearest open cell to that spot (by distance, then index),
        // never under a building or in the trees: the spot itself if its
        // cell is open, else that cell's center
        let ${v}want = ${v}want.clamp(Vec2::ZERO, vec2(WORLD_W - 1.0, WORLD_H - 1.0));
        let ${v}want_x = ((${v}want.x / CELL) as usize).min(${!grid}.w.saturating_sub(1));
        let ${v}want_y = ((${v}want.y / CELL) as usize).min(${!grid}.h.saturating_sub(1));
        let mut ${v}best = (usize::MAX, usize::MAX);
        let mut ${v}spot: Option<Vec2> = None;
        for ${v}cy in ${v}want_y.saturating_sub(8)..(${v}want_y + 9).min(${!grid}.h) {
            for ${v}cx in ${v}want_x.saturating_sub(8)..(${v}want_x + 9).min(${!grid}.w) {
                let ${v}i = ${v}cy * ${!grid}.w + ${v}cx;
                let ${v}d = ${v}cx.abs_diff(${v}want_x).pow(2) + ${v}cy.abs_diff(${v}want_y).pow(2);
                if !${!grid}.blocked[${v}i] && (${v}d, ${v}i) < ${v}best {
                    ${v}best = (${v}d, ${v}i);
                    ${v}spot = Some(if ${v}d == 0 {
                        ${v}want
                    } else {
                        vec2((${v}cx as f32 + 0.5) * CELL, (${v}cy as f32 + 0.5) * CELL)
                    });
                }
            }
        }
        if let Some(${v}pos) = ${v}spot {
            ${!units}.push(Unit {
                id: ${!next_id},
                owner: ${v}owner,
                pos: ${v}pos,
                target: ${v}pos,
                dir: Vec2::ZERO,
                speed: UNIT_SPEED,
                hitbox: UNIT_HITBOX,
                selected: false,
                flip: false,
                running: false,
                frame: Rect::new(0.0, 0.0, 0.0, 0.0),
                path: vec![],
                repath: false,
                builds: None,
                working: false,
            });
            ${!next_id} += 1;
        }
    }

EOF
