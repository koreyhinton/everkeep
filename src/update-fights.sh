#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Units Buildings

cat << EOF

    // A sim step, each tick before update-units.sh: who fights whom, and
    // walking into reach. Everything is decided from where the units stood
    // at the start of the tick, unit by unit in order, so every player's sim
    // agrees. (strike.sh then deals the blows.)
    // - A lair is bothered when one of its monsters was hit, or one of the
    //   players' pawns or warriors is within ALERT_RADIUS of one of its
    //   monsters (half that walking under a Move order), or one of their
    //   buildings is (its footprint). Its monsters without a foe then each
    //   take the nearest pawn or warrior in MONSTER_SIGHT, or with none,
    //   the building that shot it, else the nearest building in
    //   MONSTER_SIGHT. Villagers are never fought. A monster fighting a
    //   building, or a unit out of its reach, turns on a pawn or warrior
    //   that hits it.
    // - A monster past LEASH from its post gives up and goes back, picking
    //   no fights on the way, but fighting back at a pawn or warrior that
    //   hits it from within its reach, for as long as it stays there. One
    //   with no foe left goes back too.
    // - A raider (raiding a player, from update-raids.sh) is always
    //   bothered, has no leash and never goes back. Its foes are the
    //   nearest pawn or warrior in MONSTER_SIGHT, else the building that
    //   shot it (whoever's), else its target's nearest building in
    //   MONSTER_SIGHT: it never seeks out the other player's buildings.
    //   Walled off from its foe (it's walked as near as it can, and it's
    //   still out of reach), it breaks through: the nearest building to it
    //   in MONSTER_SIGHT, whoever's, becomes its foe. With no foe it
    //   walks to its mark, the middle of its target's nearest house, else
    //   their nearest building; a target with no buildings left gives way
    //   to the other player, and with neither having any it goes to its
    //   post (where it came out) and stays.
    // - A warrior keeps its foe until it's dead or out of its owner's sight
    //   (no unit or building of theirs within SIGHT_RANGE of it, as the fog
    //   shows it, but from the sim's units and buildings).
    //   Not under a Move order (marching), one without a foe fights back
    //   when hit, or takes on a monster in its reach, or, under an
    //   attack-move order (heading), within ATTACK_MOVE_SIGHT. After each
    //   fight an attack-move goes on to its heading, and it's done there.
    // - With a foe in reach a unit stands and strikes (striking), facing
    //   it; out of reach it walks to it: a new path (at the next turn) once
    //   the foe has moved on from where it set out for, else straight on.
    //   A building is as far as the nearest point of its footprint.
    //   Mid-swing (strike.sh's winding: a big hit's windup, or any swing
    //   before it connects), it stands and keeps striking until the blow
    //   lands, whether its foe stays in reach or not; with no foe left it
    //   drops the swing.
    let ${v}snap: Vec<(u32, usize, UnitKind, Vec2, bool)> =
        ${!units}.iter().map(|unit| (unit.id, unit.owner, unit.kind, unit.pos, unit.marching)).collect();
    // each building's id, owner and footprint, in world space
    let ${v}sites: Vec<(u32, usize, Rect)> = ${!buildings}
        .iter()
        .map(|building| {
            let ${v}hitbox = building.hitbox;
            (building.id, building.owner, Rect::new(building.pos.x + ${v}hitbox.x, building.pos.y + ${v}hitbox.y, ${v}hitbox.w, ${v}hitbox.h))
        })
        .collect();
    // the point of a footprint nearest to a spot
    let ${v}nearest = |rect: &Rect, at: Vec2| at.clamp(vec2(rect.x, rect.y), vec2(rect.right(), rect.bottom()));
    // what raiders march on: each player's buildings' owner, whether it's
    // a house, and its footprint
    let ${v}marks: Vec<(usize, bool, Rect)> = ${!buildings}
        .iter()
        .map(|building| {
            let ${v}hitbox = building.hitbox;
            (building.owner, building.kind == BuildingKind::House, Rect::new(building.pos.x + ${v}hitbox.x, building.pos.y + ${v}hitbox.y, ${v}hitbox.w, ${v}hitbox.h))
        })
        .collect();
    let ${v}lairs = ${!units}.iter().filter(|unit| unit.owner == MONSTERS).map(|unit| unit.lair + 1).max().unwrap_or(0);
    let mut ${v}bothered = vec![false; ${v}lairs];
    for ${v}monster in ${!units}.iter().filter(|unit| unit.owner == MONSTERS) {
        let ${v}near = ${v}snap.iter().any(|(_, owner, kind, pos, marching)| {
            let ${v}alert = if *marching { ALERT_RADIUS / 2.0 } else { ALERT_RADIUS };
            *owner != MONSTERS
                && matches!(kind, UnitKind::Pawn | UnitKind::Warrior)
                && (*pos - ${v}monster.pos).length() < ${v}alert
        });
        let ${v}built_near = ${v}sites
            .iter()
            .any(|(_, owner, rect)| *owner != MONSTERS && (${v}nearest(rect, ${v}monster.pos) - ${v}monster.pos).length() < ALERT_RADIUS);
        if ${v}near || ${v}built_near || ${v}monster.hit_by.is_some() {
            ${v}bothered[${v}monster.lair] = true;
        }
    }
    for ${v}unit in ${!units}.iter_mut() {
        let ${v}info = &UNIT_INFO[${v}unit.kind as usize];
        let ${v}monster = ${v}unit.owner == MONSTERS;
        let ${v}raider = ${v}monster && ${v}unit.raiding.is_some();
        let ${v}warrior = ${v}unit.kind == UnitKind::Warrior && !${v}monster;
        let ${v}had_foe = ${v}unit.foe.is_some();
        // its foe, if it's still there and still worth fighting: a monster's
        // in its MONSTER_SIGHT, a warrior's in its owner's sight
        let ${v}keep = ${v}unit.foe.and_then(|id| ${v}snap.iter().find(|other| other.0 == id)).is_some_and(|other| {
            let ${v}seen = ${v}snap.iter().any(|mine| mine.1 == ${v}unit.owner && (mine.3 - other.3).length() <= SIGHT_RANGE)
                || ${v}sites.iter().any(|(_, owner, rect)| *owner == ${v}unit.owner && (${v}nearest(rect, other.3) - other.3).length() <= SIGHT_RANGE);
            if ${v}monster { (other.3 - ${v}unit.pos).length() <= MONSTER_SIGHT } else { ${v}seen }
        });
        // a monster's building foe, still standing and in sight; a raider
        // keeps one of its target's while it has a way there (a path, or one
        // coming), however far round it goes: dropped at MONSTER_SIGHT on a
        // path leading away from it (around a fence), it would turn back,
        // take it up again and turn away, stuck where the path crosses
        // MONSTER_SIGHT
        let ${v}on_way = !${v}unit.path.is_empty() || ${v}unit.repath;
        let ${v}keep_site = ${v}monster
            && ${v}unit.foe.and_then(|id| ${v}sites.iter().find(|site| site.0 == id)).is_some_and(|site| {
                (${v}nearest(&site.2, ${v}unit.pos) - ${v}unit.pos).length() <= MONSTER_SIGHT
                    || (${v}on_way && ${v}unit.raiding == Some(site.1))
            });
        if !(${v}keep || ${v}keep_site) || !(${v}monster || ${v}warrior) {
            ${v}unit.foe = None;
        }
        // a pawn or warrior that hits a monster fighting a building takes
        // the building's place
        let ${v}hitter = ${v}unit.hit_by.filter(|id| ${v}snap.iter().any(|other| other.0 == *id && other.1 != MONSTERS));
        if let (true, Some(${v}hitter)) = (${v}keep_site, ${v}hitter) {
            ${v}unit.foe = Some(${v}hitter);
            ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
        }
        // and a monster whose foe is out of its reach (say, somewhere it
        // can't get to) turns on the pawn or warrior hitting it
        let ${v}foe_far = ${v}unit
            .foe
            .and_then(|id| ${v}snap.iter().find(|other| other.0 == id))
            .is_some_and(|other| (other.3 - ${v}unit.pos).length() > ${v}info.reach);
        if let (true, true, Some(${v}hitter)) = (${v}monster, ${v}foe_far, ${v}hitter) {
            ${v}unit.foe = Some(${v}hitter);
            ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
        }
        if ${v}warrior && ${v}unit.marching && ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
            ${v}unit.marching = false;
        }
        if ${v}monster && ${v}unit.returning && (${v}unit.post - ${v}unit.pos).length() <= 2.0 * UNIT_RADIUS {
            ${v}unit.returning = false;
            ${v}unit.target = ${v}unit.pos;
            ${v}unit.path.clear();
        }
        let ${v}leashed = ${v}monster && !${v}raider && (${v}unit.post - ${v}unit.pos).length() > LEASH;
        // a raider goes only after its target's buildings
        let ${v}raided = ${v}unit.raiding;
        let ${v}fair = |owner: usize| owner != MONSTERS && ${v}raided.is_none_or(|target| owner == target);
        if ${v}monster && !${v}unit.returning && !${v}leashed && ${v}unit.foe.is_none() && (${v}raider || ${v}bothered[${v}unit.lair]) {
            let mut ${v}best = MONSTER_SIGHT;
            for (${v}id, ${v}owner, ${v}kind, ${v}pos, _) in ${v}snap.iter() {
                let ${v}dist = (*${v}pos - ${v}unit.pos).length();
                let ${v}prey = *${v}owner != MONSTERS && matches!(${v}kind, UnitKind::Pawn | UnitKind::Warrior);
                if ${v}prey && ${v}dist <= ${v}best {
                    ${v}best = ${v}dist;
                    ${v}unit.foe = Some(*${v}id);
                }
            }
            // no one to fight: the building that shot it, else the nearest
            let ${v}shooter = ${v}unit.hit_by.filter(|id| {
                ${v}sites.iter().any(|site| site.0 == *id && site.1 != MONSTERS && (${v}nearest(&site.2, ${v}unit.pos) - ${v}unit.pos).length() <= MONSTER_SIGHT)
            });
            let mut ${v}best = MONSTER_SIGHT;
            let mut ${v}near_site: Option<u32> = None;
            for (${v}id, ${v}owner, ${v}rect) in ${v}sites.iter() {
                let ${v}dist = (${v}nearest(${v}rect, ${v}unit.pos) - ${v}unit.pos).length();
                if ${v}fair(*${v}owner) && ${v}dist <= ${v}best {
                    ${v}best = ${v}dist;
                    ${v}near_site = Some(*${v}id);
                }
            }
            if let (None, Some(${v}site)) = (${v}unit.foe, ${v}shooter.or(${v}near_site)) {
                ${v}unit.foe = Some(${v}site);
                ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
            }
        }
        // a raider with no foe: on to its mark
        if ${v}raider && ${v}unit.foe.is_none() {
            let mut ${v}target = ${v}unit.raiding.unwrap_or(0);
            let ${v}other = 1 - ${v}target.min(1);
            if !${v}marks.iter().any(|mark| mark.0 == ${v}target) && ${v}marks.iter().any(|mark| mark.0 == ${v}other) {
                ${v}target = ${v}other;
            }
            ${v}unit.raiding = Some(${v}target);
            // the nearest house, else the nearest building (by distance to
            // its footprint, then order)
            let mut ${v}best = (true, f32::MAX);
            let mut ${v}mark = ${v}unit.post;
            for (${v}owner, ${v}house, ${v}rect) in ${v}marks.iter() {
                let ${v}key = (!*${v}house, (${v}nearest(${v}rect, ${v}unit.pos) - ${v}unit.pos).length());
                if *${v}owner == ${v}target && (${v}key.0 < ${v}best.0 || (${v}key.0 == ${v}best.0 && ${v}key.1 < ${v}best.1)) {
                    ${v}best = ${v}key;
                    ${v}mark = ${v}rect.center();
                }
            }
            if (${v}mark - ${v}unit.chase_at).length() > UNIT_RADIUS {
                ${v}unit.target = ${v}mark;
                ${v}unit.chase_at = ${v}mark;
                ${v}unit.path.clear();
                ${v}unit.repath = true;
            }
        }
        let ${v}homeless = ${v}monster && !${v}raider && ${v}unit.foe.is_none() && (${v}unit.post - ${v}unit.pos).length() > 2.0 * UNIT_RADIUS;
        if ${v}monster && !${v}unit.returning && (${v}leashed || (${v}homeless && ${v}had_foe)) {
            ${v}unit.foe = None;
            ${v}unit.returning = true;
            ${v}unit.target = ${v}unit.post;
            ${v}unit.chase_at = ${v}unit.post;
            ${v}unit.path.clear();
            ${v}unit.repath = true;
        }
        // on its way home a monster still fights back: a pawn or warrior
        // hitting it from within its reach is its foe while it stays in
        // reach (it stands and strikes), then it goes on home
        if ${v}monster && ${v}unit.returning {
            let ${v}in_reach = |id: u32| ${v}snap.iter().any(|other| other.0 == id && (other.3 - ${v}unit.pos).length() <= ${v}info.reach);
            if let Some(${v}back) = ${v}hitter.filter(|id| ${v}in_reach(*id)) {
                ${v}unit.foe = Some(${v}back);
            }
            if !${v}unit.foe.is_some_and(|id| ${v}in_reach(id)) {
                ${v}unit.foe = None;
                if (${v}unit.target - ${v}unit.post).length() > 1.0 {
                    ${v}unit.target = ${v}unit.post;
                    ${v}unit.chase_at = ${v}unit.post;
                    ${v}unit.path.clear();
                    ${v}unit.repath = true;
                }
            }
        }
        if ${v}warrior && !${v}unit.marching && ${v}unit.foe.is_none() {
            let ${v}hitter = ${v}unit.hit_by.filter(|id| ${v}snap.iter().any(|other| other.0 == *id && other.1 == MONSTERS));
            let mut ${v}best = if ${v}unit.heading.is_some() { ATTACK_MOVE_SIGHT } else { ${v}info.reach };
            let mut ${v}near: Option<u32> = None;
            for (${v}id, ${v}owner, _, ${v}pos, _) in ${v}snap.iter() {
                let ${v}dist = (*${v}pos - ${v}unit.pos).length();
                if *${v}owner == MONSTERS && ${v}dist <= ${v}best {
                    ${v}best = ${v}dist;
                    ${v}near = Some(*${v}id);
                }
            }
            ${v}unit.foe = ${v}hitter.or(${v}near);
            if ${v}unit.foe.is_some() {
                ${v}unit.builds = None;
                ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
            }
        }
        if let Some(${v}heading) = ${v}unit.heading.filter(|_| ${v}warrior && ${v}unit.foe.is_none()) {
            if ${v}had_foe {
                ${v}unit.target = ${v}heading;
                ${v}unit.path.clear();
                ${v}unit.repath = true;
            } else if ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
                ${v}unit.heading = None;
            }
        }
        // into reach, or striking
        ${v}unit.striking = false;
        let ${v}foe_at = ${v}unit.foe.and_then(|id| {
            ${v}snap
                .iter()
                .find(|other| other.0 == id)
                .map(|other| other.3)
                .or_else(|| ${v}sites.iter().find(|site| site.0 == id).map(|site| ${v}nearest(&site.2, ${v}unit.pos)))
        });
        // mid-swing (strike.sh's winding: a big hit's windup, or any swing
        // before it connects), it's committed: it stands and swings where it
        // is, its foe in reach or not. With no foe (gone, or given up going
        // home) the swing is dropped.
        if ${v}unit.foe.is_none() {
            ${v}unit.winding = 0;
        }
        let ${v}committed = ${v}unit.winding > 0;
        if ${v}committed {
            ${v}unit.striking = true;
            ${v}unit.target = ${v}unit.pos;
            ${v}unit.path.clear();
        }
        if let Some(${v}foe_pos) = ${v}foe_at.filter(|_| !${v}committed) {
            if (${v}foe_pos - ${v}unit.pos).length() <= ${v}info.reach {
                ${v}unit.striking = true;
                ${v}unit.target = ${v}unit.pos;
                ${v}unit.path.clear();
                ${v}unit.flip = ${v}foe_pos.x < ${v}unit.pos.x;
            } else if (${v}foe_pos - ${v}unit.chase_at).length() > UNIT_RADIUS {
                ${v}unit.target = ${v}foe_pos;
                ${v}unit.chase_at = ${v}foe_pos;
                ${v}unit.path.clear();
                ${v}unit.repath = true;
            } else if ${v}unit.path.is_empty() && (${v}unit.target - ${v}unit.pos).length() < 1.0 {
                ${v}unit.target = ${v}foe_pos;
                // as near as it can get, and still out of reach: a raider
                // is walled off, and breaks through the nearest building
                if ${v}raider {
                    let mut ${v}wall_gap = MONSTER_SIGHT;
                    let mut ${v}wall: Option<u32> = None;
                    for (${v}id, _, ${v}rect) in ${v}sites.iter() {
                        let ${v}gap = (${v}nearest(${v}rect, ${v}unit.pos) - ${v}unit.pos).length();
                        if ${v}gap <= ${v}wall_gap {
                            ${v}wall_gap = ${v}gap;
                            ${v}wall = Some(*${v}id);
                        }
                    }
                    if ${v}wall.is_some() && ${v}wall != ${v}unit.foe {
                        ${v}unit.foe = ${v}wall;
                        ${v}unit.chase_at = vec2(f32::MAX, f32::MAX);
                    }
                }
            }
        }
        ${v}unit.hit_by = None;
    }

EOF
