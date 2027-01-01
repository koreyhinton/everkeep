#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Placing Buildings Me Plots

cat << EOF

    // While placing a house, the plots beside Me's finished houses: the
    // spots NEIGHBOR_GAP to each one's left and right (yard to yard), each
    // once. A house built on one makes a neighbor (neighbor-houses.sh).
    // main.sh keeps those can-place.sh passes, for snap-plot.sh and
    // draw-placement.sh. Empty unless a house is being placed.
    let mut ${!plots}: Vec<Vec2> = vec![];
    if ${!placing} == Some(BuildingKind::House) {
        for ${v}house in ${!buildings}.iter() {
            let ${v}finished = ${v}house.built >= BUILDING_INFO[${v}house.kind as usize].build_ticks;
            if ${v}house.owner == ${!me} && ${v}house.kind == BuildingKind::House && ${v}finished {
                for ${v}plot in [${v}house.pos - vec2(NEIGHBOR_GAP, 0.0), ${v}house.pos + vec2(NEIGHBOR_GAP, 0.0)] {
                    if !${!plots}.contains(&${v}plot) {
                        ${!plots}.push(${v}plot);
                    }
                }
            }
        }
    }

EOF
