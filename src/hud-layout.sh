#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Minimap QuestsToggle StatsToggle

cat << EOF

    // the quest bubble's open/close toggle, in the bubble's top-right corner
    // (draw-objectives.sh lines the bubble up with it), below the online
    // status line
    let ${!quests_toggle} = Rect::new(screen_width() - 10.0 - 8.0 - 24.0, 64.0 + 8.0, 24.0, 24.0);
    // the stats panel's toggle, in the top-left, below the online status
    // line (draw-stats.sh draws it, update-stats.sh takes clicks on it)
    let ${!stats_toggle} = Rect::new(10.0, 64.0, 80.0, 30.0);
    // the minimap: the whole world, scaled to fit the HUD's height, in its
    // bottom-left (draw-minimap.sh draws it, and update-orders.sh and
    // update-minimap-view.sh take clicks on it)
    let ${!minimap} = Rect::new(
        8.0,
        screen_height() - HUD_H + 8.0,
        WORLD_W * (HUD_H - 16.0) / WORLD_H,
        HUD_H - 16.0,
    );

EOF
