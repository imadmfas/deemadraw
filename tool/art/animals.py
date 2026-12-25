from core import *

SP = {  # ears, head, muzzle, extra, tail, pattern, neck, leg
 'cat': dict(ar='قطة', en='cat', ears='point', muz='cat', tail='curl'),
 'dog': dict(ar='كلب', en='dog', ears='flop', muz='dog', tail='dog', pat='patch'),
 'rabbit': dict(ar='أرنب', en='rabbit', ears='long', muz='bun', tail='puff'),
 'hamster': dict(ar='هامستر', en='hamster', ears='tiny', muz='bun', head='wide', tail='none', pat='belly'),
 'mouse': dict(ar='فأر', en='mouse', ears='huge', muz='cat', tail='thin'),
 'cow': dict(ar='بقرة', en='cow', ears='side', muz='long', horns='cow', tail='tuft', pat='cow', hoof=1),
 'sheep': dict(ar='خروف', en='sheep', ears='side', muz='small', head='wool', tail='puff', pat='wool', hoof=1),
 'goat': dict(ar='معزة', en='goat', ears='side', muz='small', head='tall', horns='goat', tail='short', beard=1, hoof=1),
 'horse': dict(ar='حصان', en='horse', ears='up', muz='long', head='tall', tail='hair', forelock=1, neck=1, hoof=1),
 'donkey': dict(ar='حمار', en='donkey', ears='long', muz='long', head='tall', tail='tuft', forelock=1, neck=1, hoof=1),
 'camel': dict(ar='جمل', en='camel', ears='up', muz='long', head='tall', tail='tuft', neck=2, pat='hump', lash=1),
 'lion': dict(ar='أسد', en='lion', ears='round', muz='dog', mane=1, tail='tuft'),
 'tiger': dict(ar='نمر', en='tiger', ears='round', muz='cat', tail='curl', pat='stripe'),
 'leopard': dict(ar='فهد', en='cheetah', ears='round', muz='cat', tail='curl', pat='dots'),
 'bear': dict(ar='دب', en='bear', ears='round', muz='dog', tail='puff', pat='belly'),
 'panda': dict(ar='باندا', en='panda', ears='round', muz='dog', patch=1, tail='none', pat='panda'),
 'fox': dict(ar='ثعلب', en='fox', ears='point', muz='fox', tail='bushy'),
 'wolf': dict(ar='ذئب', en='wolf', ears='point', muz='fox', tail='bushy', tuftcheek=1),
 'monkey': dict(ar='قرد', en='monkey', ears='monkey', muz='monkey', tail='curl', pat='belly'),
 'elephant': dict(ar='فيل', en='elephant', ears='big', muz='trunk', tail='tuft', hoof=2),
 'giraffe': dict(ar='زرافة', en='giraffe', ears='side', muz='long', head='tall', horns='giraffe', tail='tuft', neck=3, pat='giraffe', hoof=1),
 'zebra': dict(ar='حمار وحشي', en='zebra', ears='up', muz='long', head='tall', tail='hair', forelock=1, neck=1, pat='zebra', hoof=1),
 'deer': dict(ar='غزال', en='deer', ears='side', muz='small', head='tall', horns='deer', tail='short', neck=1, pat='fawn', hoof=1),
 'hippo': dict(ar='فرس النهر', en='hippo', ears='tiny', muz='hippo', head='wide', tail='short', hoof=2),
 'rhino': dict(ar='وحيد القرن', en='rhino', ears='up', muz='hippo', horns='rhino', tail='tuft', hoof=2),
 'koala': dict(ar='كوالا', en='koala', ears='koala', muz='koala', tail='none', pat='belly'),
 'raccoon': dict(ar='راكون', en='raccoon', ears='point', muz='cat', mask=1, tail='ring'),
}

