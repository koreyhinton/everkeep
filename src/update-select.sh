#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} DragStart Units Buildings View Me QuestsToggle LastClick

cat << EOF

    // A left click or drag on the map selects this player's units and
    // buildings; units win, so buildings are only selected when no unit is.
    // Only selectable units count: villagers work on their own.
    // - A drag selects everything it touches: units by hitbox, buildings by
    //   their picture.
    // - A click (moving less than DRAG_THRESHOLD) selects the one thing under
    //   the mouse, the one drawn in front (lowest feet), or nothing.
    // - A second click on the same unit or building within
    //   DOUBLE_CLICK_SECS (a double click, or a double tap) selects every
    //   one of the player's of its kind on screen (above the HUD): units by
    //   hitbox, buildings by picture. LastClick keeps what was clicked (units
    //   and buildings share ids) and when (get_time, local).
    // A press on the HUD or the quest bubble's toggle starts neither, so
    // clicking a button keeps the selection.
    if is_mouse_button_pressed(MouseButton::Left) {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}on_toggle = ${!quests_toggle}.contains(vec2(${v}mouse_x, ${v}mouse_y));
        if ${v}mouse_y < screen_height() - HUD_H && !${v}on_toggle {
            ${!drag_start} = Some(vec2(${v}mouse_x, ${v}mouse_y));
        }
    }

    if is_mouse_button_released(MouseButton::Left) {
        if let Some(${v}start) = ${!drag_start} {
            let (${v}end_x, ${v}end_y) = mouse_position();
            let ${v}click = vec2(${v}end_x, ${v}end_y).distance(${v}start) < DRAG_THRESHOLD;
            // the drag, and the click's point, in world space
            let ${v}box = Rect::new(
                ${v}start.x.min(${v}end_x) + ${!view}.x,
                ${v}start.y.min(${v}end_y) + ${!view}.y,
                (${v}end_x - ${v}start.x).abs(),
                (${v}end_y - ${v}start.y).abs(),
            );
            let ${v}point = vec2(${v}end_x, ${v}end_y) + ${!view};

            // a click: the unit, else the building, under the point that's
            // drawn in front (on equal feet, the later one draws on top)
            let mut ${v}clicked_unit: Option<u32> = None;
            let mut ${v}clicked_building: Option<u32> = None;
            let mut ${v}front = f32::MIN;
            for ${v}unit in ${!units}.iter() {
                let ${v}rect = Rect::new(
                    ${v}unit.pos.x + ${v}unit.hitbox.x,
                    ${v}unit.pos.y + ${v}unit.hitbox.y,
                    ${v}unit.hitbox.w,
                    ${v}unit.hitbox.h,
                );
                if ${v}unit.owner == ${!me} && ${v}rect.contains(${v}point) && ${v}unit.pos.y >= ${v}front && ${v}unit.kind != UnitKind::Villager {
                    ${v}clicked_unit = Some(${v}unit.id);
                    ${v}front = ${v}unit.pos.y;
                }
            }
            ${v}front = f32::MIN;
            let ${v}now = get_time();
            for ${v}building in ${!buildings}.iter() {
                let ${v}picture = Rect::new(
                    ${v}building.pos.x + BUILDING_INFO[${v}building.kind as usize].texture_offset.x,
                    ${v}building.pos.y + BUILDING_INFO[${v}building.kind as usize].texture_offset.y,
                    BUILDING_INFO[${v}building.kind as usize].texture_size.x,
                    BUILDING_INFO[${v}building.kind as usize].texture_size.y,
                );
                if ${v}building.owner == ${!me} && ${v}picture.contains(${v}point) && ${v}building.pos.y >= ${v}front {
                    ${v}clicked_building = Some(${v}building.id);
                    ${v}front = ${v}building.pos.y;
                }
            }

            // a double click on a unit or a building: its kind, and the screen
            let ${v}clicked_building = ${v}clicked_building.filter(|_| ${v}click && ${v}clicked_unit.is_none());
            let ${v}clicked = ${v}clicked_unit.filter(|_| ${v}click).or(${v}clicked_building);
            let ${v}again = ${!last_click}
                .is_some_and(|(id, at)| Some(id) == ${v}clicked && ${v}now - at <= DOUBLE_CLICK_SECS);
            let ${v}double_unit_kind = ${!units}
                .iter()
                .find(|unit| ${v}again && Some(unit.id) == ${v}clicked_unit)
                .map(|unit| unit.kind);
            let ${v}double_kind = ${!buildings}
                .iter()
                .find(|building| ${v}again && Some(building.id) == ${v}clicked_building)
                .map(|building| building.kind);
            let ${v}screen = Rect::new(${!view}.x, ${!view}.y, screen_width(), screen_height() - HUD_H);
            // the next click is a double click only on this one, soon
            ${!last_click} = ${v}clicked.filter(|_| !${v}again).map(|id| (id, ${v}now));

            let mut ${v}any_unit = false;
            for ${v}unit in ${!units}.iter_mut() {
                let ${v}rect = Rect::new(
                    ${v}unit.pos.x + ${v}unit.hitbox.x,
                    ${v}unit.pos.y + ${v}unit.hitbox.y,
                    ${v}unit.hitbox.w,
                    ${v}unit.hitbox.h,
                );
                let ${v}hit = if let Some(${v}kind) = ${v}double_unit_kind {
                    ${v}unit.kind == ${v}kind && ${v}rect.overlaps(&${v}screen)
                } else if ${v}click {
                    ${v}clicked_unit == Some(${v}unit.id)
                } else {
                    ${v}box.overlaps(&${v}rect)
                };
                ${v}unit.selected = ${v}unit.owner == ${!me} && ${v}hit && ${v}unit.kind != UnitKind::Villager;
                ${v}any_unit = ${v}any_unit || ${v}unit.selected;
            }

            for ${v}building in ${!buildings}.iter_mut() {
                let ${v}picture = Rect::new(
                    ${v}building.pos.x + BUILDING_INFO[${v}building.kind as usize].texture_offset.x,
                    ${v}building.pos.y + BUILDING_INFO[${v}building.kind as usize].texture_offset.y,
                    BUILDING_INFO[${v}building.kind as usize].texture_size.x,
                    BUILDING_INFO[${v}building.kind as usize].texture_size.y,
                );
                let ${v}hit = if let Some(${v}kind) = ${v}double_kind {
                    ${v}building.kind == ${v}kind && ${v}picture.overlaps(&${v}screen)
                } else if ${v}click {
                    ${v}clicked_building == Some(${v}building.id)
                } else {
                    ${v}box.overlaps(&${v}picture)
                };
                ${v}building.selected = !${v}any_unit && ${v}building.owner == ${!me} && ${v}hit;
            }

            ${!drag_start} = None;
        }
    }

EOF
