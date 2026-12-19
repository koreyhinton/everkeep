#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Pressed Code CodeError Submit

cat << EOF

    // typing a join code, with the on-screen keys (Pressed, from
    // press-button.sh) or a keyboard: in upper or lower case, skipping
    // anything a code can't have. The first letter after a wrong code starts
    // a new one; Del (or Backspace) corrects it instead.
    let mut ${v}typed: Vec<char> = vec![];
    if let Some(MenuAction::Letter(${v}letter)) = ${!pressed} {
        ${v}typed.push(${v}letter);
    }
    while let Some(${v}letter) = get_char_pressed() {
        ${v}typed.push(${v}letter.to_ascii_uppercase());
    }
    for ${v}letter in ${v}typed.into_iter().filter(|letter| CODE_LETTERS.contains(*letter)) {
        if !${!code_error}.is_empty() {
            ${!code}.clear();
            ${!code_error}.clear();
        }
        if ${!code}.len() < CODE_LENGTH {
            ${!code}.push(${v}letter);
        }
    }
    if ${!pressed} == Some(MenuAction::Erase) || is_key_pressed(KeyCode::Backspace) {
        ${!code}.pop();
        ${!code_error}.clear();
    }
    let ${!submit} = ${!code}.len() == CODE_LENGTH
        && (${!pressed} == Some(MenuAction::Submit) || is_key_pressed(KeyCode::Enter) || is_key_pressed(KeyCode::KpEnter));

EOF
