#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} TributePops View Now

cat << EOF

    // each tribute just paid (watch-tribute.sh): a gold "+10" over its
    // house, on a dark shadow (TRIBUTE_SHADOW down and right, to stand out
    // on the grass), floating up and fading out over TRIBUTE_POP_SECS
    for (${v}at, ${v}when) in ${!tribute_pops}.iter() {
        let ${v}age = ((${!now} - ${v}when) / TRIBUTE_POP_SECS).clamp(0.0, 1.0) as f32;
        let ${v}text = format!("+{}", TRIBUTE);
        let ${v}dims = measure_text(&${v}text, None, 28, 1.0);
        let ${v}x = ${v}at.x - ${!view}.x - ${v}dims.width / 2.0;
        let ${v}y = ${v}at.y - ${!view}.y - 200.0 - 48.0 * ${v}age;
        let ${v}alpha = 1.0 - ${v}age;
        draw_text(&${v}text, ${v}x + TRIBUTE_SHADOW, ${v}y + TRIBUTE_SHADOW, 28.0, Color::new(0.12, 0.08, 0.02, 0.85 * ${v}alpha));
        draw_text(&${v}text, ${v}x, ${v}y, 28.0, Color::new(1.0, 0.85, 0.3, ${v}alpha));
    }

EOF
