#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ticks Last Next

cat << EOF

    // A sim step (and the night's look, each frame): where Ticks is in the
    // nights. The scripted NIGHTS first; after the last of them, a night
    // every NIGHT_EVERY from its start, NIGHT_TICKS long, its lure
    // LURE_STEP higher than the one before, for ever. Last is the latest
    // night to have begun (its index, counted from the first, and the
    // night), over or not (None before the first); Next is the one after
    // it. Ticks is in a night when Last hasn't ended.
    let ${v}scripted = NIGHTS.len() - 1;
    let ${v}final_night = NIGHTS[${v}scripted];
    let ${v}night_at = |n: usize| {
        if n <= ${v}scripted {
            NIGHTS[n]
        } else {
            let ${v}k = (n - ${v}scripted) as u32;
            let ${v}from = ${v}final_night.from + ${v}k * NIGHT_EVERY;
            Night { from: ${v}from, to: ${v}from + NIGHT_TICKS, lure: ${v}final_night.lure + ${v}k * LURE_STEP }
        }
    };
    let ${v}begun = if ${!ticks} >= ${v}final_night.from {
        Some(${v}scripted + ((${!ticks} - ${v}final_night.from) / NIGHT_EVERY) as usize)
    } else {
        NIGHTS.iter().rposition(|night| ${!ticks} >= night.from)
    };
    let ${!last}: Option<(usize, Night)> = ${v}begun.map(|n| (n, ${v}night_at(n)));
    let ${v}coming = ${v}begun.map_or(0, |n| n + 1);
    let ${!next}: (usize, Night) = (${v}coming, ${v}night_at(${v}coming));

EOF
