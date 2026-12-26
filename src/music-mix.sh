#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Mix Night DeltaT

cat << EOF

    // Local: the crossfade between the battle's music (Mix 0) and the
    // night's (Mix 1), stepped toward Night by DeltaT / MUSIC_FADE_SECS
    // each frame, never past either end
    let ${v}goal: f32 = if ${!night} { 1.0 } else { 0.0 };
    let ${v}step = ${!delta_t} / MUSIC_FADE_SECS;
    ${!mix} = if ${!mix} < ${v}goal { (${!mix} + ${v}step).min(${v}goal) } else { (${!mix} - ${v}step).max(${v}goal) };

EOF
