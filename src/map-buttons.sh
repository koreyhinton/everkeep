#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Maps MenuButtons

cat << EOF

    // the map pick's buttons (GameState::PickMap): one for each of Maps, by
    // its name, then Back, stacked in the middle of the screen under its
    // title (draw-notice.sh), as the multiplayer menu's are
    let ${v}count = ${!maps}.len() + 1;
    let ${v}w = (screen_width() - 32.0).min(320.0);
    let ${v}h = ((screen_height() - 100.0) / ${v}count as f32 - 12.0).min(52.0);
    ${!menu_buttons} = ${!maps}
        .iter()
        .enumerate()
        .map(|(i, map)| (map.name.as_str(), MenuAction::PickMap(i)))
        .chain([("Back", MenuAction::Back)])
        .enumerate()
        .map(|(i, (label, action))| MenuButton {
            rect: Rect::new(
                (screen_width() - ${v}w) / 2.0,
                screen_height() / 2.0 + 30.0 + (i as f32 - ${v}count as f32 / 2.0) * (${v}h + 12.0),
                ${v}w,
                ${v}h,
            ),
            label: label.to_string(),
            action,
            enabled: true,
        })
        .collect();

EOF
