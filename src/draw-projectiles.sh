#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Projectiles View ProjectileTextures Light Blasts BlastTextures

cat << EOF

    // what's in flight (World::projectiles), over the world and under the
    // fog, where this player can see (the fog cell it's over at least half
    // lit, as for a rival's unit). ProjectileTextures are by ProjectileKind.
    // An arrow points the way it flies; a bone, an acorn or a hex plays
    // through its frames. Then the Blasts where hexes exploded, in sight
    // too: their kind's blast sheet (BlastTextures, by ProjectileKind),
    // a frame each 6 ticks of its age, centered on the body it hit.
    for ${v}shot in ${!projectiles}.iter() {
        let ${v}cell = ((${v}shot.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((${v}shot.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        let ${v}info = &PROJECTILE_INFO[${v}shot.kind as usize];
        let ${v}heading = ${v}shot.to - ${v}shot.pos;
        let ${v}spinning = ${v}info.frames > 1;
        let ${v}frame = if ${v}spinning { (get_time() * 12.0) as u32 % ${v}info.frames } else { 0 };
        let ${v}angle = if ${v}spinning { 0.0 } else { ${v}heading.y.atan2(${v}heading.x) };
        if ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5 {
            draw_texture_ex(
                &${!projectile_textures}[${v}shot.kind as usize],
                ${v}shot.pos.x - ${v}info.size / 2.0 - ${!view}.x,
                ${v}shot.pos.y - ${v}info.size / 2.0 - ${!view}.y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}frame as f32 * ${v}info.size, 0.0, ${v}info.size, ${v}info.size)),
                    rotation: ${v}angle,
                    ..Default::default()
                },
            );
        }
    }
    for ${v}blast in ${!blasts}.iter() {
        let ${v}cell = ((${v}blast.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((${v}blast.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        let ${v}sheet = PROJECTILE_INFO[${v}blast.kind as usize].blast;
        if let (Some((_, ${v}frames, ${v}size)), Some(Some(${v}texture))) = (${v}sheet, ${!blast_textures}.get(${v}blast.kind as usize)) {
            if ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5 {
                let ${v}frame = (${v}blast.ticks / 6).min(${v}frames - 1);
                draw_texture_ex(
                    ${v}texture,
                    ${v}blast.pos.x - ${v}size / 2.0 - ${!view}.x,
                    ${v}blast.pos.y - BODY_HEIGHT - ${v}size / 2.0 - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(${v}frame as f32 * ${v}size, 0.0, ${v}size, ${v}size)),
                        ..Default::default()
                    },
                );
            }
        }
    }

EOF
