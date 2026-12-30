# Polish plan

What's left to make the game nicer to play, once it's all there: this comes after `RIVALS_PLAN.md` and `ENEMIES_PLAN.md`.

## Save game

- An offline game can be saved and continued later, on desktop and in the browser. Online games aren't saved.
- A save holds the sim's state and the fog this player has explored, with a version number, so a save from an incompatible version is refused with a message, never a crash.
- A loaded game has the checksum it was saved with, and plays on exactly as it would have.

## Waypoints

- Shift-right-click adds a waypoint to the selected units' route, instead of replacing their order. They walk the waypoints in order, so a player who knows the map can lead units around the lairs instead of through them (a Move takes the shortest path, even through a camp).
- The waypoints are part of the order, so they go through commands like any other: a Move with a list of points (or a command that adds one to a unit's queue). Each leg finds its own path when the last one ends, in the sim, so both players' sims agree.
- While the selection is shown, its route is drawn: a line through its waypoints, with a marker on each. A plain right-click (or a Move or Attack order) clears the route.
- Shift works on the minimap too. On a phone, with no Shift, the HUD's Move button gets an "Add waypoint" companion (or a long press on the map), so a route can be tapped out point by point.

## To do

- [ ] Selling village houses at night should tell you that you will become lean (so you know when to stop selling), rather than having to wait until morning: perhaps shown as **Gluttonous -> Lean** (so you know you're still getting attacked tonight, but will be safer next time). Until you've actually sold village houses, it stays just **Gluttonous**.
- [x] Raiders stuck at the fence: with The Outer Gates' near gates plugged, a raider's way in led away from the hall, past `MONSTER_SIGHT`, where it dropped the hall, turned back, took it up again and turned away, jittering at the fence under the archers. A raider now keeps its target's building as its foe while it has a path there (`update-fights.sh`).
- [x] Builders line up on the side of the site they come from, not always below it: a tower placed in The Outer Gates' bottom gate from inside town had its pawn walk all the way around to build it from outside (`apply-command.sh`).
- [x] Knowing you're under attack, away from the view (a raid at a side gate nearly took a main hall unnoticed): a red ping on the minimap wherever your buildings or units are hit, and after a quiet spell a horn and an "under attack" banner (`watch-attacks.sh`, local).
- [x] WASD and the arrow keys as another way to pan around, for players who prefer that to clicking on the minimap (`key-scroll.sh`). Attack-move moved from A to Q to make room. They also help place a building on ground the HUD covers: keep the mouse on the map and pan the spot up.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests, a mutant for each new rule, and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [ ] | 1. Save game | <ul><li>Save an offline game, and continue it from the main menu.</li><li>The sim's state and the explored fog, with a version number.</li><li>An incompatible or broken save is refused with a message.</li><li>A test that a saved and loaded game has the same checksum, then and after playing on.</li></ul> |
| [ ] | 2. Waypoints | <ul><li>Shift-right-click (on the map or the minimap) adds a waypoint to the selected units' route, walked in order.</li><li>The route goes through commands, with each leg's path found in the sim as the last one ends.</li><li>The selection's route is drawn, and cleared by a plain order.</li><li>A way to add waypoints on a phone.</li><li>A test that a route around a lair keeps the units out of the alert radius, where a plain Move wakes it.</li></ul> |
