#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Turn0 Me Maps Agreed

cat << EOF

    // online, the map both players play (Agreed: its index in Maps, this
    // player's maps), settled by the match's turn 0 (Turn0, each player's
    // commands), where each player sends one MapAgree: the map its host
    // picked (a friend's match; none in a quick match) and every map it has,
    // by name and hash. With no pick, Winter's Edge (Maps' first), which
    // every copy of the game has. With one, that map if both players have it
    // with the same hash, so both sims play the same map; if not, the match
    // can't start: the reason is this player's to read (Me is its index),
    // but both players decide the same way, from the same turn.
    let ${v}offers: Vec<(Option<(String, u32)>, Vec<(String, u32)>)> = ${!turn0}
        .iter()
        .map(|cmds| {
            cmds.iter()
                .find_map(|cmd| match cmd {
                    Command::MapAgree { pick, have } => Some((pick.clone(), have.clone())),
                    _ => None,
                })
                .unwrap_or((None, vec![]))
        })
        .collect();
    let ${v}pick: Option<(usize, String, u32)> =
        ${v}offers.iter().enumerate().find_map(|(player, (pick, _))| pick.clone().map(|(name, hash)| (player, name, hash)));
    let ${!agreed}: Result<usize, String> = match ${v}pick {
        None => Ok(0),
        Some((${v}picker, ${v}name, ${v}hash)) => {
            let ${v}has = |player: usize| ${v}offers.get(player).is_some_and(|(_, have)| have.iter().any(|(name, hash)| *name == ${v}name && *hash == ${v}hash));
            let ${v}other = 1 - ${!me}.min(1);
            let ${v}mine = ${!maps}.iter().position(|map| map.name == ${v}name);
            let ${v}named = |player: usize| ${v}offers.get(player).is_some_and(|(_, have)| have.iter().any(|(name, _)| *name == ${v}name));
            if ${v}has(0) && ${v}has(1) && ${v}mine.is_some() {
                Ok(${v}mine.unwrap_or(0))
            } else if !${v}has(${!me}.min(1)) && ${v}picker != ${!me} {
                Err(if ${v}named(${!me}.min(1)) {
                    format!("Your friend's map, {}, differs from your copy of it.", ${v}name)
                } else {
                    format!("Your friend's map, {}, isn't in your game.", ${v}name)
                })
            } else {
                Err(if ${v}named(${v}other) {
                    format!("Your friend's copy of {} differs from yours.", ${v}name)
                } else {
                    format!("Your friend doesn't have {}, the map you picked.", ${v}name)
                })
            }
        }
    };

EOF
