#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} HudButtons Placing Moving Attacking Outbox

cat << EOF

    // HUD buttons (from hud-buttons.sh) act on a left press, when enabled
    if is_mouse_button_pressed(MouseButton::Left) {
        let (${v}mouse_x, ${v}mouse_y) = mouse_position();
        let ${v}mouse = vec2(${v}mouse_x, ${v}mouse_y);
        for ${v}button in ${!hud_buttons}.iter() {
            if ${v}button.enabled && ${v}button.rect.contains(${v}mouse) {
                match ${v}button.action {
                    HudAction::Build(${v}kind) => ${!placing} = Some(${v}kind),
                    HudAction::TrainPawn(${v}hall) => ${!outbox}.push(Command::TrainPawn { hall: ${v}hall }),
                    HudAction::TrainWarrior(${v}barracks) => ${!outbox}.push(Command::TrainWarrior { barracks: ${v}barracks }),
                    HudAction::BuyVillager(${v}house) => ${!outbox}.push(Command::BuyVillager { house: ${v}house }),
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
