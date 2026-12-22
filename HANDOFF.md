# Handoff

Date: 22 December 2026. Read this file first, then [PLAN.md](PLAN.md).

## State in one minute

- The game is a boss rush in Godot 4.8 with GDScript. Greek titans invade modern cities.
- **Stage 0 is playable:** one full fight against Talos, a bronze giant. Double-click [play.cmd](play.cmd).
- All tests pass. The last review scores were 9/10 for correctness, code quality and visuals.
- The project is a git repository on the branch `main`. Commit after each finished stage.

## First action in the new thread

The user has not answered two questions yet. Ask them, then tune:

1. Which of these did you find without help: cars, columns, water towers, the glowing grip on the wall?
2. Is the fight too easy, too hard or right?

Stage 1 starts only when the user says that the Talos fight feels good.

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
| The wall climb looked awkward | He hangs from a high ledge by one almost straight arm. His back is to the wall, both soles are flat on it, and both knees point forward. Tests check each contact, the elbow and the knees. |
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

Godot is not on the PATH. Set this in Git Bash first:

```bash
G=$(ls ~/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/*console*.exe)
cd /c/Users/asdf/Desktop/programming/fighting-game/game
```

| Task | Command |
|---|---|
| Import new assets | `"$G" --headless --path . --import` |
| Find script errors | `"$G" --headless --path . --quit-after 40` |
| Rule tests | `"$G" --headless --path . -s tests/test_fight.gd` |
| Full fights by a bot | `"$G" --headless --path . -s tests/test_fight.gd -- bots` |
| Keyboard and mouse test | `"$G" --headless --path . -s tests/test_input.gd` |
| Pictures of each wind-up and screen | `"$G" --path . --resolution 1600x900 -s tests/shots.gd -- <absolute folder>` |

Add names such as `slam heavy hurl rage graze` after the folder to capture only those. Run the three tests in parallel. Each one takes less than a minute.

## Code map

| File in `game/` | Job |
|---|---|
| `main.gd` | Rules, phases, hits, hitstop, impact frames, last shot, input |
| `player.gd` | Hero states: MOVE, ROLL, SWING, CHARGE, DEAD |
| `titan.gd` | Talos: walking, body springs, arm and leg bending, attacks |
| `hazards.gd` | Warnings, boulders, shots, shock ring, bullets. Extends `effects.gd`. |
| `effects.gd` | Sprays, flashes, craters, flying objects |
| `particles.gd` | One table of 19 particle looks with cached materials |
| `limb.gd` | One arm or leg with two bones. The bend direction follows slowly, so a joint cannot snap over. |
| `arena.gd` | Cars, columns and water towers |
| `camera.gd` | Fight camera, shake, wide view for the climb, change to a scene |
| `cinema.gd` | Camera positions for the last shot and for the death of the hero |
| `keres.gd` | The five spirits at the wounded ankle |
| `street.gd` | City, barriers, light, objects that break. `mood()` turns the light orange in the second phase. |
| `hud.gd`, `sfx.gd`, `build.gd` | Screen drawing, sounds and music, mesh and material helpers |

**How it works**

- `main.step(input)` advances the whole game by one frame. Tests set `main.manual = true` and call it directly.
- Hits use simple circles and spheres. There is no physics engine.
- An attack is one function that receives its frame number and returns true at the end. `_choose()` selects it.
- A hit must have a warning. Two tests match barrage and leap craters to their warnings.
- A wound (`bleed`) drains health, dims the ichor and removes `_fury` from the next attacks.
- `lagging()` skips every third frame of an attack and of its warnings, so both stay together.
- On the wall, `_wall_stand()` places both soles flat and `_wall_torso()` turns the chest toward the hero. The gripping fist stays on the ledge from `street.gd`. `_on_wall` blends between the road and the wall.
- `_balance()` moves the hips until each hand and foot is in reach. Then `limb.gd` bends the joints.
- A blast that Talos causes, or a car that the hero strikes, does not hurt the hero. An empty title turns the damage off.
- The aim clip starts at the hip. Play it once and hold it. A loop makes the arm jump.
- At zero health `doomed()` is true and `_step_finale()` takes control. `shot_down()` starts the fall.
- The hero and Talos also use render layer 2. One light affects only that layer, so they stay clear of the background.
- Health share by part: plug 1.2, fists and body 0.5, feet 0.3. A finisher on the plug gives 3.0.

## Lessons from this thread

- Read `furious()` once for each attack. A change in the middle of an attack broke its timing.
- Hitstop freezes `hazards.tick()`. A flash that starts on a hit stays at full brightness and can hide the hero.
- Keep raised limbs inside the screen. A test checks this.
- In headless mode the window is square. Do not use `unproject_position` in tests.
- GDScript treats some warnings as errors. Give a type to each variable that receives an untyped value.
- After you add a test, put the old bug back in a copy and check that the test fails.

## Not checked

- Sounds by ear. Only levels and bass content were measured.
- A real gamepad, and a weak graphics card. The new light costs 2.2 ms for each 1080p frame on an RTX 5070 Ti. It cost 1.0 ms before.
- A browser build. The desktop game uses Forward+, and the web uses Compatibility, so it will look simpler.
- Difficulty for a person. The bot cannot die. It wins in 80 to 100 seconds and takes 1 to 11 hits.

## Next work

1. Tune Talos with the answers from the user.
2. Stage 1 in PLAN section 13: the climb on Talos's arm, the Hydra, part powers, inheritance, and the scythe and rifle.
3. Before the Hydra, move the parts of `titan.gd` that both bosses need into shared code. Do not do this earlier.

Open question from PLAN section 15: mythical creatures only, or half machine?

## Assets

- [game/CREDITS.md](game/CREDITS.md) lists each source. All downloaded models, sounds, music and pictures are CC0. The fonts use OFL.
- [concept-art](concept-art) holds the titan designs. Its `source` folder has a model for all six titans.
- [tools/assets](tools/assets) holds the scripts that made Talos, the sounds and the interface art:
  - `parts.js` defines the Talos parts, the gunblade, the wing of the Keres, the column, the rocks and the barriers.
  - `ui.mjs` draws the health and ammo pictures.
  - `prep.mjs`, `prep2.mjs` and `prep3.mjs` recolor textures and mix sounds. Run them in this order. `prep3.mjs` also uses finished sounds from the game folder.
  - `fxfix.mjs` makes the particle pictures transparent and exports Talos, the wing and the column.
- These scripts need `three`, `puppeteer-core`, Chrome and `bun`. The two `prep` scripts also need the original downloads in a `dl` folder beside the script folder. That folder is not in the project, so download the packs again from the links in CREDITS.
- To export Talos: copy `tools/assets` to an empty folder, install `three` and `puppeteer-core`, run `bun build parts.js --outfile bundle/parts.js`, then `node fxfix.mjs <assets folder>`.
- `tools/sheet.mjs` combines pictures into one sheet for a quick look.

## Working rules of the user

The global `CLAUDE.md` applies. In short:

- Write replies for a reader with ADHD. Write documents in Simplified Technical English.
- Write the minimum code, with no comments.
- After an implementation, two Opus reviewers check it until each score is 9 or more.
- Prove results with real output, not with "it compiles".
