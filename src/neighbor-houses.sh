#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Buildings Neighbors

cat << EOF

    // A sim step (and the HUD's, each frame): the houses with a neighbor,
    // by id. A house has a plot on its left and its right, NEIGHBOR_GAP
    // away (yard to yard); another finished house of its owner's standing
    // on one exactly makes the two neighbors. Worked out from Buildings,
    // never stored: update-villagers.sh speeds their villagers up, and the
    // HUD says so and counts it in its gold bar.
    let ${v}finished_houses: Vec<&Building> = ${!buildings}
        .iter()
        .filter(|building| building.kind == BuildingKind::House && building.built >= BUILDING_INFO[building.kind as usize].build_ticks)
        .collect();
    let ${!neighbors}: Vec<u32> = ${v}finished_houses
        .iter()
        .filter(|house| {
            ${v}finished_houses.iter().any(|other| {
                other.owner == house.owner && (other.pos == house.pos + vec2(NEIGHBOR_GAP, 0.0) || other.pos == house.pos - vec2(NEIGHBOR_GAP, 0.0))
            })
        })
        .map(|house| house.id)
        .collect();

EOF
