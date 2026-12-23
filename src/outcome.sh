#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings Objectives Me OutcomeSeen Outcome

cat << EOF

    // Local: how this player's game ended, once (OutcomeSeen), for the end
    // screen. Won when the map's final objective is done (the forest is
    // clear: update-objectives.sh), else Lost when they have nothing left,
    // no units and no buildings. None while it goes on, and after the end
    // screen has shown, so Continue plays on.
    let ${v}won = ${!objectives}[${!me}.min(1)] & OBJ_MAP_FINAL != 0;
    let ${v}gone = !${!units}.iter().any(|unit| unit.owner == ${!me}) && !${!buildings}.iter().any(|building| building.owner == ${!me});
    let ${!outcome}: Option<Outcome> = if ${!outcome_seen} {
        None
    } else if ${v}won {
        Some(Outcome::Won)
    } else if ${v}gone {
        Some(Outcome::Lost)
    } else {
        None
    };
    if ${!outcome}.is_some() {
        ${!outcome_seen} = true;
    }

EOF
