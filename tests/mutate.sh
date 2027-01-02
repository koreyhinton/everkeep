#!/bin/bash

# Mutation tests: checks that the tests fail when the game is broken or
# missing, not just that they pass when it works.
#
# Each mutant is a copy of the repo's scripts with one sed edit to one or
# more files, then the tests are generated and run against that copy:
#   missing   the whole snippet prints nothing, as before it was written (the
#             test-first state). Killed by any failure, a compile error too.
#   bug       one behavior broken. It must still compile, and killed only by
#             a failing test (a compile error is BROKEN: fix the sed).
# A mutant survives (bad) when every test passes. Exits 1 unless every mutant
# is killed.
#
# This lives in tests/ because tests/multiplayer.test.sh greps the repo root
# and src/ for its websocket variable, which the sed below names.
#
# Mutants are built in target/mutants/crate, a copy of the crate that is kept
# between runs so cargo only recompiles test files a mutant changed. It
# shares the repo's target directory, so the dependencies aren't built twice,
# under its own package name (everkeep-mutant) so it never touches the real
# crate's test binaries.
#
# Usage: tests/mutate.sh [--changed[=<ref>]] [--name <pattern>] [--list]
#                       [--shard <k>/<n>]
#   (no options)      every mutant. CI runs this split into shards.
#   --changed[=<ref>] only the mutants your changes against <ref> (default
#                     main, committed or not, new files too) can affect: those
#                     on a changed src/ file, those on a snippet a changed
#                     test file inlines, and those added or edited in this
#                     file. A quick local check; run the full suite before a PR.
#   --name <pattern>  only the mutants whose name matches the pattern (an
#                     extended regex, any case).
#   --list            print the mutants the other options pick, and stop.
#   --shard <k>/<n>   only every n-th mutant, starting at mutant k (from 0),
#                     so n runs side by side (CI's jobs) cover every mutant
#                     once.

if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    echo "Error, script must not be sourced. Run it without sourcing it" >&2
    return 1
fi

RN_CHANGED=""
RN_NAME=""
RN_LIST=0
RN_SHARD=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --changed) RN_CHANGED="main" ;;
        --changed=*) RN_CHANGED="${1#--changed=}" ;;
        --name)
            [[ $# -ge 2 ]] || { echo "--name needs a pattern" >&2; exit 2; }
            RN_NAME="$2"
            shift
            ;;
        --name=*) RN_NAME="${1#--name=}" ;;
        --list) RN_LIST=1 ;;
        --shard)
            [[ $# -ge 2 ]] || { echo "--shard needs a value" >&2; exit 2; }
            RN_SHARD="$2"
            shift
            ;;
        --shard=*) RN_SHARD="${1#--shard=}" ;;
        -h | --help)
            sed -n '/^# Usage:/,/^#                     once\./p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $1 (see --help)" >&2
            exit 2
            ;;
    esac
    shift
done

if [[ -n "${RN_SHARD}" ]] && ! [[ "${RN_SHARD}" =~ ^([0-9]+)/([1-9][0-9]*)$ && ${BASH_REMATCH[1]} -lt ${BASH_REMATCH[2]} ]]; then
    echo "--shard needs <k>/<n> with 0 <= k < n, such as 0/4: ${RN_SHARD}" >&2
    exit 2
fi

RN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${RN_DIR}" || exit 1
. ./orc-env.sh

RN_CRATE="${RN_DIR}/target/mutants/crate"
RN_LOGS="$(mktemp -d)"
trap 'rm -rf "${RN_LOGS}"' EXIT
export CARGO_TARGET_DIR="${RN_DIR}/target"

# mutants: a kind (missing or bug), a name, the files to edit (relative to
# the repo, space-separated), and the sed script to apply to each
MT_KINDS=()
MT_NAMES=()
MT_FILES=()
MT_SEDS=()
MT_TESTS=()
mutant() { MT_KINDS+=("$1"); MT_NAMES+=("$2"); MT_FILES+=("$3"); MT_SEDS+=("$4"); MT_TESTS+=("${5:-}"); }

# Which tests run against a mutant. Running every test against every mutant
# is slow (most of it rts_flow's full flow test), so a mutant runs only the
# test binaries for the files it edits (tests_for below), the smallest ones
# that cover them, and skips RN_SLOW. A mutant's optional 5th argument
# names its test binaries instead, or "all": every test binary, slow tests
# included. Those are the integration mutants, caught by the flow tests that
# play many features together.
# (--skip matches by substring, so the_maps_rival_script_plays_out skips its
# _from_every_start too.)
RN_SLOW=(build_a_hall_train_a_pawn_and_move_both_to_a_scrolled_view the_maps_rival_script_plays_out balance_)

