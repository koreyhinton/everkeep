#!/bin/bash

# Prints the built-in maps for a test file, read from their files
# (maps/*.ron) as the game reads them (read-map.sh): DEFAULT_MAP (Winter's
# Edge), OUTER_GATES (The Outer Gates) and MAPS, both, in the game's order.
# Each is a LazyLock<Map>, so &DEFAULT_MAP is a &'static Map, as it was when
# the maps were constants. Run from src/, with the test's namespace:
#     ../tests/built-in-maps.sh ${v}

v=${1:-mn_}
export ${v}builtin_Text=text
export ${v}builtin_File=file
export ${v}builtin_Maps='Vec::<&Map>::new()'
export ${v}builtin_Read=read

cat << EOF

// a built-in map, read from its file as the game reads it
fn read_built_in_map(file: &str, text: &str) -> Map {
    ` ./read-map.sh ${v}builtin_ `
    read.unwrap_or_else(|reason| panic!("a built-in map is refused: {reason}"))
}

static DEFAULT_MAP: std::sync::LazyLock<Map> =
    std::sync::LazyLock::new(|| read_built_in_map("winters-edge.ron", include_str!("../maps/winters-edge.ron")));
static OUTER_GATES: std::sync::LazyLock<Map> =
    std::sync::LazyLock::new(|| read_built_in_map("outer-gates.ron", include_str!("../maps/outer-gates.ron")));
// every map the game has with no maps/ folder beside it, in its order
static MAPS: std::sync::LazyLock<[&'static Map; 2]> = std::sync::LazyLock::new(|| [&*DEFAULT_MAP, &*OUTER_GATES]);

EOF
