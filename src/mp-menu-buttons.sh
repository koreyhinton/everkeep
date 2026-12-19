#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} MenuButtons

cat << EOF

    // the multiplayer menu's buttons, stacked in the middle of the screen,
    // under its title (draw-notice.sh)
    let ${v}w = (screen_width() - 32.0).min(320.0);
    let ${v}h = ((screen_height() - 100.0) / 4.0 - 12.0).min(52.0);
    ${!menu_buttons} = [
        ("Quick match", MenuAction::Join(JoinBy::Quick)),
        ("Play with a friend", MenuAction::Join(JoinBy::Private)),
        ("Enter code", MenuAction::Join(JoinBy::Code)),
        ("Back", MenuAction::Back),
    ]
    .into_iter()
    .enumerate()
    .map(|(i, (label, action))| MenuButton {
        rect: Rect::new(
            (screen_width() - ${v}w) / 2.0,
            screen_height() / 2.0 + 30.0 + (i as f32 - 2.0) * (${v}h + 12.0),
            ${v}w,
            ${v}h,
        ),
        label: label.to_string(),
        action,
        enabled: true,
    })
    .collect();

EOF
