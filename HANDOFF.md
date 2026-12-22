# Handoff

Date: 22 December 2026. Read this file first, then [PLAN.md](PLAN.md).

## State in one minute

- The game is a boss rush in Godot 4.8 with GDScript. Greek titans invade modern cities.
- **Stage 0 is playable:** one full fight against Talos, a bronze giant. Double-click [play.cmd](play.cmd).
- All tests pass. All work is committed on the branch `main`. There is no remote.
- The last review scores were 9/10 for correctness and 9/10 for code quality and visuals. All work up to commit 33941c3 is reviewed.
- The last two threads changed the rig, the poses, the climb, the defeat fall, the fists and how Talos avoids the buildings. The newest thread built the audit and fixed the worst faults that it found. On 23 December the user played the game and said that it looks good. Then the defeat scene and the fight music changed, and both are reviewed.

## First action in the new thread

Ask the user to play once and to look at these points:

1. The new defeat scene of Talos (23 December), and the new hang on the wall (toes up, like a climber).
2. The wind-ups of the slam and the hurl. The chest must turn like a boxer.
3. Talos near the buildings when the hero stands in a bottom corner.
4. Any joint that still twists or snaps.

The user answered one old question: the fight is a little easy, and that is correct for stage 0. Later stages must be harder (PLAN section 10). These old questions have no answer yet:

- Which tricks did you find without help: cars, columns, water towers, or the ring on his gripping hand?
- Does the sword sound heavy enough? No agent can hear it.

Stage 1 starts only when the user says that the Talos fight feels good.

## The fight in short

| Moment | What happens |
|---|---|
| First half | Slam, barrage, sweep, stomp, leap, furnace beam, thrown boulder or car, wall climb |
| Ankle wound | A returned boulder, his own step or stomp on a boulder, or a heavy hit on the open plug. He holds his ankle, the Keres come, and he turns grey. All attacks are one third slower for 5.5 seconds. |
| Half health | Ichor glows, the light turns orange, wind-ups are shorter, and more attacks have a second part |
| Zero health | He kneels. The hero walks to a mark. One press fires the arrow. The shot throws him back, and he reels away from the hero. He stands tall, his knees give way, he reaches for the hero, his eyes go out, and he falls forward. His fist lands in front of the hero. |
| Fatal hit on the hero | Slow motion, the color drains, and the blade lands beside the hero. Space retries at once. |

PLAN section 6 has the full table of objects: car, column, water tower and tall building.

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
| Joints rotated in strange ways (a knee during the stomp) | `limb.gd` keeps each knee and elbow inside a hinge cone and turns a bend at most 7° in a frame (26° when the cone itself moves). The heel lifts when the shin leans more than 45° over the foot. The hips (`_pelvis()`) blend smoothly between the road and the wall. A shoulder cone stops a hand more than 60° behind the chest. The bot fights in the test check every joint in every frame. |
| A wind-up pulled the shoulder far back | The chest turns toward a hand that goes behind it (`_windup()`), as a boxer winds up. The slam and hurl twists had the wrong sign and are fixed. |
| Talos walked through the corner buildings to reach a hero in a bottom corner | The allowed width ramps from the street to the plaza between z -5.5 and -3 (`CORNER`). Each step aims inside that area, so he walks around the corner. Fists stay 2 m inside a building front, the chest stays 9.5 m inside, and elbows and knees turn away from a front (`_away()`). Feet keep 5 m from a front (`_escape()`). A test lets him fight with the hero at 5 spots and checks hips, head, knees, feet, fists and elbows against every building box. |
| The fingers were plain blocks | Each finger has three round bronze segments with gold joint balls and a domed knuckle. Bronze straps cross the palm. The left fist is a mirror image, so both thumbs are on the inner side. |
| The defeat collapse flopped, then a kneel looked like a squat, and a knee jumped. Then he turned to the right to fall, looked like he took a nap, and his legs moved on the end screen. | The fall follows motion capture of real falls and the clip `Death_B` of the hero pack: stagger, knees, hold, face. He never turns. `_lying_spot()` finds a spot where he can fall toward the hero with no building in the way. A dead titan does not breathe. Tests check the direction, the knee turn, face down, the distance to the hero, the fronts, and that no joint moves at the end. |
| The legs looked awkward | Hips 1.6 m higher, a smaller knee with a flat plate, and no knee below the road |
| The arena was a plain square | A street and a square, with cars, columns, water towers and a wall climb |
| Only "Space to retry" | Space starts, rolls and retries. No other retry prompt exists. |
| No impact | Hitstop, impact frames, camera kick, layered low sounds |
| The heavy attack is a light tap | A held charge, a leap, 14 to 23 frames of hitstop, double damage at full charge |
| Attacks need better telegraphs | Raise, heat, glint, strike |
| The sweep arrows pointed the wrong way | The chevrons in `zone.gdshader` point the way that the fist moves. A test checks the direction value. Check the shape in the `sweep` and `back` pictures. |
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
| Export Talos, the wing and the column after a change in `parts.js` | `bash tools/export.sh` |

