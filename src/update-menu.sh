#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ui GameState Server JoinSent BriefingOnline

cat << EOF

    // the main menu, in the update block: its buttons (macroquad's root_ui,
    // drawn at next_frame()) start an offline game or join a match, each
    // after the map's preamble
    ${!ui}.label(vec2(105.0, 20.0), "Main Menu");
    // both show the map's preamble first (GameState::Briefing)
    if ${!ui}.button(vec2(130.0, 90.0), "Play") {
        ${!briefing_online} = false;
        ${!game_state} = GameState::Briefing;
    }
    // Multiplayer needs a lockstep server: --server URL on desktop, or the
    // page's server in the browser
    if ${!server}.is_some() && ${!ui}.button(vec2(40.0, 175.0), "Multiplayer") {
        ${!join_sent} = false;
        ${!briefing_online} = true;
        ${!game_state} = GameState::Briefing;
    }
    #[cfg(not(target_arch = "wasm32"))]
    if ${!ui}.button(vec2(130.0, 260.0), "Quit") {
        std::process::exit(0);
    }

EOF
