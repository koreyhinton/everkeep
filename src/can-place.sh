#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Kind Pos Player Units Buildings Grid Builders Ok

cat << EOF

    // Ok: whether Player can put a building of Kind at Pos (its
    // bottom-center): the ground it needs clear (its footprint, and a
    // house's yard) is in the world, with no tree, building or yard prop on
    // it and no unit standing in the footprint (but its builders: Builders,
    // the ids of the pawns ordered to build it, which walk out to build it),
    // and the player has the finished building it needs. A house on a plot
    // (a house of Player's NEIGHBOR_GAP to its left or right, exactly) has
    // a row yard instead (apply-command.sh): only its footprint and its row
    // (ROW_YARD) must be clear. main.sh checks every PlaceBuilding order
    // with it before apply-command.sh, and the ghost under the mouse before
    // update-placement.sh, so they agree.
    let ${v}kind: BuildingKind = ${!kind};
    let ${v}pos: Vec2 = ${!pos};
    let ${v}info = &BUILDING_INFO[${v}kind as usize];
    let ${v}hitbox = ${v}info.hitbox;
    let ${v}rect = Rect::new(${v}pos.x + ${v}hitbox.x, ${v}pos.y + ${v}hitbox.y, ${v}hitbox.w, ${v}hitbox.h);
    let ${v}on_plot = ${v}kind == BuildingKind::House
        && ${!buildings}.iter().any(|building| {
            building.owner == ${!player}
                && building.kind == BuildingKind::House
                && (building.pos == ${v}pos + vec2(NEIGHBOR_GAP, 0.0) || building.pos == ${v}pos - vec2(NEIGHBOR_GAP, 0.0))
        });
    let ${v}clearances = if ${v}on_plot { vec![${v}hitbox, ROW_YARD] } else { vec![${v}info.clearance] };
    let mut ${v}in_world = true;
    let mut ${v}on_trees = false;
    for ${v}clearance in ${v}clearances {
        let ${v}area = Rect::new(${v}pos.x + ${v}clearance.x, ${v}pos.y + ${v}clearance.y, ${v}clearance.w, ${v}clearance.h);
        ${v}in_world = ${v}in_world && ${v}area.x >= 0.0 && ${v}area.y >= 0.0 && ${v}area.right() <= WORLD_W && ${v}area.bottom() <= WORLD_H;
        // the area's cells, none blocked (trees, buildings, yard props: a
        // building blocks every cell its footprint touches)
        let ${v}ax1 = ((${v}area.right() / CELL).ceil().max(0.0) as usize).min(${!grid}.w);
        let ${v}ay1 = ((${v}area.bottom() / CELL).ceil().max(0.0) as usize).min(${!grid}.h);
        for ${v}cy in (${v}area.y / CELL).floor().max(0.0) as usize..${v}ay1 {
            for ${v}cx in (${v}area.x / CELL).floor().max(0.0) as usize..${v}ax1 {
                ${v}on_trees = ${v}on_trees || ${!grid}.blocked[${v}cy * ${!grid}.w + ${v}cx];
            }
        }
    }
    // no unit standing in the footprint's cells, but the player's own pawns
    // sent to build it
    let ${v}x0 = (${v}rect.x / CELL).floor().max(0.0);
    let ${v}y0 = (${v}rect.y / CELL).floor().max(0.0);
    let ${v}x1 = (${v}rect.right() / CELL).ceil().max(0.0);
    let ${v}y1 = (${v}rect.bottom() / CELL).ceil().max(0.0);
    let ${v}on_unit = ${!units}.iter().any(|unit| {
        let ${v}builder = unit.owner == ${!player} && unit.kind == UnitKind::Pawn && ${!builders}.contains(&unit.id);
        let ${v}ucx = (unit.pos.x / CELL).floor();
        let ${v}ucy = (unit.pos.y / CELL).floor();
        !${v}builder && ${v}ucx >= ${v}x0 && ${v}ucx < ${v}x1 && ${v}ucy >= ${v}y0 && ${v}ucy < ${v}y1
    });
    let ${v}needs_met = match ${v}info.needs {
        None => true,
        Some(${v}need) => ${!buildings}.iter().any(|building| {
            building.kind == ${v}need
                && building.owner == ${!player}
                && building.built >= BUILDING_INFO[building.kind as usize].build_ticks
        }),
    };
    ${!ok} = ${v}in_world && !${v}on_trees && !${v}on_unit && ${v}needs_met;

EOF
