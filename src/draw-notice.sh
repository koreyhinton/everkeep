#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Text Code Bottom

cat << EOF

    // a notice in the middle of the screen: its text, word-wrapped, with its
    // last line at Bottom, shrunk (30 down to 16) until it fits above there,
    // and under it a join code in big letters, if there is one
    let mut ${v}size = 30u16;
    let mut ${v}lines: Vec<String> = vec![];
    let mut ${v}fitting = true;
    while ${v}fitting {
        ${v}lines.clear();
        for ${v}word in ${!text}.split_whitespace() {
            let ${v}longer = match ${v}lines.last() {
                Some(line) => format!("{} {}", line, ${v}word),
                None => ${v}word.to_string(),
            };
            if ${v}lines.is_empty() || measure_text(&${v}longer, None, ${v}size, 1.0).width > screen_width() - 32.0 {
                ${v}lines.push(${v}word.to_string());
            } else if let Some(${v}line) = ${v}lines.last_mut() {
                *${v}line = ${v}longer;
            }
        }
        let ${v}widest = ${v}lines.iter().map(|line| measure_text(line, None, ${v}size, 1.0).width).fold(0.0, f32::max);
        let ${v}tall = ${v}lines.len() as f32 * ${v}size as f32 * 1.3;
        ${v}fitting = ${v}size > 16 && (${v}widest > screen_width() - 32.0 || ${v}tall > ${!bottom} - 8.0);
        if ${v}fitting {
            ${v}size -= 1;
        }
    }
    for (${v}i, ${v}line) in ${v}lines.iter().enumerate() {
        let ${v}up = (${v}lines.len() - 1 - ${v}i) as f32 * ${v}size as f32 * 1.3;
        let ${v}w = measure_text(${v}line, None, ${v}size, 1.0).width;
        draw_text(${v}line, (screen_width() - ${v}w) / 2.0, ${!bottom} - ${v}up, ${v}size as f32, WHITE);
    }
    if !${!code}.is_empty() {
        let ${v}w = measure_text(&${!code}, None, 80, 1.0).width;
        draw_text(&${!code}, (screen_width() - ${v}w) / 2.0, ${!bottom} + 74.0, 80.0, Color::from_rgba(255, 210, 80, 255));
    }

EOF
