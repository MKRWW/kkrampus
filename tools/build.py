"""Build .kkrampus.

  python tools/build.py            release: build/kkrampus.exe, must stay below 65536 bytes
  python tools/build.py --dev -o build/dev    test build with the headless harness

Only NASM is needed. The shader text is minified and packed here, everything else,
including the PE header, comes out of the assembler.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'src'
SH = SRC / 'shaders'
SCENES = ['globe', 'alps', 'village', 'forge', 'baubles', 'ice', 'krampus', 'tree']
LIMIT = 65536

TYPES = r'(?:float|vec[234]|int|ivec[234]|mat[234]|bool|void|uint|uvec[234])'
KEEP = {'main', 'particle_', 'gl_Position', 'gl_PerVertex'}


def read(name):
    return (SH / name).read_text(encoding='utf-8').replace('\r', '')


def strip(src):
    src = re.sub(r'/\*.*?\*/', ' ', src, flags=re.S)
    return re.sub(r'//[^\n]*', '', src)


def squeeze(src):
    """Remove whitespace GLSL does not need. Preprocessor lines keep their newline."""
    out, code = [], []

    def flush():
        t = re.sub(r'\s+', ' ', ' '.join(code)).strip()
        code.clear()
        t = re.sub(r' ?([-+*/%=<>!&|^~?:;,.(){}\[\]]) ?', r'\1', t)
        t = re.sub(r'\b0+\.(\d)', r'.\1', t)
        t = re.sub(r'(\d*\.\d*?)0+\b(?![.\w])', lambda m: m[1] if m[1] != '.' else '0.', t)
        if t:
            out.append(t)
    for line in src.split('\n'):
        s = line.strip()
        if s.startswith('#'):
            flush()
            out.append('\n' + re.sub(r'\s+', ' ', s) + '\n')
        elif s:
            code.append(s)
    flush()
    return re.sub(r'\n+', '\n', ''.join(out)).lstrip('\n')


def rename(parts):
    """Give every identifier we declare a short name, consistently over all shaders."""
    text = '\n'.join(parts)
    names = set(re.findall(r'\b' + TYPES + r' +([A-Za-z_]\w*)', text))
    names |= set(re.findall(r'#define +([A-Za-z_]\w*)', text))
    names |= set(re.findall(r'\bstruct +([A-Za-z_]\w*)', text))
    names |= set(re.findall(r'\bsampler2D +(\w+)', text))
    for decl in re.findall(r'\b' + TYPES + r' +([^;(){}]*)[;)]', text):
        depth, buf = 0, ''
        for ch in decl:
            depth += ch in '([' or -(ch in ')]')
            if ch == ',' and depth == 0:
                names |= set(re.findall(r'^\s*([A-Za-z_]\w*)', buf))
                buf = ''
            else:
                buf += ch
        names |= set(re.findall(r'^\s*([A-Za-z_]\w*)\s*(?:=|$|\[)', buf))
    fields = set(re.findall(r'\.([A-Za-z_]\w*)', text))
    names = {n for n in names if n not in fields and n not in KEEP and not n.startswith('gl_') and len(n) > 1
             and not re.fullmatch(TYPES, n) and n not in ('const', 'in', 'out', 'inout', 'flat')}
    used = set(re.findall(r'[A-Za-z_]\w*', text))
    count = {n: len(re.findall(r'\b' + n + r'\b', text)) for n in names}
    first = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'
    pool = [a for a in first] + [a + b for a in first for b in first + '0123456789']
    pool = [p for p in pool if p not in used and p not in ('do', 'if', 'in')]
    table = {}
    for n in sorted(names, key=lambda n: (-count[n] * len(n), n)):
        s = pool.pop(0)
        if len(s) < len(n):
            table[n] = s
    pat = re.compile(r'(?<![\w.])(' + '|'.join(sorted(table, key=len, reverse=True)) + r')\b')
    # "2.*name" and "1.name" must not be mistaken for a field access
    pat2 = re.compile(r'(?<=\d\.)(' + '|'.join(sorted(table, key=len, reverse=True)) + r')\b')
    return [pat2.sub(lambda m: table[m[1]], pat.sub(lambda m: table[m[1]], p)) for p in parts]


def scene_files(name):
    """scene.glsl holds the fragment shader; '//@particles' starts the particle function,
    '//@shared' ... '//@end' is copied into both."""
    src = read(f'{name}.glsl') if (SH / f'{name}.glsl').exists() else read('placeholder.glsl')
    frag, _, part = src.partition('//@particles')
    shared = ''.join(re.findall(r'//@shared(.*?)//@end', frag, flags=re.S))
    return frag, (shared + part) if part else read('partdefault.glsl')


def blob(release):
    frag = read('frag.glsl')
    parts = [read('common.glsl'), read('vs.glsl'), read('pvs_main.glsl')]
    parts += [frag + read(n) for n in ('pfs.glsl', 'taa.glsl', 'dof.glsl', 'down.glsl', 'up.glsl', 'final.glsl')]
    for s in SCENES:
        f, p = scene_files(s)
        parts += [frag + f, p]
    if release:
        parts = [squeeze(p) for p in rename([strip(p) for p in parts])]
    else:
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dev', action='store_true')
    ap.add_argument('--minify', action='store_true', help='dev build with release shader text')
    ap.add_argument('-o', '--out', default=None)
    a = ap.parse_args()
    out = Path(a.out or ('build/dev' if a.dev else 'build'))
    out = out if out.is_absolute() else ROOT / out
    out.mkdir(parents=True, exist_ok=True)
    check_shots()
    text = blob(not a.dev or a.minify)
    (out / 'shaders.bin').write_bytes(text)
    exe = out / ('kkrampus_dev.exe' if a.dev else 'kkrampus.exe')
    sys.path.insert(0, str(ROOT / 'tools'))
    import pack
    cmd = ['nasm', '-f', 'bin', '-Ox', '-w+error=number-overflow', '-I', f'{SRC.as_posix()}/',
           f'-DCM_W0={pack.W0}', f'-DCM_LR={pack.LR}', f'-DCM_LIM={pack.LIM}']
    if a.dev:
        cmd += ['-DDEV']
    else:
        packed = pack.pack(text)
        (out / 'shaders.pak').write_bytes(packed)
        print(f'shaders: {len(text)} bytes of text, {len(packed)} packed')
        cmd += [f'-DPACKED="{(out / "shaders.pak").as_posix()}"']
    cmd += ['-o', str(exe), str(SRC / 'kkrampus.asm')]
    if subprocess.run(cmd).returncode:
        sys.exit(1)
    size = exe.stat().st_size
    print(f'{exe.name}: {size} bytes')
    if not a.dev:
        if size > LIMIT:
            sys.exit(f'too big by {size - LIMIT} bytes')
        print(f'{LIMIT - size} bytes left')


if __name__ == '__main__':
    main()
