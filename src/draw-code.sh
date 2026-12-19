#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Code CodeError MenuButtons

cat << EOF

    // the Enter code screen, above its keys (code-buttons.sh): a title, a
    // box for each of the code's letters, and what was wrong with the last
    // one, on a dark strip so it's easy to read over the grass
    let ${v}keys_top = ${!menu_buttons}.iter().map(|button| button.rect.y).fold(screen_height(), f32::min);
    for (${v}text, ${v}size, ${v}y, ${v}color) in [
        ("Enter your friend's code", 30.0, ${v}keys_top - 98.0, WHITE),
        (${!code_error}.as_str(), 24.0, ${v}keys_top - 12.0, YELLOW),
    ] {
        if !${v}text.is_empty() {
            let ${v}fits = (${v}size * (screen_width() - 32.0) / measure_text(${v}text, None, ${v}size as u16, 1.0).width).min(${v}size).floor();
            let ${v}dims = measure_text(${v}text, None, ${v}fits as u16, 1.0);
            if ${v}text == ${!code_error}.as_str() {
                draw_rectangle((screen_width() - ${v}dims.width) / 2.0 - 8.0, ${v}keys_top - 34.0, ${v}dims.width + 16.0, 30.0, Color::from_rgba(40, 34, 28, 235));
            }
            draw_text(${v}text, (screen_width() - ${v}dims.width) / 2.0, ${v}y, ${v}fits, ${v}color);
        }
    }
    for ${v}i in 0..CODE_LENGTH {
        let ${v}x = screen_width() / 2.0 + (${v}i as f32 - CODE_LENGTH as f32 / 2.0) * 46.0 + 3.0;
        let ${v}y = ${v}keys_top - 84.0;
        draw_rectangle(${v}x, ${v}y, 40.0, 46.0, Color::from_rgba(40, 34, 28, 235));
        let ${v}letter: String = ${!code}.chars().skip(${v}i).take(1).collect();
        if !${v}letter.is_empty() {
            let ${v}dims = measure_text(&${v}letter, None, 40, 1.0);
            draw_text(&${v}letter, ${v}x + (40.0 - ${v}dims.width) / 2.0, ${v}y + (46.0 - ${v}dims.height) / 2.0 + ${v}dims.offset_y, 40.0, WHITE);
        }
    }

EOF
