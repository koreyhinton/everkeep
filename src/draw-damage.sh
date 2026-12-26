#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Buildings Ruins View Me Light BarTextures FxTextures

cat << EOF

    // over the world, under the fog: the damage monsters have done, for
    // this player's buildings and the ones they can see (the fog cell at
    // its base at least half lit, as for a rival's unit). BarTextures are
    // the progress bar's [base, fill]; FxTextures are Particle FX's
    // [Fire_01 (8 frames of 64 px), Explosion_01 (8 frames of 192 px)].
    // - A hurt building has a health bar over its progress bar's place,
    //   128 px wide, its fill as long as the hp left.
    // - Under half its hp, it burns: a flame for each 64 px of its
    //   footprint, along the footprint's middle.
    // - A ruin (World::ruins) blows up for its first 8 frames, and burns
    //   until its ticks run out, fading over its last second.
    let ${v}fps = 12.0;
    let ${v}flicker = (get_time() * ${v}fps) as usize;
    let ${v}lit = |at: Vec2| {
        let ${v}cell = ((at.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W + ((at.x / FOG_CELL) as usize).min(FOG_W - 1);
        ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5
    };
    let ${v}flames = |hitbox: Rect| ((hitbox.w / 64.0) as usize).max(1);
    for ${v}building in ${!buildings}.iter().filter(|building| building.owner == ${!me} || ${v}lit(building.pos)) {
        let ${v}max_hp = BUILDING_INFO[${v}building.kind as usize].max_hp;
        let ${v}hitbox = ${v}building.hitbox;
        if ${v}building.wounds > 0 {
            let ${v}w = 128.0;
            let ${v}x = ${v}building.pos.x - ${v}w / 2.0 - ${!view}.x;
            let ${v}y = ${v}building.pos.y + ${v}hitbox.y - 64.0 - ${!view}.y;
            let ${v}pieces = [
                (Rect::new(48.0, 16.0, 16.0, 32.0), ${v}x, 16.0),
                (Rect::new(128.0, 16.0, 64.0, 32.0), ${v}x + 16.0, ${v}w - 32.0),
                (Rect::new(256.0, 16.0, 16.0, 32.0), ${v}x + ${v}w - 16.0, 16.0),
            ];
            for (${v}source, ${v}left, ${v}width) in ${v}pieces {
                draw_texture_ex(
                    &${!bar_textures}[0],
                    ${v}left,
                    ${v}y,
                    WHITE,
                    DrawTextureParams { source: Some(${v}source), dest_size: Some(vec2(${v}width, 32.0)), ..Default::default() },
                );
            }
            let ${v}left_hp = ${v}max_hp.saturating_sub(${v}building.wounds) as f32 / ${v}max_hp as f32;
            draw_texture_ex(
                &${!bar_textures}[1],
                ${v}x + 16.0,
                ${v}y + 14.0,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(0.0, 30.0, 64.0, 3.0)),
                    dest_size: Some(vec2((${v}w - 32.0) * ${v}left_hp, 3.0)),
                    ..Default::default()
                },
            );
        }
        if ${v}building.wounds * 2 >= ${v}max_hp {
            let ${v}n = ${v}flames(${v}hitbox);
            for ${v}k in 0..${v}n {
                let ${v}x = ${v}building.pos.x + ${v}hitbox.x + ${v}hitbox.w * (${v}k as f32 + 0.5) / ${v}n as f32;
                draw_texture_ex(
                    &${!fx_textures}[0],
                    ${v}x - 32.0 - ${!view}.x,
                    ${v}building.pos.y + ${v}hitbox.y / 2.0 - 64.0 - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(((${v}flicker + ${v}k * 3) % 8) as f32 * 64.0, 0.0, 64.0, 64.0)),
                        ..Default::default()
                    },
                );
            }
        }
    }
    for ${v}ruin in ${!ruins}.iter().filter(|ruin| ruin.owner == ${!me} || ${v}lit(ruin.pos)) {
        let ${v}hitbox = ${v}ruin.hitbox;
        let ${v}frame = ((RUIN_TICKS - ${v}ruin.ticks.min(RUIN_TICKS)) as f32 * TICK_SECS * ${v}fps as f32) as usize;
        let ${v}fade = Color::new(1.0, 1.0, 1.0, (${v}ruin.ticks as f32 * TICK_SECS).min(1.0));
        let ${v}n = ${v}flames(${v}hitbox);
        for ${v}k in 0..${v}n {
            let ${v}x = ${v}ruin.pos.x + ${v}hitbox.x + ${v}hitbox.w * (${v}k as f32 + 0.5) / ${v}n as f32;
            draw_texture_ex(
                &${!fx_textures}[0],
                ${v}x - 32.0 - ${!view}.x,
                ${v}ruin.pos.y + ${v}hitbox.y / 2.0 - 32.0 - ${!view}.y,
                ${v}fade,
                DrawTextureParams {
                    source: Some(Rect::new(((${v}flicker + ${v}k * 3) % 8) as f32 * 64.0, 0.0, 64.0, 64.0)),
                    ..Default::default()
                },
            );
        }
        if ${v}frame < 8 {
            draw_texture_ex(
                &${!fx_textures}[1],
                ${v}ruin.pos.x - 96.0 - ${!view}.x,
                ${v}ruin.pos.y + ${v}hitbox.y / 2.0 - 96.0 - ${!view}.y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}frame as f32 * 192.0, 0.0, 192.0, 192.0)),
                    ..Default::default()
                },
            );
        }
    }

EOF
