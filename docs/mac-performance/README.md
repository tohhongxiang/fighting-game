# Mac performance report

Date: 29 December 2026. Computer: MacBook Air M4 (10 GPU cores, 16 GB, no fan).

**The goal of 120 fps at 4K was not reached.** The game went from about 7 fps to 54–84 fps.

![Frames per second at 4K output, before and now](fps.svg)

A bot plays the same fight each time. After about 10 minutes of load without a pause, the Mac gets hot and slows its chip from about 14 W to 6 W. The game then runs at 36–53 fps.

| fps | Talos | Hydra | Minotaur | Medusa |
|---|---:|---:|---:|---:|
| 4K, before | 7.2 | 6.9 | 7.2 | 7.6 |
| **4K, now, Mac cool** | **83.5** | **54.4** | **70.9** | **70.4** |
| 4K, now, Mac hot | 53.2 | 35.6 | 49.3 | 45.8 |
| 1920×1080, before | 17.8 | 17.1 | 14.6 | 21.5 |
| **1920×1080, now, Mac cool** | **98.7** | **63.5** | **82.5** | **80.2** |
| 2560×1664, before | 11.0 | 10.4 | 8.4 | 12.9 |
| 2560×1664, now, Mac cool | 94.6 | 63.0 | 80.2 | 78.6 |

### 1920×1080 output

![Frames per second at 1920×1080 output, before and now](fps_1080p.svg)

The game went from 15–22 fps to 64–99 fps. This is only a little faster than 4K output, because the game now draws the 3D picture at 1080 lines for both. At 1920×1080 the 3D picture is not enlarged, so nothing gets softer from that. This output was not measured with a hot Mac.

### The limit of the screen

The screen of the MacBook shows at most 60 fps. More is visible only on an external 120 Hz display.

## Progress over time

![Frames per second after each round of work](progress.svg)

| Step | Work | Talos | Hydra | Minotaur | Medusa |
|---|---|---:|---:|---:|---:|
| start | Original | 7.2 | 6.9 | 7.2 | 7.6 |
| 1 | New renderer, upscaling, baked noise and sky | 62.9 | 37.8 | 57.2 | 49.8 |
| 2 | Geometry and shadow cuts | 72.7 | 42.2 | 65.5 | 58.4 |
| 3 | Baked floors | 77.4 | 49.9 | 66.8 | 67.0 |
| 4 | Foliage, hall floor, cheaper shadows | 82.4 | 54.1 | 71.5 | 69.3 |
| 5 | Shared rock meshes | 83.5 | 62.3 | 72.3 | 76.8 |
| 6 | Final look and loading fixes | 83.5 | 54.4 | 70.9 | 70.4 |

The Hydra and Medusa end lower because the chip was warmer in the last run. The GPU work for each frame did not go up.

## Where the time went at the start

![Share of the frame that each feature used](cost.svg)

One feature at a time was switched off in the original game. The shares overlap, so they do not add up to 100%.

## What each optimisation saved

![Milliseconds removed from one Talos frame](savings.svg)

One Talos frame went from about 131 ms to 12 ms of GPU work. 120 fps needs 8.3 ms.

| Optimisation | GPU time of a frame | Where |
|---|---|---|
| 3D at 1080 lines, enlarged with MetalFX | 131 → 59 ms | `lean.gd` `fit()` |
| Mobile renderer, with its own haze and corner shading | 59 → 27 ms (approximate) | `project.godot`, `shaders/air`, `shaders/film` |
| Noise from a baked texture | 27 → 21 ms | `shaders/noise`, `shaders/relief`, `tools/bake_lattice.gd` |
| Mirror at half rate | 21.0 → 19.2 ms | `reflection.gd` |
| Sky baked, then updated in 128 strips | 19.2 → 16.5 ms | `dome.gd`, `shaders/dome`, `shaders/sky_lean` |
| Props split by distance | 16.5 → 15.8 ms | `lean.gd` `slim()` |
| LODs, MSAA 2×, simple shadow meshes, cheaper blur | 15.8 → 13.8 ms | `lean.gd` `trim()` |
| Floors baked to textures | 13.8 → 12.9 ms | `bake.gd`, `shaders/bake` |
| Foliage light, hall floor, sky fix | 12.9 → 12.1 ms | `flora.gd`, `shaders/leaf`, `shaders/hall` |
| Shared rock meshes | About 0.1 ms. The worst stall fell from 58 to 24 ms. | `particles.gd` |

