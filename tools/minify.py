"""GLSL minifier: strips comments and whitespace and gives every declared identifier a short name.

Works on tokens, not on a syntax tree. Names of the shared code are the same in every shader,
names of a scene are the same in its fragment and particle part, and locals reuse the same few
letters in every function, which is what the packer likes best.
"""
import re
from collections import Counter

TOKEN = re.compile(r'(?P<num>(?:\d+\.\d*|\.\d+)(?:[eE][-+]?\d+)?|\d+[eE][-+]?\d+|0x[0-9a-fA-F]+u?|\d+u?)'
                   r'|(?P<id>[A-Za-z_]\w*)|(?P<op>\+\+|--|<<=|>>=|<<|>>|<=|>=|==|!=|&&|\|\||\^\^|[-+*/%&|^]=|.)', re.S)
BASIC = {'float', 'int', 'uint', 'bool', 'void'} | {p + 'vec' + n for p in ('', 'i', 'u', 'b') for n in '234'} \
    | {'mat2', 'mat3', 'mat4', 'sampler2D'}
QUAL = {'const', 'in', 'out', 'inout', 'flat', 'uniform', 'highp', 'mediump', 'lowp'}
LOWER = 'abcdefghijklmnopqrstuvwxyz'
UPPER = LOWER.upper()


def strip(src):
    src = re.sub(r'/\*.*?\*/', ' ', src, flags=re.S)
    return re.sub(r'//[^\n]*', '', src)


def number(t):
    if re.fullmatch(r'\d*\.\d*', t):
        a, b = t.split('.')
        a, b = a.lstrip('0'), b.rstrip('0')
        return a + '.' + b if a or b else '0.'
    return t


class Tok:
    __slots__ = ('kind', 'text', 'func', 'pre', 'member')

    def __init__(self, kind, text):
        self.kind, self.text, self.func, self.pre, self.member = kind, text, None, None, False


class Part:
    """One piece of shader text as a token list. Preprocessor lines are tokens of their own."""

    def __init__(self, src):
        self.toks = []
        for line in strip(src).split('\n'):
            pre = line.strip().startswith('#')
            if pre:
                self.toks.append(Tok('pre', '\n'))
            for m in TOKEN.finditer(re.sub(r'\s+', ' ', line.strip())):
                if m['op'] == ' ' and not pre:
                    continue
                t = Tok(m.lastgroup, number(m[0]) if m['num'] else m[0])
                t.pre = pre
                self.toks.append(t)
            if pre:
                self.toks.append(Tok('pre', '\n'))
        prev = None
        for t in self.toks:
            t.member = t.kind == 'id' and prev is not None and prev.text == '.'
            prev = t
        self.globals, self.funcs, self.macros, self.frozen = set(), [], set(), set()
        self.structs = {b.text for a, b in zip(self.toks, self.toks[1:]) if a.text == 'struct'}
        self.scan()

    def scan(self):
        T = [t for t in self.toks if not t.pre and t.kind != 'pre']
        for i, t in enumerate(self.toks):
            if t.text == 'define' and t.pre:
                j = i + 1
                while self.toks[j].kind != 'pre':
                    if self.toks[j].kind == 'id' and not self.toks[j].member:
                        self.frozen.add(self.toks[j].text)
                    j += 1
                name = next(x.text for x in self.toks[i + 1:] if x.kind == 'id')
                self.macros.add(name)
        types = BASIC | self.structs
        depth, i, fn = 0, 0, None
        while i < len(T):
            t = T[i]
            if t.text == 'struct':                      # fields keep their names
                self.globals.add(T[i + 1].text)
                while T[i].text != '}':
                    i += 1
                i += 1
                continue
            if depth == 0 and fn is None and t.text in types and i + 2 < len(T) and T[i + 1].kind == 'id' \
                    and T[i + 2].text == '(':
                self.globals.add(T[i + 1].text)
                fn = {'names': set(), 'used': Counter(), 'order': []}
                self.funcs.append(fn)
                i += 2
                start = i
                while T[i].text != ')':
                    if T[i].text in types and T[i + 1].kind == 'id':
                        self.local(fn, T[i + 1].text)
                    i += 1
                for x in T[start:i + 1]:
                    x.func = fn
                i += 1
                if T[i].text == ';':
                    fn = None
                continue
            if t.text == '{':
                depth += 1
            if t.text in types and i + 1 < len(T) and T[i + 1].kind == 'id' and T[i + 1].text not in QUAL:
                j, d = i + 1, 0
                expect = True
                while j < len(T):
                    x = T[j].text
                    if expect and T[j].kind == 'id':
                        if fn is None:
                            self.globals.add(x)
                        else:
                            self.local(fn, x)
                    expect = False
                    d += x in '([{'
                    d -= x in ')]}'
                    if d < 0 or (d == 0 and x == ';'):
                        break
                    expect = d == 0 and x == ','
                    j += 1
            if fn is not None:
                t.func = fn
            if t.text == '}':
                depth -= 1
                if depth == 0:
                    fn = None
            i += 1

    @staticmethod
    def local(fn, name):
        if name not in fn['names']:
            fn['names'].add(name)
            fn['order'].append(name)

    def text(self, fmap):
        out, last = [], ''
        for t in self.toks:
            s = t.text
            if t.kind == 'id' and not t.member:
                s = fmap(t)
            if last and re.match(r'\w', s) and re.match(r'\w', last[-1]):
                out.append(' ')
            elif t.pre and s == ' ':
                pass
            elif last and s[0] == last[-1] and s[0] in '+-':
                out.append(' ')
            out.append(s)
            last = s
        r = re.sub(r' *\n[\n ]*', '\n', ''.join(out))
        r = re.sub(r'(?m)^(#define \w+(?:\([^)]*\))?) (.*)$',
                   lambda m: m[1] + ' ' + re.sub(r' ?([^\w ]) ?', r'\1', m[2]), r)
        return r


