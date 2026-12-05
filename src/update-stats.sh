#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} StatsToggle StatsOpen Took

cat << EOF

    // a left press on the Stats toggle opens the stats panel; while it's
    // open, a left press anywhere closes it. Took says this press was the
    // panel's, so main.sh keeps it from the map (selecting, placing,
    // ordering, the minimap).
    ${!took} = false;
    if is_mouse_button_pressed(MouseButton::Left) {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}on_toggle = ${!stats_toggle}.contains(vec2(${v}mouse_x, ${v}mouse_y));
        ${!took} = ${v}on_toggle || ${!stats_open};
        ${!stats_open} = ${v}on_toggle && !${!stats_open};
    }

EOF
