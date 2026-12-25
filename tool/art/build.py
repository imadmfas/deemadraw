"""Builds assets/drawings (SVG + index.json), the mascot and the app icons.

    pip install shapely fonttools cairosvg pillow && python3 tool/art/build.py
"""
import collections, io, json, os, shutil, sys
os.chdir(os.path.dirname(os.path.abspath(__file__)))
import cairosvg
from PIL import Image
from core import *
from core import _lines, _polys, _d
import animals, nature, things, more

ROOT = '../..'
CATS = ['pets', 'forest', 'birds', 'sea', 'flowers', 'fruits', 'princess', 'toys', 'houses', 'vehicles', 'sky', 'space', 'dinos', 'robots',
        'shapes', 'arabic', 'english', 'numbers', 'ornaments', 'occasions', 'characters', 'coloring']

def level(cat, npath, length, nsteps):
    s = npath + length / 260
    if cat == 'coloring': return 4
    if cat in ('arabic', 'english', 'numbers'): return 1 if s <= 8 else 2
    return 1 if s <= 14 else 2 if s <= 27 else 3 if s <= 46 else 4

def drawings():
    for m in (animals, nature, things, more): m.build()
    out = f'{ROOT}/assets/drawings'; shutil.rmtree(out, ignore_errors=True)
    idx = []
    for c in CATS:
        os.makedirs(f'{out}/{c}')
        ds = []
        for d in [d for d in D.all if d.cat == c]:
            svg, steps, (n, l) = export(d)
            open(f'{out}/{c}/{d.id}.svg', 'w').write(svg)
            ds.append(dict(id=d.id, ar=d.ar, en=d.en[0].upper() + d.en[1:], cat=c, level=level(c, n, l, len(steps)), steps=len(steps)))
        idx += ds
    # Rewards: the last "little artist" drawings of a section open with progress.
    lock = [d for d in idx if d['level'] == 4 and d['cat'] not in ('coloring', 'characters')]
    for i, d in enumerate(lock[::2]): d['unlock'] = 3 + i * 2 if i < 24 else 50
    json.dump(dict(steps={k: dict(ar=a, en=e) for k, (a, e) in STEPS.items()}, drawings=idx), open(f'{out}/index.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(len(idx), 'drawings;', collections.Counter(d['level'] for d in idx), len([1 for d in idx if 'unlock' in d]), 'locked')

SKIN, HAIR = '#FFD9BF', '#6B4A3A'
PAL = dict(hair=HAIR, head=SKIN, ears=SKIN, arms=SKIN, neck=SKIN, legs='#8B5CF6', dress='#F472B6', pattern='#FCD34D', ribbon='#38BDF8', details='#FCD34D', eyes='#fff', body='#8B5CF6', stars='#FCD34D')

def coloured(d, size, pal=PAL, path=None, sw=4.5):
    "painter's-order colour version; ring-shaped cheek marks become blush"
    b = unary_union([g.envelope for k, _, g in d.ops]).bounds; k = 380 / max(b[2] - b[0], b[3] - b[1])
    m = [k, 0, 0, k, 200 - k * (b[0] + b[2]) / 2, 200 - k * (b[1] + b[3]) / 2]
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" stroke="#4C3575" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" fill="none">']
    for kind, st, g in d.ops:
        g = A.affine_transform(g, m)
        if kind in 'sf':
            for p in _polys(g):
                q = ''.join(_d(r.simplify(.1).coords, True) for r in [p.exterior, *p.interiors])
                s.append(f'<path d="{q}" fill="{"#3B2F63" if kind == "f" else pal.get(st, "#fff")}"{" stroke=" + chr(34) + "none" + chr(34) if kind == "f" else ""}/>')
        elif kind == 'l':
            for l in _lines(g):
                blush = l.is_ring and st in ('nose', 'face')
                s.append(f'<path d="{_d(l.simplify(.1).coords, l.is_ring)}"{" fill=" + chr(34) + "#FDA4C4" + chr(34) + " stroke=" + chr(34) + "none" + chr(34) if blush else ""}/>')
    s.append('</svg>'); svg = '\n'.join(s)
    if path: cairosvg.svg2png(svg.encode(), write_to=path, output_width=size, output_height=size)
    return svg

def mascot():
    out = f'{ROOT}/assets/images'; os.makedirs(out, exist_ok=True)
    kw = dict(hair='tails', dress='short', crown='bow', pattern='pocket')
    for n, p in dict(wave=dict(arms='wave', hold='pencil', eyes='dot'), cheer=dict(arms='up', eyes='happy'), blink=dict(arms='wave', hold='pencil', eyes='shut'), read=dict(arms='hip', hold='book', eyes='dot'), sleep=dict(arms='down', eyes='shut')).items():
        d = D('m', '', '', '', keep=False); things.girl(d, **kw, **p); coloured(d, 720, path=f'{out}/dima_{n}.png')

def icon_svg(bg=True, scale=1.0, round_=0):
    # The stem of the D is a crayon; a little star sits inside the bowl.
    bowl = 'M196 128H250C322 128 372 184 372 256S322 384 250 384H196V326H246C286 326 312 296 312 256S286 186 246 186H196Z'
    art = f'''<g transform="translate(256 256) scale({scale}) translate(-262 -262)">
<path d="{bowl}" fill="#fff" stroke="#fff" stroke-width="14" stroke-linejoin="round"/>
<g transform="rotate(8 170 256)"><rect x="132" y="96" width="76" height="236" rx="10" fill="#F472B6"/><rect x="132" y="96" width="25" height="236" rx="10" fill="#FB9CCB"/>
<path d="M132 332H208L178 408Q170 420 162 408Z" fill="#FFE3C7"/><path d="M155 390H185L178 408Q170 420 162 408Z" fill="#DB2777"/>
<rect x="132" y="126" width="76" height="16" fill="#FCD34D"/><rect x="132" y="84" width="76" height="42" rx="16" fill="#38BDF8"/></g>
<path d="{star_path(252, 257, 40)}" fill="#FCD34D" stroke="#FCD34D" stroke-width="12" stroke-linejoin="round"/></g>'''
    back = f'<rect width="512" height="512" rx="{round_}" fill="url(#g)"/><circle cx="430" cy="90" r="26" fill="#fff" opacity=".16"/><circle cx="84" cy="440" r="38" fill="#fff" opacity=".12"/>' if bg else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#A78BFA"/><stop offset="1" stop-color="#7C3AED"/></linearGradient></defs>{back}{art}</svg>'

def star_path(x, y, r): return 'M' + 'L'.join(f'{a:.1f} {b:.1f}' for a, b in star(x, y, r, 5, .5).exterior.coords[:-1]) + 'Z'

def png(svg, path, n, opaque=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=n, output_height=n)))
    (im.convert('RGB') if opaque else im).save(path)

