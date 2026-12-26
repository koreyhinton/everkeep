#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Raided Ticks Me

cat << EOF

    // a banner across the top of the map area while a raid has just come
    // (for RAID_WARNING_TICKS after update-raids.sh sent it), drawn from
    // sim state: whether it's after this player (Me) or the other
    let ${v}fresh: Vec<usize> = ${!raided}
        .iter()
        .flatten()
        .filter(|(tick, _)| ${!ticks}.saturating_sub(*tick) < RAID_WARNING_TICKS)
        .map(|(_, target)| *target)
        .collect();
    if let Some(${v}target) = ${v}fresh.last() {
        let ${v}text = if *${v}target == ${!me} {
            "Monsters are coming for your village!"
        } else {
            "Monsters are raiding the other village."
        };
        let ${v}size = (30.0 * (screen_width() - 40.0) / measure_text(${v}text, None, 30, 1.0).width).min(30.0);
        let ${v}dims = measure_text(${v}text, None, ${v}size as u16, 1.0);
        let ${v}x = screen_width() / 2.0 - ${v}dims.width / 2.0;
        draw_rectangle(${v}x - 16.0, 12.0, ${v}dims.width + 32.0, ${v}dims.height + 20.0, Color::from_rgba(40, 10, 10, 200));
        draw_text(${v}text, ${v}x, 22.0 + ${v}dims.offset_y, ${v}size, Color::from_rgba(255, 120, 90, 255));
    }

EOF
