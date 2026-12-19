#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ui GameState Server BriefingOnline

cat << EOF

    // the main menu, in the update block: its buttons (macroquad's root_ui,
    // drawn at next_frame()) start an offline game, after the map's
    // preamble, or open the multiplayer menu
    ${!ui}.label(vec2(105.0, 20.0), "Main Menu");
    if ${!ui}.button(vec2(130.0, 90.0), "Play") {
        ${!briefing_online} = false;
        ${!game_state} = GameState::Briefing;
    }
    // Multiplayer needs a lockstep server: --server URL on desktop, or the
    // page's server in the browser
    if ${!server}.is_some() && ${!ui}.button(vec2(40.0, 175.0), "Multiplayer") {
        ${!game_state} = GameState::Multiplayer;
    }
    #[cfg(not(target_arch = "wasm32"))]
    if ${!ui}.button(vec2(130.0, 260.0), "Quit") {
        std::process::exit(0);
    }

EOF
