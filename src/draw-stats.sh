#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Stats Me StatsOpen StatsToggle

cat << EOF

    // the Stats toggle (hud-layout.sh places it), and while it's open, the
    // stats panel: both players' Stats side by side, this player's first,
    // in the middle of the map area. It shrinks to fit a small screen.
    let ${v}toggle = ${!stats_toggle};
    draw_rectangle(${v}toggle.x, ${v}toggle.y, ${v}toggle.w, ${v}toggle.h, Color::from_rgba(40, 34, 28, 200));
    draw_rectangle_lines(${v}toggle.x, ${v}toggle.y, ${v}toggle.w, ${v}toggle.h, 2.0, Color::from_rgba(255, 210, 80, 255));
    let ${v}label_w = measure_text("Stats", None, 22, 1.0).width;
    draw_text("Stats", ${v}toggle.x + (${v}toggle.w - ${v}label_w) / 2.0, ${v}toggle.y + 21.0, 22.0, WHITE);

    if ${!stats_open} {
        let ${v}mine = ${!stats}[${!me}.min(1)];
        let ${v}theirs = ${!stats}[1 - ${!me}.min(1)];
        let ${v}rows: [(&str, String, String); 4] = [
            ("Villagers protected", ${v}mine.villagers.to_string(), ${v}theirs.villagers.to_string()),
            ("Houses protected", ${v}mine.houses.to_string(), ${v}theirs.houses.to_string()),
            ("Monsters killed", ${v}mine.monsters_killed.to_string(), ${v}theirs.monsters_killed.to_string()),
            ("City value", ${v}mine.city_value.to_string(), ${v}theirs.city_value.to_string()),
        ];
        let ${v}title = "The king's town appraiser";
        // its size at full scale, then scaled down to fit the map area
        let ${v}label_w = ${v}rows
            .iter()
            .map(|row| measure_text(row.0, None, 24, 1.0).width)
            .fold(measure_text(${v}title, None, 24, 1.0).width - 2.0 * 120.0, f32::max);
        let ${v}full_w = 24.0 * 3.0 + ${v}label_w + 2.0 * 120.0;
        let ${v}full_h = 24.0 * 2.0 + 36.0 * (${v}rows.len() + 2) as f32;
        let ${v}area_h = screen_height() - HUD_H;
        let ${v}scale = ((screen_width() - 16.0) / ${v}full_w).min((${v}area_h - 16.0) / ${v}full_h).min(1.0);
        let ${v}size = 24.0 * ${v}scale;
        let ${v}pad = 24.0 * ${v}scale;
        let ${v}row_h = 36.0 * ${v}scale;
        let ${v}col_w = 120.0 * ${v}scale;
        let ${v}w = ${v}full_w * ${v}scale;
        let ${v}h = ${v}full_h * ${v}scale;
        let ${v}left = (screen_width() - ${v}w) / 2.0;
        let ${v}top = (${v}area_h - ${v}h) / 2.0;
        draw_rectangle(${v}left, ${v}top, ${v}w, ${v}h, Color::from_rgba(40, 34, 28, 235));
        draw_rectangle_lines(${v}left, ${v}top, ${v}w, ${v}h, 2.0, Color::from_rgba(255, 210, 80, 255));
        let ${v}gold = Color::from_rgba(255, 210, 80, 255);
        draw_text(${v}title, ${v}left + ${v}pad, ${v}top + ${v}pad + ${v}size * 0.8, ${v}size, ${v}gold);
        // the columns' headers, then a row per statistic
        let ${v}first = ${v}left + ${v}w - ${v}pad - 2.0 * ${v}col_w;
        let ${v}header_y = ${v}top + ${v}pad + ${v}row_h + ${v}size * 0.8;
        draw_text("You", ${v}first, ${v}header_y, ${v}size, ${v}gold);
        draw_text("Rival", ${v}first + ${v}col_w, ${v}header_y, ${v}size, ${v}gold);
        for (${v}i, (${v}label, ${v}yours, ${v}rivals)) in ${v}rows.iter().enumerate() {
            let ${v}y = ${v}header_y + ${v}row_h * (${v}i + 1) as f32;
            draw_text(${v}label, ${v}left + ${v}pad, ${v}y, ${v}size, WHITE);
            draw_text(${v}yours.as_str(), ${v}first, ${v}y, ${v}size, WHITE);
            draw_text(${v}rivals.as_str(), ${v}first + ${v}col_w, ${v}y, ${v}size, WHITE);
        }
    }

EOF
