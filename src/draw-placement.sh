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
            &${!building_textures}[${v}kind.texture_index(0)],
            ${v}mouse_x + ${v}kind.texture_offset().x,
            ${v}mouse_y + ${v}kind.texture_offset().y,
            // red where it can't go (update-placement.sh's PlacingOk)
            if ${!placing_ok} { Color::new(1.0, 1.0, 1.0, 0.5) } else { Color::new(1.0, 0.3, 0.3, 0.6) },
        );
    }

EOF