**Scenes for `film.sh`**

- Attacks: `slam sweep back stomp rake leap hurl perch rage heavy combo`
- Objects and the wound: `carslam tower column graze`
- Endings: `finale death`
- Close views of the body: `climb legs angles`
- The defeat in 29 steps: `fall` (camera of the game), `fallside` (camera at the side), `fallleft` (death at the left edge)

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
| GPU time for each frame | `"$G" --path . --resolution 1920x1080 -s tests/perf.gd` |

The user may play while you work. Never stop a Godot process that you did not start. For risky changes, use a git worktree.

## The audit

The audit plays random games, measures faults and takes pictures of them. Follow [the audit-game skill](.claude/skills/audit-game/SKILL.md) after each change to a boss, an arena or the camera, and before you ask the user to play. It also tells how to add a new boss, terrain or check.

### Faults of Talos that are still open

These are the values in one game of the audit, before and after the repair of 22 December. A check in space counts four frames.

| Fault | Before | Now |
|---|---|---|
| Arms, legs, chest or crest in a building | 468 frames | 87 frames |
| Legs through an arm or the chest | 1417 frames | 736 frames, mostly in a deep crouch or kneel |
| Arm through his chest, head or other arm | 400 frames | 133 frames |
| The hero inside a leg | 87 frames | 3 frames |
| Ankles or knees bent the wrong way | 383 frames | 67 frames |
| Arms, legs or body jump in one frame | 33 frames | 14 frames |
| Arms or legs spin in one frame | 14 frames | 7 frames |

Two rows are a little worse than before: an elbow that bends backward (5 to 8 frames) and a foot that slides (7 to 12 frames).

Open and visible:

- An arm goes through a car or a column when the fist rests on the road.
- A barrage at the edge of the square can stretch an arm to 1.5 times its length, and a sweep to 1.4 times.
- Near a building an elbow can shake during the fight: `_away()` pushes it off the wall, and the limit of the joint pushes it back. The defeat scene does not use this push. Find a cure in `limb.gd`. An eased push was not enough.
- When he lies dead, his chest is up to 0.5 m in the road. The camera does not show it.

Two test limits are looser than before, because the old values needed fists and elbows that jumped:

- A joint can go 1.0 m into a building (before: 0.5 m). An elbow is 0.7 m inside for a few frames of a strike at the corner. The audit measures the real meshes.
- An elbow can pass its cone by 25° for a few frames (before: 1°). In return, the limit for a twist in one frame went from 70° to 45°.

## Code map

| File in `game/` | Job |
|---|---|
| `main.gd` | Rules, phases, hits, hitstop, impact frames, last shot, input |
| `player.gd` | Hero states: MOVE, ROLL, SWING, CHARGE, DEAD |
| `titan.gd` | Talos: walking, body springs, poses, attacks, joint limits, building keep-outs. It has about 1640 lines. |
| `hazards.gd` | Warnings, boulders, furnace beam, trench, shock ring, bullets, the last arrow. Extends `effects.gd`. |
| `effects.gd` | Sprays, flashes, craters, flying objects |
| `particles.gd` | One table of 19 particle looks with cached materials |
| `limb.gd` | One arm or leg with two bones. The bend stays inside a hinge cone and turns at most 7° in a frame, so a joint cannot snap over. |
| `arena.gd` | Cars, columns and water towers |
| `camera.gd` | Fight camera, shake, wide view for the climb, change to a scene |
| `cinema.gd` | Camera positions for the last shot and for the death of the hero |
| `keres.gd` | The five spirits at the wounded ankle |
| `street.gd` | City, ledges, barriers, light, objects that break. `mood()` turns the light orange in the second phase. |
| `hud.gd`, `sfx.gd`, `build.gd` | Screen drawing, sounds and music, mesh and material helpers |
| `tests/audit.gd`, `tests/referee.gd`, `tests/wild_bot.gd` | The audit: games and pictures, measurements, random players |
| `tests/test_referee.gd` | Plants a fault for each check and makes sure that the referee sees it |
| `tests/bot.gd` | A simple player for the full fights. It never uses the water towers. |

