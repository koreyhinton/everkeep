#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing BuildingTextures PlacingOk

cat << EOF

    // while placing, a see-through building follows the mouse, where a
    // click would build it (the mouse is its bottom-center). BuildingTextures
    // is this player's (a house shows House1; its picture is picked when
    // it's placed).
    if let Some(${v}kind) = ${!placing} {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        draw_texture(
            &${!building_textures}[BUILDING_INFO[${v}kind as usize].texture],
            ${v}mouse_x + BUILDING_INFO[${v}kind as usize].texture_offset.x,
            ${v}mouse_y + BUILDING_INFO[${v}kind as usize].texture_offset.y,
            // red where it can't go (PlacingOk, from can-place.sh)
            if ${!placing_ok} { Color::new(1.0, 1.0, 1.0, 0.5) } else { Color::new(1.0, 0.3, 0.3, 0.6) },
        );
    }

EOF
