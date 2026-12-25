from core import *
from nature import ring
from things import girl, onion, moon, win, gear, tower
import sys

def pol(cx, cy, r, a): return (cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
def byid(i): return next(d for d in D.all if d.id == i)

def space():
    K = 'space'
    def rocket(d, face=False, flame=True):
        if flame: d.shape('flame', B((170, 300), (230, 300), (240, 340), (200, 392), (160, 340)), B((184, 304), (216, 304), (218, 330), (200, 360), (182, 330)))
        for f in (0, 1):
            g = B((150, 200), (100, 250), (92, 320), (160, 286)); d.shape('fins', M(g) if f else g)
        b = B((200, 20), (252, 100), (258, 210), (236, 300), (164, 300), (142, 210), (148, 100)); d.shape('body', b); d.line('pattern', C((152, 98), (200, 112), (248, 98)), C((152, 264), (200, 276), (248, 264)), clip=b); d.shape('windows', E(200, 160, 34)); d.line('windows', E(200, 160, 24).boundary)
        if face: kawaii(d, 200, 224, 1.2)
        d.shape('stars', star(70, 90, 16), star(330, 120, 18), star(320, 290, 13), star(50, 220, 11))
    rocket(D('rocket', 'صاروخ', 'rocket', K)); d = D('rocket_happy', 'صاروخ سعيد', 'happy rocket', K); 
    with d.at(200, 200, 1, 28):
        with d.at(-200, -200): rocket(d, True)
    def planet(id, ar, en, fn, r=140, face=False):
        d = D(id, ar, en, K); o = E(200, 200, r); d.shape('base', o); fn(d, o)
        if face: kawaii(d, 200, 200, 1.7)
        return d
    crater = lambda d, o: d.line('pattern', *[E(x, y, r).boundary for x, y, r in ((140, 130, 24), (260, 150, 16), (270, 250, 28), (150, 270, 18), (200, 200, 12))])
    planet('mercury', 'عطارد', 'Mercury', crater, 120)
    planet('venus', 'الزهرة', 'Venus', lambda d, o: d.line('pattern', *[C((40, y), (120, y + 24), (200, y - 6), (290, y + 22), (360, y)) for y in (120, 160, 210, 260, 300)], clip=o))
    def earth(d, o): d.inside('pattern', o, B((90, 110), (150, 90), (190, 120), (170, 170), (130, 180), (120, 220), (80, 180)), B((210, 170), (260, 140), (310, 160), (300, 230), (260, 290), (230, 240)), B((130, 260), (170, 250), (180, 300), (150, 330), (130, 300)))
    planet('earth', 'كوكب الأرض', 'planet Earth', earth); planet('earth_happy', 'أرضنا السعيدة', 'happy Earth', lambda d, o: d.inside('pattern', o, B((80, 90), (150, 76), (170, 110), (130, 150), (80, 160)), B((230, 250), (300, 220), (330, 260), (270, 330), (230, 300)), B((230, 60), (290, 80), (300, 120), (250, 110))), 140, True)
    planet('mars', 'المريخ', 'Mars', lambda d, o: (crater(d, o), d.line('pattern', C((60, 190), (110, 210), (160, 196)), C((210, 300), (260, 296), (320, 276)), clip=o)), 130)
    planet('jupiter', 'المشتري', 'Jupiter', lambda d, o: (d.line('pattern', *[L((0, y), (400, y)) for y in (110, 140, 176, 230, 262, 294)], clip=o.difference(E(260, 246, 36, 22))), d.line('center', E(260, 246, 36, 22).boundary)), 150)
    d = D('saturn', 'زحل', 'Saturn', K); o = E(200, 200, 100); ro = Ro(E(200, 200, 180, 50).difference(E(200, 200, 136, 28)), -16, (200, 200)); d.shape('rings', ro); top = Ro(R(0, 60, 400, 140), -16, (200, 200)); d.shape('base', o.difference(ro.difference(top))); d.line('pattern', Ro(L((90, 160), (310, 160)), -16, (200, 200)), Ro(L((90, 140), (310, 140)), -16, (200, 200)), clip=o); d.shape('stars', star(70, 80, 14), star(330, 320, 16)); d.solid('face', E(178, 176, 7), E(222, 164, 7)) if False else None
    planet('neptune', 'نبتون', 'Neptune', lambda d, o: d.line('pattern', C((50, 150), (140, 170), (250, 140), (350, 160)), C((50, 250), (150, 236), (260, 262), (350, 240)), E(240, 200, 30, 14).boundary, clip=o), 134)
    d = D('solar_system', 'المجموعة الشمسية', 'solar system', K); d.line('rings', *[arc(20, 200, r, -70, 70) for r in (120, 180, 240, 300, 360)]); d.shape('base', E(20, 200, 74).intersection(R(20, 0, 400, 400))); d.shape('friends', *[E(*pol(20, 200, r, a), s) for r, a, s in ((120, -30, 11), (180, 24, 17), (240, -36, 19), (300, 16, 29), (360, -20, 22))]); x, y = pol(20, 200, 360, -20); d.line('rings', Ro(E(x, y, 36, 9), -20, (x, y)).boundary)
    d = D('astronaut', 'رائد فضاء', 'astronaut', K); d.shape('details', R(120, 176, 160, 116, 20)); m = lambda g: M(g)
    for f in (lambda g: g, m): d.shape('legs', f(R(150, 280, 42, 80, 14)), f(R(140, 340, 56, 30, 12))); d.shape('arms', f(thick(C((150, 210), (110, 240), (100, 286)), 36)), f(E(98, 298, 20)))
    d.shape('body', R(144, 176, 112, 130, 30)); d.shape('details', R(170, 220, 60, 40, 6)); d.solid('details', E(184, 234, 4), E(200, 234, 4), E(216, 234, 4)); d.line('details', L((180, 248), (220, 248))); d.shape('head', E(200, 116, 80, 74)); d.shape('windows', R(144, 76, 112, 84, 38)); kawaii(d, 200, 114, 1.2); d.shape('stars', star(50, 100, 15), star(350, 80, 17), star(340, 340, 12))
    d = D('ufo', 'صحن طائر', 'flying saucer', K); d.shape('friends', E(200, 130, 34, 40)); eye(d, 186, 124, 7); eye(d, 214, 124, 7); d.line('nose', arc(200, 132, 12, 30, 150)); d.line('dome', arc(200, 180, 78, 180, 360, 112)); d.shape('base', E(200, 200, 160, 46)); d.line('base', arc(200, 178, 80, 10, 170, 22)); d.shape('windows', *[E(x, y, 11) for x, y in ((90, 206), (140, 222), (200, 228), (260, 222), (310, 206))]); d.line('rays', L((140, 252), (100, 370)), L((260, 252), (300, 370)), L((200, 256), (200, 370)))
    d = D('alien', 'كائن فضائي لطيف', 'friendly alien', K); d.line('ears', C((170, 70), (150, 40), (130, 30)), C((230, 70), (250, 40), (270, 30))); d.shape('ears', E(126, 28, 11), E(274, 28, 11)); d.shape('legs', E(168, 366, 30, 14), E(232, 366, 30, 14)); d.shape('body', B((160, 220), (240, 220), (256, 320), (236, 362), (164, 362), (144, 320))); d.shape('arms', thick(C((156, 250), (120, 260), (104, 220)), 20), thick(C((244, 250), (280, 290), (296, 300)), 20)); d.shape('head', B((200, 60), (290, 90), (310, 160), (256, 226), (144, 226), (90, 160), (110, 90))); [eye(d, x, 146, 26, 'big') for x in (150, 250)]; smile(d, 200, 180, 18, open_=True); d.line('pattern', E(200, 300, 24, 30).boundary)
    d = D('alien_three', 'كائن بثلاث عيون', 'three-eyed alien', K); d.line('eyes', L((130, 150), (100, 80)), L((200, 140), (200, 60)), L((270, 150), (300, 80))); [eye(d, x, y, 26, 'big') for x, y in ((98, 70), (200, 48), (302, 70))]; d.shape('body', soft(U(E(200, 240, 120, 110), *[E(110 + i * 45, 350, 24) for i in range(5)]), 4)); smile(d, 200, 226, 34, open_=True); d.line('pattern', E(130, 240, 11).boundary, E(270, 240, 11).boundary, E(150, 290, 8).boundary, E(256, 296, 9).boundary)
    d = D('satellite', 'قمر صناعي', 'satellite', K)
    with d.at(200, 200, 1, -24):
        for f in (-1, 1): d.shape('wings', R(-170 if f < 0 else 70, -40, 100, 80, 3)); x0 = -170 if f < 0 else 70; d.line('wings', L((x0, 0), (x0 + 100, 0)), *[L((x0 + k, -40), (x0 + k, 40)) for k in (25, 50, 75)]); d.line('details', L((f * 44, 0), (f * 70, 0)))
        d.shape('body', R(-44, -56, 88, 112, 10)); d.shape('center', E(0, -10, 24)); d.line('details', L((0, 56), (0, 86)), arc(0, 120, 44, 200, 340, 34)); d.shape('details', E(0, 100, 8))
    d.shape('stars', star(60, 330, 15), star(340, 60, 13))
    d = D('telescope', 'تلسكوب', 'telescope', K); d.shape('legs', thick(L((190, 230), (120, 370)), 13), thick(L((210, 230), (280, 370)), 13), thick(L((200, 230), (200, 376)), 13))
    with d.at(200, 210, 1, -28): d.shape('body', R(-120, -26, 170, 52, 5), R(40, -38, 110, 76, 6), R(-150, -16, 34, 32, 4)); d.line('details', L((126, -38), (126, 38)))
    d.shape('center', E(200, 224, 18)); d.shape('stars', star(80, 70, 20), star(180, 60, 13), star(360, 270, 13)); d.shape('details', moon(110, 150, 24))
    d = D('moon_rover', 'عربة قمرية', 'moon rover', K); d.line('details', L((110, 190), (110, 100)), arc(110, 70, 40, 20, 160, 34)); d.shape('body', R(60, 200, 280, 70, 16)); d.shape('head', R(210, 140, 90, 64, 12)); d.shape('windows', R(226, 154, 58, 34, 6)); d.shape('details', thick(L((330, 220), (376, 180)), 10), E(378, 176, 12)); gear(d, 100, 200, 300, y=296, r=36); d.line('ground', C((10, 336), (120, 328), (220, 338), (390, 330)), E(60, 356, 22, 8).boundary, E(320, 360, 28, 9).boundary)
    d = D('comet', 'مذنّب', 'comet', K); d.shape('tail', B((280, 250), (200, 220), (20, 40), (90, 60), (60, 14), (170, 80), (150, 30), (320, 190))); d.line('tail', C((90, 80), (170, 150), (230, 210)), C((150, 90), (210, 140), (260, 180))); d.shape('base', E(290, 270, 82)); kawaii(d, 290, 266, 1.4)
    d = D('space_station', 'محطة فضائية', 'space station', K); d.shape('wings', *[R(x, y, 70, 110, 3) for x in (20, 310) for y in (60, 230)]); d.line('wings', *[L((x, y + k), (x + 70, y + k)) for x in (20, 310) for y in (60, 230) for k in (28, 55, 82)], *[L((x + 35, y), (x + 35, y + 110)) for x in (20, 310) for y in (60, 230)]); d.shape('base', R(48, 190, 304, 20, 4)); d.shape('body', R(150, 110, 100, 180, 30)); d.shape('windows', E(200, 160, 22), E(200, 230, 16)); d.line('windows', L((182, 160), (218, 160)), L((200, 142), (200, 178))); d.shape('details', P((180, 112), (220, 112), (210, 80), (190, 80)))
    d = D('galaxy', 'مجرة', 'galaxy', K); 
    for o in (0, 180): d.line('rings', LineString([pol(200, 200, 26 + i * 1.6, o + i * 4.4) for i in range(94)]), LineString([pol(200, 200, 30 + i * 1.5, o + 60 + i * 4.4) for i in range(80)]))
    d.shape('center', E(200, 200, 28)); d.shape('stars', star(60, 60, 14), star(340, 70, 16), star(60, 340, 13), star(350, 330, 14))

def dinos():
    K = 'dinos'
    def spikes(pts, h=26, w=20): return [rnd(P((x - w, y + 8), (x + w, y + 8), (x + a, y - h)), 3) for x, y, a in pts]
    d = D('trex', 'تي ريكس', 'T-Rex', K); b = soft(U(B((130, 60), (210, 40), (250, 90), (240, 140), (160, 146), (100, 130), (100, 84)), B((170, 120), (250, 100), (290, 200), (280, 290), (200, 300), (160, 230)), B((250, 220), (330, 260), (390, 250), (380, 270), (310, 310), (240, 300)), R(180, 270, 40, 100, 10), R(170, 350, 54, 22, 9)), 7); d.shape('legs', U(R(240, 270, 38, 96, 10), R(230, 346, 52, 22, 9))); d.shape('body', b); d.shape('arms', thick(C((180, 200), (150, 210), (140, 230)), 16)); eye(d, 178, 82, 12, 'big'); d.line('nose', C((102, 116), (150, 124), (190, 112))); d.shape('nose', *[P((x, 118), (x + 12, 120), (x + 6, 132)) for x in (114, 134, 154)]); d.solid('nose', E(118, 86, 4)); d.line('pattern', *[C((a, y), (a - 14, y + 10), (a - 26, y + 6)) for a, y in ((276, 150), (286, 184), (290, 218))])
    d = D('trex_baby', 'تي ريكس الصغير', 'baby T-Rex', K); d.shape('tail', B((250, 270), (330, 330), (384, 320), (340, 366), (240, 350))); d.shape('body', E(200, 290, 74, 76)); d.line('pattern', E(196, 304, 44, 48).boundary); d.shape('legs', E(160, 362, 34, 15), E(240, 362, 34, 15)); d.shape('head', soft(U(E(200, 140, 110, 84), E(190, 180, 100, 50)), 8)); eye(d, 150, 130, 15); eye(d, 246, 130, 15); d.solid('nose', E(186, 158, 4), E(206, 158, 4)); smile(d, 196, 178, 28, open_=True); d.shape('arms', thick(L((150, 260), (130, 280)), 17), thick(L((250, 260), (270, 280)), 17)); d.shape('details', *spikes([(200, 58, 0)], 24, 16))
    def sauro(d, neck, eyek='dot', spots=False):
        b = soft(U(E(230, 260, 110, 62), thick(C((160, 250), *neck), 40), E(neck[-1][0] - 12, neck[-1][1], 36, 25), B((310, 230), (370, 270), (392, 330), (372, 330), (330, 300), (280, 290)), R(160, 270, 38, 98, 11), R(272, 270, 38, 98, 11)), 9)
        d.shape('legs', R(196, 290, 32, 72, 10), R(306, 280, 30, 78, 10)); d.shape('body', b); hx, hy = neck[-1]; eye(d, hx - 14, hy - 6, 6, eyek); d.line('nose', arc(hx - 32, hy + 6, 13, 30, 130)); d.line('legs', *[arc(x, 366, 7, 180, 360) for x in (170, 187, 282, 299)])
        if spots: d.line('pattern', *[E(x, y, r).boundary for x, y, r in ((200, 226, 12), (240, 216, 15), (284, 232, 12), (220, 256, 9), (262, 254, 10))])
    sauro(D('bronto', 'ديناصور طويل الرقبة', 'long-neck dinosaur', K), [(120, 180), (110, 100), (90, 60)], spots=True)
    sauro(D('diplo', 'ديبلودوكس يأكل', 'grazing Diplodocus', K), [(110, 200), (70, 190), (50, 250)]); D.all[-1].shape('leaves', leaf(20, 330, 54, 22, -20), leaf(24, 330, 60, 24, 14), leaf(28, 330, 44, 20, 50))
    d = D('tricera', 'ترايسيراتوبس', 'Triceratops', K); b = soft(U(E(250, 230, 110, 74), B((330, 220), (384, 260), (396, 310), (350, 290), (310, 270)), R(180, 260, 42, 100, 11), R(290, 260, 42, 100, 11)), 8); d.shape('legs', R(228, 280, 34, 74, 10)); d.shape('body', b); d.shape('hair', soft(U(E(140, 170, 100, 96), *[E(*pol(140, 170, 98, a), 17) for a in range(-180, 60, 30)]), 1)); d.shape('head', B((140, 130), (200, 170), (190, 230), (130, 270), (60, 290), (50, 260), (80, 200), (100, 150))); d.shape('horns', rnd(P((112, 160), (134, 152), (90, 70)), 2), rnd(P((166, 152), (186, 164), (196, 74)), 2), rnd(P((66, 236), (84, 222), (52, 196)), 2)); eye(d, 128, 196, 10); d.line('nose', C((62, 278), (100, 270), (128, 244)))
    d = D('stego', 'ستيغوسورس', 'Stegosaurus', K); d.shape('wings', *[Ro(rnd(ngon(x, y, r, 5, -90), 4), a, (x, y)) for x, y, r, a in ((130, 156, 26, -20), (176, 122, 34, -10), (230, 114, 38, 4), (284, 142, 32, 24), (326, 186, 24, 40))]); b = soft(U(B((60, 260), (110, 190), (210, 140), (300, 180), (350, 250), (394, 290), (380, 300), (320, 290), (200, 290), (110, 290)), E(56, 270, 38, 26), R(130, 260, 38, 100, 11), R(262, 260, 38, 100, 11)), 7); d.shape('legs', R(172, 280, 32, 74, 10), R(302, 276, 30, 78, 10)); d.shape('body', b); d.shape('horns', *[rnd(P((x, y), (x + 14, y + 6), (x + 20, y - 34)), 2) for x, y in ((352, 262), (370, 276))]); eye(d, 48, 262, 7); d.line('nose', arc(34, 274, 14, 30, 130)); d.line('pattern', *[E(x, y, r).boundary for x, y, r in ((180, 200, 13), (230, 190, 16), (280, 220, 12), (220, 240, 10))])
    d = D('ptero', 'تيرانودون', 'Pteranodon', K); d.shape('wings', B((190, 180), (130, 90), (20, 70), (60, 130), (60, 180), (110, 190), (130, 240), (180, 230)), M(B((190, 180), (130, 90), (20, 70), (60, 130), (60, 180), (110, 190), (130, 240), (180, 230)))); d.shape('legs', thick(L((186, 290), (170, 340)), 11), thick(L((214, 290), (230, 340)), 11)); d.shape('body', B((200, 130), (232, 200), (222, 290), (200, 310), (178, 290), (168, 200))); d.shape('crown', B((220, 90), (300, 30), (290, 60), (240, 120))); d.shape('head', soft(U(E(200, 106, 38, 34), rnd(P((180, 90), (90, 140), (180, 130)), 3)), 5)); eye(d, 196, 98, 7); d.line('nose', L((92, 138), (176, 118)))
    d = D('ankylo', 'أنكيلوسورس', 'Ankylosaurus', K); d.shape('tail', thick(C((300, 260), (350, 250), (370, 200)), 24), E(372, 180, 30, 26)); d.shape('legs', R(110, 280, 40, 70, 12), R(250, 280, 40, 70, 12)); d.shape('head', soft(U(E(66, 260, 46, 36), P((80, 230), (104, 200), (104, 240))), 4)); d.shape('body', B((90, 270), (120, 190), (210, 160), (300, 200), (324, 280), (260, 306), (140, 306))); d.shape('horns', *[rnd(P((x - 13, y + 8), (x + 13, y + 8), (x, y - 20)), 2) for x, y in ((130, 220), (170, 196), (214, 188), (256, 198), (292, 226), (150, 256), (194, 236), (240, 238), (280, 264))]); eye(d, 54, 252, 7); d.line('nose', arc(42, 266, 15, 30, 130))
    d = D('para', 'باراسورولوفوس', 'Parasaurolophus', K); d.shape('legs', U(R(236, 270, 34, 92, 10), R(222, 346, 52, 20, 9))); d.shape('body', soft(U(B((160, 130), (210, 150), (280, 210), (290, 280), (210, 300), (160, 230)), B((250, 220), (330, 270), (394, 290), (330, 310), (240, 300)), E(130, 116, 46, 34), rnd(P((110, 100), (60, 130), (70, 150), (130, 148)), 8), thick(C((150, 100), (210, 60), (260, 50)), 26), R(180, 270, 36, 96, 10), R(166, 350, 52, 20, 9)), 7)); d.shape('arms', thick(C((180, 220), (150, 240), (146, 270)), 16)); eye(d, 130, 108, 8); d.line('nose', C((66, 138), (90, 140), (112, 130))); d.line('pattern', *[C((236 + i * 24, 180 + i * 18), (228 + i * 24, 204 + i * 16), (232 + i * 22, 226 + i * 12)) for i in range(3)])
    d = D('spino', 'سبينوصور', 'Spinosaurus', K); d.shape('wings', B((150, 180), (180, 70), (240, 40), (300, 90), (320, 210))); d.line('wings', *[L((x, y), (200 + (x - 200) * 1.05, 200)) for x, y in ((186, 72), (214, 48), (244, 42), (276, 62), (300, 96))]); d.shape('legs', U(R(250, 270, 36, 90, 10), R(236, 344, 54, 20, 9))); d.shape('body', soft(U(B((130, 170), (220, 170), (310, 200), (310, 280), (220, 300), (150, 240)), B((290, 220), (360, 260), (396, 260), (370, 290), (290, 290)), E(116, 150, 40, 32), rnd(P((110, 130), (20, 160), (26, 178), (120, 180)), 6), R(190, 270, 38, 94, 10), R(174, 346, 56, 20, 9)), 7)); d.shape('arms', thick(C((170, 230), (140, 250), (130, 274)), 16)); eye(d, 114, 142, 8); d.line('nose', C((26, 170), (70, 172), (110, 168)))
    d = D('raptor', 'فيلوسيرابتور', 'Velociraptor', K); d.shape('legs', U(thick(L((236, 240), (270, 300), (250, 350)), 22), R(222, 344, 44, 16, 7))); d.shape('body', soft(U(B((140, 160), (230, 190), (270, 230), (220, 270), (150, 230)), B((240, 210), (330, 200), (396, 170), (340, 230), (240, 256)), E(116, 126, 38, 28), rnd(P((110, 108), (46, 130), (52, 146), (120, 150)), 6), thick(L((130, 140), (170, 200)), 34), thick(L((200, 240), (230, 300), (196, 346)), 24), R(164, 340, 46, 16, 7)), 6)); d.shape('arms', thick(C((166, 216), (130, 224), (116, 250)), 13)); eye(d, 112, 118, 8); d.line('nose', C((50, 140), (84, 142), (110, 136))); d.line('pattern', *[C((200 + i * 30, 186 + i * 4), (196 + i * 30, 206), (202 + i * 30, 222)) for i in range(5)])
    d = D('plesio', 'ديناصور البحر', 'sea dinosaur', K); d.shape('body', soft(U(E(230, 270, 120, 56), thick(C((150, 260), (100, 200), (120, 120), (90, 80)), 36), E(78, 76, 38, 25), P((330, 260), (394, 240), (340, 290))), 9)); d.shape('fins', B((160, 290), (210, 300), (170, 360), (140, 350)), B((260, 300), (310, 290), (330, 350), (300, 360))); eye(d, 74, 68, 6); d.line('nose', arc(56, 80, 14, 30, 130)); d.line('waves', C((10, 210), (50, 200), (90, 210)), C((160, 210), (220, 198), (280, 210), (340, 198), (390, 208)))
    d = D('dino_egg', 'بيضة ديناصور تفقس', 'hatching dinosaur egg', K); d.shape('head', E(200, 160, 76, 68)); d.shape('details', *spikes([(200, 94, 0), (166, 100, -6), (234, 100, 6)], 20, 13)); eye(d, 172, 150, 12); eye(d, 228, 150, 12); smile(d, 200, 178, 16, open_=True); z = [(88, 230), (116, 200), (144, 232), (172, 200), (200, 232), (228, 200), (256, 232), (284, 200), (312, 230)]; d.shape('base', P(*z, (306, 290), (270, 350), (200, 370), (130, 350), (94, 290)).buffer(3)); d.line('pattern', E(150, 290, 14).boundary, E(230, 280, 18).boundary, E(190, 334, 11).boundary, E(270, 310, 9).boundary); d.shape('legs', *[E(x, 226, 13, 10) for x in (140, 260)])
    d = D('dino_face', 'وجه ديناصور', 'dinosaur face', K); d.shape('horns', *spikes([(110, 90, -14), (155, 62, -8), (200, 52, 0), (245, 62, 8), (290, 90, 14)], 30, 20)); d.shape('head', soft(U(E(200, 160, 130, 110), E(200, 260, 110, 80)), 12)); eye(d, 144, 160, 24, 'big'); eye(d, 256, 160, 24, 'big'); d.solid('nose', E(178, 232, 6), E(222, 232, 6)); d.line('nose', arc(200, 250, 64, 20, 160, 44)); d.shape('nose', P((160, 288), (176, 291), (166, 306)), P((240, 288), (224, 291), (234, 306)))
    d = D('dino_ride', 'ديناصور ونبتة', 'dino and a sprout', K); sauro(d, [(130, 190), (110, 130), (120, 80)], 'happy'); d.shape('friends', leaf(118, 54, 40, 18, -18), leaf(122, 54, 44, 18, 20)); d.line('ground', C((40, 372), (200, 366), (390, 372)))
    d = D('footprint', 'أثر ديناصور', 'dinosaur footprint', K); d.shape('base', soft(U(E(200, 270, 80, 76), leaf(140, 230, 170, 60, -24), leaf(200, 220, 190, 64, 0), leaf(260, 230, 170, 60, 24)), 6))
    d = D('volcano', 'بركان الديناصورات', 'dinosaur volcano', K); d.shape('flame', soft(U(E(200, 80, 34), E(160, 60, 24), E(240, 56, 26), E(200, 40, 28), R(176, 80, 48, 60)), 3)); g = P((40, 350), (150, 130), (250, 130), (360, 350)); d.shape('base', g); d.shape('waves', B((150, 130), (250, 130), (262, 190), (240, 176), (226, 230), (206, 180), (186, 210), (170, 170), (140, 186))); d.line('ground', C((10, 352), (200, 346), (390, 352))); d.shape('leaves', *[leaf(x, 352, 54, 20, a) for x in (60, 336) for a in (-30, 0, 30)])
    d = D('fossil', 'هيكل ديناصور', 'dinosaur skeleton', K); d.shape('head', soft(U(E(94, 130, 54, 40), rnd(P((60, 120), (16, 140), (20, 160), (90, 164)), 6)), 5)); d.shape('eyes', E(100, 120, 13)); d.line('nose', L((22, 150), (80, 148)), *[L((x, 146), (x, 156)) for x in (34, 48, 62)]); d.shape('body', *[E(*p, 12) for p in ((146, 156), (168, 176), (192, 190), (218, 198), (244, 202), (270, 206), (296, 214), (320, 226), (342, 242), (362, 260), (378, 280))]); d.line('pattern', *[C((x, y), (x - 14, y + 34), (x + 2, y + 62)) for x, y in ((192, 202), (218, 210), (244, 214))]); d.shape('legs', *[U(thick(L((x, 230), (x - 14, 290), (x + 4, 340)), 12), E(x - 14, 290, 11), R(x - 22, 336, 36, 13, 6)) for x in (280, 176)])

def robots():
    K = 'robots'
    names = [('آلي مرح', 'jolly robot'), ('آلي مربع', 'square robot'), ('آلي مدور', 'round robot'), ('آلي طباخ', 'chef robot'), ('آلي رسام', 'artist robot'), ('آلي بعجلة واحدة', 'one-wheel robot'), ('آلي طائر', 'flying robot'), ('آلي بستاني', 'gardener robot'), ('آلي عملاق', 'giant robot'), ('آلي صغير', 'tiny robot'), ('آلي موسيقي', 'music robot'), ('آلية بفيونكة', 'robot with a bow'), ('آلي معلم', 'teacher robot'), ('آلي بأربع أذرع', 'four-armed robot'), ('آلي نعسان', 'sleepy robot'), ('آلي بشاشة', 'screen robot'), ('آلي رياضي', 'sporty robot'), ('آلي المحبة', 'love robot')]
    for i, (ar, en) in enumerate(names):
        d = D(f'robot{i + 1}', ar.replace('آلي', 'روبوت', 1).replace('روبوتة', 'روبوتة'), en, K)
        hs = [R(130, 70, 140, 100, 22), R(126, 66, 148, 108, 5), E(200, 118, 78, 64), R(140, 74, 120, 98, 30), soft(P((140, 170), (260, 170), (280, 74), (120, 74)), 8), E(200, 120, 64, 56).union(R(136, 120, 128, 46, 8))][i % 6]
        bs = [R(136, 190, 128, 120, 14), P((130, 190), (270, 190), (250, 312), (150, 312)), E(200, 252, 72, 64), R(150, 190, 100, 126, 40), P((156, 190), (244, 190), (272, 312), (128, 312)), R(122, 190, 156, 104, 24)][(i * 5 + i // 6) % 6]
        # antenna / hat
        if i == 3: d.shape('hat', soft(U(E(170, 44, 26), E(200, 32, 30), E(232, 44, 26), R(156, 44, 88, 34)), 1))
        elif i == 11: d.shape('ribbon', B((200, 56), (156, 30), (156, 82)), B((200, 56), (244, 30), (244, 82)), E(200, 56, 11))
        elif i == 12: d.shape('hat', P((200, 24), (290, 52), (200, 80), (110, 52)), R(196, 16, 8, 8)); d.line('hat', C((290, 52), (296, 70), (290, 92)))
        elif i % 3 == 0: d.line('details', L((200, 76), (200, 40))); d.shape('details', E(200, 32, 12) if i != 17 else heart(200, 30, 18))
        elif i % 3 == 1: d.line('details', L((160, 76), (140, 36)), L((240, 76), (260, 36))); d.shape('details', E(138, 30, 10), E(262, 30, 10))
        else: d.shape('details', *[R(180 + 3 * k, 40 + 12 * k, 40 - 6 * k, 12, 3) for k in (2, 1, 0)], E(200, 28, 13)) if False else d.shape('details', E(200, 72, 30, 26))
        d.shape('ears', R(108, 100, 26, 40, 6), R(266, 100, 26, 40, 6))
        # lower part
        lw = i % 6
        if i == 5: d.shape('legs', P((170, 300), (230, 300), (214, 340), (186, 340))); gear(d, 200, y=346, r=36)
        elif i == 6: d.shape('flame', *[B((x - 13, 330), (x + 13, 330), (x + 14, 350), (x, 384), (x - 14, 350)) for x in (170, 230)]); d.shape('legs', R(152, 300, 36, 36, 5), R(212, 300, 36, 36, 5))
        elif lw in (1, 4): d.shape('legs', R(120, 326, 160, 48, 24)); d.shape('wheels', *[E(x, 350, 14) for x in (146, 182, 218, 254)]); d.shape('legs', R(180, 300, 40, 30))
        else: d.shape('legs', *[R(x, 296, 26, 64, 4) for x in (158, 216)], *[U(E(x, 372, 32, 24).intersection(R(0, 0, 400, 372)), R(x - 32, 368, 64, 7, 2)) for x in (171, 229)])
        # arms
        up = i in (0, 6, 16)
        for f in (0, 1):
            m = (lambda g: M(g)) if f else (lambda g: g)
            a = C((140, 214), (100, 200), (84, 150)) if up or (f == 1 and i in (4, 7, 12, 3)) else C((140, 214), (98, 234), (92, 282))
            d.shape('arms', m(thick(a, 17))); x, y = a.coords[-1]; r = 180 if y < 200 else 0
            d.shape('arms', m(Ro(E(x, y + 6, 20).difference(P((x, y + 6), (x - 14, y + 40), (x + 14, y + 40))), r, (x, y + 6))))
            if i == 13: d.shape('arms', m(thick(C((140, 260), (104, 290), (108, 330)), 14)), m(E(108, 336, 13)))
        d.shape('neck', R(182, 160, 36, 36, 3)); d.shape('body', bs)
        d.shape('head', hs)
        # face
        if i == 15: d.shape('windows', R(144, 86, 112, 72, 8)); d.line('face', L((160, 130), (176, 130), (186, 106), (200, 146), (212, 120), (222, 130), (240, 130)))
        elif i == 14: eye(d, 172, 114, 14, 'shut'); eye(d, 228, 114, 14, 'shut'); d.shape('nose', E(200, 144, 9))
        else:
            k = i % 4
            if k == 0: [d.shape('eyes', E(x, 110, 18)) and eye(d, x, 110, 9) for x in (172, 228)]
            if k == 1: d.shape('eyes', R(156, 94, 32, 30, 4), R(212, 94, 32, 30, 4)); d.solid('eyes', E(174, 110, 7), E(226, 110, 7))
            if k == 2: d.shape('eyes', R(148, 94, 104, 34, 17)); eye(d, 176, 111, 9); eye(d, 224, 111, 9)
            if k == 3: [eye(d, x, 112, 15, 'big') for x in (172, 228)]
            if i % 2: d.shape('nose', R(172, 136, 56, 16, 5)); d.line('nose', *[L((x, 136), (x, 152)) for x in (186, 200, 214)])
            else: smile(d, 200, 142, 16)
        # chest
        c = (200, 240)
        [lambda: d.shape('pattern', heart(*c, 22)), lambda: (d.shape('pattern', R(168, 216, 64, 46, 5)), d.line('pattern', C((174, 246), (190, 226), (206, 250), (226, 228)))), lambda: (d.shape('pattern', E(*c, 26)), d.line('pattern', L(c, (212, 224)))), lambda: d.shape('pattern', *[E(x, y, 8) for x in (180, 200, 220) for y in (228, 252)]), lambda: d.shape('pattern', star(*c, 28, round_=2))][0 if i == 17 else i % 5]()
        if i == 3: d.shape('details', thick(L((314, 176), (330, 90)), 7), E(332, 76, 15, 20))
        if i == 4: d.shape('details', thick(L((306, 170), (330, 90)), 8), leaf(329, 94, 36, 16, 14))
        if i == 7: d.shape('details', thick(L((316, 150), (322, 100)), 6), *ring(5, E(322, 72, 11, 13), 322, 88), E(322, 88, 8))
        if i == 10: d.shape('ears', E(110, 120, 18, 30), E(290, 120, 18, 30)); d.line('details', L((334, 90), (334, 50), (356, 44), (356, 82)), L((50, 80), (50, 44))); d.shape('details', E(326, 92, 9, 7), E(348, 84, 9, 7), E(42, 82, 9, 7))
        if i == 16: d.shape('details', E(200, 252, 0.1) if False else R(60, 124, 280, 9, 4), R(44, 98, 20, 62, 6), R(336, 98, 20, 62, 6)); 

def shapes():
    K = 'shapes'
    def s(id, ar, en, *g, face=None):
        d = D(id, ar, en, K); d.shape('base', *g)
        if face: kawaii(d, *face)
        return d
    s('sq', 'مربع', 'square', R(60, 60, 280, 280)); s('circle', 'دائرة', 'circle', E(200, 200, 150)); s('tri', 'مثلث', 'triangle', P((200, 60), (350, 330), (50, 330))); s('rect', 'مستطيل', 'rectangle', R(40, 110, 320, 180)); s('oval', 'شكل بيضوي', 'oval', E(200, 200, 170, 110)); s('rhomb', 'معيّن', 'rhombus', P((200, 40), (320, 200), (200, 360), (80, 200)))
    for n, ar, en in ((5, 'خماسي', 'pentagon'), (6, 'سداسي', 'hexagon'), (8, 'ثماني', 'octagon')): s(f'poly{n}', f'شكل {ar}', en, ngon(200, 205, 160, n, -90 + (180 / n if n == 8 else 0)))
    s('heart', 'قلب', 'heart', heart(200, 200, 160)); s('trapez', 'شبه منحرف', 'trapezium', P((120, 110), (280, 110), (360, 290), (40, 290))); s('paral', 'متوازي أضلاع', 'parallelogram', P((120, 110), (370, 110), (280, 290), (30, 290))); s('half', 'نصف دائرة', 'semicircle', E(200, 270, 160).intersection(R(0, 0, 400, 270))); s('arrow', 'سهم', 'arrow', P((40, 160), (220, 160), (220, 90), (360, 200), (220, 310), (220, 240), (40, 240))); s('plus', 'علامة زائد', 'plus sign', U(R(150, 50, 100, 300), R(50, 150, 300, 100))); s('dropshape', 'قطرة', 'drop', drop(200, 350, 120, 300))
    s('sq_happy', 'مربع مبتسم', 'happy square', R(70, 70, 260, 260, 26), face=(200, 190, 2)); s('tri_happy', 'مثلث مبتسم', 'happy triangle', rnd(P((200, 50), (360, 330), (40, 330)), 22), face=(200, 240, 1.8)); s('circle_happy', 'دائرة مبتسمة', 'happy circle', E(200, 200, 150), face=(200, 190, 2.1)); s('heart_happy', 'قلب سعيد', 'happy heart', heart(200, 200, 160), face=(200, 170, 2))
    d = s('cube', 'مكعب', 'cube', P((60, 130), (240, 130), (240, 320), (60, 320)), P((60, 130), (130, 70), (310, 70), (240, 130)), P((240, 130), (310, 70), (310, 260), (240, 320)))
    d = D('cylinder', 'أسطوانة', 'cylinder', K); d.shape('base', U(R(90, 100, 220, 210), E(200, 310, 110, 40), E(200, 100, 110, 40))); d.shape('base', E(200, 100, 110, 40))
    d = D('cone', 'مخروط', 'cone', K); d.shape('base', U(P((200, 40), (320, 310), (80, 310)), E(200, 310, 120, 42))); d.line('details', arc(200, 310, 120, 180, 360, 42)) if False else None
    d = D('pyramid', 'هرم', 'pyramid', K); d.shape('base', P((200, 50), (360, 290), (230, 350), (40, 290))); d.line('base', L((200, 50), (230, 350)))
    d = D('sphere', 'كرة مجسمة', 'sphere', K); d.shape('base', E(200, 200, 150)); d.line('pattern', arc(200, 200, 150, 0, 180, 46), arc(200, 200, 46, 90, 270, 150))
    d = D('spiral', 'حلزون', 'spiral', K); d.line('base', LineString([pol(200, 200, i * .82, i * 6) for i in range(200)]))
    d = D('nested_sq', 'مربعات متداخلة', 'nested squares', K); [d.line('base', Ro(R(200 - r, 200 - r, 2 * r, 2 * r), a, (200, 200)).boundary) for r, a in ((160, 0), (113, 45), (80, 0), (56, 45), (40, 0))]
    d = D('shapes_house', 'بيت من الأشكال', 'house of shapes', K); d.shape('walls', R(100, 180, 200, 170)); d.shape('roof', P((80, 180), (200, 60), (320, 180))); d.shape('door', R(170, 260, 60, 90)); d.shape('windows', E(130, 226, 20), E(270, 226, 20)); d.shape('center', E(200, 136, 22))
    d = D('shapes_train', 'قطار من الأشكال', 'train of shapes', K); d.shape('body', R(30, 150, 110, 130), R(160, 200, 90, 80), R(270, 200, 90, 80)); d.shape('roof', P((20, 150), (150, 150), (85, 90))); d.shape('windows', R(60, 176, 50, 46), E(205, 236, 20), P((315, 214), (340, 260), (290, 260))); d.shape('wheels', *[E(x, 296, 24) for x in (60, 112, 182, 230, 292, 340)])
    d = D('shapes_fish', 'سمكة من الأشكال', 'fish of shapes', K); d.shape('tail', P((270, 200), (370, 120), (370, 280))); d.shape('body', E(180, 200, 130, 90)); d.shape('fins', P((150, 118), (220, 118), (200, 60)), P((160, 280), (220, 276), (200, 330))); d.shape('eyes', E(110, 180, 16)); d.solid('eyes', E(108, 182, 7)); d.shape('pattern', R(170, 170, 26, 26), R(210, 210, 26, 26), R(170, 220, 26, 26))

def ornaments():
    K = 'ornaments'
    def sq2(cx, cy, r): return U(ngon(cx, cy, r, 4, -45), ngon(cx, cy, r, 4, 0))
    def o(id, ar, en): return D(id, ar, en, K)
    d = o('khatam', 'نجمة ثمانية', 'eight-point star'); d.shape('stars', sq2(200, 200, 170))
    d = o('khatam_line', 'نجمة ثمانية متشابكة', 'interlaced eight-point star'); d.line('stars', ngon(200, 200, 170, 4, -45).boundary, ngon(200, 200, 170, 4, 0).boundary); d.shape('center', E(200, 200, 60)); d.shape('center', sq2(200, 200, 40))
    for n, ar, en in ((8, 'ثمانية', 'eight'), (10, 'عشرية', 'ten'), (12, 'اثنا عشرية', 'twelve'), (16, 'ستة عشرية', 'sixteen')):
        d = o(f'rosette{n}', f'وردة هندسية {ar}', f'{en}-fold rosette'); d.line('rings', E(200, 200, 178).boundary)
        ri, ro_ = 62, 170
        for i in range(n):
            a = i * 360 / n - 90; h = 180 / n
            d.shape('petals', P(pol(200, 200, ri, a), pol(200, 200, ri + 34, a + h * .82), pol(200, 200, 138, a + h * .82), pol(200, 200, ro_, a), pol(200, 200, 138, a - h * .82), pol(200, 200, ri + 34, a - h * .82)))
        d.shape('stars', star(200, 200, ri, n, .62, -90 + 0)); d.shape('center', E(200, 200, 20))
    for n, k, ar, en in ((8, .5, 'شمسة بسيطة', 'simple shamsa'), (12, .6, 'شمسة مشعة', 'radiant shamsa')):
        d = o(f'shamsa{n}', ar, en); d.shape('petals', *[drop(200, 200, 28 if n == 8 else 22, 176) if False else Ro(drop(200, 110, 32 if n == 8 else 22, 84), i * 360 / n, (200, 200)) for i in range(n)]); d.shape('rings', E(200, 200, 100)); d.shape('stars', star(200, 200, 88, n, k)); d.shape('center', E(200, 200, 26))
    d = o('flower6', 'زهرة الدوائر', 'flower of circles'); [d.line('petals', E(*pol(200, 200, 88, a), 88).boundary) for a in range(0, 360, 60)]; d.line('rings', E(200, 200, 88).boundary, E(200, 200, 176).boundary)
    d = o('tiles_star', 'بلاط النجوم', 'star tiles'); c = R(30, 30, 340, 340); d.line('stars', *[sq2(30 + i * 113.3, 30 + j * 113.3, 56.6).boundary for i in range(4) for j in range(4)], clip=c); d.line('base', c.boundary)
    d = o('tiles_hex', 'بلاط سداسي', 'hexagon tiles'); c = R(30, 30, 340, 340); d.line('pattern', *[ngon(30 + i * 84.9 + (j % 2) * 42.4, 40 + j * 73.5, 49, 6).boundary for i in range(6) for j in range(6)], *[ngon(30 + i * 84.9 + (j % 2) * 42.4, 40 + j * 73.5, 24, 6, 0).boundary for i in range(6) for j in range(6)], clip=c); d.line('base', c.boundary)
    d = o('tiles_fish', 'بلاط الحراشف', 'scale tiles'); c = R(30, 30, 340, 340); 
    for j in range(8): d.shape('pattern', *[E(30 + i * 85 + (j % 2) * 42.5, 385 - j * 45, 42.5) for i in range(6)]) if False else d.line('pattern', *[arc(30 + i * 85 + (j % 2) * 42.5, 72 + j * 42.5, 42.5, 180, 360).intersection(c) for i in range(-1, 6)], *[arc(30 + i * 85 + (j % 2) * 42.5, 72 + j * 42.5, 22, 180, 360).intersection(c) for i in range(-1, 6)])
    d.line('base', c.boundary)
    d = o('mihrab', 'محراب', 'mihrab niche'); arch = lambda w, t, b: Polygon([(200 - w, b), (200 - w, t + w * 1.0)] + [(200 - w + w * (i / 20), t + w * (1 - math.sin(math.pi / 2 * i / 20) ** .8) * 1.0) for i in range(21)] + [(200 + w * (i / 20), t + w * (1 - math.cos(math.pi / 2 * i / 20) ** .8)) for i in range(21)] + [(200 + w, b)]).buffer(0); d.shape('base', R(50, 30, 300, 340, 4)); d.shape('door', arch(116, 60, 370), arch(94, 96, 370)); d.line('details', L((200, 96), (200, 160))); d.shape('details', B((176, 168), (224, 168), (234, 210), (200, 236), (166, 210)), E(200, 164, 14, 7)); d.shape('stars', sq2(82, 64, 20), sq2(318, 64, 20)); d.line('pattern', *[C((106, y), (140, y - 14), (170, y), (200, y - 14), (230, y), (260, y - 14), (294, y)) for y in (300, 330)])
    d = o('arch', 'قوس أندلسي', 'Andalusian arch'); d.shape('base', R(40, 30, 320, 340, 3)); a = U(E(200, 160, 100), R(120, 200, 160, 171)); d.shape('door', a); d.line('door', U(E(200, 160, 78), R(140, 200, 120, 171)).boundary); d.line('pattern', *[L(pol(200, 160, 78, t), pol(200, 160, 100, t)) for t in range(-210, 31, 20)]); d.shape('walls', R(100, 214, 42, 18, 3), R(258, 214, 42, 18, 3)); d.shape('stars', sq2(78, 68, 24), sq2(322, 68, 24))
    def scroll(d, x, y, k, f=1, rot=0):
        with d.at(x, y, k, rot, f < 0): d.line('stem', LineString([pol(0, 0, 6 + i * .62, i * 7) for i in range(80)])); d.shape('leaves', leaf(*pol(0, 0, 52, 540 - 180), 38, 18, -60), leaf(*pol(0, 0, 40, 60), 36, 17, 150), leaf(*pol(0, 0, 44, -70), 36, 17, 20))
    d = o('arabesque', 'توريق متناظر', 'arabesque scrolls'); d.shape('leaves', leaf(200, 250, 190, 76)); d.line('leaves', leaf(200, 236, 150, 44).boundary); scroll(d, 110, 200, 1.35); scroll(d, 290, 200, 1.35, -1); scroll(d, 130, 330, .8); scroll(d, 270, 330, .8, -1); d.shape('center', E(200, 270, 18))
    d = o('medallion', 'ميدالية مزخرفة', 'ornamental medallion'); p = Polygon([pol(200, 200, 150 + 16 * abs(math.cos(math.radians(a * 4))), a) for a in range(0, 360, 2)]); d.shape('base', p); d.line('base', p.buffer(-14).boundary); d.shape('petals', *ring(8, leaf(200, 150, 82, 40), 200, 200)); d.shape('center', sq2(200, 200, 48)); d.line('center', E(200, 200, 22).boundary); d.shape('details', leaf(200, 40, 34, 24), Ro(leaf(200, 40, 34, 24), 180, (200, 200)))
    d = o('almond', 'زخرفة لوزية', 'almond medallion'); g = E(75, 200, 200).intersection(E(325, 200, 200)); d.shape('base', g, S(g, .86, o=(200, 200))); d.shape('petals', *[leaf(200, 200, 100, 44, a) for a in (0, 180)], *[leaf(200, 200, 54, 28, a) for a in (45, 90, 135, 225, 270, 315)]); d.shape('center', E(200, 200, 16)); d.line('details', E(200, 90, 9).boundary, E(200, 310, 9).boundary)
    d = o('corner', 'زاوية مزخرفة', 'corner ornament'); d.line('base', L((40, 370), (40, 40), (370, 40)), L((62, 370), (62, 62), (370, 62))); scroll(d, 130, 130, 1.1, 1); scroll(d, 250, 104, .7, 1, 20); scroll(d, 104, 250, .7, -1, 70); d.shape('leaves', leaf(170, 170, 100, 40, 135)); d.shape('center', E(170, 170, 12))
    d = o('border', 'شريط زخرفي', 'ornamental border'); 
    for y in (60, 260): d.line('base', L((20, y), (380, y)), L((20, y + 80), (380, y + 80))); d.shape('stars', *[sq2(65 + i * 90, y + 40, 30) for i in range(4)]); d.shape('details', *[ngon(110 + i * 90, y + 40, 11, 4) for i in range(3)]); d.shape('center', *[E(65 + i * 90, y + 40, 11) for i in range(4)])
    d.line('waves', C(*[(20 + i * 30, 200 + (14 if i % 2 else -14)) for i in range(13)]), C(*[(20 + i * 30, 200 - (14 if i % 2 else -14)) for i in range(13)]))
    d = o('dome_pattern', 'قبة مزخرفة', 'patterned dome'); g = onion(200, 320, 280, 250); d.line('details', L((200, 72), (200, 48))); d.shape('details', moon(200, 32, 15)); d.shape('dome', g); d.line('pattern', *[C((200, 72), (200 + a, 200), (200 + a * .84, 320)) for a in (-90, -45, 0, 45, 90)], *[C((40, y), (200, y + 20), (360, y)) for y in (170, 220, 270)], clip=g); d.shape('base', R(66, 318, 268, 40, 4)); d.shape('stars', *[star(96 + i * 42, 338, 14, 8, .55) for i in range(6)])
    d = o('tulip_ornament', 'زخرفة الزنبق', 'tulip ornament'); d.shape('stem', thick(L((200, 200), (200, 370)), 9)); d.shape('leaves', leaf(200, 350, 120, 40, 50), leaf(200, 350, 120, 40, -50)); d.shape('petals', B((200, 220), (120, 200), (90, 100), (70, 70), (130, 90), (170, 150)), B((200, 220), (280, 200), (310, 100), (330, 70), (270, 90), (230, 150)), leaf(200, 230, 180, 84)); d.shape('center', leaf(200, 200, 110, 40)); d.shape('details', E(150, 262, 9), E(250, 262, 9))
    d = o('star_circle', 'نجمة داخل دائرة', 'star in a circle'); d.shape('rings', E(200, 200, 170)); d.line('rings', E(200, 200, 152).boundary); d.shape('stars', star(200, 200, 152, 8, .7)); d.shape('stars', star(200, 200, 92, 8, .7, -67.5)); d.shape('center', E(200, 200, 34))
    d = o('star12', 'نجمة اثنا عشرية', 'twelve-point star'); [d.line('stars', ngon(200, 200, 172, 4, a).boundary) for a in (0, 30, 60)]; d.shape('center', E(200, 200, 70)); d.shape('center', star(200, 200, 58, 12, .6))
    d = o('lattice', 'مشربية', 'lattice screen'); c = R(50, 30, 300, 340, 4); d.line('pattern', *[L((50 + i * 50, 30), (50 + i * 50, 370)) for i in range(1, 6)], *[L((50, 30 + j * 48.6), (350, 30 + j * 48.6)) for j in range(1, 7)]); d.shape('center', *[E(50 + i * 50, 30 + j * 48.6, 12) for i in range(1, 6) for j in range(1, 7)]); d.line('base', c.boundary, R(36, 16, 328, 368, 6).boundary)
    d = o('knot', 'عقدة زخرفية', 'ornamental knot'); 
    for a in (0, 90, 180, 270): d.line('rings', *[Ro(E(200, 130, 66, r).boundary, a, (200, 200)) for r in (94,)], *[Ro(E(200, 130, 46, 74).boundary, a, (200, 200))])
    d.shape('center', ngon(200, 200, 26, 4))
    d = o('vine', 'غصن مزخرف', 'decorative vine'); c = C((40, 260), (100, 160), (170, 230), (230, 160), (300, 230), (360, 130)); d.shape('stem', thick(c, 7)); d.shape('leaves', *[leaf(x, y, 60, 28, a) for x, y, a in ((86, 182, -30), (100, 160, 40), (170, 230, 150), (150, 210, -140), (230, 160, 0), (214, 172, -60), (300, 230, 170), (280, 214, -120), (340, 170, 60), (352, 146, -20))]); d.shape('petals', *ring(6, E(40, 286, 10, 14), 40, 268)); d.shape('center', E(40, 268, 9))

def occasions():
    K = 'occasions'
    def o(id, ar, en): return D(id, ar, en, K)
    def candle(d, x, y, h=44): d.shape('details', R(x - 7, y - h, 14, h + 4, 2)); d.line('details', L((x - 7, y - h * .3), (x + 7, y - h * .55)), L((x - 7, y - h * .65), (x + 7, y - h * .9))); d.shape('flame', drop(x, y - h - 3, 8, 24))
    d = o('cake', 'كعكة عيد ميلاد', 'birthday cake'); [candle(d, x, 170) for x in (140, 200, 260)]
    for x, y, w, h in ((100, 168, 200, 80), (60, 244, 280, 100)): g = R(x, y, w, h, 10); d.shape('base', g); d.line('pattern', C(*[(x + i * w / 10, y + (34 if i % 2 else 16)) for i in range(11)]), clip=g)
    d.shape('ground', R(36, 342, 328, 20, 8)); d.shape('details', *[E(90 + i * 44, 314, 8) for i in range(6)])
    d = o('cupcake', 'كب كيك', 'cupcake'); candle(d, 200, 100, 40); d.shape('head', soft(U(E(200, 120, 50, 34), E(200, 166, 90, 40), E(200, 206, 126, 38)), 2)); g = rnd(P((90, 226), (310, 226), (276, 370), (124, 370)), 6); d.shape('base', g); d.line('pattern', *[L((90 + i * 31, 226), (124 + i * 21.7, 370)) for i in range(1, 7)]); d.shape('details', heart(150, 184, 10), star(250, 170, 11), E(200, 206, 8), E(170, 130, 6))
    d = o('gift', 'هدية', 'gift box'); d.shape('ribbon', B((200, 130), (130, 60), (90, 100), (130, 136)), B((200, 130), (270, 60), (310, 100), (270, 136))); d.shape('base', R(70, 180, 260, 180, 6)); d.shape('roof', R(54, 130, 292, 56, 8)); d.shape('ribbon', R(178, 130, 44, 230)); d.shape('ribbon', E(200, 128, 17)); d.shape('pattern', *[star(x, y, 14) for x, y in ((120, 230), (280, 230), (110, 310), (290, 310))])
    d = o('balloons', 'بالونات', 'balloons'); d.line('details', C((120, 180), (150, 270), (200, 380)), C((200, 150), (204, 260), (200, 380)), C((284, 190), (250, 280), (200, 380))); 
    for x, y in ((120, 110), (284, 120), (200, 80)): d.shape('base', U(E(x, y, 58, 68), P((x - 9, y + 78), (x + 9, y + 78), (x, y + 64)))); d.line('details', arc(x, y, 42, 200, 260, 50))
    kawaii(d, 200, 80, 1.2)
    def lantern(d, v=0):
        d.shape('rings', E(200, 40, 20)); d.line('rings', E(200, 40, 12).boundary); d.shape('dome', onion(200, 130, 120, 76) if v == 0 else P((130, 130), (270, 130), (220, 66), (180, 66))); d.shape('roof', R(126, 126, 148, 20, 5)); g = P((140, 146), (260, 146), (286, 220), (260, 300), (140, 300), (114, 220)) if v == 0 else B((140, 146), (260, 146), (300, 220), (260, 300), (140, 300), (100, 220)); d.shape('body', g)
        d.line('pattern', L((172, 146), (160, 220), (172, 300)), L((228, 146), (240, 220), (228, 300))) if v == 0 else d.line('pattern', C((172, 146), (156, 220), (172, 300)), C((228, 146), (244, 220), (228, 300)), clip=g); d.shape('flame', drop(200, 256, 17, 60)); d.shape('details', R(186, 256, 28, 44, 3)) if v == 0 else d.shape('stars', star(200, 280, 12)); d.shape('base', R(126, 300, 148, 20, 5), rnd(P((140, 320), (260, 320), (286, 360), (114, 360)), 4))
    lantern(o('lantern', 'فانوس رمضان', 'Ramadan lantern')); d = o('lantern2', 'فانوس مضيء', 'glowing lantern'); lantern(d, 1); d.line('rays', *[L(pol(200, 220, 130, a), pol(200, 220, 160, a)) for a in (-20, 0, 20, 160, 180, 200)])
    d = o('hilal', 'هلال ونجوم رمضان', 'Ramadan crescent'); d.shape('base', moon(190, 230, 140)); d.line('details', L((250, 20), (250, 116)), L((310, 20), (310, 170)), L((120, 20), (120, 60))); d.shape('stars', star(250, 146, 32, round_=2), star(310, 194, 26, round_=2), star(120, 76, 18, round_=1)); d.line('pattern', *[E(*pol(190, 230, 122, a), 6).boundary for a in range(60, 260, 25)])
    d = o('eid_cookies', 'كليجة العيد', 'Eid kleicha cookies'); 
    for x, y in ((130, 130), (270, 130), (200, 210)): d.shape('base', E(x, y, 62, 56)); d.line('pattern', LineString([pol(x, y, 6 + i * .45, i * 9) for i in range(90)]))
    d.shape('ground', B((40, 250), (360, 250), (320, 320), (200, 336), (80, 320))); d.line('ground', C((52, 270), (200, 296), (348, 270)))
    d = o('dallah', 'دلة القهوة', 'Arabic coffee pot'); d.line('details', L((190, 90), (190, 66))); d.shape('details', E(190, 56, 11)); d.shape('handle', thick(C((250, 140), (330, 130), (330, 230), (270, 290)), 18)); d.shape('beak', B((150, 160), (90, 130), (40, 96), (60, 140), (110, 196), (150, 210))); d.shape('body', B((150, 140), (236, 140), (226, 200), (280, 280), (250, 350), (130, 350), (100, 280), (156, 200))); d.shape('roof', B((140, 144), (150, 110), (190, 88), (232, 110), (244, 144))); d.line('pattern', C((116, 260), (190, 276), (264, 260)), C((108, 290), (190, 308), (272, 290))); d.shape('base', R(118, 344, 144, 18, 6))
    d = o('tea', 'استكان شاي', 'Iraqi tea glass'); d.line('clouds', C((170, 100), (156, 70), (180, 50), (166, 20)), C((220, 100), (206, 70), (230, 50), (216, 20))); g = B((130, 120), (270, 120), (246, 200), (270, 270), (236, 320), (164, 320), (130, 270), (154, 200)); d.shape('body', g); d.line('pattern', C((136, 160), (200, 174), (264, 160)), clip=g); d.shape('base', B((70, 320), (330, 320), (290, 356), (110, 356))); d.line('handle', thick(L((300, 310), (360, 270)), 6).boundary); d.shape('details', R(84, 296, 26, 24, 3), R(94, 276, 24, 22, 3)); 
    d = o('eid_sheep', 'خروف العيد', 'Eid sheep'); d.put(byid('sheep_stand')); d.shape('ribbon', B((104, 214), (76, 200), (78, 236)), B((104, 214), (134, 200), (132, 236)), E(104, 214, 9))
    d = o('graduation', 'قبعة التخرج', 'graduation cap'); d.shape('base', B((110, 190), (290, 190), (290, 270), (200, 300), (110, 270))); d.shape('hat', P((200, 80), (380, 160), (200, 240), (20, 160))); d.line('ribbon', C((200, 160), (300, 180), (320, 280))); d.shape('ribbon', E(200, 160, 9, 6), P((310, 276), (332, 276), (340, 340), (304, 340)))
    d = o('medal', 'ميدالية الفوز', 'winner medal'); d.shape('ribbon', P((110, 20), (170, 20), (230, 160), (180, 190)), P((290, 20), (230, 20), (170, 160), (220, 190))); d.shape('base', E(200, 270, 104)); d.line('base', E(200, 270, 84).boundary); d.shape('stars', star(200, 272, 60, round_=4))
    d = o('trophy', 'كأس البطولة', 'trophy'); d.shape('handle', thick(arc(110, 130, 50, 60, 300), 14), M(thick(arc(110, 130, 50, 60, 300), 14))); d.shape('body', B((110, 60), (290, 60), (284, 150), (230, 230), (170, 230), (116, 150)).union(R(106, 50, 188, 24, 8))); d.shape('neck', P((186, 226), (214, 226), (226, 300), (174, 300))); d.shape('base', R(140, 296, 120, 26, 5), R(116, 322, 168, 40, 6)); d.shape('stars', star(200, 142, 42, round_=3))
    d = o('party_hat', 'قبعة الحفلة', 'party hat'); g = rnd(P((200, 50), (320, 330), (80, 330)), 6); d.shape('hat', g); d.line('pattern', *[L((0, y + 40), (400, y - 40)) for y in (130, 190, 250, 310)], clip=g); d.shape('details', soft(U(*[E(*pol(200, 50, 20, a), 13) for a in range(0, 360, 45)], E(200, 50, 20)), 1), *[E(90 + i * 36.6, 334, 20) for i in range(7)])
    d = o('bunting', 'زينة الحفلة', 'party bunting'); d.line('handle', C((10, 60), (200, 130), (390, 60)), C((10, 220), (200, 290), (390, 220))); 
    for dy in (0, 160): d.shape('base', *[P((x, y + dy), (x + 48, y2 + dy), ((x * 2 + 48) / 2, (y + y2) / 2 + 62 + dy)) for x, y, y2 in ((30, 71, 92), (98, 99, 116), (176, 128, 128), (254, 116, 99), (322, 92, 71))])
    d.shape('stars', star(54, 94, 9), star(200, 146, 10), star(346, 94, 9))
    d = o('fireworks', 'ألعاب نارية', 'fireworks'); 
    for x, y, r, n in ((130, 130, 96, 12), (290, 110, 66, 10), (270, 280, 84, 12)): d.line('rays', *[L(pol(x, y, r * .3, a), pol(x, y, r * .8, a)) for a in range(0, 360, 360 // n)]); d.shape('stars', *[E(*pol(x, y, r * .94, a), 5) for a in range(0, 360, 360 // n)], star(x, y, r * .2))
    d.line('tail', C((130, 240), (120, 310), (140, 380)))
    d = o('card', 'بطاقة إلى أمي', 'card for mum'); d.shape('base', P((200, 60), (350, 40), (350, 340), (200, 360)), P((200, 60), (50, 40), (50, 340), (200, 360))); d.shape('details', heart(276, 160, 48)); d.shape('petals', *ring(6, E(124, 126, 14, 20), 124, 152)); d.shape('center', E(124, 152, 13)); d.shape('stem', thick(L((124, 192), (126, 290)), 6)); d.shape('leaves', leaf(126, 270, 40, 18, 60), leaf(126, 280, 40, 18, -60)); d.line('details', L((230, 260), (324, 250)), L((230, 290), (324, 280)))
    d = o('envelope', 'ظرف رسالة', 'envelope'); d.shape('base', R(40, 100, 320, 210, 10)); d.line('base', L((46, 306), (160, 200)), L((354, 306), (240, 200)), L((44, 104), (200, 236), (356, 104))); d.shape('details', heart(200, 226, 28))
    d = o('school_bag', 'حقيبة العودة إلى المدرسة', 'school bag'); d.shape('handle', thick(arc(200, 80, 40, 180, 360, 50), 12)); d.shape('arms', R(60, 180, 40, 130, 14), R(300, 180, 40, 130, 14)); d.shape('body', R(88, 76, 224, 290, 50)); d.shape('roof', U(R(88, 76, 224, 80, 46), R(88, 120, 224, 60, 24))); d.shape('details', R(112, 220, 176, 116, 16), R(186, 164, 28, 36, 5)); d.shape('stars', star(200, 280, 34, round_=3)); d.line('details', L((112, 244), (288, 244)))
    d = o('snowman', 'رجل الثلج', 'snowman'); d.shape('arms', thick(L((110, 220), (40, 170)), 8), thick(L((290, 220), (360, 170)), 8)); d.shape('body', E(200, 300, 100, 84)); d.shape('body', E(200, 200, 72, 64)); d.shape('head', E(200, 110, 56, 52)); d.shape('hat', R(150, 54, 100, 14, 5), R(166, 4, 68, 52, 4)); eye(d, 180, 100, 6); eye(d, 220, 100, 6); d.shape('nose', P((200, 108), (200, 122), (160, 120))); d.line('nose', arc(204, 118, 24, 40, 140)); d.shape('clothes', B((146, 144), (200, 164), (254, 144), (260, 164), (200, 184), (140, 164)), R(224, 164, 24, 66, 5)); d.solid('details', *[E(200, y, 5) for y in (206, 234, 276, 306)])
    d = o('kaaba', 'الكعبة المشرفة', 'the Kaaba'); d.shape('walls', P((70, 120), (240, 140), (240, 350), (70, 316)), P((240, 140), (340, 112), (340, 310), (240, 350))); d.shape('roof', P((70, 120), (180, 96), (340, 112), (240, 140))); d.line('pattern', L((70, 166), (240, 190), (340, 158)), L((70, 188), (240, 214), (340, 180)), *[P((x, 184 + (x - 86) * .14 - 6), (x + 7, 177 + (x - 86) * .14), (x + 14, 184 + (x - 86) * .14 - 4), (x + 7, 190 + (x - 86) * .14)).boundary for x in range(86, 226, 24)]); d.shape('door', P((180, 236), (220, 242), (220, 316), (180, 308))); d.shape('base', P((60, 316), (240, 352), (350, 310), (350, 322), (240, 368), (60, 330)))

def characters():
    K = 'characters'
    def ch(d, cy=190, legs=True, arms='wave', y=None, w=100):
        y = y or cy + w
        if legs: 
            for f in (-1, 1): d.line('legs', L((200 + f * 30, y - 6), (200 + f * 32, y + 44))); d.shape('legs', E(200 + f * 42, y + 50, 24, 13))
        a = {'wave': ((-1, -60), (1, 40)), 'up': ((-1, -60), (1, -60)), 'down': ((-1, 40), (1, 40))}[arms]
        for f, dy in a: d.line('arms', C((200 + f * (w - 6), cy + 14), (200 + f * (w + 28), cy + 14 + dy * .3), (200 + f * (w + 44), cy + dy))); d.shape('arms', E(200 + f * (w + 46), cy + dy - 6 * (1 if dy < 0 else -1), 12))
    def c(id, ar, en): return D(id, ar, en, K)
    girl(c('dima', 'ديمة', 'Dima'), hair='tails', dress='short', arms='wave', hold='pencil', crown='bow', pattern='pocket', eyes='lash')
    girl(c('dima_star', 'ديمة ونجمتها', 'Dima and her star'), hair='tails', dress='short', arms='wave', hold='wand', crown='bow', pattern='dots', eyes='lash')
    girl(c('sama', 'سما محبة الكتب', 'Sama the book lover'), hair='bun', dress='line', arms='hip', hold='book', pattern='dots')
    girl(c('noor', 'نور صديقة الزهور', 'Noor the flower friend'), hair='curly', dress='bell', arms='wave', hold='flower', pattern='hearts')
    girl(c('zainab', 'زينب الرحالة', 'Zainab the traveller'), hair='hijab', dress='line', arms='wave', hold='pencil', pattern='stars')
    d = c('qalamo', 'قلموش', 'Qalamosh the pencil'); ch(d, 200, True, 'wave', 312, 54); d.shape('body', R(146, 120, 108, 200, 8)); d.shape('hat', P((146, 124), (254, 124), (200, 20))); d.solid('hat', P((186, 47), (214, 47), (200, 20))); d.shape('base', R(142, 280, 116, 36, 10)); d.line('pattern', L((172, 124), (172, 166)), L((228, 124), (228, 166))); kawaii(d, 200, 200, 1.4, open_=True)
    d = c('mimha', 'ممحاة المساعدة', 'Eraser the helper'); ch(d, 200, w=92, y=290); d.shape('body', R(104, 120, 192, 170, 36)); d.shape('clothes', R(100, 226, 200, 66, 8)); kawaii(d, 200, 176, 1.6)
    d = c('najma', 'نجومة', 'Little Star'); ch(d, 190, True, 'down', 290, 74); d.shape('body', soft(star(200, 190, 140, 5, .58), 14)); kawaii(d, 200, 184, 1.6, open_=True); d.shape('ribbon', B((200, 74), (172, 56), (172, 92)), B((200, 74), (228, 56), (228, 92)), E(200, 74, 8))
    d = c('ghayma', 'غيومة', 'Little Cloud'); ch(d, 190, True, 'up', 246, 120); d.shape('body', cloud(200, 190, 270)); kawaii(d, 200, 186, 1.8); d.shape('crown', rnd(P((170, 110), (164, 70), (184, 88), (200, 60), (216, 88), (236, 70), (230, 110)), 2))
    d = c('qatra', 'قطورة الماء', 'Droplet'); ch(d, 230, True, 'wave', 320, 78); d.shape('body', drop(200, 326, 100, 270)); kawaii(d, 200, 232, 1.6); d.line('details', arc(200, 230, 78, 150, 200, 80))
    d = c('warda', 'وردونة', 'Little Flower'); d.shape('stem', thick(L((200, 230), (200, 370)), 12)); d.shape('leaves', leaf(200, 350, 90, 40, 60), leaf(200, 350, 90, 40, -60)); d.shape('petals', *ring(8, E(200, 72, 36, 46), 200, 160)); d.shape('center', E(200, 160, 66)); kawaii(d, 200, 156, 1.4, open_=True)
    d = c('bubble', 'فقوعة', 'Bubbles'); ch(d, 190, w=106); d.shape('body', E(200, 190, 112)); kawaii(d, 200, 190, 1.9, 'happy'); d.line('details', arc(200, 190, 90, 200, 250)); d.line('waves', E(330, 60, 18).boundary, E(60, 80, 13).boundary, E(364, 110, 9).boundary)
    d = c('cookie', 'كوكي', 'Cookie'); ch(d, 190, w=106); d.shape('body', E(200, 190, 116).difference(U(E(300, 100, 34), E(270, 72, 20)))); d.shape('pattern', *[ngon(x, y, 12, 5, a) for x, y, a in ((130, 120, 0), (190, 100, 40), (120, 240, 80), (270, 250, 20), (200, 276, 60))]); kawaii(d, 196, 184, 1.7)
    d = c('icecream', 'بوظة الضاحكة', 'Giggly ice cream'); g = P((110, 210), (290, 210), (200, 390)); d.shape('base', g); d.line('pattern', *[L((60 + i * 40, 210), (160 + i * 40, 390)) for i in range(5)], *[L((340 - i * 40, 210), (240 - i * 40, 390)) for i in range(5)], clip=g); d.shape('head', soft(U(E(200, 140, 98, 88), *[E(112 + i * 35, 206, 21) for i in range(6)]), 1)); kawaii(d, 200, 140, 1.7, open_=True); d.shape('fruits', E(200, 40, 18)); d.line('fruits', C((200, 24), (206, 10), (222, 4)))
    d = c('book', 'كتوبي', 'Booky'); ch(d, 200, w=92, y=300); d.shape('body', R(110, 100, 184, 206, 12)); d.shape('body', R(104, 94, 176, 206, 10)); d.line('details', L((128, 94), (128, 300))); d.shape('ribbon', P((234, 94), (258, 94), (258, 146), (246, 134), (234, 146))); kawaii(d, 204, 200, 1.6)
    d = c('lamp', 'لمبة الأفكار', 'Idea bulb'); d.line('rays', *[L(pol(200, 160, 146, a), pol(200, 160, 176, a)) for a in range(-180, 1, 30)]); d.shape('base', R(160, 270, 80, 60, 8), R(176, 328, 48, 18, 8)); d.line('base', L((160, 290), (240, 290)), L((160, 310), (240, 310))); d.shape('body', soft(U(E(200, 160, 116), R(160, 230, 80, 44)), 12)); kawaii(d, 200, 160, 1.8, open_=True)
    d = c('shoe', 'حذاء رياضي مرح', 'Jolly sneaker'); d.shape('body', B((80, 130), (160, 130), (210, 200), (300, 226), (356, 260), (350, 300), (70, 300), (66, 200))); d.shape('base', R(56, 286, 306, 34, 16)); d.line('ribbon', L((160, 170), (196, 146)), L((180, 196), (218, 172)), L((206, 216), (244, 194))); kawaii(d, 146, 240, 1.2); d.shape('stars', star(286, 256, 16))
    d = c('monster', 'وحش المرح', 'Fun monster'); d.shape('horns', B((130, 100), (100, 40), (124, 36), (160, 80)), M(B((130, 100), (100, 40), (124, 36), (160, 80)))); ch(d, 210, True, 'up', 316, 104); d.shape('body', soft(U(B((200, 70), (290, 110), (310, 220), (300, 320), (100, 320), (90, 220), (110, 110)), *[P((x - 20, 310), (x + 20, 310), (x, 344)) for x in (120, 160, 200, 240, 280)]), 2)); eye(d, 200, 160, 40, 'big'); smile(d, 200, 226, 40, open_=True); d.shape('nose', P((176, 236), (196, 238), (186, 254)), P((224, 236), (204, 238), (214, 254)))
    d = c('monster2', 'وحش فروي', 'Furry monster'); f = Polygon([pol(200, 210, 150 if i % 2 else 124, i * 7.5) for i in range(48)]); d.line('ears', C((160, 90), (140, 40), (120, 30)), C((240, 90), (260, 40), (280, 30))); d.shape('ears', E(116, 28, 12), E(284, 28, 12)); d.shape('body', rnd(f, 2)); eye(d, 156, 186, 28, 'big'); eye(d, 244, 186, 28, 'big'); smile(d, 200, 236, 30, open_=True); d.shape('legs', E(150, 360, 36, 16), E(250, 360, 36, 16))
    d = c('ghosty', 'شبوح اللطيف', 'Friendly ghosty'); d.shape('body', soft(U(E(200, 160, 116, 120), R(84, 160, 232, 150), *[E(113 + i * 58, 312, 29) for i in range(4)]), 2)); d.shape('arms', E(74, 220, 26, 18, -30), E(326, 220, 26, 18, 30)); kawaii(d, 200, 160, 2, open_=True)
    d = c('superstar', 'البطل الصغير', 'Little hero'); d.shape('clothes', B((150, 200), (250, 200), (330, 350), (200, 330), (70, 350))); d.shape('legs', R(162, 290, 28, 74, 7), R(210, 290, 28, 74, 7), E(170, 370, 30, 13), E(230, 370, 30, 13)); d.shape('arms', thick(C((160, 220), (120, 200), (100, 150)), 24), E(98, 140, 17), thick(C((240, 220), (280, 240), (252, 280)), 24)); d.shape('body', rnd(P((156, 200), (244, 200), (240, 306), (160, 306)), 8)); d.shape('stars', star(200, 246, 26, round_=2)); d.shape('head', E(200, 124, 66, 66)); d.shape('hair', B((134, 110), (150, 50), (200, 40), (256, 56), (266, 110), (236, 84), (210, 96), (180, 76), (156, 104))); d.shape('eyes', R(144, 112, 112, 34, 17)); eye(d, 174, 129, 9); eye(d, 226, 129, 9); smile(d, 200, 162, 13)
    d = c('kitten_artist', 'القطة الفنانة', 'Artist kitty'); d.put(byid('cat_sit')); d.shape('hat', soft(U(E(196, 48, 64, 24, -8), E(190, 28, 8, 12)), 2)); d.shape('details', B((60, 260), (110, 230), (140, 270), (110, 320), (60, 310)), E(84, 262, 7), E(110, 262, 7), E(86, 290, 7))

def letters():
    from fontTools.ttLib import TTFont
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    f = TTFont('../../assets/fonts/Tajawal-ExtraBold.ttf'); gs, cm = f.getGlyphSet(), f.getBestCmap()
    def glyph(ch):
        pen = DecomposingRecordingPen(gs); gs[cm[ord(ch)]].draw(pen); rings, cur = [], []
        for op, a in pen.value:
            if op == 'moveTo': cur = [a[0]]
            elif op == 'lineTo': cur.append(a[0])
            elif op == 'curveTo':
                p0, (p1, p2, p3) = cur[-1], a
                cur += [tuple((1 - t) ** 3 * p0[k] + 3 * (1 - t) ** 2 * t * p1[k] + 3 * (1 - t) * t * t * p2[k] + t ** 3 * p3[k] for k in (0, 1)) for t in [i / 14 for i in range(1, 15)]]
            elif op == 'qCurveTo':
                pts = list(a); p0 = cur[-1]
                for i in range(len(pts) - 1):
                    c = pts[i]; e = pts[-1] if i == len(pts) - 2 else ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)
                    cur += [tuple((1 - t) ** 2 * p0[k] + 2 * (1 - t) * t * c[k] + t * t * e[k] for k in (0, 1)) for t in [i / 10 for i in range(1, 11)]]; p0 = e
            elif op in ('closePath', 'endPath') and len(cur) > 2: rings.append(cur)
        g = Polygon()
        for r in sorted((Polygon(r).buffer(0) for r in rings), key=lambda p: -p.area): g = g.symmetric_difference(r) if g.contains(r.representative_point()) else g.union(r)
        g = A.scale(g, 1, -1, origin=(0, 0)); return soft(g, 6)
    def fit(g, x, y, w, h):
        b = g.bounds; k = min(w / (b[2] - b[0]), h / (b[3] - b[1])); return T(S(T(g, -(b[0] + b[2]) / 2, -(b[1] + b[3]) / 2), k), x, y)
    def lab(d, step, g):
        for p in getattr(g, 'geoms', [g]): d.shape(step, p)
    AR = [('ا', 'ألف', 'rabbit_face', 'أرنب'), ('ب', 'باء', 'duck', 'بطة'), ('ت', 'تاء', 'apple', 'تفاحة'), ('ث', 'ثاء', 'fox_face', 'ثعلب'), ('ج', 'جيم', 'camel_stand', 'جمل'), ('ح', 'حاء', 'horse_face', 'حصان'), ('خ', 'خاء', 'sheep_stand', 'خروف'), ('د', 'دال', 'bear_face', 'دب'), ('ذ', 'ذال', 'corn', 'ذرة'), ('ر', 'راء', 'pomegranate', 'رمانة'), ('ز', 'زاي', 'giraffe_face', 'زرافة'), ('س', 'سين', 'fish1', 'سمكة'), ('ش', 'شين', 'sun_tri', 'شمس'), ('ص', 'صاد', 'rocket', 'صاروخ'), ('ض', 'ضاد', 'frog', 'ضفدع'), ('ط', 'طاء', 'plane_front', 'طائرة'), ('ظ', 'ظاء', 'envelope', 'ظرف'), ('ع', 'عين', 'grapes', 'عنب'), ('غ', 'غين', 'deer_face', 'غزال'), ('ف', 'فاء', 'butterfly1', 'فراشة'), ('ق', 'قاف', 'cat_face', 'قطة'), ('ك', 'كاف', 'ball', 'كرة'), ('ل', 'لام', 'lemon', 'ليمونة'), ('م', 'ميم', 'umbrella', 'مظلة'), ('ن', 'نون', 'star_happy', 'نجمة'), ('ه', 'هاء', 'moon', 'هلال'), ('و', 'واو', 'rose', 'وردة'), ('ي', 'ياء', 'pumpkin', 'يقطينة')]
    EN = dict(A='apple', B='ball', C='cat_face', D='dog_face', E='elephant_sit', F='fish1', G='giraffe_face', H='house1', I='igloo', J='jellyfish', K='kite', L='lion_face', M='moon', N='nest', O='octopus', P='penguin', Q='princess_long', R='rabbit_face', S='sun_tri', T='tree', U='umbrella', V='vase', W='whale', X='xylophone', Y='yoyo', Z='zebra_stand')
    enw = dict(E='elephant', F='fish', G='giraffe', H='house', L='lion', P='penguin', Q='queen', R='rabbit', S='sun', Y='yo-yo', Z='zebra', C='cat', D='dog')
    for i, (c, n, p, w) in enumerate(AR): d = D(f'ar{i + 1:02}', f'حرف {"الألف" if c == "ا" else "ال" + n} ({c if c != "ا" else "أ"})', f'Arabic letter {n and c}', 'arabic'); lab(d, 'letter', fit(glyph('أ' if c == 'ا' else c), 200, 200, 320, 340))
    def scaled(o):
        t = D('', '', '', '', keep=False); r = o.render(); t.ops = [('l' if k == 'l' else 'f', st, g) for st, k, g in r]; return t
    def pair(d, ch, p, rtl=False):
        "letter first in reading order, picture after it"
        lab(d, 'letter', fit(glyph(ch), 290 if rtl else 110, 200, 190, 270))
        with d.at(98 if rtl else 302, 200, .46):
            with d.at(-200, -200): d.put(scaled(byid(p)), 'picture')
    for i, (c, n, p, w) in enumerate(AR): d = D(f'arw{i + 1:02}', f'{"أ" if c == "ا" else c} — {w}', f'{c} is for {byid(p).en}', 'arabic'); pair(d, 'أ' if c == 'ا' else c, p, True)
    for c, p in EN.items(): d = D(f'en_{c}', f'الحرف {c}', f'letter {c}', 'english'); lab(d, 'letter', fit(glyph(c), 200, 200, 320, 340))
    for c, p in EN.items(): d = D(f'enw_{c}', f'{c} مع صورة {byid(p).ar}', f'{c} is for {enw.get(c, byid(p).en)}', 'english'); pair(d, c, p)
    NM = ['صفر', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية', 'تسعة']
    for i in range(10): d = D(f'num_ar{i}', f'رقم {NM[i]} ({"٠١٢٣٤٥٦٧٨٩"[i]})', f'Arabic numeral {i}', 'numbers'); lab(d, 'number', fit(glyph('٠١٢٣٤٥٦٧٨٩'[i]), 200, 200, 300 if i else 150, 340))
    for i in range(10): d = D(f'num_en{i}', f'رقم {NM[i]} ({i})', f'number {i}', 'numbers'); lab(d, 'number', fit(glyph(str(i)), 200, 200, 300, 340))
    items = ['sun_tri', 'duck', 'apple', 'star_happy', 'simple_flower', 'fish1', 'strawberry', 'heart_happy', 'butterfly1']
    for i in range(1, 10):
        o = byid(items[i - 1]); d = D(f'count{i}', f'نعدّ إلى {NM[i]}', f'count to {i}', 'numbers'); lab(d, 'number', fit(glyph('٠١٢٣٤٥٦٧٨٩'[i]), 320, 200, 130, 230)); s = scaled(o); cols = 1 if i < 2 else 2 if i < 5 else 3; rows = -(-i // cols); k = min(230 / cols, 380 / rows) / 400 * .94
        for j in range(i):
            with d.at(130 + (j % cols - (cols - 1) / 2) * 230 / cols, 200 + (j // cols - (rows - 1) / 2) * min(230 / cols, 380 / rows), k):
                with d.at(-200, -200): d.put(s, 'picture')

def coloring():
    K = 'coloring'
    def solidify(id):
        "re-place a finished drawing as a unit that hides what is behind it"
        return byid(id)
    def scene(id, ar, en, bg, *items):
        d = D(id, ar, en, K); bg(d)
        for it in items:
            i, x, y, k = it[:4]; st = it[4] if len(it) > 4 else 'friends'
            with d.at(x, y, k, 0, len(it) > 5 and it[5]):
                with d.at(-200, -200): d.put(byid(i), st)
        return d
    fr = R(6, 6, 388, 388, 14)
    def hills(d): d.line('base', fr.boundary); d.line('ground', C((6, 270), (100, 230), (200, 262), (300, 226), (394, 262)), clip=fr)
    def sea(d): d.line('base', fr.boundary); d.shape('ground', B((6, 350), (120, 330), (260, 344), (394, 326), (394, 394), (6, 394)).intersection(fr)); d.line('waves', E(330, 60, 9).boundary, E(350, 90, 6).boundary, E(50, 200, 8).boundary, E(66, 170, 5).boundary)
    def night(d): d.line('base', fr.boundary); d.line('ground', C((6, 330), (130, 306), (270, 326), (394, 300)), clip=fr); d.shape('stars', *[star(x, y, r) for x, y, r in ((60, 60, 12), (150, 40, 9), (250, 70, 11), (110, 120, 8), (350, 150, 10))])
    def desert(d): d.line('base', fr.boundary); d.line('ground', C((6, 280), (120, 240), (230, 290), (394, 250)), C((120, 330), (240, 310), (394, 340)), clip=fr)
    def plain(d): d.line('base', fr.boundary)
    scene('c_garden', 'حديقة الفراشات', 'butterfly garden', hills, ('sun_tri', 70, 70, .28, 'rays'), ('butterfly1', 270, 100, .34, 'wings'), ('butterfly_heart', 160, 170, .24, 'wings'), ('daisy', 80, 300, .42, 'petals'), ('tulip', 180, 306, .4, 'petals'), ('simple_flower', 290, 300, .44, 'petals'), ('ladybug', 350, 350, .16))
    scene('c_farm', 'يوم في المزرعة', 'a day at the farm', hills, ('sun_cloud', 80, 76, .3, 'rays'), ('barn', 290, 170, .5, 'walls'), ('cow_stand', 110, 270, .5), ('hen', 230, 330, .24), ('chick', 300, 346, .16), ('sheep_stand', 340, 310, .28))
    scene('c_sea', 'عالم البحر', 'under the sea', sea, ('octopus', 110, 130, .46), ('fish1', 290, 110, .3), ('clownfish', 270, 210, .3), ('turtle', 120, 276, .36), ('coral', 320, 310, .4, 'leaves'), ('starfish', 190, 360, .13))
    scene('c_space', 'رحلة إلى الفضاء', 'a trip to space', lambda d: (plain(d), d.shape('stars', *[star(x, y, r) for x, y, r in ((40, 50, 10), (200, 40, 12), (360, 220, 11), (40, 230, 9), (230, 350, 11), (180, 210, 8))])), ('rocket_happy', 120, 130, .5), ('saturn', 300, 100, .42, 'rings'), ('astronaut', 290, 280, .46), ('ufo', 100, 320, .34))
    scene('c_dino', 'وادي الديناصورات', 'dinosaur valley', hills, ('volcano', 300, 150, .5, 'base'), ('sun_line', 60, 60, .26, 'rays'), ('bronto', 130, 240, .58), ('trex_baby', 290, 310, .32), ('dino_egg', 60, 350, .16))
    scene('c_castle', 'أميرة أمام القلعة', 'princess at the castle', hills, ('castle2', 270, 150, .62, 'tower'), ('princess_long', 100, 260, .6), ('unicorn', 290, 310, .36), ('sun_cloud', 60, 60, .24, 'rays'))
    scene('c_iraq', 'نخيل ومضيف', 'palms and the mudhif', lambda d: (plain(d), d.line('waves', *[C((20, y), (80, y - 8), (140, y), (200, y - 8), (260, y), (320, y - 8), (380, y)) for y in (340, 362)])), ('sun_tri', 320, 70, .3, 'rays'), ('palm', 80, 180, .7, 'trunk'), ('mudhif', 240, 220, .66, 'walls'), ('duck', 110, 344, .2), ('palm', 354, 220, .5, 'trunk'))
    scene('c_baghdad', 'بغداد الجميلة', 'beautiful Baghdad', lambda d: (plain(d), d.line('waves', *[C((20, y), (80, y - 8), (140, y), (200, y - 8), (260, y), (320, y - 8), (380, y)) for y in (330, 354)])), ('mosque', 120, 210, .52, 'dome'), ('iraqi_house', 290, 220, .46, 'walls'), ('sun_cloud', 320, 70, .28, 'rays'), ('dove', 200, 70, .22, 'wings'), ('paper_boat', 220, 340, .2))
    scene('c_ramadan', 'ليلة رمضان', 'Ramadan night', night, ('moon', 320, 80, .28, 'rings'), ('mosque_small', 270, 220, .5, 'dome'), ('lantern', 90, 220, .52, 'flame'), ('dallah', 190, 340, .22), ('dates', 330, 350, .14, 'fruits'))
    scene('c_eid', 'فرحة العيد', 'Eid joy', plain, ('balloons', 80, 130, .5, 'details'), ('gift', 310, 310, .36, 'ribbon'), ('eid_sheep', 280, 160, .5), ('eid_cookies', 100, 320, .4, 'base'), ('star_happy', 200, 50, .16, 'stars'))
    scene('c_birthday', 'حفلة عيد الميلاد', 'birthday party', plain, ('bunting', 200, 120, .94, 'ribbon') if False else ('balloons', 70, 130, .42, 'details'), ('cake', 200, 250, .56, 'base'), ('teddy', 330, 270, .34), ('gift', 70, 320, .28, 'ribbon'), ('party_hat', 320, 100, .3, 'hat'), ('cupcake', 200, 70, .22, 'details'))
    scene('c_forest', 'أصدقاء الغابة', 'forest friends', hills, ('tree', 70, 170, .6, 'trunk'), ('pine', 340, 170, .5, 'trunk'), ('bear_sit', 190, 250, .48), ('fox_sit', 300, 300, .36), ('mushroom', 80, 340, .18, 'details'), ('owl', 210, 80, .2))
    scene('c_safari', 'رحلة سفاري', 'safari', desert, ('sun_line', 60, 60, .26, 'rays'), ('giraffe_stand', 290, 150, .64), ('elephant_stand', 120, 240, .54), ('lion_sit', 290, 310, .34), ('cactus', 60, 340, .2, 'leaves'))
    scene('c_road', 'شارع المدينة', 'city street', lambda d: (plain(d), d.line('ground', L((6, 270), (394, 270)), L((6, 370), (394, 370)), *[L((20 + i * 62, 344), (54 + i * 62, 344)) for i in range(6)])), ('city', 200, 160, .6, 'walls'), ('bus', 110, 270, .46), ('car', 300, 300, .4), ('cloud', 60, 50, .2, 'clouds'))
    scene('c_sky', 'مهرجان السماء', 'sky festival', plain, ('balloon', 110, 130, .56), ('kite', 290, 110, .42), ('plane_front', 280, 280, .48), ('cloud', 90, 320, .34, 'clouds'), ('sparrow', 190, 230, .18))
    scene('c_toys', 'صندوق الألعاب', 'toy box', plain, ('teddy', 110, 150, .54), ('robot1', 290, 140, .5), ('ball', 80, 330, .22), ('blocks', 200, 320, .3), ('train', 320, 320, .32))
    scene('c_robots', 'مدينة الروبوتات', 'robot town', plain, ('robot3', 90, 150, .5), ('robot12', 300, 150, .5), ('robot6', 200, 270, .5), ('robot10', 80, 320, .3), ('robot4', 330, 320, .3))
    scene('c_fruits', 'سوق الفواكه', 'fruit market', plain, ('fruit_basket', 200, 250, .62, 'base'), ('watermelon', 90, 80, .3, 'fruits'), ('pineapple', 310, 90, .36, 'leaves'), ('strawberry', 70, 330, .24, 'fruits'), ('pear', 336, 330, .24, 'fruits'), ('banana', 200, 70, .26, 'fruits'))
    scene('c_pets', 'أصدقائي الأليفون', 'my pets', plain, ('cat_sit', 110, 140, .52), ('dog_sit', 280, 140, .52), ('rabbit_sit', 90, 310, .36), ('hamster_sit', 210, 320, .3), ('fishbowl', 320, 320, .32))
    scene('c_school', 'صباح المدرسة', 'school morning', lambda d: (plain(d), d.line('ground', C((6, 250), (200, 240), (394, 250)))), ('school', 200, 150, .7, 'walls'), ('sun_tri', 50, 50, .2, 'rays'), ('dima', 100, 300, .42), ('school_bag', 200, 330, .24, 'details'), ('bus', 310, 310, .36, 'wheels'))
    scene('c_beach', 'على شاطئ البحر', 'at the beach', lambda d: (plain(d), d.line('waves', L((6, 180), (394, 180)), *[C((20, y), (80, y - 8), (140, y), (200, y - 8), (260, y), (320, y - 8), (380, y)) for y in (206, 230)])), ('sun_glasses', 70, 70, .3, 'rays'), ('sailboat', 280, 130, .42), ('sand_castle', 120, 300, .46, 'tower'), ('bucket', 250, 330, .24, 'details'), ('crab', 340, 330, .24))
    m = D('c_mandala', 'ماندالا الزهور', 'flower mandala', K); m.shape('rings', E(200, 200, 186)); m.shape('petals', *ring(12, E(200, 52, 30, 34), 200, 200), *ring(12, leaf(200, 110, 70, 38), 200, 200, 15)); m.shape('rings', E(200, 200, 98)); m.shape('petals', *ring(8, drop(200, 176, 18, 70), 200, 200)); m.shape('center', E(200, 200, 34)); m.shape('center', star(200, 200, 26, 8, .6)); m.line('details', *[E(*pol(200, 200, 172, a + 15), 6).boundary for a in range(0, 360, 30)])
    m = D('c_mandala2', 'ماندالا النجوم', 'star mandala', K); m.shape('rings', E(200, 200, 186)); m.shape('stars', star(200, 200, 186, 16, .8), star(200, 200, 140, 12, .75), star(200, 200, 96, 8, .7)); m.shape('petals', *ring(8, leaf(200, 190, 56, 26), 200, 200)); m.shape('center', E(200, 200, 18)); m.line('details', *[E(*pol(200, 200, 120, a + 15), 7).boundary for a in range(0, 360, 30)])

def build():
    space(); dinos(); robots(); shapes(); ornaments(); occasions(); characters(); letters(); coloring()
