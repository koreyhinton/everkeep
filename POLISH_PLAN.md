# Polish plan

What's left to make the game nicer to play, once it's all there: this comes after `RIVALS_PLAN.md` and `ENEMIES_PLAN.md`.

## Save game

- An offline game can be saved and continued later, on desktop and in the browser. Online games aren't saved.
- A save holds the sim's state and the fog this player has explored, with a version number, so a save from an incompatible version is refused with a message, never a crash.
- A loaded game has the checksum it was saved with, and plays on exactly as it would have.

## PR checklist

Check a row off when its PR merges. Each PR comes with its tests, a mutant for each new rule, and README updates.

| Done | PR | Scope |
| --- | --- | --- |
| [ ] | 1. Save game | <ul><li>Save an offline game, and continue it from the main menu.</li><li>The sim's state and the explored fog, with a version number.</li><li>An incompatible or broken save is refused with a message.</li><li>A test that a saved and loaded game has the same checksum, then and after playing on.</li></ul> |
