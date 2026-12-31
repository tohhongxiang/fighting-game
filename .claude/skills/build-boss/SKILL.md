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
6. **Add the body to the referee** ("New boss" in the `audit-game` skill). Write `tests/referee_<boss>.gd`, as `referee_hydra.gd` does. The tools find it by its name, and the list is `tools/audit_known_<boss>.json`. Save its first list only after you looked at each picture. Done when `test_referee.gd` passes for the new boss. For a boss with necks, plant a neck that goes through another neck.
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

## Arms

The user found bad arms on Talos three times. The rules on the elbow were not the cure. These rules are (`game/shoulder.gd`, 31 December 2026):

- **Keep an arm in the space of its shoulder**: swing out, swing up, reach. Mix two poses in this space (`Hand.bring()`), not with a `lerp` of world points. A straight line between two world points goes through the chest or the head.
- **The elbow is a function of the direction of the hand** (`Shoulder.elbow()`): back when the arm hangs, down when it reaches ahead, ahead when it is up. It has no memory. The only filter is a limit on its twist about the arm.
- **The hand is one rigid piece with the forearm.** The solver uses forearm plus hand as one bone. A wrist with its own offset slides off the forearm when the elbow bends.
- **Calculate a strike from the shoulder of this frame** (`Hand.follow()`). With the shoulder of the last frame, the fist stays 3 to 5 m behind a fast chest.
- **Write a wind-up as a pose**, for example `OVERHEAD`, `COCKED`, `SCOOP`. Then the pose is correct on both sides and for each lean of the body.
- **The free arm has a job:** guard in the wind-up, thrown out against the turn in the strike, hanging in the rest.
- **When a planted arm and a knee touch, the knee gives way** (`_free_knee()`).

Before you show an arm attack to the user, look at a sheet of pictures from the play view, the front and the side.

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

- **Give each neck real collision** (`tangle.gd`). Calculate the free curve of each neck first, push all curves apart, smooth them, then lay the mesh. A spring on the heads alone left 400 frames a minute with a neck in a neck. The push on the curves left 90.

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

## Grips, throws and slithering

- **A hand that holds a thing needs real fingers.** One sculpted fist cannot hold anything. Give each finger three parts, and let `grip.gd` open each joint until the finger touches the object. The object sits deep in the palm (`STONE`), and it takes its position from the hand, not from a point above it.
- **Throw like a pitcher:** hands together at the chest and a raised knee, long step with the hand far back, foot plant, hips and chest turn, then the arm, release in front of the head, arm across the body. The foot lands before the arm moves. The scaled time of a person (half a second for Talos) looked like a lob. The user wants a whip of 7 to 9 frames and a flight of 8 to 11 frames.
- **The hand follows the thing that it throws.** Put the release point at a right angle to the flight, as seen from the shoulder. Then the hand moves along the flight at the release. After the release the arm swings on about the shoulder (`Limb.pitch()`). A hand that stops at the release looks as if it drops the stone.
- **A fast limb needs its own elbow rule.** The limit of 7° in a frame cannot follow a whip of 9 frames, and the elbow stays on the wrong side. Turn the bend to the middle of the hinge cone (`Limb.bend()`), and start in the wind-up.
- **A tail attack starts where the tail lies.** Do not gather the tail first. Hold the part near the body, and move only the links after a pivot. Keep the yaws continuous along the chain. A wrap of each link to ±π makes two neighbours turn in opposite directions, and the tail folds.
- **Wrap an angle that follows the hero around its last value**, not around a fixed value. Else the goal jumps by a full turn when the hero crosses the opposite side.
- **A solid limb pushes a hero out of the warning.** Lift the tail while it travels to its place.
- **Check the sign of the chest turn first.** In a wind-up the shoulder of the striking hand goes back. The Minotaur turned the other way, and the user saw "his shoulder turns out of its socket" and "no weight".
- **Cap the turn of the upper arm about its own axis** (`_untwist()`, about 85°). Give a shoulder plate its own bone that swings half as far as the arm and does not turn with it.
- **Direct the palm with the axis of the swing** (`Limb.palm()`), not with the speed of the hand. The speed goes to zero after a throw, and the wrist then spins.
- **A pickup is an attack:** rear up, slam, pull against the ground, tear free, heave. The pull makes the stone heavy.
- **Speed rises until the hit.** Use a power of 1.8 to 2.4 for the hand, and let the pace of the body rise with it. A body pace that is high from the first frame moves the shoulder 8 m in one frame.
- **A curved path to the ground.** A straight line from a raised hand to the ground goes through the shoulder, and the arm folds and jumps.
- **A throw at a hero under the boss** needs a limit for its angle, or the arm swings through behind him.
- **A tail is a whip.** Let link k repeat the motion of the base k × 2 frames later, and add a running wave. A straight row of links looks like a pole.
- **A snake never slides sideways.** Each part of the body goes where the hips went (`slither.gd`). Steer with a heading that has a limited turn rate, and add a sine wave to it. Do not draw a wave on a body that stands still.
- **Idle arms hang, with the elbow behind the line from shoulder to hand.** An elbow that points out and up looks broken from the start screen.
- **A death can tell the myth.** Ask what the hero did in the story, and let the player do it: a name, a horn, the heart.

