#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Pressed Confirming Resume Leave

cat << EOF

    // the pause screen's choices (Pressed: its button clicked this frame).
    // Resume (or Space, or Escape again) plays on; Leave only asks
    // (Confirming), so a stray press never loses the game. Asking: Stay (or
    // Escape) goes back, and Leave leaves (main.sh closes an online match).
    // Save and leave leaves once the save is written (main.sh).
    let ${v}escape = is_key_pressed(KeyCode::Escape);
    let mut ${!resume} = false;
    let mut ${!leave} = false;
    if !${!confirming} {
        if ${!pressed} == Some(MenuAction::Resume) || is_key_pressed(KeyCode::Space) || ${v}escape {
            ${!resume} = true;
        } else if ${!pressed} == Some(MenuAction::Leave) {
            ${!confirming} = true;
        }
    } else if ${!pressed} == Some(MenuAction::Stay) || ${v}escape {
        ${!confirming} = false;
    } else if ${!pressed} == Some(MenuAction::ConfirmLeave) {
        ${!leave} = true;
    }

EOF