# tests_for <file>: the test binaries (tests/<name>.rs) that cover a file
tests_for() {
    case "$1" in
        src/apply-command.sh | src/update-buildings.sh | src/world-reset.sh | \
            src/world-checksum.sh | src/apply-path.sh | src/leave-blocked.sh | src/net-recv.sh | \
            src/net-turn-msg.sh) echo lockstep ;;
        src/update-villagers.sh) echo lockstep village ;;
        src/neighbor-houses.sh) echo village hud ;;
        src/can-place.sh) echo lockstep plots ;;
        src/house-plots.sh | src/snap-plot.sh) echo plots ;;
        src/anim-pace.sh | src/watch-tribute.sh | src/draw-tribute.sh) echo tribute ;;
        src/draw-placement.sh) echo plots rts_flow ;;
        src/rival-orders.sh | src/update-defeat.sh) echo lockstep defeat ;;
        src/save-game.sh | src/read-save.sh | src/apply-save.sh) echo lockstep ;;
        src/read-map.sh | src/agree-map.sh) echo maps ;;
        src/map-hash.sh) echo maps lockstep ;;
        maps/*.ron) echo maps lockstep ;;
        src/pause-buttons.sh | src/pause-button.sh | src/update-pause.sh | src/draw-net-status.sh) echo join ;;
        src/solo-switch.sh | src/draw-fallen.sh) echo defeat ;;
        src/separate-units.sh | src/block-enemies.sh) echo units ;;
        src/update-objectives.sh) echo lockstep boss ;;
        src/update-raids.sh) echo raids boss ;;
        src/which-night.sh) echo nights raids boss ;;
        src/boss-watch.sh | src/draw-boss.sh) echo boss ;;
        src/draw-raid-warning.sh) echo boss rts_flow ;;
        src/night-state.sh | src/draw-night.sh | src/music-mix.sh) echo nights ;;
        src/update-units.sh) echo lockstep units ;;
        src/count-stats.sh | src/update-stats.sh) echo stats ;;
        src/draw-stats.sh) echo stats phone ;;
        src/draw-objectives.sh) echo rts_flow phone ;;
        src/hud-layout.sh) echo rts_flow phone join ;;
        src/update-unit-frame.sh | src/unit-sheet.sh | src/swing-frame.sh | src/watch-deaths.sh | src/draw-projectiles.sh | src/draw-damage.sh | \
            src/draw-boss-death.sh) echo draw_unit ;;
        src/update-orders.sh | src/placing-scroll.sh) echo rts_flow ;;
        src/draw-world.sh) echo draw_unit drag_select rts_flow ;;
        src/update-select.sh) echo drag_select rts_flow ;;
        src/update-hud.sh) echo hud ;;
        src/key-scroll.sh) echo scroll ;;
        src/watch-attacks.sh | src/draw-attack-warning.sh | src/horn-wav.sh) echo alerts ;;
        src/hud-buttons.sh | src/draw-hud.sh) echo hud phone ;;
        src/draw-preamble.sh) echo preamble ;;
        src/update-fights.sh | src/strike.sh) echo combat boss ;;
        src/shoot.sh | src/fly.sh) echo combat ;;
        src/mp-menu-buttons.sh | src/map-buttons.sh | src/code-buttons.sh | src/notice-buttons.sh | src/press-button.sh | \
            src/update-code.sh | src/match-url.sh | src/join-reply.sh | src/draw-menu-buttons.sh | \
            src/draw-code.sh | src/draw-notice.sh | src/outcome.sh | src/end-buttons.sh | \
            src/draw-outcome.sh) echo join ;;
        orc-env.sh | build-web.sh | src/main.sh) echo multiplayer ;;
        *) echo rts_flow ;;
    esac
}

# ---- not implemented: each snippet the integration tests inline ----
for snippet in hud-layout update-hud update-placement update-select update-orders \
    apply-command update-units update-scroll draw-world draw-placement draw-minimap \
    draw-hud update-unit-frame world-reset world-checksum net-recv net-turn-msg \
    update-objectives draw-objectives draw-drag-box update-minimap-view apply-path \
    update-fog draw-fog update-quests update-buildings hud-buttons draw-preamble update-villagers \
    can-place unit-sheet rival-orders count-stats update-stats draw-stats separate-units \
    block-enemies mp-menu-buttons code-buttons notice-buttons press-button update-code match-url \
    join-reply draw-menu-buttons draw-code draw-notice update-fights strike outcome end-buttons \
    draw-outcome placing-scroll shoot fly draw-projectiles draw-damage leave-blocked update-raids draw-raid-warning \
    night-state draw-night music-mix update-defeat solo-switch draw-fallen boss-watch draw-boss draw-boss-death \
    map-buttons key-scroll watch-attacks draw-attack-warning horn-wav which-night neighbor-houses house-plots \
    snap-plot anim-pace watch-tribute draw-tribute swing-frame watch-deaths save-game read-save \
    apply-save pause-buttons pause-button update-pause read-map map-hash agree-map; do
    mutant missing "${snippet}.sh not written" "src/${snippet}.sh" '/^cat << EOF$/,/^EOF$/d'
done
mutant missing "winters-edge.ron not written" maps/winters-edge.ron '1,$d' preamble
mutant missing "outer-gates.ron not written" maps/outer-gates.ron '1,$d' maps
mutant missing "orc websockets not wired in" "orc-env.sh build-web.sh src/main.sh" '/ORC_WS/d'

# ---- defeat (update-defeat.sh, the rival's guard, playing on alone) ----
mutant bug "a finished hall isn't counted as had" src/update-defeat.sh \
    's/\${!had_hall}\[\${v}player\] = true;/${!had_hall}[${v}player] = false;/'
mutant bug "a hall going up counts as had" src/update-defeat.sh \
    '/&& building.built >= BUILDING_INFO\[building.kind as usize\].build_ticks$/d'
mutant bug "a hall going up doesn't keep you in" src/update-defeat.sh \
    's/building.owner == \${v}player && building.kind == BuildingKind::MainHall);/building.owner == ${v}player \&\& building.kind == BuildingKind::MainHall \&\& building.built > 0);/'
mutant bug "losing the last hall isn't defeat" src/update-defeat.sh \
    's/(\${!had_hall}\[\${v}player\] && !\${v}hall) || //'
mutant bug "nothing left isn't defeat" src/update-defeat.sh \
    's/ || !\${v}anything)/)/'
mutant bug "units left don't keep you in" src/update-defeat.sh \
    's/let \${v}anything = \${!units}.iter().any(|unit| unit.owner == \${v}player)$/let ${v}anything = false/'
mutant bug "buildings left don't keep you in" src/update-defeat.sh \
    's/^            || \${!buildings}.iter().any(|building| building.owner == \${v}player);/            ;/'
mutant bug "a player goes out again every tick" src/update-defeat.sh \
    's/let \${v}falls = \${!out}\[\${v}player\].is_none() && /let ${v}falls = /'
mutant bug "going out forgets when" src/update-defeat.sh \
    's/Some(\${!ticks})/Some(0)/'
mutant bug "an out player's buildings don't fall" src/update-defeat.sh \
    's/\${v}building.wounds = BUILDING_INFO\[\${v}building.kind as usize\].max_hp;/${v}building.wounds = 0;/'
mutant bug "every player's buildings fall" src/update-defeat.sh \
    's/.iter_mut().filter(|building| building.owner == \${v}player)/.iter_mut()/'
mutant bug "an out player's warriors stay" src/update-defeat.sh \
    's/unit.owner != \${v}player || (unit.kind == UnitKind::Villager && unit.home.is_some())/unit.owner != ${v}player || unit.kind != UnitKind::Pawn/'
mutant bug "the fall takes the other player's units" src/update-defeat.sh \
    's/unit.owner != \${v}player || (/unit.owner == MONSTERS || (/'
mutant bug "a homeless villager outlives the fall" src/update-defeat.sh \
    's/ && unit.home.is_some()))/))/'
mutant bug "an out rival keeps playing its script" src/rival-orders.sh \
    's/\${v}step.filter(|step| \${v}playing && /${v}step.filter(|step| /'
mutant bug "an out rival still guards" src/rival-orders.sh \
    's/    if \${v}playing && \${!buildings}/    if ${!buildings}/'
mutant bug "the rival guards with no buildings" src/rival-orders.sh \
    's/if \${v}playing && \${!buildings}.iter().any(|building| building.owner == \${!player}) {/if ${v}playing {/'
mutant bug "the rival sets on monsters anywhere" src/rival-orders.sh \
    's/.filter(|(_, dist)| \*dist <= RIVAL_GUARD_RADIUS)//'
mutant bug "the rival sets on the farthest monster" src/rival-orders.sh \
    's/.min_by(|a, b| a.1.total_cmp(&b.1))/.max_by(|a, b| a.1.total_cmp(\&b.1))/'
mutant bug "the rival's guard reaches from its buildings' middles" src/rival-orders.sh \
    's/monster.pos.x.clamp(rect.x, rect.right()), monster.pos.y.clamp(rect.y, rect.bottom())/rect.center().x, rect.center().y/'
mutant bug "the rival orders a fighting warrior again" src/rival-orders.sh \
    's/unit.kind == UnitKind::Warrior && unit.foe.is_none()/unit.kind == UnitKind::Warrior/'
mutant bug "the rival sends its pawns to fight" src/rival-orders.sh \
    's/unit.owner == \${!player} && unit.kind == UnitKind::Warrior && unit.foe/unit.owner == ${!player} \&\& unit.kind != UnitKind::Villager \&\& unit.foe/'
mutant bug "the rival's warriors never go back" src/rival-orders.sh \
    '/\${!orders}.push(Command::Move { units: \${v}ids, x: \${v}home.x as i32, y: \${v}home.y as i32 });/d'
mutant bug "the rival orders a warrior going back again" src/rival-orders.sh \
    's/(unit.target - \${v}home).length() > RIVAL_GUARD_SLACK/true/'
mutant bug "the survivor keeps sending turns" src/solo-switch.sh \
    's/let \${!sending} = \${!online} && !\${v}alone;/let ${!sending} = ${!online};/'
mutant bug "the survivor leaves before its turns are back" src/solo-switch.sh \
    's/(\${!turn} >= \${!next_send} || \${!closed})/true/'
mutant bug "the survivor waits for the match to close" src/solo-switch.sh \
    's/\${!turn} >= \${!next_send} || //'
mutant bug "an out player plays on alone too" src/solo-switch.sh \
    's/ && !\${v}me_out;/;/'
mutant bug "a close ends an out player's Defeat screen" src/solo-switch.sh \
    's/let \${!keep_on} = \${!closed} && (\${v}alone || \${v}me_out);/let ${!keep_on} = ${!closed} \&\& ${v}alone;/'
mutant bug "every close keeps the game on" src/solo-switch.sh \
    's/let \${!keep_on} = \${!closed} && /let ${!keep_on} = /'
mutant bug "an offline game goes solo" src/solo-switch.sh \
    's/let \${v}alone = \${!online} && /let ${v}alone = /'
mutant bug "the fallen banner never goes" src/draw-fallen.sh \
    's/\${!ticks}.saturating_sub(tick) < FALLEN_BANNER_TICKS/true/'
mutant bug "the fallen banner shows with both out" src/draw-fallen.sh \
    's/if \${v}fresh && \${!out}\[\${!me}\].is_none() {/if ${v}fresh {/'
mutant bug "the fallen banner is for your own fall" src/draw-fallen.sh \
    's/let \${v}fell = \${!out}\[1 - \${!me}\];/let ${v}fell = ${!out}[${!me}];/'
mutant bug "player 0 out isn't in the checksum" src/world-checksum.sh \
    '/\${!world}.out\[0\].unwrap_or(u32::MAX),/d'
mutant bug "player 1 out isn't in the checksum" src/world-checksum.sh \
    '/\${!world}.out\[1\].unwrap_or(u32::MAX),/d'
mutant bug "player 0's had hall isn't in the checksum" src/world-checksum.sh \
    '/\${!world}.had_hall\[0\] as u32,/d'
mutant bug "player 1's had hall isn't in the checksum" src/world-checksum.sh \
    '/\${!world}.had_hall\[1\] as u32,/d'
mutant bug "a new game keeps who's out" src/world-reset.sh \
    '/\${!world}.out = \[None; 2\];/d'
mutant bug "a new game keeps who's had a hall" src/world-reset.sh \
    '/\${!world}.had_hall = \[false; 2\];/d'

# ---- the keys pan the view (key-scroll.sh) ----
mutant bug "the left arrow doesn't pan" src/key-scroll.sh \
    's/\[KeyCode::Left, KeyCode::A\]/[KeyCode::A, KeyCode::A]/'
mutant bug "A doesn't pan" src/key-scroll.sh \
    's/\[KeyCode::Left, KeyCode::A\]/[KeyCode::Left, KeyCode::Left]/'
mutant bug "D doesn't pan" src/key-scroll.sh \
    's/\[KeyCode::Right, KeyCode::D\]/[KeyCode::Right, KeyCode::Right]/'
mutant bug "W doesn't pan" src/key-scroll.sh \
    's/\[KeyCode::Up, KeyCode::W\]/[KeyCode::Up, KeyCode::Up]/'
mutant bug "S doesn't pan" src/key-scroll.sh \
    's/\[KeyCode::Down, KeyCode::S\]/[KeyCode::Down, KeyCode::Down]/'
mutant bug "the right pan goes left" src/key-scroll.sh \
    '/\[KeyCode::Right, KeyCode::D\]/{n;s/+= 1.0/-= 1.0/}'
mutant bug "the down pan goes up" src/key-scroll.sh \
    '/\[KeyCode::Down, KeyCode::S\]/{n;s/+= 1.0/-= 1.0/}'
mutant bug "two keys pan only one way" src/key-scroll.sh \
    's/    if \${v}held(\[KeyCode::Up, KeyCode::W\]) {/    if ${v}pan.x == 0.0 \&\& ${v}held([KeyCode::Up, KeyCode::W]) {/'
mutant bug "the keys pan at the wrong speed" src/key-scroll.sh \
    's/\* KEY_SCROLL \* /* KEY_SCROLL * 0.5 * /'
mutant bug "a key pan doesn't say it's panning" src/key-scroll.sh \
    's/\${!panning} = \${v}pan != Vec2::ZERO;/${!panning} = false;/'
mutant bug "it's panning with no key held" src/key-scroll.sh \
    's/\${!panning} = \${v}pan != Vec2::ZERO;/${!panning} = true;/'

# ---- a raider on its way keeps its building foe ----
mutant bug "a raider drops its target's building at its sight on the way" src/update-fights.sh \
    's/|| (\${v}on_way \&\& \${v}unit.raiding == Some(site.1))/|| false/'
mutant bug "a raider keeps any building on its way" src/update-fights.sh \
    's/|| (\${v}on_way \&\& \${v}unit.raiding == Some(site.1))/|| ${v}on_way/'
mutant bug "a raider keeps its target's building with no way there" src/update-fights.sh \
    's/let \${v}on_way = !\${v}unit.path.is_empty() || \${v}unit.repath;/let ${v}on_way = true;/'
mutant bug "a raider's coming path doesn't count" src/update-fights.sh \
    's/let \${v}on_way = !\${v}unit.path.is_empty() || \${v}unit.repath;/let ${v}on_way = !${v}unit.path.is_empty();/'

# ---- builders line up on their side of the site ----
mutant bug "builders always line up below" src/apply-command.sh \
    's/if \${v}other.0 > \${v}side.0 {/if false {/'
mutant bug "builders line up on the far side" src/apply-command.sh \
    's/if \${v}other.0 > \${v}side.0 {/if ${v}other.0 < ${v}side.0 {/'
mutant bug "builders above line up inside the site" src/apply-command.sh \
    's/vec2(1.0, 0.0), vec2(0.0, -1.0)),/vec2(1.0, 0.0), vec2(0.0, 1.0)),/'
mutant bug "builders go by the first one, not their middle" src/apply-command.sh \
    's/\${v}feet.iter().copied().sum::<Vec2>() \/ \${v}feet.len().max(1) as f32/${v}feet.first().copied().unwrap_or_default()/'
mutant bug "builders line up in a column" src/apply-command.sh \
    's/+ \${v}along \* ((\${v}i % 3) as f32 - 1.0) \* MOVE_SPACING/+ ${v}along * -MOVE_SPACING/'

# ---- being attacked: the minimap's pings, the banner and the horn ----
mutant bug "the horn sounds with no hit" src/watch-attacks.sh \
    's/\${!horn} = false;/${!horn} = true;/'
mutant bug "a hit isn't seen" src/watch-attacks.sh \
    's/\${v}wounds > before/${v}wounds > before + 1000/'
mutant bug "mending counts as a hit" src/watch-attacks.sh \
    's/\${v}wounds > before/${v}wounds != before/'
mutant bug "one first seen hurt counts as hit" src/watch-attacks.sh \
    's/\${v}before.is_some_and(|before| \${v}wounds > before)/${v}before.is_none_or(|before| ${v}wounds > before)/'
mutant bug "the other player's units count" src/watch-attacks.sh \
    's/\.filter(|unit| unit.owner == \${!me})/.filter(|_| true)/'
mutant bug "the other player's buildings count" src/watch-attacks.sh \
    's/filter(|building| building.owner == \${!me})/filter(|_| true)/'
mutant bug "the wounds aren't remembered" src/watch-attacks.sh \
    '/\${!seen_wounds} = \${v}seen;/d'
mutant bug "near hits don't share a ping" src/watch-attacks.sh \
    's/<= ATTACK_MERGE/< 0.0/'
mutant bug "a hit doesn't renew its ping" src/watch-attacks.sh \
    's/Some(\${v}ping) => \${v}ping.1 = \${!ticks},/Some(_) => (),/'
mutant bug "pings never fade" src/watch-attacks.sh \
    '/\${!attacks}.retain/d'
mutant bug "a ping fades early" src/watch-attacks.sh \
    's/< ATTACK_PING_TICKS)/< ATTACK_PING_TICKS - 1)/'
mutant bug "the horn sounds on every hit" src/watch-attacks.sh \
    '/\${!attack_last} = Some(\${!ticks});/d'
mutant bug "the horn sounds before the quiet spell is over" src/watch-attacks.sh \
    's/>= ATTACK_QUIET_TICKS/>= ATTACK_QUIET_TICKS \/ 2/'
mutant bug "the alarm isn't set" src/watch-attacks.sh \
    '/\${!attack_alarm} = Some(\${!ticks});/d'
mutant bug "the banner outlasts its time" src/draw-attack-warning.sh \
    's/< ATTACK_BANNER_TICKS/<= ATTACK_BANNER_TICKS/'
mutant bug "the banner says nothing" src/draw-attack-warning.sh \
    's/"Your village is under attack!"/""/'
mutant bug "the horn is nearly silent" src/horn-wav.sh \
    's/\* 0.7 \* i16::MAX/* 0.1 * i16::MAX/'
mutant bug "the horn clips" src/horn-wav.sh \
    's/\* 0.7 \* i16::MAX/* 1.5 * i16::MAX/'
mutant bug "the horn's RIFF size is wrong" src/horn-wav.sh \
    's/(36 + \${v}data)/(44 + ${v}data)/'
mutant bug "the horn isn't mono" src/horn-wav.sh \
    's/1u16.to_le_bytes()); \/\/ mono/2u16.to_le_bytes()); \/\/ mono/'
mutant bug "the minimap doesn't ping attacks" src/draw-minimap.sh \
    '/draw_circle(\${v}spot.x, \${v}spot.y, 2.5/d'

# ---- tuning (the fights, and the stuck Troll) ----
mutant bug "a monster ignores its hitter while its foe is out of reach" src/update-fights.sh \
    's/= (\${v}monster, \${v}foe_far, \${v}hitter)/= (false, ${v}foe_far, ${v}hitter)/'
mutant bug "a monster turns on its hitter with its foe in reach" src/update-fights.sh \
    's/\.is_some_and(|other| (other\.3 - \${v}unit\.pos)\.length() > \${v}info\.reach);/.is_some_and(|other| (other.3 - ${v}unit.pos).length() >= 0.0);/'
mutant bug "a monster turns on a monster's hit" src/update-fights.sh \
    's/let \${v}hitter = \${v}unit.hit_by.filter(|id| \${v}snap.iter().any(|other| other.0 == \*id \&\& other.1 != MONSTERS));/let ${v}hitter = ${v}unit.hit_by;/'
mutant bug "a monster going home never fights back" src/update-fights.sh \
    's/if \${v}monster \&\& \${v}unit.returning {/if false \&\& ${v}unit.returning {/'
mutant bug "a monster going home fights back out of its reach" src/update-fights.sh \
    's/let \${v}in_reach = |id: u32| \${v}snap.iter().any(|other| other.0 == id \&\& (other.3 - \${v}unit.pos).length() <= \${v}info.reach);/let ${v}in_reach = |id: u32| ${v}snap.iter().any(|other| other.0 == id);/'
mutant bug "a monster done fighting back doesn't head home" src/update-fights.sh \
    's/if (\${v}unit.target - \${v}unit.post).length() > 1.0 {/if false {/'
mutant bug "a boss gives way to a player's unit after it" src/separate-units.sh \
    's/!\${!units}\[\${v}i\].boss \&\& (\${v}anchored_j/(${v}anchored_j/'
mutant bug "a boss gives way to a player's unit before it" src/separate-units.sh \
    's/!\${!units}\[\${v}j\].boss \&\& (\${v}anchored_i/(${v}anchored_i/'
mutant bug "a unit doesn't give way to a boss after it" src/separate-units.sh \
    's/ || \${!units}\[\${v}j\].boss || / || /'
mutant bug "a unit doesn't give way to a boss before it" src/separate-units.sh \
    's/ || \${!units}\[\${v}i\].boss || / || /'
mutant bug "archers' range is from the building's middle" src/shoot.sh \
    's/let \${v}dist = (\${v}unit.pos - \${v}unit.pos.clamp(\${v}corner, \${v}corner + vec2(\${v}hitbox.w, \${v}hitbox.h))).length();/let ${v}dist = (${v}unit.pos - ${v}building.pos).length();/'


# ---- The Outer Gates (raids that always come, the fence, the Minotaur, the map pick) ----
mutant bug "a raid that always comes waits for greed" src/update-raids.sh \
    's/let \${v}drawn = \${v}raid.always || /let ${v}drawn = /'
mutant bug "a raid that always comes grows without greed" src/update-raids.sh \
    's/\.saturating_sub(\${v}lure) \/ RAID_GREED;/.saturating_sub(0) \/ RAID_GREED;/'
mutant bug "the fence doesn't block" src/world-reset.sh \
    's/ || \${v}tile == .F.) \&\& \${v}cx/) \&\& ${v}cx/' lockstep
mutant bug "fences aren't drawn" src/draw-world.sh \
    's/let \${v}near = (\${v}tile == .T. || \${v}tile == .F.)/let ${v}near = (${v}tile == \x27T\x27)/' draw_unit
mutant bug "a fence is drawn as a tree" src/draw-world.sh \
    's/let \${v}which = if \${v}tile == .F. { \${v}fence } else { \${v}tree };/let ${v}which = ${v}tree;/' draw_unit
mutant bug "a fence ignores its neighbor to the left" src/draw-world.sh \
    's/let \${v}sides = \${v}is_fence(Some(\${v}row), \${v}col.checked_sub(1)) as usize/let ${v}sides = 0/' draw_unit
mutant bug "a fence takes its right for its left" src/draw-world.sh \
    's/(\${v}is_fence(Some(\${v}row), Some(\${v}col + 1)) as usize) << 1/(${v}is_fence(Some(${v}row), Some(${v}col + 1)) as usize) << 0/' draw_unit
mutant bug "a fence ignores its neighbor above" src/draw-world.sh \
    's/| (\${v}is_fence(\${v}row.checked_sub(1), Some(\${v}col)) as usize) << 2/| 0/' draw_unit
mutant bug "a fence takes below for above" src/draw-world.sh \
    's/(\${v}is_fence(Some(\${v}row + 1), Some(\${v}col)) as usize) << 3;/(${v}is_fence(Some(${v}row + 1), Some(${v}col)) as usize) << 2;/' draw_unit
mutant bug "a fence's piece comes from the wrong row" src/draw-world.sh \
    's/\${v}piece_row as f32 \* TILE, TILE, TILE)/${v}piece_col as f32 * TILE, TILE, TILE)/' draw_unit
mutant bug "a fence is drawn a tile low" src/draw-world.sh \
    's/^                \${v}row as f32 \* TILE - \${!view}.y,/                (${v}row + 1) as f32 * TILE - ${!view}.y,/' draw_unit
mutant bug "a fence's top-left corner is a run" src/models.sh \
    's/(0, 0), \/\/ down and right: the top-left corner/(1, 0),/' draw_unit
mutant bug "a fence's right end post is its left one" src/models.sh \
    's/(2, 2), \/\/ right: a run.s end post/(1, 2),/' draw_unit
mutant bug "the minimap draws fences as trees" src/draw-minimap.sh \
    's/.F. => Some(Color::from_rgba(150, 100, 50, 255)),/\x27F\x27 => Some(Color::from_rgba(35, 70, 40, 255)),/'
mutant bug "the minimap leaves fences out" src/draw-minimap.sh \
    '/.F. => Some(Color::from_rgba(150, 100, 50, 255)),/d'
mutant bug "a gnome hut doesn't block" src/models.sh \
    '/picture: "Enemy Pack\/Extra\/Gnome Buildings\/Gnome Hut",/,/block:/s/block: Rect::new(-48.0, -48.0, 96.0, 48.0)/block: Rect::new(0.0, 0.0, 0.0, 0.0)/' lockstep
mutant bug "the Minotaur draws the Shaman's sheets" src/models.sh \
    's/const MONSTER_SHEET_FIRST: \[usize; 8\] = \[0, 3, 6, 9, 12, 17, 20, 23\];/const MONSTER_SHEET_FIRST: [usize; 8] = [0, 3, 6, 9, 12, 17, 20, 20];/' draw_unit
mutant bug "the Minotaur walks on too many frames" src/models.sh \
    's/("Minotaur\/Minotaur_Walk", 8, 320.0, 10.0),/("Minotaur\/Minotaur_Walk", 16, 320.0, 10.0),/' draw_unit
mutant bug "The Outer Gates' last raid leaves the Minotaur home" maps/outer-gates.ron \
    's/Raid(night: 2, lair: 2, count: 1, boss: true, always: true),/Raid(night: 2, lair: 2, count: 1, boss: false, always: true),/' lockstep
mutant bug "The Outer Gates' first night waits for greed" maps/outer-gates.ron \
    's/Raid(night: 0, lair: 0, count: 2, boss: false, always: true),/Raid(night: 0, lair: 0, count: 2, boss: false, always: false),/' lockstep
mutant bug "The Outer Gates has no boss" maps/outer-gates.ron \
    's/boss: Some(Boss(lair: 2, kind: Minotaur,.*$/boss: None,/' lockstep
mutant bug "The Outer Gates is won by clearing it" maps/outer-gates.ron \
    's/objective: Survive(3),/objective: ClearAll,/' lockstep
mutant bug "The Outer Gates' north and south gates are shut" maps/outer-gates.ron \
    's/FFFFFFFFFFFFFFFFFFFFFFFFFFF..FFFFF/FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF/' lockstep
mutant bug "The Outer Gates' west and east walls are open" maps/outer-gates.ron \
    's/"TT..F......................................................F..TT",/"TT.............................................................TT",/' lockstep
mutant bug "a landmark doesn't block" src/world-reset.sh \
    's/\.chain(\${!map}\.landmarks\.iter()\.copied());/.chain(${!map}.landmarks.iter().copied().take(0));/' lockstep
mutant bug "landmarks aren't drawn" src/draw-world.sh \
    '/\${v}order.push((\${v}pos.y, \${v}landmark, \${v}i));/d' draw_unit
mutant bug "a lair's prop or landmark is drawn from its top-left" src/draw-world.sh \
    's/let \${v}at = \${v}pos + \${v}info.offset - \${!view};/let ${v}at = ${v}pos - ${!view};/' draw_unit
mutant bug "the monastery doesn't block" src/models.sh \
    '/picture: "Buildings\/Yellow Buildings\/Monastery",/,/block:/s/block: Rect::new(-72.0, -80.0, 144.0, 80.0)/block: Rect::new(0.0, 0.0, 0.0, 0.0)/' lockstep
mutant bug "the monastery is drawn sunk into the ground" src/models.sh \
    's/offset: Vec2::new(-96.0, -310.0),/offset: Vec2::new(-96.0, -290.0),/' draw_unit
mutant bug "The Outer Gates has no monastery" maps/outer-gates.ron \
    '/(Monastery, Vec2(2048\.0, 1600\.0)),/d' lockstep
mutant bug "the map pick has no Back" src/map-buttons.sh \
    '/\.chain(\[("Back", MenuAction::Back)\])/d'
mutant bug "every map button picks the first map" src/map-buttons.sh \
    's/MenuAction::PickMap(i)))/MenuAction::PickMap(0)))/'
mutant bug "the map pick is too wide for a phone" src/map-buttons.sh \
    's/let \${v}w = (screen_width() - 32.0).min(320.0);/let ${v}w = (screen_width() - 32.0).min(320.0) + 64.0;/'

# ---- the Hex Shaman and the Slingshot Gnome (splashing missiles, blasts) ----
mutant bug "a hex doesn't splash" src/fly.sh \
    's/if \${v}lands \&\& \${v}shot.splash > 0.0 {/if false {/'
mutant bug "everything thrown explodes" src/fly.sh \
    's/if \${v}lands \&\& \${v}shot.splash > 0.0 {/if ${v}lands {/'
mutant bug "a hex splashes all the way" src/fly.sh \
    's/if \${v}lands \&\& \${v}shot.splash > 0.0 {/if ${v}shot.splash > 0.0 {/'
mutant bug "a hex's splash hits villagers and monsters" src/fly.sh \
    's/let \${v}caught = matches!(\${v}other.kind, UnitKind::Pawn | UnitKind::Warrior)/let ${v}caught = true/'
mutant bug "a hex hits its target twice" src/fly.sh \
    '/\&\& \${v}other.id != \${v}shot.target$/d'
mutant bug "a hex's splash reaches twice as far" src/fly.sh \
    's/(\${v}other.pos - \${v}ground).length() <= \${v}shot.splash;/(${v}other.pos - ${v}ground).length() <= ${v}shot.splash * 2.0;/'
mutant bug "a hex's splash doesn't wake its units" src/fly.sh \
    '/\${v}other.hit_by = Some(\${v}shot.shooter);/d'
mutant bug "a hex splashes around the body, not the ground" src/fly.sh \
    's/let \${v}ground = \${v}shot.pos + vec2(0.0, BODY_HEIGHT);/let ${v}ground = ${v}shot.pos;/'
mutant bug "a hex leaves no blast" src/fly.sh \
    '/\${!blasts}.push(Blast {/d'
mutant bug "a blast starts aged" src/fly.sh \
    's/pos: \${v}ground, ticks: 0 });/pos: ${v}ground, ticks: 5 });/'
mutant bug "blasts never age" src/fly.sh \
    '/\${v}blast.ticks += 1;/d'
mutant bug "blasts never go" src/fly.sh \
    '/\${!blasts}.retain(|blast| blast.ticks < BLAST_TICKS);/d'
mutant bug "a throw carries no splash" src/strike.sh \
    's/splash: \${v}info.splash,/splash: 0.0,/'
mutant bug "arrows explode" src/shoot.sh \
    's/splash: 0.0,/splash: 64.0,/'
mutant bug "the checksum misses a shot's splash" src/world-checksum.sh \
    '/\${v}shot.splash.to_bits(),/d'
mutant bug "the checksum misses blasts" src/world-checksum.sh \
    '/\${v}words.extend(\[\${v}blast.kind as u32/d'
mutant bug "a new game keeps its blasts" src/world-reset.sh \
    '/\${!world}.blasts.clear();/d'
mutant bug "a blast doesn't play" src/draw-projectiles.sh \
    's/let \${v}frame = (\${v}blast.ticks \/ 6).min(\${v}frames - 1);/let ${v}frame = 0;/'
mutant bug "blasts show in the fog" src/draw-projectiles.sh \
    's/^            if \${!light}.get(\${v}cell).copied().unwrap_or(0.0) >= 0.5 {/            if true {/'
mutant bug "a blast is drawn at the feet" src/draw-projectiles.sh \
    's/\${v}blast.pos.y - BODY_HEIGHT - \${v}size \/ 2.0 - \${!view}.y,/${v}blast.pos.y - ${v}size \/ 2.0 - ${!view}.y,/'
mutant bug "the Shaman's hex doesn't splash" src/models.sh \
    's/missile: Some(ProjectileKind::Hex), windup: 0, splash: 56.0,/missile: Some(ProjectileKind::Hex), windup: 0, splash: 0.0,/' combat
mutant bug "the Gnome throws bones" src/models.sh \
    's/missile: Some(ProjectileKind::Acorn)/missile: Some(ProjectileKind::Bone)/' combat
mutant bug "the Shaman draws the Gnome's sheets" src/models.sh \
    's/const MONSTER_SHEET_FIRST: \[usize; 8\] = \[0, 3, 6, 9, 12, 17, 20, 23\];/const MONSTER_SHEET_FIRST: [usize; 8] = [0, 3, 6, 9, 12, 17, 17, 23];/' draw_unit
mutant bug "the hex has no blast sheet" src/models.sh \
    's/blast: Some(("Enemy Pack\/Hex Shaman\/Hex Shaman_Explosion.png", 9, 128.0)),/blast: None,/' draw_unit

# ---- the boss (the big hit, the map's boss, objectives, its bar and body) ----
mutant bug "a big hit lands at once" src/strike.sh \
    's/let \${v}blow = (\${v}ready \&\& \${v}swing == 0) || \${v}lands;/let ${v}blow = ${v}ready || ${v}lands;/'
mutant bug "a big hit never lands" src/strike.sh \
    's/let \${v}lands = \${v}was_winding \&\& \${!units}\[\${v}i\].winding == 0;/let ${v}lands = false;/'
mutant bug "a big hit never winds up" src/strike.sh \
    's/\${!units}\[\${v}i\].winding = \${v}swing;/${!units}[${v}i].winding = 0;/'
mutant bug "a windup never runs down" src/strike.sh \
    's/winding = \${!units}\[\${v}i\].winding.saturating_sub(1);/winding = ${!units}[${v}i].winding;/'
mutant bug "a windup starts over while winding" src/strike.sh \
    's/ \&\& \${v}info.damage > 0 \&\& !\${v}was_winding;/ \&\& ${v}info.damage > 0;/'
mutant bug "a dodged big hit needs no recovery" src/strike.sh \
    '/^        if \${v}lands {$/,/^        }$/d'
mutant bug "a big hit reaches past its reach" src/strike.sh \
    's/let \${v}in_reach = (\${!units}\[\${v}j\].pos - \${!units}\[\${v}i\].pos).length() <= \${v}info.reach;/let ${v}in_reach = (${!units}[${v}j].pos - ${!units}[${v}i].pos).length() <= ${v}info.reach + ${v}info.splash * 4.0;/'
mutant bug "a dodged big hit splashes around the striker" src/strike.sh \
    's/{ \${!units}\[\${v}j\].pos } else { \${!units}\[\${v}i\].pos + \${v}toward }/{ ${!units}[${v}j].pos } else { ${!units}[${v}i].pos }/'
mutant bug "a big hit splashes around the striker" src/strike.sh \
    's/Some(if \${v}in_reach { \${!units}\[\${v}j\].pos }/Some(if ${v}in_reach { ${!units}[${v}i].pos }/'
mutant bug "a big hit doesn't splash" src/strike.sh \
    's/\${v}splash_at.filter(|_| \${v}info.splash > 0.0 \&\& \${v}info.missile.is_none())/${v}splash_at.filter(|_| false)/'
mutant bug "the splash hits villagers and monsters" src/strike.sh \
    's/let \${v}caught = matches!(\${v}other.kind, UnitKind::Pawn | UnitKind::Warrior)/let ${v}caught = true/'
mutant bug "the splash hits its foe again" src/strike.sh \
    '/\&\& Some(\${v}other.id) != \${v}struck$/d'
mutant bug "the splash reaches twice as far" src/strike.sh \
    's/(\${v}other.pos - \${v}at).length() <= \${v}info.splash;/(${v}other.pos - ${v}at).length() <= ${v}info.splash * 2.0;/'
mutant bug "the splash's hits don't wake their units" src/strike.sh \
    '/\${v}other.hit_by = Some(\${v}striker);/d'
mutant bug "a big hit on a building splashes around the striker" src/strike.sh \
    's/\${v}splash_at = Some(\${v}pos + \${v}toward);/${v}splash_at = Some(${v}pos);/'
mutant bug "a big hit on a building doesn't splash" src/strike.sh \
    '/\${v}splash_at = Some(\${v}pos + \${v}toward);/d'
mutant bug "winding up, it chases its foe" src/update-fights.sh \
    's/let \${v}committed = \${v}unit.winding > 0;/let ${v}committed = false;/'
mutant bug "a windup outlasts its foe" src/update-fights.sh \
    '/^            \${v}unit.winding = 0;$/d'
mutant bug "the Troll winds up only once winding" src/unit-sheet.sh \
    's/if \${v}info.windup > 0 \&\& \${!unit}.striking \&\& \${!unit}.cooldown == 0 {/if ${v}info.windup > 0 \&\& ${!unit}.winding > 0 {/'
mutant bug "the Troll's blow isn't drawn" src/unit-sheet.sh \
    's/\${!unit}.cooldown + BIG_HIT_BLOW_TICKS > \${v}info.cooldown/false/'
mutant bug "the Troll never recovers (drawn)" src/unit-sheet.sh \
    's/\${!unit}.cooldown + BIG_HIT_BLOW_TICKS > \${v}info.cooldown/true/'
mutant bug "the Troll draws a bear's sheets" src/models.sh \
    's/const MONSTER_SHEET_FIRST: \[usize; 8\] = \[0, 3, 6, 9, 12, 17, 20, 23\];/const MONSTER_SHEET_FIRST: [usize; 8] = [0, 3, 6, 9, 9, 17, 20, 23];/' draw_unit
mutant bug "the Troll has no windup" src/models.sh \
    's/cooldown: 90, missile: None, windup: 60, splash: 64.0,/cooldown: 90, missile: None, windup: 0, splash: 64.0,/' boss
mutant bug "the Troll has no splash" src/models.sh \
    's/cooldown: 90, missile: None, windup: 60, splash: 64.0,/cooldown: 90, missile: None, windup: 60, splash: 0.0,/' boss
mutant bug "a raid never brings its boss" src/update-raids.sh \
    's/if \${v}raid.boss {/if false {/'
mutant bug "every raid brings its boss" src/update-raids.sh \
    's/if \${v}raid.boss {/if true {/'
mutant bug "a raid brings any lair's boss" src/update-raids.sh \
    's/if \${v}unit.boss \&\& \${v}unit.lair == \${v}raid.lair {/if ${v}unit.boss {/'
mutant bug "a boss raids the other player" src/update-raids.sh \
    's/\${v}unit.raiding = Some(\${v}target);/${v}unit.raiding = Some(1 - ${v}target);/'
mutant bug "clearing a lair needs every lair cleared" src/update-objectives.sh \
    's/unit.owner == MONSTERS \&\& unit.lair == \${v}lair)/unit.owner == MONSTERS)/'
mutant bug "a lair no one fought is cleared" src/update-objectives.sh \
    's/Objective::ClearLair(\${v}lair) => \${v}killed \&\& /Objective::ClearLair(${v}lair) => /'
mutant bug "surviving is clearing" src/update-objectives.sh \
    's/Objective::Survive(_) => false,/Objective::Survive(_) => ${v}killed,/'
mutant bug "no one ever survives" src/update-objectives.sh \
    's/if \${v}outlasted {/if false {/'
mutant bug "every map is survived" src/update-objectives.sh \
    's/        _ => false,/        _ => true,/'
mutant bug "surviving is done as the last night falls" src/update-objectives.sh \
    's/\${!ticks} >= night.to/${!ticks} >= night.from/'
mutant bug "surviving counts a night short" src/update-objectives.sh \
    's/n + 1 > \${v}nights || (n + 1 == \${v}nights/n + 2 > ${v}nights || (n + 2 == ${v}nights/'
mutant bug "an out player survives" src/update-objectives.sh \
    's/if \${!out}\[\${v}player\].is_none() \&\& \${!had_hall}\[\${v}player\] {/if ${!had_hall}[${v}player] {/'
mutant bug "a player who never built a hall survives" src/update-objectives.sh \
    's/if \${!out}\[\${v}player\].is_none() \&\& \${!had_hall}\[\${v}player\] {/if ${!out}[${v}player].is_none() {/'
mutant bug "the map's boss isn't placed" src/world-reset.sh \
    's/if let Some(\${v}boss) = &\${!map}\.boss {/if let Some(${v}boss) = \&None::<Boss> {/'
mutant bug "the map's boss isn't marked" src/world-reset.sh \
    '/^                boss: true,$/d'
mutant bug "the boss stands at its lair's middle" src/world-reset.sh \
    's/let \${v}pos = \${v}lair.pos + \${v}boss.offset;/let ${v}pos = ${v}lair.pos;/'
mutant bug "the boss belongs to the first lair" src/world-reset.sh \
    's/lair: \${v}boss.lair,/lair: 0,/'
mutant bug "a new game remembers the boss waking" src/world-reset.sh \
    '/\${!world}.boss_woke = None;/d'
mutant bug "a new game keeps the boss's bar" src/world-reset.sh \
    '/\${!world}.boss_shown = false;/d'
mutant bug "a new game remembers where the boss was" src/world-reset.sh \
    '/\${!world}.boss_last = None;/d'
mutant bug "a new game keeps the boss's body" src/world-reset.sh \
    '/\${!world}.boss_fell = None;/d'
mutant bug "the checksum misses a windup" src/world-checksum.sh \
    '/^            \${v}unit.winding,$/d'
mutant bug "the checksum misses the boss" src/world-checksum.sh \
    '/^            \${v}unit.boss as u32,$/d'
mutant bug "Winter's Edge has no boss" maps/winters-edge.ron \
    's/boss: Some(Boss(lair: 1, kind: Troll, offset: Vec2(100.0, 20.0), name: "The Troll")),/boss: None,/' lockstep
mutant bug "Winter's Edge's Troll raids" maps/winters-edge.ron \
    's/Raid(night: 2, lair: 1, count: 3, boss: false, always: false),/Raid(night: 2, lair: 1, count: 3, boss: true, always: false),/' lockstep
mutant bug "Winter's Edge needs only the heart cleared" maps/winters-edge.ron \
    's/objective: ClearAll,/objective: ClearLair(1),/' lockstep
mutant bug "the boss is awake asleep" src/boss-watch.sh \
    's/let \${v}awake = \${v}unit.foe.is_some() || \${v}unit.winding > 0;/let ${v}awake = true;/'
mutant bug "a winding boss isn't awake" src/boss-watch.sh \
    's/let \${v}awake = \${v}unit.foe.is_some() || \${v}unit.winding > 0;/let ${v}awake = ${v}unit.foe.is_some();/'
mutant bug "the boss is shown out of sight" src/boss-watch.sh \
    's/\${!boss_shown} = \${v}in_sight \&\& \${v}awake;/${!boss_shown} = ${v}awake;/'
mutant bug "a fallen boss stays shown" src/boss-watch.sh \
    '/^    \${!boss_shown} = false;$/d'
mutant bug "the boss wakes again every time" src/boss-watch.sh \
    's/if \${!boss_shown} \&\& \${!boss_woke}.is_none() {/if ${!boss_shown} {/'
mutant bug "a boss dying unseen leaves a body" src/boss-watch.sh \
    's/, \${v}unit.kind)).filter(|_| \${v}in_sight);/, ${v}unit.kind));/'
mutant bug "the boss leaves no body" src/boss-watch.sh \
    '/\${!boss_fell} = Some(/d'
mutant bug "the boss's body forgets when it fell" src/boss-watch.sh \
    's/\${v}kind, \${!ticks}));/${v}kind, 0));/'
mutant bug "the boss's banner never ends" src/draw-boss.sh \
    's/< BOSS_BANNER_TICKS);/< u32::MAX);/'
mutant bug "the boss has no banner" src/draw-boss.sh \
    's/        if \${v}fresh {/        if false {/'
mutant bug "the boss's bar shows unseen" src/draw-boss.sh \
    's/.find(|unit| unit.boss).filter(|_| \${!boss_shown});/.find(|unit| unit.boss);/'
mutant bug "the boss's bar is always full" src/draw-boss.sh \
    's/\${v}w \* \${v}left, 14.0/${v}w, 14.0/'
mutant bug "the boss's bar sits at the left" src/draw-boss.sh \
    's/let \${v}x = (screen_width() - \${v}w) \/ 2.0;/let ${v}x = 20.0;/'
mutant bug "every raid's warning names the boss" src/draw-raid-warning.sh \
    's/\${!boss}\.as_ref()\.filter(|_| \${!raids}\.get(\*\${v}i)\.is_some_and(|raid| raid\.boss));/${!boss}.as_ref();/'
mutant bug "the boss's body doesn't play" src/draw-boss-death.sh \
    's/let \${v}frame = (\${v}age \/ 6).min(DEATH_FRAMES - 1);/let ${v}frame = 0;/'
mutant bug "the boss's body plays on past its last frame" src/draw-boss-death.sh \
    's/let \${v}frame = (\${v}age \/ 6).min(DEATH_FRAMES - 1);/let ${v}frame = ${v}age \/ 6;/'
mutant bug "the boss's body lies forever" src/draw-boss-death.sh \
    's/.filter(|_| \${v}age < BOSS_CORPSE_TICKS)//'
mutant bug "the boss's body isn't turned" src/draw-boss-death.sh \
    's/flip_x: \${v}flip,/flip_x: false,/'
mutant bug "the boss's body hangs from its feet" src/draw-boss-death.sh \
    's/\${v}pos.y - (DEATH_FRAME \* 2.0 \/ 3.0).round() - \${!view}.y,/${v}pos.y - ${!view}.y,/'

# ---- nights (night-state.sh, draw-night.sh, music-mix.sh, the HUD's line) ----
mutant bug "night isn't fully dark" src/night-state.sh \
    's/^            1\.0$/            0.5/'
mutant bug "the night falls all at once" src/night-state.sh \
    's/} else if \${v}now < \${v}dark.from && .* <= NIGHT_FADE_TICKS {/} else if false {/'
mutant bug "the night lifts all at once at dawn" src/night-state.sh \
    's/} else if \${v}now >= \${v}dark.to && .* < NIGHT_FADE_TICKS {/} else if false {/'
mutant bug "it's never night for the music" src/night-state.sh \
    's/\${!night} = true;/${!night} = false;/'
mutant bug "Gluttonous at night at the lure" src/night-state.sh \
    's/\${!greed}\[\${!me}\] > \${v}dark.lure/${!greed}[${!me}] >= ${v}dark.lure/'
mutant bug "Gluttonous by day at the lure" src/night-state.sh \
    's/\${v}villagers > \${v}coming.lure/${v}villagers >= ${v}coming.lure/'
mutant bug "at night it reads villagers now, not greed" src/night-state.sh \
    's/let \${v}greedy = \${!greed}\[\${!me}\] > /let ${v}greedy = ${!units}.iter().filter(|unit| unit.owner == ${!me} \&\& unit.kind == UnitKind::Villager).count() as u32 > /'
mutant bug "at night it reads the other player's greed" src/night-state.sh \
    's/\${!greed}\[\${!me}\] > /${!greed}[1 - ${!me}] > /'
mutant bug "by day it reads greed" src/night-state.sh \
    's/let \${v}greedy = \${v}villagers > /let ${v}greedy = ${!greed}[${!me}] > /'
mutant bug "by day every player's villagers count" src/night-state.sh \
    's/unit.owner == \${!me} && unit.kind == UnitKind::Villager/unit.kind == UnitKind::Villager/'
mutant bug "by day it's always the first night's lure" src/night-state.sh \
    's/let \${v}greedy = \${v}villagers > \${v}coming.lure;/let ${v}greedy = ${v}villagers > NIGHTS[0].lure;/'
mutant bug "past the script the HUD counts to the last scripted night" src/night-state.sh \
    's/let \${v}coming = \${!next}\.1;/let ${v}coming = NIGHTS[${!next}.0.min(NIGHTS.len() - 1)];/'
mutant bug "the view doesn't darken before a night" src/night-state.sh \
    's/\.into_iter()\.chain(\[\${v}coming\])/.into_iter()/'
mutant bug "the nights past the script aren't dark" src/night-state.sh \
    's/for \${v}dark in \${!last}\.map(|last| last\.1)/for ${v}dark in ${!last}.filter(|last| last.0 < NIGHTS.len()).map(|last| last.1)/'
mutant bug "the countdown rounds down" src/night-state.sh \
    's/left.div_ceil(60)/left \/ 60/'
mutant bug "the night's tint covers the HUD" src/draw-night.sh \
    's/screen_height() - HUD_H,/screen_height(),/'
mutant bug "the tint is as dark at dusk as at midnight" src/draw-night.sh \
    's/a: NIGHT_TINT.a \* \${!darkness}/a: NIGHT_TINT.a/'
mutant bug "a tint by day" src/draw-night.sh \
    's/if \${!darkness} > 0.0 {/if true {/'
mutant bug "the music switches at once" src/music-mix.sh \
    's/let \${v}step = \${!delta_t} \/ MUSIC_FADE_SECS;/let ${v}step = 1.0;/'
mutant bug "the music fades at half the rate" src/music-mix.sh \
    's/\${!delta_t} \/ MUSIC_FADE_SECS;/${!delta_t} \/ MUSIC_FADE_SECS \/ 2.0;/'
mutant bug "the mix goes past the night's music" src/music-mix.sh \
    's/(\${!mix} + \${v}step).min(\${v}goal)/${!mix} + ${v}step/'
mutant bug "the mix goes past the battle's music" src/music-mix.sh \
    's/(\${!mix} - \${v}step).max(\${v}goal)/${!mix} - ${v}step/'
mutant bug "the night's music never fades out" src/music-mix.sh \
    's/{ (\${!mix} - \${v}step).max(\${v}goal) }/{ ${!mix} }/'
mutant bug "Gluttonous is drawn green" src/draw-hud.sh \
    's/if \*\${v}greedy { Color::from_rgba(255, 110, 90, 255) }/if *${v}greedy { Color::from_rgba(130, 220, 120, 255) }/'
mutant bug "the night's state never fits after the gold" src/draw-hud.sh \
    's/if \${v}upkeep_size >= HUD_UPKEEP_MIN {/if false {/'
mutant bug "on a phone the night's state is squeezed after the gold" src/draw-hud.sh \
    's/if \${v}upkeep_size >= HUD_UPKEEP_MIN {/if true {/'
mutant bug "the night's state shares a line with a hint" src/draw-hud.sh \
    's/} else if \${v}hint.is_empty() {/} else {/'
mutant bug "the night's state is drawn over the gold" src/draw-hud.sh \
    's/1\.0).width + 24\.0;/1.0).width * 0.0;/'

# ---- raids (update-raids.sh, the raiders in update-fights.sh, the warning) ----
mutant bug "a raid comes at the lure" src/update-raids.sh \
    's/\[1\]) > \${v}lure;/[1]) >= ${v}lure;/'
mutant bug "every villager over the lure adds a raider" src/update-raids.sh \
    's/ \/ RAID_GREED;/;/'
mutant bug "selling a house lowers greed" src/update-raids.sh \
    's/\${!greed}\[\${v}p\] = \${!greed}\[\${v}p\]\.max(\${v}count);/${!greed}[${v}p] = ${v}count;/'
mutant bug "greed carries over the dawn" src/update-raids.sh \
    '/\${!greed} = \[0; 2\];/d'
mutant bug "a raid's size ignores greed" src/update-raids.sh \
    's/let \${v}size = \${v}raid\.count + .*/let ${v}size = ${v}raid.count;/'
