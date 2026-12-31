# Working on Hose Survivors

Instructions for any LLM or person working in this repository.

A 2D bullet-heaven roguelite in Godot 4.6, typed GDScript, no addons. It ships to the browser from
`main` on every push, so `main` must always be playable.

## Read first

1. `TODO.md`: the task you were given, its "Needs", and the decisions it mentions.
2. `ARCHITECTURE.md`: how the code fits together and how to extend it.
3. `GAME_DESIGN.md` for the parts you touch. `ASSET_GUIDE.md` if you make art or sound.

## Taking a task

1. Work on the task you were asked to do. If none was named, take an open one whose needs are all done.
2. Check that nobody else has it:
   ```bash
   git fetch origin '+refs/heads/*:refs/remotes/origin/*'
   ```
   ```bash
   git log --remotes --not origin/main --oneline --grep='FND-01'
   ```
   Any result means it is taken. Pick another, or ask.
3. Branch from the latest `main`. One task per branch. Split an **L** task in `TODO.md` first and take one part.
4. Claim it: change its box to `[~]`, add your branch name to the line, commit as `Claim FND-01` and push right away.
5. Put the task ID in every commit message and in the pull request title.

Do not start `SUG` tasks, or tasks waiting for a decision without a default. Ask the owner.

## Handing it in

1. The task's "Done when" is met, and new behaviour has tests.
2. All checks below pass. If something visible changed, look at screenshots too.
3. In `TODO.md`, set the box to `[x]` and cut the task to its title line. Add problems you found but did
   not fix as new tasks at the end of their area. Never renumber.
4. Add a line to `CHANGELOG.md` under *Unreleased*, written for players. Update `GAME_DESIGN.md` or
   `ARCHITECTURE.md` if what they say has changed.
5. Say in the pull request what you tested and what you could not.

## Commands

If `godot` is missing on Linux, install the version the web build uses:

```bash
curl -sSL -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/4.6.3-stable/Godot_v4.6.3-stable_linux.x86_64.zip && unzip -oq /tmp/godot.zip -d /tmp && install -m 755 /tmp/Godot_v4.6.3-stable_linux.x86_64 /usr/local/bin/godot
```

Import once after cloning, and again after adding files:

```bash
godot --headless --import
```

Unit tests (seconds):

```bash
godot --headless --fixed-fps 60 res://tests/run_tests.tscn
```

A bot plays a whole run and must win (about a minute):

```bash
godot --headless --fixed-fps 60 res://tests/sim_run.tscn -- --god
```

Defeat and restart:

```bash
godot --headless --fixed-fps 60 res://tests/sim_run.tscn -- --bot=idle --then-restart
```

Each must end with `RESULT: PASS`. Warnings about leaked objects at exit, and stack traces from
the damaged-save test, are expected. Options for `screenshot.tscn` and `bench.tscn` are listed at the top of
their scripts.

## Rules

- **Content is data.** Heroes, weapons, enemies, stages, quests and buildings are `.tres` files. Do not
  check for a specific id in shared code; add a field or a behaviour script.
- **Speed matters.** 600 enemies in a browser. No nodes, materials or `draw_circle` per enemy. Run `bench` when you
  touch enemies, projectiles, pickups or effects. See `ARCHITECTURE.md` §6.
- **Never break a save.** Give new save keys a default in `SaveManager._defaults()`; old saves then fill in by
  themselves. Raise `SAVE_VERSION` only when existing data changes meaning, with a test that loads an old save.
- **Fair fights.** Boss attacks are telegraphed, and no normal enemy outruns a hero without upgrades.
- **Every input.** Menus work with mouse, keyboard, gamepad and touch, at 640×360.
- **Tone.** Absurd, played straight. Keep names and looks to what `GAME_DESIGN.md` and `ASSET_GUIDE.md`
  say, and ask rather than invent canon.
- **Commit the `.uid` and `.import` files** Godot creates beside new scripts and assets. New test files must be
  added to `SUITES` in `tests/run_tests.gd`.
- **Original or properly licensed assets only**, with the licence next to the file.
- Do not weaken or remove a test to make it pass. If the task changes what it checks, say so.

## Files everyone touches

`save_manager.gd`, `events.gd`, `game.gd`, `hud.gd`, `quests.gd`, `upgrade_pool.tres`, `hosetown.tres`, `TODO.md` and
`CHANGELOG.md` are where parallel branches collide. Keep changes there small, add lines rather than
reorder them, and merge `main` into your branch before handing in.