def icons():
    full, rd = icon_svg(scale=1.12), icon_svg(scale=1.12, round_=116)
    png(rd, f'{ROOT}/assets/images/logo.png', 512)
    res = f'{ROOT}/android/app/src/main/res'
    for q, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
        png(rd, f'{res}/mipmap-{q}/ic_launcher.png', int(48 * k))
        png(icon_svg(False, .84), f'{res}/mipmap-{q}/ic_launcher_foreground.png', int(108 * k))
        png(rd, f'{res}/drawable-{q}/splash_logo.png', int(120 * k))
    ios = f'{ROOT}/ios/Runner/Assets.xcassets'
    for e in json.load(open(f'{ios}/AppIcon.appiconset/Contents.json'))['images']:
        n = round(float(e['size'].split('x')[0]) * int(e.get('scale', '1x')[0])); png(full, f"{ios}/AppIcon.appiconset/{e['filename']}", n, True)
    for k, s in ((1, ''), (2, '@2x'), (3, '@3x')): png(rd, f'{ios}/LaunchImage.imageset/LaunchImage{s}.png', 120 * k)
    for n in (192, 512): png(rd, f'{ROOT}/web/icons/Icon-{n}.png', n); png(full, f'{ROOT}/web/icons/Icon-maskable-{n}.png', n, True)
    png(rd, f'{ROOT}/web/favicon.png', 32)

if __name__ == '__main__':
    drawings(); mascot(); icons()
