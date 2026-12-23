#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Gold Placing Moving Attacking Me HudButtons

cat << EOF

    // the HUD's buttons, from what this player has selected (update-hud.sh
    // clicks them and draw-hud.sh draws them, from this same list):
    // - their pawns, with no warriors: a Build button for each kind of
    //   building (with warriors too, the selection is a fighting group: it
    //   gets Move and Attack, and its pawns walk along), greyed out
    //   until they have the finished building it needs (a house needs a
    //   hall); while placing one, its button cancels placing instead.
    // - their pawns or warriors: Move (Cancel Move once pressed): the next
    //   left click on the map or minimap orders them there, for a phone,
    //   which has no right-click.
    // - their warriors: Attack (Cancel Attack once pressed): the next left
    //   click on a monster sets them on it, for a phone.
    // - a finished hall of theirs (and no units): Train Pawn
    // - a finished barracks of theirs: Train Warrior
    // - a finished house of theirs: Buy Villager, greyed out once it holds
    //   HOUSE_VILLAGERS
    // - a finished building of theirs with an upgrade left: that upgrade,
    //   greyed out until they have what it needs (a manned tower needs an
    //   upgraded fieldhouse)
    // - any building of theirs (and no units): Sell, greyed out while it's
    //   training or upgrading; while it's coming down, Cancel Sell instead
    // A button is also greyed out without the gold, while placing, or while
    // its building is busy (or coming down). They stack up from the HUD's
    // bottom-right corner, two to a column (three, shorter, when there are
    // more than four), then into more columns to the left, narrower on a
    // small screen so the gold and the selection's text keep room
    // (HUD_TEXT_W) right of the minimap.
    let ${v}units = ${!units}.iter().any(|unit| unit.selected && unit.owner == ${!me});
    let ${v}warriors = ${!units}.iter().any(|unit| unit.selected && unit.owner == ${!me} && unit.kind == UnitKind::Warrior);
    let ${v}pawns = !${v}warriors && ${!units}.iter().any(|unit| unit.selected && unit.owner == ${!me} && unit.kind == UnitKind::Pawn);
    let ${v}hall = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::MainHall && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
    });
    let ${v}house = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::House && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
    });
    let ${v}barracks = ${!buildings}.iter().find(|building| {
        building.selected && building.owner == ${!me} && building.kind == BuildingKind::Barracks && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
    });
    let mut ${v}wanted: Vec<(&'static str, HudAction, bool)> = vec![];
    for ${v}kind in BUILDING_KINDS.into_iter().filter(|_| ${v}pawns) {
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
    if ${v}units {
        let ${v}move_label = if ${!moving} { "Cancel Move" } else { "Move" };
        ${v}wanted.push((${v}move_label, HudAction::Move, ${!placing}.is_none()));
        if ${v}warriors {
            let ${v}attack_label = if ${!attacking} { "Cancel Attack" } else { "Attack" };
            ${v}wanted.push((${v}attack_label, HudAction::Attack, ${!placing}.is_none()));
        }
    } else {
        if let Some(${v}hall) = ${v}hall {
            ${v}wanted.push((
                "Train Pawn",
                HudAction::TrainPawn(${v}hall.id),
                ${!gold} >= PAWN_COST && ${v}hall.training == 0 && ${v}hall.upgrading == 0 && ${v}hall.selling == 0,
            ));
        }
        if let Some(${v}barracks) = ${v}barracks {
            ${v}wanted.push((
                "Train Warrior",
                HudAction::TrainWarrior(${v}barracks.id),
                ${!gold} >= WARRIOR_COST && ${v}barracks.training == 0 && ${v}barracks.selling == 0,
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
            let ${v}info = &BUILDING_INFO[${v}sold.kind as usize];
            if let Some(${v}next) = ${v}info.upgrades.get(${v}sold.level).filter(|_| ${v}sold.built >= ${v}info.build_ticks) {
                let ${v}needs_met = ${v}next.needs.is_none_or(|(${v}kind, ${v}level)| {
                    ${!buildings}.iter().any(|building| {
                        building.kind == ${v}kind
                            && building.owner == ${!me}
                            && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                            && building.level >= ${v}level
                    })
                });
                let ${v}idle = ${v}sold.training == 0 && ${v}sold.upgrading == 0 && ${v}sold.selling == 0;
                ${v}wanted.push((${v}next.label, HudAction::Upgrade(${v}sold.id), ${!gold} >= ${v}next.cost && ${v}idle && ${v}needs_met));
            }
            if ${v}sold.selling > 0 {
                ${v}wanted.push(("Cancel Sell", HudAction::CancelSell(${v}sold.id), true));
            } else {
                ${v}wanted.push(("Sell", HudAction::Sell(${v}sold.id), ${v}sold.training == 0 && ${v}sold.upgrading == 0));
            }
        }
    }
    // up to 220 wide, sharing what's right of the HUD's text with each other
    let ${v}rows = if ${v}wanted.len() > 4 { 3 } else { 2 };
    let ${v}step = (HUD_H - 12.0) / ${v}rows as f32;
    let ${v}columns = ${v}wanted.len().div_ceil(${v}rows).max(1) as f32;
    let ${v}room = screen_width() - 8.0 - (HUD_TEXT_LEFT + HUD_TEXT_W);
    let ${v}button_w = (${v}room / ${v}columns - 10.0).clamp(80.0, 220.0);
    let ${!hud_buttons}: Vec<HudButton> = ${v}wanted
        .into_iter()
        .enumerate()
        .map(|(i, (label, action, enabled))| HudButton {
            rect: Rect::new(
                screen_width() - (${v}button_w + 10.0) * ((i / ${v}rows) as f32 + 1.0),
                screen_height() - ${v}step * ((i % ${v}rows) as f32 + 1.0),
                ${v}button_w,
                ${v}step - 10.0,
            ),
            label,
            action,
            enabled,
        })
        .collect();

EOF
