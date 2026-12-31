#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ticks Last Next Greed Units Me Darkness Night Upkeep

cat << EOF

    // Local, each frame, from sim state (never in the checksum): how the
    // night looks and what the HUD says about it, from where Ticks is in
    // the nights (which-night.sh's Last, the latest to have begun, and
    // Next, the one after it; they go on for ever).
    // - Darkness (0 to 1): 1 through a night, rising over the last
    //   NIGHT_FADE_TICKS before it and falling over the first after it.
    // - Night: whether Ticks is in a night (the music follows it).
    // - Upkeep: this player's state, Gluttonous or Lean, and its text with
    //   a countdown (seconds rounded up, as m:ss). In a night it's their
    //   greed (the night's most villagers, so it holds until dawn) against
    //   its lure, with the time to dawn; before a night, their villagers now
    //   against that night's lure, with the time to dusk.
    let mut ${!darkness}: f32 = 0.0;
    let mut ${!night} = false;
    let ${!upkeep}: Option<(bool, String)>;
    let ${v}now = ${!ticks};
    let ${v}coming = ${!next}.1;
    for ${v}dark in ${!last}.map(|last| last.1).into_iter().chain([${v}coming]) {
        let ${v}level = if ${v}now >= ${v}dark.from && ${v}now < ${v}dark.to {
            1.0
        } else if ${v}now < ${v}dark.from && ${v}dark.from - ${v}now <= NIGHT_FADE_TICKS {
            1.0 - (${v}dark.from - ${v}now) as f32 / NIGHT_FADE_TICKS as f32
        } else if ${v}now >= ${v}dark.to && ${v}now - ${v}dark.to < NIGHT_FADE_TICKS {
            1.0 - (${v}now - ${v}dark.to) as f32 / NIGHT_FADE_TICKS as f32
        } else {
            0.0
        };
        ${!darkness} = ${!darkness}.max(${v}level);
    }
    let ${v}clock = |left: u32| {
        let ${v}secs = left.div_ceil(60);
        format!("{}:{:02}", ${v}secs / 60, ${v}secs % 60)
    };
    let ${v}name = |greedy: bool| if greedy { "Gluttonous" } else { "Lean" };
    let ${v}current = ${!last}.map(|last| last.1).filter(|dark| ${v}now < dark.to);
    if let Some(${v}dark) = ${v}current {
        ${!night} = true;
        let ${v}greedy = ${!greed}[${!me}] > ${v}dark.lure;
        ${!upkeep} = Some((${v}greedy, format!("{} · dawn in {}", ${v}name(${v}greedy), ${v}clock(${v}dark.to - ${v}now))));
    } else {
        let ${v}villagers = ${!units}.iter().filter(|unit| unit.owner == ${!me} && unit.kind == UnitKind::Villager).count() as u32;
        let ${v}greedy = ${v}villagers > ${v}coming.lure;
        ${!upkeep} = Some((${v}greedy, format!("{} · night in {}", ${v}name(${v}greedy), ${v}clock(${v}coming.from - ${v}now))));
    }

EOF
