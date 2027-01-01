#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Plots Mouse Snapped

cat << EOF

    // Where the ghost goes: onto the nearest of Plots (the free plots, from
    // house-plots.sh and can-place.sh) within SNAP_RADIUS of Mouse (in the
    // world), so a house placed there makes a neighbor; anywhere else, at
    // Mouse itself.
    let ${v}mouse: Vec2 = ${!mouse};
    let ${!snapped}: Vec2 = ${!plots}
        .iter()
        .filter(|plot| plot.distance(${v}mouse) <= SNAP_RADIUS)
        .fold(None, |nearest: Option<Vec2>, plot| {
            if nearest.is_none_or(|nearest| plot.distance(${v}mouse) < nearest.distance(${v}mouse)) { Some(*plot) } else { nearest }
        })
        .unwrap_or(${v}mouse);

EOF
