#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} AttackAlarm Ticks

cat << EOF

    // a banner across the map area for ATTACK_BANNER_TICKS once this player
    // comes under attack (watch-attacks.sh's AttackAlarm), below where the
    // raid's banner goes, so both can show
    if ${!attack_alarm}.is_some_and(|since| ${!ticks}.saturating_sub(since) < ATTACK_BANNER_TICKS) {
        let ${v}text = "Your village is under attack!";
        let ${v}size = (30.0 * (screen_width() - 40.0) / measure_text(${v}text, None, 30, 1.0).width).min(30.0);
        let ${v}dims = measure_text(${v}text, None, ${v}size as u16, 1.0);
        let ${v}x = screen_width() / 2.0 - ${v}dims.width / 2.0;
        let ${v}y = 12.0 + ${v}dims.height + 32.0;
        draw_rectangle(${v}x - 16.0, ${v}y, ${v}dims.width + 32.0, ${v}dims.height + 20.0, Color::from_rgba(70, 0, 0, 220));
        draw_text(${v}text, ${v}x, ${v}y + 10.0 + ${v}dims.offset_y, ${v}size, Color::from_rgba(255, 70, 50, 255));
    }

EOF