def head(d, sp, eyes='dot'):
    "front head in a local frame, radius about 100"
    a = SP[sp]; h = a.get('head', 'round')
    sk = {'round': E(0, 0, 100, 90), 'wide': E(0, 5, 112, 90), 'tall': B((0, -95), (62, -70), (70, -10), (52, 60), (0, 105), (-52, 60), (-70, -10), (-62, -70)), 'wool': B((0, -70), (60, -55), (72, 0), (48, 62), (0, 88), (-48, 62), (-72, 0), (-60, -55))}[h]
    e = a['ears']
    def both(step, g, inner=None):
        for f in (0, 1):
            d.shape(step, M(g, 0) if f else g)
            if inner is not None: d.line(step, (M(inner, 0) if f else inner).boundary)
    if a.get('mane'):
        d.shape('hair', soft(U(*[E(118 * math.cos(t * math.pi / 8), 112 * math.sin(t * math.pi / 8), 36) for t in range(16)], E(0, 0, 118)), 3))
    if a.get('horns') == 'deer':
        g = U(thick(C((28, -80), (45, -130), (85, -165)), 13), thick(C((46, -125), (40, -150), (28, -168)), 11), thick(C((62, -145), (90, -138), (105, -145)), 11))
        both('horns', soft(g, 2))
    if a.get('horns') == 'goat':
        both('horns', B((18, -80), (28, -130), (70, -160), (98, -140), (72, -132), (52, -110), (46, -76)))
    if a.get('horns') == 'giraffe':
        both('horns', U(thick(L((26, -80), (32, -128)), 13), E(33, -132, 13)))
    if a.get('horns') == 'cow':
        both('horns', B((40, -72), (75, -92), (88, -130), (108, -100), (98, -66), (66, -48)))
    if e == 'point': both('ears', rnd(P((32, -70), (84, -138), (98, -28)), 7), rnd(P((52, -78), (80, -116), (88, -50)), 4))
    if e == 'round': both('ears', E(74, -74, 36), E(74, -74, 19))
    if e == 'tiny': both('ears', E(66, -72, 24), E(67, -72, 12))
    if e == 'huge': both('ears', E(88, -78, 56), E(90, -78, 36))
    if e == 'koala': both('ears', soft(U(E(105, -52, 48), E(135, -20, 18), E(140, -52, 18), E(126, -86, 18)), 3), E(108, -48, 26))
    if e == 'long': both('ears', leaf(38, -62, 150, 50, 12), leaf(41, -78, 112, 26, 12))
    if e == 'up': both('ears', leaf(42, -68, 68, 34, 18), leaf(45, -74, 46, 16, 18))
    if e == 'side': both('ears', leaf(58, -42, 78, 40, 74), leaf(66, -40, 52, 20, 74))
    if e == 'monkey': both('ears', E(104, -4, 36), E(106, -4, 21))
    if e == 'big': both('ears', B((70, -70), (130, -110), (190, -70), (188, 20), (140, 72), (84, 50)), B((92, -50), (130, -82), (166, -54), (164, 8), (134, 44), (98, 30)))
    d.shape('head', sk)
    if e == 'flop': both('ears', B((56, -84), (100, -84), (128, -30), (122, 40), (92, 46), (78, -10)))
    if h == 'wool':
        d.shape('hair', soft(U(E(0, -84, 32), E(-36, -70, 27), E(36, -70, 27), E(-58, -44, 20), E(58, -44, 20), E(0, -62, 34)), 2))
    if a.get('forelock'):
        d.shape('hair', B((-22, -98), (6, -118), (34, -92), (22, -56), (6, -24), (0, -52), (-14, -40), (-20, -68)))
    if a.get('pat') == 'stripe':
        for x, l in ((0, 34), (-22, 26), (22, 26)): d.line('pattern', L((x, -86 + abs(x) * .1), (x * .8, -86 + l)))
        for f in (-1, 1): d.line('pattern', C((f * 97, -8), (f * 78, -4), (f * 64, -6)), C((f * 96, 16), (f * 78, 16), (f * 66, 12)))
    if a.get('pat') == 'zebra':
        for y in (-58, -36): d.line('pattern', C((-62, y), (-40, y + 9), (-26, y + 4)), C((62, y), (40, y + 9), (28, y + 4)))
    if a.get('pat') == 'giraffe': d.line('pattern', E(-34, -58, 9, 12).boundary, E(34, -60, 10, 11).boundary, E(0, -44, 8, 11).boundary)
    if a.get('pat') == 'dots':
        for x, y in ((0, -66), (-24, -58), (24, -58), (-12, -44), (12, -44)): d.solid('pattern', E(x, y, 4.5))
    if a.get('pat') == 'cow': d.inside('pattern', sk, B((20, -100), (90, -90), (95, -10), (50, 10), (22, -20), (30, -55)))
    if a.get('pat') == 'patch': d.inside('pattern', sk, B((-22, -30), (-50, -56), (-84, -30), (-76, 14), (-40, 22), (-18, 2)))
    ex, ey, er = {'tall': (34, -18, 9.5), 'wool': (30, -10, 9)}.get(h, (40, -10, 11))
    if a.get('patch'):
        for f in (-1, 1): d.line('pattern', E(f * 42, -6, 24, 30, f * 28).boundary)
    if a.get('mask'): d.line('pattern', C((-92, -28), (-50, -42), (0, -20), (50, -42), (92, -28)), C((-86, 40), (-52, 26), (-20, 14)), C((86, 40), (52, 26), (20, 14)))
    if a['muz'] == 'monkey':
        g = soft(U(E(-34, -8, 38, 40), E(34, -8, 38, 40), E(0, 42, 58, 38)), 6); d.shape('nose', g)
    kind = 'lash' if a.get('lash') and eyes == 'dot' else eyes
    eye(d, -ex, ey, er, kind); eye(d, ex, ey, er, kind)
    m = a['muz']
    nose = lambda y, w, hh=None: d.solid('nose', B((-w, y - w * .5), (0, y - w * .75), (w, y - w * .5), (w * .45, y + w * .5), (0, y + w * .75), (-w * .45, y + w * .5)))
    if m in ('cat', 'bun'):
        nose(22, 9); d.line('nose', L((0, 27), (0, 36)), arc(-13, 34, 13, 0, 150), arc(13, 34, 13, 180, 30))
        if m == 'bun': d.shape('nose', R(-9, 48, 9, 13, 2), R(0, 48, 9, 13, 2))
        for f in (-1, 1): d.line('details', L((f * 52, 26), (f * 104, 16)), L((f * 52, 36), (f * 106, 38)))
    if m == 'dog':
        d.shape('nose', E(0, 40, 42, 32)); nose(24, 14); d.line('nose', L((0, 33), (0, 46)), arc(-12, 44, 12, 0, 140), arc(12, 44, 12, 180, 40))
    if m == 'fox':
        d.line('nose', C((-94, 6), (-50, 22), (-22, 8), (0, 30)), C((94, 6), (50, 22), (22, 8), (0, 30))); nose(50, 13); d.line('nose', arc(0, 52, 20, 30, 150))
        if a.get('tuftcheek'): d.line('details', L((-20, -84), (-10, -62), (0, -84), (10, -62), (20, -84)))
    if m == 'long':
        d.shape('nose', E(0, 62, 60 if h == 'round' else 54, 38)); d.solid('nose', E(-20, 52, 5, 7), E(20, 52, 5, 7)); d.line('nose', arc(0, 58, 28, 30, 150, 20))
    if m == 'small':
        nose(42, 11); d.line('nose', L((0, 48), (0, 56)), arc(-10, 54, 10, 0, 140), arc(10, 54, 10, 180, 40))
    if m == 'monkey': d.solid('nose', E(-7, 28, 3.5), E(7, 28, 3.5)); d.line('nose', arc(0, 40, 30, 20, 160, 22))
    if m == 'hippo':
        d.shape('nose', B((-84, 30), (-60, 8), (0, 12), (60, 8), (84, 30), (78, 76), (0, 92), (-78, 76))); d.solid('nose', E(-34, 34, 7, 5), E(34, 34, 7, 5)); d.line('nose', arc(0, 36, 52, 25, 155, 34))
        if a.get('horns') == 'rhino': d.shape('horns', B((-22, 22), (-10, -20), (4, -62), (14, -20), (24, 22), (0, 28)))
    if m == 'koala': d.solid('nose', E(0, 20, 17, 25).difference(E(5, 6, 5, 7))); d.line('nose', arc(0, 46, 20, 25, 155, 14))
    if m == 'trunk':
        t = thick(C((0, 6), (2, 60), (6, 110), (34, 138), (62, 120)), 40)
        d.line('nose', arc(-34, 38, 18, 40, 170)); d.shape('nose', t); d.cut(E(0, -6, 26, 14))
        for y in (34, 54, 74, 94): d.line('nose', arc(2, y - 10, 19, 40, 140, 14))
    if a.get('beard'): d.shape('details', B((-16, 92), (0, 98), (16, 92), (10, 122), (0, 142), (-10, 122)))

