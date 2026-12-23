"""Tests that need no GPU: run after tools/build.py.

* the assembly unpacker restores the exact shader text
* the track renders completely, does not clip into garbage and is not silent
"""
import array
import shutil
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'build/test'


def run(mode):
    subprocess.run([str(OUT / 'kkrampus_dev.exe'), mode], cwd=OUT, check=True, timeout=300)


def main():
    subprocess.run([sys.executable, str(ROOT / 'tools/build.py'), '--dev', '-o', str(OUT)], check=True)
    exe = ROOT / 'build/kkrampus.exe'
    assert exe.stat().st_size <= 65536, 'release build is too big'

    shutil.copy(ROOT / 'build/shaders.pak', OUT)
    run('u')
    assert (OUT / 'unpacked.bin').read_bytes() == (ROOT / 'build/shaders.bin').read_bytes(), 'unpacker mismatch'
    print('unpacker: ok')

    run('w')
    with wave.open(str(OUT / 'track.wav')) as w:
        assert w.getframerate() == 44100 and w.getnframes() == 112 * 16 * 4410
        pcm = array.array('h', w.readframes(w.getnframes()))
    bar = 2 * 16 * 4410
    peaks = [max(map(abs, pcm[i * bar:(i + 1) * bar:7])) for i in range(112)]
    quiet = [i for i, p in enumerate(peaks[:110]) if p < 60]
    assert not quiet, f'silent bars: {quiet}'
    clipped = sum(1 for s in pcm[::3] if abs(s) >= 32767) / (len(pcm) / 3)
    assert clipped < 0.001, f'{clipped:.2%} of the samples are clipped'
    dc = sum(pcm[::5]) / (len(pcm) / 5)
    assert abs(dc) < 60, f'DC offset {dc:.0f}'
    print(f'track: ok, loudest bar {max(peaks)}, DC {dc:.1f}, clipped {clipped:.4%}')


if __name__ == '__main__':
    main()