mutant bug "a cleared lair still raids" src/update-raids.sh \
    's/ \&\& unit\.raiding\.is_none());/);/'
mutant bug "a raid comes every tick" src/update-raids.sh \
    's/ \&\& !\${v}sent//'
mutant bug "a raid comes in every night" src/update-raids.sh \
    's/\${v}raid\.night == \${v}row_night \&\& //'
mutant bug "a tie always picks player 0" src/update-raids.sh \
    's/((\${v}z ^ (\${v}z >> 31)) % 2) as usize/0/'
mutant bug "a raid goes after the less greedy" src/update-raids.sh \
    's/if \${!greed}\[0\] > \${!greed}\[1\] {/if ${!greed}[0] < ${!greed}[1] {/'
mutant bug "raiders come out on blocked cells" src/update-raids.sh \
    's/if !\${!grid}\.blocked\[\${v}c\] {/if true {/'
mutant bug "raiders come out far from their lair" src/update-raids.sh \
    '/\${v}cells\.sort();/d'
mutant bug "raiders are all one kind" src/update-raids.sh \
    's/\.get(\${v}k % /.get(0 * ${v}k % /'
mutant bug "raids come at dawn" src/update-raids.sh \
    's/let \${v}night = \${!last}\.filter(|(_, night)| \${!ticks} < night\.to);/let ${v}night = ${!last};/'
mutant bug "the last night's raids don't come again" src/update-raids.sh \
    's/let \${v}row_night = \${v}n\.min(\${v}scripted);/let ${v}row_night = ${v}n;/'
mutant bug "every night's raids come again" src/update-raids.sh \
    's/let \${v}due = \${v}raid\.night == \${v}row_night/let ${v}due = (${v}raid.night == ${v}row_night || ${v}n > ${v}scripted)/'
mutant bug "repeated raids don't grow" src/update-raids.sh \
    's/\${v}raid\.count + \${v}extra + /${v}raid.count + /'
mutant bug "repeated greed-only raids always come" src/update-raids.sh \
    's/let \${v}drawn = \${v}raid\.always ||/let ${v}drawn = ${v}n > ${v}scripted || ${v}raid.always ||/'
mutant bug "a raid is recorded under its row's night" src/update-raids.sh \
    's/RaidSent { night: \${v}n,/RaidSent { night: ${v}row_night,/'
mutant bug "no nights after the script" src/which-night.sh \
    's/Some(\${v}scripted + ((\${!ticks} - \${v}final_night\.from) \/ NIGHT_EVERY) as usize)/Some(${v}scripted)/'
mutant bug "the nights past the script come at the wrong rhythm" src/which-night.sh \
    's/let \${v}from = \${v}final_night\.from + \${v}k \* NIGHT_EVERY;/let ${v}from = ${v}final_night.from + ${v}k * NIGHT_EVERY + 600;/'
mutant bug "the lure doesn't rise past the script" src/which-night.sh \
    's/lure: \${v}final_night\.lure + \${v}k \* LURE_STEP/lure: ${v}final_night.lure/'
mutant bug "the nights past the script last until the next" src/which-night.sh \
    's/to: \${v}from + NIGHT_TICKS,/to: ${v}from + NIGHT_EVERY,/'
mutant bug "the next night is the latest begun" src/which-night.sh \
    's/let \${v}coming = \${v}begun\.map_or(0, |n| n + 1);/let ${v}coming = ${v}begun.unwrap_or(0);/'
mutant bug "a scripted night is taken for the one before" src/which-night.sh \
    's/NIGHTS\.iter()\.rposition(|night| \${!ticks} >= night\.from)/NIGHTS.iter().position(|night| ${!ticks} >= night.from)/'
mutant bug "a raider has a leash" src/update-fights.sh \
    's/let \${v}leashed = \${v}monster \&\& !\${v}raider \&\& /let ${v}leashed = ${v}monster \&\& /'
mutant bug "a raider waits to be bothered" src/update-fights.sh \
    's/(\${v}raider || \${v}bothered\[\${v}unit\.lair\])/${v}bothered[${v}unit.lair]/'
mutant bug "a raider fights the other player's buildings" src/update-fights.sh \
    's/\${v}raided\.is_none_or(|target| owner == target)/true/'
mutant bug "a raider lets the other player's tower shoot it" src/update-fights.sh \
    's/site.0 == \*id \&\& site.1 != MONSTERS \&\& /site.0 == *id \&\& ${v}fair(site.1) \&\& /'
mutant bug "a walled-off raider never breaks through" src/update-fights.sh \
    's/if \${v}wall.is_some() \&\& \${v}wall != \${v}unit.foe {/if false {/'
mutant bug "every monster breaks through walls" src/update-fights.sh \
    's/^                if \${v}raider {$/                if ${v}monster {/'
mutant bug "a raider breaks through the farthest building" src/update-fights.sh \
    's/let mut \${v}wall_gap = MONSTER_SIGHT;/let mut ${v}wall_gap = 0.0f32;/; s/if \${v}gap <= \${v}wall_gap {/if ${v}gap >= ${v}wall_gap \&\& ${v}gap <= MONSTER_SIGHT {/'
mutant bug "a raider still on its way breaks through" src/update-fights.sh \
    '/let \${v}committed = /,$s/} else if \${v}unit.path.is_empty() \&\& (\${v}unit.target - \${v}unit.pos).length() < 1.0 {/} else if true {/'
mutant bug "a raider marches on the keep before houses" src/update-fights.sh \
    's/let \${v}key = (!\*\${v}house,/let ${v}key = (false,/'
mutant bug "a raider marches on the farthest building" src/update-fights.sh \
    's/\${v}key\.1 < \${v}best\.1/${v}key.1 > ${v}best.1/'
mutant bug "a raider never turns on the other player" src/update-fights.sh \
    '/^ *\${v}target = \${v}other;$/d'
mutant bug "a raider goes home after a fight" src/update-fights.sh \
    's/let \${v}homeless = \${v}monster \&\& !\${v}raider \&\& /let ${v}homeless = ${v}monster \&\& /'
mutant bug "a raider doesn't march" src/update-fights.sh \
    's/if \${v}raider \&\& \${v}unit\.foe\.is_none() {/if false {/'
mutant bug "every raid's warning is for you" src/draw-raid-warning.sh \
    's/match (\${v}boss, \*\${v}target == \${!me}) {/match (${v}boss, true) {/'
mutant bug "a raid's warning never ends" src/draw-raid-warning.sh \
    's/\.filter(|sent| \${!ticks}\.saturating_sub(sent\.tick) < RAID_WARNING_TICKS)/.filter(|_| true)/'
mutant bug "the minimap's raid ring never ends" src/draw-minimap.sh \
    's/if \${!ticks}\.saturating_sub(\${v}sent\.tick) < RAID_WARNING_TICKS {/if true {/'
mutant bug "the raid ring is drawn at the minimap's corner" src/draw-minimap.sh \
    's/\${v}map\.x + \${v}lair\.pos\.x \* \${v}scale,/${v}map.x,/'
mutant bug "raids aren't in the checksum" src/world-checksum.sh \
    '/\${v}words\.extend(\[\${v}raid\.night as u32/d'
mutant bug "raiders aren't in the checksum" src/world-checksum.sh \
    '/\${v}unit\.raiding\.map_or/d'
mutant bug "the sim's age isn't in the checksum" src/world-checksum.sh \
    '/^ *\${!world}\.ticks,$/d'
mutant bug "greed isn't in the checksum" src/world-checksum.sh \
    '/^ *\${!world}\.greed\[1\],$/d'
mutant bug "a new game keeps the last one's raids" src/world-reset.sh \
    '/\${!world}\.raided\.clear();/d'
mutant bug "a new game keeps the last one's clock" src/world-reset.sh \
    '/\${!world}\.ticks = 0;/d'

# ---- HUD and placement ----
# (a 5th argument of "all" runs every test against the mutant, the full
# flow tests too: an integration mutant. The rest run only their files'
# tests, from tests_for.)
mutant bug "Build Main Hall doesn't start placing" src/update-hud.sh \
    's/=> \${!placing} = Some(\${v}kind),/=> {}/'
mutant bug "Train Pawn doesn't queue a pawn" src/update-hud.sh \
    's/HudAction::TrainPawn => \${!outbox}\.extend(.*),$/HudAction::TrainPawn => {}/'
mutant bug "a greyed-out button still works" src/update-hud.sh \
    's/if \${v}button\.enabled \&\& /if /'
mutant bug "a press on the HUD places the hall" src/update-placement.sh \
    's/ && \${v}on_map//'
mutant bug "a building is placed at the mouse on screen, not where the ghost is" src/update-placement.sh \
    's/x: \${!ghost_pos}\.x\.round() as i32,/x: ${v}mouse_x.round() as i32,/; s/y: \${!ghost_pos}\.y\.round() as i32,/y: ${v}mouse_y.round() as i32,/' all
mutant bug "the ghost is opaque" src/draw-placement.sh \
    's/Color::new(1\.0, 1\.0, 1\.0, 0\.5)/WHITE/'
mutant bug "the ghost doesn't follow the mouse" src/draw-placement.sh \
    's/\${!ghost_pos}\.x - \${!view}\.x + BUILDING_INFO/400.0 + BUILDING_INFO/'
mutant bug "the HUD shows the starting gold, not the gold left" src/draw-hud.sh \
    's/format!("Gold: {}", \${!gold})/format!("Gold: {}", START_GOLD)/'
mutant bug "Train Pawn shows without a hall selected" src/hud-buttons.sh \
    's/building\.selected \&\& building\.owner == \${!me} \&\& building\.kind/building.owner == ${!me} \&\& building.kind/'
mutant bug "Build Main Hall shows with nothing selected" src/hud-buttons.sh \
    's/\.filter(|_| \${v}pawns)/.filter(|_| true)/'
mutant bug "Build Main Hall isn't greyed out without the gold" src/hud-buttons.sh \
    's/\${!gold} >= BUILDING_INFO\[\${v}kind as usize\]\.cost \&\& //'
mutant bug "Train Pawn shows on an unfinished hall" src/hud-buttons.sh \
    's/let \${v}halls = \${v}selected_of(BuildingKind::MainHall);/let ${v}halls: Vec<\&Building> = ${!buildings}.iter().filter(|building| building.selected \&\& building.owner == ${!me} \&\& building.kind == BuildingKind::MainHall).collect();/'
mutant bug "Train Pawn isn't greyed out while training" src/hud-buttons.sh \
    's/hall\.training == 0 \&\& hall\.upgrading/hall.upgrading/'
mutant bug "the HUD doesn't say a building is going up" src/draw-hud.sh \
    's/format!("{} (building)", \${v}name)/${v}name.to_string()/'
mutant bug "the HUD doesn't show what's selected" src/draw-hud.sh \
    's/^\( *\)"\(1 Pawn\|Main Hall\)"\.to_string()/\1"Nothing selected".to_string()/; s/format!("{} Pawns", \${v}pawns)/"Nothing selected".to_string()/'
mutant bug "the minimap ignores units" src/draw-minimap.sh \
    's/\${v}unit\.pos\.\([xy]\) \* \${v}scale/0.0/'
mutant bug "the minimap's view outline is 1.0 thick" src/draw-minimap.sh \
    's/^        2\.0,$/        1.0,/'
mutant bug "the minimap's view outline is on fractional pixels" src/draw-minimap.sh \
    's/\(let \${v}view_[a-z]* = .*\)\.round();/\1;/'
mutant bug "the drag box outline is 1.0 thick" src/draw-drag-box.sh \
    's/, 2\.0, WHITE);/, 1.0, WHITE);/'
mutant bug "the drag box outline is on fractional pixels" src/draw-drag-box.sh \
    's/\.round()//g'
mutant bug "the minimap ignores the view" src/draw-minimap.sh \
    's/\${!view}\.[xy]/0.0/g'

# ---- selection and orders ----
mutant bug "buildings are selected along with units" src/update-select.sh \
    's/selected = !\${v}any_unit && /selected = /'
mutant bug "a press on the HUD starts a drag" src/update-select.sh \
    's/if \${v}mouse_y < screen_height() - HUD_H \&\& !\${v}on_toggle {/if !${v}on_toggle {/'
mutant bug "the other player's units can be selected" src/update-select.sh \
    's/unit\.selected = \${v}unit\.owner == \${!me} && /unit.selected = /'
mutant bug "a drag only selects units it encloses" src/update-select.sh \
    's/\${v}box\.overlaps(&\${v}rect)/${v}box.contains(${v}rect.point()) \&\& ${v}box.contains(${v}rect.point() + ${v}rect.size())/'
mutant bug "a drag selects a building by its footprint, not its picture" src/update-select.sh \
    's/\${v}box\.overlaps(&\${v}picture)/${v}box.overlaps(\&Rect::new(${v}building.pos.x + ${v}building.hitbox.x, ${v}building.pos.y + ${v}building.hitbox.y, ${v}building.hitbox.w, ${v}building.hitbox.h))/'
mutant bug "a click acts like a drag" src/update-select.sh \
    's/let \${v}click = .*;/let ${v}click = false;/'
mutant bug "a drag acts like a click" src/update-select.sh \
    's/let \${v}click = .*;/let ${v}click = true;/'
mutant bug "a click picks the last unit, not the one in front" src/update-select.sh \
    's/ && \${v}unit\.pos\.y >= \${v}front//'
mutant bug "a click on the hall's roof misses it" src/update-select.sh \
    's/\${v}picture\.contains(\${v}point)/${v}picture.contains(${v}point) \&\& ${v}point.y >= ${v}building.pos.y + HALL_HITBOX.y/'
mutant bug "a click can pick the other player's unit" src/update-select.sh \
    's/if \${v}unit\.owner == \${!me} && \${v}rect\.contains/if ${v}rect.contains/'
mutant bug "the drag is in screen space, not world space" src/update-select.sh \
    's/\(\.min(\${v}end_[xy])\) + \${!view}\.[xy],/\1,/'
mutant bug "a right-click on the minimap orders nothing" src/update-orders.sh \
    's/(\${v}on_map || \${v}on_minimap)/${v}on_map/'
mutant bug "a right-click on the minimap orders in screen space" src/update-orders.sh \
    's/(\${v}mouse - \${!minimap}\.point()) \* (WORLD_W \/ \${!minimap}\.w)/${v}mouse + ${!view}/'
mutant bug "a right-click on the minimap ignores its scale" src/update-orders.sh \
    's/ \* (WORLD_W \/ \${!minimap}\.w)//'
mutant bug "a left click on the minimap doesn't move the view" src/update-minimap-view.sh \
    's/\${!view} = (/let _ = (/'
mutant bug "a left click on the minimap doesn't center the view" src/update-minimap-view.sh \
    's/(\${v}point - \${v}area \/ 2\.0)/(${v}point)/'
mutant bug "a box drag over the minimap moves the view" src/update-minimap-view.sh \
    's/ && \${!drag_start}\.is_none()//'
mutant bug "the view snaps back to walking units off screen" src/update-scroll.sh \
    '/^ *\&\& \${v}on_screen\.[xy] [<>]= /d'
mutant bug "placing never scrolls" src/placing-scroll.sh \
    's/if \${!placing}\.is_some() \&\& \${v}in_band {/if false {/'
mutant bug "the edge scrolls when not placing" src/placing-scroll.sh \
    's/if \${!placing}\.is_some() \&\& /if /'
mutant bug "the whole HUD scrolls while placing" src/placing-scroll.sh \
    's/ \&\& \${v}mouse_y < \${v}hud_top + 8\.0;/;/'
mutant bug "the band reaches up the map" src/placing-scroll.sh \
    's/\${v}mouse_y >= \${v}hud_top - PLACING_EDGE \&\& /${v}mouse_y >= 0.0 \&\& /'
mutant bug "the view scrolls past the world's bottom" src/update-scroll.sh \
    's/(WORLD_H - \${v}map_h)\.max(0\.0)/WORLD_H/'
mutant bug "the view follows walking units while a key pans" src/update-scroll.sh \
    's/if \${v}followed.is_empty() || \${!panning} {/if ${v}followed.is_empty() {/' scroll
mutant bug "the view follows units that aren't selected" src/update-scroll.sh \
    '/^ *\&\& unit\.selected$/d'
mutant bug "right-click orders no units" src/update-orders.sh \
    's/units: \${v}ids,/units: vec![],/'

# ---- the sim ----
mutant bug "a hall costs nothing" src/apply-command.sh \
    '/-= \${v}info\.cost;/d'
mutant bug "a pawn costs nothing" src/apply-command.sh \
    '/-= PAWN_COST;/d'
mutant bug "a hall is built without the gold" src/apply-command.sh \
    's/ \&\& \${!gold}\[\${!player}\] >= \${v}info\.cost//'
mutant bug "a building goes anywhere" src/apply-command.sh \
    's/if \${!placeable} \&\& /if /'
mutant bug "a player can move the other player's units" src/apply-command.sh \
    's/ \&\& \${v}unit\.owner == \${!player} \&\& \${v}unit\.kind != UnitKind::Villager {/ \&\& ${v}unit.kind != UnitKind::Villager {/'
mutant bug "a player can train at the other player's hall" src/apply-command.sh \
    '/\&\& \${v}building\.owner == \${!player}$/d'
# (no "positions aren't clamped" mutant: since pathfinding, it can't be
# caught. A hall off the world is refused anyway ("a hall can hang off the
# world's edge"), and a Move's target is clamped again after its group
# offset, then moved onto the grid by find-path.)
mutant bug "a new pawn appears far from its hall" src/update-buildings.sh \
    's/\${v}building\.pos + vec2(\${v}spread \* 40\.0, 48\.0)/${v}building.pos + vec2(400.0, 0.0)/'
mutant bug "units never move" src/update-units.sh \
    '/\${v}unit\.pos = \${v}try;/d'
mutant bug "units overshoot instead of stopping at their target" src/update-units.sh \
    '/\${v}unit\.pos = \${v}next;/d'
