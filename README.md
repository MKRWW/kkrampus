# .kkrampus

A Christmas story in 64 kilobytes. Three minutes of real-time pictures and music in one Windows executable
of 50,176 bytes. No textures, no models, no samples: the file only holds the recipes, everything is computed
when it starts.

![Krampus](docs/img/krampus.jpg)

| | |
|---|---|
| ![Snow globe](docs/img/globe.jpg) | ![Title](docs/img/title.jpg) |
| ![Toy factory](docs/img/forge.jpg) | ![Baubles](docs/img/baubles.jpg) |
| ![Tree](docs/img/tree.jpg) | |

## Watch it

Download `kkrampus.exe` from the [releases](../../releases) and start it. A loading bar runs for a few seconds
while the driver compiles the shaders and the synthesiser renders the track. **Esc** quits. It is loud.

Needs 64-bit Windows 10 or 11, a CPU with SSE4.1 and a graphics card with OpenGL 4.1. The demo measures the
card and picks its internal resolution so that it holds 60 frames per second. A mid-range NVIDIA card is
comfortable; integrated graphics work, with a softer picture. It also runs on a Mac with CrossOver, which ends at
OpenGL 4.1.

The executable is not signed and unpacks itself in memory, as 64k intros do. Virus scanners sometimes dislike
that. If you would rather not trust a binary, build it yourself, it takes seconds.

## What is inside

* **Everything on the CPU is x64 assembly** (NASM): window, OpenGL setup, camera and timeline, synthesiser,
  unpacker. There is no C, no runtime library and no linker, the assembler writes the executable directly.
* **The pictures are GLSL.** Eight scenes are ray marched through distance functions in fragment shaders.
  Temporal anti-aliasing, depth of field, motion blur, particles, bloom and grading follow.
* **The music** is played by a software synthesiser in assembly from a list of notes. It quotes Silent Night,
  Shchedryk (Carol of the Bells), God Rest Ye Merry, Gentlemen and O Tannenbaum. The sound card is the clock
  for everything you see.
* **The packer** was written for this demo: a context mixing compressor with sixteen contexts, a match model and
  two small mixers that learn while they decode. The unpacker is part of the executable, the packer is the same
  loop in the development build. It turns 170 KB of machine code, song data and shader text into 47 KB.

| file | |
|---|---|
| `src/kkrampus.asm` | host: window, OpenGL, frame, main loop |
| `src/synth.asm`, `src/song.inc` | synthesiser and song |
| `src/timeline.asm`, `src/shots/` | camera work and titles |
| `src/shaders/` | scenes and post-processing |
| `src/unpack.asm`, `src/stub.asm`, `src/pe.inc` | packer, unpacker, executable format |
| `src/dev.asm` | headless test harness, development builds only |
| `docs/scenes.md` | how a frame and a scene are put together |

## Build

[NASM](https://nasm.us) and Python 3.9 or newer, both in the `PATH`. On a Mac also CrossOver, because the packer is a
Windows program; set `CX_BOTTLE` to the name of a 64-bit bottle:

    python tools/build.py       build/kkrampus.exe, fails above 65536 bytes
    python tools/test.py        checks that need no graphics card

With [ffmpeg](https://ffmpeg.org) as well:

    python tools/shot.py -o build/look --t0 64 --dt 2 -n 12     contact sheet of a part of the demo
    python tools/video.py                                       the whole demo as a video file

## Greetings

Farbrausch, Conspiracy, Fairlight, Haujobb, Speckdrumm, Mercury, Still and everyone who sat in the dark at
Evoke with an open mouth.

Frohe Weihnachten, bleibt brav.
