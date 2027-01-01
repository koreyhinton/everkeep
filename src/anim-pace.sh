#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Unit FrameTime Pace

cat << EOF

    // How far Unit's animation moves on this frame (FrameTime, seconds): a
    // villager's at the pace it walks (its speed against UNIT_SPEED, so a
    // neighbor house's villagers look as busy as they are), any other
    // unit's at FrameTime. Local: only the look.
    let ${!pace}: f32 = if ${!unit}.kind == UnitKind::Villager { ${!frame_time} * ${!unit}.speed / UNIT_SPEED } else { ${!frame_time} };

EOF