## Lessons from the Minotaur and Medusa

- **A boss who walks stays behind the hero's far side.** When he stands between the camera and the hero, he hides her and his own wind-up. Limit his area (`ROOM`) before you change the camera.
- **Fewer things in the air.** Seven slabs for each impact covered every opening, and the judges called it random. Four slabs, only after the last strike, read well. Get the pressure from shorter wind-ups and a second strike.
- **A thing that rises from the floor does not block or hit until the player can see it.**
- **A warning that moves runs ahead of the limb, on the side that it moves to.** Look at two pictures in a row to check the side.
- **Read the phase once for each attack system.** A boss with a second timer (the hair of Medusa) needs its own copy of the phase.
- **Clear the state of an opening in `_stop()`.** A hold that broke early left the weak spot open for three seconds.
- **Mark the next place of an attack that travels** one full turn ahead (the whirl).
- **Low camera, high head:** in a scene from the ground, tilt the head down. A head that is thrown back shows only the inside of the mouth.
- **Extra parts on a small target:** take a part that covers the weak spot out of `targets()` during the opening.
- **Two bosses at the same time** work in two folders. Each one adds its own files and only small edits to shared files.

## Lessons from the aesthetics pass

Thirteen agents rebuilt the look and the motion of all four bosses in one night (25 December 2026). Two judges and two code reviewers checked it. These rules came out of it.

**Weight**

- **A strike accelerates until the hit.** Use `u^3` or a power of 1.8 to 2.4. A `smoothstep` stops softly at contact, and the hit looks weak.
- **Hips, chest and head follow their pose with a damped spring.** They overshoot and settle, and the weight shows. Speed builds up and brakes in each walk, charge and swim.
- **Move the hips first, and let the hand arrive with the speed of the flight.** A hand that chases a moving shoulder is far too fast at the release.
- **A thrown thing is on the palm until the release frame.** Its first free frame continues the velocity of the palm (`Hazards.launch()`, `Limb.fling()`). A stone that stands still in its first free frame goes through the hand.
- **A flight is a tangent of the arm swing.** For a near target, shorten the flight. Do not slow the hand.
- Turn the knee hinge with the body. A fast spin leaves the knees behind.
- When an attack drives a foot, hold the foot from the first frame. If not, the walk takes it back.
- Reset each value that an attack sets on a limb (`foot.tip`, `_drive`) in each frame. A value that stays from a broken attack bends the next pose.
- **A tail is a chain of mass points** with exact link lengths, a thin tip, ground friction and substeps (`whip.gd`). Correct the path of the tip in the last frames, so that it lands in the warning on the hit frame.
- A head or a fist is at its rest height on the hit frame, then it bounces. A hit that counts while the part is still in the air looks wrong.

**The last stand (25% health)**

