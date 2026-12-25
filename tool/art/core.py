"""Drawing kit: every picture in DIMA Draw is composed from these primitives.

A drawing is a stack of labelled shapes on a 400x400 page. Closed shapes hide
whatever lies beneath them, so the exported SVG holds only visible pen lines
(transparent background, no overlaps) grouped by tutorial step.
"""
import math
from contextlib import contextmanager
from shapely import affinity as A
from shapely.geometry import LineString, MultiLineString, Polygon, Point, box
from shapely.ops import unary_union, linemerge

# key: (Arabic, English) - order here is the order in which a child draws them.
STEPS = {
    'base': ('الشكل الأساسي', 'the main shape'), 'head': ('الرأس', 'the head'), 'hair': ('الشعر', 'the hair'),
    'ears': ('الأذنين', 'the ears'), 'horns': ('القرون', 'the horns'), 'eyes': ('العينين', 'the eyes'),
    'nose': ('الأنف والفم', 'the nose and mouth'), 'beak': ('المنقار', 'the beak'), 'face': ('الوجه المبتسم', 'the smiling face'),
    'crown': ('التاج', 'the crown'), 'hat': ('القبعة', 'the hat'), 'neck': ('الرقبة', 'the neck'), 'body': ('الجسم', 'the body'),
    'dress': ('الفستان', 'the dress'), 'clothes': ('الملابس', 'the clothes'), 'arms': ('الذراعين', 'the arms'), 'wings': ('الأجنحة', 'the wings'),
    'legs': ('الأرجل', 'the legs'), 'fins': ('الزعانف', 'the fins'), 'shell': ('الصدفة', 'the shell'), 'tail': ('الذيل', 'the tail'),
    'trunk': ('الجذع', 'the trunk'), 'center': ('الوسط', 'the centre'), 'petals': ('البتلات', 'the petals'), 'stem': ('الساق', 'the stem'),
    'leaves': ('الأوراق', 'the leaves'), 'fruits': ('الثمار', 'the fruits'), 'walls': ('الجدران', 'the walls'), 'tower': ('البرج', 'the tower'),
    'dome': ('القبة', 'the dome'), 'roof': ('السقف', 'the roof'), 'door': ('الباب', 'the door'), 'windows': ('النوافذ', 'the windows'),
    'wheels': ('العجلات', 'the wheels'), 'handle': ('المقبض', 'the handle'), 'ribbon': ('الشريط', 'the ribbon'), 'rays': ('الأشعة', 'the rays'),
    'flame': ('اللهب', 'the flame'), 'rings': ('الحلقات', 'the rings'), 'pattern': ('النقوش', 'the pattern'), 'details': ('التفاصيل الصغيرة', 'the little details'),
    'stars': ('النجوم', 'the stars'), 'clouds': ('الغيوم', 'the clouds'), 'waves': ('الأمواج', 'the waves'), 'ground': ('الأرض', 'the ground'),
    'letter': ('الحرف', 'the letter'), 'number': ('الرقم', 'the number'), 'picture': ('الصورة', 'the picture'), 'friends': ('الأصدقاء', 'the friends'),
}
ORDER = {k: i for i, k in enumerate(STEPS)}


# ---- shapes ----------------------------------------------------------------
def E(cx, cy, rx, ry=None, rot=0):
    g = A.scale(Point(0, 0).buffer(1, 48), rx, ry if ry is not None else rx, origin=(0, 0))
    return A.translate(A.rotate(g, rot, origin=(0, 0)), cx, cy)

def R(x, y, w, h, r=0):
    r = min(r, w / 2 - .01, h / 2 - .01)
    return box(x + r, y + r, x + w - r, y + h - r).buffer(r, 16) if r > 0 else box(x, y, x + w, y + h)

def P(*pts):
    return Polygon(pts).buffer(0)

def _cr(p, closed, n=14):
    q = ([p[-1]] + list(p) + [p[0], p[1]]) if closed else ([p[0]] + list(p) + [p[-1]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                   + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    if not closed:
        out.append(tuple(p[-1]))
    return out

def B(*pts):
    "closed smooth blob"
    return Polygon(_cr(pts, True)).buffer(0)

def C(*pts):
    "open smooth curve"
    return LineString(_cr(pts, False))

def L(*pts):
    return LineString(pts)

def arc(cx, cy, r, a0, a1, ry=None):
    ry = r if ry is None else ry
    return LineString([(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / 40)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / 40))) for i in range(41)])

def U(*g): return unary_union(g)
def soft(g, r): return g.buffer(r).buffer(-2 * r).buffer(r)
def rnd(g, r): return g.buffer(-r).buffer(r)
def T(g, x=0, y=0): return A.translate(g, x, y)
def S(g, k, ky=None, o=(0, 0)): return A.scale(g, k, k if ky is None else ky, origin=o)
def Ro(g, deg, o=(0, 0)): return A.rotate(g, deg, origin=o)
def M(g, cx=200): return A.scale(g, -1, 1, origin=(cx, 0))
def thick(line, w): return line.buffer(w / 2, 12)

