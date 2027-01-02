#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} MenuButtons Confirming Online

cat << EOF

    // the pause screen's buttons, stacked in the middle of the screen
    // (draw-notice.sh titles them from above): Resume, Save game (offline
    // only: online games aren't saved) and Leave. Leave asks first
    // (Confirming): Stay, Save and leave (offline) or Leave, so a game is
    // never lost to one stray press.
    let ${v}actions: Vec<(&str, MenuAction)> = match (${!confirming}, ${!online}) {
        (false, false) => vec![("Resume", MenuAction::Resume), ("Save game", MenuAction::Save), ("Leave game", MenuAction::Leave)],
        (false, true) => vec![("Resume", MenuAction::Resume), ("Leave match", MenuAction::Leave)],
        (true, false) => vec![("Stay", MenuAction::Stay), ("Save and leave", MenuAction::SaveAndLeave), ("Leave", MenuAction::ConfirmLeave)],
        (true, true) => vec![("Stay", MenuAction::Stay), ("Leave", MenuAction::ConfirmLeave)],
    };
    let ${v}w = (screen_width() - 32.0).min(260.0);
    let ${v}tall = ${v}actions.len() as f32 * (48.0 + 12.0) - 12.0;
    let ${v}top = (screen_height() - ${v}tall) / 2.0 + 30.0;
    ${!menu_buttons} = ${v}actions
        .iter()
        .enumerate()
        .map(|(i, (label, action))| MenuButton {
            rect: Rect::new((screen_width() - ${v}w) / 2.0, ${v}top + (48.0 + 12.0) * i as f32, ${v}w, 48.0),
            label: label.to_string(),
            action: *action,
            enabled: true,
        })
        .collect();

EOF
