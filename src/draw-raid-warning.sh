#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Raided Ticks Me Raids Boss

cat << EOF

    // a banner across the top of the map area while a raid has just come
    // (for RAID_WARNING_TICKS after update-raids.sh sent it), drawn from
    // sim state: whether it's after this player (Me) or the other, and
    // whether its row in the map's Raids brings the map's Boss (named)
    let ${v}fresh: Vec<(usize, usize)> = ${!raided}
        .iter()
        .enumerate()
        .filter_map(|(i, raid)| raid.map(|(tick, target)| (i, tick, target)))
        .filter(|(_, tick, _)| ${!ticks}.saturating_sub(*tick) < RAID_WARNING_TICKS)
        .map(|(i, _, target)| (i, target))
        .collect();
    if let Some((${v}i, ${v}target)) = ${v}fresh.last() {
        let ${v}boss = ${!boss}.filter(|_| ${!raids}.get(*${v}i).is_some_and(|raid| raid.boss));
        let ${v}text = match (${v}boss, *${v}target == ${!me}) {
            (Some(${v}boss), true) => format!("{} is coming for your village!", ${v}boss.name),
            (Some(${v}boss), false) => format!("{} is raiding the other village.", ${v}boss.name),
            (None, true) => "Monsters are coming for your village!".to_string(),
            (None, false) => "Monsters are raiding the other village.".to_string(),
        };
        let ${v}text = ${v}text.as_str();
        let ${v}size = (30.0 * (screen_width() - 40.0) / measure_text(${v}text, None, 30, 1.0).width).min(30.0);
        let ${v}dims = measure_text(${v}text, None, ${v}size as u16, 1.0);
        let ${v}x = screen_width() / 2.0 - ${v}dims.width / 2.0;
        draw_rectangle(${v}x - 16.0, 12.0, ${v}dims.width + 32.0, ${v}dims.height + 20.0, Color::from_rgba(40, 10, 10, 200));
        draw_text(${v}text, ${v}x, 22.0 + ${v}dims.offset_y, ${v}size, Color::from_rgba(255, 120, 90, 255));
    }

EOF
