---
name: build-boss
description: Build or change a giant boss with the lessons from Talos - body, poses, attacks, death, arena. Use for a new boss or stage, and to add or animate an attack, a pose or a death. Use also when a limb clips, shakes, snaps or looks wrong.
---

# Build a boss

Talos needed many rounds because each fault got one more rule on top of the old rules. The rules then fought each other. Work in this order: **pose, then solve, then measure**.

## Steps for a new boss

1. **Write the fight as a table:** attack, warning, hit shape, counter. Read PLAN sections 5, 6 and 10. Done when each attack has all four, and the boss has one counter that no other boss has.
2. **Collect references** for each big motion (see [Motion](#motion)). Done when you have a strip of real poses with times for the walk, the heaviest attack, the fall to the ground and the death.
3. **Make the stage.** Extend `boss.gd`, `street.gd`, `arena.gd` and `cinema.gd`, and add a row to `STAGES` in `main.gd`. HANDOFF.md lists the functions that each boss needs. Done when A and D select an empty boss on the start screen, and the other bosses pass `tools/test.sh`.
4. **Make the model in Blender** with the scripts in `tools/blender` (see [The model](#the-model)). Decide how the body bends: arms and legs use `Limb`, necks need a [chain](#necks-and-tails). Done when the model is in the game, and two judges cannot give a useful change.
5. **Build the arena and the counter** from the PLAN table, before the attacks. Follow "New arena or terrain" in the `audit-game` skill. Done when the hero can use the counter on a boss that stands still.
6. **Add the body to the referee** ("New boss" in the `audit-game` skill). Extend `referee.gd`, as `referee_hydra.gd` does. Give the boss its own list, and select it in `tools/audit.sh`. Save its first list only after you looked at each picture. Done when `test_referee.gd` passes for the new boss. For a boss with necks, plant a neck that goes through another neck.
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

## The model

The first Hydra came from boxes and cones, and the user called it "a stuffed animal". These points made it a threat:

- **Collect references first.** Ask the user for pictures, and write down what they share. For the Hydra: dark hide, small glowing eyes under a heavy brow, uneven teeth, wet glow in the throat, light along the belly.
- **Dark body, bright signs.** The hide is almost black. Eyes, throat, belly plates and horn tips carry the colour.
- **One mesh for a bending part.** Links in a row look like a toy.
- **Look at the face from the play camera.** A head that looks down at the hero shows only its skull. Keep the chin up at rest and in each wind-up.
- **A small act every second.** A boss that only sways is a statue.
- **Match the world.** The game is low-poly with flat facets. A baked, smooth model with fine scales looked out of place, and its scales looked like pimples. Use facets, large armour plates and an ink edge.
- **Hide each joint inside a socket.** A limb or neck runs deep into the body, the skin ends in a collar of plates, and a collar bone turns with the limb.
- **Judge in rounds.** Two agents judge films: one as a 3D artist, one as a player. Fix their list, and send it back to the same agents. The Hydra went from 7 to 9 in three rounds.

## Necks and tails

The Hydra gave these rules. The code is `game/neck.gd`.

- **One function lays the whole neck in each frame**, from the root and the head. It keeps no memory, so it cannot shake. The Hydra shook in 0.2 frames a minute on the first audit.
- **The neck has a fixed length.** The spare length continues below the root, down into the body. If it continues along the neck, it sticks out behind the back.
- **Walk along one curve that includes the spare part.** Two separate parts make the neck jump when a joint passes the root.
- **Smooth the curve, not the motion.** A Bezier curve bends sharply when the head is near the root. Fourteen passes of averaging took the sharp bends from 2600 to 100 frames a minute.
- **The neck does not arrive exactly behind the head.** Half of the turn belongs to the joint at the skull.
- **Give each neck its own lane.** An idle head gives way to a neck that attacks, and it reads goals, not positions of the last frame.
- **A head on the ground needs a height for its pitch** (`Head.low()`). Else the snout goes into the road.

- **Limit both ends of a neck.** Limit the turn at the chest, the turn at the skull and the place of the head (a cone and a least length). Smoothing alone hid the bends and did not remove them.
- **Two steps keep heads apart:** first part the goals, then a soft spring on the real positions. Goals alone cut the overlap by half, both together by 70%.

## Hands on an object

Solve the pose with numbers before you look at pictures. A small script searched the finger angles for "the tip ends 0.3 m below the road" and "no part of the finger is inside the ledge". The guessed angles needed three rounds and were still wrong.

## Objects that decide a fight

The user wants the arena to swing the fight. The gameplay pass gave these rules:

- **An object gives the boss a stun, not only damage.** A bit of damage does not change what the player does.
- **Contact is physical.** A strike that touches a column breaks it and stops. Test this with the objects at their real places. A test that first moves a column into the path hid that 27 of 28 columns broke for nothing.
- **The boss does not waste objects.** Walk around columns, push cars aside, and bring some back.
- **Struck objects find their target** inside a cone (`arena.aimed()`), or nobody uses them.
- **Show the rule with the same sign on both things:** the stump and each fire source have the same orange ring.
- Low, wide objects are better than tall ones. Tall columns went through shoulders and hid the fight.
- A head or limb with its own timer keeps the values of the phase from its start. A change in the middle breaks its warning.

## Attacks that must be dodged

- A circle that follows the hero until about 22 frames before the hit cannot be left by foot. A lane that is fixed at the start can.
- Clear every live hazard when an attack is broken. A beam that burns on after a knockdown punishes the player for success.
- Test four things for each attack: it hits a hero who stands still, it can be dodged with rolls, it hits only inside its warning, and it stops when she falls.
- Draw attacks from a shuffled bag. With pure chance, some attacks did not appear in eight fights.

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
