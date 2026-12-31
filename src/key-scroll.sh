#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} View DeltaT Panning

cat << EOF

    // Local: the arrow keys, or W, A, S and D, held pan the view that way at
    // KEY_SCROLL px a second, two at once diagonally (each way at full
    // speed). While a key pans (Panning), update-scroll.sh, later in the
    // frame, follows no walking units (the keys win), and it keeps the view
    // in the world. With the mouse kept
    // on the map, a spot under the HUD can be panned up to place a building
    // on.
    let ${v}held = |keys: [KeyCode; 2]| keys.iter().any(|key| is_key_down(*key));
    let mut ${v}pan = Vec2::ZERO;
    if ${v}held([KeyCode::Left, KeyCode::A]) {
        ${v}pan.x -= 1.0;
    }
    if ${v}held([KeyCode::Right, KeyCode::D]) {
        ${v}pan.x += 1.0;
    }
    if ${v}held([KeyCode::Up, KeyCode::W]) {
        ${v}pan.y -= 1.0;
    }
    if ${v}held([KeyCode::Down, KeyCode::S]) {
        ${v}pan.y += 1.0;
    }
    ${!panning} = ${v}pan != Vec2::ZERO;
    ${!view} += ${v}pan * KEY_SCROLL * ${!delta_t};

EOF
