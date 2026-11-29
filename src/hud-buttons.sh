#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Gold Placing Me HudButtons

cat << EOF

    // the HUD's buttons, from what this player has selected (update-hud.sh
    // clicks them and draw-hud.sh draws them, from this same list):
    // - their pawns: a Build button for each kind of building
    // - a finished hall of theirs (and no units): Train Pawn
    // A button is greyed out without the gold, while placing, or while its
    // building is busy. They stack up from the HUD's bottom-right corner, two
    // to a column, then into more columns to the left.
    let ${v}pawns = ${!units}.iter().any(|unit| unit.selected && unit.owner == ${!me});
    let ${v}hall = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::MainHall && building.finished()
    });
    let mut ${v}wanted: Vec<(&'static str, HudAction, bool)> = vec![];
    if ${v}pawns {
        for ${v}kind in [BuildingKind::MainHall] {
            let ${v}label = match ${v}kind {
                BuildingKind::MainHall => "Build Main Hall",
            };
            ${v}wanted.push((${v}label, HudAction::Build(${v}kind), ${!gold} >= ${v}kind.cost() && ${!placing}.is_none()));
        }
    } else if let Some(${v}hall) = ${v}hall {
        ${v}wanted.push((
            "Train Pawn",
            HudAction::TrainPawn(${v}hall.id),
            ${!gold} >= PAWN_COST && ${v}hall.training == 0,
        ));
    }
    let ${!hud_buttons}: Vec<HudButton> = ${v}wanted
        .into_iter()
        .enumerate()
        .map(|(i, (label, action, enabled))| HudButton {
            rect: Rect::new(
                screen_width() - 230.0 - (i / 2) as f32 * 230.0,
                screen_height() - 54.0 - (i % 2) as f32 * 54.0,
                220.0,
                44.0,
            ),
            label,
            action,
            enabled,
        })
        .collect();

EOF
