#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Unit Swing

cat << EOF

    // the sheet the Unit draws (Unit::sheet, an index into UNIT_SHEETS, or
    // into MONSTER_SHEETS for a monster, from its MONSTER_SHEET_FIRST: its
    // three, standing, running and striking, or for a big hit's kind its
    // five, standing, running, winding up, the blow and recovering). A warrior strikes, runs or stands. A pawn or villager working uses its tool (a
    // builder hammers); carrying, it holds its load; otherwise it runs or
    // stands, holding its tool if it has one.
    // An ordinary swing (its UNIT_INFO swing_hit) plays its striking sheet
    // once, from the swing's start, timed by the sim: Swing is the ticks
    // into it (from strike.sh's winding, then the cooldown restarting as
    // it lands), while the sheet lasts (swing-frame.sh picks the frame);
    // between swings it stands. None otherwise.
    let ${v}tool = ${!unit}.tool as usize; // 0 none, then axe, hammer, knife, pickaxe
    let ${v}load = match ${!unit}.tool {
        Tool::Pickaxe => 0, // gold
        Tool::Axe => 1,     // wood
        _ => 2,             // meat
    };
    let ${v}fights = &UNIT_INFO[${!unit}.kind as usize];
    let ${v}swing_sheet = if ${!unit}.owner == MONSTERS {
        MONSTER_SHEET_FIRST[(${!unit}.kind as usize).saturating_sub(UnitKind::TorchGoblin as usize)] + 2
    } else {
        WARRIOR_ATTACK_SHEET
    };
    let ${v}swing_len = if ${!unit}.owner == MONSTERS {
        MONSTER_SHEETS[${v}swing_sheet].1 * 60 / MONSTER_SHEETS[${v}swing_sheet].3 as u32
    } else {
        UNIT_SHEETS[${v}swing_sheet].1 * 60 / UNIT_SHEET_FPS as u32
    };
    let ${!swing}: Option<u32> = if ${v}fights.swing_hit == 0 {
        None
    } else if ${!unit}.winding > 0 {
        Some(${v}fights.swing_hit - ${!unit}.winding.min(${v}fights.swing_hit))
    } else if ${!unit}.striking {
        Some(${v}fights.swing_hit + ${v}fights.cooldown - ${!unit}.cooldown.min(${v}fights.cooldown))
    } else {
        None
    }
    .filter(|ticks| *ticks < ${v}swing_len);
    ${!unit}.sheet = if ${!unit}.owner == MONSTERS {
        // a big hit (its UNIT_INFO windup): winding up (or about to, its
        // cooldown over), the blow for BIG_HIT_BLOW_TICKS after it lands
        // (its cooldown restarting), then recovering
        let ${v}info = &UNIT_INFO[${!unit}.kind as usize];
        let ${v}doing = if ${v}info.windup > 0 && ${!unit}.striking && ${!unit}.cooldown == 0 {
            2
        } else if ${v}info.windup > 0 && ${!unit}.striking && ${!unit}.cooldown + BIG_HIT_BLOW_TICKS > ${v}info.cooldown {
            3
        } else if ${v}info.windup > 0 && ${!unit}.striking {
            4
        } else if ${!swing}.is_some() {
            2
        } else if ${!unit}.striking {
            0
        } else {
            ${!unit}.running as usize
        };
        MONSTER_SHEET_FIRST[${!unit}.kind as usize - UnitKind::TorchGoblin as usize] + ${v}doing
    } else if ${!unit}.kind == UnitKind::Warrior && ${!swing}.is_some() {
        WARRIOR_ATTACK_SHEET
    } else if ${!unit}.kind == UnitKind::Warrior && ${!unit}.striking {
        20
    } else if ${!unit}.kind == UnitKind::Warrior {
        20 + ${!unit}.running as usize
    } else if ${!unit}.working {
        match ${!unit}.tool {
            Tool::Axe => 11,
            Tool::Knife => 12,
            Tool::Pickaxe => 13,
            _ => 2,
        }
    } else if ${!unit}.carrying {
        if ${!unit}.running { 17 + ${v}load } else { 14 + ${v}load }
    } else if ${v}tool > 0 {
        if ${!unit}.running { 6 + ${v}tool } else { 2 + ${v}tool }
    } else {
        ${!unit}.running as usize
    };

EOF
