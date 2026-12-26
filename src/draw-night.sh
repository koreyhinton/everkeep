#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Darkness

cat << EOF

    // the night over the map area (not the HUD): NIGHT_TINT, as dark as
    // night-state.sh's Darkness, and nothing by day
    if ${!darkness} > 0.0 {
        draw_rectangle(
            0.0,
            0.0,
            screen_width(),
            screen_height() - HUD_H,
            Color { a: NIGHT_TINT.a * ${!darkness}, ..NIGHT_TINT },
        );
    }

EOF
