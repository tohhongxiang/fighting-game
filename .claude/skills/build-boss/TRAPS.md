# Traps in Godot and in the tests

## Hits and timing

- Read `furious()` once for each attack. A change in the middle of an attack broke its timing.
- Hitstop freezes `hazards.tick()`. A flash that starts on a hit stays at full brightness and can hide the hero.
- Smoothing can break a hit. The first slow start of the hands put the fists 2 m beside their circles, and no test saw it. The check `strike misses its circle` exists now.

## Pictures

- Keep raised limbs inside the screen. A test checks this.
- Judge a pose from a close camera with `climb`, `legs` or `angles`. The play view hides bad joints.
- Do not loop an animation clip that starts at the hip. Play it once and hold it.
- Check a new object from the play camera. The haze and the boss bar can hide it.

## Sound

- The music was silent in the fight, because the ducking in `sfx.gd` reacted to each small sound. Measure the bus level in a bot fight after a change to the sound mix.

## Tests and probes

- A new boss attacks again after each forced attack. Hold `_pause` in the test helper, or the next attack spoils the measurement.
- `_choose()` picks a head in one frame, and the attack marks it busy in the next. A second system that also picks heads must wait for that frame.
- A push out of an object counts as speed of the hero for one frame. An attack that starts in this frame aims far away.
- An attack can end inside its own loop: a hit causes a kneel, and `_stop()` clears the team. Loop over a copy.
- When a bot takes too many hits, print its moves before you change the balance. The first Hydra bot ran into the shore.
- In headless mode the window is square. Do not use `unproject_position` in tests.
- GDScript treats some warnings as errors. Give a type to each variable that receives an untyped value.
- After you add a test, put the old bug back in a copy and check that the test fails.
- Rule tests run many steps inside one engine frame, so `queue_free()` does not finish there. If the life of a node matters, use `await process_frame` in the test.
- Trust only `bash tools/test.sh`. It also looks for `SCRIPT ERROR`. When `titan.gd` fails to compile, a direct test run can print `ALL PASSED` because no test ran.
- `cmd | grep ... && git commit` commits even when tests fail, because grep succeeds. Check the exit code of `tools/test.sh` first.
- Use only seeded random numbers in game logic. `_tremble()` once used the global generator, and the bot fights gave different results on each run.
- To find a joint problem, measure each joint in every frame of the bot fights, then print the attack and frame of the worst values. A pose that looks fine in a picture can still snap for one frame.
- Measure a joint flip as the twist about the limb axis. A change in world space includes the swing of the whole limb.
- A test on the single worst frame of a few fights passes or fails by luck. Compare 48 games of the old and the new code first, then limit how many frames may be bad.
- A check must measure what the player sees. `strike misses its circle` read the logical fist. The first version of the arm smoothing drew the fist 5 m from the hit, and the check did not see it.
- When you put a boss at a place in a test, run one frame before you kill or wound him. His ankle and hands are still at the old place.
- A flaky check: `the mouse aims at the chest` in `test_input.gd` fails now and then when many tests run at the same time. Run it again alone.

## Shaders and layers

- A local variable in a `.gdshaderinc` file must not have the name of a uniform in the shader that includes it. The uniform wins, and no error appears.
- `pow(x, 2.0)` with a negative `x` is not defined in GLSL. Multiply the value by itself.
- Clamp vertex colours. Anti-aliased edges can push them below zero, and one bad pixel then blooms.
- Water that reads the screen texture must not use the engine fog. The fog counts twice, and the water looks milky.
- The museum floor is on `Build.WATER`. A ground decal needs that bit there (`polished` in `scars.gd`).
- Cuts on a boss body use their own layer (`Scars.FLESH`). On layer 2 they painted the hero gold.
- The hero outline needs the `stencil_mode` line in `hero.gdshader`, `hero_cloth.gdshader` and `behind.gdshader`. Without it, the outline draws over her own body.
- After a change in `carve.gd` (the import script of the boss models), change a value in the `.import` file of a model to force a new import. Keep `import_script/path="res://carve.gd"` there.
- Keep `directional_shadow_pancake_size` at 150, and the sun shadow map at 4096. `volumetric_fog_sky_affect` must be 1.
- `crater()` must keep its `half` meta. The tests and the referee read it.

