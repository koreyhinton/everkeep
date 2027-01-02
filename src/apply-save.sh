#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Save World Tick Turn Confirmed

cat << EOF

    // a save read back (read-save.sh) put into the world, after
    // world-reset.sh on its map: the sim's state and main.sh's lockstep
    // counters as they were saved, so the game plays on exactly as it would
    // have, and this player's explored fog and view. The local state
    // world-reset.sh cleared (selection, pings, the boss's banner) stays
    // cleared. Save is moved from.
    ${!world}.units = ${!save}.units;
    ${!world}.buildings = ${!save}.buildings;
    ${!world}.props = ${!save}.props;
    ${!world}.projectiles = ${!save}.projectiles;
    ${!world}.ruins = ${!save}.ruins;
    ${!world}.blasts = ${!save}.blasts;
    ${!world}.gold = ${!save}.gold;
    ${!world}.next_id = ${!save}.next_id;
    ${!world}.objectives = ${!save}.objectives;
    ${!world}.grid.blocked = ${!save}.blocked;
    ${!world}.rng = ${!save}.rng;
    ${!world}.start = ${!save}.start;
    ${!world}.monsters_killed = ${!save}.monsters_killed;
    ${!world}.ticks = ${!save}.ticks;
    ${!world}.greed = ${!save}.greed;
    ${!world}.raided = ${!save}.raided;
    ${!world}.out = ${!save}.out;
    ${!world}.had_hall = ${!save}.had_hall;
    ${!world}.me = ${!save}.me;
    ${!world}.explored = ${!save}.explored;
    ${!world}.view = ${!save}.view;
    ${!world}.outcome_seen = ${!save}.outcome_seen;
    ${!tick} = ${!save}.tick;
    ${!turn} = ${!save}.turn;
    ${!confirmed} = ${!save}.confirmed.into_iter().collect();

EOF
