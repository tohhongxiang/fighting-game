---
name: audit-game
description: Audit the titan game with hundreds of random bot games that measure and photograph faults - clipping, wrong joints, snaps, unfair hits, camera problems. Use after any change to a boss, attack, pose, rig, arena, terrain, hero or camera, when a new boss, arena or check is added, and before the user is asked to play.
---

# Audit the game

Bots play random seeded games without a window. A **referee** measures each frame with the real meshes and the collision code of Godot. The worst frame of each fault is played again and photographed.

The referee does not read the limits in `titan.gd`. Keep it independent: a limit copied from the game hides the fault that it must find.

## After a change

1. Run `bash tools/test.sh`. Done when the exit code is 0.
2. Run `bash tools/audit.sh` (100 games, about 80 seconds). Done when it prints no `NEW`, no `WORSE` and no error line.
3. Read **every** `.work/audit/page_*.png`, not only the numbers. Each row shows the play view, 2 frames before, a close view and the other side. A pink dot marks the place. Done when you can say for each row whether a player would see the fault.
4. Fix each `NEW` and `WORSE` row and each visible fault that your change touches. Go back to step 1.
5. Run 100 different games: `PICTURES=0 bash tools/audit.sh 100 1001`. Done when it is also clean.
6. Save the new list of known faults: `ACCEPT=1 PICTURES=0 bash tools/audit.sh 230`. Commit `tools/audit_known.json` with the change. The exit code is 1 when the list differs from the old one.
7. Tell the user which faults are gone and which remain. Give the row and the picture page.

**`same` means that the fault was there before. It does not mean good.** Save the list only after a fix, or for a fault that you looked at and report to the user. Never save it to make a red run green.

**`TOO MUCH` cannot be saved.** `MOST` in `tools/audit.mjs` is the most frames a minute for the arm faults of Talos. The old list had an arm 5.1 m deep in the chest as a known fault, so each run said `same`, and the user found it. Give each new check a row in `MOST` when the fault is fixed. Lower the numbers, never raise them.

| Need | Command |
|---|---|
| The Hydra | `BOSS=hydra` before the command |
| Fast loop during a fix | `PICTURES=0 bash tools/audit.sh 40` |
| Pictures of one fault in each attack | `ONLY="spins \| arm" bash tools/audit.sh` |
| Films of one attack | `bash tools/film.sh <scene>` |

A row reads `check | limb | attack`. The value is in meters, degrees or frames, as in `LIMITS` in `game/tests/referee.gd`. A row is `WORSE` in two cases. The mean of the fault in one attack rises more than 4 standard errors. Or 5 games show the fault in an attack where the list does not have it.

## New boss

1. In `referee.gd`, change `anatomy()` (one row for each part: title, limb, node, parent), `action()` and `_check_angles()`. Use the same limb name for parts of the same type, so nine heads give one row.
2. Parts with the same parent are not compared with each other. Decide this rule again when many necks start from one body.
3. Make sure that the `Seen:` line lists every attack of the boss, in both phases. An attack that is not there was not audited.
4. Add one mood to `wild_bot.gd` for each new thing that the hero can do. The bots find only faults that their moves can cause.

## New arena or terrain

1. Each mesh in `street.gd` that is taller than 6 m and wider than 2 m becomes one solid block without hollows. Build an arch or an L shape from more than one mesh.
2. Give each object in `arena.gd` a `kind`. The kind selects its collision shape.
3. Add uneven ground to `_check_space()` first. The road check uses height 0.

## New check

When the user finds a fault that the audit missed, add the check **before** you fix the fault:

1. Add a limit to `LIMITS` and measure the value with `_note()`.
2. Plant the fault in `game/tests/test_referee.gd`. The test fails for a limit without a planted fault, and when a calm boss already shows it.
3. Run the audit on the code that still has the fault. Done when the row appears and its picture shows what the user saw.

## If the audit itself looks wrong

- `REPLAY DIFFERS`: something in the game is not seeded, or state stays from the game before. Find it first, because no picture is reliable until then.
- A row that looks correct in the pictures: measure the value in one frame before you change the limit.
- To test the alarm, plant a fault in a copy (`git worktree`) and run `tools/audit.mjs` on that copy with the same known list.
