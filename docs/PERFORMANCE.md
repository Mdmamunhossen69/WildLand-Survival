# Performance notes

The profile table is current for v0.3.2. The measurements further down come from the
build **before** the visual pass (desktop OpenGL, 1280x720, run 47516942933).
They count geometry and draw calls. **They are not phone frame rates.**

## What each graphics profile changes
| Setting | Low | Medium | High |
|---|---|---|---|
| 3D resolution scale | 0.70 | 0.85 | 1.00 |
| Sun shadows | off | to 30 m | to 55 m |
| Shadow map size / softening | - | 2048 / low | 4096 / medium |
| Share of grass and flowers drawn | 45% | 75% | 100% |
| Grass and flowers visible to | 28 m | 40 m | 58 m |
| Detailed trees, bushes, rocks to | 60 m | 85 m | 125 m |
| Simple distant trees to | 160 m | 230 m | 340 m |
| Waterfall mist | off | on | on |

Distances are measured to the centre of a 64 m chunk (32 m for grass), so the visible edge
varies around these values.

**Not changed by any profile:** sky and cloud shader, water shaders, terrain textures and
detail distance, distant hills, number of plants generated, anti-aliasing, frame cap.

The visual pass added work that has **not** been measured on a phone: four ground textures
per pixel, noise-based water, a more detailed sky and larger shadow maps on Medium and High.

## Memory
The on-screen text shows the game's resident memory (RAM) and the renderer's video memory,
and the FPS report records both for every view. Build server, software rendering:
process 505 MB, video 20 MB. This does not predict a phone's figures.

Checked automatically: every value above reaches the engine and every plant batch; lowering
shadows, grass range or tree range reduces the measured work; lowering the resolution scale
changes the rendered image (edge sharpness 0.0202 at 1.00, 0.0157 at 0.85, 0.0150 at 0.70,
0.0129 at 0.50).

## Cost on High
| View | spawn tris / calls | forest tris / calls |
|---|---|---|
| Everything | 180,723 / 238 | 154,575 / 196 |
| Low shadows only | 94,871 / 155 | 92,533 / 134 |
| Low tree ranges only | 114,644 / 144 | 113,417 / 133 |
| Low grass range only | 174,041 / 231 | 145,131 / 187 |
| Without trees | 76,136 / 120 | 68,187 / 101 |
| Without terrain | 129,521 / 200 | 110,543 / 168 |
| Without grass | 165,214 / 224 | 140,583 / 183 |
| Without water | 180,175 / 230 | 154,571 / 194 |

## Likely bottlenecks on Android
Ranked by evidence. Items 3 to 6 are from reading the code and **have not been measured**.

1. **Trees**, including their shadows: about half of all triangles and draw calls.
2. **Sun shadows**: removing them cuts 40-48% of triangles and about a third of draw calls.
3. **Pixel cost of leaves and grass**: cut-out leaves and overlapping blades are expensive on
   phone GPUs, and triangle counts do not show it.
4. **Pixel cost of sky and water**: full-screen cloud noise and a large transparent water
   plane. Low does not reduce either one except through resolution scale.
5. **Start-up time**: world building runs on the main thread. Server timings: heights 125 ms,
   terrain meshes 368 ms, vegetation 241 ms. A low-cost phone could take several times longer.
6. **Possible small hitches** when the sky is updated four times a second.

No optimisation has been made from this list yet. The phone FPS report decides what to do first.

## Measuring on a phone
Pause, then **FPS Test (45 s)**. It runs three places on all three profiles, restores your
position and settings, and shows a report with a **Copy results** button.
The report includes average FPS, 1% low, worst frame, device, GPU and world build times.
Let the phone cool first, close other apps, and do not touch the screen during the test.