mutant bug "the spawn spots change from game to game on the same seed" src/world-reset.sh \
    's/let mut \${v}rng: u64 = \${!seed} as u64;/let mut ${v}rng: u64 = ${!seed} as u64 ^ (Box::into_raw(Box::new(0u8)) as u64);/'
mutant bug "spawn spots aren't shuffled" src/world-reset.sh \
    '/\${v}spots\.swap(/d'
mutant bug "both players start at the same spawn spot" src/world-reset.sh \
    's/spawns\[\${v}spots\[\${v}owner\]\]/spawns[${v}spots[0]]/'
mutant bug "the spawn ignores the seed" src/world-reset.sh \
    's/let mut \${v}rng: u64 = \${!seed} as u64;/let mut ${v}rng: u64 = 0;/'
mutant bug "the checksum ignores positions" src/world-checksum.sh \
    '/\${v}unit\.\(pos\|target\)\.[xy]\.to_bits(),/d'

# ---- building and training ----
mutant bug "a building goes up without a builder in reach" src/update-buildings.sh \
    's/ \&\& vec2(\${v}dx, \${v}dy)\.length() <= BUILD_REACH//'
mutant bug "a builder builds while walking" src/update-buildings.sh \
    's/ \&\& \${v}unit\.pos == \${v}unit\.target$//'
mutant bug "a building goes up at once" src/update-buildings.sh \
    's/\${v}building\.built += 1;/${v}building.built = BUILDING_INFO[${v}building.kind as usize].build_ticks;/'
mutant bug "builders stay builders once it's finished" src/update-buildings.sh \
    's/\${v}unit\.builds = None;/let _ = ();/'
mutant bug "a pawn trains at once" src/apply-command.sh \
    's/\${v}building\.training = PAWN_TRAIN_TICKS;/${v}building.training = 1;/'
mutant bug "a hall trains while it's busy" src/apply-command.sh \
    '/BuildingKind::MainHall$/,/>= PAWN_COST {/{/training == 0$/d}'
mutant bug "an unfinished hall trains" src/apply-command.sh \
    '/\&\& \${v}building\.built >= BUILDING_INFO\[\${v}building\.kind as usize\]\.build_ticks$/d'
mutant bug "a building takes the other player's pawns" src/apply-command.sh \
    's/unit\.id == \*\${v}id \&\& unit\.owner == \${!player} \&\& /unit.id == *${v}id \&\& /'
mutant bug "a building goes up without a pawn" src/apply-command.sh \
    's/ \&\& !\${v}builders\.is_empty()//'
mutant bug "a Move keeps a pawn building" src/apply-command.sh \
    's/^\( *\)\${v}unit\.builds = \(\${v}site\.filter(.*);\)$/\1if ${v}site.is_some() { ${v}unit.builds = \2 }/'
mutant bug "a Move onto the site doesn't send pawns back to build" src/apply-command.sh \
    's/\${v}unit\.builds = \${v}site\.filter(.*);/${v}unit.builds = None;/'
mutant bug "an unfinished hall counts as built" src/update-objectives.sh \
    's/ \&\& building\.owner == \${v}player \&\& building\.built >= BUILDING_INFO\[building\.kind as usize\]\.build_ticks)/ \&\& building.owner == ${v}player)/'
mutant bug "the checksum ignores building and training" src/world-checksum.sh \
    '/\${v}building\.built,/d; /\${v}building\.training,/d; /\${v}unit\.builds\.map_or/d'
mutant bug "no progress bar" src/draw-world.sh \
    's/if let Some(\${v}done) = \${v}done {/if let Some(${v}done) = None::<f32> {/'
mutant bug "the progress bar doesn't fill" src/draw-world.sh \
    's/(\${v}w - 32\.0) \* \${v}done\.clamp(0\.0, 1\.0)/${v}w - 32.0/'
mutant bug "the progress bar shows over the rival's buildings" src/draw-world.sh \
    's/filter(|building| building\.owner == \${!me})/filter(|_| true)/'
mutant bug "an unfinished building is drawn solid" src/draw-world.sh \
    's/let \${v}tint = if .*;/let ${v}tint = WHITE;/'
mutant bug "a working pawn doesn't hammer" src/unit-sheet.sh \
    's/^    } else if \${!unit}\.working {$/    } else if false {/' draw_unit

# ---- the preamble ----
mutant bug "the intro is drawn on the parchment" src/draw-preamble.sh \
    's/let \${v}top = \${v}strip_top + \${v}intro_h;/let ${v}top = ${v}strip_top;/'
mutant bug "the intro has no strip" src/draw-preamble.sh \
    '/draw_rectangle(\${v}left, \${v}strip_top,/d'
mutant bug "an empty intro still gets a strip" src/draw-preamble.sh \
    's/if !\${v}intro.is_empty() {$/if true {/'
mutant bug "the intro is left out of the fit" src/draw-preamble.sh \
    's/\${v}fitting = \${v}intro_h + \${v}panel_h >/${v}fitting = ${v}panel_h >/'
mutant bug "the note runs into the parchment's edges" src/draw-preamble.sh \
    's/let \${v}pad = \${v}corner + 8.0;/let ${v}pad = ${v}corner - 16.0;/'
mutant bug "the parchment's corners don't shrink on a phone" src/draw-preamble.sh \
    's/let \${v}corner = (\${v}panel_w \/ 10.0).clamp(40.0, 64.0);/let ${v}corner = 64.0;/'
mutant bug "the preamble doesn't wrap" src/draw-preamble.sh \
    's/\.width > width {/.width > 1.0e9 {/'
mutant bug "the preamble drops each paragraph's last line" src/draw-preamble.sh \
    '/^        if !line\.is_empty() {$/{n;d}'
mutant bug "the preamble runs off a small screen" src/draw-preamble.sh \
    's/let \${v}panel_w = (screen_width() - 32\.0)\.min(720\.0);/let ${v}panel_w = 720.0f32;/'

# ---- fighting ----
mutant bug "sneaking doesn't halve the alert radius" src/update-fights.sh \
    's/ALERT_RADIUS \/ 2\.0 } else/ALERT_RADIUS } else/'
mutant bug "a hit doesn't wake the lair" src/update-fights.sh \
    's/ || \${v}monster\.hit_by\.is_some() {/ {/'
mutant bug "monsters go for villagers" src/update-fights.sh \
    's/let \${v}prey = \*\${v}owner != MONSTERS \&\& matches!(\${v}kind, UnitKind::Pawn | UnitKind::Warrior);/let ${v}prey = *${v}owner != MONSTERS;/'
mutant bug "a bothered lair wakes every lair" src/update-fights.sh \
    's/(\${v}raider || \${v}bothered\[\${v}unit\.lair\]) {/(${v}raider || ${v}bothered.iter().any(|lair| *lair)) {/'
mutant bug "monsters have no leash" src/update-fights.sh \
    's/\.length() > LEASH;/.length() > 1.0e9;/'
mutant bug "a monster with no foe left stays out" src/update-fights.sh \
    's/(\${v}leashed || (\${v}homeless \&\& \${v}had_foe))/${v}leashed/'
mutant bug "a monster going home turns to fight" src/update-fights.sh \
    's/if \${v}monster \&\& !\${v}unit\.returning \&\& !\${v}leashed \&\& /if ${v}monster \&\& !${v}leashed \&\& /'
mutant bug "a marching warrior stops to fight" src/update-fights.sh \
    's/if \${v}warrior \&\& !\${v}unit\.marching \&\& \${v}unit\.foe\.is_none() {/if ${v}warrior \&\& ${v}unit.foe.is_none() {/'
mutant bug "a Move order never ends" src/update-fights.sh \
    '/^            \${v}unit\.marching = false;$/d'
mutant bug "a warrior doesn't fight back" src/update-fights.sh \
    's/\${v}hitter\.or(\${v}near)/${v}near/'
mutant bug "an idle warrior ignores monsters in its reach" src/update-fights.sh \
    's/\${v}hitter\.or(\${v}near)/${v}hitter/'
mutant bug "a warrior chases a foe out of sight" src/update-fights.sh \
    's/} else { \${v}seen }/} else { true }/'
mutant bug "a warrior's foe needs its own sight" src/update-fights.sh \
    's/mine\.1 == \${v}unit\.owner \&\& (mine\.3 - other\.3)/mine.0 == ${v}unit.id \&\& (mine.3 - other.3)/'
mutant bug "units strike from anywhere" src/update-fights.sh \
    's/\.length() <= \${v}info\.reach {/.length() <= 1.0e9 {/'
mutant bug "a moving foe keeps its old path" src/update-fights.sh \
    '/chase_at = \${v}foe_pos;/{n;n;s/repath = true/repath = false/}'
mutant bug "a striker doesn't face its foe" src/update-fights.sh \
    '/\${v}unit\.flip = \${v}foe_pos\.x < \${v}unit\.pos\.x;/d'
mutant bug "blows ignore the cooldown" src/strike.sh \
    '/\${!units}\[\${v}i\]\.cooldown = \${v}info\.cooldown;/d'
mutant bug "a blow lands out of reach" src/strike.sh \
    's/if \${v}in_reach \&\& /if /'
mutant bug "kills aren't counted" src/strike.sh \
    '/\${!monsters_killed}\[\${v}killer\] += 1;/d'
mutant bug "the dead stay" src/strike.sh \
    '/\.retain(/d'
mutant bug "a monster doesn't feel a hit" src/strike.sh \
    '/\.hit_by = Some(/d'
mutant bug "every blow is the same" src/strike.sh \
    's/+ \${v}info\.damage)/+ 10)/'
mutant bug "an Attack sets the other player's warriors on it" src/apply-command.sh \
    '/^ *\&\& \${v}unit\.owner == \${!player}$/d'
mutant bug "an Attack can target anyone" src/apply-command.sh \
    's/unit\.id == \*\${v}target \&\& unit\.owner == MONSTERS/unit.id == *${v}target/'
mutant bug "a Move doesn't end a fight" src/apply-command.sh \
    '/^ *\${v}unit\.foe = None;$/d'
mutant bug "monsters have no post" src/world-reset.sh \
    '/^ *post: \${v}pos,$/d'
mutant bug "every monster is in the first lair" src/world-reset.sh \
    '/^ *lair: \${v}lair_i,$/d'
mutant bug "the checksum skips wounds" src/world-checksum.sh \
    '/\${v}unit\.wounds,/d'
mutant bug "a right-click on a monster moves" src/update-orders.sh \
    's/let \${v}attacks = .*;/let ${v}attacks = false;/'
mutant bug "Attack's tap on the ground moves" src/update-orders.sh \
    's/Command::AttackMove {/Command::Move {/'
mutant bug "Attack's tap on the ground orders nothing" src/update-orders.sh \
    's/if \${v}attack_moves \&\& /if false \&\& /'
mutant bug "no Attack button" src/hud-buttons.sh \
    's/^        if \${v}warriors {$/        if false {/'
mutant bug "a fighting group gets Build buttons" src/hud-buttons.sh \
    's/let \${v}pawns = !\${v}warriors \&\& /let ${v}pawns = /'
mutant bug "Attack doesn't turn Move off" src/update-hud.sh \
    '/^ *\${!moving} = false;$/d'
mutant bug "Move doesn't turn Attack off" src/update-hud.sh \
    '/^ *\${!attacking} = false;$/d'
mutant bug "a striking warrior doesn't swing" src/unit-sheet.sh \
    's/\${!unit}\.kind == UnitKind::Warrior \&\& \${!swing}\.is_some()/false/'
mutant bug "a monster doesn't strike in its picture" src/unit-sheet.sh \
    's/^        } else if \${!swing}\.is_some() {$/        } else if false {/'
mutant bug "no health bars" src/draw-world.sh \
    's/if \${v}unit\.wounds > 0 \&\& /if false \&\& /'
mutant bug "the health bar's always full" src/draw-world.sh \
    's/32\.0 \* \${v}left_hp/32.0/'

# ---- ranged: what flies, the archers, attack-move ----
mutant bug "a gnoll strikes by hand" src/strike.sh \
    's/if let Some(\${v}kind) = \${v}info\.missile {/if let Some(${v}kind) = None::<ProjectileKind> {/'
mutant bug "what's thrown hits at once" src/fly.sh \
    's/let \${v}lands = .*;/let ${v}lands = true;/'
mutant bug "what's thrown never lands" src/fly.sh \
    's/^        !\${v}lands$/        true/'
mutant bug "what's thrown doesn't follow its target" src/fly.sh \
    '/\${v}shot\.to = \${v}unit\.pos - /d'
mutant bug "what lands does no damage" src/fly.sh \
    '/\${v}unit\.wounds = (\${v}unit\.wounds + /d'
mutant bug "what lands isn't felt" src/fly.sh \
    '/\${v}unit\.hit_by = Some(\${v}shot\.shooter);/d'
mutant bug "an arrow's kill isn't counted" src/fly.sh \
    '/\${!monsters_killed}\[\${v}shot\.owner\] += 1;/d'
mutant bug "what lands hits the dead again" src/fly.sh \
    's/if \${v}unit\.wounds < \${v}max_hp {/if true {/'
mutant bug "archers shoot out of their range" src/shoot.sh \
    's/if \${v}dist <= ARCHER_RANGE \&\& /if /'
mutant bug "archers shoot the last monster, not the nearest" src/shoot.sh \
    's/ \&\& \${v}dist < \${v}best {/ {/'
mutant bug "archers shoot the players' units" src/shoot.sh \
    's/\.filter(|unit| unit\.owner == MONSTERS)//'
mutant bug "archers never reload" src/shoot.sh \
    '/\${v}building\.reload = ARCHER_COOLDOWN;/d'
mutant bug "archers reload forever" src/shoot.sh \
    's/\.reload\.saturating_sub(1)/.reload.saturating_sub(0)/'
mutant bug "every archer shoots" src/shoot.sh \
    's/\.iter()\.filter(|upgrade| upgrade\.shoots)/.iter()/'
mutant bug "a building's archers shoot as one" src/shoot.sh \
    's/for \${v}archer in \${v}archers {/for ${v}archer in ${v}archers.take(1) {/'
mutant bug "a tower shoots before it's manned" src/shoot.sh \
    's/upgrades\[\.\.\${v}building\.level\]/upgrades[..]/'
mutant bug "archers keep aiming with nothing in range" src/shoot.sh \
    '/^ *\${v}building\.aim = None;$/d'
mutant bug "an attack-move only fights in reach" src/update-fights.sh \
    's/{ ATTACK_MOVE_SIGHT } else/{ ${v}info.reach } else/'
mutant bug "an attack-move doesn't go on after a fight" src/update-fights.sh \
    '/^ *\${v}unit\.target = \${v}heading;$/d'
mutant bug "an attack-move never ends" src/update-fights.sh \
    '/^ *\${v}unit\.heading = None;$/d'
mutant bug "an attack-move marches" src/apply-command.sh \
    's/\${v}unit\.marching = \${v}heading\.is_none();/${v}unit.marching = true;/'
mutant bug "pawns attack-move" src/apply-command.sh \
    's/\${v}fights \&\& \${v}unit\.kind == UnitKind::Warrior/${v}fights/'
mutant bug "a Move is an attack-move" src/apply-command.sh \
    's/\.filter(|_| \${v}fights \&\& /.filter(|_| /'
mutant bug "an Attack doesn't end an attack-move" src/apply-command.sh \
    '/^ *\${v}unit\.heading = None;$/d'
mutant bug "Q doesn't press Attack" src/update-hud.sh \
    's/let \${v}attack_key = is_key_pressed(KeyCode::Q);/let ${v}attack_key = false;/'
mutant bug "attack-move is still on A" src/update-hud.sh \
    's/is_key_pressed(KeyCode::Q)/is_key_pressed(KeyCode::A)/'
mutant bug "A presses every button" src/update-hud.sh \
    's/ \&\& \${v}button\.action == HudAction::Attack;/;/'
mutant bug "the checksum skips what's in flight" src/world-checksum.sh \
    '/\${v}shot\.pos\.x\.to_bits(),/d'
mutant bug "the checksum skips attack-moves" src/world-checksum.sh \
    '/\${v}unit\.heading\.unwrap_or_default()\.x\.to_bits(),/d'
mutant bug "the checksum skips the archers' reload" src/world-checksum.sh \
    '/\${v}building\.reload,/d'
mutant bug "arrows outlive their game" src/world-reset.sh \
    '/\.projectiles\.clear();/d'
mutant bug "archers never draw their bows" src/draw-world.sh \
    's/let \${v}shooting = .*;/let ${v}shooting = false;/'
mutant bug "archers don't face what they shoot" src/draw-world.sh \
    's/flip_x: \${v}aim\.map_or(\${v}upgrade\.archer_flip, |at| at\.x < \${v}archer_x),/flip_x: ${v}upgrade.archer_flip,/'
mutant bug "arrows don't point where they fly" src/draw-projectiles.sh \
    's/} else { \${v}heading\.y\.atan2(\${v}heading\.x) };/} else { 0.0 };/'
mutant bug "bones don't spin" src/draw-projectiles.sh \
    's/(get_time() \* 12\.0) as u32 % /0 % /'
mutant bug "what's thrown shows in the fog" src/draw-projectiles.sh \
    's/\.unwrap_or(0\.0) >= 0\.5 {/.unwrap_or(0.0) >= 0.0 {/'

# ---- buildings under attack ----
mutant bug "a building doesn't wake a lair" src/update-fights.sh \
    's/if \${v}near || \${v}built_near || /if ${v}near || /'
mutant bug "monsters leave buildings alone" src/update-fights.sh \
    's/(\${v}unit\.foe, \${v}shooter\.or(\${v}near_site))/(${v}unit.foe, None::<u32>)/'
mutant bug "a monster shot by a building doesn't go for it" src/update-fights.sh \
    's/\${v}shooter\.or(\${v}near_site)/${v}near_site/'
mutant bug "a monster goes for any building in the list" src/update-fights.sh \
    's/if \${v}fair(\*\${v}owner) \&\& \${v}dist <= \${v}best {/if ${v}fair(*${v}owner) {/'
mutant bug "a monster goes for buildings before units" src/update-fights.sh \
    's/if let (None, Some(\${v}site)) = /if let (_, Some(${v}site)) = /'
mutant bug "a monster drops the building it fights" src/update-fights.sh \
    's/if !(\${v}keep || \${v}keep_site) ||/if !${v}keep ||/'
mutant bug "a monster fights a building out of its sight" src/update-fights.sh \
    's/^\( *\)(\${v}nearest(&site\.2, \${v}unit\.pos) - \${v}unit\.pos)\.length() <= MONSTER_SIGHT$/\1true/'
mutant bug "a monster at a building ignores who hits it" src/update-fights.sh \
    's/= (\${v}keep_site, \${v}hitter)/= (false, ${v}hitter)/'
mutant bug "buildings don't see a warrior's foe" src/update-fights.sh \
    's/|| \${v}sites\.iter()\.any(|(_, owner, rect)| \*owner == \${v}unit\.owner/|| false \&\& ${v}sites.iter().any(|(_, owner, rect)| *owner == ${v}unit.owner/'
mutant bug "a monster heads for a building's corner" src/update-fights.sh \
    's/\.map(|site| \${v}nearest(&site\.2, \${v}unit\.pos)))/.map(|site| vec2(site.2.x, site.2.y)))/'
mutant bug "a blow at a building lands out of reach" src/strike.sh \
    's/if \${v}gap\.length() <= \${v}info\.reach \&\& /if /'
mutant bug "blows don't hurt buildings" src/strike.sh \
    's/\${v}building\.wounds = (\${v}building\.wounds + \${v}info\.damage)\.min(\${v}max_hp);//'
mutant bug "a bone thrown at a building flies at nothing" src/strike.sh \
    's/target: \${v}building\.id,/target: u32::MAX,/'
mutant bug "bones don't hurt buildings" src/fly.sh \
    's/\${v}building\.wounds = (\${v}building\.wounds + \${v}shot\.damage)/${v}building.wounds = (${v}building.wounds + 0)/'
mutant bug "a destroyed building stands" src/update-buildings.sh \
    's/if \${v}building\.wounds >= BUILDING_INFO\[\${v}building\.kind as usize\]\.max_hp {/if false {/'
mutant bug "a destroyed building pays back" src/update-buildings.sh \
    's/if \${v}destroyed {/if false {/'
mutant bug "a destroyed building leaves no ruin" src/update-buildings.sh \
    's/\${!ruins}\.push(/drop(/'
mutant bug "ruins never go out" src/update-buildings.sh \
    '/\${!ruins}\.retain(|ruin| ruin\.ticks > 0);/d'
mutant bug "ruins don't burn down" src/update-buildings.sh \
    's/\${v}ruin\.ticks = \${v}ruin\.ticks\.saturating_sub(1);//'
mutant bug "villagers don't flee" src/update-villagers.sh \
    's/Chore::ToWork | Chore::Working if \${v}afraid => {/Chore::ToWork | Chore::Working if false => {/'
mutant bug "villagers don't stay home" src/update-villagers.sh \
    's/Chore::Resting if \${v}afraid => \${v}unit\.timer = \${v}rest_turns,/Chore::Resting if false => {}/'
mutant bug "villagers fear only monsters near them" src/update-villagers.sh \
    's/ || (\*at - \${v}house\.pos)\.length() < FLEE_RADIUS//'
mutant bug "villagers fear only monsters near their house" src/update-villagers.sh \
    's/(\*at - \${v}unit\.pos)\.length() < FLEE_RADIUS || //'
mutant bug "villagers flee still working" src/update-villagers.sh \
    '/Chore::ToWork | Chore::Working if/{n;d}'
mutant bug "the checksum skips buildings' wounds" src/world-checksum.sh \
    '/\${v}building\.wounds,/d'
mutant bug "the checksum skips ruins" src/world-checksum.sh \
    '/for \${v}ruin in/,+2d'
mutant bug "ruins outlive their game" src/world-reset.sh \
    '/\.ruins\.clear();/d'
mutant bug "no health bars on buildings" src/draw-damage.sh \
    's/if \${v}building\.wounds > 0 {/if false {/'
mutant bug "a building's health bar is always full" src/draw-damage.sh \
    's/(\${v}w - 32\.0) \* \${v}left_hp/(${v}w - 32.0)/'
mutant bug "buildings never burn" src/draw-damage.sh \
    's/if \${v}building\.wounds \* 2 >= \${v}max_hp {/if false {/'
mutant bug "a building burns with one flame" src/draw-damage.sh \
    's/((hitbox\.w \/ 64\.0) as usize)\.max(1)/1/'
mutant bug "a rival's damage shows in the fog" src/draw-damage.sh \
    's/building\.owner == \${!me} || \${v}lit(building\.pos)/true/'
mutant bug "a rival's ruins show in the fog" src/draw-damage.sh \
    's/ruin\.owner == \${!me} || \${v}lit(ruin\.pos)/true/'
mutant bug "ruins don't blow up" src/draw-damage.sh \
    's/if \${v}frame < 8 {/if false {/'
mutant bug "ruins blow up all the time" src/draw-damage.sh \
    's/if \${v}frame < 8 {/if true {/'
mutant bug "the explosion doesn't play" src/draw-damage.sh \
    's/\${v}frame as f32 \* 192\.0/0.0/'
mutant bug "ruins burn without flames" src/draw-damage.sh \
    '/for \${v}ruin in/,/if \${v}frame < 8/s/\${!fx_textures}\[0\]/${!fx_textures}[1]/'

# ---- the end of the game ----
mutant bug "the forest is clear on a map without monsters" src/update-objectives.sh \
    's/let \${v}killed = \${!monsters_killed}\.iter()\.sum::<u32>() > 0;/let ${v}killed = true;/'
mutant bug "the forest is clear with monsters left" src/update-objectives.sh \
    's/Objective::ClearAll => \${v}killed \&\& !\${!units}\.iter()\.any(|unit| unit\.owner == MONSTERS),/Objective::ClearAll => ${v}killed,/'
mutant bug "only player 0 clears the forest" src/update-objectives.sh \
    '/\${!objectives}\[1\] |= OBJ_MAP_FINAL;/d'
mutant bug "the end screen shows every frame" src/outcome.sh \
    '/^ *\${!outcome_seen} = true;$/d'
mutant bug "the end screen shows again after Continue" src/outcome.sh \
    's/if \${!outcome_seen} {/if false {/'
mutant bug "the win is the other player's" src/outcome.sh \
    's/\${!objectives}\[\${!me}\.min(1)\]/${!objectives}[1 - ${!me}.min(1)]/'
mutant bug "going out isn't a loss" src/outcome.sh \
    's/} else if \${v}gone {/} else if false {/'
mutant bug "the other player going out is your loss" src/outcome.sh \
    's/\${!out}\[\${!me}\.min(1)\]/${!out}[1 - ${!me}.min(1)]/'
mutant bug "a loss offers Continue" src/end-buttons.sh \
    's/if \${!outcome} == Outcome::Won {/if true {/'
mutant bug "the end screen's buttons overlap" src/end-buttons.sh \
    's/(\${v}w + 16\.0) \* i as f32/0.0/'
