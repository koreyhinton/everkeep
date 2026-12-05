#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Gold Placing Moving Me HudButtons

cat << EOF

    // the HUD's buttons, from what this player has selected (update-hud.sh
    // clicks them and draw-hud.sh draws them, from this same list):
    // - their pawns: a Build button for each kind of building, greyed out
    //   until they have the finished building it needs (a house needs a
    //   hall); while placing one, its button cancels placing instead. Then
    //   Move (Cancel Move once pressed): the next left click on the map or
    //   minimap orders them there, for a phone, which has no right-click.
    // - a finished hall of theirs (and no units): Train Pawn
    // - a finished house of theirs: Buy Villager, greyed out once it holds
    //   HOUSE_VILLAGERS
    // - any building of theirs (and no units): Sell, greyed out while it's
    //   training; while it's coming down, Cancel Sell instead
    // A button is also greyed out without the gold, while placing, or while
    // its building is busy (or coming down). They stack up from the HUD's
    // bottom-right corner, two to a column, then into more columns to the
    // left, narrower on a small screen so the gold and the selection's text
    // keep room (HUD_TEXT_W) right of the minimap.
    let ${v}pawns = ${!units}.iter().any(|unit| unit.selected && unit.owner == ${!me});
    let ${v}hall = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::MainHall && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
    });
    let ${v}house = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::House && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
    });
    let mut ${v}wanted: Vec<(&'static str, HudAction, bool)> = vec![];
    if ${v}pawns {
        for ${v}kind in BUILDING_KINDS {
            let ${v}needs_met = match BUILDING_INFO[${v}kind as usize].needs {
                None => true,
                Some(${v}need) => ${!buildings}.iter().any(|building| {
                    building.kind == ${v}need && building.owner == ${!me} && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                }),
            };
            if ${!placing} == Some(${v}kind) {
                ${v}wanted.push(("Cancel Placing", HudAction::CancelPlacing, true));
            } else {
                ${v}wanted.push((
                    BUILDING_INFO[${v}kind as usize].build_label,
                    HudAction::Build(${v}kind),
                    ${!gold} >= BUILDING_INFO[${v}kind as usize].cost && ${!placing}.is_none() && ${v}needs_met,
                ));
            }
        }
        let ${v}move_label = if ${!moving} { "Cancel Move" } else { "Move" };
        ${v}wanted.push((${v}move_label, HudAction::Move, ${!placing}.is_none()));
    } else {
        if let Some(${v}hall) = ${v}hall {
            ${v}wanted.push((
                "Train Pawn",
                HudAction::TrainPawn(${v}hall.id),
                ${!gold} >= PAWN_COST && ${v}hall.training == 0 && ${v}hall.selling == 0,
            ));
        }
        if let Some(${v}house) = ${v}house {
            let ${v}living = ${!units}.iter().filter(|unit| unit.home == Some(${v}house.id)).count();
            ${v}wanted.push((
                "Buy Villager",
                HudAction::BuyVillager(${v}house.id),
                ${!gold} >= VILLAGER_COST && ${v}house.training == 0 && ${v}house.selling == 0 && ${v}living < HOUSE_VILLAGERS,
            ));
        }
        if let Some(${v}sold) = ${!buildings}.iter().find(|building| building.selected && building.owner == ${!me}) {
            if ${v}sold.selling > 0 {
                ${v}wanted.push(("Cancel Sell", HudAction::CancelSell(${v}sold.id), true));
            } else {
                ${v}wanted.push(("Sell", HudAction::Sell(${v}sold.id), ${v}sold.training == 0));
            }
        }
    }
    // up to 220 wide, sharing what's right of the HUD's text with each other
    let ${v}columns = ${v}wanted.len().div_ceil(2).max(1) as f32;
    let ${v}room = screen_width() - 8.0 - (HUD_TEXT_LEFT + HUD_TEXT_W);
    let ${v}button_w = (${v}room / ${v}columns - 10.0).clamp(80.0, 220.0);
    let ${!hud_buttons}: Vec<HudButton> = ${v}wanted
        .into_iter()
        .enumerate()
        .map(|(i, (label, action, enabled))| HudButton {
            rect: Rect::new(
                screen_width() - (${v}button_w + 10.0) * ((i / 2) as f32 + 1.0),
                screen_height() - 54.0 - (i % 2) as f32 * 54.0,
                ${v}button_w,
                44.0,
            ),
            label,
            action,
            enabled,
        })
        .collect();

EOF