**How it works**

- `main.step(input)` advances the whole game by one frame. Tests set `main.manual = true` and call it directly.
- Hits use simple circles and spheres. There is no physics engine.
- An attack is one function that receives its frame number and returns true at the end. `_choose()` selects it.
- A hit must have a warning. Two tests match barrage and leap craters to their warnings.
- A wound (`bleed`) drains health, dims the ichor and removes `_fury` from the next attacks.
- `lagging()` skips every third frame of an attack and of its warnings, so both stay together.
- On the wall, `_wall_stand()` places both soles flat and `_wall_torso()` turns the chest toward the wall and opens it a little toward the hero. The gripping fist stays on the ledge from `street.gd`. `_on_wall` blends between the road and the wall.
- `_balance()` finds how far the body must lean so that each hand and foot is in reach, at most `LEAN_FAR` (6 m). `_strain` follows this value and gains speed slowly, so the body cannot jump. A strike sets `hand.goal`, so the body leans before the fist arrives.
- `limb.pose()` takes a hinge axis and a spread. The bend stays inside a cone around `axis × hinge`. `Limb.opening()` opens the cone when a limb points almost along the hinge axis. Knees use `_pelvis().x`, elbows use the negative chest x.
- `_place_hand()` holds all rules for a hand, in a fixed order: shoulder limit, own body and columns (`_off_body()`), road, building front, slow start, fold limit. A strike or a sweep skips the slow start, because the fist must stay in its warning circle.
- `_windup()` turns the chest toward a hand that is behind it. `_shove` spreads a hit push over a few frames.
- `street.front(z)` gives the x of the building front at a z. `street.CORNER_Z` (-9) is where the street houses start.
- A blast that Talos causes, or a car that the hero strikes, does not hurt the hero. An empty title turns the damage off.
- At zero health `doomed()` is true and `_step_finale()` takes control. `shot_down()` starts the fall. `fallen` counts its frames: `_tick_fall()` moves him back to `_grave`, and from `BUCKLE` on `_collapse()` places hips, feet and hands in the space of `_grave`. `KNEES`, `TOPPLE` and `THUD` are the moments of the hits. `cinema.defeat()` films it in one take.
- Space during the fall shows the result at once. He continues to fall behind it.
- The street barriers are in `street.props` with the key `barrier`. Only the dying titan breaks them (`crush()` checks `fallen`).
- The hero and Talos also use render layer 2. One light affects only that layer, so they stay clear of the background.
- Health share by part: plug 1.2, fists and body 0.5, feet 0.3. A finisher on the plug gives 3.0.

## Lessons so far

- For a body motion, look at real references first. Large bodies need more time: scale the time of a person by the square root of the size, about 3.6 for Talos.
- When a hand does not reach its target, look for a second function that moves it in the same frame.
- Read `furious()` once for each attack. A change in the middle of an attack broke its timing.
- The music was silent in the fight, because the ducking in `sfx.gd` reacted to each small sound. Measure the bus level in a bot fight after a change to the sound mix.
- Hitstop freezes `hazards.tick()`. A flash that starts on a hit stays at full brightness and can hide the hero.
- Keep raised limbs inside the screen. A test checks this.
- In headless mode the window is square. Do not use `unproject_position` in tests.
- GDScript treats some warnings as errors. Give a type to each variable that receives an untyped value.
- Smoothing can break a hit. The first slow start of the hands put the fists 2 m beside their circles, and no test saw it. The check `strike misses its circle` exists now.
- After you add a test, put the old bug back in a copy and check that the test fails.
- Rule tests run many steps inside one engine frame, so `queue_free()` does not finish there. If the life of a node matters, use `await process_frame` in the test.
- A slowed titan skips every third attack frame. Set `_stand` on the skipped frame too, or his feet walk away from the warning circle.
- Judge a pose from a close camera with `climb`, `legs` or `angles`. The play view hides bad joints.
- When a pose looks wrong, measure it: elbow angle, sole against the wall, knee height. Then add that number to a test.
- Do not loop an animation clip that starts at the hip. Play it once and hold it.
- Check a new object from the play camera. The haze and the boss bar can hide it.
- Trust only `bash tools/test.sh`. It also looks for `SCRIPT ERROR`. When `titan.gd` fails to compile, a direct test run can print `ALL PASSED` because no test ran.
- `cmd | grep ... && git commit` commits even when tests fail, because grep succeeds. Check the exit code of `tools/test.sh` first.
- Use only seeded random numbers in game logic. `_tremble()` once used the global generator, and the bot fights gave different results on each run.
- To find a joint problem, measure each joint in every frame of the bot fights, then print the attack and frame of the worst values. A pose that looks fine in a picture can still snap for one frame.
- Measure a joint flip as the twist about the limb axis. A change in world space includes the swing of the whole limb.
- A wrong turn sign in `_lean_to.y` looks like a bad joint. A positive value times `side` turns the chest toward that hand.

