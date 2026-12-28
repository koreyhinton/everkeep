#!/bin/bash

# Every map, for the offline map pick (main.sh's PickMap): data only, printed
# by main.sh and the tests right after the map files.

cat << 'EOF'

    // the maps a game can be played on, in the pick's order (the first is
    // DEFAULT_MAP, which online games play)
    const MAPS: [&Map; 2] = [&DEFAULT_MAP, &OUTER_GATES];

EOF