mutant bug "the end screen's columns are the rival's first" src/draw-outcome.sh \
    's/let \${v}mine = \${!stats}\[\${!me}\.min(1)\];/let ${v}mine = ${!stats}[1 - ${!me}.min(1)];/'
mutant bug "the end screen doesn't shrink on a phone" src/draw-outcome.sh \
    's/let \${v}scale = .*;/let ${v}scale = 1.0;/'
mutant bug "the end screen doesn't say how it ended" src/draw-outcome.sh \
    '/draw_text(\${v}headline,/d'

# ---- the multiplayer screens ----
mutant bug "Play with a friend joins a stranger" src/match-url.sh \
    's/"?private=1"\.to_string()/String::new()/'
mutant bug "a typed code isn't sent" src/match-url.sh \
    's/format!("?code={}", \${!code})/"?code=".to_string()/'
mutant bug "a server without join codes pairs strangers" src/join-reply.sh \
    's/ if \${!join_by} != JoinBy::Quick \&\& \${v}resp\.code\.is_empty() =>/ if false =>/'
mutant bug "a wrong code gets the raw error" src/join-reply.sh \
    's/\${v}status == "404"/false/'
mutant bug "a quick match's 404 blames the code" src/join-reply.sh \
    's/ \&\& \${!join_by} == JoinBy::Code;/;/'
mutant bug "a full server gets the raw error" src/join-reply.sh \
    's/\${v}status == "503"/false/'
mutant bug "any error with a 404 in it is a wrong code" src/join-reply.sh \
    's/\${v}status == "404"/${v}e.contains("404")/'
mutant bug "a menu button clicks without its press" src/press-button.sh \
    's/if \${!held} == \${v}under {/if true {/'
mutant bug "a menu button's press outlives its release" src/press-button.sh \
    '/^        \${!held} = None;$/d'
mutant bug "a greyed-out menu button still works" "src/press-button.sh src/update-code.sh" \
    's/button\.enabled \&\& //; s/\${!code}\.len() == CODE_LENGTH$/true/'
mutant bug "a lowercase code isn't accepted" src/update-code.sh \
    's/\.to_ascii_uppercase()//'
mutant bug "a code takes letters it can't have" src/update-code.sh \
    's/CODE_LETTERS\.contains(\*letter)/letter.is_ascii_alphanumeric()/'
mutant bug "a code takes a sixth letter" src/update-code.sh \
    's/if \${!code}\.len() < CODE_LENGTH {/if true {/'
mutant bug "typing after a wrong code doesn't start a new one" src/update-code.sh \
    's/if !\${!code_error}\.is_empty() {/if false {/'
mutant bug "Del doesn't erase" src/update-code.sh \
    '/\${!code}\.pop();/d'
mutant bug "Join isn't greyed out for a short code" src/code-buttons.sh \
    's/enabled: \${!code}\.len() == CODE_LENGTH,/enabled: true,/'
mutant bug "the code keys run off a phone held sideways" src/code-buttons.sh \
    's/{ 11 } else { 8 }/{ 8 } else { 8 }/; s/\${v}gap)\.min(56\.0);$/${v}gap).max(40.0);/'
mutant bug "the code keys run off a phone held upright" src/code-buttons.sh \
    's/{ 11 } else { 8 }/{ 11 } else { 11 }/; s/\${v}gap)\.min(56\.0);$/${v}gap).max(40.0);/'
mutant bug "the multiplayer menu runs off a small screen" src/mp-menu-buttons.sh \
    's/let \${v}h = .*;/let ${v}h = 90.0;/'
mutant bug "disabled menu buttons aren't greyed out" src/draw-menu-buttons.sh \
    's/if \${v}button\.enabled {/if true {/'
mutant bug "a menu button's label spills out of it" src/draw-menu-buttons.sh \
    's/let \${v}label_size = .*;/let ${v}label_size = 48.0f32;/'
mutant bug "the code screen doesn't show the error" src/draw-code.sh \
    '/(\${!code_error}\.as_str(), 24\.0/d'
mutant bug "the code screen's error has nothing behind it" src/draw-code.sh \
    's/if \${v}text == \${!code_error}\.as_str() {/if false {/'
mutant bug "the code screen doesn't show the code" src/draw-code.sh \
    's/if !\${v}letter\.is_empty() {/if false {/'
mutant bug "the waiting notice doesn't show the code" src/draw-notice.sh \
    's/if !\${!code}\.is_empty() {/if false {/'
mutant bug "a long notice runs off the screen" src/draw-notice.sh \
    's/\.width > screen_width() - 32\.0 {$/.width > 1.0e9 {/'

# ---- the village ----
mutant bug "a house goes up without a hall" src/can-place.sh \
    's/ \&\& \${v}needs_met;$/;/' lockstep
mutant bug "a house's yard needn't be clear" src/models.sh \
    's/clearance: HOUSE_YARD,/clearance: HOUSE_HITBOX,/' "lockstep"
mutant bug "every house gets the same picture" src/apply-command.sh \
    's/\${v}plot_neighbor\.map_or((\${v}picks\[0\] % 3) as u8,/${v}plot_neighbor.map_or(0,/'
mutant bug "the yard isn't shuffled" src/apply-command.sh \
    '/\${v}slots\.swap(\${v}i, \${v}j);/d'
mutant bug "a yard's tree and gold stone don't block the ground" src/apply-command.sh \
    's/if \${v}prop\.kind != PropKind::Sheep {/if false {/'
mutant bug "a yard's sheep blocks the ground" "src/apply-command.sh src/update-buildings.sh" \
    's/if \${v}prop\.kind != PropKind::Sheep {/if true {/; s/prop\.house == \${v}id \&\& prop\.kind != PropKind::Sheep/prop.house == ${v}id/' "lockstep"
mutant bug "a house sells more than four villagers" src/apply-command.sh \
    's/ \&\& \${v}living < HOUSE_VILLAGERS;/;/'
mutant bug "a busy house sells a villager" src/apply-command.sh \
    '/\&\& \${v}building\.training == 0$/d'
mutant bug "an unfinished house sells a villager" src/apply-command.sh \
    '/BuildingKind::House$/{n;d}'
mutant bug "a villager is free" src/apply-command.sh \
    '/-= VILLAGER_COST;/d'
mutant bug "villagers can be moved" src/apply-command.sh \
    's/ \&\& \${v}unit\.kind != UnitKind::Villager {/ {/'
mutant bug "villagers can be sent to build" src/apply-command.sh \
    's/ \&\& unit\.kind == UnitKind::Pawn);/);/'
mutant bug "a house trains pawns" src/update-buildings.sh \
    's/if \${v}kind == UnitKind::Villager {/if false {/'
mutant bug "every villager gets the same tool" src/update-buildings.sh \
    's/\${v}choices\[(\${v}pick % \${v}choices\.len() as u64) as usize\]/${v}choices[0]/'
mutant bug "a villager has no house" src/update-buildings.sh \
    's/\${v}unit\.home = Some(\${v}from);/${v}unit.home = None;/'
mutant bug "a villager's work is cleared every tick" src/update-buildings.sh \
    's/if \${v}unit\.kind == UnitKind::Pawn {/if true {/'
mutant bug "villagers never pay tribute" src/update-villagers.sh \
    's/\${!gold}\[\${v}unit\.owner\] += TRIBUTE;/let _ = ();/'
mutant bug "a villager with no house pays" src/update-villagers.sh \
    's/^        if let Some(\${v}house) = \${v}home {$/        if \${v}home.is_none() \&\& \${v}unit.kind == UnitKind::Villager { ${!gold}[${v}unit.owner] += TRIBUTE; }\n&/'
mutant bug "villagers never go to work" src/update-villagers.sh \
    's/\${v}unit\.chore = Chore::ToWork;/let _ = ();/'
mutant bug "a pickaxe works the tree" src/update-villagers.sh \
    's/Tool::Pickaxe => PropKind::Gold,/Tool::Pickaxe => PropKind::Tree,/'
mutant bug "villagers work facing away" src/update-villagers.sh \
    's/\${v}unit\.flip = \${v}thing\.x < \${v}unit\.pos\.x;/${v}unit.flip = true;/'
mutant bug "villagers carry nothing home" src/update-villagers.sh \
    's/\${v}unit\.carrying = \${v}unit\.tool != Tool::Hammer;/${v}unit.carrying = false;/'
mutant bug "a hammer carries a load home" src/update-villagers.sh \
    's/ != Tool::Hammer;/ != Tool::None;/'
mutant bug "villagers keep working on the way home" src/update-villagers.sh \
    's/^                        \${v}unit\.working = false;$/                        let _ = ();/'
mutant bug "villagers never rest" src/update-villagers.sh \
    's/\${v}unit\.chore = Chore::Resting;/let _ = ();/'
mutant bug "an unfinished house counts as built" src/update-objectives.sh \
    's/building\.kind == BuildingKind::House \&\& building\.owner == \${v}player \&\& building\.built >= BUILDING_INFO\[building\.kind as usize\]\.build_ticks/building.kind == BuildingKind::House \&\& building.owner == ${v}player/'
mutant bug "buying a villager doesn't count" src/update-objectives.sh \
    's/\${!objectives}\[\${v}player\] |= OBJ_BUY_VILLAGER;/let _ = ();/'
mutant bug "the rival's villager counts" src/update-objectives.sh \
    's/building\.owner == \${v}player \&\& \${!units}/${!units}/'
mutant bug "the checksum ignores the rng" src/world-checksum.sh \
    '/\${!world}\.rng/d'
mutant bug "the checksum ignores the props" src/world-checksum.sh \
    's/\${v}prop\.pos\.x\.to_bits(),/0,/'
mutant bug "the checksum ignores a house's picture" src/world-checksum.sh \
    '/\${v}building\.variant as u32,/d'
mutant bug "the checksum ignores villagers" src/world-checksum.sh \
    '/\${v}unit\.\(tool\|chore\|carrying\|tribute\)/d'
mutant bug "Build Village House needs no hall" src/hud-buttons.sh \
    's/\${!placing}\.is_none() \&\& \${v}needs_met;/${!placing}.is_none();/'
mutant bug "a full house sells villagers" src/hud-buttons.sh \
    's/ \&\& \${v}room(house))/)/'
mutant bug "Buy Villager isn't greyed out while training" src/hud-buttons.sh \
    's/house\.training == 0 \&\& house\.selling/house.selling/'
mutant bug "Buy Villager shows on an unfinished house" src/hud-buttons.sh \
    's/let mut \${v}houses = \${v}selected_of(BuildingKind::House);/let mut ${v}houses: Vec<\&Building> = ${!buildings}.iter().filter(|building| building.selected \&\& building.owner == ${!me} \&\& building.kind == BuildingKind::House).collect();/'
mutant bug "Buy Villager orders nothing" src/update-hud.sh \
    's/HudAction::BuyVillager => \${!outbox}\.extend(.*),$/HudAction::BuyVillager => {}/'
mutant bug "the HUD doesn't count villagers" src/draw-hud.sh \
    's/\${v}name, \${v}living, HOUSE_VILLAGERS/${v}name, 0, HOUSE_VILLAGERS/'
mutant bug "a drag selects villagers" src/update-select.sh \
    's/ \&\& \${v}hit \&\& \${v}unit\.kind != UnitKind::Villager;/ \&\& ${v}hit;/'
mutant bug "a click selects a villager" src/update-select.sh \
    's/ \&\& \${v}unit\.kind != UnitKind::Villager {/ {/'
mutant bug "a yard's props aren't drawn" src/draw-world.sh \
    's/if \${v}shown {/if false {/'
mutant bug "a rival's yard is drawn before it's seen" src/draw-world.sh \
    's/(building\.owner == \${!me} || building\.seen)/true/'
mutant bug "every house draws House1" src/draw-world.sh \
    's/ + \${v}building\.variant as usize % BUILDING_INFO\[\${v}building\.kind as usize\]\.textures\]/]/' "rts_flow"
mutant bug "a working villager doesn't use its tool" src/unit-sheet.sh \
    's/^            Tool::Pickaxe => 13,$/            Tool::Pickaxe => 2,/' "draw_unit"
mutant bug "a villager's load isn't drawn" src/unit-sheet.sh \
    's/} else if \${!unit}\.carrying {/} else if false {/' "draw_unit"
mutant bug "a villager doesn't hold its tool" src/unit-sheet.sh \
    's/} else if \${v}tool > 0 {/} else if false {/' "draw_unit"

mutant bug "a house's villagers can share a tool" src/update-buildings.sh \
    's/let \${v}choices = if \${v}free\.is_empty() { TOOLS\.to_vec() } else { \${v}free };/let ${v}choices = TOOLS.to_vec();/'
mutant bug "the butcher leaves the sheep in place" src/update-villagers.sh \
    's/\${v}prop\.away = SHEEP_AWAY_TURNS;/let _ = ();/'
mutant bug "a slaughtered sheep never comes back" src/update-villagers.sh \
    's/\${v}prop\.away = \${v}prop\.away\.saturating_sub(1);/let _ = ();/'
mutant bug "the butcher works a sheep that's away" src/update-villagers.sh \
    's/ \&\& prop\.away == 0)/)/'
mutant bug "a slaughtered sheep is still drawn" src/draw-world.sh \
    's/let \${v}shown = \${v}p\.away == 0$/let ${v}shown = true/'
mutant bug "the checksum ignores a sheep's time away" src/world-checksum.sh \
    '/\${v}prop\.away,/d'

# ---- selling and placing ----
mutant bug "a sold building comes down at once" src/apply-command.sh \
    's/^\( *\)(BUILDING_INFO\[\${v}building\.kind as usize\]\.sell_ticks + .*)\.max(1);$/\11;/'
mutant bug "a player can sell the other player's buildings" src/apply-command.sh \
    '/let \${v}sellable = /,/;$/{/owner == \${!player}$/d}'
mutant bug "a training building can be sold" src/apply-command.sh \
    '/let \${v}sellable = /,/;$/{/training == 0$/d}'
mutant bug "a building's builders keep building it once it's down" src/update-buildings.sh \
    's/if \${v}unit\.builds == Some(\${v}id) {/if false {/'
mutant bug "a hall coming down trains" src/apply-command.sh \
    '/BuildingKind::MainHall$/,/>= PAWN_COST {/s/^ *\&\& \${v}building\.selling == 0;$/;/'
mutant bug "a sold building never comes down" src/update-buildings.sh \
    's/\${v}building\.selling -= 1;/let _ = ();/'
mutant bug "selling pays nothing back" src/update-buildings.sh \
    's/\${!gold}\[\${v}gone\.owner\] += /let _ = /'
mutant bug "a sold building's ground stays blocked" src/update-buildings.sh \
    's/\] = false;/] = true;/'
mutant bug "a sold house's yard stays" src/update-buildings.sh \
    '/\${!props}\.retain(/d'
mutant bug "a building keeps going up while coming down" src/update-buildings.sh \
    's/ \&\& \${v}building\.selling == 0 {/ {/'
mutant bug "Sell isn't greyed out while training" src/hud-buttons.sh \
    's/\${v}sold\.training == 0 \&\& \${v}sold\.upgrading == 0, None, vec!\[\]));/${v}sold.upgrading == 0, None, vec![]));/'
mutant bug "Train Pawn isn't greyed out while coming down" src/hud-buttons.sh \
    's/ \&\& hall\.selling == 0)/)/'
mutant bug "Sell orders nothing" src/update-hud.sh \
    's/=> \${!outbox}\.push(Command::SellBuilding { building: \${v}sold }),/=> {}/'
mutant bug "a house's villagers add no take-down time" src/apply-command.sh \
    's/ + \${v}residents \* VILLAGER_SELL_TICKS//'
mutant bug "a sold house's villagers don't leave one by one" src/update-buildings.sh \
    's/let \${v}leaves = \${v}building\.selling >= \${v}base$/let ${v}leaves = false \&\& ${v}building.selling >= ${v}base/'
mutant bug "a leaving villager pays nothing back" src/update-buildings.sh \
    '/\${!gold}\[\${v}building\.owner\] += VILLAGER_COST;/d'
mutant bug "the first villager trained leaves first" src/update-buildings.sh \
    's/\.rposition(|unit| unit\.home == Some(\${v}building\.id))/.position(|unit| unit.home == Some(${v}building.id))/'
mutant bug "Cancel Sell doesn't stop the take-down" src/apply-command.sh \
    '/^ *\${v}building\.selling = 0;$/d'
mutant bug "a player can cancel the other player's sale" src/apply-command.sh \
    's/if \${v}building\.id == \*\${v}kept \&\& \${v}building\.owner == \${!player} {/if ${v}building.id == *${v}kept {/'
mutant bug "Cancel Sell orders nothing" src/update-hud.sh \
    's/=> \${!outbox}\.push(Command::CancelSell { building: \${v}kept }),/=> {}/'
mutant bug "no Cancel Sell while coming down" src/hud-buttons.sh \
    's/if \${v}sold\.selling > 0 {/if false {/'
mutant bug "the take-down bar ignores the villagers' time" src/draw-world.sh \
    's/\${v}building\.sell_total\.max(\${v}building\.selling)/BUILDING_INFO[${v}building.kind as usize].sell_ticks.max(${v}building.selling)/'
mutant bug "the checksum ignores a building coming down" src/world-checksum.sh \
    '/^ *\${v}building\.selling,$/d'
mutant bug "the checksum ignores a take-down's length" src/world-checksum.sh \
    '/^ *\${v}building\.sell_total,$/d'
mutant bug "the HUD doesn't say a building is coming down" src/draw-hud.sh \
    's/format!("{} (taking down)", \${v}name)/${v}name.to_string()/'
mutant bug "no progress bar while coming down" src/draw-world.sh \
    's/let \${v}done = if \${v}building\.selling > 0 {/let ${v}done = if false {/'
mutant bug "a building coming down is drawn solid" src/draw-world.sh \
    's/ \&\& \${v}building\.selling == 0 { WHITE }/ { WHITE }/'
mutant bug "the ghost isn't red where it can't go" src/draw-placement.sh \
    's/let \${v}tint = if !\${!placing_ok} {/let ${v}tint = if false {/'
mutant bug "the ghost thinks every spot is clear" src/can-place.sh \
    's/^    \${!ok} = .*/    ${!ok} = true;/' rts_flow
mutant bug "a click where it can't go places it" src/update-placement.sh \
    's/ \&\& \${!placing_ok} {/ {/'

# ---- objectives ----
mutant bug "a player's own hall counts as the rival's" src/update-objectives.sh \
    's/building\.owner != \${v}player/building.owner == ${v}player/'
mutant bug "sight range is ignored" src/update-objectives.sh \
    's/<= SIGHT_RANGE/<= 1e9/'
mutant bug "the other player's units find the hall" src/update-objectives.sh \
    's/if \${v}unit\.owner == \${v}player {/if true {/'
mutant bug "the checksum ignores objectives" src/world-checksum.sh \
    '/\${!world}\.objectives\[[01]\],/d'
mutant bug "building a hall doesn't complete the objective" src/update-objectives.sh \
    '/\${!objectives}\[\${v}player\] |= OBJ_BUILD_HALL;/d'
mutant bug "the rival's hall counts as built" src/update-objectives.sh \
    's/building\.kind == BuildingKind::MainHall \&\& building\.owner == \${v}player/building.kind == BuildingKind::MainHall/'
mutant bug "the map's final objective isn't listed" src/draw-objectives.sh \
    's/\.chain(\[(OBJ_MAP_FINAL, \${!final_objective})\])//'
mutant bug "the quest toggle never opens the bubble" src/update-quests.sh \
    's/\${!objectives_open} = !\${!objectives_open};/let _ = ();/'
mutant bug "the closed bubble lists every objective" src/draw-objectives.sh \
    's/if \${!open} { \${v}all\.clone() }/if true { ${v}all.clone() }/'
mutant bug "the closed bubble always shows the first objective" src/draw-objectives.sh \
    's/\.unwrap_or(\${v}all\.len() - 1);/.unwrap_or(0) * 0;/'
mutant bug "a click on the quest toggle starts a selection" src/update-select.sh \
    's/ \&\& !\${v}on_toggle {/ {/'
mutant bug "a click on the quest toggle places a hall" src/update-placement.sh \
    's/ \&\& !\${v}on_toggle;/;/'
mutant bug "a right click on the quest toggle moves units" src/update-orders.sh \
    's/ \&\& !\${!quests_toggle}\.contains(\${v}mouse);/;/'
mutant bug "the check mark is never drawn" src/draw-objectives.sh \
    's/if \${v}done {/if false {/'
mutant bug "the map name isn't drawn" src/draw-objectives.sh \
    '/draw_text(\${!map_name}/d'
mutant bug "a done objective isn't greyed" src/draw-objectives.sh \
    's/if \${v}done { GRAY } else { WHITE }/WHITE/'

# ---- terrain and pathfinding ----
mutant bug "trees don't block the grid" src/world-reset.sh \
    "s/if (\${v}tile == 'T' || /if (false || /"
mutant bug "a new hall doesn't block its cells" src/apply-command.sh \
    's/\${!grid}\.blocked\[\${v}cy \* \${!grid}\.w + \${v}cx\] = true;/let _ = ();/'
mutant bug "a hall can go on trees" src/can-place.sh \
    's/ \&\& !\${v}on_trees \&\& / \&\& /' lockstep
mutant bug "a hall can go on a unit" src/can-place.sh \
    's/ \&\& !\${v}on_unit \&\& / \&\& /' lockstep
mutant bug "a builder blocks its own site" src/can-place.sh \
    's/!\${v}builder \&\& \${v}ucx/${v}ucx/'
mutant bug "a hall can go on anyone" src/can-place.sh \
    's/let \${v}builder = .*;/let ${v}builder = true;/'
mutant bug "a rival's pawn can be named to build" src/can-place.sh \
    's/let \${v}builder = unit\.owner == \${!player} \&\& /let ${v}builder = /'
mutant bug "the view never centers" src/update-scroll.sh \
    '/\${!following} = true;/d'
mutant bug "the view follows from anywhere on screen" src/update-scroll.sh \
    's/if \${v}in_band {/if true {/'
mutant bug "the view keeps following after they arrive" src/update-scroll.sh \
    '/\${!following} = false;/d'
mutant bug "the view centers on one of a group" src/update-scroll.sh \
    's/let \${v}middle = .*/let ${v}middle = ${v}followed[0].0;/'
mutant bug "the view jumps instead of gliding" src/update-scroll.sh \
    's/(FOLLOW_EASE \* \${!delta_t})\.min(1\.0)/1.0/'
mutant bug "the view lags behind its group" src/update-scroll.sh \
    's/\${v}walking \* \${!delta_t} + //'
mutant bug "the view stays pushed in after full screen" src/update-scroll.sh \
    '/^ *\${!view} = \${!view_aim};$/d'
mutant bug "a resized window keeps its corner" src/update-scroll.sh \
    '/\${!view_aim} += /d'
mutant bug "the view undoes the minimap" src/update-scroll.sh \
    '/^ *\${!view_aim} = \${!view};$/d'
mutant bug "following leaves the aim behind" src/update-scroll.sh \
    '/\${!view_aim} = \${!view}\.clamp(/d'
mutant bug "a hall can hang off the world's edge" src/can-place.sh \
    's/^    \${!ok} = \${v}in_world \&\& /    ${!ok} = /' lockstep
mutant bug "a Move doesn't ask for a path" src/apply-command.sh \
    '/\${v}unit\.path\.clear();/{n;d}'
mutant bug "a new hall doesn't reroute walking units" src/apply-command.sh \
    '/if \${v}unit\.pos != \${v}unit\.target {/{n;d}'
mutant bug "a new pawn can appear under a hall" src/update-buildings.sh \
    's/if !\${!grid}\.blocked\[\${v}i\] && /if /'
mutant bug "paths aren't straightened" src/apply-path.sh \
    's/if \${v}clear {/if false {/'
mutant bug "straightened paths cut through blocked cells" src/apply-path.sh \
    's/ && !\${!grid}\.blocked\[\${v}cy as usize \* \${!grid}\.w + \${v}cx as usize\]//'
mutant bug "a target in the trees isn't moved out" src/apply-path.sh \
    '/\${!unit}\.target = \${v}points\.last()/d'
mutant bug "a unit deep under a hall can't get out" src/leave-blocked.sh \
    '/\${!start} = \${v}cell;/d'
mutant bug "a unit walks out of a hall to the far side" src/leave-blocked.sh \
    's/if !\${!grid}\.blocked\[\${v}i\] \&\& (\${v}d, \${v}i) < \${v}best {/if !${!grid}.blocked[${v}i] \&\& ${v}best.0 == usize::MAX {/'
mutant bug "units ignore their waypoints" src/update-units.sh \
    's/let \${v}next = \${v}unit\.path\.first()\.copied()\.unwrap_or(\${v}unit\.target);/let ${v}next = ${v}unit.target;/'
mutant bug "the checksum ignores paths" src/world-checksum.sh \
    '/\${v}unit\.path\.len() as u32,/d; /\${v}words\.extend(\[\${v}point\.x/d'
