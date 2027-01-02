#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Text File Maps Read

cat << EOF

    // a map file's text (Text, from File) read as a Map (Read), or why it
    // can't be played, naming the file: it must parse, and only arrange what
    // the game has, where it fits. Maps are the maps already read: a map's
    // name names it, so no two share one.
    let ${v}parsed = ron::from_str::<Map>(${!text}).map_err(|error| error.to_string());
    let ${!read}: Result<Map, String> = match ${v}parsed {
        Err(${v}error) => Err(format!("{}: {}", ${!file}, ${v}error)),
        Ok(${v}map) => {
            let ${v}inside = |pos: Vec2| pos.x >= 0.0 && pos.x <= WORLD_W && pos.y >= 0.0 && pos.y <= WORLD_H;
            let ${v}is_monster = |kind: UnitKind| kind as usize >= UnitKind::TorchGoblin as usize;
            let ${v}lairs = ${v}map.lairs.len();
            let mut ${v}problems: Vec<String> = vec![];
            if ${v}map.name.trim().is_empty() {
                ${v}problems.push("it has no name".to_string());
            }
            if ${!maps}.iter().any(|other| other.name == ${v}map.name) {
                ${v}problems.push(format!("a map named {} is already in the game", ${v}map.name));
            }
            if ${v}map.spawns.len() < 2 {
                ${v}problems.push(format!("it has {} spawn spots, and needs at least 2", ${v}map.spawns.len()));
            }
            for (${v}i, ${v}spawn) in ${v}map.spawns.iter().enumerate() {
                if !${v}inside(*${v}spawn) {
                    ${v}problems.push(format!("spawn {} is outside the world", ${v}i));
                }
            }
            if ${v}map.tiles.len() > (WORLD_H / TILE) as usize {
                ${v}problems.push(format!("it has {} rows of tiles, more than the world's {}", ${v}map.tiles.len(), (WORLD_H / TILE) as usize));
            }
            for (${v}i, ${v}lair) in ${v}map.lairs.iter().enumerate() {
                if !${v}inside(${v}lair.pos) {
                    ${v}problems.push(format!("lair {} is outside the world", ${v}i));
                }
                for (${v}kind, ${v}offset) in ${v}lair.monsters.iter() {
                    if !${v}is_monster(*${v}kind) {
                        ${v}problems.push(format!("lair {}'s {:?} isn't a monster", ${v}i, ${v}kind));
                    }
                    if !${v}inside(${v}lair.pos + *${v}offset) {
                        ${v}problems.push(format!("lair {}'s {:?} is outside the world", ${v}i, ${v}kind));
                    }
                }
                for (${v}kind, ${v}offset) in ${v}lair.props.iter() {
                    if !${v}inside(${v}lair.pos + *${v}offset) {
                        ${v}problems.push(format!("lair {}'s {:?} is outside the world", ${v}i, ${v}kind));
                    }
                }
            }
            for (${v}kind, ${v}pos) in ${v}map.landmarks.iter() {
                if !${v}inside(*${v}pos) {
                    ${v}problems.push(format!("its {:?} is outside the world", ${v}kind));
                }
            }
            for (${v}i, ${v}entrance) in ${v}map.entrances.iter().enumerate() {
                if !${v}inside(*${v}entrance) {
                    ${v}problems.push(format!("entrance {} is outside the world", ${v}i));
                }
            }
            if let Some(${v}boss) = &${v}map.boss {
                if ${v}boss.lair >= ${v}lairs {
                    ${v}problems.push(format!("its boss's lair {} isn't one of its {} lairs", ${v}boss.lair, ${v}lairs));
                }
                if !${v}is_monster(${v}boss.kind) {
                    ${v}problems.push(format!("its boss, a {:?}, isn't a monster", ${v}boss.kind));
                }
            }
            for (${v}i, ${v}raid) in ${v}map.raids.iter().enumerate() {
                if ${v}raid.lair >= ${v}lairs {
                    ${v}problems.push(format!("raid {}'s lair {} isn't one of its {} lairs", ${v}i, ${v}raid.lair, ${v}lairs));
                }
                if ${v}raid.night >= NIGHTS.len() {
                    ${v}problems.push(format!("raid {}'s night {} isn't one of the {} nights", ${v}i, ${v}raid.night, NIGHTS.len()));
                }
            }
            match ${v}map.objective {
                Objective::ClearLair(${v}lair) if ${v}lair >= ${v}lairs => {
                    ${v}problems.push(format!("its objective's lair {} isn't one of its {} lairs", ${v}lair, ${v}lairs));
                }
                Objective::Survive(0) => ${v}problems.push("its objective is to survive no nights".to_string()),
                _ => {}
            }
            for (${v}i, ${v}step) in ${v}map.rival_script.iter().enumerate() {
                if let RivalOrder::Train(${v}kind) = ${v}step.order {
                    if !matches!(${v}kind, UnitKind::Pawn | UnitKind::Villager | UnitKind::Warrior) {
                        ${v}problems.push(format!("rival step {} trains a {:?}, which no building trains", ${v}i, ${v}kind));
                    }
                }
            }
            match ${v}problems.first() {
                None => Ok(${v}map),
                Some(${v}problem) => Err(format!("{}: {}", ${!file}, ${v}problem)),
            }
        }
    };

EOF
