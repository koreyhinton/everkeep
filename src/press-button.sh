#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} MenuButtons Held Pressed

cat << EOF

    // the multiplayer screens' buttons act when a left press that began on
    // one ends on it. Waiting for the release keeps it from also clicking
    // the main menu's buttons, which act on one, and needing the press keeps
    // the click that closes the preamble from typing a letter. Held is the
    // button the press began on, kept between frames. (A quick tap can press
    // and release in one frame.)
    let mut ${!pressed}: Option<MenuAction> = None;
    let (${v}mouse_x, ${v}mouse_y) = mouse_position();
    let ${v}under = ${!menu_buttons}
        .iter()
        .find(|button| button.enabled && button.rect.contains(vec2(${v}mouse_x, ${v}mouse_y)))
        .map(|button| button.action);
    if is_mouse_button_pressed(MouseButton::Left) {
        ${!held} = ${v}under;
    }
    if is_mouse_button_released(MouseButton::Left) {
        if ${!held} == ${v}under {
            ${!pressed} = ${v}under;
        }
        ${!held} = None;
    }

EOF
