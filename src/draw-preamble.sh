#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Preamble PaperTexture

cat << EOF

    // the map's preamble, before a game: its paragraphs word-wrapped on a
    // parchment in the middle of the screen, with "Click to continue" under
    // them. The parchment is up to 720 px wide with a 16 px gutter, and the
    // text shrinks (24 down to 14) until it all fits on the screen.
    let ${v}ink = Color::from_rgba(60, 50, 40, 255);
    let ${v}pad = 48.0; // inside the parchment's edges
    let ${v}footer = "Click to continue";
    let ${v}panel_w = (screen_width() - 32.0).min(720.0);
    let ${v}text_w = ${v}panel_w - 2.0 * ${v}pad;
    let mut ${v}size = 24u16;
    let mut ${v}lines: Vec<Vec<String>> = vec![]; // per paragraph
    let mut ${v}fitting = true;
    while ${v}fitting {
        ${v}lines.clear();
        for ${v}paragraph in ${!preamble}.iter() {
            let mut ${v}wrapped: Vec<String> = vec![];
            let mut ${v}line = String::new();
            for ${v}word in ${v}paragraph.split_whitespace() {
                let ${v}longer = if ${v}line.is_empty() {
                    ${v}word.to_string()
                } else {
                    format!("{} {}", ${v}line, ${v}word)
                };
                if !${v}line.is_empty() && measure_text(&${v}longer, None, ${v}size, 1.0).width > ${v}text_w {
                    ${v}wrapped.push(std::mem::replace(&mut ${v}line, ${v}word.to_string()));
                } else {
                    ${v}line = ${v}longer;
                }
            }
            if !${v}line.is_empty() {
                ${v}wrapped.push(${v}line);
            }
            ${v}lines.push(${v}wrapped);
        }
        let ${v}line_h = ${v}size as f32 * 1.3;
        let ${v}count: usize = ${v}lines.iter().map(|lines| lines.len()).sum();
        let ${v}text_h = ${v}count as f32 * ${v}line_h + (${v}lines.len() as f32 - 1.0).max(0.0) * ${v}line_h * 0.5;
        let ${v}panel_h = ${v}text_h + ${v}line_h * 2.0 + 2.0 * ${v}pad;
        ${v}fitting = ${v}panel_h > screen_height() - 32.0 && ${v}size > 14;
        if ${v}fitting {
            ${v}size -= 1;
        }
    }
    let ${v}line_h = ${v}size as f32 * 1.3;
    let ${v}count: usize = ${v}lines.iter().map(|lines| lines.len()).sum();
    let ${v}text_h = ${v}count as f32 * ${v}line_h + (${v}lines.len() as f32 - 1.0).max(0.0) * ${v}line_h * 0.5;
    let ${v}panel_h = ${v}text_h + ${v}line_h * 2.0 + 2.0 * ${v}pad;
    let ${v}left = (screen_width() - ${v}panel_w) / 2.0;
    let ${v}top = ((screen_height() - ${v}panel_h) / 2.0).max(16.0);

    // the parchment: a 9-slice, 64 px pieces at 0, 128 and 256 on each axis;
    // the corners keep their size and the rest stretches
    let ${v}cols = [
        (0.0, ${v}left, 64.0),
        (128.0, ${v}left + 64.0, ${v}panel_w - 128.0),
        (256.0, ${v}left + ${v}panel_w - 64.0, 64.0),
    ];
    let ${v}rows = [
        (0.0, ${v}top, 64.0),
        (128.0, ${v}top + 64.0, ${v}panel_h - 128.0),
        (256.0, ${v}top + ${v}panel_h - 64.0, 64.0),
    ];
    for (${v}sy, ${v}y, ${v}h) in ${v}rows {
        for (${v}sx, ${v}x, ${v}w) in ${v}cols {
            draw_texture_ex(
                &${!paper_texture},
                ${v}x,
                ${v}y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}sx, ${v}sy, 64.0, 64.0)),
                    dest_size: Some(vec2(${v}w, ${v}h)),
                    ..Default::default()
                },
            );
        }
    }

    let mut ${v}y = ${v}top + ${v}pad + ${v}size as f32;
    for ${v}paragraph in ${v}lines.iter() {
        for ${v}line in ${v}paragraph.iter() {
            draw_text(${v}line, ${v}left + ${v}pad, ${v}y, ${v}size as f32, ${v}ink);
            ${v}y += ${v}line_h;
        }
        ${v}y += ${v}line_h * 0.5;
    }
    let ${v}footer_w = measure_text(${v}footer, None, ${v}size, 1.0).width;
    draw_text(
        ${v}footer,
        ${v}left + (${v}panel_w - ${v}footer_w) / 2.0,
        ${v}top + ${v}panel_h - ${v}pad,
        ${v}size as f32,
        Color::from_rgba(70, 145, 155, 255),
    );

EOF
