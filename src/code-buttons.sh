#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Code MenuButtons

cat << EOF

    // the Enter code screen's buttons, so a phone needs no keyboard: a key
    // for each letter a code can have, then Del, and under them Back and
    // Join (greyed out until the code is full). Held sideways there are more
    // keys to a row, so they stay tall enough to tap. draw-code.sh draws the
    // code in the 130 px left above them.
    let ${v}gap = 6.0;
    let ${v}cols = if screen_width() > screen_height() { 11 } else { 8 };
    let ${v}rows = (CODE_LETTERS.len() + 1).div_ceil(${v}cols) + 1;
    let ${v}key_w = ((screen_width() - 32.0 + ${v}gap) / ${v}cols as f32 - ${v}gap).min(56.0);
    let ${v}key_h = ((screen_height() - 130.0 - 16.0 + ${v}gap) / ${v}rows as f32 - ${v}gap).min(56.0);
    let ${v}pad_w = ${v}cols as f32 * (${v}key_w + ${v}gap) - ${v}gap;
    let ${v}pad_h = ${v}rows as f32 * (${v}key_h + ${v}gap) - ${v}gap;
    let ${v}left = (screen_width() - ${v}pad_w) / 2.0;
    let ${v}top = (screen_height() - 130.0 - ${v}pad_h) / 2.0 + 130.0;
    ${!menu_buttons} = CODE_LETTERS
        .chars()
        .map(|letter| (letter.to_string(), MenuAction::Letter(letter)))
        .chain([("Del".to_string(), MenuAction::Erase)])
        .enumerate()
        .map(|(i, (label, action))| MenuButton {
            rect: Rect::new(
                ${v}left + (i % ${v}cols) as f32 * (${v}key_w + ${v}gap),
                ${v}top + (i / ${v}cols) as f32 * (${v}key_h + ${v}gap),
                ${v}key_w,
                ${v}key_h,
            ),
            label,
            action,
            enabled: true,
        })
        .collect();
    let ${v}half_w = (${v}pad_w - ${v}gap) / 2.0;
    let ${v}last_y = ${v}top + ${v}pad_h - ${v}key_h;
    ${!menu_buttons}.push(MenuButton {
        rect: Rect::new(${v}left, ${v}last_y, ${v}half_w, ${v}key_h),
        label: "Back".to_string(),
        action: MenuAction::Back,
        enabled: true,
    });
    ${!menu_buttons}.push(MenuButton {
        rect: Rect::new(${v}left + ${v}half_w + ${v}gap, ${v}last_y, ${v}half_w, ${v}key_h),
        label: "Join".to_string(),
        action: MenuAction::Submit,
        enabled: ${!code}.len() == CODE_LENGTH,
    });

EOF
