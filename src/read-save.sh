#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Text Read

cat << EOF

    // a save file's text (Text) read back (Read): the Save, or why it can't
    // be loaded. Another file, another version of the game's save (its
    // shape may differ: SAVE_VERSION), or one whose map, grid or fog
    // doesn't fit this game is refused with a message, never misread.
    let ${v}value = serde_json::from_str::<serde_json::Value>(${!text}).ok();
    let ${v}is_save = ${v}value.as_ref().and_then(|value| value.get("game")).and_then(|game| game.as_str()) == Some(SAVE_GAME);
    let ${v}version = ${v}value.as_ref().and_then(|value| value.get("version")).and_then(|version| version.as_u64());
    let ${!read}: Result<Save, String> = if !${v}is_save {
        Err("That file isn't an everkeep save.".to_string())
    } else if ${v}version != Some(SAVE_VERSION as u64) {
        Err(format!(
            "That save is from another version of everkeep (save v{}, this game v{}).",
            ${v}version.map_or("?".to_string(), |version| version.to_string()),
            SAVE_VERSION
        ))
    } else {
        match ${v}value.map(serde_json::from_value::<Save>) {
            Some(Ok(save))
                if save.map < MAPS.len()
                    && save.me < 2
                    && save.blocked.len() == GRID_W * GRID_H
                    && save.explored.len() == FOG_W * FOG_H =>
            {
                Ok(save)
            }
            _ => Err("That save is damaged.".to_string()),
        }
    };

EOF
