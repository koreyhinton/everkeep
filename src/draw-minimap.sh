#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings View Minimap Tiles Me Light FogTexture Entrances Raids Lairs Raided Ticks

cat << EOF

    // the whole world, scaled down into the HUD's bottom-left: buildings,
    // units (blue for player 0, red for player 1, purple for monsters) and the view's outline
    let ${v}map = ${!minimap};
    let ${v}scale = ${v}map.w / WORLD_W;
    let ${v}colors = [Color::from_rgba(80, 140, 255, 255), Color::from_rgba(255, 90, 80, 255), Color::from_rgba(200, 90, 230, 255)];
    draw_rectangle(${v}map.x, ${v}map.y, ${v}map.w, ${v}map.h, Color::from_rgba(70, 110, 60, 255));
    // trees, as darker green tiles, and fences brown (clipped to the world)
    for (${v}row, ${v}line) in ${!tiles}.iter().enumerate() {
        for (${v}col, ${v}tile) in ${v}line.chars().enumerate() {
            let ${v}x = ${v}col as f32 * TILE;
            let ${v}y = ${v}row as f32 * TILE;
            let ${v}color = match ${v}tile {
                'T' => Some(Color::from_rgba(35, 70, 40, 255)),
                'F' => Some(Color::from_rgba(150, 100, 50, 255)),
                _ => None,
            };
            if let Some(${v}color) = ${v}color.filter(|_| ${v}x < WORLD_W && ${v}y < WORLD_H) {
                draw_rectangle(
                    ${v}map.x + ${v}x * ${v}scale,
                    ${v}map.y + ${v}y * ${v}scale,
                    TILE.min(WORLD_W - ${v}x) * ${v}scale,
                    TILE.min(WORLD_H - ${v}y) * ${v}scale,
                    ${v}color,
                );
            }
        }
    }
    // the ways into the forest (under the fog, like its trees)
    for ${v}entrance in ${!entrances}.iter() {
        draw_rectangle(
            ${v}map.x + ${v}entrance.x * ${v}scale - 1.5,
            ${v}map.y + ${v}entrance.y * ${v}scale - 1.5,
            3.0,
            3.0,
            Color::from_rgba(230, 220, 190, 255),
        );
    }
    // the fog over the ground, then what this player may see on top of it:
    // their own, rival buildings once seen, rival units in sight (as
    // draw-world.sh)
    draw_texture_ex(
        &${!fog_texture},
        ${v}map.x,
        ${v}map.y,
        WHITE,
        DrawTextureParams {
            dest_size: Some(vec2(${v}map.w, ${v}map.h)),
            ..Default::default()
        },
    );
    for ${v}building in ${!buildings}.iter().filter(|building| building.owner == ${!me} || building.seen) {
        draw_rectangle(
            ${v}map.x + ${v}building.pos.x * ${v}scale - 3.0,
            ${v}map.y + ${v}building.pos.y * ${v}scale - 3.0,
            6.0,
            6.0,
            ${v}colors[${v}building.owner.min(1)],
        );
    }
    for ${v}unit in ${!units}.iter().filter(|unit| {
        let ${v}cell = ((unit.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((unit.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        unit.owner == ${!me} || ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5
    }) {
        draw_circle(
            ${v}map.x + ${v}unit.pos.x * ${v}scale,
            ${v}map.y + ${v}unit.pos.y * ${v}scale,
            1.5,
            ${v}colors[${v}unit.owner.min(MONSTERS)],
        );
    }
    // a ring pulsing at each lair a raid has just come from (for
    // RAID_WARNING_TICKS, like draw-raid-warning.sh's banner)
    for (${v}raid, ${v}sent) in ${!raids}.iter().zip(${!raided}.iter()) {
        let ${v}lair = ${!lairs}.get(${v}raid.lair);
        if let (Some((${v}tick, _)), Some(${v}lair)) = (${v}sent, ${v}lair) {
            if ${!ticks}.saturating_sub(*${v}tick) < RAID_WARNING_TICKS {
                let ${v}pulse = (${!ticks} % 30) as f32 / 30.0;
                draw_circle_lines(
                    ${v}map.x + ${v}lair.pos.x * ${v}scale,
                    ${v}map.y + ${v}lair.pos.y * ${v}scale,
                    4.0 + 6.0 * ${v}pulse,
                    2.0,
                    Color::from_rgba(255, 80, 60, 255),
                );
            }
        }
    }
    // the view's outline, on whole pixels: draw_rectangle_lines draws each
    // side thickness / 2 inside the rect, so a thinner or fractional side can
    // fall between pixel centers and not show. Each edge is rounded on its
    // own so the box doesn't jitter as the view scrolls.
    let ${v}view_x = (${v}map.x + ${!view}.x * ${v}scale).round();
    let ${v}view_y = (${v}map.y + ${!view}.y * ${v}scale).round();
    let ${v}view_right = (${v}map.x + (${!view}.x + screen_width()) * ${v}scale).round();
    let ${v}view_bottom = (${v}map.y + (${!view}.y + screen_height() - HUD_H) * ${v}scale).round();
    draw_rectangle_lines(
        ${v}view_x,
        ${v}view_y,
        ${v}view_right - ${v}view_x,
        ${v}view_bottom - ${v}view_y,
        2.0,
        WHITE,
    );

EOF
