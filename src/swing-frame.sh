#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Unit Swing

cat << EOF

    // after update-unit-frame.sh: mid-swing (Swing, the ticks into it, from
    // unit-sheet.sh), the Unit draws its striking sheet's frame for that
    // moment, so the blow connects on the tick strike.sh lands it. Local:
    // only the look.
    if let Some(${v}ticks) = ${!swing} {
        let (${v}frames, ${v}size, ${v}fps) = if ${!unit}.owner == MONSTERS {
            let ${v}sheet = MONSTER_SHEETS[${!unit}.sheet];
            (${v}sheet.1, ${v}sheet.2, ${v}sheet.3)
        } else {
            (UNIT_SHEETS[${!unit}.sheet].1, 192.0, UNIT_SHEET_FPS)
        };
        let ${v}frame = (${v}ticks * ${v}fps as u32 / 60).min(${v}frames - 1);
        ${!unit}.frame = Rect::new(${v}frame as f32 * ${v}size, 0.0, ${v}size, ${v}size);
    }

EOF