def tail(d, k, x, y, s=1):
    "tail growing to the right from (x,y)"
    with d.at(x, y, s):
        if k == 'curl': d.shape('tail', thick(C((-8, 0), (38, 6), (58, -30), (44, -66), (66, -88)), 20))
        if k == 'thin': d.shape('tail', thick(C((-8, 0), (38, 8), (62, -18), (88, -4)), 9))
        if k == 'dog': d.shape('tail', B((-10, 10), (30, -10), (52, -56), (68, -52), (56, 0), (20, 28)))
        if k == 'puff': d.shape('tail', soft(U(E(14, 0, 19), E(28, -10, 13), E(28, 11, 13)), 2))
        if k in ('bushy', 'ring'):
            g = B((-8, 6), (28, 14), (54, -10), (52, -56), (76, -92), (100, -50), (92, 10), (56, 44), (8, 34)); d.shape('tail', g)
            if k == 'bushy': d.inside('tail', g, E(80, -86, 32))
            else: d.line('tail', *[L((40, y), (120, y - 12)) for y in (-62, -40, -16, 8)], clip=g)
        if k == 'tuft': d.shape('tail', thick(C((-8, 0), (26, 4), (44, 34), (50, 66)), 10)); d.shape('tail', drop(52, 104, 14, 44))
        if k == 'hair': d.shape('tail', B((-10, -8), (30, -14), (58, 24), (62, 90), (44, 120), (30, 86), (8, 40)))
        if k == 'short': d.shape('tail', leaf(-6, 4, 44, 24, 62))

