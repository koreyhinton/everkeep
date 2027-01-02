#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Map Hash

cat << EOF

    // a map's hash (FNV-1a) over its data written out the one way RON
    // writes it, so two copies differing only in comments or spacing match,
    // and any other difference doesn't: online, both players must play the
    // same map, and a save is only loaded on the map it was saved on
    let ${v}text = ron::to_string(&${!map}).unwrap_or_default();
    let mut ${!hash}: u32 = 0x811c9dc5;
    for ${v}byte in ${v}text.bytes() {
        ${!hash} ^= ${v}byte as u32;
        ${!hash} = ${!hash}.wrapping_mul(0x01000193);
    }

EOF
