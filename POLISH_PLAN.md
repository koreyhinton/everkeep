# Polish plan

What's left to make the game nicer to play, once it's all there: this comes after `RIVALS_PLAN.md` and `ENEMIES_PLAN.md`.

## Save game

- An offline game can be saved and continued later, on desktop and in the browser. Online games aren't saved.
- A save holds the sim's state and the fog this player has explored, with a version number, so a save from an incompatible version is refused with a message, never a crash.
- A loaded game has the checksum it was saved with, and plays on exactly as it would have.
- Decided in PR 1: saves are files, picked with the system's dialogs on desktop (`rfd`) and downloaded or chosen in the browser (`index.html`'s plugin), as many as you like from any map. The pause screen got buttons (Resume, Save game, Leave game) and a pause button on the HUD for phones, and leaving asks first, since Escape twice used to leave at once.

## Waypoints

- Shift-right-click adds a waypoint to the selected units' route, instead of replacing their order. They walk the waypoints in order, so a player who knows the map can lead units around the lairs instead of through them (a Move takes the shortest path, even through a camp).
- The waypoints are part of the order, so they go through commands like any other: a Move with a list of points (or a command that adds one to a unit's queue). Each leg finds its own path when the last one ends, in the sim, so both players' sims agree.
- While the selection is shown, its route is drawn: a line through its waypoints, with a marker on each. A plain right-click (or a Move or Attack order) clears the route.
- Shift works on the minimap too. On a phone, with no Shift, the HUD's Move button gets an "Add waypoint" companion (or a long press on the map), so a route can be tapped out point by point.

## Matching versions online

- Lockstep needs both machines to run the same game, code and all, so two different versions can't play together, whatever their rules. A match between them is refused, with a clear message to each player, never a desync partway through:
  - to the one behind: their game is out of date (naming both versions), and they need to update to play with this player;
  - to the other: the other player's game is out of date, and they need to update first.
- Each game knows its version (the release's date, say April 2027). It sends it when joining, so a mismatch is caught before anyone waits: sharecmd refuses to pair games whose versions differ, with a reason the game shows. Failing that, the version goes in the first turn, with the map, and a mismatch ends the match there with the same message.
- Copies that update themselves rarely fall behind; a download updated by hand, or a phone with updates off, is more likely to.

## Rule sets

A balance change (a nerf) reaches every copy and every map at once, so players who liked the old balance can pick it instead:

- **Data only:** a rule set is the numbers (`UNIT_INFO`'s health, damage, reach and cooldown, building costs and times, raid sizes), never code. A change to how something works can't be kept this way, so make balance changes by changing numbers where possible.
- **An old rule set holds only what differs from the latest** ("Troll damage 25, not 20"), so something added later (a new monster) just takes its current numbers in every older set, with nothing to fill in.
- **Labeled by the release that set it** (April 2027, December 2027), each with its release notes (what that release changed in the numbers), which the picker can show. It's text, so data too.
- **Added only when a release changes the balance:** a patch that changes no numbers adds none. Keep a few at most (the latest and two or three older), and retire one once hardly anyone picks it. Each kept set has to go on working as the game grows, and runs its own balance tests.
- **Picked before a game,** with the map. Offline the rival plays by it too; online the host's pick is the match's, sent with the map in the first turn, and part of the sim state in the checksum.
- **Not a way to play an older version:** both players must still have the same version (above). A rule set lets two up-to-date games play the old numbers, by choice.
- The balance tests (`balance_` in `tests/lockstep.test.sh`) run for each kept set, so an old set still plays as it did, not just compiles.
- **A snapshot test catches a change made without one:** each release keeps a snapshot of the latest set's numbers, and a test compares them with the numbers now. If they differ and no new rule set (with its notes) was added, it fails and names what changed ("Troll damage 20 -> 25: add a rule set, or update the snapshot on purpose"), the way the balance tests' bands do. Whether a change deserves a rule set of its own stays a person's call; the test only makes sure it's made.

## To do

- [ ] Selling village houses at night should tell you that you will become lean (so you know when to stop selling), rather than having to wait until morning: perhaps shown as **Gluttonous -> Lean** (so you know you're still getting attacked tonight, but will be safer next time). Until you've actually sold village houses, it stays just **Gluttonous**.
- [x] Raiders stuck at the fence: with The Outer Gates' near gates plugged, a raider's way in led away from the hall, past `MONSTER_SIGHT`, where it dropped the hall, turned back, took it up again and turned away, jittering at the fence under the archers. A raider now keeps its target's building as its foe while it has a path there (`update-fights.sh`).
- [x] Builders line up on the side of the site they come from, not always below it: a tower placed in The Outer Gates' bottom gate from inside town had its pawn walk all the way around to build it from outside (`apply-command.sh`).
- [x] Knowing you're under attack, away from the view (a raid at a side gate nearly took a main hall unnoticed): a red ping on the minimap wherever your buildings or units are hit, and after a quiet spell a horn and an "under attack" banner (`watch-attacks.sh`, local).
- [x] WASD and the arrow keys as another way to pan around, for players who prefer that to clicking on the minimap (`key-scroll.sh`). Attack-move moved from A to Q to make room. They also help place a building on ground the HUD covers: keep the mouse on the map and pan the spot up.
- [ ] A `RELEASE.md` at the first release: the steps for one (set the version, the release's date; write its release notes; build the desktop and browser games; deploy sharecmd first if what it speaks changed; tag the release), written when the real steps are known.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests, a mutant for each new rule, and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [x] | 1. Save game | <ul><li>Save an offline game, and continue it from the main menu.</li><li>The sim's state and the explored fog, with a version number.</li><li>An incompatible or broken save is refused with a message.</li><li>A test that a saved and loaded game has the same checksum, then and after playing on.</li></ul> |
| [ ] | 2. Waypoints | <ul><li>Shift-right-click (on the map or the minimap) adds a waypoint to the selected units' route, walked in order.</li><li>The route goes through commands, with each leg's path found in the sim as the last one ends.</li><li>The selection's route is drawn, and cleared by a plain order.</li><li>A way to add waypoints on a phone.</li><li>A test that a route around a lair keeps the units out of the alert radius, where a plain Move wakes it.</li></ul> |
| [ ] | 3. Matching versions online | <ul><li>The game's version (its release's date).</li><li>Sent when joining; sharecmd refuses to pair different versions, with a reason.</li><li>The version checked in the first turn too, ending a mismatched match there.</li><li>A clear message to each player: who's out of date, and that they need to update.</li><li>A test that two versions are refused and the same version plays.</li></ul> |
| [ ] | 4. Rule sets | <ul><li>Rule sets as data: an older set holds only the numbers that differ from the latest.</li><li>Each labeled by its release, with its release notes.</li><li>Picked before a game, with the map; online the host's pick, sent in the first turn and in the checksum.</li><li>The balance tests run for each kept set.</li><li>A snapshot test that fails when the numbers change with no new rule set.</li><li>A test that a game on an older set uses its numbers, and that both players' sims agree.</li></ul> |
