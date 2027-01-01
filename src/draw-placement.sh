#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing BuildingTextures PlacingOk View GhostPos GhostSnapped Plots

cat << EOF

    // while placing, a see-through building where a click would build it:
    // GhostPos (in the world, its bottom-center), under the mouse or
    // snapped onto a plot beside a house (snap-plot.sh). BuildingTextures
    // is this player's (a house shows House1; its picture is picked when
    // it's placed). Placing a house, each free plot (Plots) shows as a
    // faint gold outline of the ground a house there takes (its footprint
    // and the row yard in front), and a ghost snapped onto one glows gold.
    if let Some(${v}kind) = ${!placing} {
        for ${v}plot in ${!plots}.iter() {
            draw_rectangle_lines(
                ${v}plot.x - ${!view}.x + ROW_HOUSE_GROUND.x,
                ${v}plot.y - ${!view}.y + ROW_HOUSE_GROUND.y,
                ROW_HOUSE_GROUND.w,
                ROW_HOUSE_GROUND.h,
                2.0,
                Color::new(1.0, 0.82, 0.3, 0.45),
            );
        }
        // red where it can't go (PlacingOk, from can-place.sh)
        let ${v}tint = if !${!placing_ok} {
            Color::new(1.0, 0.3, 0.3, 0.6)
        } else if ${!ghost_snapped} {
            Color::new(1.0, 0.85, 0.35, 0.75)
        } else {
            Color::new(1.0, 1.0, 1.0, 0.5)
        };
        draw_texture(
            &${!building_textures}[BUILDING_INFO[${v}kind as usize].texture],
            ${!ghost_pos}.x - ${!view}.x + BUILDING_INFO[${v}kind as usize].texture_offset.x,
            ${!ghost_pos}.y - ${!view}.y + BUILDING_INFO[${v}kind as usize].texture_offset.y,
            ${v}tint,
        );
    }

EOF