def pattern(d, k, g):
    x0, y0, x1, y1 = g.bounds; w, h = x1 - x0, y1 - y0
    at = lambda u, v: (x0 + w * u, y0 + h * v)
    if k == 'cow':
        d.inside('pattern', g, E(*at(.3, .12), w * .16, h * .24, 20), E(*at(.72, .45), w * .15, h * .2, -30), E(*at(.35, .75), w * .11, h * .12))
    if k == 'patch': d.inside('pattern', g, E(*at(.6, .05), w * .26, h * .3, 10))
    if k in ('stripe', 'zebra'):
        n = 5 if k == 'stripe' else 8
        for i in range(n):
            u = .22 + .66 * i / (n - 1)
            d.line('pattern', C(at(u, -.05), at(u + .03, .16), at(u - .01, .34)), clip=g)
            if k == 'zebra' and i % 2 == 0: d.line('pattern', C(at(u + .04, 1.02), at(u + .02, .84), at(u + .05, .68)), clip=g)
    if k in ('dots', 'fawn'):
        for u, v in ((.3, .2), (.45, .32), (.6, .18), (.74, .34), (.86, .2), (.36, .5), (.55, .55), (.7, .58), (.84, .5)):
            d.line('pattern', E(*at(u, v), 6 if k == 'dots' else 4.5).boundary, clip=g)
    if k == 'giraffe':
        for u, v, r in ((.3, .18, 13), (.5, .3, 14), (.7, .2, 13), (.86, .4, 11), (.36, .55, 12), (.6, .62, 13), (.78, .68, 10)):
            d.line('pattern', Ro(ngon(*at(u, v), r, 5), r * 9, at(u, v)).boundary, clip=g)

def sitting(d, sp, eyes='dot'):
    a = SP[sp]; pat = a.get('pat')
    t = a['tail']
    if t != 'none': tail(d, t, 262, 318 if t not in ('bushy', 'ring') else 322, .95)
    body = B((200, 170), (246, 200), (274, 270), (282, 340), (240, 366), (200, 368), (160, 366), (118, 340), (126, 270), (154, 200))
    if pat == 'wool': body = soft(U(*[E(200 + 72 * math.cos(i * math.pi / 7), 278 + 74 * math.sin(i * math.pi / 7), 25) for i in range(14)], E(200, 278, 74)), 2)
    d.shape('body', body)
    if pat == 'belly': d.line('pattern', E(200, 292, 46, 58).boundary)
    elif pat == 'panda': d.line('pattern', C((136, 246), (200, 268), (264, 246)))
    elif pat == 'hump': pass
    elif pat not in (None, 'wool'): pattern(d, pat, body)
    for f in (0, 1):
        m = (lambda g: M(g)) if f else (lambda g: g)
        if a.get('hoof') != 1: d.shape('legs', m(E(146, 356, 34, 20, -8)))
        fl = m(R(162, 262, 32, 104, 15)); d.shape('legs', fl); d.cut(m(R(165, 252, 26, 40)))
        if a.get('hoof'): d.line('legs', m(L((163, 348), (193, 348))))
        else: d.line('legs', m(L((173, 354), (173, 365))), m(L((183, 354), (183, 365))))
    with d.at(200, 138, .92 if a['ears'] not in ('long',) and not a.get('horns') else .8): head(d, sp, eyes)