## Not checked

- Sounds by ear. Only levels and bass content were measured.
- A real gamepad, and a weak graphics card. One 1080p frame takes about 2.3 ms of GPU time on an RTX 5070 Ti.
- A browser build. The desktop game uses Forward+, and the web uses Compatibility, so it will look simpler.
- Difficulty for a person. The bot cannot die. In the last test fights it won in 74 to 106 seconds and took 1 to 14 hits.
- The new poses during play by a person. I checked films and numbers only.
- During fast strikes an elbow can twist up to 26° in one frame, because the elbow cone turns with the arm. The test allows 45°. The elbow can leave its cone for a few frames.
- During the wall climb Talos touches the wall on purpose. The building test skips those frames.

## Next work

1. Fix an open fault from the audit when it is visible in play. Run the audit after each fix.
2. Fix what the user finds when they play. Use `tests/balance.gd` before and after each change to the fight.
3. Before the Hydra, move the parts of `titan.gd` that both bosses need into shared code. `limb.gd` and `arena.gd` are already separate.
4. Stage 1 in PLAN section 13: the climb on Talos's arm, the Hydra, part powers, inheritance, and the scythe and rifle. The hero's climb on the arm does not exist yet. The current wall climb is an attack of Talos.

Open question from PLAN section 15: mythical creatures only, or half machine?

## Assets

- [game/CREDITS.md](game/CREDITS.md) lists each source. All downloaded models, sounds, music and pictures are CC0. The fonts use OFL.
- [concept-art](concept-art) holds the titan designs. Its `source` folder has a model for all six titans.
- [tools/assets](tools/assets) holds the scripts that made Talos, the sounds and the interface art:
  - `parts.js` defines the Talos parts, the gunblade, the wing of the Keres, the column, the rocks and the barriers.
  - `ui.mjs` draws the health and ammo pictures.
  - `prep.mjs`, `prep2.mjs` and `prep3.mjs` recolor textures and mix sounds. Run them in this order. `prep3.mjs` also uses finished sounds from the game folder.
  - `fxfix.mjs` makes the particle pictures transparent and exports Talos, the wing and the column.
- `tools/export.sh` runs the model export. It gives the same files as the ones in the game folder.
- The `prep` scripts also need the original downloads in a `dl` folder beside the script folder. They are not in the project.
  - `prep3.mjs` makes the newest sounds. Run `node prep3.mjs <dl folder> <audio folder>` in `.work/tool`.
  - It reads the folders `x_s1`, `x_s2` and `x_mw`. These are the three CC0 sound packs from opengameart.org: [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), [SFX 2](https://opengameart.org/content/100-cc0-sfx-2), [metal and wood](https://opengameart.org/content/100-cc0-metal-and-wood-sfx).
  - `prep.mjs` and `prep2.mjs` also need the Kenney pack. The Kenney site refused a download by script, so get it in a browser.
- `ui.mjs` runs from `.work/tool` with `node ui.mjs ../out`. Copy the pictures that you want from `.work/out/ui`.
- `tools/sheet.mjs` combines pictures into one sheet for a quick look.

## Working rules of the user

The global `CLAUDE.md` applies. In short:

- Write replies for a reader with ADHD. Write documents in Simplified Technical English.
- Write the minimum code, with no comments.
- Use the `audit-game` skill for each new feature of the game.
- After an implementation, two Opus reviewers check it until each score is 9 or more.
- Prove results with real output, not with "it compiles".
