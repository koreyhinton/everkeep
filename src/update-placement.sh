#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing Outbox View QuestsToggle Units Me Buildings Grid PlacingOk

cat << EOF

    // while placing: PlacingOk says whether the building can go under the
    // mouse (can_place, the sim's own check), for draw-placement.sh to tint
    // the ghost. A left press on the map where it can go orders it built
    // there, by this player's selected pawns; where it can't, nothing
    // happens and placing goes on. A right press cancels. A press on the
    // HUD (such as the click on "Build Main Hall" that started placing) or
    // on the quest bubble's toggle doesn't place.
    if let Some(${v}kind) = ${!placing} {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}at = (vec2(${v}mouse_x, ${v}mouse_y) + ${!view}).round();
        ${!placing_ok} = can_place(${v}kind, ${v}at, ${!me}, &${!units}, &${!buildings}, &${!grid});
    }
    if ${!placing}.is_some() {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}on_toggle = ${!quests_toggle}.contains(vec2(${v}mouse_x, ${v}mouse_y));
        let ${v}on_map = ${v}mouse_y < screen_height() - HUD_H && !${v}on_toggle;
        if is_mouse_button_pressed(MouseButton::Left) && ${v}on_map && ${!placing_ok} {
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