def standing(d, sp, eyes='dot'):
    a = SP[sp]; pat = a.get('pat'); nk = a.get('neck', 0)
    y = {0: 236, 1: 248, 2: 250, 3: 272}[nk]; lh = 96 if nk else 78
    fat = a.get('hoof') == 2
    tail(d, a['tail'], 326, y - 14, .85)
    lw = 40 if fat else 27
    for x in (176, 296): d.shape('legs', R(x, y, lw, lh + 34 - 8, 9))
    torso = R(136, y - 52, 200, 104, 50) if not fat else B((140, y), (160, y - 58), (240, y - 72), (326, y - 48), (344, y + 8), (320, y + 52), (230, y + 58), (156, y + 46))
    if pat == 'hump': torso = soft(U(torso, E(240, y - 46, 48, 52)), 8)
    if pat == 'wool': torso = soft(U(*[E(236 + 88 * math.cos(i * math.pi / 8), y + 44 * math.sin(i * math.pi / 8), 26) for i in range(16)], E(236, y, 90, 46)), 2)
    front = [R(x, y, lw, lh + 34, 9) for x in (146, 268)]
    if pat == 'wool':
        for f in front: d.shape('legs', f)
        body = torso; d.shape('body', torso)
    else:
        body = soft(U(torso, *front), 4)
        hx, hy = {0: (112, 170), 1: (108, 150), 2: (96, 130), 3: (92, 98)}[nk]
        if nk: body = soft(U(body, thick(L((166, y - 18), (hx + 6, hy + 20)), 50 if nk < 3 else 44)), 10)
        d.shape('body', body)
        if a.get('hoof'):
            for f in front: d.line('legs', L((f.bounds[0], y + lh + 20), (f.bounds[2], y + lh + 20)))
            for x in (176, 296): d.line('legs', L((x, y + lh + 12), (x + lw, y + lh + 12)), clip=R(x, y, lw, 200).difference(U(*front)))
    if pat == 'giraffe':
        pattern(d, pat, torso.buffer(-3))
        for q, w in ((.3, 9), (.52, 10), (.74, 10)): d.line('pattern', Ro(ngon(92 + 74 * q, 98 + 156 * q, w, 5), q * 90, (92 + 74 * q, 98 + 156 * q)).boundary)
    elif pat not in (None, 'wool', 'hump', 'belly', 'panda'): pattern(d, pat, torso.buffer(-2))
    if pat == 'panda': d.line('pattern', C((196, y - 52), (208, y), (196, y + 48)))
    if a.get('forelock') and nk: d.shape('hair', soft(U(*[E(128 + i * 13, 122 + i * 22, 17, 15) for i in range(5)]), 2))
    hx, hy = {0: (118, 168), 1: (106, 140), 2: (94, 118), 3: (90, 92)}[nk]
    with d.at(hx, hy, {0: .72, 1: .56, 2: .52, 3: .46}[nk] * (.85 if a['ears'] == 'big' else 1)): head(d, sp, eyes)

def sleeping(d, sp):
    a = SP[sp]
    body = B((70, 300), (96, 226), (190, 190), (300, 214), (344, 290), (318, 330), (200, 340), (100, 336))
    if a.get('pat') == 'wool': body = soft(U(*[E(206 + 112 * math.cos(i * math.pi / 10), 266 + 52 * math.sin(i * math.pi / 10), 28) for i in range(20)], E(206, 266, 114, 54)), 2)
    d.shape('body', body)
    if a.get('pat') not in (None, 'wool', 'belly', 'panda', 'hump'): pattern(d, a['pat'], body)
    if a['tail'] in ('curl', 'bushy', 'ring', 'dog'):
        g = thick(C((330, 300), (300, 334), (230, 330), (196, 316)), 34 if a['tail'] != 'curl' else 22); d.shape('tail', g)
        if a['tail'] == 'ring': d.line('tail', *[L((x, 290), (x - 8, 360)) for x in (300, 272, 244)], clip=g)
    else: tail(d, a['tail'] if a['tail'] != 'none' else 'puff', 334, 290, .7)
    d.shape('legs', E(176, 334, 34, 14))
    with d.at(130, 252, .72): head(d, sp, 'shut')
    for x, y, k in ((236, 150, 1), (272, 112, 1.4), (320, 66, 1.9)):
        d.line('details', L((x, y), (x + 14 * k, y), (x, y + 15 * k), (x + 14 * k, y + 15 * k)))
    d.line('ground', C((40, 350), (200, 356), (366, 350)))

