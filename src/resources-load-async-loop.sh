#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Resources

cat << EOF

    let ${v}ResCo = ResourceCoroutines {
        // per owner: blue's and red's UNIT_SHEETS, then MONSTER_SHEETS
        pawn_cos: ["Blue", "Red"]
            .iter()
            .map(|color| UNIT_SHEETS.iter().map(|(sheet, _)| format!("Units/{color} Units/{sheet}.png")).collect())
            .chain([MONSTER_SHEETS.iter().map(|(sheet, ..)| format!("Enemy Pack/{sheet}.png")).collect()])
            .map(|paths: Vec<String>| {
                paths
                    .into_iter()
                    .map(|path| start_coroutine(async move { load_texture(&path).await }))
                    .collect()
            })
            .collect(),
        // by LairPropKind (the lairs' props and the maps' landmarks)
        lair_cos: LAIR_PROP_INFO
            .iter()
            .map(|info| format!("{}.png", info.picture))
            .map(|path| start_coroutine(async move { load_texture(&path).await }))
            .collect(),
        // by monster kind, from TorchGoblin
        death_cos: MONSTER_DEATHS
            .iter()
            .map(|sheets| {
                sheets
                    .iter()
                    .map(|sheet| format!("Enemy Pack/{sheet}.png"))
                    .map(|path| start_coroutine(async move { load_texture(&path).await }))
                    .collect()
            })
            .collect(),
        // by ProjectileKind
        projectile_cos: PROJECTILE_INFO
            .iter()
            .map(|info| start_coroutine(load_texture(info.picture)))
            .collect(),
        // by ProjectileKind: its blast's sheet, for one that explodes
        blast_cos: PROJECTILE_INFO
            .iter()
            .map(|info| info.blast.map(|(sheet, ..)| start_coroutine(load_texture(sheet))))
            .collect(),
        // per owner, then [Castle, House1, House2, House3, Archery, Barracks, Tower]
        building_cos: ["Blue", "Red"]
            .iter()
            .map(|color| {
                ["Castle", "House1", "House2", "House3", "Archery", "Barracks", "Tower"]
                    .iter()
                    .map(|name| {
                        let ${v}path = format!("Buildings/{color} Buildings/{name}.png");
                        start_coroutine(async move { load_texture(&${v}path).await })
                    })
                    .collect()
            })
            .collect(),
        // the six gold stones, then the sheep
        prop_cos: (1..=6)
            .map(|n| format!("Terrain/Resources/Gold/Gold Stones/Gold Stone {n}.png"))
            .chain(["Terrain/Resources/Meat/Sheep/Sheep_Idle.png".to_string()])
            .map(|path| start_coroutine(async move { load_texture(&path).await }))
            .collect(),
        bar_cos: [
            start_coroutine(load_texture("UI Elements/UI Elements/Bars/SmallBar_Base.png")),
            start_coroutine(load_texture("UI Elements/UI Elements/Bars/SmallBar_Fill.png")),
        ],
        fx_cos: [
            start_coroutine(load_texture("Particle FX/Fire_01.png")),
            start_coroutine(load_texture("Particle FX/Explosion_01.png")),
        ],
        paper_co: start_coroutine(load_texture("UI Elements/UI Elements/Papers/RegularPaper.png")),
        grass_co: start_coroutine(load_texture("Terrain/Tileset/Tilemap_color1.png")),
        fence_co: start_coroutine(load_texture("Enemy Pack/Extra/Wooden Fence/Wooden Fence_64x64 tile.png")),
        tree_cos: [
            start_coroutine(load_texture("Terrain/Resources/Wood/Trees/Tree1.png")),
            start_coroutine(load_texture("Terrain/Resources/Wood/Trees/Tree2.png")),
            start_coroutine(load_texture("Terrain/Resources/Wood/Trees/Tree3.png")),
            start_coroutine(load_texture("Terrain/Resources/Wood/Trees/Tree4.png")),
        ],
        // the story's music, the battle's, then the night's
        music_cos: [
            start_coroutine(load_sound("Music/Crusade.ogg")),
            start_coroutine(load_sound("Music/Epic_Battle.ogg")),
            start_coroutine(load_sound("Music/Dark_Fantasy.ogg")),
        ],
    };

    let ${v}load_start = get_time();
    let mut ${v}loading = true;
    while ${v}loading {
        let ${v}loaded = (!FORCE_VISIBLE_LOAD_SCREEN || get_time() - ${v}load_start >= 2.0)
            && ${v}ResCo.pawn_cos.iter().flatten().all(|co| co.is_done())
            && ${v}ResCo.building_cos.iter().flatten().all(|co| co.is_done())
            && ${v}ResCo.prop_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.lair_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.death_cos.iter().flatten().all(|co| co.is_done())
            && ${v}ResCo.projectile_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.blast_cos.iter().flatten().all(|co| co.is_done())
            && ${v}ResCo.bar_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.fx_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.paper_co.is_done()
            && ${v}ResCo.grass_co.is_done()
            && ${v}ResCo.fence_co.is_done()
            && ${v}ResCo.tree_cos.iter().all(|co| co.is_done())
            && ${v}ResCo.music_cos.iter().all(|co| co.is_done());
        ${v}loading = !${v}loaded;
        if ${v}loading {
            clear_background(BLACK);
            let ${v}cx = screen_width() / 2.0;
            let ${v}cy = screen_height() / 2.0;
            let ${v}p = ((get_time() % 1.6) / 1.6) as f32; // 0..1 over 1.6 s
            let (${v}start, ${v}arc) = if ${v}p < 0.5 {
                (0.0, ${v}p * 2.0 * 360.0) // filling: front edge sweeps
            } else {
                let ${v}e = (${v}p - 0.5) * 2.0 * 360.0;
                (${v}e, 360.0 - ${v}e) // emptying: back edge chases
            };
            draw_circle(${v}cx, ${v}cy, 24.0, Color::new(1.0, 1.0, 1.0, 0.15)); // faint track
            draw_arc(${v}cx, ${v}cy, 64, 0.0, -90.0 + ${v}start, 24.0, ${v}arc, WHITE);
            next_frame().await;
        }
    }

    // Tiny Swords has no font, and its UI panels are 9-slice pieces with gaps,
    // so the menu uses plain colors from its palette and macroquad's default font
    let ${v}paper = Color::from_rgba(239, 225, 197, 255);
    let ${v}ink = Color::from_rgba(60, 50, 40, 255);
    let ${v}teal = Color::from_rgba(70, 145, 155, 255);
    let ${v}window_style = root_ui()
        .style_builder()
        .color(${v}paper)
        .build();
    let ${v}button_style = root_ui()
        .style_builder()
        .color(${v}teal)
        .color_hovered(Color::from_rgba(90, 170, 180, 255))
        .color_clicked(Color::from_rgba(45, 105, 115, 255))
        .margin(RectOffset::new(24.0, 24.0, 10.0, 10.0))
        .text_color(WHITE)
        .font_size(48)
        .build();
    let ${v}label_style = root_ui()
        .style_builder()
        .text_color(${v}ink)
        .font_size(40)
        .build();

    let ${!resources} = Resources {
        // per owner: blue's and red's UNIT_SHEETS, then MONSTER_SHEETS
        pawn_textures: ${v}ResCo
            .pawn_cos
            .iter()
            .map(|cos| cos.iter().map(|co| co.retrieve().unwrap()).collect::<Result<Vec<_>, _>>())
            .collect::<Result<Vec<_>, _>>()?,
        // per owner, then [Castle, House1, House2, House3, Archery, Barracks, Tower]
        building_textures: ${v}ResCo
            .building_cos
            .iter()
            .map(|cos| cos.iter().map(|co| co.retrieve().unwrap()).collect::<Result<Vec<_>, _>>())
            .collect::<Result<Vec<_>, _>>()?,
        // the six gold stones, then the sheep
        prop_textures: ${v}ResCo.prop_cos.iter().map(|co| co.retrieve().unwrap()).collect::<Result<Vec<_>, _>>()?,
        // by LairPropKind: an optional picture that's missing is a clear
        // pixel, so its prop draws as nothing
        lair_textures: ${v}ResCo
            .lair_cos
            .iter()
            .zip(LAIR_PROP_INFO.iter())
            .map(|(co, info)| match co.retrieve().unwrap() {
                Err(_) if info.optional => Ok(Texture2D::from_rgba8(1, 1, &[0, 0, 0, 0])),
                loaded => loaded,
            })
            .collect::<Result<Vec<_>, _>>()?,
        // by monster kind, from TorchGoblin (MONSTER_DEATHS)
        death_textures: ${v}ResCo
            .death_cos
            .iter()
            .map(|cos| cos.iter().map(|co| co.retrieve().unwrap()).collect::<Result<Vec<_>, _>>())
            .collect::<Result<Vec<_>, _>>()?,
        // by ProjectileKind
        projectile_textures: ${v}ResCo.projectile_cos.iter().map(|co| co.retrieve().unwrap()).collect::<Result<Vec<_>, _>>()?,
        // by ProjectileKind, for one that explodes (PROJECTILE_INFO blast)
        blast_textures: ${v}ResCo
            .blast_cos
            .iter()
            .map(|co| co.as_ref().map(|co| co.retrieve().unwrap()).transpose())
            .collect::<Result<Vec<_>, _>>()?,
        // the progress bar's [base, fill]
        bar_textures: [
            ${v}ResCo.bar_cos[0].retrieve().unwrap()?,
            ${v}ResCo.bar_cos[1].retrieve().unwrap()?,
        ],
        // Particle FX: [Fire_01, Explosion_01]
        fx_textures: [
            ${v}ResCo.fx_cos[0].retrieve().unwrap()?,
            ${v}ResCo.fx_cos[1].retrieve().unwrap()?,
        ],
        // the preamble's parchment, a 9-slice
        paper_texture: ${v}ResCo.paper_co.retrieve().unwrap()?,
        grass_texture: ${v}ResCo.grass_co.retrieve().unwrap()?,
        // the Wooden Fence's 4 x 3 pieces (FENCE_PIECES)
        fence_texture: ${v}ResCo.fence_co.retrieve().unwrap()?,
        tree_textures: [
            ${v}ResCo.tree_cos[0].retrieve().unwrap()?,
            ${v}ResCo.tree_cos[1].retrieve().unwrap()?,
            ${v}ResCo.tree_cos[2].retrieve().unwrap()?,
            ${v}ResCo.tree_cos[3].retrieve().unwrap()?,
        ],
        // optional: the game plays on without a missing track's file
        music: [
            ${v}ResCo.music_cos[0].retrieve().unwrap().ok(),
            ${v}ResCo.music_cos[1].retrieve().unwrap().ok(),
            ${v}ResCo.music_cos[2].retrieve().unwrap().ok(),
        ],
        ui_skin: Skin {
            window_style: ${v}window_style,
            button_style: ${v}button_style,
            label_style: ${v}label_style,
            ..root_ui().default_skin()
        },
    };

    for ${v}texture in ${!resources}.pawn_textures.iter().flatten() {
        ${v}texture.set_filter(FilterMode::Nearest);
    }
    for ${v}texture in ${!resources}.building_textures.iter().flatten().chain(${!resources}.prop_textures.iter()).chain(${!resources}.lair_textures.iter()).chain(${!resources}.death_textures.iter().flatten()).chain(${!resources}.projectile_textures.iter()).chain(${!resources}.blast_textures.iter().flatten()) {
        ${v}texture.set_filter(FilterMode::Nearest);
    }
    ${!resources}.grass_texture.set_filter(FilterMode::Nearest);
    ${!resources}.fence_texture.set_filter(FilterMode::Nearest);
    for ${v}texture in ${!resources}.bar_textures.iter().chain(${!resources}.fx_textures.iter()) {
        ${v}texture.set_filter(FilterMode::Nearest);
    }
    ${!resources}.paper_texture.set_filter(FilterMode::Nearest);
    for ${v}texture in ${!resources}.tree_textures.iter() {
        ${v}texture.set_filter(FilterMode::Nearest);
    }

    // no build_textures_atlas(): with these large sprite sheets it stopped the
    // macroquad UI menu from drawing, and this game draws few enough sprites without it

EOF