The other three bosses gained more than Talos from the work on floors, foliage and rocks. The video memory fell from about 3.0 GB to 1.5 GB.

## What it looks like

The same frame of the same fight at 4K output.

| | Before | Now |
|---|---|---|
| Talos | ![Talos before](talos_before.jpg) | ![Talos now](talos_after.jpg) |
| Hydra | ![Hydra before](hydra_before.jpg) | ![Hydra now](hydra_after.jpg) |
| Minotaur | ![Minotaur before](minotaur_before.jpg) | ![Minotaur now](minotaur_after.jpg) |
| Medusa | ![Medusa before](medusa_before.jpg) | ![Medusa now](medusa_after.jpg) |
| Full zoom | ![Full zoom before](zoom_before.jpg) | ![Full zoom now](zoom_after.jpg) |

**Visible differences on the Mac**

- Outlines and fine texture are a little rougher, because the 3D picture is drawn at 1080 lines and then enlarged. This does not apply to 1920×1080 output.
- There is no bounced light.
- The edges of shadows are harder.
- Bright effects glow less.
- The worn patches on the floors are in other places.

## Each technique on the list

| Technique | Result | Finding |
|---|---|---|
| LODs, mesh simplification | Done | Distant props use coarser meshes, and simple meshes cast the shadows. Talos triangles in a frame: 2.10 M → 0.93 M. |
| Lighting and overdraw | Done | The largest group of savings |
| Virtual texturing | Done another way | Godot has none. The baked floors have more pixels near the arena. |
| Mipmaps | Done | Added for the baked floors. 27 imported textures already had them. |
| Object pooling | Extended | A pool existed. Particle shapes and rock meshes are now shared. Stalls over 9 ms fell from 58 to 11 in the same play time. |
| GPU instancing | Already there | The prop groups are now also split by distance. |
| Frustum culling | Already there | Built into Godot |
| Draw-call batching | Already there | 616 to 1,291 draw calls, less than 1 ms of CPU |
| Animation, GPU skinning | Already there | The shadow meshes use the same skeletons. |
| Multithreading | Tested, no gain | The GPU is the limit. |
| Texture compression | Partly there | About half of the imported textures were compressed. Memory is not the limit. |
| Async loading | Not done | It does not change the fps. The time from start to the first fight is 8 s, before 6 s. |
| ECS, data-oriented design | Not necessary | One game step takes 1.1 to 3.4 ms of CPU. |
| Spatial partitioning | Not necessary | There are few objects. |
| Arena allocators | Not possible | GDScript does not have them. |
| Simplified colliders, Jolt | Not used | The game does not use the physics engine. |

## How to go further

No single large cost is left. The next steps make the picture softer, so they were not taken.

| 3D drawn at | Talos | Hydra | Minotaur | Medusa |
|---|---:|---:|---:|---:|
| 1080 lines (now) | 84 | 54 | 71 | 70 |
| 907 lines | 101 | 60 | 83 | 73* |
| 800 lines | 108 | 60* | 90 | 78* |

These are fps from short, earlier runs. * = the Mac was already warm. To change it, set `LINES` in [lean.gd](../../game/lean.gd).

## How the Mac path works

- [project.godot](../../game/project.godot) selects the Mobile renderer on macOS only (`rendering_method.macos`). `Lean.on()` is true with this renderer.
- Windows keeps Forward+ and its original look. Pictures from Forward+ on this Mac, old against new, differ by 54 to 62 dB. Two runs of the same game differ by 53 to 61 dB.

## How to measure again

```bash
cd game
BOSS=hydra SIZE=3840x2160 godot --path . --fixed-fps 120 --disable-vsync -s tests/bench.gd
```

`SIZE` is the output, for example `1920x1080`. `BOSS` is `talos`, `hydra`, `minotaur` or `medusa`. The line `BENCH` shows the result. Let the Mac cool down before each run.

## Not tested

- An external 4K or 120 Hz display
- A real Windows computer
- The full audit (`audit-game` skill)
- A fight played by a person
