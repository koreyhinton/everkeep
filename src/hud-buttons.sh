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
    // A greyed-out button that's on its way has a progress bar (draw-hud.sh
    // draws it along its bottom): the slowest of what it waits for, filled
    // as far as that has come. It waits for:
    // - the gold, counting each villager's tribute as it comes due, so the
    //   bar grows at the village's income;
    // - its own building training, upgrading or coming down;
    // - what it needs, while that's being built or upgraded.
    // Anything with no end in sight (the gold with no villagers paying,
    // what it needs not even started, a full house, a building coming
    // down, placing) means no bar: plain grey is "not yet".
    // the turns until each paying villager's next tribute, soonest first
    // (a villager pays only while its house stands, update-villagers.sh;
    // one at 0 pays on the next turn), and what they come to a turn
    let mut ${v}tributes: Vec<u32> = ${!units}
        .iter()
        .filter(|unit| {
            unit.owner == ${!me} && unit.kind == UnitKind::Villager && ${!buildings}.iter().any(|building| Some(building.id) == unit.home)
        })
        .map(|unit| unit.tribute.clamp(1, TRIBUTE_TURNS))
        .collect();
    ${v}tributes.sort();
    let ${v}income = ${v}tributes.len() as f32 * TRIBUTE as f32 / TRIBUTE_TURNS as f32;
    // each wait is (turns left, how far it's come): the gold for a cost,
    // due on the turn of the tribute that reaches it (the villagers pay in
    // rounds, each at its own turn and then every TRIBUTE_TURNS), its bar
    // the share gone of the time the whole cost takes at that income, so
    // it fills steadily and is full as the gold comes in
    let ${v}gold_wait = |cost: u32| -> Option<(f32, f32)> {
        if ${!gold} >= cost {
            None
        } else if !${v}tributes.is_empty() {
            let ${v}last = (cost - ${!gold}).div_ceil(TRIBUTE) as usize - 1;
            let ${v}round = (${v}last / ${v}tributes.len()) as u32;
            let ${v}turns = (${v}tributes[${v}last % ${v}tributes.len()] + ${v}round * TRIBUTE_TURNS) as f32;
            Some((${v}turns, (1.0 - ${v}turns * ${v}income / cost as f32).clamp(0.0, 1.0)))
        } else {
            Some((f32::INFINITY, 0.0))
        }
    };
    // a building busy (training, upgrading or coming down),
    let ${v}busy_wait = |building: &Building| -> Option<(f32, f32)> {
        let ${v}info = &BUILDING_INFO[building.kind as usize];
        if building.selling > 0 {
            Some((f32::INFINITY, 0.0))
        } else if building.training > 0 {
            let ${v}total = ${v}info.train_ticks.max(building.training);
            Some((building.training as f32 / TICKS_PER_TURN as f32, 1.0 - building.training as f32 / ${v}total as f32))
        } else if building.upgrading > 0 {
            let ${v}total = ${v}info.upgrades.get(building.level).map_or(0, |next| next.ticks).max(building.upgrading);
            Some((building.upgrading as f32 / TICKS_PER_TURN as f32, 1.0 - building.upgrading as f32 / ${v}total as f32))
        } else {
            None
        }
    };
    // and the slowest of a button's waits, for its bar (none when it waits
    // for nothing, as an enabled button never does, or waits with no end in
    // sight)
    let ${v}bar = |waits: Vec<Option<(f32, f32)>>| -> Option<f32> {
        let ${v}slowest = waits.into_iter().flatten().fold(None, |slowest: Option<(f32, f32)>, wait| {
            if slowest.is_none_or(|slowest| wait.0 > slowest.0) { Some(wait) } else { slowest }
        });
        ${v}slowest.filter(|wait| wait.0.is_finite()).map(|wait| wait.1)
    };
    // while placing, nothing else is
    let ${v}placing_wait = ${!placing}.map(|_| (f32::INFINITY, 0.0));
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
    let mut ${v}wanted: Vec<(&'static str, HudAction, bool, Option<f32>)> = vec![];
    for ${v}kind in BUILDING_KINDS.into_iter().filter(|_| ${v}pawns) {
        let ${v}needs_met = match BUILDING_INFO[${v}kind as usize].needs {
            None => true,
            Some(${v}need) => ${!buildings}.iter().any(|building| {
                building.kind == ${v}need && building.owner == ${!me} && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
            }),
        };
        // the building it needs going up: the one closest to done
        let ${v}need_wait = BUILDING_INFO[${v}kind as usize].needs.filter(|_| !${v}needs_met).map(|${v}need| {
            let ${v}build_ticks = BUILDING_INFO[${v}need as usize].build_ticks;
            ${!buildings}
                .iter()
                .filter(|building| building.kind == ${v}need && building.owner == ${!me} && building.built < ${v}build_ticks)
                .map(|building| ((${v}build_ticks - building.built) as f32 / TICKS_PER_TURN as f32, building.built as f32 / ${v}build_ticks as f32))
                .fold((f32::INFINITY, 0.0), |closest, wait| if wait.0 < closest.0 { wait } else { closest })
        });
        if ${!placing} == Some(${v}kind) {
            ${v}wanted.push(("Cancel Placing", HudAction::CancelPlacing, true, None));
        } else {
            let ${v}enabled = ${!gold} >= BUILDING_INFO[${v}kind as usize].cost && ${!placing}.is_none() && ${v}needs_met;
            ${v}wanted.push((
                BUILDING_INFO[${v}kind as usize].build_label,
                HudAction::Build(${v}kind),
                ${v}enabled,
                ${v}bar(vec![${v}gold_wait(BUILDING_INFO[${v}kind as usize].cost), ${v}placing_wait, ${v}need_wait]),
            ));
        }
    }
    if ${v}units {
        let ${v}move_label = if ${!moving} { "Cancel Move" } else { "Move" };
        ${v}wanted.push((${v}move_label, HudAction::Move, ${!placing}.is_none(), None));
        if ${v}warriors {
            let ${v}attack_label = if ${!attacking} { "Cancel Attack" } else { "Attack" };
            ${v}wanted.push((${v}attack_label, HudAction::Attack, ${!placing}.is_none(), None));
        }
    } else {
        if let Some(${v}hall) = ${v}hall {
            let ${v}enabled = ${!gold} >= PAWN_COST && ${v}hall.training == 0 && ${v}hall.upgrading == 0 && ${v}hall.selling == 0;
            ${v}wanted.push((
                "Train Pawn",
                HudAction::TrainPawn(${v}hall.id),
                ${v}enabled,
                ${v}bar(vec![${v}gold_wait(PAWN_COST), ${v}busy_wait(${v}hall)]),
            ));
        }
        if let Some(${v}barracks) = ${v}barracks {
            let ${v}enabled = ${!gold} >= WARRIOR_COST && ${v}barracks.training == 0 && ${v}barracks.selling == 0;
            ${v}wanted.push((
                "Train Warrior",
                HudAction::TrainWarrior(${v}barracks.id),
                ${v}enabled,
                ${v}bar(vec![${v}gold_wait(WARRIOR_COST), ${v}busy_wait(${v}barracks)]),
            ));
        }
        if let Some(${v}house) = ${v}house {
            let ${v}living = ${!units}.iter().filter(|unit| unit.home == Some(${v}house.id)).count();
            let ${v}enabled = ${!gold} >= VILLAGER_COST && ${v}house.training == 0 && ${v}house.selling == 0 && ${v}living < HOUSE_VILLAGERS;
            // a full house has no room coming
            let ${v}full_wait = Some((f32::INFINITY, 0.0)).filter(|_| ${v}living >= HOUSE_VILLAGERS);
            ${v}wanted.push((
                "Buy Villager",
                HudAction::BuyVillager(${v}house.id),
                ${v}enabled,
                ${v}bar(vec![${v}gold_wait(VILLAGER_COST), ${v}busy_wait(${v}house), ${v}full_wait]),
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
                // the level it needs under way: the upgrade closest to done
                let ${v}need_wait = ${v}next.needs.filter(|_| !${v}needs_met).map(|(${v}kind, ${v}level)| {
                    ${!buildings}
                        .iter()
                        .filter(|building| {
                            building.kind == ${v}kind
                                && building.owner == ${!me}
                                && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                                && building.level + 1 == ${v}level
                                && building.upgrading > 0
                        })
                        .filter_map(|building| ${v}busy_wait(building))
                        .fold((f32::INFINITY, 0.0), |closest, wait| if wait.0 < closest.0 { wait } else { closest })
                });
                let ${v}idle = ${v}sold.training == 0 && ${v}sold.upgrading == 0 && ${v}sold.selling == 0;
                let ${v}enabled = ${!gold} >= ${v}next.cost && ${v}idle && ${v}needs_met;
                ${v}wanted.push((
                    ${v}next.label,
                    HudAction::Upgrade(${v}sold.id),
                    ${v}enabled,
                    ${v}bar(vec![${v}gold_wait(${v}next.cost), ${v}busy_wait(${v}sold), ${v}need_wait]),
                ));
            }
            if ${v}sold.selling > 0 {
                ${v}wanted.push(("Cancel Sell", HudAction::CancelSell(${v}sold.id), true, None));
            } else {
                ${v}wanted.push(("Sell", HudAction::Sell(${v}sold.id), ${v}sold.training == 0 && ${v}sold.upgrading == 0, None));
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
        .map(|(i, (label, action, enabled, progress))| HudButton {
            rect: Rect::new(
                screen_width() - (${v}button_w + 10.0) * ((i / ${v}rows) as f32 + 1.0),
                screen_height() - ${v}step * ((i % ${v}rows) as f32 + 1.0),
                ${v}button_w,
                ${v}step - 10.0,
            ),
            label,
            action,
            enabled,
            progress,
        })
        .collect();

EOF
