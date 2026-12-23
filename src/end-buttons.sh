#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Outcome MenuButtons

cat << EOF

    // the end screen's buttons, side by side along the bottom of the screen
    // (draw-outcome.sh draws above them): Continue, only when the game was
    // won, and Main menu
    let ${v}actions: Vec<(&str, MenuAction)> = if ${!outcome} == Outcome::Won {
        vec![("Continue", MenuAction::Continue), ("Main menu", MenuAction::Back)]
    } else {
        vec![("Main menu", MenuAction::Back)]
    };
    let ${v}count = ${v}actions.len() as f32;
    let ${v}w = ((screen_width() - 16.0 * (${v}count + 1.0)) / ${v}count).min(180.0);
    let ${v}left = (screen_width() - (${v}w * ${v}count + 16.0 * (${v}count - 1.0))) / 2.0;
    ${!menu_buttons} = ${v}actions
        .iter()
        .enumerate()
        .map(|(i, (label, action))| MenuButton {
            rect: Rect::new(${v}left + (${v}w + 16.0) * i as f32, screen_height() - 16.0 - 48.0, ${v}w, 48.0),
            label: label.to_string(),
            action: *action,
            enabled: true,
        })
        .collect();

EOF
