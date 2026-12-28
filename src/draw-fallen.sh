#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Out Ticks Me

cat << EOF

    // Local, from sim state: a banner under the raid warning's, for
    // FALLEN_BANNER_TICKS after the other player went out
    // (update-defeat.sh), while this player plays on
    let ${v}fell = ${!out}[1 - ${!me}];
    let ${v}fresh = ${v}fell.is_some_and(|tick| ${!ticks}.saturating_sub(tick) < FALLEN_BANNER_TICKS);
    if ${v}fresh && ${!out}[${!me}].is_none() {
        let ${v}text = "The other village has fallen. You play on alone.";
        let ${v}size = (30.0 * (screen_width() - 40.0) / measure_text(${v}text, None, 30, 1.0).width).min(30.0);
        let ${v}dims = measure_text(${v}text, None, ${v}size as u16, 1.0);
        let ${v}x = (screen_width() - ${v}dims.width) / 2.0;
        let ${v}y = 60.0;
        draw_rectangle(${v}x - 12.0, ${v}y, ${v}dims.width + 24.0, ${v}dims.height + 16.0, Color::from_rgba(20, 16, 12, 220));
        draw_text(${v}text, ${v}x, ${v}y + 8.0 + ${v}dims.offset_y, ${v}size, Color::from_rgba(240, 200, 120, 255));
    }

EOF
