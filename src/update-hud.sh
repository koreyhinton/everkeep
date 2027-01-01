#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} HudButtons Placing Moving Attacking Outbox

cat << EOF

    // HUD buttons (from hud-buttons.sh) act on a left press, when enabled.
    // On a keyboard, Q presses the Attack button (Cancel Attack) too (A
    // pans the view, key-scroll.sh).
    let ${v}left = is_mouse_button_pressed(MouseButton::Left);
    let ${v}attack_key = is_key_pressed(KeyCode::Q);
    if ${v}left || ${v}attack_key {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}mouse = vec2(${v}mouse_x, ${v}mouse_y);
        for ${v}button in ${!hud_buttons}.iter() {
            let ${v}clicked = ${v}left && ${v}button.rect.contains(${v}mouse);
            let ${v}keyed = ${v}attack_key && ${v}button.action == HudAction::Attack;
            if ${v}button.enabled && (${v}clicked || ${v}keyed) {
                match ${v}button.action {
                    HudAction::Build(${v}kind) => ${!placing} = Some(${v}kind),
                    // one each, at every building it acts on (the sim turns
                    // away those past the gold)
                    HudAction::TrainPawn => ${!outbox}.extend(${v}button.targets.iter().map(|hall| Command::TrainPawn { hall: *hall })),
                    HudAction::TrainWarrior => {
                        ${!outbox}.extend(${v}button.targets.iter().map(|barracks| Command::TrainWarrior { barracks: *barracks }))
                    }
                    HudAction::BuyVillager => ${!outbox}.extend(${v}button.targets.iter().map(|house| Command::BuyVillager { house: *house })),
                    HudAction::Upgrade(${v}upgraded) => ${!outbox}.push(Command::Upgrade { building: ${v}upgraded }),
                    HudAction::Sell(${v}sold) => ${!outbox}.push(Command::SellBuilding { building: ${v}sold }),
                    HudAction::CancelSell(${v}kept) => ${!outbox}.push(Command::CancelSell { building: ${v}kept }),
                    HudAction::CancelPlacing => ${!placing} = None,
                    HudAction::Move => {
                        ${!moving} = !${!moving};
                        ${!attacking} = false;
                    }
                    HudAction::Attack => {
                        ${!attacking} = !${!attacking};
                        ${!moving} = false;
                    }
                }
            }
        }
    }

EOF
