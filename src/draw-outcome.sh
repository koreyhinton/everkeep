#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Outcome Stats Me Bottom

cat << EOF

    // the end screen, over the game, dimmed: a panel with how it ended and
    // both players' stats, this player's first, centered above Bottom (the
    // top of end-buttons.sh's buttons). It shrinks to fit a small screen.
    draw_rectangle(0.0, 0.0, screen_width(), screen_height(), Color::from_rgba(0, 0, 0, 140));
    let (${v}title, ${v}headline) = match ${!outcome} {
        Outcome::Won => ("Victory", "The king's forest is clear!"),
        Outcome::Lost => ("Defeat", "Your people are gone."),
    };
    let ${v}mine = ${!stats}[${!me}.min(1)];
    let ${v}theirs = ${!stats}[1 - ${!me}.min(1)];
    let ${v}values = [
        (${v}mine.villagers, ${v}theirs.villagers),
        (${v}mine.houses, ${v}theirs.houses),
        (${v}mine.monsters_killed, ${v}theirs.monsters_killed),
        (${v}mine.city_value, ${v}theirs.city_value),
    ];
    // its size at full scale: the title (36), the headline, the columns'
    // headers and a row per statistic (24, 36 apart), then scaled to fit
    let ${v}label_w = STATS_LABELS.iter().map(|label| measure_text(label, None, 24, 1.0).width).fold(0.0, f32::max);
    let ${v}full_w = (${v}label_w + 24.0 + 2.0 * 120.0)
        .max(measure_text(${v}headline, None, 24, 1.0).width)
        .max(measure_text(${v}title, None, 36, 1.0).width)
        + 2.0 * 24.0;
    let ${v}full_h = 24.0 * 2.0 + 48.0 + 36.0 * (STATS_LABELS.len() + 2) as f32;
    let ${v}scale = ((screen_width() - 16.0) / ${v}full_w).min((${!bottom} - 24.0) / ${v}full_h).min(1.0);
    let ${v}size = 24.0 * ${v}scale;
    let ${v}pad = 24.0 * ${v}scale;
    let ${v}row_h = 36.0 * ${v}scale;
    let ${v}col_w = 120.0 * ${v}scale;
    let ${v}w = ${v}full_w * ${v}scale;
    let ${v}h = ${v}full_h * ${v}scale;
    let ${v}left = (screen_width() - ${v}w) / 2.0;
    let ${v}top = ((${!bottom} - 16.0 - ${v}h) / 2.0).max(8.0);
    let ${v}gold = Color::from_rgba(255, 210, 80, 255);
    draw_rectangle(${v}left, ${v}top, ${v}w, ${v}h, Color::from_rgba(40, 34, 28, 235));
    let ${v}title_size = 36.0 * ${v}scale;
    let ${v}title_w = measure_text(${v}title, None, ${v}title_size as u16, 1.0).width;
    draw_text(${v}title, (screen_width() - ${v}title_w) / 2.0, ${v}top + ${v}pad + ${v}title_size * 0.8, ${v}title_size, ${v}gold);
    let ${v}headline_y = ${v}top + ${v}pad + 48.0 * ${v}scale + ${v}size * 0.8;
    let ${v}headline_w = measure_text(${v}headline, None, ${v}size as u16, 1.0).width;
    draw_text(${v}headline, (screen_width() - ${v}headline_w) / 2.0, ${v}headline_y, ${v}size, WHITE);
    // the columns' headers, then a row per statistic
    let ${v}first = ${v}left + ${v}w - ${v}pad - 2.0 * ${v}col_w;
    let ${v}header_y = ${v}headline_y + ${v}row_h;
    draw_text("You", ${v}first, ${v}header_y, ${v}size, ${v}gold);
    draw_text("Rival", ${v}first + ${v}col_w, ${v}header_y, ${v}size, ${v}gold);
    for (${v}i, (${v}label, (${v}yours, ${v}rivals))) in STATS_LABELS.iter().zip(${v}values.iter()).enumerate() {
        let ${v}y = ${v}header_y + ${v}row_h * (${v}i + 1) as f32;
        draw_text(${v}label, ${v}left + ${v}pad, ${v}y, ${v}size, WHITE);
        draw_text(&${v}yours.to_string(), ${v}first, ${v}y, ${v}size, WHITE);
        draw_text(&${v}rivals.to_string(), ${v}first + ${v}col_w, ${v}y, ${v}size, WHITE);
    }

EOF
