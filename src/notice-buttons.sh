#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Label MenuButtons

cat << EOF

    // the one button under a notice (draw-notice.sh), which leaves it
    ${!menu_buttons} = vec![MenuButton {
        rect: Rect::new(screen_width() / 2.0 - 90.0, screen_height() / 2.0 + 70.0, 180.0, 48.0),
        label: ${!label}.to_string(),
        action: MenuAction::Back,
        enabled: true,
    }];

EOF