def count(parts, name):
    return sum(1 for p in parts for t in p.toks if t.kind == 'id' and not t.member and t.text == name)


def minify(common, units, keep=frozenset(), shared=frozenset()):
    """common: sources whose names are shared by all; units: lists of sources with names of their own.
    shared: names the common code uses but the units define."""
    com = [Part(s) for s in common]
    uns = [[Part(s) for s in u] for u in units]
    allp = com + [p for u in uns for p in u]

    def fixed(n):
        return n in keep or n.startswith('gl_')

    def glob(parts):
        g = set()
        for p in parts:
            g |= p.globals | p.macros
        return {n for n in g if not fixed(n)}

    def idents(parts):
        return {t.text for p in parts for t in p.toks if t.kind == 'id' and not t.member}

    def pool():
        two = [a + b for a in LOWER + UPPER for b in LOWER + '0123456789' + UPPER]
        return list(UPPER) + two

    def assign(names, parts, banned):
        table = {}
        free = [s for s in pool() if s not in banned and s not in ('do', 'if', 'in')]
        for n in sorted(names, key=lambda n: (-count(parts, n), n)):
            table[n] = free.pop(0)
        return table

    cg = glob(com) | set(shared)
    for p in com:
        cg |= {n for n in p.frozen if any(n in q.globals | q.macros for q in com) and not fixed(n)}
    foreign = {n for n in idents(allp)} - cg - {n for u in uns for n in glob(u)}
    foreign -= {n for p in allp for f in p.funcs for n in f['names']}     # keywords and built-ins remain
    ctab = assign(cg, allp, foreign)
    # a local must not hide anything a macro expands to
    macros_c = {ctab.get(m, m) for p in com for m in p.macros | p.frozen}

    def finish(parts, gtab, frozen, macros):
        """name the locals of every function"""
        for p in parts:
            for f in p.funcs:
                f['map'] = {}
            byf = {id(f): f for f in p.funcs}
            for t in p.toks:
                if t.func is not None and t.kind == 'id' and not t.member:
                    byf[id(t.func)]['used'][t.text] += 1
            for f in p.funcs:
                loc = [n for n in f['order'] if n not in gtab and n not in frozen and not fixed(n)]
                taken = {gtab.get(n, n) for n in f['used'] if n not in loc} | macros
                m = {}
                for n in loc:                           # habitual one letter names carry meaning: keep them
                    if len(n) == 1 and n not in taken:
                        m[n] = n
                        taken.add(n)
                rest = [n for n in loc if n not in m]
                free = [c for c in 'abcdefghijklmnopqrstuvwxyz' + UPPER if c not in taken]
                free += [a + b for a in LOWER for b in LOWER if a + b not in ('do', 'if', 'in') and a + b not in taken]
                for n in sorted(rest, key=lambda n: -f['used'][n]):
                    m[n] = free.pop(0)
                f['map'] = m
        res = []
        for p in parts:
            res.append(p.text(lambda t: (t.func or {}).get('map', {}).get(t.text) or gtab.get(t.text, t.text)))
        return res

    out_c = finish(com, ctab, {n for p in com for n in p.frozen}, macros_c)
    out_u = []
    for u in uns:
        froz = {n for p in u for n in p.frozen}
        args = {n for p in u for f in p.funcs for n in f['names']} & froz
        macro_args = froz - glob(u) - cg
        g = (glob(u) | args | {n for n in macro_args if n in args}) - cg
        g = {n for n in g if not fixed(n)}
        banned = foreign | set(ctab.values()) | (idents(u) - g)
        gtab = dict(ctab)
        gtab.update(assign(g, u, banned))
        macros = macros_c | {gtab.get(m, m) for p in u for m in p.macros | p.frozen}
        out_u.append(finish(u, gtab, froz, macros))
    return out_c, out_u
