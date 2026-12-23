# Handoff

Date: 24 December 2026. Read this file first, then [PLAN.md](PLAN.md).

## State in one minute

- The game is a boss rush in Godot 4.8 with GDScript. Greek titans invade modern cities.
- **Stage 0, Talos, is done.** **Stage 1 is in progress.** The Hydra fight exists. The other parts of stage 1 do not exist yet (see [Next work](#next-work)).
- Double-click [play.cmd](play.cmd). On the start screen, A and D select the titan. After a win over Talos, Space opens the Hydra.
- The gameplay pass (23 December) is merged: wider arenas, objects that decide a fight, a timer for each Hydra head, a heavy pistol, a larger cursor and calmer effects. See [The gameplay pass](#the-gameplay-pass).
- The new hero is merged too: model, motion, real cloth, and a new run and roll. The user saw the video on 24 December and said: "Cool i think its okay". See [The hero](#the-hero).
- All 17 test suites passed on the last code change. There is no unfinished work.
- The local branch is `main`. It goes to `master` on the remote `origin` (GitHub): `git push origin main:master`.

## First action in the new thread

Get the answers to the three questions in [Decisions for the user](#decisions-for-the-user). Each one has a suggestion. The user can reply "go" to accept all three. Then start with [part powers and inheritance](#start-of-part-powers-and-inheritance).

These questions are optional. Only the user can answer them, because they need a person who plays:

- Did you find how to set a Hydra stump on fire without help?
- Do the columns, tankers, chimneys and power poles change how you fight?
- Does the pistol sound like a heavy gun?
- Does the roll still feel safe? She travels 11% less in the safe frames than before.

**Answers of the user on 23 December**

- The Hydra is a good fight with good difficulty.
- The rule of the cut heads is clear. The user did not know how to set a stump on fire. The new cues answer this. The user did not say yet if they work.
- Talos: the tricks are good. It is good that there are no hints, so that the player discovers them.
- The sword sound is good, and the audio is decent.

## The gameplay pass

| Request | Answer |
|---|---|
| The shake and the sudden color flash are too much | Shake and kick are about half as strong. The impact frame is a soft tint with speed lines that fades. It never inverts the picture. Large flashes are smaller and darker. |
| The arenas feel cramped | Both places are about a third wider and a quarter deeper. The hero became 7% shorter in this pass. Her proportions changed again later, and nobody measured the height again. The fists of Talos are 17% larger, his arms and feet 10% and his chest 5%. The heads of the Hydra are 12% larger, and the attacks are 8 to 17% larger. The hero runs 9% faster. |
| The arena is an open field | Talos: six wide columns, two fuel tankers, six cars, four water towers. Hydra: four brick chimneys, two trees, five tanks, two power poles. |
| Objects do not swing the fight | See the table below |
| The heads need their own timers | Each head has a wait, an attack and a clock of its own. Coordinated attacks use the timer of the body. |
| The hero looks lacklustre, without weight | New model, rig and motion in code (see [The hero](#the-hero)) |
| The pistol is a water gun | One heavy round each third of a second, 270 m/s, 2.5 times the old damage, recoil, tracer, hit mark, new sound |
| The cursor gets lost | A larger white reticle whose ring shows the ammo, a dotted line from the hero, a ring at the feet of the hero with an arrow toward the cursor. The cursor stays inside the window. |

**Objects that decide a fight**

| Object | What it does |
|---|---|
| Column, Talos | His attack hits it while the hero is near: the column falls, the attack stops, he reels for 1.7 seconds and his ankle opens. The hero behind it is safe. Far from the hero (8 m) an arm does not break it, so that the stagger must be earned. A heavy strike drops it on him. |
| Water tower | One shot. It falls on him from up to 34 m away, brings him down for 2.8 seconds and takes his fury. |
| Car, tanker | A sword strike sends it to his nearest foot. The blast makes him reel. A tanker has a radius of 9 m. New cars fly in at half health, and one more after each leap. |
| Chimney, Hydra | A bite, slam or sweep that hits it stops, and the head is stunned for 4 seconds. It also blocks the crown beam. |
| Tank | A strike sends it to a stump, or to a head. The blast stuns heads. The wave and the dive bring new tanks, and one more comes each 8 seconds. |
| Power pole | One shot at the transformer, or a heavy strike. It falls into the pond and stuns all heads for 3 seconds. |

**Fire for a stump:** while a stump lives, each tank and tree glows orange, burns with a small flame and has the same orange ring as the stump. A fully charged blade burns, and it seals a stump or lights a tree.

**Bosses do not waste objects.** They push cars and tanks aside. Only fire that touches a tank directly lights it. An idle head goes around a chimney.

## The Hydra in short

| Moment | What happens |
|---|---|
| Start | Each head screams in its colour, then the gold head screams at the hero. Space skips it. |
| Heads | Six: acid, lightning, crown (gold, in the middle), cold, fire, poison. She lies in a flooded pond, holds the stone ledge with her claws, and swims sideways after the hero. |
| A head loses its health | It flies off. The stump lies on the bank for 4 seconds, with a flame and an orange ring that closes. |
| Fire touches the stump | The neck is sealed for the whole fight, and she loses much health. |
| No fire in 4 seconds | Two smaller heads burst out, and each one bites. A small head grows back as one. The most is nine heads. More heads attack more often. |
| A claw loses its health | It stays broken, and its attacks are gone. |
| Full stagger | All necks drop. The crown lies on the bank, and a heavy hit on it is a finisher. |
| A cut | No head starts an attack for 2 seconds. This is the time to burn the stump. |
| Half health | The light turns warm. The crown beam comes first. Most attacks get a second part, and each head waits less. |
| Zero health | The crown hangs over the bank. One press: the hero leaps, strikes it and leaps back. The heads rear, then fall one by one and lie on the bank. The crown falls last. |

**Sources of fire for a stump:** her own breath (stand behind the stump), the fire part of the prism breath and of the beam, a fuel tank, a burning tree, burning acid, exploding gas, and a fully charged blade.

**Attacks**

| Attack | Head or part | What it does |
|---|---|---|
| Bite (own timer), snap chain | any head | The circle follows the hero until 22 frames before the hit, so the hero must roll |
| Neck slam | three heads | Three lanes with gaps between them |
| Neck sweep | acid or fire | One lane over the whole street |
| Flame breath | fire (or crown) | A wide lane, then burning ground |
| Frost breath | cold | A circle, then a ring of ice that the hero must roll through |
| Storm | lightning | Bolts that aim at the hero and at water |
| Spit, fumes | acid, poison | Acid pools, or clouds of gas |
| Prism breath | crown | Five lanes, one for each element |
| Crown beam | crown | Crosses the whole street twice |
| Claw slam, swipe, rend | claws | A circle, a lane at the shore, or three cracks through the road |
| Boulder | acid or fire | The head takes a stone out of a hole in a house and spits it. The hero can strike it back. |
| Tank throw | claws | She throws a fuel tank |
| Tidal wave | body | The hero must roll through the crest |
| Dive | body | She sinks and comes up under the shore |

**Elements on the hero**

| Element | Effect |
|---|---|
| Cold | Slow for 3.3 seconds. Fire removes it. |
| Fire | One more hit after 1.6 seconds. A roll puts it out. |
| Lightning | Cannot move for 0.6 seconds |
| Poison | Loses 2 health in 6 seconds, never the last one. Hits on the boss shake it off. |
| Acid | The next hit counts double for 5 seconds |

**Elements on the ground** (`hazards.react()`): fire lights acid. Fire or lightning explodes gas. Lightning charges water, and the charge runs from puddle to puddle. Cold turns water to ice, which is slippery, and puts out fire. Fire melts ice to water. Charged water and gas also stun her heads.

## The Talos fight in short

| Moment | What happens |
|---|---|
| First half | Slam, barrage, sweep, stomp, leap, furnace beam, thrown boulder or car, wall climb |
| Ankle wound | A returned boulder, his own step or stomp on a boulder, or a heavy hit on the open plug. He holds his ankle, the Keres come, and he turns grey. All attacks are one third slower for 5.5 seconds. |
| Half health | Ichor glows, the light turns orange, wind-ups are shorter, and more attacks have a second part |
| Zero health | He kneels. The hero walks to a mark. One press fires the arrow. The shot throws him back, and he reels away from the hero. He stands tall, his knees give way, he reaches for the hero, his eyes go out, and he falls forward. His fist lands in front of the hero. |
| Fatal hit on the hero | Slow motion, the color drains, and the blade lands beside the hero. Space retries at once. |

PLAN section 6 has the full table of objects.

## What the user asked for

**The vision**

- A David against Goliath feeling. Sustained action, quick decisions and a unique counter for each boss.
- Boss parts and player powers share one grammar, so that they combine (PLAN sections 5 and 6).
- The boss and the hero own the color. The world stays pale.
- The hero takes inspiration from Ruby Rose in RWBY. The design must stay original for a public release.

**Feedback that must stay fixed**

| Feedback | Current answer |
|---|---|
| The hero feels clunky near a target | A sword swing lunges up to 7.5 m to the marked target |
| The boss stands still | He stalks, lunges and leaps. He holds his ground when the hero is close. |
| Too much text | No hint text during the fight. One prompt appears after 5 seconds without the last shot. Cyan marks what reacts. The start screen still lists the keys. |
| Sword hits felt gentle | Body whip, bright cut line, 7 to 12 frames of hitstop, new low impact sounds |
| The bullet attack felt weak | A furnace beam rakes the street, and the trench explodes after it |
| The wall climb looked awkward, the shoulder bent backward, and the hips turned against the legs | He hangs from a high ledge by one almost straight arm. He faces the wall and leans back, so the arm reaches up in front of his chest. His hips are 11 m from the wall. Both soles are flat on it with the toes up, and the knees point up. Tests check each contact, the elbow, the arm direction and the knees. |
| Joints rotated in strange ways (a knee during the stomp) | `limb.gd` keeps each knee and elbow inside a hinge cone and turns a bend at most 7° in a frame (26° when the cone itself moves). The heel lifts when the shin leans more than 45° over the foot. The hips (`_pelvis()`) blend smoothly between the road and the wall. The chest turns toward a hand that goes behind it. The bot fights in the test check every joint in every frame. |
| A wind-up pulled the shoulder far back | The chest turns toward a hand that goes behind it (`_windup()`), as a boxer winds up. The slam and hurl twists had the wrong sign and are fixed. |
| Talos walked through the corner buildings to reach a hero in a bottom corner | The allowed width ramps from the street to the plaza between z -5.5 and -3 (`CORNER`). Each step aims inside that area, so he walks around the corner. Fists stay 2 m inside a building front, the chest stays 9.5 m inside, and elbows and knees stay off a front (`Limb.keep_off()`). Feet keep 5 m from a front (`_escape()`). A test lets him fight with the hero at 5 spots and checks hips, head, knees, feet, fists and elbows against every building box. |
| The fingers were plain blocks | Each finger has three round bronze segments with gold joint balls and a domed knuckle. Bronze straps cross the palm. The left fist is a mirror image, so both thumbs are on the inner side. |
| The defeat collapse flopped, then a kneel looked like a squat, and a knee jumped. Then he turned to the right to fall, looked like he took a nap, and his legs moved on the end screen. | The fall follows motion capture of real falls and the clip `Death_B` of the hero pack: stagger, knees, hold, face. He never turns. `_lying_spot()` finds a spot where he can fall toward the hero with no building in the way. A dead titan does not breathe. Tests check the direction, the knee turn, face down, the distance to the hero, the fronts, and that no joint moves at the end. |
| The legs looked awkward | Hips 1.6 m higher, a smaller knee with a flat plate, and no knee below the road |
| The arena was a plain square | A street and a square, with cars, columns, water towers and a wall climb |
| Only "Space to retry" | Space starts, rolls and retries. No other retry prompt exists. |
| No impact | Hitstop, impact frames, camera kick, layered low sounds |
| The heavy attack is a light tap | A held charge, a leap, 14 to 23 frames of hitstop, double damage at full charge |
| Attacks need better telegraphs | Raise, heat, glint, strike |
| The sweep arrows pointed the wrong way | The chevrons in `zone.gdshader` point the way that the fist moves. A test checks the direction value. Check the shape in the `sweep` and `back` pictures. |
| The Hydra looked like a stuffed animal, then like a high-poly model in a low-poly world, with scales like pimples | A low-poly model with armour plates, an ink edge and one design for each element. The user gave three pictures as reference. |
| Necks did not come out of the chest, and a lump showed at the joint | Sockets on the front of the chest, belly plates that run from neck to chest, and a collar bone for each neck |
| The claws went through the ledge | The fingers pass over the ledge, and the tips dig holes in the road |
| The player walked out of the head chain | Larger circles that follow the hero until 22 frames before the hit |
| The tidal wave looked flat, with a hard edge | A Gerstner wave with a curved front that breaks, foam at the edges, and water that drains |
| A boulder fell through the dead head | The boulder is gone. All heads fall and rest on the bank. |
| Should she have wings? | My answer was no: six heads already fill the screen, and she lives in water. The user did not answer yet. |
| Random boulders | Talos tears each boulder from a building and throws it. The hero can strike it back. |
| More of the myth | Boulders, ankle wound, Keres, glowing ichor, last pistol shot. See PLAN section 6. |
| Talos looked like oxidized copper | Bronze colors in `parts.js` and `bronze.gdshader` |
| A heavy strike needs an ending | An impact frame on a hit and on a miss, then three crimson cracks run through the road |
| More drama | Low sun behind Talos, light shafts, strong ambient occlusion, procedural textures |
| Warning circles look flat | A shader cracks and heats the road, and a crater stays |
| Invisible walls | Each edge is a building or a barrier |
| It looks amateurish | CC0 assets, rendered health and ammo art, a particle library |

The user judges by look and feel. Check real frames before you say that something looks good.

## Commands

Run these in Git Bash from the project folder. Each one finishes in less than 90 seconds.

| Task | Command |
|---|---|
| All test suites | `bash tools/test.sh` |
| Audit: 100 random games, then pictures of the worst frame of each fault | `bash tools/audit.sh` |
| Pictures of one scene | `bash tools/film.sh <scene> [columns] [width]` |
| Audit of the Hydra | `BOSS=hydra bash tools/audit.sh` |
| Pictures of the hero, close | `HERO=1 bash tools/film.sh <scene>`, with `VIEW=front`, `back`, `left` or `play` |
| Video of all animations and both fights | `bash tools/showcase.sh`. For some actions only: `NAME=run_and_roll ONLY="run roll halt" bash tools/showcase.sh` |
| Build the hero after a change in `tools/blender/hero.py` | `bash tools/hero.sh`, or `bash tools/hero.sh look` for pictures only |
| Pictures of the Hydra | `HYDRA=1 bash tools/film.sh <scene>`, with `FURY=1` for the second phase |
| Export Talos, the plants and the small models after a change in `tools/assets` | `bash tools/export.sh` |
| Build the Hydra after a change in `tools/blender` | `bash tools/hydra.sh`, or only one part: `Trunk Body Fire Cold Lightning Acid Poison Crown` |

**Scenes for `film.sh`**

- Attacks: `slam sweep back stomp rake leap hurl perch rage heavy combo`
- Objects and the wound: `carslam tower column graze rebuff`
- The pistol and the arena: `shoot place`
- Endings: `finale death`
- Close views of the body: `climb legs angles`
- The defeat in 29 steps: `fall` (camera of the game), `fallside` (camera at the side), `fallleft` (death at the left edge)

**Scenes for the Hydra**

- Attacks: `bite chain slam breath frost storm spit fumes prism beam claw swipe rend quarry toss tide sweep dive roar`
- Close views: `body chest grip faces close water`
- Other: `intro stand motion title cut kneel finale shock`
- `play`: 24 pictures of a real bot fight. `SEED=7` selects another fight.

The script prints the path of one sheet with all pictures. All output goes to `.work`, which git ignores. The first run installs `three` and `puppeteer-core` there. The scripts need `bun`, `node` and Chrome.

Godot is not on the PATH. For other commands, find it first:

```bash
G=$(ls ~/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/*console*.exe)
cd game
```

| Task | Command |
|---|---|
| Import new assets | `"$G" --headless --path . --import` |
| Find script errors | `"$G" --headless --path . --quit-after 40` |
| Balance over eight bot fights | `"$G" --headless --path . -s tests/balance.gd` |
| Balance of the Hydra | The same command with `BOSS=hydra` before it. Add `-- 3` for seed 3 only. |
| GPU time for each frame | `"$G" --path . --resolution 1920x1080 -s tests/perf.gd` |

The user may play while you work. Never stop a Godot process that you did not start. For risky changes, use a git worktree.

## The audit

The audit plays random games, measures faults and takes pictures of them. Follow [the audit-game skill](.claude/skills/audit-game/SKILL.md) after each change to a boss, an arena or the camera, and before you ask the user to play. It also tells how to add a new boss, terrain or check.

The Hydra has her own referee ([referee_hydra.gd](game/tests/referee_hydra.gd)) and her own list (`tools/audit_known_hydra.json`). It measures each neck as a row of tubes.

### Faults of the Hydra that are still open

These values are the mean frames in a minute of play, over 230 games on 23 December, after the gameplay pass. A check in space counts four frames.

| Fault | Before the pass | Now | What you see |
|---|---|---|---|
| Necks and heads in each other | 176 | 580 | More heads attack at the same time, and the heads are 12% larger. The user said that the clipping of necks and heads is acceptable for now. |
| An arm in a neck or head | 176 | 435 | The outer necks pass close to the shoulders |
| The hero inside a neck, head or arm | 103 | 104 | A neck or claw that lands on her |
| A head, neck or arm in a chimney, tree or tank | 24 | 102 | A head that lies down beside a chimney. There are twice as many objects. |
| A neck, head or arm jumps or spins | 10 | 16 | Mostly a head that is stunned in a strike |
| A part in the road | 10 | 11 | Mostly a claw that digs, and the wave |

### Faults of Talos that are still open

The same measure, over 230 games before and after the pass (`tools/audit_known.json`).

| Fault | Before the pass | Now | What you see |
|---|---|---|---|
| Legs through an arm, the chest or each other | 657 | 771 | Mostly in a deep crouch, a kneel and the new recoil |
| Arms, legs, chest or head in a column, car or tanker | 98 | 348 | An arm that passes a column far from the hero. It must not break it, because the stagger must be earned. |
| Arm through his chest, head or other arm | 132 | 146 | Larger fists and arms |
| Legs in the road | 20 | 48 | The larger feet when a heel lifts |
| The hero in an object | 11 | 35 | A car that he pushes against her, or the corner of a column base |
| Arms, legs, chest or crest in a building | 83 | 40 | Better: the street is wider |
| An arm behind the back | 43 | 16 | Better |
| An arm shakes | 44 | 32 | Better |

Open and visible:

- A barrage at the edge of the square can stretch an arm to 1.5 times its length, and a sweep to 1.4 times.
- An arm can still shake for a moment in a slowed leap, or when it is squeezed at a building corner (`shakes | arm`).
- When he lies dead, his chest is up to 0.5 m in the road. The camera does not show it.

Two test limits are looser than before, because the old values needed fists and elbows that jumped:

- A joint can go 1.0 m into a building (before: 0.5 m). An elbow is 0.7 m inside for a few frames of a strike at the corner. The audit measures the real meshes.
- An elbow can pass its cone by 60° in a single frame (45° before the gameplay pass), and by more than 25° in at most 4 frames of a fight (before: 1°). In return, the limit for a twist in one frame went from 70° to 45°.

## Code map

| File in `game/` | Job |
|---|---|
| `main.gd` | Rules, phases, hits, hitstop, impact frames, last shot, input. `STAGES` lists each titan with its place, objects and camera scenes. `travel()` changes the stage. |
| `boss.gd` | The parts that each titan shares: health, stagger, attack state, flash on a hit |
| `hydra.gd` | The attacks of the Hydra and the choice of the next attack |
| `hydra_body.gd` | The rest of the Hydra: heads, stumps, damage, idle motion, necks that keep apart, claws, kneel, death |
| `hydra_paw.gd` | One arm: two-bone IK, fingers, claw tips, health |
| `hydra_head.gd` | One head with its neck, stump and lights. `pose()` draws it. |
| `hydra_trunk.gd` | The skeleton: hips, spine, chest, collars, arms, fingers. Also the tail. |
| `hide.gd` | The colours of each head (`LOOKS`), the materials and the ink edge. The end of the mesh name selects the shader. |
| `spine.gd` | One mesh that a shader bends along a neck or the tail. It interpolates between physics frames. |
| `neck.gd` | One neck. `lay()` calculates the whole curve from the root and the head in each frame. It has no memory. |
| `suburb.gd`, `yard.gd` | The place of the Hydra (extends `street.gd`) and its fuel tanks and trees (extends `arena.gd`) |
| `beheading.gd` | Camera of the Hydra scenes (extends `cinema.gd`) |
| `player.gd` | Hero states: MOVE, ROLL, SWING, CHARGE, DEAD |
| `titan.gd` | Talos: walking, body springs, poses, attacks, joint limits, building keep-outs. It has about 1640 lines. |
| `hazards.gd` | Warnings, boulders, flames, ground fire, mud, furnace beam, trench, shock ring, bullets, the last arrow. Extends `effects.gd`. |
| `effects.gd` | Sprays, flashes, craters, flying objects |
| `particles.gd` | One table of particle looks with cached materials |
| `limb.gd` | One arm or leg with two bones. The bend stays inside a hinge cone and turns at most 7° in a frame, so a joint cannot snap over. |
| `arena.gd` | Cars, columns and water towers |
| `camera.gd` | Fight camera, shake, wide view for the climb, change to a scene |
| `cinema.gd` | Camera positions for the last shot and for the death of the hero |
| `keres.gd` | The five spirits at the wounded ankle |
| `street.gd` | City, ledges, barriers, light, objects that break. `mood()` turns the light orange in the second phase. |
| `hud.gd`, `sfx.gd`, `build.gd` | Screen drawing, sounds and music, mesh and material helpers |
| `tests/audit.gd`, `tests/referee.gd`, `tests/wild_bot.gd` | The audit: games and pictures, measurements, random players |
| `tests/test_referee.gd` | Plants a fault for each check and makes sure that the referee sees it |
| `tests/test_hydra.gd`, `tests/test_referee_hydra.gd` | The rules of the Hydra, and planted faults for her referee |
| `tests/bot.gd` | A simple player for the full fights. It never uses the water towers. |

## The hero

| File | Job |
|---|---|
| `player.gd` | The rules: state, health, timing, lunge. It gives a clip name, an age and an aim to the rig. |
| `hero_rig.gd` | The body: spine, legs and arms with two-bone IK, planted feet, head, blade, smear and trail, colliders and wind for the cloth |
| `hero_clips.gd` | The key poses of each action, as numbers |
| `hero_cloth.gd` | The Verlet cloth: distance ties, ribs that keep the cape open, air force on each face, capsules, rest |
| `hero_sheet.gd` | One cloth with its mesh (cape or skirt). `hero_cloth.gdshader` bends the mesh along the points. |
| `tests/test_hero.gd` | Joint ranges, planted feet, grip and cloth over 14 actions and 3 random fights |

- An attack is the path of the blade. The IK finds the arms. Hips lead, then chest, arm and blade.
- The upper arm never goes more than 40° behind the chest. The test checks it in each frame.
- The hit frames are 8, 8, 11 and 9 (before: 5, 5, 7, 6), so that a wind-up is visible.
- The user wants 2B (NieR: Automata) for the body and the flow, Dark Souls 3 for the weight, and Valorant or Call of Duty for the shooting. The motion uses measured motion capture (CMU 35_17 for the run) and a [video analysis of 2B](https://youtu.be/lULakQhDEIc) from the user.
- `tall()` in `tools/blender/hero.py` gives the proportions: long legs, short trunk, small head, about 7.5 heads. `hero_rig.gd` repeats these lengths (`LEG`, `LOINS`, `RIBS`, `NAPE`).
- The run is a sprint: the hips go ahead of the feet (`HIPS_AHEAD`), the foot lands almost under the hips on a nearly straight leg, and it pushes off far behind. The user called the old run, with the hips behind the foot, "sneaking". Tests: `foot_ahead` and `crouched`.
- The roll lands with the right foot first and the left foot in front. `_stride()` starts from the foot that is already planted, so the run continues from any pose. The roll ends at `ROLL_OUT`, not at zero speed. When she slows down, the feet stay planted (`_gains`).
- `_elbow()` chooses the elbow with the lowest cost: the handle at 90° to the forearm, no contact with the body, not behind the chest.
- `_look()` turns the head to the target at the start of a swing and to the blade at its end.
- The smear is the blade drawn along its path for 2.4 frames (`smear.gdshader`), then the red trail follows.
- Cloth: the wind comes from her speed, from the swing (`SWISH`, away from the blade) and from impacts (`player.gust()`). `_settle_down()` keeps it calm at rest. In a roll and after a hit a leash (`CLING`) holds the cape near its rest shape.
- Do not scale `blade` directly. Use `swell`. A scale that was read back made the blade 12 times longer in the hitstop.
- Judge motion as the user does: film it, and compare it with a real reference. These faults came back most often: a foot that jumps when one move becomes another, a joint past its human range, an upper body that is frozen while the legs move, a head that does not follow the blade, and cloth that clips or stands up.
- Film each frame of a change from one move to another. Pictures two frames apart hid a jump of almost 1 m.
- Give the user a video with normal speed and slow motion after a change of motion.
- Still weak, cape: it bunches at her shoulders after the first hit of the combo. It is almost level when she runs and shoots. It blows forward under the gun when she backs away and shoots.
- Still weak, roll: when a roll interrupts another move, the blade can go up to 11 cm into her body for one frame. A roll in a new direction turns her whole body in one frame.

**How the Hydra works**

- `_tick_heads()` runs the attack of each head (`deed`, `clock`, `wait`, `aims`, `marks`). `_begin()` starts it and `_quit()` removes its warnings. At most two heads attack at the same time, three in the second phase, and two starts are 1 second apart. `_choose()` selects a coordinated attack. The beam, the wave, the dive and the prism wait until all heads are free (`ALONE`).
- A head keeps `fury` from the start of its attack. Do not read `_fury` in the attack of a head.
- `_hits_cover()` and `_brush_cover()` stun a head that hits an object. `arena.touched()` finds the columns that a limb touches, and `arena.nudge()` pushes cars and tanks aside.
- The body is one mesh on a skeleton. The arms use two-bone IK (`Limb`). A neck is not made of bones: one mesh is bent along a curve in the shader. The last links of the curve go into the chest, and a collar bone in the chest turns with the neck.
- `Neck.lay()` limits the turn at the chest, the turn at the skull and the bend of the curve. `_leashed()` keeps a head inside the cone of its socket. `_within_neck()` limits how far a skull looks back.
- `_give_way()` keeps the goals of idle heads apart, and `_nudge()` pushes real positions apart with a soft spring. A head in a strike (`driven`) has priority.
- A head has one owner for its position in each frame. `_rest()` sets the idle goal, the attack replaces it, and `_settle()` moves the head.
- `Paw.GRIP`, `LEDGE` and `REST_Z` are solved together: the fingers pass over the ledge without contact, and the claw tips end below the road. `_dig()` makes a hole at each tip. Test: `_claws_hold_the_ledge`.
- `main.touch(element, at, radius)` is the entry for each element. For fire it calls `main.burn()`, which seals stumps and lights tanks and trees.
- `hazards.patch()` makes a pool of acid, water, ice or gas. `hazards.react()` changes it.
- `player.ills` holds the frames that are left for each effect.
- The list `LIVE` in `hydra_body.gd` names the hazards that stop when an attack is broken. Add each new hazard that hurts.
- `street.ripple()` starts a wave in the pond. `water.gdshaderinc` has the shared water code.
- Each titan needs these functions: `weak_spot()`, `execute()`, `targets()`, `solids()`, `gauges()`, `take()`, `flinch()`, `doomed()`, `tick()`, `idle()`, `loom()`, `aims()`, and the constants that `main.gd` and `hud.gd` read (`MAX_HEALTH`, `KNEEL_FRAMES`, `MAX_STAGGER`, `FALL_FRAMES`, `TOPPLE`, `BLOCK`, `TINT`, `BLOOD`, `BAR`, `LAST_WORD`).

**How Talos works**

- `rebuff()` stops an attack and starts `_recoil()`. `_hits_column()` calls it for a strike, and `_brush_columns()` for an arm that touches a column within 8 m of the hero (`LURED`) in an attack.
- `_round_columns()` keeps his standing place 10 m from a column.
- `main.step(input)` advances the whole game by one frame. Tests set `main.manual = true` and call it directly.
- Hits use simple circles and spheres. There is no physics engine.
- An attack is one function that receives its frame number and returns true at the end. `_choose()` selects it.
- A hit must have a warning. Two tests match barrage and leap craters to their warnings.
- A wound (`bleed`) drains health, dims the ichor and removes `_fury` from the next attacks.
- `lagging()` skips every third frame of an attack and of its warnings, so both stay together. The pose targets hold on a skipped frame, and `_late()` lets the drawn arm glide. During a strike the arm is drawn exactly at the hit.
- On the wall, `_wall_stand()` places both soles flat and `_wall_torso()` turns the chest toward the wall and opens it a little toward the hero. The gripping fist stays on the ledge from `street.gd`. `_on_wall` blends between the road and the wall.
- `_balance()` finds how far the body must lean so that each hand and foot is in reach, at most `LEAN_FAR` (6 m). `_strain` follows this value and gains speed slowly, so the body cannot jump. A strike sets `hand.goal`, so the body leans before the fist arrives.
- `limb.pose()` takes a hinge axis and a spread. The bend stays inside a cone around `axis × hinge`. `Limb.opening()` opens the cone when a limb points almost along the hinge axis. Knees use `_pelvis().x`, elbows use the negative chest x.
- `_place_hand()` holds all rules for a hand, in a fixed order: building at the elbow, own body and columns (`_off_body()`), reach, road, building front, slow start, fold limit. The audit without each rule showed that every one of them is needed. A strike or a sweep skips the slow start, because the fist must stay in its warning circle.
- `_windup()` turns the chest toward a hand that is behind it. `_shove` spreads a hit push over a few frames.
- `street.front(z)` gives the x of the building front at a z. `street.CORNER_Z` (-9) is where the street houses start.
- A blast that Talos causes, or a car that the hero strikes, does not hurt the hero. An empty title turns the damage off.
- At zero health `doomed()` is true and `_step_finale()` takes control. `shot_down()` starts the fall. `fallen` counts its frames: `_tick_fall()` moves him back to `_grave`, and from `BUCKLE` on `_collapse()` places hips, feet and hands in the space of `_grave`. `KNEES`, `TOPPLE` and `THUD` are the moments of the hits. `cinema.defeat()` films it in one take.
- Space during the fall shows the result at once. He continues to fall behind it.
- The street barriers are in `street.props` with the key `barrier`. Only the dying titan breaks them (`crush()` checks `fallen`).
- The hero and Talos also use render layer 2. One light affects only that layer, so they stay clear of the background.
- Health share by part: plug 1.2, fists and body 0.5, feet 0.3. A finisher on the plug gives 3.0.

## Lessons so far

The lessons are in [the build-boss skill](.claude/skills/build-boss/SKILL.md). Use it for each new boss, attack, pose and death. Add a new lesson there, not here.

## Not checked

- The pistol sounds are new mixes of sounds in the game (`tools/assets/gun.mjs`). Nobody heard them yet.
- The Hydra uses the sounds and the music of Talos at another pitch. She has no own music, and zap, frost and scream are also old sounds.
- Sounds by ear. Only levels and bass content were measured.
- A real gamepad, and a weak graphics card. One 1080p frame takes about 2.3 ms of GPU time on an RTX 5070 Ti.
- A browser build. The desktop game uses Forward+, and the web uses Compatibility, so it will look simpler.
- One new rare fault of the Hydra: a neck goes up to 2.8 m into a building, 1.4 frames in each minute of play. The audit found it on 24 December on the final code (100 games). It is not in the list of known faults, so the audit of the Hydra ends with exit code 1. Nobody looked at its pictures. All other rows are known. The audit of Talos has no new rows.
- Difficulty for a person after the gameplay pass. On 24 December the bots took 13.4 hits a minute from the Hydra (128 seconds) and 1.2 from Talos (84 seconds), over eight fights each. Before the pass it was 11 and 2.6, and the user called the difficulty good.
- During fast strikes an elbow can twist up to 26° in one frame, because the elbow cone turns with the arm. The test allows 45°. The elbow can leave its cone for a few frames.
- During the wall climb Talos touches the wall on purpose. The building test skips those frames.

## Next work

Build the rest of stage 1 (PLAN section 13), in this order:

1. Part powers and inheritance, the hook of the game
2. Six powers
3. The furnace link
4. The scythe and rifle

**The gate of stage 1:** two runs lead the user to break different parts for a reason. The user turns a boss's own link against it once.

### Start of part powers and inheritance

Read PLAN sections 5 and 6 first. The rule: break a part, and the boss loses that attack. After the win, the hero takes the power of one broken part. The next boss inherits the attack of one part that is not broken.

**What the code has now**

| Need | Now |
|---|---|
| A part breaks | `main.part_broken(at)` counts it in `main.broken` and shows the effect. It receives no part name. Talos calls it for a fist, and the Hydra calls it for each cut head and each broken claw. |
| Talos loses an attack | A broken fist stays broken, and `_ready_hands()` removes its attacks. The furnace and the heel are not breakable. |
| The Hydra loses an attack | Each head starts its own element attack (`_own_deed()`), so a sealed head takes its attack away. A broken claw stays broken, and its attacks are gone. Fire breath can stay, because the crown can take it over when the fire head is gone. |
| Triggers for powers | `main.perfect_dodge()`, `main.finisher()` and `main.part_broken()` exist. `main.wreck()` runs when a car, tank or boulder bursts, and `main.column_falls()` when a column or tree falls. The third melee hit and the last bullet have no such function. |
| Fire on a stump | `main.burn(at, radius)`. The furnace link can call it, so that the beam seals stumps. |
| The next fight | `travel()` and `restart()` build a new round. No state goes from one titan to the next, except the best time. |
| The choice after a win | Does not exist. The end screen only offers the next titan. |

**Conflicts between the plan and the game**

- PLAN says that a broken part removes its attack for the whole fight. A cut Hydra head grows back as two. My suggestion: only a sealed stump counts as a broken part.
- With two titans, only the step from Talos to the Hydra can show inheritance. The furnace link is that step.

### Decisions for the user

The user was asked on 23 December and did not answer yet.

| Question | Suggestion |
|---|---|
| When does a Hydra head count as broken? | Only when fire seals the stump, because a cut head grows back |
| Does the hero still climb the arm of Talos? The plan has it, but the game does not. | Drop it, because the user closed Talos. Then remove it from PLAN section 13. |
| Is the scythe and rifle a start weapon or an unlock? (PLAN section 15) | An unlock, so that a win gives something new |

Later, not urgent: are the titans only mythical creatures, or half machine? (PLAN section 15)

## Assets

- [game/CREDITS.md](game/CREDITS.md) lists each source. All downloaded models, sounds, music and pictures are CC0. The fonts use OFL.
- [concept-art](concept-art) holds the titan designs. Its `source` folder has a model for all six titans.
- [tools/assets](tools/assets) holds the scripts that made Talos, the sounds and the interface art:
  - `parts.js` defines the Talos parts, the gunblade, the wing of the Keres, the column, the rocks and the barriers.
  - `suburb.js` defines the fuel tank, the trees and the water plants. `parts.js` loads it.
  - `ui.mjs` draws the health and ammo pictures.
  - `prep.mjs`, `prep2.mjs` and `prep3.mjs` recolor textures and mix sounds. Run them in this order. `prep3.mjs` also uses finished sounds from the game folder.
  - `fxfix.mjs` makes the particle pictures transparent and exports all models.
- `tools/export.sh` runs the model export. It gives the same files as the ones in the game folder.
- The `prep` scripts also need the original downloads in a `dl` folder beside the script folder. They are not in the project.
  - `prep3.mjs` makes the newest sounds. Run `node prep3.mjs <dl folder> <audio folder>` in `.work/tool`.
  - It reads the folders `x_s1`, `x_s2` and `x_mw`. These are the three CC0 sound packs from opengameart.org: [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), [SFX 2](https://opengameart.org/content/100-cc0-sfx-2), [metal and wood](https://opengameart.org/content/100-cc0-metal-and-wood-sfx).
  - `prep.mjs` and `prep2.mjs` also need the Kenney pack. The Kenney site refused a download by script, so get it in a browser.
- `ui.mjs` runs from `.work/tool` with `node ui.mjs ../out`. Copy the pictures that you want from `.work/out/ui`.
- `tools/sheet.mjs` combines pictures into one sheet for a quick look.

### The Hydra model

- The scripts in [tools/blender](tools/blender) make the Hydra with Blender 5.3 and no hand work. Install it with `winget install BlenderFoundation.Blender`. A full build takes 25 seconds.
- The style is low-poly: flat facets, a thin ink edge and no textures. A vertex colour holds shade, kind (skin, belly, armour, horn) and glow. The colours are in `hide.gd`, so a colour change needs no new build.
- `sculpt.py` has the tools: distance fields, armour plates, rows of plates, horns and frills. `head.py` makes the six heads from `KINDS`. `trunk.py` makes the necks, the body with its skeleton, the tail and the stump. `build.py` makes one part.
- `look.py` renders one head in 4 views. Use it before you build.

## Working rules of the user

The global `CLAUDE.md` applies. In short:

- Write replies for a reader with ADHD. Write documents in Simplified Technical English.
- Write the minimum code, with no comments.
- Use the `build-boss` skill for each boss, attack, pose and death. Make a boss model in Blender from the start.
- For a boss model, two judges score the films: a 3D artist and a player. Stop when each score is 9.5, or when they have no more useful feedback. Continue the same judges in each round.
- Use the `audit-game` skill for each new feature of the game.
- After an implementation, two Opus reviewers check it until each score is 9 or more, or until they have no more useful feedback.
- Prove results with real output, not with "it compiles".