- Start the phase from the health value. Test it with "set the health to 24% and step". A film scene that set the state by hand hid that the phase never started in a real fight.
- **Nothing breaks the scene.** Block `take()`, the kneel and each stun while it plays. The hero takes no hit while a camera scene runs (`main._hurt()`).
- The same first attack follows the scene each time. A rest (`gasp`, `pant`) follows each chain, at most 18 seconds apart.
- **The double step (`hasty()`) runs only in wind-ups and rests.** In a strike, a rush or a leap it shows as a stutter, and a simulated tail is late at the hit.
- A warning that `hasty()` doubles and a delayed call (`_later()`) that it does not double go out of step. Give such a warning its own kind.
- One head or limb does one attack at a time, also when the phase lets more attacks start.
- Make the phase harder with speed, chains and pursuit. Do not fill the floor: at most two element colours near the hero, and old pools fade near a new warning.
- **The body keeps its material.** Cracks cover at most a fifth of the body, and the colour stays at 70% or more of the calm value. A net of cracks on each plate made all four bosses look the same.

**The player must see the hero and the boss**

- A shape with a rim shows the hero through anything that covers her. She stays visible after a hit. The reticle has a constant contrast.
- Cue lines (cyan) are dim at rest and full near the hero. The global shader value `cue` hides them on the title screen and in scenes.
- A hit flash lights only the part that was hit, and it keeps the shading. A plain overlay made feet and fists blank.
- Nothing large hangs or stands between the play camera and the fight. Check each camera of the stage, also the overhead view.
- A very large warning shows an edge, moving arrows and a faint fill, so that a smaller warning inside it still reads.
- The drama of a phase belongs in the sky, the rim light and the far background. A colour wash over the floor hides the hero and the warnings.

**Work with many agents in one folder**

- `tools/film.sh` shares `.work/film/<scene>/` between agents. Copy a sheet out at once, or film into a private folder.
- A broken shader gives a plain white mesh. The film tools print `SHADER ERROR`: read it.
- A test suite with no result line on a busy machine is a timeout, not a failure. Run it again alone.
- `tests/perf.gd` adds the mirror cameras to its number. Compare GPU numbers only inside one quiet run.
- A constant in `street.gd` must not have the name of a constant in `suburb.gd`, `museum.gd` or `towers.gd`. The game then does not load.

## Lessons from the arena round

- **The warning comes from the same points as the hit.** For a limb that bends, simulate the strike ahead on a copy and paint the area that it covers. A straight box beside a curved tail was the first thing that the user saw.
- **A whip starts in the body.** The hips turn first and then brake. Release each link later than the link before it. Do not steer the tip to its goal: that looks solid. Print the peak speed and its frame for each link. Both must rise toward the tip.
- **A falling thing speeds up until the ground**, and it comes from a place that the player can see. A height of `u * u` with `u` from 1 to 0 brakes. That is why the old mirrors floated.
- **Cloth of a giant is the cloth of the hero in a space divided by his scale**, with slower time and more weight. Put the pins outside the collision capsules first, or the cloth tears.
- **Give each intro its own emotion and its own first action.** Four screams were one intro four times. Start from the title pose, let the skip work at each moment, and test the rest before the first attack after a skip.
- **The shape of the arena tells who lives there:** a roundabout for a guard, a crescent around a pool, a maze, a garden of victims. Something in it changes during the fight.
- **Write a round shore as one distance function**, not as a line with a constant z. Waves, sweeps, plants and hits then use the same shape. Keep the poses in the frame of the boss, and turn the frame.
- **Plan an attack with the walls.** Move or refuse a strike whose path touches a wall. A clamp during the strike throws the limb aside.
- **Test an attack from many random places.** Fixed scenes passed while 17 of 100 bot games had the fault.
- **A push that keeps limbs apart is a damped speed, not a jump of the position.** An exact solution in each frame made the heads shake.
- **Look at a strike at an angle, too.** A charge at the wall worked on the centre line and stopped 1.2 m short at 45 degrees.
- **A wait before a hit keeps its own warning.** A stagger clears the live warnings, and a ring that still waits then hits without one. Give such a warning another kind.

## Lessons from the bull charge

- **Print the real pose beside the wanted pose.** `INERTIA` added 14° of lean to each run, and the head went 2 m into the floor. The pose numbers looked correct.
- **A beam that turns must first stand still in its lane.** Hold it at least 12 frames, or it hits outside the warning.
- **When a limb meets the floor, turn the limb, not the body.** A lift of the whole trunk made his hips hop.
- **The palm faces the body when an arm hangs.** When a weapon trails behind the boss, keep the hand and turn the shaft in the grip. Look at the back of the fist in a side view.
- **Two or eight bot fights prove nothing about balance.** Compare 60 fights of each version.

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