# ---- units take up space ----
mutant bug "teammates are pushed apart all at once" src/separate-units.sh \
    's/let \${v}part = if \${v}enemies { 1\.0 } else { TEAM_PUSH };/let ${v}part = 1.0;/' 'units lockstep'
mutant bug "rivals' units block each other" src/separate-units.sh \
    's/let \${v}enemies = .*;/let ${v}enemies = ${!units}[${v}i].owner != ${!units}[${v}j].owner;/'
mutant bug "a walker gives way to a teammate standing still" src/separate-units.sh \
    's/!(\${v}walking_\([ij]\) \&\& !\${v}walking_[ij])/true/' 'units lockstep'
mutant bug "a standing monster can be walked through" src/separate-units.sh \
    's/\${v}anchored_\([ij]\) || \${!units}\[\${v}[ij]\]\.boss || !(!\${v}walking_[ij] \&\& \${v}walking_[ij])/true/' 'units lockstep'
mutant bug "villagers are pushed" src/separate-units.sh \
    's/\${!units}\[\${v}\([ij]\)\]\.kind == UnitKind::Villager || //'
mutant bug "working pawns are pushed" src/separate-units.sh \
    's/ || \${!units}\[\${v}\([ij]\)\]\.working;/;/'
mutant bug "units are pushed into blocked cells" src/separate-units.sh \
    '/\&\& !\${!grid}\.blocked\[/d; s/let \${v}open = \${v}inside$/let ${v}open = ${v}inside;/' 'units lockstep'
mutant bug "a unit pushed while standing walks back" src/separate-units.sh \
    '/\${v}unit\.target = \${v}to;/d' 'units lockstep'
mutant bug "a unit sent to build is moved off its site" src/separate-units.sh \
    's/if \${v}unit\.builds\.is_none() \&\& /if /'
mutant bug "units on the same spot never part" src/separate-units.sh \
    's/} else { Vec2::X };/} else { Vec2::ZERO };/'
mutant bug "units on the same spot part a different way on each machine" src/separate-units.sh \
    's/} else { Vec2::X };/} else { Vec2::from_angle((Box::into_raw(Box::new(0u8)) as usize % 628) as f32 \/ 100.0) };/' lockstep
mutant bug "teammates are solid" src/separate-units.sh \
    's/let \${v}enemies = .*;/let ${v}enemies = true;/' 'units lockstep'
mutant bug "a crowd never comes to rest" src/separate-units.sh \
    's/(\${v}standing || \${v}near)/${v}standing/' 'units lockstep'
mutant bug "units walk into blocked cells" src/update-units.sh \
    's/if !\${v}moved \&\& (\${v}open || !\${v}from_open) {/if !${v}moved {/'
mutant bug "a unit in a blocked cell can't walk out" src/update-units.sh \
    's/(\${v}open || !\${v}from_open)/${v}open/'
mutant bug "units don't slide along a blocked cell" src/update-units.sh \
    's/let \${v}tries = \[\${v}from + \${v}step, .*\];/let ${v}tries = [${v}from + ${v}step];/'
mutant bug "a unit wedged in a corner never asks for a new path" src/update-units.sh \
    '/\${v}unit\.repath = true;/d'
mutant bug "paths go through standing monsters" src/block-enemies.sh \
    's/if \${v}enemy \&\& \${v}unit\.dir == Vec2::ZERO {/if false {/' 'units lockstep'
mutant bug "walking monsters block paths" src/block-enemies.sh \
    's/if \${v}enemy \&\& \${v}unit\.dir == Vec2::ZERO {/if ${v}enemy {/'
mutant bug "rivals' units block each other's paths" src/block-enemies.sh \
    's/let \${v}enemy = .*;/let ${v}enemy = ${v}unit.owner != ${!owner};/'
mutant bug "only the cell under a monster's feet blocks paths" src/block-enemies.sh \
    's/ [-+] UNIT_RADIUS)/)/g'
mutant bug "trees off the screen's top-left are drawn" src/draw-world.sh \
    '/^ *\&\& \${v}left > -2\.0 \* TILE$/d; /^ *\&\& \${v}bottom > -TILE$/d'
mutant bug "a unit is drawn before its sprite has a frame" src/draw-world.sh \
    's/if \${v}unit\.frame\.w > 0\.0 {/if true {/'
mutant bug "trees aren't drawn" src/draw-world.sh \
    's/if \${v}near {/if false {/'
mutant bug "trees aren't drawn back to front" src/draw-world.sh \
    's/(\${v}bottom + \${!view}\.y, \${v}which,/(0.0, ${v}which,/'
mutant bug "trees ignore the view" src/draw-world.sh \
    's/TILE \/ 2\.0 - 96\.0 - \${!view}\.x,/TILE \/ 2.0 - 96.0,/'
mutant bug "the minimap leaves out trees" src/draw-minimap.sh \
    "s/'T' => Some(Color::from_rgba(35, 70, 40, 255)),/'T' => None,/"

# ---- the king's forest ----
mutant bug "the lairs are empty" src/world-reset.sh \
    's/in \${v}lair\.monsters\.iter() {/in ${v}lair.monsters.iter().take(0) {/'
mutant bug "monsters belong to the rival" src/world-reset.sh \
    's/owner: MONSTERS,/owner: 1,/'
mutant bug "monsters share an id" src/world-reset.sh \
    's/^                id: \${!world}\.next_id,$/                id: 2,/'
mutant bug "a lair's props don't block the ground" src/world-reset.sh \
    's/if \${v}block\.w > 0\.0 {/if false {/'
mutant bug "the rival's second house can land on the edge's trees" maps/winters-edge.ron \
    's/Build(house, Vec2(-170\.0, 330\.0))/Build(house, Vec2(-300.0, 330.0))/' lockstep
mutant bug "the forest grows where the rival builds" maps/winters-edge.ron \
    's/"TT\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.TTT",/"TT..........TTTTTTTT.........................................TTT",/' lockstep
mutant bug "there's another gap in the forest" maps/winters-edge.ron \
    's/"TTT\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.TTTTTTTTTTT\.\.TTTTTTTTTTT\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.TTT",/"TTT.................T..TTTTTTTT..TTTTTTTTTTT.................TTT",/; s/"TT\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.TTTTTTTTTTTT\.\.\.\.TTTTTTTTTTTT\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.\.TT",/"TT................TTT..TTTTTTT....TTTTTTTTTTTT................TT",/' lockstep
mutant bug "monsters count for the rival's city" src/count-stats.sh \
    's/UnitKind::Bear | UnitKind::Troll | UnitKind::SlingshotGnome | UnitKind::HexShaman | UnitKind::Minotaur => {}/UnitKind::Bear | UnitKind::Troll | UnitKind::SlingshotGnome | UnitKind::HexShaman | UnitKind::Minotaur => ${!stats}[${v}owner].city_value += PAWN_COST,/'
mutant bug "monsters draw the pawn's sheets" src/unit-sheet.sh \
    's/if \${!unit}\.owner == MONSTERS {/if false {/'
mutant bug "a monster draws the goblin's sheet" src/unit-sheet.sh \
    's/\${!unit}\.kind as usize - UnitKind::TorchGoblin as usize/0/'
mutant bug "a big monster's feet are off the ground" src/draw-world.sh \
    's/(\${v}unit\.frame\.h \* 2\.0 \/ 3\.0)\.round()/128.0/'
mutant bug "monsters are drawn as the rival's units" src/draw-world.sh \
    's/unit\.owner\.min(MONSTERS)/unit.owner.min(1)/' draw_unit
mutant bug "lairs' props aren't drawn" src/draw-world.sh \
    's/in \${v}camp\.props\.iter()\.enumerate() {/in ${v}camp.props.iter().enumerate().take(0) {/'
mutant bug "lairs' props ignore the view" src/draw-world.sh \
    's/\${v}info\.offset - \${!view};/${v}info.offset;/'
mutant bug "lairs' props aren't drawn back to front" src/draw-world.sh \
    's/(\${v}camp\.pos\.y + \${v}offset\.y, \${v}lair,/(WORLD_H, ${v}lair,/'
mutant bug "monsters are red on the minimap" src/draw-minimap.sh \
    's/unit\.owner\.min(MONSTERS)/unit.owner.min(1)/'
mutant bug "the minimap doesn't mark the forest's entrances" src/draw-minimap.sh \
    's/in \${!entrances}\.iter() {/in ${!entrances}.iter().take(0) {/'

# ---- archers and towers ----
mutant bug "an upgrade is free" src/apply-command.sh \
    '/-= \${v}next\.cost;/d'
mutant bug "an upgrade starts without the gold" src/apply-command.sh \
    's/if \${v}needs_met \&\& \${!gold}\[\${!player}\] >= \${v}next\.cost {/if ${v}needs_met {/'
mutant bug "archers come without an upgraded fieldhouse" src/apply-command.sh \
    's/if \${v}needs_met \&\& \${!gold}/if ${!gold}/'
mutant bug "any fieldhouse gives archers" src/apply-command.sh \
    '/^ *\&\& building\.level >= \${v}level$/d'
mutant bug "the rival's fieldhouse gives archers" src/apply-command.sh \
    '/^ *building\.kind == \${v}kind$/{n;d}'
mutant bug "a player can upgrade the rival's building" src/apply-command.sh \
    '/building\.id == \*\${v}upgraded$/{n;d}'
mutant bug "an unfinished building upgrades" src/apply-command.sh \
    '/building\.id == \*\${v}upgraded$/{n;n;d}'
mutant bug "a building upgrades while training" src/apply-command.sh \
    '/building\.id == \*\${v}upgraded$/,/selling == 0$/{/training == 0$/d}'
mutant bug "a building upgrades while coming down" src/apply-command.sh \
    '/building\.id == \*\${v}upgraded$/,/selling == 0$/{/selling == 0$/d}'
mutant bug "a building restarts its upgrade" src/apply-command.sh \
    '/building\.id == \*\${v}upgraded$/,/selling == 0$/{/upgrading == 0$/d}'
mutant bug "a hall trains while it upgrades" src/apply-command.sh \
    '/BuildingKind::MainHall$/,/>= PAWN_COST {/{/upgrading == 0$/d}'
mutant bug "an upgrading building can be sold" src/apply-command.sh \
    '/let \${v}sellable = /,/selling == 0;$/{/upgrading == 0$/d}'
mutant bug "an upgrade is done at once" src/apply-command.sh \
    's/\${v}building\.upgrading = \${v}next\.ticks;/${v}building.upgrading = 1;/'
mutant bug "an upgrade never finishes" src/update-buildings.sh \
    's/\${v}building\.level += 1;/let _ = ();/'
mutant bug "selling loses the upgrades' gold" src/update-buildings.sh \
    's/upgrades\[\.\.\${v}gone\.level\]/upgrades[..0]/'
mutant bug "the checksum ignores levels and upgrades" src/world-checksum.sh \
    '/\${v}building\.level as u32,/d; /\${v}building\.upgrading,/d'
mutant bug "a tower needs no hall" src/models.sh \
    '/label: "Tower",/,/needs:/s/needs: Some(BuildingKind::MainHall),/needs: None,/' lockstep
mutant bug "city value leaves out upgrades" src/count-stats.sh \
    's/upgrades\[\.\.\${v}building\.level\]/upgrades[..0]/'
mutant bug "the rival never upgrades" src/rival-orders.sh \
    's/\${!orders}\.push(Command::Upgrade { building: \${v}at\.id });/let _ = ${v}at;/'
mutant bug "the rival counts every building's upgrades together" src/rival-orders.sh \
    's/(RivalOrder::Upgrade(\${v}a), RivalOrder::Upgrade(\${v}b)) => \${v}a == \${v}b,/(RivalOrder::Upgrade(_), RivalOrder::Upgrade(_)) => true,/'
mutant bug "the rival's tower goes where its warrior stands" maps/winters-edge.ron \
    's/Build(tower, Vec2(950\.0, 330\.0))/Build(tower, Vec2(650.0, 440.0))/' all
mutant bug "no upgrade button" src/hud-buttons.sh \
    's/\.filter(|_| \${v}sold\.built >= \${v}info\.build_ticks)/.filter(|_| false)/'
mutant bug "the upgrade button shows on an unfinished building" src/hud-buttons.sh \
    's/\.filter(|_| \${v}sold\.built >= \${v}info\.build_ticks)//'
mutant bug "the upgrade button isn't greyed out without the gold" src/hud-buttons.sh \
    's/\${!gold} >= \${v}next\.cost \&\& //'
mutant bug "the upgrade button isn't greyed out while busy" src/hud-buttons.sh \
    's/ \&\& \${v}idle \&\& \${v}needs_met/ \&\& ${v}needs_met/'
mutant bug "Man Tower isn't greyed out without an upgraded fieldhouse" src/hud-buttons.sh \
    's/ \&\& \${v}idle \&\& \${v}needs_met/ \&\& ${v}idle/'
mutant bug "Sell isn't greyed out while upgrading" src/hud-buttons.sh \
    's/\${v}sold\.training == 0 \&\& \${v}sold\.upgrading == 0, None, vec!\[\])/${v}sold.training == 0, None, vec![])/'
mutant bug "Train Pawn isn't greyed out while the hall upgrades" src/hud-buttons.sh \
    's/ \&\& hall\.upgrading == 0//'
mutant bug "the upgrade button orders nothing" src/update-hud.sh \
    's/=> \${!outbox}\.push(Command::Upgrade { building: \${v}upgraded }),/=> {}/'
mutant bug "the HUD doesn't name a building's level" src/draw-hud.sh \
    's/if \${v}building\.level > 0 { .* } else { \${v}info\.label };/${v}info.label;/'
mutant bug "the HUD doesn't say it's upgrading" src/draw-hud.sh \
    's/} else if \${v}building\.upgrading > 0 {/} else if false {/'
mutant bug "archers aren't drawn" src/draw-world.sh \
    's/upgrades\[\.\.\${v}building\.level\]\.iter()/upgrades[..0].iter()/' draw_unit
mutant bug "every archer is blue" src/draw-world.sh \
    's/\[\${v}building\.owner\.min(1)\]\[\${v}sheet\]/[0][${v}sheet]/' draw_unit
mutant bug "archers don't face outward" src/draw-world.sh \
    's/\${v}aim\.map_or(\${v}upgrade\.archer_flip,/${v}aim.map_or(false,/' draw_unit
mutant bug "no progress bar while upgrading" src/draw-world.sh \
    's/} else if \${v}building\.upgrading > 0 {/} else if false {/' rts_flow

# ---- fog of war ----
mutant bug "the objective ignores halls' sight" src/update-objectives.sh \
    's/if \${v}building\.owner == \${v}player {/if false {/'
mutant bug "sight reaches the whole world" src/update-fog.sh \
    's/let \${v}reach = SIGHT_RANGE + FOG_FADE \/ 2\.0;/let ${v}reach = 1.0e9;/'
mutant bug "the fog has no soft edge" src/update-fog.sh \
    's/ \/ FOG_FADE)\.clamp(0\.0, 1\.0)/ \/ 0.001).clamp(0.0, 1.0)/'
mutant bug "explored ground is forgotten" src/update-fog.sh \
    's/\*\${v}cell = \*\${v}cell || \*\${v}lit > 0\.0;/*${v}cell = *${v}lit > 0.0;/'
mutant bug "halls give no sight" src/update-fog.sh \
    's/if \${v}building\.owner == \${!me} {/if false {/'
mutant bug "rival buildings are forgotten" src/update-fog.sh \
    's/\${v}building\.seen = \${v}building\.seen || /${v}building.seen = /'
mutant bug "explored ground isn't dimmed" src/draw-fog.sh \
    's/FOG_DIM \* (1\.0 - \${v}lit)/(1.0 - ${v}lit)/'
mutant bug "the fog ignores the view" src/draw-fog.sh \
    's/-\${!view}\.x,/0.0,/'
mutant bug "rival units in the fog are drawn" src/draw-world.sh \
    's/if \${v}u\.owner == \${!me} || \${v}in_sight {/if true {/'
mutant bug "unseen rival buildings are drawn" src/draw-world.sh \
    's/if \${v}b\.owner == \${!me} || \${v}b\.seen {/if true {/'
mutant bug "the minimap shows rival units in the fog" src/draw-minimap.sh \
    's/unit\.owner == \${!me} || \${!light}/true || ${!light}/'
mutant bug "the minimap shows unseen rival buildings" src/draw-minimap.sh \
    's/building\.owner == \${!me} || building\.seen/true/'
mutant bug "the minimap has no fog" src/draw-minimap.sh \
    's/dest_size: Some(vec2(\${v}map\.w, \${v}map\.h)),/dest_size: Some(vec2(0.0, 0.0)),/'

# ---- drawing ----
mutant bug "selection rects ignore the view" src/draw-world.sh \
    's/ - \${v}pad - \${!view}\.\([xy]\),/ - ${v}pad,/'
mutant bug "running units draw the idle sheet" src/unit-sheet.sh \
    's/^        \${!unit}\.running as usize$/        0/' draw_unit
mutant bug "every unit draws in blue" src/draw-world.sh \
    's/pawn_textures}\[\${v}unit\.owner\.min(MONSTERS)\]/pawn_textures}[0]/'
mutant bug "units ignore flip" src/draw-world.sh \
    's/flip_x: \${v}unit\.flip,/flip_x: false,/'
mutant bug "a unit never takes its sprite's frame" src/update-unit-frame.sh \
    '/\${!unit}\.frame = /d'

# ---- the lockstep server's messages ----
mutant bug "a turn message doesn't advance the turn" src/net-turn-msg.sh \
    '/\${!next_send} += 1;/d'
mutant bug "turns from the server are dropped" src/net-recv.sh \
    '/\${!confirmed}\.insert/d'
mutant bug "the start message is ignored" src/net-recv.sh \
    '/\${!started} = Some/d'
mutant bug "the end message is ignored" src/net-recv.sh \
    '/\${!end_reason} = Some/d'

# ---- the offline rival ----
mutant bug "the rival ignores its steps' turns" src/rival-orders.sh \
    's/\.filter(|step| \${v}playing \&\& \${!turn} >= step\.turn)/.filter(|_| ${v}playing)/'
mutant bug "the rival builds away from the middle, left to right" src/rival-orders.sh \
    's/if \${v}start\.x > WORLD_W \/ 2\.0 { -1\.0 } else { 1\.0 }/1.0/'
mutant bug "the rival builds away from the middle, top to bottom" src/rival-orders.sh \
    's/if \${v}start\.y > WORLD_H \/ 2\.0 { -1\.0 } else { 1\.0 }/1.0/'
mutant bug "the rival pulls a busy pawn off its building" src/rival-orders.sh \
    's/ \&\& unit\.builds\.is_none());/);/'
mutant bug "the rival forgets the pawn it started with" src/rival-orders.sh \
    's/if \${v}kind == UnitKind::Pawn { 1 } else { 0 }/0/'
mutant bug "the rival doesn't count what's training" src/rival-orders.sh \
    's/(\${v}units + \${v}training)/${v}units/'
mutant bug "the rival counts every step as the same" src/rival-orders.sh \
    's/=> \${v}a == \${v}b,/=> true,/'
mutant bug "the rival works on its last step not done" src/rival-orders.sh \
    's/if \${v}step\.is_none() \&\& /if /'
mutant bug "the rival overfills a house" src/rival-orders.sh \
    's/ || \${v}living < HOUSE_VILLAGERS)/ || true)/'
mutant bug "the rival buys no villagers" src/rival-orders.sh \
    's/(UnitKind::Villager, Some(\${v}house)) => .*$/_ => {}/'
mutant bug "a player's start isn't kept" src/world-reset.sh \
    '/\${!world}\.start\[\${v}owner\] = \${v}pos;/d'
mutant bug "the checksum ignores where players started" src/world-checksum.sh \
    '/\.start\[1\]\.x\.to_bits(),/d'
mutant bug "the checksum ignores monsters killed" src/world-checksum.sh \
    '/\.monsters_killed\[0\],/d'

# ---- the end-game stats ----
mutant bug "villagers aren't appraised" src/count-stats.sh \
    's/VILLAGER_COST + VILLAGER_APPRAISAL/VILLAGER_COST/'
mutant bug "an unfinished house counts as protected" src/count-stats.sh \
    's/ \&\& \${v}building\.built >= \${v}info\.build_ticks {/ {/'
mutant bug "the stats ignore monsters killed" src/count-stats.sh \
    '/monsters_killed = \${!monsters_killed}/d'
mutant bug "buildings aren't in the city value" src/count-stats.sh \
    '/\.city_value += \${v}info\.cost;/d'
mutant bug "pawns aren't in the city value" src/count-stats.sh \
    's/\.city_value += PAWN_COST,/.city_value += 0,/'
mutant bug "warriors aren't in the city value" src/count-stats.sh \
    's/\.city_value += WARRIOR_COST,/.city_value += 0,/'
mutant bug "the stats give every unit to player 0" src/count-stats.sh \
    's/let \${v}owner = \${v}unit\.owner\.min(1);/let ${v}owner = 0;/'
mutant bug "the stats panel never closes" src/update-stats.sh \
    's/\${!stats_open} = \${v}on_toggle \&\& !\${!stats_open};/${!stats_open} = ${v}on_toggle || ${!stats_open};/'
mutant bug "a click on the open stats panel reaches the map" src/update-stats.sh \
    's/\${!took} = \${v}on_toggle || \${!stats_open};/${!took} = ${v}on_toggle;/' "stats rts_flow"
mutant bug "the stats panel shows player 0's as yours" src/draw-stats.sh \
    's/let \${v}mine = \${!stats}\[\${!me}\.min(1)\];/let ${v}mine = ${!stats}[0];/'
mutant bug "the stats panel shows while closed" src/draw-stats.sh \
    's/if \${!stats_open} {/if true {/'
mutant bug "the stats panel doesn't shrink on a phone" src/draw-stats.sh \
    's/let \${v}scale = .*;/let ${v}scale = 1.0;/'

# ---- the warrior path ----
mutant bug "a barracks needs no fieldhouse" src/models.sh \
    's/needs: Some(BuildingKind::Fieldhouse),/needs: None,/' lockstep
mutant bug "a fieldhouse needs no house" src/models.sh \
    '/label: "Training Fieldhouse",/,/needs:/s/needs: Some(BuildingKind::House),/needs: Some(BuildingKind::MainHall),/' lockstep
mutant bug "a house brings no free villager" src/update-buildings.sh \
    's/if \${v}building\.kind == BuildingKind::House {$/if false {/'
mutant bug "a sold house's free villager stays" src/update-buildings.sh \
    '/\${!units}\.retain(|unit| unit\.home != Some(\${v}id));/d'
mutant bug "the free villager adds to a house's sell time" src/apply-command.sh \
    's/\.count() as u32)\.saturating_sub(1);/.count() as u32);/'
mutant bug "the free villager counts as bought" src/update-objectives.sh \
    's/\.count() >= 2$/.count() >= 1/'
mutant bug "a warrior costs nothing" src/apply-command.sh \
    '/-= WARRIOR_COST;/d'
mutant bug "a warrior trains at once" src/apply-command.sh \
    's/\${v}building\.training = WARRIOR_TRAIN_TICKS;/${v}building.training = 1;/'
mutant bug "a barracks trains while it's busy" src/apply-command.sh \
    '/BuildingKind::Barracks$/,/>= WARRIOR_COST {/{/training == 0$/d}'
mutant bug "any building trains warriors" src/apply-command.sh \
    '/\&\& \${v}building\.kind == BuildingKind::Barracks$/d'
mutant bug "a warrior is sent to build" src/apply-command.sh \
    's/\${v}site\.filter(|_| \${v}unit\.kind == UnitKind::Pawn)/${v}site/'
mutant bug "warriors can't be moved" src/apply-command.sh \
    's/ \&\& \${v}unit\.kind != UnitKind::Villager {/ \&\& ${v}unit.kind == UnitKind::Pawn {/'
mutant bug "a barracks trains pawns" src/update-buildings.sh \
    's/target: \${v}pos, kind: \${v}kind, \.\.NEW_PAWN/target: ${v}pos, ..NEW_PAWN/'
mutant bug "a fieldhouse trains pawns" src/models.sh \
    '/label: "Training Fieldhouse",/,/trains:/s/trains: None,/trains: Some(UnitKind::Pawn),/' lockstep
mutant bug "a finished fieldhouse doesn't count" src/update-objectives.sh \
    's/\${!objectives}\[\${v}player\] |= OBJ_BUILD_FIELDHOUSE;/let _ = ();/'
mutant bug "an unfinished barracks counts as built" src/update-objectives.sh \
    's/building\.kind == BuildingKind::Barracks \&\& building\.owner == \${v}player \&\& building\.built >= BUILDING_INFO\[building\.kind as usize\]\.build_ticks/building.kind == BuildingKind::Barracks \&\& building.owner == ${v}player/'
mutant bug "the rival's warrior counts" src/update-objectives.sh \
    's/unit\.kind == UnitKind::Warrior \&\& unit\.owner == \${v}player/unit.kind == UnitKind::Warrior/'
