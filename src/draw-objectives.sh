#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Objectives MapName FinalObjective Open QuestsToggle

cat << EOF

    // the quest bubble in the top-right: one row per objective, with a box
    // that's checked (and the text greyed) once this player has done it,
    // under the map's name. The map's own final objective comes last.
    // Closed, it lists only the next objective not yet done (the last one
    // once every one is), and the toggle in its top-right corner shows "+".
    let ${v}all: Vec<(u32, &str)> =
        OBJECTIVES.iter().copied().chain([(OBJ_MAP_FINAL, ${!final_objective})]).collect();
    let ${v}next = ${v}all
        .iter()
        .position(|(bit, _)| ${!objectives} & bit == 0)
        .unwrap_or(${v}all.len() - 1);
    let ${v}rows: Vec<(u32, &str)> = if ${!open} { ${v}all.clone() } else { vec![${v}all[${v}next]] };
    let ${v}size = 22.0;
    let ${v}row_h = 30.0;
    let ${v}pad = 12.0;
    let ${v}box_w = 16.0;
    // the header leaves room for the toggle on its right
    let mut ${v}text_w = measure_text("Objectives", None, ${v}size as u16, 1.0).width + ${!quests_toggle}.w;
    for (_, ${v}label) in ${v}rows.iter() {
        ${v}text_w = ${v}text_w.max(measure_text(${v}label, None, ${v}size as u16, 1.0).width);
    }
    let ${v}w = ${v}pad * 3.0 + ${v}box_w + ${v}text_w;
    let ${v}h = ${v}pad * 2.0 + ${v}row_h * (${v}rows.len() + 1) as f32;
    // its top-right corner holds the toggle (hud-layout.sh places it)
    let ${v}left = ${!quests_toggle}.right() + 8.0 - ${v}w;
    let ${v}top = ${!quests_toggle}.y - 8.0;
    // the map's name, right-aligned just above the bubble
    let ${v}name_w = measure_text(${!map_name}, None, 26, 1.0).width;
    draw_text(${!map_name}, ${v}left + ${v}w - ${v}name_w, ${v}top - 10.0, 26.0, WHITE);
    draw_rectangle(${v}left, ${v}top, ${v}w, ${v}h, Color::from_rgba(40, 34, 28, 200));
    draw_rectangle_lines(${v}left, ${v}top, ${v}w, ${v}h, 2.0, Color::from_rgba(255, 210, 80, 255));
    draw_text("Objectives", ${v}left + ${v}pad, ${v}top + ${v}pad + 20.0, ${v}size, Color::from_rgba(255, 210, 80, 255));
    let ${v}toggle = ${!quests_toggle};
    draw_rectangle_lines(${v}toggle.x, ${v}toggle.y, ${v}toggle.w, ${v}toggle.h, 2.0, WHITE);
    let ${v}sign = if ${!open} { "-" } else { "+" };
    let ${v}sign_w = measure_text(${v}sign, None, 24, 1.0).width;
    draw_text(${v}sign, ${v}toggle.x + (${v}toggle.w - ${v}sign_w) / 2.0, ${v}toggle.y + 18.0, 24.0, WHITE);
    for (${v}i, (${v}bit, ${v}label)) in ${v}rows.iter().enumerate() {
        let ${v}done = ${!objectives} & ${v}bit != 0;
        let ${v}y = ${v}top + ${v}pad + ${v}row_h * (${v}i + 1) as f32;
        let ${v}bx = ${v}left + ${v}pad;
        let ${v}by = ${v}y + 6.0;
        draw_rectangle_lines(${v}bx, ${v}by, ${v}box_w, ${v}box_w, 2.0, WHITE);
        if ${v}done {
            // a check mark
            let ${v}green = Color::from_rgba(110, 220, 110, 255);
            draw_line(${v}bx + 3.0, ${v}by + 8.0, ${v}bx + 7.0, ${v}by + 13.0, 3.0, ${v}green);
            draw_line(${v}bx + 7.0, ${v}by + 13.0, ${v}bx + 15.0, ${v}by + 1.0, 3.0, ${v}green);
        }
        let ${v}color = if ${v}done { GRAY } else { WHITE };
        draw_text(${v}label, ${v}bx + ${v}box_w + ${v}pad, ${v}y + 20.0, ${v}size, ${v}color);
    }

EOF
