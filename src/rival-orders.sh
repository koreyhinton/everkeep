#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Script Turn Player Start Units Buildings Out Orders

cat << EOF

    // The offline rival's orders for this Turn, from its Script (a Map's
    // rival_script): Player's commands, pushed to Orders (main.sh's offline
    // loopback runs them in the same sim as the player's). A step is done
    // once the rival has what it asks for: as many buildings of its kind,
    // pawns or villagers (trained or training), or levels on its buildings
    // of a kind (done or under way), as the script's steps up
    // to it add up to. The first step not done is the one it works on, once
    // Turn reaches its turn: it's given every turn until it's done, and the
    // sim's own rules (gold, what's needed built, room) decide when it is.
    // It only waits here for what the sim wouldn't: a building waits for a
    // pawn that isn't building something else.
    // An out Player (update-defeat.sh) gives no orders.
    let ${v}playing = ${!out}[${!player}].is_none();
    let mut ${v}step: Option<&RivalStep> = None;
    for (${v}i, ${v}candidate) in ${!script}.iter().enumerate() {
        // what this step is a count of: steps up to it that ask for the same
        let ${v}wanted = ${!script}[..=${v}i]
            .iter()
            .filter(|other| match (other.order, ${v}candidate.order) {
                (RivalOrder::Build(${v}a, _), RivalOrder::Build(${v}b, _)) => ${v}a == ${v}b,
                (RivalOrder::Train(${v}a), RivalOrder::Train(${v}b)) => ${v}a == ${v}b,
                (RivalOrder::Upgrade(${v}a), RivalOrder::Upgrade(${v}b)) => ${v}a == ${v}b,
                _ => false,
            })
            .count();
        let ${v}have = match ${v}candidate.order {
            RivalOrder::Build(${v}kind, _) => ${!buildings}
                .iter()
                .filter(|building| building.owner == ${!player} && building.kind == ${v}kind)
                .count(),
            RivalOrder::Train(${v}kind) => {
                let ${v}units = ${!units}.iter().filter(|unit| unit.owner == ${!player} && unit.kind == ${v}kind).count();
                let ${v}training = ${!buildings}
                    .iter()
                    .filter(|building| {
                        building.owner == ${!player}
                            && building.training > 0
                            && BUILDING_INFO[building.kind as usize].trains == Some(${v}kind)
                    })
                    .count();
                // the rival starts with one pawn
                let ${v}start = if ${v}kind == UnitKind::Pawn { 1 } else { 0 };
                (${v}units + ${v}training).saturating_sub(${v}start)
            }
            RivalOrder::Upgrade(${v}kind) => ${!buildings}
                .iter()
                .filter(|building| building.owner == ${!player} && building.kind == ${v}kind)
                .map(|building| building.level + (building.upgrading > 0) as usize)
                .sum(),
        };
        if ${v}step.is_none() && ${v}have < ${v}wanted {
            ${v}step = Some(${v}candidate);
        }
    }

    if let Some(${v}step) = ${v}step.filter(|step| ${v}playing && ${!turn} >= step.turn) {
        match ${v}step.order {
            RivalOrder::Build(${v}kind, ${v}offset) => {
                // toward the middle of the world from where the rival started
                let ${v}start: Vec2 = ${!start};
                let ${v}flip = vec2(
                    if ${v}start.x > WORLD_W / 2.0 { -1.0 } else { 1.0 },
                    if ${v}start.y > WORLD_H / 2.0 { -1.0 } else { 1.0 },
                );
                let ${v}at = (${v}start + ${v}offset * ${v}flip).round();
                let ${v}pawn = ${!units}
                    .iter()
                    .find(|unit| unit.owner == ${!player} && unit.kind == UnitKind::Pawn && unit.builds.is_none());
                if let Some(${v}pawn) = ${v}pawn {
                    ${!orders}.push(Command::PlaceBuilding {
                        kind: ${v}kind,
                        x: ${v}at.x as i32,
                        y: ${v}at.y as i32,
                        pawns: vec![${v}pawn.id],
                    });
                }
            }
            RivalOrder::Train(${v}kind) => {
                // the first of its finished buildings that trains it and is
                // free (a house with room for another villager)
                let ${v}at = ${!buildings}.iter().find(|building| {
                    let ${v}living = ${!units}.iter().filter(|unit| unit.home == Some(building.id)).count();
                    building.owner == ${!player}
                        && BUILDING_INFO[building.kind as usize].trains == Some(${v}kind)
                        && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
                        && building.training == 0
                        && building.upgrading == 0
                        && building.selling == 0
                        && (${v}kind != UnitKind::Villager || ${v}living < HOUSE_VILLAGERS)
                });
                match (${v}kind, ${v}at) {
                    (UnitKind::Pawn, Some(${v}hall)) => ${!orders}.push(Command::TrainPawn { hall: ${v}hall.id }),
                    (UnitKind::Villager, Some(${v}house)) => ${!orders}.push(Command::BuyVillager { house: ${v}house.id }),
                    (UnitKind::Warrior, Some(${v}barracks)) => ${!orders}.push(Command::TrainWarrior { barracks: ${v}barracks.id }),
                    _ => {}
                }
            }
            RivalOrder::Upgrade(${v}kind) => {
                // the first of its buildings of this kind with an upgrade left
                let ${v}at = ${!buildings}.iter().find(|building| {
                    building.owner == ${!player}
                        && building.kind == ${v}kind
                        && building.level < BUILDING_INFO[building.kind as usize].upgrades.len()
                });
                if let Some(${v}at) = ${v}at {
                    ${!orders}.push(Command::Upgrade { building: ${v}at.id });
                }
            }
        }
    }

    // Defending: the rival's warriors without a foe set on the monster
    // nearest its buildings, if one is within RIVAL_GUARD_RADIUS of one
    // (its footprint's nearest point); with none, those not already headed
    // within RIVAL_GUARD_SLACK of where the rival started go back there.
    // With no buildings, there's nothing to defend.
    if ${v}playing && ${!buildings}.iter().any(|building| building.owner == ${!player}) {
        let ${v}footprints: Vec<Rect> = ${!buildings}
            .iter()
            .filter(|building| building.owner == ${!player})
            .map(|building| Rect::new(building.pos.x + building.hitbox.x, building.pos.y + building.hitbox.y, building.hitbox.w, building.hitbox.h))
            .collect();
        let ${v}threat = ${!units}
            .iter()
            .filter(|unit| unit.owner == MONSTERS)
            .map(|monster| {
                let ${v}dist = ${v}footprints
                    .iter()
                    .map(|rect| (monster.pos - vec2(monster.pos.x.clamp(rect.x, rect.right()), monster.pos.y.clamp(rect.y, rect.bottom()))).length())
                    .fold(f32::MAX, f32::min);
                (monster.id, ${v}dist)
            })
            .filter(|(_, dist)| *dist <= RIVAL_GUARD_RADIUS)
            .min_by(|a, b| a.1.total_cmp(&b.1));
        let ${v}free: Vec<&Unit> = ${!units}
            .iter()
            .filter(|unit| unit.owner == ${!player} && unit.kind == UnitKind::Warrior && unit.foe.is_none())
            .collect();
        if let Some((${v}target, _)) = ${v}threat {
            let ${v}ids: Vec<u32> = ${v}free.iter().map(|unit| unit.id).collect();
            if !${v}ids.is_empty() {
                ${!orders}.push(Command::Attack { units: ${v}ids, target: ${v}target });
            }
        } else {
            let ${v}home: Vec2 = ${!start};
            let ${v}ids: Vec<u32> = ${v}free
                .iter()
                .filter(|unit| (unit.target - ${v}home).length() > RIVAL_GUARD_SLACK)
                .map(|unit| unit.id)
                .collect();
            if !${v}ids.is_empty() {
                ${!orders}.push(Command::Move { units: ${v}ids, x: ${v}home.x as i32, y: ${v}home.y as i32 });
            }
        }
    }

EOF
