#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Raids Lairs Ticks Last Greed Raided Rng NextId Grid

cat << EOF

    // A sim step, each tick: the night's raids. Ticks is the sim's age, and
    // Last (which-night.sh) the latest night to have begun; in a dawn, or
    // before the first night, nothing comes. During a night each player's
    // greed is the most villagers they've had at once since dusk, so
    // selling a house then doesn't lower it. A raid in the map's script
    // (Raids) comes, once a night, the first tick of its night that a
    // player's greed is over the night's lure (or, for a row that always
    // comes, Raid::always, the night's first tick), and only while its lair
    // still has a monster of its own (not a raider). The rows of the last
    // of NIGHTS come again every night after it, k nights on with k more
    // monsters. If no one goes over, a greed-only raid never comes: no
    // raid, and no new monsters.
    // - Its target is the greedier player (a tie picked by one SplitMix64
    //   step of Rng).
    // - Its size is its count (and k), and one more for every RAID_GREED
    //   villagers its target is over the lure (rounded down; none under it).
    // - Its raiders are new monsters (NextId), raiding their target, the
    //   kinds of its lair's own monsters in turn, on the open cells nearest
    //   the lair's middle (by distance, then index), one each. A raid
    //   whose row brings the boss (Raid::boss) sets its lair's boss (the
    //   map's, Unit::boss) raiding the same target too, if it's still there.
    // Raided records each raid that's come: its night, row, tick and target.
    let ${v}night = ${!last}.filter(|(_, night)| ${!ticks} < night.to);
    if let Some((${v}n, ${v}tonight)) = ${v}night {
        let ${v}lure = ${v}tonight.lure;
        if ${!ticks} == ${v}tonight.from {
            ${!greed} = [0; 2];
        }
        for ${v}p in 0..2usize {
            let ${v}count = ${!units}.iter().filter(|unit| unit.owner == ${v}p && unit.kind == UnitKind::Villager).count() as u32;
            ${!greed}[${v}p] = ${!greed}[${v}p].max(${v}count);
        }
        // the nights past the script repeat its last night's rows
        let ${v}scripted = NIGHTS.len() - 1;
        let ${v}row_night = ${v}n.min(${v}scripted);
        let ${v}extra = ${v}n.saturating_sub(${v}scripted) as u32;
        for ${v}i in 0..${!raids}.len() {
            let ${v}raid = ${!raids}[${v}i];
            let ${v}lives = ${!units}
                .iter()
                .any(|unit| unit.owner == MONSTERS && unit.lair == ${v}raid.lair && unit.raiding.is_none());
            let ${v}sent = ${!raided}.iter().any(|sent| sent.night == ${v}n && sent.row == ${v}i);
            let ${v}due = ${v}raid.night == ${v}row_night && !${v}sent && ${v}lives;
            let ${v}drawn = ${v}raid.always || ${!greed}[0].max(${!greed}[1]) > ${v}lure;
            if let (true, Some(${v}lair)) = (${v}due && ${v}drawn, ${!lairs}.get(${v}raid.lair)) {
                let ${v}target = if ${!greed}[0] > ${!greed}[1] {
                    0
                } else if ${!greed}[1] > ${!greed}[0] {
                    1
                } else {
                    // one random pick (models.sh's SplitMix64 step)
                    ${!rng} = ${!rng}.wrapping_add(RNG_GAMMA);
                    let mut ${v}z = (${!rng} ^ (${!rng} >> 30)).wrapping_mul(RNG_MIX1);
                    ${v}z = (${v}z ^ (${v}z >> 27)).wrapping_mul(RNG_MIX2);
                    ((${v}z ^ (${v}z >> 31)) % 2) as usize
                };
                let ${v}size = ${v}raid.count + ${v}extra + ${!greed}[${v}target].saturating_sub(${v}lure) / RAID_GREED;
                // the open cells around the lair's middle, nearest first
                let ${v}want_x = ((${v}lair.pos.x / CELL) as usize).min(${!grid}.w.saturating_sub(1));
                let ${v}want_y = ((${v}lair.pos.y / CELL) as usize).min(${!grid}.h.saturating_sub(1));
                let mut ${v}cells: Vec<(usize, usize, usize, usize)> = vec![];
                for ${v}cy in ${v}want_y.saturating_sub(8)..(${v}want_y + 9).min(${!grid}.h) {
                    for ${v}cx in ${v}want_x.saturating_sub(8)..(${v}want_x + 9).min(${!grid}.w) {
                        let ${v}c = ${v}cy * ${!grid}.w + ${v}cx;
                        if !${!grid}.blocked[${v}c] {
                            let ${v}d = ${v}cx.abs_diff(${v}want_x).pow(2) + ${v}cy.abs_diff(${v}want_y).pow(2);
                            ${v}cells.push((${v}d, ${v}c, ${v}cx, ${v}cy));
                        }
                    }
                }
                ${v}cells.sort();
                for (${v}k, (_, _, ${v}cx, ${v}cy)) in ${v}cells.iter().take(${v}size as usize).enumerate() {
                    let ${v}pos = vec2((*${v}cx as f32 + 0.5) * CELL, (*${v}cy as f32 + 0.5) * CELL);
                    let ${v}kind = ${v}lair.monsters.get(${v}k % ${v}lair.monsters.len().max(1)).map_or(UnitKind::TorchGoblin, |monster| monster.0);
                    ${!units}.push(Unit {
                        id: ${!next_id},
                        owner: MONSTERS,
                        kind: ${v}kind,
                        pos: ${v}pos,
                        target: ${v}pos,
                        lair: ${v}raid.lair,
                        post: ${v}pos,
                        raiding: Some(${v}target),
                        ..NEW_PAWN
                    });
                    ${!next_id} += 1;
                }
                if ${v}raid.boss {
                    for ${v}unit in ${!units}.iter_mut() {
                        if ${v}unit.boss && ${v}unit.lair == ${v}raid.lair {
                            ${v}unit.raiding = Some(${v}target);
                        }
                    }
                }
                ${!raided}.push(RaidSent { night: ${v}n, row: ${v}i, tick: ${!ticks}, target: ${v}target });
            }
        }
    }

EOF
