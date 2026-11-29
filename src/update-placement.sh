#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing Outbox View QuestsToggle Units Me

cat << EOF

    // while placing, a left press on the map orders the building built at
    // the mouse, by this player's selected pawns; a right press cancels. A press on the HUD (such as the click on
    // "Build Main Hall" that started placing) or on the quest bubble's
    // toggle doesn't place.
    if ${!placing}.is_some() {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}on_toggle = ${!quests_toggle}.contains(vec2(${v}mouse_x, ${v}mouse_y));
        let ${v}on_map = ${v}mouse_y < screen_height() - HUD_H && !${v}on_toggle;
        if is_mouse_button_pressed(MouseButton::Left) && ${v}on_map {
            if let Some(${v}kind) = ${!placing} {
                let ${v}pawns: Vec<u32> = ${!units}
                    .iter()
                    .filter(|unit| unit.selected && unit.owner == ${!me})
                    .map(|unit| unit.id)
                    .collect();
                ${!outbox}.push(Command::PlaceBuilding {
                    kind: ${v}kind,
                    x: (${v}mouse_x + ${!view}.x).round() as i32,
                    y: (${v}mouse_y + ${!view}.y).round() as i32,
                    pawns: ${v}pawns,
                });
            }
            ${!placing} = None;
        }
        if is_mouse_button_pressed(MouseButton::Right) {
            ${!placing} = None;
        }
    }

EOF