FEM = {'cat', 'cow', 'goat', 'giraffe', 'panda'}
def make(sp, cat, poses):
    a = SP[sp]; f = sp in FEM
    for p in poses:
        if p == 'face':
            d = D(f'{sp}_face', f"وجه {'الباندا' if sp == 'panda' else a['ar']}", f"{a['en']} face", cat)
            wide = {'big': .82, 'side': .98, 'long': .9, 'koala': 1.0, 'huge': 1.05}.get(a['ears'], 1.22)
            if a.get('horns') in ('deer', 'goat', 'giraffe'): wide = .95
            if a.get('mane'): wide = 1.05
            with d.at(200, 210 + (34 if a['ears'] in ('long',) or a.get('horns') in ('deer', 'goat', 'giraffe') else 0) - (20 if a['ears'] == 'big' else 0), wide): head(d, sp, 'big')
        if p == 'sit': sitting(D(f'{sp}_sit', f"{a['ar']} {'جالسة' if f else 'جالس'}", f"sitting {a['en']}", cat), sp)
        if p == 'stand': standing(D(f'{sp}_stand', f"{a['ar']} {'واقفة' if f else 'واقف'}", f"standing {a['en']}", cat), sp)
        if p == 'sleep': sleeping(D(f'{sp}_sleep', f"{a['ar']} {'نائمة' if f else 'نائم'}", f"sleeping {a['en']}", cat), sp)

