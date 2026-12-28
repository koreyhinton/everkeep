#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Online Out Me Turn NextSend Closed Sending GoSolo KeepOn

cat << EOF

    // Local: an online match once a player is out (update-defeat.sh). The
    // survivor plays on alone, as an offline game: it stops sending turns
    // (Sending), takes back the turns it's already sent, then leaves the
    // match (GoSolo) once Turn reaches NextSend, or at once if the match
    // closes (Closed) first. An out player keeps sending (empty turns) so
    // the survivor gets its turns back. Either way, a close then isn't the
    // match ending (KeepOn): the survivor plays on, and the out player
    // stays on the Defeat screen.
    let ${v}me_out = ${!out}[${!me}].is_some();
    let ${v}alone = ${!online} && ${!out}[1 - ${!me}].is_some() && !${v}me_out;
    let ${!sending} = ${!online} && !${v}alone;
    let ${!go_solo} = ${v}alone && (${!turn} >= ${!next_send} || ${!closed});
    let ${!keep_on} = ${!closed} && (${v}alone || ${v}me_out);

EOF
