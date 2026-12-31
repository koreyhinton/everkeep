#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units View Me DeltaT Following ViewSize ViewAim ViewShown Panning

cat << EOF

    // follow this player's selected units that are walking on screen. Once
    // one comes within SCROLL_MARGIN of the map area's edge (the screen
    // above the HUD), the view glides (FOLLOW_EASE) to center them, the
    // middle of the group, and keeps them centered while they walk
    // (Following): it moves with them, at their middle's walking speed, and
    // closes FOLLOW_EASE of the gap a second. It stops when none is left to
    // follow: they've arrived, been deselected, or gone off screen. Moving
    // with them, it never lets one walk on into the margin. Then the view
    // stays in the world. Only selected ones, the units just sent somewhere: villagers
    // walk their rounds on their own (and can't be selected), so following
    // them would pull the view about while the player waits. Units off
    // screen aren't followed, so looking elsewhere (with the minimap)
    // doesn't snap back to them. While a key pans the view (Panning, from
    // key-scroll.sh) it follows no one.
    //
    // A resized window (in or out of full screen) keeps the middle of the
    // map area on the same spot of the world. The view works from ViewAim,
    // where it would be without the world's edges, so a view pushed in from
    // an edge by a bigger window goes back where it was in a smaller one.
    // Anything else that moved the view since (the minimap, a new game)
    // sets the aim to it.
    let ${v}map_w = screen_width();
    let ${v}map_h = screen_height() - HUD_H;
    let ${v}map = vec2(${v}map_w, ${v}map_h);
    if ${!view} != ${!view_shown} {
        ${!view_aim} = ${!view};
    }
    if ${!view_size} != Vec2::ZERO && ${!view_size} != ${v}map {
        ${!view_aim} += (${!view_size} - ${v}map) / 2.0;
    }
    ${!view_size} = ${v}map;
    ${!view} = ${!view_aim};
    // (where each is, and how fast it's walking)
    let ${v}followed: Vec<(Vec2, Vec2)> = ${!units}
        .iter()
        .filter(|unit| {
            let ${v}on_screen = unit.pos - ${!view};
            unit.owner == ${!me}
                && unit.selected
                && unit.running
                && ${v}on_screen.x >= 0.0
                && ${v}on_screen.x <= ${v}map_w
                && ${v}on_screen.y >= 0.0
                && ${v}on_screen.y <= ${v}map_h
        })
        .map(|unit| (unit.pos, unit.dir * unit.speed))
        .collect();
    let ${v}in_band = ${v}followed.iter().any(|(pos, _)| {
        let ${v}on_screen = *pos - ${!view};
        ${v}on_screen.x > ${v}map_w - SCROLL_MARGIN
            || ${v}on_screen.x < SCROLL_MARGIN
            || ${v}on_screen.y > ${v}map_h - SCROLL_MARGIN
            || ${v}on_screen.y < SCROLL_MARGIN
    });
    if ${v}in_band {
        ${!following} = true;
    }
    if ${v}followed.is_empty() || ${!panning} {
        ${!following} = false;
    }
    if ${!following} {
        let ${v}count = ${v}followed.len() as f32;
        let ${v}middle = ${v}followed.iter().fold(Vec2::ZERO, |sum, (pos, _)| sum + *pos) / ${v}count;
        let ${v}walking = ${v}followed.iter().fold(Vec2::ZERO, |sum, (_, vel)| sum + *vel) / ${v}count;
        let ${v}goal = (${v}middle - vec2(${v}map_w, ${v}map_h) / 2.0)
            .clamp(Vec2::ZERO, (vec2(WORLD_W - ${v}map_w, WORLD_H - ${v}map_h)).max(Vec2::ZERO));
        ${!view} += ${v}walking * ${!delta_t} + (${v}goal - ${!view}) * (FOLLOW_EASE * ${!delta_t}).min(1.0);
        ${!view_aim} = ${!view}.clamp(Vec2::ZERO, (vec2(WORLD_W, WORLD_H) - ${v}map).max(Vec2::ZERO));
    }
    ${!view}.x = ${!view}.x.clamp(0.0, (WORLD_W - ${v}map_w).max(0.0));
    ${!view}.y = ${!view}.y.clamp(0.0, (WORLD_H - ${v}map_h).max(0.0));
    ${!view_shown} = ${!view};

EOF
