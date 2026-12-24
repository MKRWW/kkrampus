"""Look at the demo without running it.

  python tools/shot.py -o build/alps --t0 13 --dt 2 -n 12          contact sheet build/alps/sheet.png
  python tools/shot.py -o build/alps --t0 20 -n 1 --size 1720x720  single picture build/alps/f0000.png
  python tools/shot.py -o build/alps --t0 13 --dt 1 -n 26 --bench  frame times
Needs ffmpeg for the PNG conversion. Times are seconds since the start of the demo.
"""
import argparse
import math
import shutil
import subprocess
import sys
from pathlib import Path

from build import windows

ROOT = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('-o', '--out', required=True)
    ap.add_argument('--t0', type=float, default=0)
    ap.add_argument('--dt', type=float, default=1)
    ap.add_argument('-n', type=int, default=1)
    ap.add_argument('--size', default=None)
    ap.add_argument('--bench', action='store_true')
    ap.add_argument('--minify', action='store_true')
    ap.add_argument('--igpu', action='store_true')
    ap.add_argument('--cols', type=int, default=3)
    a = ap.parse_args()
    out = ROOT / a.out
    r = subprocess.run([sys.executable, str(ROOT / 'tools/build.py'), '--dev', '-o', str(out)]
                       + (['--minify'] if a.minify else []) + (['--igpu'] if a.igpu else []))
    if r.returncode:
        sys.exit(1)
    env = ROOT / 'build/env.bin'
    if env.exists():
        shutil.copy(env, out / 'env.bin')
    w, h = (a.size or ('1720x720' if a.bench or a.n == 1 else '640x268')).split('x')
    for f in list(out.glob('f*.bmp')) + list(out.glob('f*.png')):
        f.unlink()
    r = subprocess.run([*windows(out / 'kkrampus_dev.exe'), 'b' if a.bench else 's', w, h,
                        str(round(a.t0 * 1000)), str(round(a.dt * 1000)), str(a.n)],
                       cwd=out, capture_output=True, text=True, timeout=600)
    print(r.stdout)
    if r.returncode:
        sys.exit(f'exit code {r.returncode:#x}')
    if a.bench:
        return
    ff = ['ffmpeg', '-v', 'error', '-y', '-i', str(out / 'f%04d.bmp')]
    if a.n == 1:
        subprocess.run(ff[:-1] + [str(out / 'f0000.bmp'), str(out / 'f0000.png')], check=True)
        print(out / 'f0000.png')
    else:
        rows = math.ceil(a.n / a.cols)
        subprocess.run(ff + ['-vf', f'tile={a.cols}x{rows}:padding=4', '-frames:v', '1', str(out / 'sheet.png')],
                       check=True)
        print(out / 'sheet.png', '- left to right, top to bottom:',
              ' '.join(f'{a.t0 + i * a.dt:.2f}' for i in range(a.n)))
    for f in out.glob('f*.bmp'):
        f.unlink()


if __name__ == '__main__':
    main()
