#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units View Outbox Me Minimap QuestsToggle Moving Attacking

cat << EOF

    // a right press on the map, or on the minimap, orders this player's
    // selected units there (on the minimap, to the world point it shows),
    // or, on a monster on the map, sets them on it (an Attack: its warriors
    // fight it, its pawns walk to it). So does a left press, after the
    // HUD's Move button (Moving) or its Attack button (Attacking), which the
    // press ends. After Attack, a press on the ground attack-moves there
    // (its warriors fight what they meet on the way). A press on the quest
    // bubble's toggle doesn't, nor one elsewhere on the HUD (Move or Attack
    // stays on).
    let ${v}right = is_mouse_button_pressed(MouseButton::Right);
    // (a left press does nothing without one of them: moves and attacks
    // below check which)
    let ${v}left = is_mouse_button_pressed(MouseButton::Left);
    if ${v}right || ${v}left {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}mouse = vec2(${v}mouse_x, ${v}mouse_y);
        let ${v}on_map = ${v}mouse_y < screen_height() - HUD_H && !${!quests_toggle}.contains(${v}mouse);
        let ${v}on_minimap = ${!minimap}.contains(${v}mouse);
        let ${v}at = if ${v}on_minimap {
            (${v}mouse - ${!minimap}.point()) * (WORLD_W / ${!minimap}.w)
        } else {
            ${v}mouse + ${!view}
        };
        let ${v}ids: Vec<u32> = ${!units}
            .iter()
            .filter(|unit| unit.selected && unit.owner == ${!me})
            .map(|unit| unit.id)
            .collect();
        // the monster under the press: its body, about a unit's hitbox
        // around its feet, a little wider for a finger
        let ${v}monster = ${!units}
            .iter()
            .filter(|unit| unit.owner == MONSTERS)
            .find(|unit| Rect::new(unit.pos.x - 32.0, unit.pos.y - 72.0, 64.0, 84.0).contains(${v}at))
            .map(|unit| unit.id)
            .filter(|_| ${v}on_map);
        // Move's press moves, even onto a monster
        let ${v}attacks = ${v}monster.is_some() && (${!attacking} || (${v}right && !${!moving}));
        if let Some(${v}target) = ${v}monster.filter(|_| ${v}attacks && !${v}ids.is_empty()) {
            ${!outbox}.push(Command::Attack { units: ${v}ids.clone(), target: ${v}target });
        }
        let ${v}attack_moves = !${v}attacks && ${!attacking};
        if ${v}attack_moves && !${v}ids.is_empty() && (${v}on_map || ${v}on_minimap) {
            ${!outbox}.push(Command::AttackMove {
                units: ${v}ids.clone(),
                x: ${v}at.x.round() as i32,
                y: ${v}at.y.round() as i32,
            });
        }
        let ${v}moves = !${v}attacks && !${v}attack_moves && (${v}right || ${!moving});
        if ${v}moves && !${v}ids.is_empty() && (${v}on_map || ${v}on_minimap) {
            ${!outbox}.push(Command::Move {
                units: ${v}ids,
                x: ${v}at.x.round() as i32,
                y: ${v}at.y.round() as i32,
            });
        }
        if ${v}on_map || ${v}on_minimap {
            ${!moving} = false;
            ${!attacking} = false;
        }
    }

EOF
