#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Me Light Now SeenUnits Fading

cat << EOF

    // Local, each frame: the units this player sees (its own, and others
    // where the fog at their feet is at least half lit, as draw-world.sh
    // draws them), as drawn (SeenUnits). One seen last frame and gone now
    // (killed, or gone with its house) fades out where it was (Fading, from
    // Now, get_time) for FADE_SECS. The boss falls its own way
    // (draw-boss-death.sh), and a unit not yet drawn has nothing to fade.
    let mut ${v}seen: Vec<(u32, Fading)> = vec![];
    for ${v}unit in ${!units}.iter() {
        let ${v}cell = ((${v}unit.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((${v}unit.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        let ${v}in_sight = ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5;
        if (${v}unit.owner == ${!me} || ${v}in_sight) && !${v}unit.boss && ${v}unit.frame.w > 0.0 {
            ${v}seen.push((
                ${v}unit.id,
                Fading { pos: ${v}unit.pos, owner: ${v}unit.owner, sheet: ${v}unit.sheet, frame: ${v}unit.frame, flip: ${v}unit.flip, at: ${!now} },
            ));
        }
    }
    for (${v}id, ${v}last) in ${!seen_units}.iter() {
        if !${!units}.iter().any(|unit| unit.id == *${v}id) {
            ${!fading}.push(Fading { at: ${!now}, ..*${v}last });
        }
    }
    ${!seen_units} = ${v}seen;
    ${!fading}.retain(|gone| ${!now} - gone.at < FADE_SECS);

EOF
