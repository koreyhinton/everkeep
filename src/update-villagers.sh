#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Props Gold Neighbors

cat << EOF

    // A sim step, once a turn (main.sh runs it after the turn's commands and
    // before finding paths, so a villager sent somewhere gets its path this
    // turn): each villager's round, and its tribute. In unit order, so every
    // player's sim agrees.
    // - Its round: rest at home (REST_TURNS), walk to its chore, work it
    //   (WORK_TURNS), carry the load home, and again. A pickaxe works its
    //   yard's gold stone, an axe its tree, a knife its sheep, and a hammer
    //   the house itself (and carries nothing home).
    // - Tribute: it pays its owner TRIBUTE gold as it gets home with its
    //   load (a hammer, as it finishes mending), counted in its tribute; one
    //   that runs home from a monster before it's done carries nothing.
    // - The sheep: a knife slaughters it, so it's away (and not to be worked)
    //   for SHEEP_AWAY_TURNS, then back in its yard.
    // - Neighbors: in a house with a neighbor (Neighbors, the ids from
    //   neighbor-houses.sh), it rests and works a fifth faster (the
    //   NEIGHBOR_ turns) and walks a quarter faster (NEIGHBOR_SPEED).
    // - Fleeing: with a monster within FLEE_RADIUS of it or of its house, it
    //   drops its chore and goes home, and rests there until it's gone.
    //   (Monsters never fight villagers: they die only with their house.)
    // A villager whose house is gone stands still and pays nothing.
    let ${v}monsters: Vec<Vec2> = ${!units}.iter().filter(|unit| unit.owner == MONSTERS).map(|unit| unit.pos).collect();
    for ${v}prop in ${!props}.iter_mut() {
        ${v}prop.away = ${v}prop.away.saturating_sub(1);
    }
    for ${v}unit in ${!units}.iter_mut() {
        // a villager whose house still stands (else it stands still)
        let ${v}home = ${!buildings}
            .iter()
            .find(|building| ${v}unit.kind == UnitKind::Villager && Some(building.id) == ${v}unit.home);
        if let Some(${v}house) = ${v}home {
            let ${v}quick = ${!neighbors}.contains(&${v}house.id);
            let ${v}work_turns = if ${v}quick { NEIGHBOR_WORK_TURNS } else { WORK_TURNS };
            let ${v}rest_turns = if ${v}quick { NEIGHBOR_REST_TURNS } else { REST_TURNS };
            ${v}unit.speed = if ${v}quick { NEIGHBOR_SPEED } else { UNIT_SPEED };

            // where it works (and the thing it works, to face), and home
            let ${v}chore_at: Option<(Vec2, Vec2)> = match ${v}unit.tool {
                Tool::Hammer => Some((${v}house.pos + vec2(-88.0, -8.0), ${v}house.pos)),
                ${v}tool => {
                    let ${v}wants = match ${v}tool {
                        Tool::Pickaxe => PropKind::Gold,
                        Tool::Axe => PropKind::Tree,
                        _ => PropKind::Sheep,
                    };
                    ${!props}
                        .iter()
                        .find(|prop| prop.house == ${v}house.id && prop.kind == ${v}wants && prop.away == 0)
                        .map(|prop| (prop.pos + vec2(-48.0, 0.0), prop.pos))
                }
            };
            let ${v}home_at = ${v}house.pos + vec2(0.0, 24.0);
            let ${v}arrived = ${v}unit.pos == ${v}unit.target;
            match ${v}unit.chore {
                Chore::Resting => {
                    ${v}unit.timer = ${v}unit.timer.saturating_sub(1);
                    if ${v}unit.timer == 0 {
                        match ${v}chore_at {
                            Some((${v}at, _)) => {
                                ${v}unit.target = ${v}at;
                                ${v}unit.path.clear();
                                ${v}unit.repath = true;
                                ${v}unit.chore = Chore::ToWork;
                            }
                            None => ${v}unit.timer = ${v}rest_turns,
                        }
                    }
                }
                Chore::ToWork => {
                    if ${v}arrived {
                        ${v}unit.chore = Chore::Working;
                        ${v}unit.timer = ${v}work_turns;
                        ${v}unit.working = true;
                        if let Some((_, ${v}thing)) = ${v}chore_at {
                            ${v}unit.flip = ${v}thing.x < ${v}unit.pos.x;
                        }
                    }
                }
                Chore::Working => {
                    ${v}unit.timer = ${v}unit.timer.saturating_sub(1);
                    if ${v}unit.timer == 0 {
                        ${v}unit.working = false;
                        ${v}unit.carrying = ${v}unit.tool != Tool::Hammer;
                        if ${v}unit.tool == Tool::Hammer {
                            ${!gold}[${v}unit.owner] += TRIBUTE;
                            ${v}unit.tribute += 1;
                        }
                        if ${v}unit.tool == Tool::Knife {
                            for ${v}prop in ${!props}.iter_mut() {
                                if ${v}prop.house == ${v}house.id && ${v}prop.kind == PropKind::Sheep {
                                    ${v}prop.away = SHEEP_AWAY_TURNS;
                                }
                            }
                        }
                        ${v}unit.target = ${v}home_at;
                        ${v}unit.path.clear();
                        ${v}unit.repath = true;
                        ${v}unit.chore = Chore::ToHome;
                    }
                }
                Chore::ToHome => {
                    if ${v}arrived {
                        if ${v}unit.carrying {
                            ${!gold}[${v}unit.owner] += TRIBUTE;
                            ${v}unit.tribute += 1;
                        }
                        ${v}unit.carrying = false;
                        ${v}unit.chore = Chore::Resting;
                        ${v}unit.timer = ${v}rest_turns;
                    }
                }
            }
            let ${v}afraid = ${v}monsters
                .iter()
                .any(|at| (*at - ${v}unit.pos).length() < FLEE_RADIUS || (*at - ${v}house.pos).length() < FLEE_RADIUS);
            match ${v}unit.chore {
                Chore::ToWork | Chore::Working if ${v}afraid => {
                    ${v}unit.working = false;
                    ${v}unit.target = ${v}home_at;
                    ${v}unit.path.clear();
                    ${v}unit.repath = true;
                    ${v}unit.chore = Chore::ToHome;
                }
                Chore::Resting if ${v}afraid => ${v}unit.timer = ${v}rest_turns,
                _ => {}
            }
        }
    }

EOF
