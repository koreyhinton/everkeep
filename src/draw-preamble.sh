#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Intro Preamble PaperTexture

cat << EOF

    // the map's briefing, before a game: its Intro (the narration) on a
    // dark strip over the grass, and under it its Preamble (the letter),
    // paragraph by paragraph, on a parchment, with "Click to continue" under
    // them. Both are word-wrapped. The parchment is up to 720 px wide with
    // a 16 px gutter, its text kept inside its corner pieces, clear of its
    // edges' markings, and the
    // text shrinks (24 down to 12) until it all fits on the screen.
    let ${v}ink = Color::from_rgba(60, 50, 40, 255);
    let ${v}strip_pad = 12.0; // inside the intro's strip
    let ${v}gap = 16.0; // between the strip and the parchment
    let ${v}footer = "Click to continue";
    let ${v}panel_w = (screen_width() - 32.0).min(720.0);
    // the parchment's corner pieces, smaller on a narrow screen, and the
    // text inside them, clear of the edges' markings
    let ${v}corner = (${v}panel_w / 10.0).clamp(40.0, 64.0);
    let ${v}pad = ${v}corner + 8.0;
    let ${v}text_w = ${v}panel_w - 2.0 * ${v}pad;
    let ${v}intro_w = ${v}panel_w - 2.0 * ${v}strip_pad;
    // a paragraph's lines at a size, each no wider than width (but a word
    // too long for it)
    let ${v}wrap = |paragraph: &str, size: u16, width: f32| -> Vec<String> {
        let mut wrapped: Vec<String> = vec![];
        let mut line = String::new();
        for word in paragraph.split_whitespace() {
            let longer = if line.is_empty() { word.to_string() } else { format!("{} {}", line, word) };
            if !line.is_empty() && measure_text(&longer, None, size, 1.0).width > width {
                wrapped.push(std::mem::replace(&mut line, word.to_string()));
            } else {
                line = longer;
            }
        }
        if !line.is_empty() {
            wrapped.push(line);
        }
        wrapped
    };
    let mut ${v}size = 24u16;
    let mut ${v}intro: Vec<String> = vec![];
    let mut ${v}lines: Vec<Vec<String>> = vec![]; // per paragraph
    let mut ${v}fitting = true;
    while ${v}fitting {
        ${v}intro = ${v}wrap(${!intro}, ${v}size, ${v}intro_w);
        ${v}lines = ${!preamble}.iter().map(|paragraph| ${v}wrap(paragraph, ${v}size, ${v}text_w)).collect();
        let ${v}line_h = ${v}size as f32 * 1.3;
        let ${v}count: usize = ${v}lines.iter().map(|lines| lines.len()).sum();
        let ${v}text_h = ${v}count as f32 * ${v}line_h + (${v}lines.len() as f32 - 1.0).max(0.0) * ${v}line_h * 0.5;
        let ${v}panel_h = ${v}text_h + ${v}line_h * 2.0 + 2.0 * ${v}pad;
        let ${v}intro_h = if ${v}intro.is_empty() { 0.0 } else { ${v}intro.len() as f32 * ${v}line_h + 2.0 * ${v}strip_pad + ${v}gap };
        ${v}fitting = ${v}intro_h + ${v}panel_h > screen_height() - 32.0 && ${v}size > 12;
        if ${v}fitting {
            ${v}size -= 1;
        }
    }
    let ${v}line_h = ${v}size as f32 * 1.3;
    let ${v}count: usize = ${v}lines.iter().map(|lines| lines.len()).sum();
    let ${v}text_h = ${v}count as f32 * ${v}line_h + (${v}lines.len() as f32 - 1.0).max(0.0) * ${v}line_h * 0.5;
    let ${v}panel_h = ${v}text_h + ${v}line_h * 2.0 + 2.0 * ${v}pad;
    let ${v}strip_h = ${v}intro.len() as f32 * ${v}line_h + 2.0 * ${v}strip_pad;
    let ${v}intro_h = if ${v}intro.is_empty() { 0.0 } else { ${v}strip_h + ${v}gap };
    let ${v}left = (screen_width() - ${v}panel_w) / 2.0;
    let ${v}strip_top = ((screen_height() - ${v}intro_h - ${v}panel_h) / 2.0).max(16.0);
    let ${v}top = ${v}strip_top + ${v}intro_h;

    // the intro, light on its dark strip
    if !${v}intro.is_empty() {
        draw_rectangle(${v}left, ${v}strip_top, ${v}panel_w, ${v}strip_h, Color::from_rgba(40, 34, 28, 235));
        let mut ${v}y = ${v}strip_top + ${v}strip_pad + ${v}size as f32;
        for ${v}line in ${v}intro.iter() {
            draw_text(${v}line, ${v}left + ${v}strip_pad, ${v}y, ${v}size as f32, Color::from_rgba(240, 225, 195, 255));
            ${v}y += ${v}line_h;
        }
    }

    // the parchment: a 9-slice, 64 px pieces at 0, 128 and 256 on each axis;
    // the corners are drawn Corner px square and the rest stretches
    let ${v}cols = [
        (0.0, ${v}left, ${v}corner),
        (128.0, ${v}left + ${v}corner, ${v}panel_w - 2.0 * ${v}corner),
        (256.0, ${v}left + ${v}panel_w - ${v}corner, ${v}corner),
    ];
    let ${v}rows = [
        (0.0, ${v}top, ${v}corner),
        (128.0, ${v}top + ${v}corner, ${v}panel_h - 2.0 * ${v}corner),
        (256.0, ${v}top + ${v}panel_h - ${v}corner, ${v}corner),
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
