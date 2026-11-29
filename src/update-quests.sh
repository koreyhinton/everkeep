#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} QuestsToggle ObjectivesOpen

cat << EOF

    // a left press on the quest bubble's toggle opens or closes it.
    // update-select.sh, update-placement.sh and update-orders.sh ignore
    // presses on the toggle, so this click does nothing else.
    if is_mouse_button_pressed(MouseButton::Left) {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        if ${!quests_toggle}.contains(vec2(${v}mouse_x, ${v}mouse_y)) {
            ${!objectives_open} = !${!objectives_open};
        }
    }

EOF
