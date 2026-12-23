#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing View DeltaT

cat << EOF

    // Local: while placing, the mouse in the band along the map's bottom
    // edge (PLACING_EDGE above the HUD, down to the HUD's empty top 8 px,
    // above its minimap and buttons) scrolls the view down, so ground the
    // HUD covers comes up where the building can go (update-scroll.sh, later
    // in the frame, keeps the view in the world). It's the only edge that scrolls, and only while placing: the
    // HUD hides ground only there, and only placing needs a spot under it.
    let (_, ${v}mouse_y) = mouse_position();
    let ${v}hud_top = screen_height() - HUD_H;
    let ${v}in_band = ${v}mouse_y >= ${v}hud_top - PLACING_EDGE && ${v}mouse_y < ${v}hud_top + 8.0;
    if ${!placing}.is_some() && ${v}in_band {
        ${!view}.y += PLACING_SCROLL * ${!delta_t};
    }

EOF