def build():
    make('cat', 'pets', ['face', 'sit', 'stand', 'sleep'])
    make('dog', 'pets', ['face', 'sit', 'stand', 'sleep'])
    make('rabbit', 'pets', ['face', 'sit', 'stand', 'sleep'])
    make('hamster', 'pets', ['face', 'sit'])
    make('mouse', 'pets', ['face', 'sit'])
    for s in ('cow', 'sheep', 'goat', 'horse', 'donkey', 'camel'): make(s, 'pets', ['face', 'stand'])
    make('sheep', 'pets', ['sleep'])
    d = D('cat_ball', 'قطة تلعب بالكرة', 'cat with a ball of wool', 'pets')
    with d.at(-34, 0, 1): sitting(d, 'cat', 'happy')
    b = E(318, 326, 42); d.shape('details', b); d.line('details', arc(300, 340, 44, 230, 330), arc(330, 350, 50, 220, 320), arc(296, 310, 40, -30, 80), C((352, 350), (374, 372), (352, 380), (386, 384)), clip=None if False else b.union(R(340, 340, 60, 60)))
    d = D('fishbowl', 'حوض السمكة', 'pet fish in a bowl', 'pets')
    bowl = E(200, 220, 146, 134).intersection(R(0, 116, 400, 300)); d.shape('base', bowl); d.shape('base', R(108, 100, 184, 20, 10))
    d.line('waves', C((72, 166), (120, 156), (170, 168), (230, 156), (290, 168), (330, 162)), clip=bowl)
    d.shape('body', B((130, 230), (170, 194), (226, 200), (254, 230), (226, 262), (170, 266))); d.shape('tail', B((250, 230), (292, 196), (284, 230), (292, 266)))
    eye(d, 160, 224, 7); d.line('fins', C((190, 216), (212, 230), (190, 246))); d.line('details', E(112, 206, 7).boundary, E(124, 184, 5).boundary, E(110, 166, 4).boundary)
    d.line('ground', C((96, 318), (140, 300), (200, 314), (260, 300), (304, 318)), clip=bowl); d.line('leaves', C((290, 306), (280, 280), (294, 256), (284, 234)))
    F = 'forest'
    for s in ('lion', 'tiger', 'bear', 'panda', 'fox', 'monkey', 'elephant'): make(s, F, ['face', 'sit'])
    for s in ('lion', 'tiger', 'elephant', 'giraffe', 'zebra', 'deer', 'hippo', 'rhino', 'leopard', 'wolf'): make(s, F, ['stand'])
    for s in ('giraffe', 'deer', 'koala', 'raccoon', 'wolf', 'leopard'): make(s, F, ['face'])
    make('koala', F, ['sit']); make('raccoon', F, ['sit']); make('bear', F, ['sleep']); make('fox', F, ['sleep'])
    d = D('hedgehog', 'قنفذ', 'hedgehog', F)
    sp = Polygon([(236 + (r := 126 if i % 2 else 104) * math.cos(math.radians(150 + i * 6.4)), 262 + r * .92 * math.sin(math.radians(150 + i * 6.4))) for i in range(35)])
    d.shape('body', soft(U(sp, R(120, 262, 246, 68, 30)), 1)); d.shape('head', B((52, 288), (92, 236), (140, 222), (168, 262), (160, 316), (108, 326)))
    d.solid('nose', E(52, 288, 11)); eye(d, 108, 262, 8); d.line('nose', C((72, 306), (92, 312), (108, 302))); d.shape('ears', E(150, 234, 17)); d.shape('legs', E(150, 336, 22, 11), E(290, 336, 22, 11))
    for x, y in ((200, 220), (240, 196), (284, 214), (222, 262), (264, 246), (306, 256), (246, 296), (294, 296)): d.line('pattern', L((x - 9, y + 10), (x, y - 8), (x + 9, y + 10)))
    d = D('squirrel', 'سنجاب', 'squirrel', F)
    d.shape('tail', B((226, 340), (300, 340), (352, 270), (340, 170), (290, 110), (236, 130), (244, 180), (282, 196), (276, 250), (236, 280))); d.line('tail', C((262, 146), (302, 170), (312, 236), (278, 300)))
    d.shape('body', B((170, 190), (226, 220), (252, 300), (230, 356), (160, 362), (122, 340), (128, 250))); d.line('pattern', C((150, 230), (130, 290), (150, 346)))
    d.shape('legs', E(150, 356, 40, 15)); d.shape('ears', leaf(150, 116, 46, 24, -8), leaf(192, 116, 46, 24, 14)); d.shape('head', B((104, 160), (128, 112), (186, 100), (218, 140), (206, 188), (150, 206)))
    eye(d, 150, 146, 9); d.solid('nose', E(106, 160, 8)); d.line('nose', arc(124, 168, 16, 30, 140)); d.shape('fruits', B((84, 246), (104, 230), (126, 246), (120, 282), (104, 294), (88, 280))); d.shape('fruits', B((78, 248), (104, 222), (132, 248), (104, 256))); d.shape('arms', thick(L((176, 236), (124, 262)), 22))
    d = D('snake', 'أفعى مبتسمة', 'smiling snake', F)
    g = thick(C((108, 118), (190, 130), (290, 160), (250, 222), (120, 236), (96, 300), (200, 330), (330, 310)), 46); d.shape('body', soft(U(g, P((325, 290), (386, 296), (328, 332))), 3)); d.shape('head', E(104, 112, 54, 42)); eye(d, 88, 98, 9); eye(d, 124, 98, 9); d.line('nose', arc(104, 112, 26, 25, 155, 18), L((104, 154), (104, 172), (96, 182)), L((104, 172), (112, 182)))
    for x, y in ((190, 132), (262, 168), (240, 226), (170, 232), (112, 268), (170, 324), (240, 330)): d.line('pattern', ngon(x, y, 12, 4).boundary)
    d = D('frog', 'ضفدع', 'frog', F)
    d.shape('legs', B((96, 330), (76, 270), (120, 236), (160, 280), (150, 340)), M(B((96, 330), (76, 270), (120, 236), (160, 280), (150, 340)))); d.shape('body', E(200, 278, 82, 74)); d.line('pattern', E(200, 300, 50, 46).boundary)
    d.shape('legs', E(110, 348, 42, 13), E(290, 348, 42, 13), E(174, 352, 24, 11), E(226, 352, 24, 11)); d.shape('head', soft(U(E(200, 176, 104, 66), E(136, 116, 36), E(264, 116, 36)), 6)); eye(d, 136, 114, 22, 'big'); eye(d, 264, 114, 22, 'big'); d.line('nose', arc(200, 160, 70, 20, 160, 46)); d.solid('nose', E(190, 158, 3), E(210, 158, 3))
