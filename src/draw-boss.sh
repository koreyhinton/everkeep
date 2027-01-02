#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Boss BossWoke BossShown Ticks

cat << EOF

    // Local, over the map area (after the raid warning and the fallen
    // banner): the map's boss (Boss, its name) as boss-watch.sh saw it. A
    // banner for BOSS_BANNER_TICKS after it first woke in sight, and while
    // it shows (BossShown) its big bar under the banners, as long as its hp
    // left, with its name over it.
    if let Some(${v}boss) = &${!boss} {
        let ${v}fresh = ${!boss_woke}.is_some_and(|tick| ${!ticks}.saturating_sub(tick) < BOSS_BANNER_TICKS);
        if ${v}fresh {
            let ${v}text = format!("{} has woken!", ${v}boss.name);
            let ${v}size = (30.0 * (screen_width() - 40.0) / measure_text(&${v}text, None, 30, 1.0).width).min(30.0);
            let ${v}dims = measure_text(&${v}text, None, ${v}size as u16, 1.0);
            let ${v}x = (screen_width() - ${v}dims.width) / 2.0;
            let ${v}y = 60.0;
            draw_rectangle(${v}x - 12.0, ${v}y, ${v}dims.width + 24.0, ${v}dims.height + 16.0, Color::from_rgba(40, 10, 10, 220));
            draw_text(&${v}text, ${v}x, ${v}y + 8.0 + ${v}dims.offset_y, ${v}size, Color::from_rgba(255, 120, 90, 255));
        }
        let ${v}unit = ${!units}.iter().find(|unit| unit.boss).filter(|_| ${!boss_shown});
        if let Some(${v}unit) = ${v}unit {
            let ${v}max_hp = UNIT_INFO[${v}unit.kind as usize].max_hp;
            let ${v}left = ${v}max_hp.saturating_sub(${v}unit.wounds) as f32 / ${v}max_hp.max(1) as f32;
            let ${v}w = BOSS_BAR_W.min(screen_width() - 40.0);
            let ${v}x = (screen_width() - ${v}w) / 2.0;
            let ${v}y = 132.0;
            let ${v}dims = measure_text(&${v}boss.name, None, 24, 1.0);
            draw_text(&${v}boss.name, (screen_width() - ${v}dims.width) / 2.0, ${v}y - 8.0, 24.0, Color::from_rgba(240, 200, 120, 255));
            draw_rectangle(${v}x - 3.0, ${v}y - 3.0, ${v}w + 6.0, 20.0, Color::from_rgba(20, 16, 12, 220));
            draw_rectangle(${v}x, ${v}y, ${v}w * ${v}left, 14.0, Color::from_rgba(200, 40, 30, 255));
        }
    }

EOF
