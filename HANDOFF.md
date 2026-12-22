# Handoff

Date: 23 December 2026. Read this file first, then [PLAN.md](PLAN.md).

## State in one minute

- The game is a boss rush in Godot 4.8 with GDScript. Greek titans invade modern cities.
- **Stage 0, Talos, is done.** The user said on 23 December: "We are done with talos."
- **Stage 1 is in progress.** The Hydra fight is complete and playable. The other parts of stage 1 do not exist yet (see [Next work](#next-work)).
- Double-click [play.cmd](play.cmd). On the start screen, A and D select the titan. After a win over Talos, Space opens the Hydra.
- The Hydra work is on the branch `hydra`. There is no remote.

## First action in the new thread

Ask the user to play the Hydra once and to answer these questions:

1. Does she look like a threat now? The user called the first model "a stuffed animal", so it was replaced.
2. Is the rule clear without text: a cut head grows back as two, and fire stops it?
3. Does the difficulty feel right after Talos?

These old questions about Talos have no answer yet:

- Which tricks did you find without help: cars, columns, water towers, or the ring on his gripping hand?
- Does the sword sound heavy enough? No agent can hear it.

## The Hydra in short

| Moment | What happens |
|---|---|
| Start | Five heads: two fangs, one marsh, one flame, and the gold crown in the middle. She lies in a flooded pond and swims sideways after the hero. |
| A head loses its health | It flies off. The stump lies on the bank for 4 seconds, and a cyan ring closes around it. |
| Fire touches the stump | The neck is sealed, and she loses much health |
| No fire in 4 seconds | The stump swells. Two smaller heads burst out at the hero, and each one bites. A small head grows back as one. The most is nine heads. |
| Full stagger | All necks drop. The crown lies on the bank, and a heavy hit on it is a finisher. |
| Half health | The light turns warm. Most attacks get a second part, and a free head bites between attacks. |
| Zero health | The crown lies on the bank. One press: the hero jumps and cuts it off. The necks fall one by one. The last neck breaks a rock from a house, and the rock buries the crown, as in the myth. |

**Colours:** fang is violet, marsh is green, flame is red and orange, the crown is gold. The neck, eyes, throat and drool of a head have the colour of its power.

**Between attacks:** every 45 to 100 frames a free head acts. It lunges and stops, snaps at its neighbour, or rears. This does no damage.

**Attacks:** bite, snap chain (one bite for each head), neck slam, flame breath, marsh spit, neck sweep, dive, roar.

**Sources of fire:** her own breath (stand behind the stump), a fuel tank, and a burning tree. When no flame head is left, the crown breathes fire, so a stump can always burn.

**More rules:** A head that bites a fuel tank is stunned. Mud from the marsh head slows the hero, and fire dries it.

## The Talos fight in short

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
| The Hydra looked like a stuffed animal | A new model from Blender: scales, armour, horns, wet mouths, claws, eyes with lids. Each neck has the colour of its power. Two judges scored it in four rounds, from 7 to 9 of 10. The user asked for 9.5 or no more useful feedback. The artist had no more feedback. The last two points of the player judge are done, but the judge did not see them. |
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
| Pictures of the Hydra | `HYDRA=1 bash tools/film.sh <scene>`, with `FURY=1` for the second phase |
| Export Talos, the plants and the small models after a change in `tools/assets` | `bash tools/export.sh` |
| Build the Hydra after a change in `tools/blender` | `bash tools/hydra.sh`, or only one part: `Trunk Fang Marsh Flame Crown` |

**Scenes for `film.sh`**

- Attacks: `slam sweep back stomp rake leap hurl perch rage heavy combo`
- Objects and the wound: `carslam tower column graze`
- Endings: `finale death`
- Close views of the body: `climb legs angles`
- The defeat in 29 steps: `fall` (camera of the game), `fallside` (camera at the side), `fallleft` (death at the left edge)

**Scenes for the Hydra**

- Attacks: `bite chain slam breath spit sweep dive roar`
- Other: `stand motion faces close title cut kneel finale`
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

These values are the mean frames in a minute of play, over 230 games on 23 December.

| Fault | Frames a minute | What you see |
|---|---|---|
| A neck or head in another one | 290 for all necks together | Necks that cross during an attack, or two heads that bite the same place |
| A head or neck in a tree or tank | 31 | A neck goes through a tree top during a sweep or a bite at the side |
| A neck jumps or spins | 22 | Mostly when she comes out of the water |
| A neck bends too far | 11 | A tight curve when the head is near the body |
| The hero inside a head or neck | 5 | A head that lands on him |
| A head in a house | 0.6 | A bite in a corner of the arena |

The list still holds two rare rows: a hit without a warning, and a strike that misses its circle. They came from a head that did two attacks at once. That bug is fixed, and both rows were gone in the last 100 games.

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
- Beside a house front, his elbows point behind his chest more often, mostly in the rake and the leap. The row `arm behind the back` went from 24 to 43 frames a minute. This is the price of arms that do not shake at a wall: `keep_off()` can swing an elbow backward.
- An arm can still shake for a moment in a slowed leap, or when it is squeezed at a building corner. The audit row is `shakes | arm`, 44 frames a minute (1159 before the repair of 23 December).
- When he lies dead, his chest is up to 0.5 m in the road. The camera does not show it.

Two test limits are looser than before, because the old values needed fists and elbows that jumped:

- A joint can go 1.0 m into a building (before: 0.5 m). An elbow is 0.7 m inside for a few frames of a strike at the corner. The audit measures the real meshes.
- An elbow can pass its cone by 45° in a single frame, and by more than 25° in at most 4 frames of a fight (before: 1°). In return, the limit for a twist in one frame went from 70° to 45°.

## Code map

| File in `game/` | Job |
|---|---|
| `main.gd` | Rules, phases, hits, hitstop, impact frames, last shot, input. `STAGES` lists each titan with its place, objects and camera scenes. `travel()` changes the stage. |
| `boss.gd` | The parts that each titan shares: health, stagger, attack state, flash on a hit |
| `hydra.gd` | The Hydra: stumps, attack choice, attacks, death |
| `hydra_head.gd` | One head with its neck, stump and lights. `pose()` draws it. |
| `hydra_trunk.gd` | The body, the two arms that step after the body, and the tail |
| `hide.gd` | The colours of each head (`LOOKS`) and the materials. `wear()` selects the shader from the end of the mesh name. |
| `spine.gd` | One mesh that a shader bends along a neck or the tail. It interpolates between physics frames. |
| `neck.gd` | One neck. `lay()` calculates the whole curve from the root and the head in each frame. It has no memory. |
| `suburb.gd`, `yard.gd` | The place of the Hydra (extends `street.gd`) and its fuel tanks and trees (extends `arena.gd`) |
| `beheading.gd` | Camera of the Hydra scenes (extends `cinema.gd`) |
| `player.gd` | Hero states: MOVE, ROLL, SWING, CHARGE, DEAD |
| `titan.gd` | Talos: walking, body springs, poses, attacks, joint limits, building keep-outs. It has about 1640 lines. |
| `hazards.gd` | Warnings, boulders, flames, ground fire, mud, furnace beam, trench, shock ring, bullets, the last arrow. Extends `effects.gd`. |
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
| `tests/test_hydra.gd`, `tests/test_referee_hydra.gd` | The rules of the Hydra, and planted faults for her referee |
| `tests/bot.gd` | A simple player for the full fights. It never uses the water towers. |

**How the Hydra works**

- A head has one owner for its position in each frame. `_rest()` sets the idle goal, the attack replaces it, and `_settle()` moves the head. A strike sets `driven` and writes `pos` directly, so the head is exactly on its circle.
- `_give_way()` moves an idle head away from a neck that attacks. It reads goals, not positions of the last frame, so it cannot shake.
- The neck is one mesh of 40 m. `neck.gdshader` puts each point on the curve through `spine`. The spare length ends in the body.
- `_bare()` keeps the face up in each wind-up, so the player sees the open mouth.
- `Head.hunt` is a bite outside the main attack: the free head in the second phase, and each new twin.
- `Head.low()` gives the height at which a snout touches the ground for its pitch.
- `main.burn(at, radius)` is the only entry for fire. It seals stumps and lights tanks and trees.
- Each titan needs these functions: `weak_spot()`, `execute()`, `targets()`, `solids()`, `gauges()`, `take()`, `flinch()`, `doomed()`, `tick()`, `idle()`, `loom()`, `aims()`, and the constants that `main.gd` and `hud.gd` read (`MAX_HEALTH`, `KNEEL_FRAMES`, `MAX_STAGGER`, `FALL_FRAMES`, `TOPPLE`, `BLOCK`, `TINT`, `BLOOD`, `BAR`, `LAST_WORD`).

**How Talos works**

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

- The Hydra uses the sounds and the music of Talos at another pitch. She has no own music.
- Sounds by ear. Only levels and bass content were measured.
- A real gamepad, and a weak graphics card. One 1080p frame takes about 2.3 ms of GPU time on an RTX 5070 Ti.
- A browser build. The desktop game uses Forward+, and the web uses Compatibility, so it will look simpler.
- Difficulty for a person. The bot cannot die. In the last test fights it won in 74 to 106 seconds and took 1 to 14 hits.
- The new poses during play by a person. I checked films and numbers only.
- During fast strikes an elbow can twist up to 26° in one frame, because the elbow cone turns with the arm. The test allows 45°. The elbow can leave its cone for a few frames.
- During the wall climb Talos touches the wall on purpose. The building test skips those frames.

## Next work

1. Fix what the user finds when they play the Hydra.
2. Build the rest of stage 1 (PLAN section 13), in this order: part powers and inheritance (the hook of the game), six powers, the furnace link, then the scythe and rifle.
3. The hero's climb on the arm of Talos does not exist. Ask the user if they still want it, because they closed Talos.

Open question from PLAN section 15: mythical creatures only, or half machine?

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

- The scripts in [tools/blender](tools/blender) sculpt the Hydra with Blender 5.3 and no hand work. Install it with `winget install BlenderFoundation.Blender`.
- `sculpt.py` has the tools: smooth shapes from distance fields, reptile scales, horns, and the bake of normals and masks.
- `head.py` makes the four heads from `KINDS`. `trunk.py` makes the neck, tail, body, arms and stump. `build.py` makes one part.
- `look.py` renders one head in 4 views in 12 seconds. Use it before you build.
- The mask picture has three channels: light, armour and glow. The colours are in `hide.gd`, so a color change needs no new build.

## Working rules of the user

The global `CLAUDE.md` applies. In short:

- Write replies for a reader with ADHD. Write documents in Simplified Technical English.
- Write the minimum code, with no comments.
- Use the `audit-game` skill for each new feature of the game.
- After an implementation, two Opus reviewers check it until each score is 9 or more.
- Prove results with real output, not with "it compiles".
