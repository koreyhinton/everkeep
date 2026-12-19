#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Ws

cat << EOF

    // close the connection to the server, so it ends the match for the other
    // player too. (orc ws has no close yet: in the browser, index.html's
    // everkeep_ws_close does it.)
    #[cfg(not(target_arch = "wasm32"))]
    {
        ${!ws}.socket = None;
    }
    #[cfg(target_arch = "wasm32")]
    unsafe {
        everkeep_ws_close();
    }
    ${!ws}.state = 2;

EOF
