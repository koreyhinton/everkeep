#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing Outbox GhostPos QuestsToggle Units Me PlacingOk

cat << EOF

    // while placing: PlacingOk says whether the building can go at GhostPos
    // (where the ghost is: under the mouse, or snapped onto a plot beside a
    // house, by snap-plot.sh; set by main.sh with can-place.sh, the sim's
    // own check, and draw-placement.sh tints the ghost by it). A left press on
    // the map where it can go orders it built at GhostPos, by this player's selected
    // pawns; where it can't, nothing happens and placing goes on. A right press cancels. A press on the
    // HUD (such as the click on "Build Main Hall" that started placing) or
    // on the quest bubble's toggle doesn't place.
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
                    x: ${!ghost_pos}.x.round() as i32,
                    y: ${!ghost_pos}.y.round() as i32,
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
