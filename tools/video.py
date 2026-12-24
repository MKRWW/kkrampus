"""Render the demo to a video file, frame by frame and in sync, however slow the GPU is.

  python tools/video.py                               whole demo, build/video/kkrampus.mp4, 3824x1600 at 60 fps
  python tools/video.py --height 800 --t0 60 --seconds 10     a short piece

The picture is exactly 2.39:1 without black bars. Needs ffmpeg.
"""
import argparse
import subprocess
import sys
import time
from pathlib import Path

from build import windows

ROOT = Path(__file__).resolve().parent.parent
LENGTH = 179.2


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('-o', '--out', default='build/video', help='working directory')
    ap.add_argument('--name', default='kkrampus.mp4')
    ap.add_argument('--height', type=int, default=1600, choices=(400, 800, 1200, 1600))
    ap.add_argument('--fps', type=int, default=60)
    ap.add_argument('--t0', type=float, default=0)
    ap.add_argument('--seconds', type=float, default=LENGTH)
    ap.add_argument('--crf', type=int, default=17, help='lower = better and bigger')
    ap.add_argument('--preset', default='fast')
    a = ap.parse_args()
    h, w = a.height, a.height * 239 // 100
    seconds = min(a.seconds, LENGTH - a.t0)
    if seconds <= 0:
        ap.error('--t0 is behind the end')
    n = round(seconds * a.fps)
    out = ROOT / a.out
    if subprocess.run([sys.executable, str(ROOT / 'tools/build.py'), '--dev', '-o', str(out)]).returncode:
        sys.exit(1)
    exe = windows(out / 'kkrampus_dev.exe')
    subprocess.run([*exe, 'w'], cwd=out, check=True)     # track.wav, and env.bin for the pictures
    start = time.time()
    demo = subprocess.Popen([*exe, 'v', str(w), str(h), str(round(a.t0 * 1000)), str(a.fps), str(n)],
                            cwd=out, stdout=subprocess.PIPE)
    coder = subprocess.run(
        ['ffmpeg', '-v', 'error', '-y',
         '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{w}x{h}', '-r', str(a.fps), '-i', '-',
         '-ss', str(a.t0), '-t', str(seconds), '-i', str(out / 'track.wav'),
         '-vf', 'vflip,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
         '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv',
         '-c:v', 'libx264', '-preset', a.preset, '-crf', str(a.crf),
         '-af', 'volume=-2dB',      # AAC overshoots the peaks of the loud track by almost 2 dB
         '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', str(out / a.name)],
        stdin=demo.stdout)
    demo.stdout.close()
    if demo.wait() or coder.returncode:
        sys.exit(f'failed: demo {demo.returncode:#x}, ffmpeg {coder.returncode}')
    size = (out / a.name).stat().st_size / 1e6
    print(f'{out / a.name}: {w}x{h}, {n} frames, {size:.0f} MB, {n / (time.time() - start):.1f} fps')


if __name__ == '__main__':
    main()