def star(cx, cy, r, n=5, k=.45, rot=-90, round_=0):
    p = [(cx + (r if i % 2 == 0 else r * k) * math.cos(math.radians(rot + i * 180 / n)),
          cy + (r if i % 2 == 0 else r * k) * math.sin(math.radians(rot + i * 180 / n))) for i in range(2 * n)]
    g = Polygon(p)
    return soft(g, round_) if round_ else g

def ngon(cx, cy, r, n, rot=-90):
    return Polygon([(cx + r * math.cos(math.radians(rot + i * 360 / n)), cy + r * math.sin(math.radians(rot + i * 360 / n))) for i in range(n)])

def heart(cx, cy, s):
    p = []
    for i in range(80):
        t = 2 * math.pi * i / 80
        p.append((cx + s * math.sin(t) ** 3, cy - s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16))
    return Polygon(p).buffer(0)

def cloud(cx, cy, w):
    k = w / 100
    return U(E(cx - 28 * k, cy + 4 * k, 22 * k, 18 * k), E(cx, cy - 8 * k, 28 * k, 26 * k), E(cx + 28 * k, cy + 3 * k, 23 * k, 19 * k), R(cx - 40 * k, cy + 2 * k, 82 * k, 20 * k, 9 * k))

def crescent(cx, cy, r, off=.42, k=.82):
    return E(cx, cy, r).difference(E(cx + r * off, cy - r * .12, r * k))

def drop(cx, cy, r, h):
    "water drop pointing up; (cx,cy) is the bottom"
    r = min(r, h * .48)
    c = cy - r
    d = h - r
    x, y = r * math.sqrt(max(0, 1 - (r / d) ** 2)), -r * r / d
    return U(E(cx, c, r), Polygon([(cx, cy - h), (cx + x, c + y), (cx - x, c + y)]))

def leaf(cx, cy, length, w, rot=0):
    "pointed leaf from (cx,cy) going up, rotated clockwise by rot"
    r = (length * length / 4 + w * w / 4) / w
    g = E(cx - r + w / 2, cy - length / 2, r).intersection(E(cx + r - w / 2, cy - length / 2, r))
    return Ro(g, rot, (cx, cy))


# ---- drawing ---------------------------------------------------------------
class D:
    all = []

    def __init__(s, id, ar, en, cat, keep=True):
        s.id, s.ar, s.en, s.cat = id, ar, en, cat
        s.ops = []
        s.m = [1, 0, 0, 1, 0, 0]
        if keep:
            D.all.append(s)

    def _t(s, g): return A.affine_transform(g, s.m)

    @contextmanager
    def at(s, x=0, y=0, k=1, rot=0, flip=False):
        "local frame: scale/rotate about the origin, then move to (x,y)"
        old = s.m
        c, n = math.cos(math.radians(rot)) * k, math.sin(math.radians(rot)) * k
        f = -1 if flip else 1
        a, b, d, e, tx, ty = c * f, -n, n * f, c, x, y
        A0, B0, D0, E0, X0, Y0 = old
        s.m = [A0 * a + B0 * d, A0 * b + B0 * e, D0 * a + E0 * d, D0 * b + E0 * e, A0 * tx + B0 * ty + X0, D0 * tx + E0 * ty + Y0]
        yield s
        s.m = old

    def shape(s, step, *gs):
        "closed outline(s) hiding what is below"
        for g in gs:
            s.ops.append(('s', step, s._t(g)))
        return s

    def line(s, step, *gs, clip=None):
        for g in gs:
            s.ops.append(('l', step, s._t(g.intersection(clip) if clip is not None else g)))
        return s

    def solid(s, step, *gs):
        for g in gs:
            s.ops.append(('f', step, s._t(g)))
        return s

    def inside(s, step, clip, *gs):
        "outlines of gs visible only inside clip (spots, stripes)"
        for g in gs:
            s.ops.append(('l', step, s._t(g.boundary.intersection(clip.buffer(-.4)))))
        return s

    def cut(s, g):
        "erase lines below without drawing an outline"
        s.ops.append(('x', None, s._t(g)))
        return s

    def put(s, other, step=None):
        "insert another drawing in the current frame"
        for k, st, g in other.ops:
            s.ops.append((k, st if step is None else step, s._t(g)))
        return s

    def render(s):
        out = []  # [step, kind, geom]
        for k, st, g in s.ops:
            if g.is_empty:
                continue
            if k in 'sfx':
                hole = g.buffer(.05)
                for o in out:
                    if o[2].intersects(hole):
                        o[2] = o[2].difference(hole)
            if k == 's':
                out.append([st, 'l', g.boundary])
            elif k == 'l':
                out.append([st, 'l', g])
            elif k == 'f':
                out.append([st, 'f', g])
        out = [o for o in out if not o[2].is_empty]
        # Fit to the page with an 18 unit margin so nothing is ever clipped.
        bs = [o[2].bounds for o in out]
        b = min(x[0] for x in bs), min(x[1] for x in bs), max(x[2] for x in bs), max(x[3] for x in bs)
        k = 364 / max(b[2] - b[0], b[3] - b[1])
        m = [k, 0, 0, k, 200 - k * (b[0] + b[2]) / 2, 200 - k * (b[1] + b[3]) / 2]
        return [[a, c, A.affine_transform(g, m)] for a, c, g in out]


