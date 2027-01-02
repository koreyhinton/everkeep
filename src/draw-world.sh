#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Props View BuildingTextures PawnTextures PropTextures Tiles TreeTextures Me Light BarTextures Lairs Landmarks LairTextures FenceTexture Neighbors Fading Now

cat << EOF

    // draw buildings, units, the yards' props, the lairs' props and the map's trees back to
    // front (by the y of their feet or base, or a tree's tile bottom), in
    // screen space. BuildingTextures is per owner, then [Castle, House1,
    // House2, House3, Archery, Barracks, Tower] (BUILDING_INFO's texture); PawnTextures is per
    // owner, then UNIT_SHEETS (MONSTER_SHEETS for the monsters, last;
    // unit-sheet.sh picks one, Unit::sheet); LairTextures are by
    // LairPropKind (for the Landmarks too); PropTextures are the
    // six gold stones, then the sheep's 6 idle frames of 128 px; TreeTextures
    // are 4 kinds of 8-frame swaying trees, 192 px wide (a yard's tree is
    // Tree3 or Tree4). BarTextures are the progress bar's [base, fill].
    // FenceTexture is the Wooden Fence's 4 x 3 sheet of 64 px pieces: a
    // fence tile draws the piece FENCE_PIECES gives for its fence
    // neighbors, in its tile, sorted by its tile's bottom like a tree.
    // Two neighbor houses (Neighbors, from neighbor-houses.sh) are linked by
    // a short run of it behind them, across the gap between (a left and a
    // right end piece), sorted by its bottom, where the houses' backs are.
    let ${v}building = 0u8;
    let ${v}unit = 1u8;
    let ${v}tree = 2u8;
    let ${v}prop = 3u8;
    let ${v}lair = 4u8;
    let ${v}fence = 5u8;
    let ${v}landmark = 6u8;
    let ${v}link = 7u8;
    let ${v}gone = 8u8;
    let mut ${v}order: Vec<(f32, u8, usize)> = vec![]; // (y, kind, index)
    // under the fog: a rival building once seen, a rival unit only while the
    // fog cell at its feet is at least half lit (Light, from update-fog.sh)
    for (${v}i, ${v}b) in ${!buildings}.iter().enumerate() {
        if ${v}b.owner == ${!me} || ${v}b.seen {
            ${v}order.push((${v}b.pos.y, ${v}building, ${v}i));
        }
    }
    // the links: each house on show with a neighbor on show on its right
    for (${v}i, ${v}b) in ${!buildings}.iter().enumerate() {
        let ${v}linked = ${!neighbors}.contains(&${v}b.id)
            && (${v}b.owner == ${!me} || ${v}b.seen)
            && ${!buildings}.iter().any(|building| {
                ${!neighbors}.contains(&building.id)
                    && building.owner == ${v}b.owner
                    && building.kind == BuildingKind::House
                    && building.pos == ${v}b.pos + vec2(NEIGHBOR_GAP, 0.0)
                    && (building.owner == ${!me} || building.seen)
            });
        if ${v}linked {
            ${v}order.push((${v}b.pos.y + NEIGHBOR_FENCE_Y + TILE, ${v}link, ${v}i));
        }
    }
    // a yard's props, with their house: this player's, or a rival's once
    // seen; a slaughtered sheep isn't there until it's back
    for (${v}i, ${v}p) in ${!props}.iter().enumerate() {
        let ${v}shown = ${v}p.away == 0
            && ${!buildings}
                .iter()
                .any(|building| building.id == ${v}p.house && (building.owner == ${!me} || building.seen));
        if ${v}shown {
            ${v}order.push((${v}p.pos.y, ${v}prop, ${v}i));
        }
    }
    // the units gone, fading out where they were (watch-deaths.sh)
    for (${v}i, ${v}f) in ${!fading}.iter().enumerate() {
        ${v}order.push((${v}f.pos.y, ${v}gone, ${v}i));
    }
    for (${v}i, ${v}u) in ${!units}.iter().enumerate() {
        let ${v}cell = ((${v}u.pos.y / FOG_CELL) as usize).min(FOG_H - 1) * FOG_W
            + ((${v}u.pos.x / FOG_CELL) as usize).min(FOG_W - 1);
        let ${v}in_sight = ${!light}.get(${v}cell).copied().unwrap_or(0.0) >= 0.5;
        if ${v}u.owner == ${!me} || ${v}in_sight {
            ${v}order.push((${v}u.pos.y, ${v}unit, ${v}i));
        }
    }
    // the lairs' props, like the trees: always there, under the fog, so
    // they stay in view once explored; index: lair * 256 + prop
    for (${v}i, ${v}camp) in ${!lairs}.iter().enumerate() {
        for (${v}j, (_, ${v}offset)) in ${v}camp.props.iter().enumerate() {
            ${v}order.push((${v}camp.pos.y + ${v}offset.y, ${v}lair, ${v}i * 256 + ${v}j));
        }
    }
    // and the map's landmarks, the same way
    for (${v}i, (_, ${v}pos)) in ${!landmarks}.iter().enumerate() {
        ${v}order.push((${v}pos.y, ${v}landmark, ${v}i));
    }
    // trees near the screen (a tree's picture reaches past its tile on each
    // side, and up to 4 tiles above it); index: row * 4096 + column
    for (${v}row, ${v}line) in ${!tiles}.iter().enumerate() {
        for (${v}col, ${v}tile) in ${v}line.chars().enumerate() {
            let ${v}left = ${v}col as f32 * TILE - ${!view}.x;
            let ${v}bottom = (${v}row + 1) as f32 * TILE - ${!view}.y;
            let ${v}near = (${v}tile == 'T' || ${v}tile == 'F')
                && ${v}left > -2.0 * TILE
                && ${v}left < screen_width() + TILE
                && ${v}bottom > -TILE
                && ${v}bottom < screen_height() + 4.0 * TILE;
            if ${v}near {
                let ${v}which = if ${v}tile == 'F' { ${v}fence } else { ${v}tree };
                ${v}order.push((${v}bottom + ${!view}.y, ${v}which, ${v}row * 4096 + ${v}col));
            }
        }
    }
    ${v}order.sort_by(|a, b| a.0.total_cmp(&b.0));
    // trees sway: each is a few frames ahead of its neighbors
    let ${v}sway = (get_time() * 8.0) as usize;
    for (_, ${v}kind, ${v}i) in ${v}order.iter() {
        if *${v}kind == ${v}tree {
            let ${v}col = *${v}i % 4096;
            let ${v}row = *${v}i / 4096;
            let ${v}which = (${v}col * 7 + ${v}row * 3) % 4;
            // Tree1 and Tree2 are 256 px tall, Tree3 and Tree4 192; the trunk
            // stands TREE_BASE px above the picture's bottom
            let ${v}h = if ${v}which < 2 { 256.0 } else { 192.0 };
            let ${v}frame = (${v}sway + ${v}col * 3 + ${v}row * 5) % 8;
            draw_texture_ex(
                &${!tree_textures}[${v}which],
                ${v}col as f32 * TILE + TILE / 2.0 - 96.0 - ${!view}.x,
                (${v}row + 1) as f32 * TILE - ${v}h + TREE_BASE - ${!view}.y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}frame as f32 * 192.0, 0.0, 192.0, ${v}h)),
                    ..Default::default()
                },
            );
        } else if *${v}kind == ${v}fence {
            let ${v}col = *${v}i % 4096;
            let ${v}row = *${v}i / 4096;
            let ${v}is_fence = |row: Option<usize>, col: Option<usize>| {
                row.zip(col).and_then(|(row, col)| ${!tiles}.get(row).and_then(|line| line.chars().nth(col))) == Some('F')
            };
            let ${v}sides = ${v}is_fence(Some(${v}row), ${v}col.checked_sub(1)) as usize
                | (${v}is_fence(Some(${v}row), Some(${v}col + 1)) as usize) << 1
                | (${v}is_fence(${v}row.checked_sub(1), Some(${v}col)) as usize) << 2
                | (${v}is_fence(Some(${v}row + 1), Some(${v}col)) as usize) << 3;
            let (${v}piece_col, ${v}piece_row) = FENCE_PIECES[${v}sides];
            draw_texture_ex(
                &${!fence_texture},
                ${v}col as f32 * TILE - ${!view}.x,
                ${v}row as f32 * TILE - ${!view}.y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}piece_col as f32 * TILE, ${v}piece_row as f32 * TILE, TILE, TILE)),
                    ..Default::default()
                },
            );
        } else if *${v}kind == ${v}link {
            let ${v}b = &${!buildings}[*${v}i];
            // from the house's right wall: a left end piece, then a right one
            for (${v}k, ${v}sides) in [2usize, 1].into_iter().enumerate() {
                let (${v}piece_col, ${v}piece_row) = FENCE_PIECES[${v}sides];
                draw_texture_ex(
                    &${!fence_texture},
                    ${v}b.pos.x + ${v}b.hitbox.right() + ${v}k as f32 * TILE - ${!view}.x,
                    ${v}b.pos.y + NEIGHBOR_FENCE_Y - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(${v}piece_col as f32 * TILE, ${v}piece_row as f32 * TILE, TILE, TILE)),
                        ..Default::default()
                    },
                );
            }
        } else if *${v}kind == ${v}lair || *${v}kind == ${v}landmark {
            let (${v}prop_kind, ${v}pos) = if *${v}kind == ${v}lair {
                let ${v}camp = &${!lairs}[*${v}i / 256];
                let (${v}prop_kind, ${v}offset) = ${v}camp.props[*${v}i % 256];
                (${v}prop_kind, ${v}camp.pos + ${v}offset)
            } else {
                ${!landmarks}[*${v}i]
            };
            let ${v}info = &LAIR_PROP_INFO[${v}prop_kind as usize];
            let ${v}at = ${v}pos + ${v}info.offset - ${!view};
            let ${v}frame = ${v}sway % ${v}info.frames as usize;
            draw_texture_ex(
                &${!lair_textures}[${v}prop_kind as usize],
                ${v}at.x,
                ${v}at.y,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(${v}frame as f32 * ${v}info.size.x, 0.0, ${v}info.size.x, ${v}info.size.y)),
                    ..Default::default()
                },
            );
        } else if *${v}kind == ${v}prop {
            let ${v}p = &${!props}[*${v}i];
            let ${v}frame = (${v}sway + *${v}i * 3) % 8;
            match ${v}p.kind {
                // a tree's trunk stands TREE_BASE above its picture's bottom
                PropKind::Tree => draw_texture_ex(
                    &${!tree_textures}[(${v}p.variant as usize).min(3)],
                    ${v}p.pos.x - 96.0 - ${!view}.x,
                    ${v}p.pos.y - 192.0 + TREE_BASE - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(${v}frame as f32 * 192.0, 0.0, 192.0, 192.0)),
                        ..Default::default()
                    },
                ),
                // a gold stone and a sheep stand on the lower part of their
                // 128 px pictures
                PropKind::Gold => draw_texture_ex(
                    &${!prop_textures}[(${v}p.variant as usize).min(5)],
                    ${v}p.pos.x - 64.0 - ${!view}.x,
                    ${v}p.pos.y - 96.0 - ${!view}.y,
                    WHITE,
                    DrawTextureParams::default(),
                ),
                PropKind::Sheep => draw_texture_ex(
                    &${!prop_textures}[6],
                    ${v}p.pos.x - 64.0 - ${!view}.x,
                    ${v}p.pos.y - 96.0 - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new((${v}frame % 6) as f32 * 128.0, 0.0, 128.0, 128.0)),
                        ..Default::default()
                    },
                ),
            }
        } else if *${v}kind == ${v}gone {
            // drawn as it was, fading out over FADE_SECS, darkening a little
            let ${v}f = &${!fading}[*${v}i];
            let ${v}left = (1.0 - (${!now} - ${v}f.at) / FADE_SECS).clamp(0.0, 1.0) as f32;
            let ${v}shade = 0.6 + 0.4 * ${v}left;
            draw_texture_ex(
                &${!pawn_textures}[${v}f.owner.min(MONSTERS)][${v}f.sheet],
                ${v}f.pos.x - ${v}f.frame.w / 2.0 - ${!view}.x,
                ${v}f.pos.y - (${v}f.frame.h * 2.0 / 3.0).round() - ${!view}.y,
                Color::new(${v}shade, ${v}shade, ${v}shade, ${v}left),
                DrawTextureParams {
                    source: Some(${v}f.frame),
                    flip_x: ${v}f.flip,
                    ..Default::default()
                },
            );
        } else if *${v}kind == ${v}unit {
            let ${v}unit = &${!units}[*${v}i];
            // feet sit halfway across its square frame and two thirds down
            // it, at (96, 128) in a 192 px one. No frame until
            // the unit's sprite has animated once, so skip it until then.
            if ${v}unit.frame.w > 0.0 {
                // its sheet, from unit-sheet.sh: what it's doing, with its tool
                draw_texture_ex(
                    &${!pawn_textures}[${v}unit.owner.min(MONSTERS)][${v}unit.sheet],
                    ${v}unit.pos.x - ${v}unit.frame.w / 2.0 - ${!view}.x,
                    ${v}unit.pos.y - (${v}unit.frame.h * 2.0 / 3.0).round() - ${!view}.y,
                    WHITE,
                    DrawTextureParams {
                        source: Some(${v}unit.frame),
                        flip_x: ${v}unit.flip,
                        ..Default::default()
                    },
                );
            }
            // a health bar over anyone hurt, as the progress bars below
            // but 64 px wide, its fill as long as the hp left
            let ${v}max_hp = UNIT_INFO[${v}unit.kind as usize].max_hp;
            if ${v}unit.wounds > 0 && ${v}unit.frame.w > 0.0 {
                let ${v}x = ${v}unit.pos.x - 32.0 - ${!view}.x;
                let ${v}y = ${v}unit.pos.y - (${v}unit.frame.h * 0.45).round() - 32.0 - ${!view}.y;
                let ${v}pieces = [
                    (Rect::new(48.0, 16.0, 16.0, 32.0), ${v}x, 16.0),
                    (Rect::new(128.0, 16.0, 64.0, 32.0), ${v}x + 16.0, 32.0),
                    (Rect::new(256.0, 16.0, 16.0, 32.0), ${v}x + 48.0, 16.0),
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
                let ${v}left_hp = ${v}max_hp.saturating_sub(${v}unit.wounds) as f32 / ${v}max_hp as f32;
                draw_texture_ex(
                    &${!bar_textures}[1],
                    ${v}x + 16.0,
                    ${v}y + 14.0,
                    WHITE,
                    DrawTextureParams {
                        source: Some(Rect::new(0.0, 30.0, 64.0, 3.0)),
                        dest_size: Some(vec2(32.0 * ${v}left_hp, 3.0)),
                        ..Default::default()
                    },
                );
            }
        } else {
            let ${v}building = &${!buildings}[*${v}i];
            // see-through while it's still going up, or coming down
            let ${v}tint = if ${v}building.built >= BUILDING_INFO[${v}building.kind as usize].build_ticks && ${v}building.selling == 0 { WHITE } else { Color::new(1.0, 1.0, 1.0, 0.5) };
            draw_texture(
                &${!building_textures}[${v}building.owner.min(1)][BUILDING_INFO[${v}building.kind as usize].texture
                    + ${v}building.variant as usize % BUILDING_INFO[${v}building.kind as usize].textures],
                ${v}building.pos.x + BUILDING_INFO[${v}building.kind as usize].texture_offset.x - ${!view}.x,
                ${v}building.pos.y + BUILDING_INFO[${v}building.kind as usize].texture_offset.y - ${!view}.y,
                ${v}tint,
            );
            // the archer each of its upgrades brought, standing idle, or
            // one that shoots drawing its bow for ARCHER_SHOOT_TICKS after
            // a shot (shoot.sh), facing the monster it aims at
            let ${v}aim_at = ${v}building.aim.and_then(|id| ${!units}.iter().find(|unit| unit.id == id)).map(|unit| unit.pos);
            let ${v}shot_ago = ARCHER_COOLDOWN.saturating_sub(${v}building.reload);
            for (${v}n, ${v}upgrade) in BUILDING_INFO[${v}building.kind as usize].upgrades[..${v}building.level].iter().enumerate() {
                let ${v}aim = ${v}aim_at.filter(|_| ${v}upgrade.shoots);
                let ${v}shooting = ${v}aim.is_some() && ${v}shot_ago < ARCHER_SHOOT_TICKS;
                let (${v}sheet, ${v}frame) = if ${v}shooting {
                    (ARCHER_SHOOT_SHEET, (${v}shot_ago * UNIT_SHEETS[ARCHER_SHOOT_SHEET].1 / ARCHER_SHOOT_TICKS) as usize)
                } else {
                    (ARCHER_SHEET, (${v}sway + ${v}n * 3) % UNIT_SHEETS[ARCHER_SHEET].1 as usize)
                };
                let ${v}archer_x = ${v}building.pos.x + ${v}upgrade.archer.x;
                draw_texture_ex(
                    &${!pawn_textures}[${v}building.owner.min(1)][${v}sheet],
                    ${v}archer_x - 96.0 - ${!view}.x,
                    ${v}building.pos.y + ${v}upgrade.archer.y - 128.0 - ${!view}.y,
                    ${v}tint,
                    DrawTextureParams {
                        source: Some(Rect::new(${v}frame as f32 * 192.0, 0.0, 192.0, 192.0)),
                        flip_x: ${v}aim.map_or(${v}upgrade.archer_flip, |at| at.x < ${v}archer_x),
                        ..Default::default()
                    },
                );
            }
        }
    }

    // a white rectangle around each selected hitbox, padded a little
    let ${v}pad = 4.0;
    for ${v}unit in ${!units}.iter().filter(|unit| unit.selected) {
        draw_rectangle_lines(
            ${v}unit.pos.x + ${v}unit.hitbox.x - ${v}pad - ${!view}.x,
            ${v}unit.pos.y + ${v}unit.hitbox.y - ${v}pad - ${!view}.y,
            ${v}unit.hitbox.w + 2.0 * ${v}pad,
            ${v}unit.hitbox.h + 2.0 * ${v}pad,
            2.0,
            WHITE,
        );
    }
    for ${v}building in ${!buildings}.iter().filter(|building| building.selected) {
        draw_rectangle_lines(
            ${v}building.pos.x + ${v}building.hitbox.x - ${v}pad - ${!view}.x,
            ${v}building.pos.y + ${v}building.hitbox.y - ${v}pad - ${!view}.y,
            ${v}building.hitbox.w + 2.0 * ${v}pad,
            ${v}building.hitbox.h + 2.0 * ${v}pad,
            2.0,
            WHITE,
        );
    }

    // a progress bar over each of this player's buildings while it's going
    // up, coming down, upgrading or training, centered over its footprint. The bar's base is three
    // pieces (end caps 16 px wide, a middle that stretches) and its fill a
    // 3 px strip, stretched to how far along it is.
    for ${v}building in ${!buildings}.iter().filter(|building| building.owner == ${!me}) {
        let ${v}done = if ${v}building.selling > 0 {
            Some(1.0 - ${v}building.selling as f32 / ${v}building.sell_total.max(${v}building.selling) as f32)
        } else if ${v}building.built < BUILDING_INFO[${v}building.kind as usize].build_ticks {
            Some(${v}building.built as f32 / BUILDING_INFO[${v}building.kind as usize].build_ticks as f32)
        } else if ${v}building.upgrading > 0 {
            let ${v}ticks = BUILDING_INFO[${v}building.kind as usize].upgrades[${v}building.level].ticks;
            Some(1.0 - ${v}building.upgrading as f32 / ${v}ticks as f32)
        } else if ${v}building.training > 0 {
            Some(1.0 - ${v}building.training as f32 / BUILDING_INFO[${v}building.kind as usize].train_ticks as f32)
        } else {
            None
        };
        if let Some(${v}done) = ${v}done {
            let ${v}w = 160.0;
            let ${v}x = ${v}building.pos.x - ${v}w / 2.0 - ${!view}.x;
            let ${v}y = ${v}building.pos.y + ${v}building.hitbox.y - 40.0 - ${!view}.y;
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
                    DrawTextureParams {
                        source: Some(${v}source),
                        dest_size: Some(vec2(${v}width, 32.0)),
                        ..Default::default()
                    },
                );
            }
            draw_texture_ex(
                &${!bar_textures}[1],
                ${v}x + 16.0,
                ${v}y + 14.0,
                WHITE,
                DrawTextureParams {
                    source: Some(Rect::new(0.0, 30.0, 64.0, 3.0)),
                    dest_size: Some(vec2((${v}w - 32.0) * ${v}done.clamp(0.0, 1.0), 3.0)),
                    ..Default::default()
                },
            );
        }
    }

EOF
