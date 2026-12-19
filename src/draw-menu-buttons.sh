#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} MenuButtons

cat << EOF

    // the multiplayer screens' buttons, like the HUD's: greyed out when
    // disabled, and each label shrinks to fit its button
    for ${v}button in ${!menu_buttons}.iter() {
        let ${v}rect = ${v}button.rect;
        let ${v}color = if ${v}button.enabled {
            Color::from_rgba(70, 145, 155, 255)
        } else {
            Color::from_rgba(90, 90, 90, 255)
        };
        draw_rectangle(${v}rect.x, ${v}rect.y, ${v}rect.w, ${v}rect.h, ${v}color);
        let ${v}label_size = (30.0 * (${v}rect.w - 8.0) / measure_text(&${v}button.label, None, 30, 1.0).width).min(30.0).min(${v}rect.h - 8.0);
        let ${v}dims = measure_text(&${v}button.label, None, ${v}label_size as u16, 1.0);
        draw_text(
            &${v}button.label,
            ${v}rect.x + (${v}rect.w - ${v}dims.width) / 2.0,
            ${v}rect.y + (${v}rect.h - ${v}dims.height) / 2.0 + ${v}dims.offset_y,
            ${v}label_size.floor(),
            WHITE,
        );
    }

EOF
