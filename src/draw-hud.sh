#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Gold Placing Moving Attacking Me Neighbors HudButtons Upkeep

cat << EOF

    // the HUD strip: gold, what's selected, and the buttons (a button's
    // label sits inside its rect, so clicking the label clicks the button).
    // The text sits right of the minimap and shrinks to fit left of the
    // buttons, and a label shrinks to fit its button, for a small screen.
    let ${v}top = screen_height() - HUD_H;
    draw_rectangle(0.0, ${v}top, screen_width(), HUD_H, Color::from_rgba(40, 34, 28, 235));
    let ${v}left = HUD_TEXT_LEFT;
    let ${v}right = ${!hud_buttons}.iter().map(|button| button.rect.x - 10.0).fold(screen_width() - 8.0, f32::min);
    let ${v}room = ${v}right - ${v}left;
    let ${v}gold_text = format!("Gold: {}", ${!gold});
    let ${v}gold_size = (30.0 * ${v}room / measure_text(&${v}gold_text, None, 30, 1.0).width).min(30.0);
    draw_text(${v}gold_text.as_str(), ${v}left, ${v}top + 34.0, ${v}gold_size, Color::from_rgba(255, 210, 80, 255));

    let ${v}pawns = ${!units}.iter().filter(|unit| unit.selected && unit.owner == ${!me} && unit.kind == UnitKind::Pawn).count();
    let ${v}warriors = ${!units}.iter().filter(|unit| unit.selected && unit.owner == ${!me} && unit.kind == UnitKind::Warrior).count();
    let ${v}building = ${!buildings}.iter().find(|building| building.selected && building.owner == ${!me});
    let ${v}summary = if ${v}pawns > 0 && ${v}warriors > 0 {
        format!("{} Units", ${v}pawns + ${v}warriors)
    } else if ${v}pawns == 1 {
        "1 Pawn".to_string()
    } else if ${v}pawns > 1 {
        format!("{} Pawns", ${v}pawns)
    } else if ${v}warriors == 1 {
        "1 Warrior".to_string()
    } else if ${v}warriors > 1 {
        format!("{} Warriors", ${v}warriors)
    } else if let Some(${v}building) = ${v}building {
        // what it's called at its level
        let ${v}info = &BUILDING_INFO[${v}building.kind as usize];
        let ${v}name = if ${v}building.level > 0 { ${v}info.upgrades[${v}building.level - 1].name } else { ${v}info.label };
        if ${v}building.selling > 0 {
            format!("{} (taking down)", ${v}name)
        } else if ${v}building.built < BUILDING_INFO[${v}building.kind as usize].build_ticks {
            format!("{} (building)", ${v}name)
        } else if ${v}building.upgrading > 0 {
            format!("{} (upgrading)", ${v}name)
        } else if ${v}building.kind == BuildingKind::House {
            // and, with a neighbor (neighbor-houses.sh), its faster tribute
            let ${v}living = ${!units}.iter().filter(|unit| unit.home == Some(${v}building.id)).count();
            let ${v}neighbor = if ${!neighbors}.contains(&${v}building.id) {
                format!(", neighbors: tribute about every {:.0} s", NEIGHBOR_TRIBUTE_TURNS as f32 * TICKS_PER_TURN as f32 * TICK_SECS)
            } else {
                String::new()
            };
            format!("{} ({}/{} villagers{})", ${v}name, ${v}living, HOUSE_VILLAGERS, ${v}neighbor)
        } else if ${v}building.training > 0 && ${v}building.kind == BuildingKind::Barracks {
            format!("{} (training a warrior)", ${v}name)
        } else if ${v}building.training > 0 {
            format!("{} (training a pawn)", ${v}name)
        } else {
            ${v}name.to_string()
        }
    } else {
        "Nothing selected".to_string()
    };
    let ${v}summary_size = (26.0 * ${v}room / measure_text(&${v}summary, None, 26, 1.0).width).min(26.0);
    draw_text(${v}summary.as_str(), ${v}left, ${v}top + 66.0, ${v}summary_size, WHITE);
    let ${v}hint = if ${!placing}.is_some() {
        "Click the map to place it"
    } else if ${!moving} {
        "Click where to move"
    } else if ${!attacking} {
        "Click where to attack"
    } else {
        ""
    };
    if !${v}hint.is_empty() {
        let ${v}hint_size = (20.0 * ${v}room / measure_text(${v}hint, None, 20, 1.0).width).min(20.0);
        draw_text(${v}hint, ${v}left, ${v}top + 96.0, ${v}hint_size, LIGHTGRAY);
    }
    // the night's state and countdown (night-state.sh): green when Lean,
    // red when Gluttonous. After the gold, shrunk to fit what's left of its
    // line; on a screen too narrow for that (under HUD_UPKEEP_MIN), on the
    // hint's line instead, unless a hint is showing there.
    if let Some((${v}greedy, ${v}upkeep_text)) = ${!upkeep}.as_ref() {
        let ${v}upkeep_color = if *${v}greedy { Color::from_rgba(255, 110, 90, 255) } else { Color::from_rgba(130, 220, 120, 255) };
        let ${v}upkeep_left = ${v}left + measure_text(&${v}gold_text, None, ${v}gold_size as u16, 1.0).width + 24.0;
        let ${v}upkeep_size = (24.0 * (${v}right - ${v}upkeep_left) / measure_text(${v}upkeep_text, None, 24, 1.0).width).min(24.0);
        if ${v}upkeep_size >= HUD_UPKEEP_MIN {
            draw_text(${v}upkeep_text.as_str(), ${v}upkeep_left, ${v}top + 34.0, ${v}upkeep_size, ${v}upkeep_color);
        } else if ${v}hint.is_empty() {
            let ${v}low_size = (20.0 * ${v}room / measure_text(${v}upkeep_text, None, 20, 1.0).width).min(20.0);
            draw_text(${v}upkeep_text.as_str(), ${v}left, ${v}top + 96.0, ${v}low_size, ${v}upkeep_color);
        }
    }

    // the buttons, from hud-buttons.sh; greyed out when disabled, with a
    // progress bar along the bottom of one on its way. A label fits its
    // button's width and height.
    for ${v}button in ${!hud_buttons}.iter() {
        let ${v}rect = ${v}button.rect;
        let ${v}color = if ${v}button.enabled {
            Color::from_rgba(70, 145, 155, 255)
        } else {
            Color::from_rgba(90, 90, 90, 255)
        };
        draw_rectangle(${v}rect.x, ${v}rect.y, ${v}rect.w, ${v}rect.h, ${v}color);
        // how far it's come, along its bottom in the enabled color
        if let Some(${v}progress) = ${v}button.progress {
            let ${v}bar_h = HUD_BAR_H.min(${v}rect.h / 4.0);
            let ${v}bar_y = ${v}rect.y + ${v}rect.h - ${v}bar_h;
            draw_rectangle(${v}rect.x, ${v}bar_y, ${v}rect.w, ${v}bar_h, Color::from_rgba(45, 45, 45, 255));
            draw_rectangle(${v}rect.x, ${v}bar_y, ${v}rect.w * ${v}progress.clamp(0.0, 1.0), ${v}bar_h, Color::from_rgba(70, 145, 155, 255));
        }
        let ${v}label_size = (26.0 * (${v}rect.w - 12.0) / measure_text(${v}button.label, None, 26, 1.0).width).min(26.0).min(${v}rect.h - 8.0);
        let ${v}dims = measure_text(${v}button.label, None, ${v}label_size as u16, 1.0);
        draw_text(
            ${v}button.label,
            ${v}rect.x + (${v}rect.w - ${v}dims.width) / 2.0,
            ${v}rect.y + (${v}rect.h - ${v}dims.height) / 2.0 + ${v}dims.offset_y,
            ${v}label_size,
            WHITE,
        );
    }

EOF
