"""Build .kkrampus.

  python tools/build.py            release: build/kkrampus.exe, must stay below 65536 bytes
  python tools/build.py --dev -o build/dev    test build with the headless harness

Only NASM is needed, and CrossOver or Wine where Windows programs do not run by themselves:
the packer is one. CX_BOTTLE chooses the CrossOver bottle, WINE another wine. The shader text
is minified here, everything else comes out of the assembler: the demo as a flat image, the
packer (inside the development build) and the self-unpacking executable around both.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from minify import minify

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'src'
SH = SRC / 'shaders'
SCENES = ['globe', 'alps', 'village', 'forge', 'baubles', 'ice', 'krampus', 'tree']
LIMIT = 65536
KEEP = {'main', 'U', 'tNoise', 'tText', 'tScene', 'tHist', 'tCur', 'tPost', 'tBloom', 'tSrc'}  # the host knows them
CROSSOVER = '/Applications/CrossOver.app/Contents/SharedSupport/CrossOver/bin/wine'

def read(name):
    return (SH / name).read_text(encoding='utf-8').replace('\r', '')


def windows(exe):
    """Command line that starts a Windows program."""
    if os.name == 'nt':
        return [str(exe)]
    wine = os.environ.get('WINE') or (CROSSOVER if Path(CROSSOVER).exists() else shutil.which('wine'))
    if not wine:
        sys.exit(f'{Path(exe).name} is a Windows program: install CrossOver or Wine, or set WINE')
    return [wine, str(exe)]


def copies(src):
    """'//@copy a b' ... '//@end' repeats the block with the function a renamed to b.

    Apple's compiler stops inlining a function at its third call, and a distance function that is
    really called makes the scene 70 times slower. So every copy has at most two callers."""
    def twice(m):
        line = src[:m.end()].count('\n') + 1
        return m[3] + re.sub(rf'\b{m[1]}\b', m[2], m[3]) + f'#line {line}\n'
    return re.sub(r'//@copy (\w+) (\w+)\n(.*?)//@end\n', twice, src, flags=re.S)


def scene_files(name):
    """scene.glsl holds the fragment shader; '//@particles' starts the particle function,
    '//@shared' ... '//@end' is copied into both."""
    src = read(f'{name}.glsl') if (SH / f'{name}.glsl').exists() else read('placeholder.glsl')
    frag, _, part = src.partition('//@particles')
    shared = ''.join(re.findall(r'//@shared(.*?)//@end', frag, flags=re.S))
    return copies(frag), (shared + part) if part else read('partdefault.glsl')


def blob(release):
    """All shader sources, zero terminated, in the order the host expects (see init_shaders)."""
    frag = read('frag.glsl')
    head = [read(n) for n in ('common.glsl', 'vs.glsl', 'pvs_main.glsl', 'pfs.glsl')]
    post = [read(n) for n in ('taa.glsl', 'dof.glsl', 'down.glsl', 'up.glsl', 'final.glsl')]
    scenes = [scene_files(s) for s in SCENES]
    if release:
        scenes = [(re.sub(r'(?m)^#line.*\n', '', f), p) for f, p in scenes]
        c, u = minify([frag] + head, [[p] for p in post] + [list(s) for s in scenes], KEEP, {'particle'})
        frag, head = c[0], c[1:]
        post, scenes = [x[0] for x in u[:len(post)]], u[len(post):]
    parts = head[:3] + [frag + p for p in head[3:] + post]
    for f, p in scenes:
        parts += [frag + f, p]
    if not release:
        parts = [parts[0]] + ['\n#line 1\n' + p for p in parts[1:]]
    return b''.join(p.encode('ascii', 'ignore') + b'\0' for p in parts)


def check_shots():
    for f in sorted((SRC / 'shots').glob('*.inc')):
        for i, line in enumerate(f.read_text(encoding='utf-8').split('\n'), 1):
            code = line.split(';')[0].strip()
            m = re.match(r'(SHOT|POS|TGT|LENS|PAR|FX)\s+(.*)', code)
            if not m:
                continue
            vals = [v.strip() for v in m[2].split(',')]
            if m[1] == 'SHOT':
                vals = vals[:1]
            for v in vals:
                if not re.fullmatch(r'-?\d+\.\d*(e-?\d+)?', v):
                    sys.exit(f'{f.name}:{i}: "{v}" is not a float literal')


def nasm(src, dst, *defs):
    cmd = ['nasm', '-f', 'bin', '-Ox', '-w+error=number-overflow', '-I', f'{SRC.as_posix()}/',
           *(f'-D{d}' for d in defs), '-o', str(dst), str(SRC / src)]
    if subprocess.run(cmd).returncode:
        sys.exit(1)
    return dst.stat().st_size


def pack(packer, data, dst):
    """The packer is the unpacker's own code inside the development build."""
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / 'in.bin').write_bytes(data)
        r = subprocess.run([*windows(packer), 'p'], cwd=d)
        if r.returncode:
            sys.exit(f'packer failed: {r.returncode:#x}')
        shutil.copy(Path(d) / 'out.pak', dst)
    size = dst.stat().st_size
    print(f'{dst.stem}: {len(data)} -> {size} bytes')
    return size


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dev', action='store_true')
    ap.add_argument('--minify', action='store_true', help='dev build with release shader text')
    ap.add_argument('--igpu', action='store_true', help='dev build that asks for the integrated GPU')
    ap.add_argument('--smoke', type=int, metavar='SECONDS',
                    help='release build for a test run: silent, exits early')
    ap.add_argument('--window', metavar='WxH', help='with --smoke: a small window instead of full screen')
    ap.add_argument('-o', '--out', default=None)
    a = ap.parse_args()
    out = Path(a.out or ('build/dev' if a.dev else 'build/smoke' if a.smoke else 'build'))
    out = out if out.is_absolute() else ROOT / out
    out.mkdir(parents=True, exist_ok=True)
    check_shots()
    text = blob(not a.dev or a.minify)
    (out / 'shaders.bin').write_bytes(text)
    dev = out / 'kkrampus_dev.exe'
    print(f'{dev.name}: {nasm("kkrampus.asm", dev, "DEV", *(["IGPU"] if a.igpu else []))} bytes')
    if a.dev:
        return
    smoke = [f'SMOKE={a.smoke}'] if a.smoke else []
    if a.smoke and a.window:
        w, h = a.window.split('x')
        smoke += [f'SMOKE_W={w}', f'SMOKE_H={h}']
    nasm('kkrampus.asm', out / 'code.bin', *smoke)
    code = (out / 'code.bin').read_bytes()
    pack(dev, code, out / 'code.pak')
    pack(dev, text, out / 'text.pak')
    exe = out / 'kkrampus.exe'
    size = nasm('stub.asm', exe, f'PAYLOAD_END={int.from_bytes(code[:4], "little")}',
                f'PACKED_CODE="{(out / "code.pak").as_posix()}"', f'PACKED_TEXT="{(out / "text.pak").as_posix()}"')
    print(f'{exe.name}: {size} bytes')
    if size > LIMIT:
        sys.exit(f'too big by {size - LIMIT} bytes')
    print(f'{LIMIT - size} bytes left')


if __name__ == '__main__':
    main()