def _lines(g):
    if g.geom_type in ('LineString', 'LinearRing'):
        return [LineString(g.coords)]
    if hasattr(g, 'geoms'):
        return [l for q in g.geoms for l in _lines(q)]
    return []

def _polys(g):
    if g.geom_type == 'Polygon':
        return [g]
    return [p for q in getattr(g, 'geoms', []) for p in _polys(q)]

def _n(v):
    t = f'{v:.1f}'
    t = t[:-2] if t.endswith('.0') else t
    return '0' if t == '-0' else t

def _d(co, closed):
    q = [(round(x, 1), round(y, 1)) for x, y in co]
    if closed and q[0] == q[-1]:
        q = q[:-1]
    s, (px, py) = f'M{_n(q[0][0])} {_n(q[0][1])}', q[0]
    prev = q[0]
    body = []
    for x, y in q[1:]:
        if (x, y) == prev:
            continue
        body.append(f'{_n(x - prev[0])} {_n(y - prev[1])}')
        prev = (x, y)
    if body:
        s += 'l' + ' '.join(body).replace(' -', '-')
    return s + ('z' if closed else '')

def export(d, tol=.16):
    """-> (svg text, ordered steps, stats)"""
    groups, npath, length = {}, 0, 0
    for st, kind, g in d.render():
        dst = groups.setdefault(st, {'l': [], 'f': []})
        if kind == 'f':
            for p in _polys(g):
                if p.area > 1:
                    dst['f'].append(''.join(_d(r.simplify(tol).coords, True) for r in [p.exterior, *p.interiors]))
        else:
            ls = _lines(g)
            if len(ls) > 1:
                ls = _lines(linemerge(MultiLineString(ls)))
            for l in ls:
                if l.length < 3:
                    continue
                q = l.simplify(tol)
                closed = l.is_ring
                dst['l'].append(_d(q.coords, closed))
                npath += 1
                length += l.length
    steps = [k for k in sorted(groups, key=ORDER.get) if groups[k]['l'] or groups[k]['f']]
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" fill="none" stroke="#3B2F63" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">']
    for k in steps:
        s.append(f'<g id="{k}">')
        if groups[k]['l']:
            s.append(f'<path d="{"".join(groups[k]["l"])}"/>')
        if groups[k]['f']:
            s.append(f'<path class="f" fill="#3B2F63" stroke="none" d="{"".join(groups[k]["f"])}"/>')
        s.append('</g>')
    s.append('</svg>')
    return '\n'.join(s), steps, (npath, length)


# ---- faces shared by many drawings -------------------------------------------
def eye(d, x, y, r, kind='dot', step='eyes'):
    if kind == 'dot':
        d.solid(step, E(x, y, r, r * 1.15).difference(E(x + r * .3, y - r * .4, r * .32)))
    elif kind == 'big':
        d.shape(step, E(x, y, r, r * 1.1))
        d.solid(step, E(x + r * .05, y + r * .1, r * .6, r * .68).difference(E(x + r * .28, y - r * .18, r * .2)))
    elif kind == 'shut':
        d.line(step, arc(x, y - r * .3, r, 20, 160))
    elif kind == 'happy':
        d.line(step, arc(x, y + r * .5, r, 200, 340))
    elif kind == 'lash':
        d.solid(step, E(x, y, r, r * 1.2).difference(E(x + r * .3, y - r * .4, r * .34)))
        sx = 1 if x >= 0 else -1
        d.line(step, L((x + sx * r * .75, y - r * .85), (x + sx * r * 1.5, y - r * 1.3)), L((x + sx * r * 1.0, y - r * .2), (x + sx * r * 1.8, y - r * .4)))

def smile(d, x, y, w, step='nose', open_=False):
    if open_:
        d.shape(step, B((x - w, y), (x, y + w * .12), (x + w, y), (x + w * .6, y + w * .85), (x, y + w * 1.1), (x - w * .6, y + w * .85)))
        d.line(step, arc(x, y + w * 1.15, w * .55, 215, 325, w * .45))
    else:
        d.line(step, arc(x, y - w * .35, w, 25, 155, w * .8))

def kawaii(d, x, y, k=1, eyes='dot', open_=False, cheeks=True, gap=22):
    "simple happy face used on fruit, clouds, toys..."
    with d.at(x, y, k):
        eye(d, -gap, 0, 6.5, eyes, 'face'); eye(d, gap, 0, 6.5, eyes, 'face')
        smile(d, 0, 9, 11, 'face', open_)
        if cheeks:
            d.line('face', E(-gap - 14, 14, 7, 4.5).boundary, E(gap + 14, 14, 7, 4.5).boundary)
