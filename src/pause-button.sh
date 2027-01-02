#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} MenuButtons

cat << EOF

    // the pause button, in the map's top-left corner above the stats
    // panel's toggle (hud-layout.sh; the online status line starts right of
    // it, and the quest bubble has the top-right), so a phone (with no
    // Escape key) can pause, and save
    ${!menu_buttons}.push(MenuButton {
        rect: Rect::new(10.0, 14.0, 44.0, 44.0),
        label: "II".to_string(),
        action: MenuAction::Pause,
        enabled: true,
    });

EOF
