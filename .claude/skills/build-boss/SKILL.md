---
name: build-boss
description: Build or change a giant boss with the lessons from Talos - body, poses, attacks, death, arena. Use for a new boss or stage, and to add or animate an attack, a pose or a death. Use also when a limb clips, shakes, snaps or looks wrong.
---

# Build a boss

Talos needed many rounds because each fault got one more rule on top of the old rules. The rules then fought each other. Work in this order: **pose, then solve, then measure**.

## Steps for a new boss

1. **Write the fight as a table:** attack, warning, hit shape, counter. Read PLAN sections 5, 6 and 10. Done when each attack has all four, and the boss has one counter that no other boss has.
2. **Collect references** for each big motion (see [Motion](#motion)). Done when you have a strip of real poses with times for the walk, the heaviest attack, the fall to the ground and the death.
3. **Make room for a second boss.** Most files know Talos: `main.gd`, `hud.gd`, `cinema.gd`, `camera.gd`, `hazards.gd`, `arena.gd`, `street.gd` and each test. Search for `Titan`, `titan.` and `talos`. Move the parts of `titan.gd` that both bosses need into shared code. Done when Talos passes `tools/test.sh` and the audit on the shared code.
4. **Make the model.** Start from its function in `tools/assets/titans.js` (`hydra()`), and add the parts to `parts.js`. In `fxfix.mjs`, keep the new parts out of `talos.glb` and write a new `.glb`. In `export.sh`, make its output folder and add a copy line. Decide how the body bends: arms and legs use `Limb`, necks need a [chain](#necks-and-tails). Done when the new `.glb` loads in the game, and `talos.glb` did not change.
5. **Build the arena and the counter** from the PLAN table, before the attacks. Follow "New arena or terrain" in the `audit-game` skill. Done when the hero can use the counter on a boss that stands still.
6. **Add the body to the referee** ("New boss" in the `audit-game` skill). Give the boss its own list beside `audit_known.json`, and select it in `tools/audit.sh`. Save its first list only after you looked at each picture. Done when `test_referee.gd` passes for the new boss. For a boss with necks, plant a neck that goes through another neck.
7. **Hold each pose still:** stand, crouch, down on the ground, landing, each wind-up. Write a probe like `_run()` in `test_referee.gd`: give the boss an attack that sets the pose targets in each frame and returns `false`, so that it never ends. Wait until the body is still. Then call `referee.start()`, step the game with `referee.watch()` 100 times, and print `referee.found`. Film the pose from the front and the side with a new scene in `shots.gd`. Change the pose as far as the look permits. Done when the probe reports no row, or you wrote down each row that stays.
8. **Add one attack at a time.** After each attack, run the tests, a short audit and its film. Done when each new row in the audit is fixed, or you looked at its picture and a player cannot see it.
9. **Repeat each attack in each state:** wounded, slowed, furious, one part lost. Most late faults of Talos were in the slowed state.
10. **Build the death** with the rules in [Motion](#motion). Done when nothing moves at the end, and a skip ends in the same pose.
11. **Repeat each attack and the death at the edges:** both corners, the far end, beside each large object, on the left and on the right. The camera sees different objects on each side.
12. **Compare the difficulty** with `tests/balance.gd`. It must be harder than the boss before it.

## When something looks wrong

Find the cause in this table before you write code. Measure first: print the joint in each frame around the worst frame of the audit.

| You see | Look for | Cure |
|---|---|---|
| A limb goes through the body | A pose with its target inside the body, then a thickness smaller than the mesh | Change the pose number. A crouch that was 0.8 m less deep and true thicknesses took away a third of the frames with an arm in a leg (575 to 383 a minute), with less code. |
| A limb shakes | A rule that reads the joint of the last frame, pushes it, and lets go in the next frame | Calculate the free place once from the wanted pose (`Limb.keep_off()`). A softer push only makes the shake smaller. |
| The whole body shakes while he is slowed | A frame that is skipped and resets the pose targets | Hold the targets on skipped frames |
| A hand does not reach its target | A second function that moves it in the same frame | One owner for each joint in each frame |
| A limb snaps | A hard limit after the smoothing, or two pushes that are added for the same overlap | Limit first, smooth last. Let each push see the pushes before it. |
| A hit without weight | The fist that the player sees is not at the hit | Draw the fist at the hit position from the start of the strike to the impact |
| A joint twists | The wrong turn sign, or a bend direction almost along the limb | Test the sign with one still picture. Use a hinge cone. |
| It moves after death | Breath, tremble or springs that still run | Stop them, and test that no joint moves at the end |

**Before you add a rule, switch off the old ones.** In a private copy (`git worktree`), let an environment variable (`OS.get_environment()`) disable one rule, and compare the audit with and without it. For Talos, 3 of 19 rules did nothing, so they are gone. Keep a rule only when the numbers show its work.

## Necks and tails

Talos taught nothing about these. `Limb` has two bones and one hinge, so a neck needs its own code. Decide these points in step 4:

- One function owns the whole curve. It takes the base, the head and a bend direction, and it places every bone in the same frame.
- Limit the bend between two neighbor bones. Calculate the curve from the wanted head position, not from the last frame.
- Give each neck its own lane around the body, so that necks do not need to push each other. A crossing is a pose fault.
- The referee does not compare parts with the same parent. Change that rule for necks first, or it reports nothing.

## Motion

- **Use a real reference.** CMU motion capture (`una-dinosauria/cmu-mocap` on GitHub) is free to use. The hero pack has CC0 clips such as `Death_B`. LAFAN1 has the best falls, but its license permits only looking. Draw the joints as stick figures and read the order and the times.
- **Scale the time** by the square root of the size. Talos is 13 times as tall as a person, so a motion takes 3.6 times as long.
- **A fall accelerates.** Use a power of 2 to 2.4, never an even speed. After each impact the body compresses, then rises a little.
- **Keep the order of contact:** knees, then chest, then head, then arms. Arms arrive late.
- **Hold before the big moment.** The pause on his knees gives the death its drama.
- **He falls and strikes the way he faces.** When there is no room, let him step to a free place first (`_lying_spot()`).
- **Break the symmetry.** A tidy, symmetrical body looks asleep. Drop one arm, reach with the other, turn the head.
- **The body winds up like a boxer.** The chest turns toward a hand that goes behind it.
- **Keep the face in the picture** in a scene with a low camera. A head that is thrown back disappears behind the chest.

## What the user sees first

The user judges by look and feel in play, and compares with Dark Souls and Elden Ring. These points came back most often:

- Joints that bend, twist or shake, and limbs inside the body or a building.
- Hits, shots and deaths that feel light. Use hitstop, an impact frame, a camera kick, low sound and dust together.
- A boss that stands still, and attacks that are hard to read.
- Text on the screen, invisible walls and flat color.

Show pictures early. One film sheet after step 7 is cheaper than ten fixes after step 11. The list of all feedback is in HANDOFF.md, section "What the user asked for". Read it before you design, because each point must stay fixed.

## Traps in Godot and in the tests

Read [TRAPS.md](TRAPS.md) before you write a test, a probe script, a hit or a sound.
