# How the demo is put together

`.kkrampus` is a 64k intro: 112 bars at 150 BPM, 179.2 seconds. One beat is 0.4 s, one bar 1.6 s.
Everything on the CPU is x64 assembly (`src/*.asm`). Pictures are fragment shaders (`src/shaders/*.glsl`),
sound is synthesised by `src/synth.asm` before the demo starts.

| bars | beats | seconds | scene | music |
|---|---|---|---|---|
| 0-8 | 0-32 | 0.0-12.8 | 0 globe: snow globe on a table | music box |
| 8-24 | 32-96 | 12.8-38.4 | 1 alps: flight through the night | journey, beat builds up, title at beat 64 |
| 24-40 | 96-160 | 38.4-64.0 | 2 village | main theme; from bar 32 riser and tension |
| 40-56 | 160-224 | 64.0-89.6 | 3 forge: the toy factory | DROP 1 |
| 56-72 | 224-288 | 89.6-115.2 | 4 baubles: tunnel | DROP 1b, lead melody |
| 72-80 | 288-320 | 115.2-128.0 | 5 ice: crystal cave | breakdown |
| 80-96 | 320-384 | 128.0-153.6 | 6 krampus | build-up, DROP 2 at bar 88 (beat 352, 140.8 s) |
| 96-104 | 384-416 | 153.6-166.4 | 7 tree | DROP 2b, finale |
| 104-112 | 416-448 | 166.4-179.2 | 0 globe again | outro, credits |

## A frame

scene shader -> temporal anti-aliasing -> depth of field and motion blur -> particles (additive)
-> bloom -> grade, text, grain. The scene shader renders one jittered sample per pixel and must write
`O = vec4(linear HDR colour, distance along the ray)`. The distance drives reprojection, depth of field and
particle occlusion, so it has to be right: use `FAR` (1000) or the real marching limit for sky.
The picture is 2.39:1. Tone mapping (ACES), bloom and vignette come afterwards; do not add them in a scene.
Emissive things may go well above 1 (lamps 5-30) to make them bloom.

Apple's compiler really calls a function that is used in three or more places, and a distance function called from a
marching loop is about 70 times slower than an inlined one. `//@copy map mapB` ... `//@end` around `map()` gives a scene
a second copy under another name: use each of them at most twice.

Uniform names, noise and distance functions: `src/shaders/common.glsl`. `camRay()` and `dith()` (animated dither
for volumetrics, the temporal filter averages it): `src/shaders/frag.glsl`.

## Files of a scene

* `src/shaders/<name>.glsl`: fragment shader with `void main()`. Optional sections:
  * `//@particles` starts the particle function, everything after it goes into a vertex shader:
    `void particle(float id, out vec3 pos, out float size, out vec3 colour)`; stateless, position from id and TIME.
    `size` is the radius in world units, 0 hides the sprite. Additive. Without this section the scene gets
    `partdefault.glsl` (snow around the camera). The number of sprites is in `src/particles.inc`.
  * `//@shared` ... `//@end` inside the fragment part is copied in front of the particle function too.
* `src/shots/NN_<name>.inc`: the camera work. Format in `src/timeline.inc`. A shot is a cut; the beats of a file must
  add up to the length in the table. `PA`/`PB` reach the shader, `SHOTI` is the shot number inside the scene.

## Looking at it

`python tools/shot.py -o build/<name> --t0 <s> --dt <s> -n <count>` renders a contact sheet, `-n 1` a full picture,
`--bench` prints frame times in microseconds. Shader errors are printed as `program N:`
(fragment shader of scene s is 7+2s, particles 8+2s).

## Music

`python tools/build.py --dev -o build/synth`, then run `kkrampus_dev.exe w` in that directory: writes `track.wav` and
`env.bin`. `env.bin` holds eight envelopes per 10 ms (kick, snare, hat, bass, lead, pad, bell, riser), the shaders see
them as `KICK` ... `RISE`. `tools/shot.py` uses `build/env.bin` if it exists.

`python tools/video.py` renders the demo to a video, every frame and in sync however slow the card is.

## Speed

`pick_quality` renders the middle of every shot at 720 lines while loading and scales the picture so that the slowest
one fits into a 60 Hz frame. One slow shot costs sharpness in the whole demo, so keep all of them close to the others
(now below 9 ms at 1720x720 on the card this was made on). `tCur` still holds the picture and the distances of the frame
before while a scene is drawn; the alps start their rays from it. It is of no use right after a cut (`SHOTT` near 0).

`FX` in a shot sets fade in, fade out, flash and shake. The flash multiplies the exposure and dies away by itself; use it
for cuts on a hit. `noise()` reads a texture with filtering and is too coarse for terrain, see `nd()` in the alps.
