"""Context mixing compressor for the shader text. Bit-exact twin of src/unpack.asm."""
import struct

NCTX, BITS = 7, 21
W0, LR, LIM = 22000, 16, 127
M32 = 0xFFFFFFFF
M64 = 0xFFFFFFFFFFFFFFFF
TAB = [1, 2, 3, 6, 10, 16, 27, 45, 73, 120, 194, 310, 488, 747, 1101, 1546, 2047, 2549, 2994,
       3348, 3607, 3785, 3901, 3975, 4022, 4050, 4068, 4079, 4085, 4089, 4092, 4093, 4094]


def squash(d):
    if d > 2047:
        return 4095
    if d < -2047:
        return 0
    w = d & 127
    i = (d >> 7) + 16
    return (TAB[i] * (128 - w) + TAB[i + 1] * w + 64) >> 7


def pack(data, w0=W0, lr=LR, lim=LIM):
    stretch = [0] * 4096
    pi = 0
    for x in range(-2047, 2048):
        v = squash(x)
        while pi <= v:
            stretch[pi] = x
            pi += 1
    rate = [655360 // (10 * n + 16) for n in range(1024)]
    tabs = [dict() for _ in range(NCTX)]
    weights = [[w0] * NCTX for _ in range(256)]
    h = [0] * NCTX
    out = bytearray(struct.pack('<I', len(data)))
    x1, x2 = 0, M32
    hist = word = 0
    rng = range(NCTX)
    for ch in data:
        c0 = 1
        for b in range(7, -1, -1):
            y = (ch >> b) & 1
            w = weights[c0]
            mul = c0 * 0x2F0B4C47 & M32
            idx, st, dot = [], [], 0
            for i in rng:
                k = ((mul ^ h[i]) * 0x9E3779B1 & M32) >> (32 - BITS)
                idx.append(k)
                s = stretch[(tabs[i].get(k, (0, 0))[0] >> 10) + 2048]
                st.append(s)
                dot += s * w[i]
            p = squash(max(-2047, min(2047, dot >> 16))) or 1
            mid = x1 + ((x2 - x1) >> 12) * p
            if y:
                x2 = mid
            else:
                x1 = mid + 1
            err = ((y << 12) - p) * lr
            target = 0x1FFFFF if y else -0x200000
            for i in rng:
                w[i] += (st[i] * err + 0x8000) >> 16
                pv, n = tabs[i].get(idx[i], (0, 0))
                pv += ((target - pv) * rate[n]) >> 16
                tabs[i][idx[i]] = (pv, n + 1 if n < lim else n)
            while not (x1 ^ x2) & 0xFF000000:
                out.append(x2 >> 24)
                x1 = x1 << 8 & M32
                x2 = (x2 << 8 & M32) | 255
            c0 = c0 * 2 + y
        hist = (hist << 8 | ch) & M64
        for i in range(NCTX - 1):
            h[i] = ((hist << (56 - 8 * i) & M64) * 0x9E3779B97F4A7C15 & M64) >> 32
        c = chr(ch)
        word = (word + ch + 1) * 0x2F0B4C47 & M32 if c.isascii() and c.isalnum() else 0
        h[NCTX - 1] = word
    out += struct.pack('>I', x1 | 0xFFFF)[:4] + b'\0\0\0\0'
    return bytes(out)
