#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ui GameState Server

cat << EOF

    // the main menu, in the update block: its buttons (macroquad's root_ui,
    // drawn at next_frame()) pick a map for an offline game, or open the
    // multiplayer menu, or load a saved game
    ${!ui}.label(vec2(105.0, 20.0), "Main Menu");
    if ${!ui}.button(vec2(130.0, 90.0), "Play") {
        ${!game_state} = GameState::PickMap;
    }
    // Multiplayer needs a lockstep server: --server URL on desktop, or the
    // page's server in the browser
    // a saved game, from a file (main.sh's Loading opens the picker)
    if ${!ui}.button(vec2(66.0, 175.0), "Load game") {
        ${!game_state} = GameState::Loading { asked: false };
    }
    if ${!server}.is_some() && ${!ui}.button(vec2(40.0, 260.0), "Multiplayer") {
        ${!game_state} = GameState::Multiplayer;
    }
    #[cfg(not(target_arch = "wasm32"))]
    if ${!ui}.button(vec2(130.0, 345.0), "Quit") {
        std::process::exit(0);
    }

EOF