mutant bug "the rival trains no warrior" src/rival-orders.sh \
    's/(UnitKind::Warrior, Some(\${v}barracks)) => .*$/_ => {}/'
mutant bug "warriors can't be selected" src/update-select.sh \
    's/ \&\& \${v}hit \&\& \${v}unit\.kind != UnitKind::Villager;/ \&\& ${v}hit \&\& ${v}unit.kind == UnitKind::Pawn;/'
mutant bug "a click can't pick a warrior" src/update-select.sh \
    's/ \&\& \${v}unit\.kind != UnitKind::Villager {/ \&\& ${v}unit.kind == UnitKind::Pawn {/'
mutant bug "a warrior draws the pawn's sheets" src/unit-sheet.sh \
    's/if \${!unit}\.kind == UnitKind::Warrior {/if false {/'
mutant bug "a warrior never runs" src/unit-sheet.sh \
    's/20 + \${!unit}\.running as usize/20/'
mutant bug "warriors get no Move" src/hud-buttons.sh \
    's/^    if \${v}units {$/    if ${v}pawns {/'
mutant bug "Train Warrior shows on an unfinished barracks" src/hud-buttons.sh \
    's/let \${v}barracks = \${v}selected_of(BuildingKind::Barracks);/let ${v}barracks: Vec<\&Building> = ${!buildings}.iter().filter(|building| building.selected \&\& building.owner == ${!me} \&\& building.kind == BuildingKind::Barracks).collect();/'
mutant bug "Train Warrior isn't greyed out while training" src/hud-buttons.sh \
    's/barracks\.training == 0 \&\& barracks\.selling/barracks.selling/'
mutant bug "Train Warrior isn't greyed out without the gold" src/hud-buttons.sh \
    's/\${!gold} >= WARRIOR_COST \&\& //'
mutant bug "the buttons stay in two rows" src/hud-buttons.sh \
    's/if \${v}wanted\.len() > 4 { 3 } else { 2 }/2/'
mutant bug "Train Warrior orders nothing" src/update-hud.sh \
    's/\${!outbox}\.extend(\${v}button\.targets\.iter()\.map(|barracks| Command::TrainWarrior { barracks: \*barracks }))/()/'
mutant bug "the HUD doesn't count warriors" src/draw-hud.sh \
    's/"1 Warrior"\.to_string()/"Nothing selected".to_string()/; s/format!("{} Warriors", \${v}warriors)/"Nothing selected".to_string()/'

# ---- the village economy (neighbor-houses.sh, update-villagers.sh, house-plots.sh,
# snap-plot.sh, draw-placement.sh, update-placement.sh, bulk buying, double click) ----
mutant bug "any player's house is a neighbor" src/neighbor-houses.sh \
    's/other\.owner == house\.owner \&\& //'
mutant bug "a house still going up is a neighbor" src/neighbor-houses.sh \
    's/building\.kind == BuildingKind::House \&\& building\.built >= BUILDING_INFO\[building\.kind as usize\]\.build_ticks/building.kind == BuildingKind::House/'
mutant bug "a neighbor is above, not beside" src/neighbor-houses.sh \
    's/vec2(NEIGHBOR_GAP, 0\.0)/vec2(0.0, NEIGHBOR_GAP)/g'
mutant bug "a house near the plot is a neighbor" src/neighbor-houses.sh \
    's/other\.pos == house\.pos + vec2(NEIGHBOR_GAP, 0\.0)/other.pos.distance(house.pos + vec2(NEIGHBOR_GAP, 0.0)) < 2.0/'
mutant bug "only a neighbor on the right counts" src/neighbor-houses.sh \
    's/ || other\.pos == house\.pos - vec2(NEIGHBOR_GAP, 0\.0)//'
mutant bug "a neighbor doesn't speed up the work" src/update-villagers.sh \
    's/let \${v}work_turns = if \${v}quick { NEIGHBOR_WORK_TURNS } else { WORK_TURNS };/let ${v}work_turns = WORK_TURNS;/'
mutant bug "a neighbor doesn't speed up the rest" src/update-villagers.sh \
    's/let \${v}rest_turns = if \${v}quick { NEIGHBOR_REST_TURNS } else { REST_TURNS };/let ${v}rest_turns = REST_TURNS;/'
mutant bug "villagers ignore their neighbors" src/update-villagers.sh \
    's/let \${v}quick = \${!neighbors}\.contains(\&\${v}house\.id);/let ${v}quick = false;/'
mutant bug "plots beside the rival's houses" src/house-plots.sh \
    's/if \${v}house\.owner == \${!me} \&\& /if /'
mutant bug "plots beside a house still going up" src/house-plots.sh \
    's/ \&\& \${v}finished {/ {/'
mutant bug "a plot between two houses is listed twice" src/house-plots.sh \
    's/if !\${!plots}\.contains(\&\${v}plot) {/if true {/'
mutant bug "plots while placing any building" src/house-plots.sh \
    's/if \${!placing} == Some(BuildingKind::House) {/if ${!placing}.is_some() {/'
mutant bug "the ghost never snaps" src/snap-plot.sh \
    's/\.filter(|plot| plot\.distance(\${v}mouse) <= SNAP_RADIUS)/.filter(|_| false)/'
mutant bug "the ghost snaps from any distance" src/snap-plot.sh \
    's/\.filter(|plot| plot\.distance(\${v}mouse) <= SNAP_RADIUS)/.filter(|_| true)/'
mutant bug "a snapped ghost doesn't glow gold" src/draw-placement.sh \
    's/} else if \${!ghost_snapped} {/} else if false {/'
mutant bug "the plots aren't drawn" src/draw-placement.sh \
    's/for \${v}plot in \${!plots}\.iter() {/for ${v}plot in ${!plots}.iter().filter(|_| false) {/'
mutant bug "the plots are drawn out of the view" src/draw-placement.sh \
    's/\${v}plot\.x - \${!view}\.x + ROW_HOUSE_GROUND\.x/${v}plot.x + ROW_HOUSE_GROUND.x/'
mutant bug "Train Pawn trains at the first hall only" src/update-hud.sh \
    's/targets\.iter()\.map(|hall|/targets.iter().take(1).map(|hall|/'
mutant bug "Buy Villager buys in the first house only" src/update-hud.sh \
    's/targets\.iter()\.map(|house|/targets.iter().take(1).map(|house|/'
mutant bug "Buy Villager is greyed out unless every house is free" src/hud-buttons.sh \
    's/let \${v}enabled = \${!gold} >= VILLAGER_COST \&\& !\${v}free\.is_empty();/let ${v}enabled = ${!gold} >= VILLAGER_COST \&\& ${v}free.len() == ${v}houses.len();/'
mutant bug "the bar follows the building done last" src/hud-buttons.sh \
    's/if soonest\.is_none_or(|soonest| wait\.0 < soonest\.0)/if soonest.is_none_or(|soonest| wait.0 > soonest.0)/'
mutant bug "the gold bar ignores a neighbor's faster tribute" src/hud-buttons.sh \
    's/{ NEIGHBOR_TRIBUTE_TURNS } else { TRIBUTE_TURNS };/{ TRIBUTE_TURNS } else { TRIBUTE_TURNS };/'
mutant bug "the HUD doesn't say a house has a neighbor" src/draw-hud.sh \
    's/let \${v}neighbor = if \${!neighbors}\.contains(\&\${v}building\.id) {/let ${v}neighbor = if false {/'
mutant bug "no double click" src/update-select.sh \
    's/\.is_some_and(|(id, at)| Some(id) == /.is_some_and(|(id, at)| false \&\& Some(id) == /'
mutant bug "a double click selects every kind" src/update-select.sh \
    's/\${v}building\.kind == \${v}kind \&\& \${v}picture\.overlaps(\&\${v}screen)/${v}picture.overlaps(\&${v}screen)/'
mutant bug "a double click selects off screen" src/update-select.sh \
    's/\${v}building\.kind == \${v}kind \&\& \${v}picture\.overlaps(\&\${v}screen)/${v}building.kind == ${v}kind/'
mutant bug "a double click has no time limit" src/update-select.sh \
    's/ \&\& \${v}now - at <= DOUBLE_CLICK_SECS//'
mutant bug "a double click on two buildings" src/update-select.sh \
    's/|(id, at)| Some(id) == \${v}clicked \&\& /|(_id, at)| ${v}clicked.is_some() \&\& /'

# ---- row houses, and the village's work showing (can-place.sh, apply-command.sh,
# update-villagers.sh, anim-pace.sh, watch-tribute.sh, draw-tribute.sh) ----
mutant bug "a house on a plot needs its whole yard clear" src/can-place.sh \
    's/let \${v}clearances = if \${v}on_plot {/let ${v}clearances = if false {/'
mutant bug "a house on a plot needs only its footprint clear" src/can-place.sh \
    's/vec!\[\${v}hitbox, ROW_YARD\]/vec![${v}hitbox]/'
mutant bug "a house on a plot gets a side yard" src/apply-command.sh \
    's/if \${v}on_plot { ROW_YARD_SLOTS\.to_vec() }/if false { ROW_YARD_SLOTS.to_vec() }/'
mutant bug "every house gets a row yard" src/apply-command.sh \
    's/if \${v}on_plot { ROW_YARD_SLOTS\.to_vec() }/if true { ROW_YARD_SLOTS.to_vec() }/'
mutant bug "a neighbor house's villagers don't walk faster" src/update-villagers.sh \
    's/\${v}unit\.speed = if \${v}quick { NEIGHBOR_SPEED } else { UNIT_SPEED };/${v}unit.speed = UNIT_SPEED;/'
mutant bug "a villager's speed isn't in the checksum" src/world-checksum.sh \
    '/\${v}unit\.speed\.to_bits(),/d'
mutant bug "villagers animate at the frame's pace" src/anim-pace.sh \
    's/if \${!unit}\.kind == UnitKind::Villager {/if false {/'
mutant bug "every unit animates at its speed's pace" src/anim-pace.sh \
    's/if \${!unit}\.kind == UnitKind::Villager {/if true {/'
mutant bug "no tribute pops up" src/watch-tribute.sh \
    's/if \${v}unit\.tribute > \${v}before {/if false {/'
mutant bug "a tribute pops up every frame" src/watch-tribute.sh \
    's/if \${v}unit\.tribute > \${v}before {/if ${v}unit.tribute >= ${v}before {/'
mutant bug "the rival's tribute pops up" src/watch-tribute.sh \
    's/unit\.owner == \${!me} \&\& unit\.kind == UnitKind::Villager/unit.kind == UnitKind::Villager/'
mutant bug "a tribute pop stays" src/watch-tribute.sh \
    's/\.retain(|(_, at)| \${!now} - at < TRIBUTE_POP_SECS);/.retain(|_| true);/'
mutant bug "a tribute pop doesn't float up" src/draw-tribute.sh \
    's/ - 48\.0 \* \${v}age//'
mutant bug "a tribute pop doesn't fade" src/draw-tribute.sh \
    's/let \${v}alpha = 1\.0 - \${v}age;/let ${v}alpha = 1.0;/'
mutant bug "a tribute pop isn't in the view" src/draw-tribute.sh \
    's/\${v}at\.x - \${!view}\.x/${v}at.x/'

# ---- paying on delivery, the quicker houses first, the pop's shadow and
# double-clicking units (update-villagers.sh, models.sh, hud-buttons.sh,
# draw-tribute.sh, update-select.sh) ----
mutant bug "a villager home with its load doesn't pay" src/update-villagers.sh \
    's/if \${v}unit\.carrying {/if false {/'
mutant bug "a villager home with nothing pays" src/update-villagers.sh \
    's/if \${v}unit\.carrying {/if true {/'
mutant bug "a hammer doesn't pay" src/update-villagers.sh \
    's/if \${v}unit\.tool == Tool::Hammer {/if false {/'
mutant bug "every villager pays as it's done working" src/update-villagers.sh \
    's/if \${v}unit\.tool == Tool::Hammer {/if true {/'
mutant bug "a tribute paid isn't counted" src/update-villagers.sh \
    '/\${v}unit\.tribute += 1;/d'
mutant bug "the sheep stays away ten seconds" src/models.sh \
    's/const SHEEP_AWAY_TURNS: u32 = NEIGHBOR_REST_TURNS;/const SHEEP_AWAY_TURNS: u32 = 100;/' village
mutant bug "Buy Villager buys in building order" src/hud-buttons.sh \
    '/\${v}houses\.sort_by_key(|building| !\${!neighbors}\.contains(&building\.id));/d'
mutant bug "the gold bar ignores the walk it's on" src/hud-buttons.sh \
    's/let \${v}leg = ((unit\.target - unit\.pos)\.length() \/ (unit\.speed \* TICK_SECS \* TICKS_PER_TURN as f32))\.ceil() as u32;/let ${v}leg = 0u32;/'
mutant bug "the gold bar ignores a villager's speed" src/hud-buttons.sh \
    's/(unit\.speed \* TICK_SECS \* TICKS_PER_TURN as f32)/(UNIT_SPEED * TICK_SECS * TICKS_PER_TURN as f32)/'
mutant bug "the gold bar reckons a hammer as carrying a load" src/hud-buttons.sh \
    's/match (unit\.chore, unit\.tool == Tool::Hammer) {/match (unit.chore, false) {/'
mutant bug "the gold bar reckons a villager resting without its walks" src/hud-buttons.sh \
    's/(Chore::Resting, false) => unit\.timer + \${v}walk + \${v}work + \${v}walk,/(Chore::Resting, false) => unit.timer + ${v}work,/'
mutant bug "the gold bar reckons a villager that ran home as carrying" src/hud-buttons.sh \
    's/(Chore::ToHome, false) if unit\.carrying => \${v}leg,/(Chore::ToHome, false) => ${v}leg,/'
mutant bug "the gold bar reckons a neighbor house's round as a lone one's" src/hud-buttons.sh \
    's/let \${v}work = if \${v}quick { NEIGHBOR_WORK_TURNS } else { WORK_TURNS };/let ${v}work = WORK_TURNS;/'
mutant bug "a tribute pop has no shadow" src/draw-tribute.sh \
    '/draw_text(&\${v}text, \${v}x + TRIBUTE_SHADOW/d'
mutant bug "a tribute pop's shadow isn't offset" src/draw-tribute.sh \
    's/\${v}x + TRIBUTE_SHADOW, \${v}y + TRIBUTE_SHADOW/${v}x, ${v}y/'
mutant bug "a tribute pop's shadow doesn't fade" src/draw-tribute.sh \
    's/0\.85 \* \${v}alpha/0.85/'
mutant bug "a tribute pop's shadow is drawn over it" src/draw-tribute.sh \
    '/draw_text(&\${v}text, \${v}x + TRIBUTE_SHADOW/{h;d};/draw_text(&\${v}text, \${v}x, \${v}y,/G'
mutant bug "a double click on a unit selects just it" src/update-select.sh \
    's/if let Some(\${v}kind) = \${v}double_unit_kind {/if let Some(${v}kind) = None::<UnitKind> {/'
mutant bug "a double click on a unit selects its kind off screen" src/update-select.sh \
    's/\${v}unit\.kind == \${v}kind \&\& \${v}rect\.overlaps(&\${v}screen)/${v}unit.kind == ${v}kind/'
mutant bug "a double click on a unit selects every kind" src/update-select.sh \
    's/\${v}unit\.kind == \${v}kind \&\& \${v}rect\.overlaps(&\${v}screen)/${v}rect.overlaps(\&${v}screen)/'

# ---- a row of houses matching, linked by fences (apply-command.sh,
# draw-world.sh) ----
mutant bug "a row house gets a picture of its own" src/apply-command.sh \
    's/\${v}plot_neighbor\.map_or((\${v}picks\[0\] % 3) as u8, |neighbor| neighbor\.variant)/(${v}picks[0] % 3) as u8/'
mutant bug "neighbor houses aren't linked" src/draw-world.sh \
    's/let \${v}linked = /let ${v}linked = false \&\& /'
mutant bug "a house going up beside a neighbor is linked" src/draw-world.sh \
    's/^\( *\)\${!neighbors}\.contains(&building\.id)$/\1true/'
mutant bug "an unseen rival pair is linked" src/draw-world.sh \
    '/^ *\&\& (\(building\|\${v}b\)\.owner == \${!me} || \(building\|\${v}b\)\.seen)$/d'
mutant bug "the link fence isn't by the houses' backs" src/draw-world.sh \
    's/\${v}b\.pos\.y + NEIGHBOR_FENCE_Y - \${!view}\.y/${v}b.pos.y - ${!view}.y/'
mutant bug "the link fence is sorted by the houses' feet" src/draw-world.sh \
    's/\${v}b\.pos\.y + NEIGHBOR_FENCE_Y + TILE, \${v}link/${v}b.pos.y, ${v}link/'
mutant bug "the link fence's ends are swapped" src/draw-world.sh \
    's/\[2usize, 1\]/[1usize, 2]/'
mutant bug "the link fence's pieces overlap" src/draw-world.sh \
    's/ + \${v}k as f32 \* TILE - \${!view}\.x/ - ${!view}.x/'
mutant bug "the link fence runs to the left" src/draw-world.sh \
    's/building\.pos == \${v}b\.pos + vec2(NEIGHBOR_GAP, 0\.0)/building.pos == ${v}b.pos - vec2(NEIGHBOR_GAP, 0.0)/'

# ---- Winter's Edge's overrun homesteads (the map, models.sh) ----
mutant bug "the homesteads aren't fenced" maps/winters-edge.ron \
    's/FFFF/..../g' lockstep
mutant bug "a homestead's fence has no gap" maps/winters-edge.ron \
    's/FF\.F/FFFF/' lockstep
mutant bug "Winter's Edge has no homesteads" maps/winters-edge.ron \
    '/(Rubble, /d' lockstep
mutant bug "the rubble doesn't block" src/models.sh \
    '/House_Destroyed",/,/block:/s/block: Rect::new(-56.0, -40.0, 112.0, 40.0)/block: Rect::new(0.0, 0.0, 0.0, 0.0)/' lockstep
mutant bug "the skull blocks" src/models.sh \
    '/Bones_03",/,/block:/s/block: Rect::new(0.0, 0.0, 0.0, 0.0)/block: Rect::new(-24.0, -32.0, 48.0, 32.0)/' lockstep
mutant bug "the scorched floor hangs from its bottom" src/models.sh \
    '/Terrain\/Tileset\/Shadow",/,/offset:/s/offset: Vec2::new(-96.0, -48.0)/offset: Vec2::new(-96.0, -150.0)/' draw_unit

# ---- the save game (save-game.sh, read-save.sh, apply-save.sh) ----
mutant bug "a save leaves out the grid" src/save-game.sh \
    's/blocked: \${!world}\.grid\.blocked\.clone(),/blocked: vec![false; GRID_W * GRID_H],/'
mutant bug "a save leaves out the explored fog" src/save-game.sh \
    's/explored: \${!world}\.explored\.clone(),/explored: vec![false; FOG_W * FOG_H],/'
mutant bug "a save leaves out the turns to come" src/save-game.sh \
    's/confirmed: \${!confirmed}\.iter()\.map(|(turn, cmds)| (\*turn, cmds\.clone()))\.collect(),/confirmed: vec![],/'
mutant bug "a loaded game's grid isn't restored" src/apply-save.sh \
    '/\${!world}\.grid\.blocked = /d'
mutant bug "a loaded game's fog isn't restored" src/apply-save.sh \
    '/\${!world}\.explored = /d'
mutant bug "a loaded game's view isn't restored" src/apply-save.sh \
    '/\${!world}\.view = /d'
mutant bug "a loaded game's gold isn't restored" src/apply-save.sh \
    '/\${!world}\.gold = /d'
mutant bug "a loaded game's random numbers aren't restored" src/apply-save.sh \
    '/\${!world}\.rng = /d'
mutant bug "a loaded game's lockstep counters aren't restored" src/apply-save.sh \
    '/\${!tick} = /d'
mutant bug "a loaded game's turns to come aren't restored" src/apply-save.sh \
    '/\${!confirmed} = /d'
mutant bug "another game's file is read as a save" src/read-save.sh \
    's/== Some(SAVE_GAME);/.is_some() || true;/'
mutant bug "a save's version isn't checked" src/read-save.sh \
    's/} else if \${v}version != Some(SAVE_VERSION as u64) {/} else if false {/'
mutant bug "a save's map is never missing" src/read-save.sh \
    's/Some(Ok(save)) if !\${!known}\.iter()\.any(|(name, _)| \*name == save\.map) => {/Some(Ok(save)) if false => {/'
mutant bug "a save's map is never changed" src/read-save.sh \
    's/ \&\& \*hash == save\.map_hash) => {/) => {/'
mutant bug "a save's player isn't range-checked" src/read-save.sh \
    's/if save\.me < 2$/if true/'
mutant bug "a save's grid size isn't checked" src/read-save.sh \
    '/&& save\.blocked\.len() == GRID_W \* GRID_H$/d'
mutant bug "a save's fog size isn't checked" src/read-save.sh \
    's/&& save\.explored\.len() == FOG_W \* FOG_H =>/=>/'
mutant bug "a save doesn't record its map's hash" src/save-game.sh \
    's/map_hash: \${!map_hash},/map_hash: 0,/'

# ---- the map files (read-map.sh, map-hash.sh, agree-map.sh) ----
mutant bug "a map file's parse error doesn't name it" src/read-map.sh \
    's/Err(\${v}error) => Err(format!("{}: {}", \${!file}, \${v}error)),/Err(${v}error) => Err(${v}error),/'
mutant bug "a map needs no name" src/read-map.sh \
    's/if \${v}map\.name\.trim()\.is_empty() {/if false {/'
mutant bug "two maps can share a name" src/read-map.sh \
    's/if \${!maps}\.iter()\.any(|other| other\.name == \${v}map\.name) {/if false {/'
mutant bug "a map can have one spawn" src/read-map.sh \
    's/if \${v}map\.spawns\.len() < 2 {/if ${v}map.spawns.len() < 1 {/'
mutant bug "a spawn can be outside the world" src/read-map.sh \
    's/if !\${v}inside(\*\${v}spawn) {/if false {/'
mutant bug "a map can have too many rows" src/read-map.sh \
    's/if \${v}map\.tiles\.len() > (WORLD_H \/ TILE) as usize {/if false {/'
mutant bug "a map can't fill the world's rows" src/read-map.sh \
    's/if \${v}map\.tiles\.len() > (WORLD_H \/ TILE) as usize {/if ${v}map.tiles.len() >= (WORLD_H \/ TILE) as usize {/'
mutant bug "a lair can be outside the world" src/read-map.sh \
    's/if !\${v}inside(\${v}lair\.pos) {/if false {/'
mutant bug "a lair can hold a player's unit" src/read-map.sh \
    's/if !\${v}is_monster(\*\${v}kind) {/if false {/'
mutant bug "a lair's monster can be outside the world" src/read-map.sh \
    '/lair\.monsters\.iter() {$/,/lair\.props\.iter() {$/s/if !\${v}inside(\${v}lair\.pos + \*\${v}offset) {/if false {/'
mutant bug "a lair's prop can be outside the world" src/read-map.sh \
    '/lair\.props\.iter() {$/,/landmarks\.iter() {$/s/if !\${v}inside(\${v}lair\.pos + \*\${v}offset) {/if false {/'
mutant bug "a torch goblin isn't a monster" src/read-map.sh \
    's/kind as usize >= UnitKind::TorchGoblin as usize;/kind as usize > UnitKind::TorchGoblin as usize;/'
mutant bug "the world has no left edge for a map" src/read-map.sh \
    's/pos\.x >= 0\.0 \&\& //'
mutant bug "the world has no right edge for a map" src/read-map.sh \
    's/pos\.x <= WORLD_W \&\& //'
mutant bug "the world has no top edge for a map" src/read-map.sh \
    's/pos\.y >= 0\.0 \&\& //'
mutant bug "the world has no bottom edge for a map" src/read-map.sh \
    's/ \&\& pos\.y <= WORLD_H;/;/'
mutant bug "a landmark can be outside the world" src/read-map.sh \
    's/if !\${v}inside(\*\${v}pos) {/if false {/'
mutant bug "an entrance can be outside the world" src/read-map.sh \
    's/if !\${v}inside(\*\${v}entrance) {/if false {/'
mutant bug "a boss can be in no lair" src/read-map.sh \
    's/if \${v}boss\.lair >= \${v}lairs {/if false {/'
mutant bug "a boss can be a player's unit" src/read-map.sh \
    's/if !\${v}is_monster(\${v}boss\.kind) {/if false {/'
mutant bug "a raid can come from no lair" src/read-map.sh \
    's/if \${v}raid\.lair >= \${v}lairs {/if false {/'
mutant bug "a raid can come on a night past the last" src/read-map.sh \
    's/if \${v}raid\.night >= NIGHTS\.len() {/if ${v}raid.night > NIGHTS.len() {/'
