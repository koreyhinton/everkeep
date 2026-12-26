#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Grid Start

cat << EOF

    // A sim step, before find-path: a unit standing in a blocked cell (a
    // building put up on it, deeper than one cell in) has no open cell next
    // to it to step to, so find-path finds no way out. Its path starts
    // instead from the nearest open cell (the lowest index of the nearest):
    // it heads straight for the path's first cell, which update-units.sh
    // lets a unit in a blocked cell do, out the nearest side.
    let mut ${v}open: Option<(usize, usize)> = None;
    let ${v}from_x = ${!start}.0.min(${!grid}.w.saturating_sub(1));
    let ${v}from_y = ${!start}.1.min(${!grid}.h.saturating_sub(1));
    if ${!grid}.w > 0 && ${!grid}.h > 0 && ${!grid}.blocked[${v}from_y * ${!grid}.w + ${v}from_x] {
        let mut ${v}best = (usize::MAX, usize::MAX);
        for ${v}cy in ${v}from_y.saturating_sub(8)..(${v}from_y + 9).min(${!grid}.h) {
            for ${v}cx in ${v}from_x.saturating_sub(8)..(${v}from_x + 9).min(${!grid}.w) {
                let ${v}i = ${v}cy * ${!grid}.w + ${v}cx;
                let ${v}d = ${v}cx.abs_diff(${v}from_x).pow(2) + ${v}cy.abs_diff(${v}from_y).pow(2);
                if !${!grid}.blocked[${v}i] && (${v}d, ${v}i) < ${v}best {
                    ${v}best = (${v}d, ${v}i);
                    ${v}open = Some((${v}cx, ${v}cy));
                }
            }
        }
    }
    if let Some(${v}cell) = ${v}open {
        ${!start} = ${v}cell;
    }

EOF
