#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} World Checksum

cat << EOF

    // FNV-1a hash of the sim state (not selection or view). Every player's
    // should match on the same turn; if they differ, the game has desynced.
    // Checksum is a u32 the caller declares.
    ${!checksum} = 0x811c9dc5;
    let mut ${v}words: Vec<u32> = vec![
        ${!world}.gold[0],
        ${!world}.gold[1],
        ${!world}.next_id,
        ${!world}.objectives[0],
        ${!world}.objectives[1],
        ${!world}.rng as u32,
        (${!world}.rng >> 32) as u32,
        ${!world}.start[0].x.to_bits(),
        ${!world}.start[0].y.to_bits(),
        ${!world}.start[1].x.to_bits(),
        ${!world}.start[1].y.to_bits(),
        ${!world}.monsters_killed[0],
        ${!world}.monsters_killed[1],
        ${!world}.ticks,
        ${!world}.greed[0],
        ${!world}.greed[1],
        ${!world}.out[0].unwrap_or(u32::MAX),
        ${!world}.out[1].unwrap_or(u32::MAX),
        ${!world}.had_hall[0] as u32,
        ${!world}.had_hall[1] as u32,
    ];
    for ${v}raid in ${!world}.raided.iter() {
        ${v}words.extend([${v}raid.night as u32, ${v}raid.row as u32, ${v}raid.tick, ${v}raid.target as u32]);
    }
    for ${v}unit in ${!world}.units.iter() {
        ${v}words.extend([
            ${v}unit.id,
            ${v}unit.owner as u32,
            ${v}unit.pos.x.to_bits(),
            ${v}unit.pos.y.to_bits(),
            ${v}unit.target.x.to_bits(),
            ${v}unit.target.y.to_bits(),
            ${v}unit.path.len() as u32,
            ${v}unit.builds.map_or(u32::MAX, |id| id),
            ${v}unit.kind as u32,
            ${v}unit.tool as u32,
            ${v}unit.home.map_or(u32::MAX, |id| id),
            ${v}unit.chore as u32,
            ${v}unit.timer,
            ${v}unit.carrying as u32,
            ${v}unit.tribute,
            ${v}unit.speed.to_bits(),
            ${v}unit.wounds,
            ${v}unit.foe.map_or(u32::MAX, |id| id),
            ${v}unit.cooldown,
            ${v}unit.striking as u32,
            ${v}unit.chase_at.x.to_bits(),
            ${v}unit.chase_at.y.to_bits(),
            ${v}unit.hit_by.map_or(u32::MAX, |id| id),
            ${v}unit.marching as u32,
            ${v}unit.lair as u32,
            ${v}unit.post.x.to_bits(),
            ${v}unit.post.y.to_bits(),
            ${v}unit.returning as u32,
            ${v}unit.heading.is_some() as u32,
            ${v}unit.heading.unwrap_or_default().x.to_bits(),
            ${v}unit.heading.unwrap_or_default().y.to_bits(),
            ${v}unit.raiding.map_or(u32::MAX, |target| target as u32),
            ${v}unit.winding,
            ${v}unit.boss as u32,
        ]);
        for ${v}point in ${v}unit.path.iter() {
            ${v}words.extend([${v}point.x.to_bits(), ${v}point.y.to_bits()]);
        }
    }
    for ${v}building in ${!world}.buildings.iter() {
        ${v}words.extend([
            ${v}building.id,
            ${v}building.owner as u32,
            ${v}building.pos.x.to_bits(),
            ${v}building.pos.y.to_bits(),
            ${v}building.built,
            ${v}building.training,
            ${v}building.level as u32,
            ${v}building.upgrading,
            ${v}building.variant as u32,
            ${v}building.selling,
            ${v}building.sell_total,
            ${v}building.reload,
            ${v}building.aim.map_or(u32::MAX, |id| id),
            ${v}building.wounds,
        ]);
    }
    for ${v}prop in ${!world}.props.iter() {
        ${v}words.extend([
            ${v}prop.kind as u32,
            ${v}prop.pos.x.to_bits(),
            ${v}prop.pos.y.to_bits(),
            ${v}prop.house,
            ${v}prop.variant as u32,
            ${v}prop.away,
        ]);
    }
    for ${v}shot in ${!world}.projectiles.iter() {
        ${v}words.extend([
            ${v}shot.kind as u32,
            ${v}shot.owner as u32,
            ${v}shot.shooter,
            ${v}shot.target,
            ${v}shot.pos.x.to_bits(),
            ${v}shot.pos.y.to_bits(),
            ${v}shot.to.x.to_bits(),
            ${v}shot.to.y.to_bits(),
            ${v}shot.damage,
            ${v}shot.splash.to_bits(),
        ]);
    }
    for ${v}ruin in ${!world}.ruins.iter() {
        ${v}words.extend([${v}ruin.owner as u32, ${v}ruin.pos.x.to_bits(), ${v}ruin.pos.y.to_bits(), ${v}ruin.ticks]);
    }
    for ${v}blast in ${!world}.blasts.iter() {
        ${v}words.extend([${v}blast.kind as u32, ${v}blast.pos.x.to_bits(), ${v}blast.pos.y.to_bits(), ${v}blast.ticks]);
    }
    for ${v}word in ${v}words {
        for ${v}byte in ${v}word.to_le_bytes() {
            ${!checksum} = (${!checksum} ^ ${v}byte as u32).wrapping_mul(0x01000193);
        }
    }

EOF