mutant bug "an objective can clear a lair past the last" src/read-map.sh \
    's/Objective::ClearLair(\${v}lair) if \${v}lair >= \${v}lairs => {/Objective::ClearLair(${v}lair) if ${v}lair > ${v}lairs => {/'
mutant bug "an objective can survive no nights" src/read-map.sh \
    '/Objective::Survive(0) => /d'
mutant bug "the rival can train anything" src/read-map.sh \
    's/if !matches!(\${v}kind, UnitKind::Pawn | UnitKind::Villager | UnitKind::Warrior) {/if false {/'
mutant bug "a map's hash ignores the map" src/map-hash.sh \
    's/let \${v}text = ron::to_string(&\${!map})\.unwrap_or_default();/let ${v}text = String::new();/'
mutant bug "a quick match plays The Outer Gates" src/agree-map.sh \
    's/None => Ok(0),/None => Ok(1),/'
mutant bug "another copy of the host's map is played" src/agree-map.sh \
    's/ \&\& \*hash == \${v}hash));/));/'
mutant bug "the agreed map is found by its place, not its name" src/agree-map.sh \
    's/Ok(\${v}mine\.unwrap_or(0))/Ok(1)/'
mutant bug "the host reads the guest's reason" src/agree-map.sh \
    's/} else if !\${v}has(\${!me}\.min(1)) \&\& \${v}picker != \${!me} {/} else if !${v}has(${!me}.min(1)) \&\& ${v}picker == ${!me} {/'
mutant bug "a guest's other copy is called missing" src/agree-map.sh \
    's/Err(if \${v}named(\${!me}\.min(1)) {/Err(if false {/'
mutant bug "a host's friend's other copy is called missing" src/agree-map.sh \
    's/Err(if \${v}named(\${v}other) {/Err(if false {/'
mutant bug "the selection is saved" src/models.sh \
    '/^        #\[serde(skip)\]$/{N;s/^        #\[serde(skip)\]\n\(        selected: bool, \/\/ local to this player\)/\1/}' lockstep
mutant bug "the hitboxes aren't saved" src/models.sh \
    's/#\[serde(with = "RectDef")\]/#[serde(skip)]/' lockstep
mutant bug "the save's shape changes with no new version" src/models.sh \
    's/^        outcome_seen: bool,$/        #[serde(rename = "seen_outcome")]\n        outcome_seen: bool,/' lockstep

# ---- the pause screen (update-pause.sh, pause-buttons.sh, pause-button.sh) ----
mutant bug "Escape on the pause screen doesn't resume" src/update-pause.sh \
    's/ || is_key_pressed(KeyCode::Space) || \${v}escape {/ || is_key_pressed(KeyCode::Space) {/'
mutant bug "Leave leaves without asking" src/update-pause.sh \
    's/^            \${!confirming} = true;$/            ${!leave} = true;/'
mutant bug "Escape while asking doesn't go back" src/update-pause.sh \
    's/Some(MenuAction::Stay) || \${v}escape {/Some(MenuAction::Stay) {/'
mutant bug "Escape while asking leaves" src/update-pause.sh \
    's/} else if \${!pressed} == Some(MenuAction::ConfirmLeave) {/} else if \${!pressed} == Some(MenuAction::ConfirmLeave) || true {/'
mutant bug "Stay doesn't go back" src/update-pause.sh \
    's/} else if \${!pressed} == Some(MenuAction::Stay) || \${v}escape {/} else if ${v}escape {/'
mutant bug "Leave, asked, doesn't leave" src/update-pause.sh \
    's/^        \${!leave} = true;$/        ${!leave} = false;/'
mutant bug "an online game offers to save" src/pause-buttons.sh \
    's/(false, true) => vec!\[("Resume", MenuAction::Resume), /(false, true) => vec![("Resume", MenuAction::Resume), ("Save game", MenuAction::Save), /'
mutant bug "an online game offers to save and leave" src/pause-buttons.sh \
    's/(true, true) => vec!\[("Stay", MenuAction::Stay), /(true, true) => vec![("Stay", MenuAction::Stay), ("Save and leave", MenuAction::SaveAndLeave), /'
mutant bug "the pause screen's buttons overlap" src/pause-buttons.sh \
    's/\${v}top + (48\.0 + 12\.0) \* i as f32/${v}top + 12.0 * i as f32/'
mutant bug "the pause button is over the stats toggle" src/pause-button.sh \
    's/rect: Rect::new(10\.0, 14\.0, 44\.0, 44\.0),/rect: Rect::new(10.0, 40.0, 44.0, 44.0),/'
mutant bug "the pause button doesn't pause" src/pause-button.sh \
    's/action: MenuAction::Pause,/action: MenuAction::Resume,/'
mutant bug "the online status line is under the pause button" src/draw-net-status.sh \
    '0,/^        64\.0,$/s//        10.0,/'

# ---- swings in time with their blows (strike.sh, unit-sheet.sh,
# swing-frame.sh) ----
mutant bug "a swing lands at once" src/strike.sh \
    's/let \${v}swing = \${v}info\.windup + \${v}info\.swing_hit;/let ${v}swing = ${v}info.windup;/'
mutant bug "a thrower splashes where it stands too" src/strike.sh \
    's/ \&\& \${v}info\.missile\.is_none()) {/) {/'
mutant bug "a monster's swing loops while it strikes" src/unit-sheet.sh \
    's/} else if \${!swing}\.is_some() {/} else if ${!unit}.striking {/'
mutant bug "a warrior's swing loops while it strikes" src/unit-sheet.sh \
    's/UnitKind::Warrior \&\& \${!swing}\.is_some()/UnitKind::Warrior \&\& ${!unit}.striking/'
mutant bug "a swing plays on between blows" src/unit-sheet.sh \
    '/\.filter(|ticks| \*ticks < \${v}swing_len);/s/.*/    ;/'
mutant bug "a swing's frames count from its blow" src/unit-sheet.sh \
    's/Some(\${v}fights\.swing_hit + \${v}fights\.cooldown - /Some(${v}fights.cooldown - /'
mutant bug "a swing's frame isn't drawn" src/swing-frame.sh \
    's/if let Some(\${v}ticks) = \${!swing} {/if let Some(${v}ticks) = None::<u32> {/'
mutant bug "a swing plays at double speed" src/swing-frame.sh \
    's/\${v}ticks \* \${v}fps as u32 \/ 60/${v}ticks * ${v}fps as u32 \/ 30/'
mutant bug "no recovery after a blow" src/strike.sh \
    '/as it lands (or misses), its recovery starts/,+2{/cooldown = /d}'
mutant bug "a unit gone doesn't fade" src/watch-deaths.sh \
    's/if !\${!units}\.iter()\.any(|unit| unit\.id == \*\${v}id) {/if false {/'
mutant bug "every unit seen fades" src/watch-deaths.sh \
    's/if !\${!units}\.iter()\.any(|unit| unit\.id == \*\${v}id) {/if true {/'
mutant bug "a unit in the fog fades" src/watch-deaths.sh \
    's/(\${v}unit\.owner == \${!me} || \${v}in_sight) \&\& /true \&\& /'
mutant bug "the boss fades too" src/watch-deaths.sh \
    's/ \&\& !\${v}unit\.boss//'
mutant bug "a unit never drawn fades" src/watch-deaths.sh \
    's/ \&\& \${v}unit\.frame\.w > 0\.0 {/ {/'
mutant bug "a fading unit never goes" src/watch-deaths.sh \
    's/\.retain(|gone| \${!now} - gone\.at < FADE_SECS);/.retain(|_| true);/'
mutant bug "a fading unit fades from when it was first seen" src/watch-deaths.sh \
    's/\${!fading}\.push(Fading { at: \${!now}, \.\.\*\${v}last });/${!fading}.push(*${v}last);/'
mutant bug "a fading unit isn't drawn" src/draw-world.sh \
    '/units gone, fading out where they were/,+3{/order\.push/d}'
mutant bug "a fading unit doesn't fade" src/draw-world.sh \
    's/Color::new(\${v}shade, \${v}shade, \${v}shade, \${v}left)/Color::new(${v}shade, ${v}shade, ${v}shade, 1.0)/'
mutant bug "a fading unit doesn't darken" src/draw-world.sh \
    's/let \${v}shade = 0\.6 + 0\.4 \* \${v}left;/let ${v}shade = 1.0;/'
mutant bug "a fading unit faces the other way" src/draw-world.sh \
    '/let \${v}f = \&\${!fading}\[\*\${v}i\];/,/flip_x:/s/flip_x: \${v}f\.flip,/flip_x: !${v}f.flip,/'

# ---- the HUD buttons' progress bars (hud-buttons.sh, draw-hud.sh) ----
mutant bug "the gold bar waits only for the first round of tributes" src/hud-buttons.sh \
    's/\${v}due\[\${v}soonest\]\.0 += \${v}due\[\${v}soonest\]\.1;/${v}due[${v}soonest].0 += 0;/'
mutant bug "the gold bar takes the villagers in their order, not soonest first" src/hud-buttons.sh \
    's/if \*turn < \${v}due\[\${v}soonest\]\.0 {/if false \&\& *turn < ${v}due[${v}soonest].0 {/'
mutant bug "the gold bar waits a tribute too many" src/hud-buttons.sh \
    's/let \${v}needed = (cost - \${!gold})\.div_ceil(TRIBUTE);/let ${v}needed = (cost - ${!gold}).div_ceil(TRIBUTE) + 1;/'
mutant bug "the gold bar fills by the gold, not the time" src/hud-buttons.sh \
    's/(1\.0 - \${v}turns as f32 \* \${v}income \/ cost as f32)\.clamp(0\.0, 1\.0)/(${!gold} as f32 \/ cost as f32).clamp(0.0, 1.0)/'
mutant bug "the bar follows the fastest wait" src/hud-buttons.sh \
    's/if slowest\.is_none_or(|slowest| wait\.0 > slowest\.0)/if slowest.is_none_or(|slowest| wait.0 < slowest.0)/'
mutant bug "no bar short of gold" src/hud-buttons.sh \
    's/Some((\${v}turns as f32, (1\.0/Some((f32::INFINITY, (1.0/'
mutant bug "a bar with no income" src/hud-buttons.sh \
    '0,/Some((f32::INFINITY, 0\.0))/ s/Some((f32::INFINITY, 0\.0))/Some((1.0e9, 0.0))/'
mutant bug "a bar while what it needs isn't started" src/hud-buttons.sh \
    's/\.fold((f32::INFINITY, 0\.0), |closest, wait| if wait\.0 < closest\.0 { wait } else { closest })/.fold((1.0e9, 0.0), |closest, wait| if wait.0 < closest.0 { wait } else { closest })/'
mutant bug "a bar on a full house" src/hud-buttons.sh \
    's/else { Some((f32::INFINITY, 0\.0)) })/else { None })/'
mutant bug "a bar while placing" src/hud-buttons.sh \
    's/let \${v}placing_wait = \${!placing}\.map(|_| (f32::INFINITY, 0\.0));/let ${v}placing_wait: Option<(f32, f32)> = None;/'
mutant bug "a bar on a building coming down" src/hud-buttons.sh \
    's/if building\.selling > 0 {/if false {/'
mutant bug "training's bar runs backwards" src/hud-buttons.sh \
    's/1\.0 - building\.training as f32 \/ \${v}total as f32/building.training as f32 \/ ${v}total as f32/'
mutant bug "an upgrade's bar runs backwards" src/hud-buttons.sh \
    's/1\.0 - building\.upgrading as f32 \/ \${v}total as f32/building.upgrading as f32 \/ ${v}total as f32/'
mutant bug "a Build button ignores what it needs going up" src/hud-buttons.sh \
    's/vec!\[\${v}gold_wait(BUILDING_INFO\[\${v}kind as usize\]\.cost), \${v}placing_wait, \${v}need_wait\]/vec![${v}gold_wait(BUILDING_INFO[${v}kind as usize].cost), ${v}placing_wait]/'
mutant bug "an upgrade ignores the level it needs coming" src/hud-buttons.sh \
    's/&& building\.level + 1 == \${v}level/\&\& building.level == ${v}level/'
mutant bug "the progress bar isn't drawn" src/draw-hud.sh \
    's/if let Some(\${v}progress) = \${v}button\.progress {/if let Some(${v}progress) = ${v}button.progress.filter(|_| false) {/'
mutant bug "the progress bar is always full" src/draw-hud.sh \
    's/\${v}rect\.w \* \${v}progress\.clamp(0\.0, 1\.0)/${v}rect.w/'
mutant bug "the HUD doesn't say a barracks is training" src/draw-hud.sh \
    's/format!("{} (training a warrior)", /format!("{} (training a pawn)", /'

# ---- phone play ----
mutant bug "no Move button" src/hud-buttons.sh \
    '/\${v}wanted\.push((\${v}move_label, HudAction::Move/d'
mutant bug "Move isn't greyed out while placing" src/hud-buttons.sh \
    's/HudAction::Move, \${!placing}\.is_none()/HudAction::Move, true/'
mutant bug "Move doesn't turn into Cancel Move" src/hud-buttons.sh \
    's/if \${!moving} { "Cancel Move" } else { "Move" }/"Move"/'
mutant bug "no Cancel Placing while placing" src/hud-buttons.sh \
    's/if \${!placing} == Some(\${v}kind) {/if false {/'
mutant bug "the HUD's buttons don't shrink on a phone" src/hud-buttons.sh \
    's/\.clamp(80\.0, 220\.0)/.max(220.0)/'
mutant bug "Cancel Placing does nothing" src/update-hud.sh \
    's/HudAction::CancelPlacing => \${!placing} = None,/HudAction::CancelPlacing => {}/'
mutant bug "Move does nothing" src/update-hud.sh \
    '/^ *\${!moving} = !\${!moving};$/d'
mutant bug "Move can't be turned off" src/update-hud.sh \
    's/^\( *\)\${!moving} = !\${!moving};$/\1${!moving} = true;/'
mutant bug "the HUD's summary doesn't shrink on a phone" src/draw-hud.sh \
    's/let \${v}summary_size = .*/let ${v}summary_size = 26.0;/'
mutant bug "the HUD's hint doesn't shrink on a phone" src/draw-hud.sh \
    's/let \${v}hint_size = .*/let ${v}hint_size = 20.0;/'
mutant bug "a button's label doesn't shrink to fit it" src/draw-hud.sh \
    's/let \${v}label_size = .*/let ${v}label_size = 26.0;/'
mutant bug "no hint while moving" src/draw-hud.sh \
    's/} else if \${!moving} {/} else if false {/'
mutant bug "the quest bubble doesn't shrink on a phone" src/draw-objectives.sh \
    's/let \${v}scale = .*;/let ${v}scale = 1.0;/'
mutant bug "Move's left click orders nothing" src/update-orders.sh \
    's/let \${v}left = is_mouse_button_pressed(MouseButton::Left);/let ${v}left = false;/'
mutant bug "Move stays on after its order" src/update-orders.sh \
    '/^ *\${!moving} = false;$/d'

# copy <from> <to>: the repo's scripts and crate files the tests need
copy_repo() {
    mkdir -p "$2/src" "$2/tests"
    cp "$1"/*.sh "$1/Cargo.toml" "$1/Cargo.lock" "$2/"
    # its own package name, so its builds never overwrite the real crate's in
    # the shared target directory (same name, same version, same hashes)
    sed -i 's/^name = "everkeep"$/name = "everkeep-mutant"/' "$2/Cargo.toml"
    # a workspace of its own: it sits inside the repo (target/mutants), so
    # cargo would otherwise take the repo's Cargo.toml for its workspace, and
    # that fails to load where src/main.rs isn't generated (CI's shards)
    printf '\n[workspace]\n' >> "$2/Cargo.toml"
    # no debug info in its own test binaries (only a failing test's name
    # matters here), so each mutant compiles and links faster; the
    # dependencies keep theirs, so the shared target directory still serves
    printf '\n[profile.dev.package.everkeep-mutant]\ndebug = false\n' >> "$2/Cargo.toml"
    rm -f "$2/src/"*.sh
    rm -rf "$2/maps"
    cp "$1/src/"*.sh "$2/src/"
    # the maps' files (the built-in ones, include_str!'d)
    cp -r "$1/maps" "$2/"
    cp "$1/tests/"*.test.sh "$2/tests/"
    # the built-in maps, read from their files, which every test prints
    cp "$1/tests/built-in-maps.sh" "$2/tests/"
    # cargo needs the bin target to exist; the tests don't compile it
    [[ -f "$2/src/main.rs" ]] || echo 'fn main() {}' > "$2/src/main.rs"
}

# run_tests <log> <tests>: generate the given test binaries' files into the
# mutant crate (rewriting a file only if it changed, so cargo skips the
# rest) and run them. <tests> is "all" (every test, slow ones too) or test
# binary names (tests/<name>.rs), run without RN_SLOW.
run_tests() {
    local f name out args=() skips=()
    for f in "${RN_CRATE}/tests/"*.test.sh; do
        name=$(basename "${f}" .test.sh)
        name="${name//-/_}"
        if [[ "$2" != all ]] && ! [[ " $2 " == *" ${name} "* ]]; then
            continue
        fi
        out="${RN_CRATE}/tests/${name}.rs"
        "${f}" > "${out}.new" 2>> "$1" || return 3
        if cmp -s "${out}.new" "${out}"; then rm "${out}.new"; else mv "${out}.new" "${out}"; fi
    done
    if [[ "$2" == all ]]; then
        args=(--test '*')
    else
        for name in $2; do args+=(--test "${name}"); done
        for name in "${RN_SLOW[@]}"; do skips+=(--skip "${name}"); done
    fi
    (cd "${RN_CRATE}" && cargo test "${args[@]}" --no-run -q) >> "$1" 2>&1 || return 2
    (cd "${RN_CRATE}" && cargo test "${args[@]}" --no-fail-fast -q -- "${skips[@]}") >> "$1" 2>&1 || return 1
    return 0
}

# mutant_tests <i>: the tests to run against mutant i
mutant_tests() {
    local file names=""
    if [[ -n "${MT_TESTS[$1]}" ]]; then
        echo "${MT_TESTS[$1]}"
        return
    fi
    for file in ${MT_FILES[$1]}; do
        names+=" $(tests_for "${file}")"
    done
    echo "${names}" | tr ' ' '\n' | grep -v '^$' | sort -u | paste -sd ' '
}

# ---- which mutants run ----
RN_SELECTED=("${!MT_NAMES[@]}")
if [[ -n "${RN_CHANGED}" ]]; then
    git rev-parse --verify -q "${RN_CHANGED}" > /dev/null || {
        echo "--changed: no such ref: ${RN_CHANGED}" >&2
        exit 2
    }
    # files changed against the ref (committed, staged or not), and new ones
    rn_files=$( (git diff --name-only "${RN_CHANGED}" -- && git ls-files --others --exclude-standard) | sort -u)
    # the files a mutant can touch: changed snippets, and the snippets each
    # changed test file inlines
    rn_touched=$(echo "${rn_files}" | grep -E '^(src/.*\.sh|maps/.*\.ron)$')
    for test_file in $(echo "${rn_files}" | grep -E '^tests/.*\.test\.sh$'); do
        [[ -f "${test_file}" ]] || continue
        rn_touched+=$'\n'$(grep -o '` \./[a-z0-9-]*\.sh' "${test_file}" | sed 's/^` \.\//src\//' | sort -u)
    done
    # mutants added or edited in this file, by name, and the snippets added to
    # the "not written" list
    rn_new_names=""
    if echo "${rn_files}" | grep -qx 'tests/mutate.sh'; then
        rn_added=$(git diff "${RN_CHANGED}" -- tests/mutate.sh | grep '^+' | grep -v '^+++')
        rn_new_names=$(echo "${rn_added}" | sed -n 's/^+mutant [a-z]* "\([^"]*\)".*/\1/p')
        # the "not written" list's lines: only snippet names, maybe with the
        # loop's "for snippet in" or "; do", or a trailing backslash
        for snippet in $(echo "${rn_added}" | grep -E '^\+( *for snippet in)? *[a-z0-9 -]+( \\|; do)?$' |
            sed -e 's/^+//' -e 's/for snippet in//' -e 's/; do$//' -e 's/\\$//'); do
            [[ -f "src/${snippet}.sh" ]] && rn_new_names+=$'\n'"${snippet}.sh not written"
        done
    fi
    RN_SELECTED=()
    for i in "${!MT_NAMES[@]}"; do
        hit=0
        for file in ${MT_FILES[$i]}; do
            echo "${rn_touched}" | grep -qx "${file}" && hit=1
        done
        echo "${rn_new_names}" | grep -qxF -- "${MT_NAMES[$i]}" && hit=1
        [[ ${hit} -eq 1 ]] && RN_SELECTED+=("${i}")
    done
fi
if [[ -n "${RN_NAME}" ]]; then
    rn_kept=()
    for i in "${RN_SELECTED[@]}"; do
        echo "${MT_NAMES[$i]}" | grep -qiE -- "${RN_NAME}" && rn_kept+=("${i}")
    done
    RN_SELECTED=("${rn_kept[@]}")
fi
if [[ -n "${RN_SHARD}" ]]; then
    rn_kept=()
    for i in "${RN_SELECTED[@]}"; do
        [[ $((i % ${RN_SHARD#*/})) -eq ${RN_SHARD%/*} ]] && rn_kept+=("${i}")
    done
    RN_SELECTED=("${rn_kept[@]}")
fi
if [[ ${RN_LIST} -eq 1 ]]; then
    for i in "${RN_SELECTED[@]}"; do
        printf '%-8s %s  (%s; tests: %s)\n' "${MT_KINDS[$i]}" "${MT_NAMES[$i]}" "${MT_FILES[$i]}" "$(mutant_tests "${i}")"
    done
    echo "${#RN_SELECTED[@]} of ${#MT_NAMES[@]} mutants"
    exit 0
fi
RN_FILTERED=0
[[ -n "${RN_CHANGED}${RN_NAME}${RN_SHARD}" ]] && RN_FILTERED=1
if [[ ${RN_FILTERED} -eq 1 ]]; then
    echo "running ${#RN_SELECTED[@]} of ${#MT_NAMES[@]} mutants${RN_CHANGED:+ (changed against ${RN_CHANGED})}${RN_NAME:+ (name matching ${RN_NAME})}${RN_SHARD:+ (shard ${RN_SHARD})}"
    if [[ ${#RN_SELECTED[@]} -eq 0 ]]; then
        echo "no mutants to run"
        exit 0
    fi
fi

# the real code must pass first, or every mutant would look killed
copy_repo "${RN_DIR}" "${RN_CRATE}"
run_tests "${RN_LOGS}/baseline.log" all
if [[ $? -ne 0 ]]; then
    cat "${RN_LOGS}/baseline.log" >&2
    echo "baseline: the unmutated game fails its tests, fix that first" >&2
    exit 1
fi
echo "baseline: passes"

RN_BAD=0
for i in "${RN_SELECTED[@]}"; do
    kind="${MT_KINDS[$i]}"
    name="${MT_NAMES[$i]}"
    log="${RN_LOGS}/mutant-${i}.log"
    copy_repo "${RN_DIR}" "${RN_CRATE}"

    changed=0
    for file in ${MT_FILES[$i]}; do
        sed -i "${MT_SEDS[$i]}" "${RN_CRATE}/${file}"
        cmp -s "${RN_DIR}/${file}" "${RN_CRATE}/${file}" || changed=1
    done
    # a sed that no longer matches would test the real code
    if [[ ${changed} -eq 0 ]]; then
        echo "STALE     ${name}: its sed no longer changes ${MT_FILES[$i]}"
        RN_BAD=$((RN_BAD + 1))
        continue
    fi

    run_tests "${log}" "$(mutant_tests "${i}")"
    ec=$?
    # cargo prints "---- <test> stdout ----" before each failing test's output
    killers=$(sed -n 's/^---- \([a-z0-9_]*\) stdout ----$/\1/p' "${log}" | sort -u | paste -sd ',' | sed 's/,/, /g')
    if [[ ${ec} -eq 1 ]]; then
        echo "killed    ${name}"
        echo "              by: ${killers}"
    elif [[ ${ec} -eq 2 && ${kind} == missing ]]; then
        echo "killed    ${name}"
        echo "              by: compile error (tests can't build without it)"
    elif [[ ${ec} -eq 0 ]]; then
        echo "SURVIVED  ${name}: no test caught it"
        RN_BAD=$((RN_BAD + 1))
    else
        echo "BROKEN    ${name}: the mutant doesn't build or generate"
        grep -E '^error' "${log}" | head -5 | sed 's/^/              /'
        RN_BAD=$((RN_BAD + 1))
    fi
done

# leave the crate as the real code, for the next run's baseline
copy_repo "${RN_DIR}" "${RN_CRATE}"

echo "${#RN_SELECTED[@]} mutants, $((${#RN_SELECTED[@]} - RN_BAD)) killed, ${RN_BAD} not"
[[ ${RN_BAD} -eq 0 ]]
