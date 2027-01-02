#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} World MapIndex Tick Turn Confirmed Text

cat << EOF

    // an offline game as a save (Save): the sim's state, main.sh's lockstep
    // counters (Tick, Turn, the Confirmed turns not yet applied) and this
    // player's explored fog and view, written as JSON (Text). MapIndex is
    // the map's index in MAPS.
    let ${v}save = Save {
        game: SAVE_GAME.to_string(),
        version: SAVE_VERSION,
        map: ${!map_index},
        tick: ${!tick},
        turn: ${!turn},
        confirmed: ${!confirmed}.iter().map(|(turn, cmds)| (*turn, cmds.clone())).collect(),
        units: ${!world}.units.clone(),
        buildings: ${!world}.buildings.clone(),
        props: ${!world}.props.clone(),
        projectiles: ${!world}.projectiles.clone(),
        ruins: ${!world}.ruins.clone(),
        blasts: ${!world}.blasts.clone(),
        gold: ${!world}.gold,
        next_id: ${!world}.next_id,
        objectives: ${!world}.objectives,
        blocked: ${!world}.grid.blocked.clone(),
        rng: ${!world}.rng,
        start: ${!world}.start,
        monsters_killed: ${!world}.monsters_killed,
        ticks: ${!world}.ticks,
        greed: ${!world}.greed,
        raided: ${!world}.raided.clone(),
        out: ${!world}.out,
        had_hall: ${!world}.had_hall,
        me: ${!world}.me,
        explored: ${!world}.explored.clone(),
        view: ${!world}.view,
        outcome_seen: ${!world}.outcome_seen,
    };
    let ${!text} = serde_json::to_string(&${v}save).unwrap_or_default();

EOF
