#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} BossFell Ticks View DeathTextures

cat << EOF

    // Local, on the ground under the units: the boss's body where it fell
    // in sight (BossFell, from boss-watch.sh), its kind's MONSTER_DEATHS
    // sheets drawn over each other, playing once (DEATH_FRAMES at 10 a
    // second), then lying on its last frame until BOSS_CORPSE_TICKS. Feet
    // sit as a unit's do, halfway across and two thirds down a frame.
    if let Some((${v}pos, ${v}flip, ${v}kind, ${v}tick)) = ${!boss_fell} {
        let ${v}age = ${!ticks}.saturating_sub(${v}tick);
        let ${v}frame = (${v}age / 6).min(DEATH_FRAMES - 1);
        let ${v}sheets = (${v}kind as usize).checked_sub(UnitKind::TorchGoblin as usize).and_then(|k| ${!death_textures}.get(k));
        if let Some(${v}sheets) = ${v}sheets.filter(|_| ${v}age < BOSS_CORPSE_TICKS) {
            for ${v}texture in ${v}sheets.iter() {
                draw_texture_ex(
                    ${v}texture,
                    ${v}pos.x - DEATH_FRAME / 2.0 - ${!view}.x,
                    ${v}pos.y - (DEATH_FRAME * 2.0 / 3.0).round() - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(${v}frame as f32 * DEATH_FRAME, 0.0, DEATH_FRAME, DEATH_FRAME)),
                        flip_x: ${v}flip,
                        ..Default::default()
                    },
                );
            }
        }
    }

EOF
