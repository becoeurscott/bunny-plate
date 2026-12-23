# Part two of make.py, which runs this file with all its colors, shapes and props.
# One animation for each action in LIBRARY.md that the first set doesn't show.

ONS, ONSD, ONF, ONR = "B0609C", "8E4680", "FBF1F8", "DDAFD6"
GAR, GARD, GARL = "F5E7E0", "C9A9A6", "FDF6EF"
SKIN, SKIND = "EDBB95", "D49A70"
DOUGH, DOUGHD, DOUGHL = "F4DBAE", "DDB87E", "FCEFD2"
POT, POTD = "C99A62", "A87B45"
CUC, CUCD, CUCF = "5BA862", "3D7F47", "E4F3C9"
SOAP, GLASS, OIL, STOCK = "EAF6FE", "DCEBF7", "F4C64A", "D99A3E"
PAPER, PAPERD = "FAFBFD", "D5DBE4"

# ---------- helpers ----------
def R(d, x=0, y=0, k=1.0, fx=1):
    """Path text written around 0,0, placed at x,y. k scales it, fx=-1 mirrors it."""
    return re.sub(r"(-?\d+\.?\d*),(-?\d+\.?\d*)", lambda m: f"{x + float(m[1]) * k * fx:.1f},{y + float(m[2]) * k:.1f}", d)
def rp(d, x, y, c, k=1.0, fx=1, o=100): return path(R(d, x, y, k, fx), c, o)
def rl(d, x, y, c, w, k=1.0, fx=1, o=100): return line(R(d, x, y, k, fx), c, w * k, o)
def life(a=.06, b=.94): return lambda u: bump(u, 0, a, b, 1)
def drops(s, x, y0, y1, n=8, wide=30, colors=(GREEND, GREEN), r=4, on=None, seedv=1, loops=1):
    """Small bits falling from one place, spreading out."""
    for i in range(n):
        o, dx = (i + math.sin(i * 78.233) * .4) / n % 1, (math.sin(i * 12.9898 + seedv) * 43758.5453 % 1 * 2 - 1) * wide
        c = colors[i % len(colors)]
        s.add(el(0, 0, r, r * .8, c) if r > 2.6 else el(0, 0, r, r, c), (0, 0), move=lambda u, o=o, dx=dx: (x + dx * (.35 + .65 * ph(u, o, loops)), y0 + (y1 - y0) * ph(u, o, loops) ** 1.5),
              op=lambda u, o=o: bump(ph(u, o, loops), .02, .1, .88, .97) * (on(u) if on else 1))
def stream(s, x, y0, y1, w, c, a=0, b=1, fade=.06):
    """A pour that starts at a and stops at b. Always on with the defaults."""
    if a == 0 and b == 1:
        s.add(rr(x - w / 2, y0, w, y1 - y0, w / 2, c), (x, y0), scale=lambda u: (1 + .1 * wave(u, 3), 1)); return
    s.add(rr(x - w / 2, y0, w, y1 - y0, w / 2, c), (x, y0), scale=lambda u: (1 + .08 * wave(u, 4), max(.02, seg(u, a, a + .1))), op=lambda u: bump(u, a, a + .02, b - fade, b))
def tap(s, y1=158, w=18):
    s.add(rr(200 - w / 2, 62, w, y1 - 62, 8, WATER), (200, 62), scale=lambda u: (1 + .12 * wave(u, 3), 1))
    s.add(rr(200 - w / 5, 62, w / 4, y1 - 66, 3, "C5E4FA"), (200, 62), move=lambda u: (1.5 * wave(u, 2), 0))
    s.add([line("M352,34 L236,34 C208,34 200,44 200,62", STEELD, 25), line("M352,31 L236,31 C212,31 203,40 201,54", STEEL, 14), rr(284, 6, 38, 14, 7, STEELD), rr(297, 14, 12, 18, 4, STEELD)])
def splash(s, y=158, x=200, wide=44):
    for i in range(6):
        d = (i - 2.5) / 2.5
        s.add(el(x, y, 5, 5, WATER), (x, y), move=lambda u, d=d, i=i: (d * wide * ph(u, i * .27, 2), -46 * ph(u, i * .27, 2) * (1 - ph(u, i * .27, 2)) * (1.6 - abs(d))), op=lambda u, i=i: bump(ph(u, i * .27, 2), .02, .12, .7, .95))
def colander_back(s, k=None):
    s.add([line("M88,170 C58,164 58,192 90,190", STEELD, 11), line("M312,170 C342,164 342,192 310,190", STEELD, 11), el(200, 166, 116, 28, STEELL), el(200, 168, 104, 22, STEELD)], move=k)
def colander_front(s, k=None):
    s.add([path(arc(84, 316, 166, 28) + " C314,236 268,276 200,276 C132,276 86,236 84,166Z", STEEL), path("M292,184 C308,178 316,172 316,166 C314,236 268,276 200,276 C256,264 288,228 292,184Z", STEELD), line(arc(84, 316, 166, 28), STEELL, 7)] +
          [el(x, y, 5.5, 5.5, "7E8896") for x, y in ((124, 208), (150, 214), (176, 218), (202, 219), (228, 217), (254, 212), (142, 234), (168, 240), (194, 242), (220, 240), (246, 233), (182, 260), (212, 259))], move=k)
def dripping(s):
    for i, x in enumerate((150, 184, 216, 250)):
        y = 280 - abs(x - 200) * .25
        s.add(rp("M0,-12 C9,2 10,6 10,9 C10,22 -10,22 -10,9 C-10,6 -9,2 0,-12Z", x, y, WATER, .85), (x, y), move=lambda u, i=i, y=y: (0, (330 - y) * ph(u, i * .29, 2) ** 1.6), op=lambda u, i=i: bump(ph(u, i * .29, 2), .04, .16, .84, .95))
    s.add([el(200, 340, 92, 11, WATER), el(180, 337, 38, 4, "C5E4FA")], (200, 340), scale=lambda u: (1 + .04 * wave(u, 2), 1))

def knife_side(x=0, y=0, k=1.0, blade=STEEL):
    """Tip to the left at x,y, cutting edge down, handle to the right."""
    return [rp("M0,0 C40,-26 90,-44 150,-48 L172,-48 L172,2 C110,4 50,4 0,0Z", x, y, blade, k), rp("M12,-2 C60,2 120,2 172,-2 L172,3 C110,5 50,5 0,0Z", x, y, STEELL, k),
            rp("M166,-50 L262,-50 C278,-50 280,-22 262,-20 L180,-20 C170,-20 166,-26 166,-34Z", x, y, PAN, k), el(x + 192 * k, y - 35 * k, 4.5 * k, 4.5 * k, STEELD), el(x + 232 * k, y - 35 * k, 4.5 * k, 4.5 * k, STEELD)]
KNIFE = [path("M186,112 L216,112 L216,268 C200,264 188,244 186,214 Z", STEEL), path("M206,112 L216,112 L216,268 C212,266 208,262 206,258Z", STEELL), rr(183, 46, 36, 72, 14, PAN), el(201, 66, 5, 5, STEELD), el(201, 88, 5, 5, STEELD)]
def fist(x, y, k=1.0, fx=1, c=SKIN, d=SKIND, arm=True):
    """A hand seen from the side, coming in from the upper right (fx=1) or left."""
    return ([rl("M14,-16 L84,-108", x, y, c, 38, k, fx), rl("M70,-89 L94,-121", x, y, LAV, 50, k, fx), rl("M66,-84 L68,-86", x, y, LAVL, 50, k, fx)] if arm else []) + [rp("M-38,-8 C-38,-34 -8,-42 18,-34 C40,-26 40,8 24,18 C4,28 -38,20 -38,-8Z", x, y, c, k, fx), rl("M-26,2 L-10,2", x, y, d, 4, k, fx), rl("M-28,-10 L-10,-10", x, y, d, 4, k, fx), rl("M4,-22 C-10,-22 -16,-16 -12,-8", x, y, d, 4, k, fx)]
def palm(x, y, k=1.0, fx=1, c=SKIN, d=SKIND):
    """An open hand, fingers up, thumb to the right."""
    return [rl("M0,70 L0,24", x, y, c, 46, k, fx), rl("M26,18 L50,-8", x, y, c, 20, k, fx)] + [rl(f"M{a},0 L{b},{t}", x, y, c, 18, k, fx) for a, b, t in ((-24, -32, -44), (-8, -10, -58), (9, 11, -56), (25, 31, -40))] + \
           [rr(x - 34 * k, y - 14 * k, 68 * k, 58 * k, 22 * k, c), rl("M-16,20 C-6,12 8,12 18,20", x, y, d, 4, k, fx)]
def spark(s, spots, c=YEL, n=1):
    for i, (x, y) in enumerate(spots):
        s.add(rp("M0,-16 Q3,-3 16,0 Q3,3 0,16 Q-3,3 -16,0 Q-3,-3 0,-16Z", x, y, c), (x, y), scale=lambda u, i=i: .25 + .85 * (.5 + .5 * wave(u, n, i * .33)), rot=lambda u, i=i: 20 * wave(u, n, i * .33))
def board_top(s):
    s.add([rr(34, 76, 332, 268, 30, WOODD), rr(34, 68, 332, 268, 30, WOOD), rr(174, 82, 52, 14, 7, WOODD), line("M60,312 L150,312", WOODL, 5), line("M172,312 L204,312", WOODL, 5)])

# whole foods
def onion_w(x, y, k=1.0):
    return [rl("M-8,44 L-14,56", x, y, WOODL, 4, k), rl("M0,46 L0,58", x, y, WOODL, 4, k), rl("M8,44 L14,56", x, y, WOODL, 4, k),
            rp("M0,-74 C6,-50 54,-42 54,2 C54,36 24,48 0,48 C-24,48 -54,36 -54,2 C-54,-42 -6,-50 0,-74Z", x, y, ONS, k), rp("M0,-74 C6,-50 54,-42 54,2 C54,36 24,48 0,48 C30,36 40,-20 0,-74Z", x, y, ONSD, k, o=55),
            rl("M-6,-48 C-32,-22 -32,18 -12,42", x, y, "CE8ABD", 4, k), rl("M2,-48 C6,-20 6,18 2,44", x, y, "CE8ABD", 4, k)]
def onion_face(x, y, k=1.0):
    return [el(x, y, 52 * k, 48 * k, ONS), el(x, y, 47 * k, 43 * k, ONF)] + sum([[el(x, y, a * k, a * .92 * k, ONR), el(x, y, (a - 3.6) * k, (a - 3.6) * .92 * k, ONF)] for a in (37, 25, 13)], [])
def star(x, y, k=1.0):
    return [rp("M0,-4 C10,-20 24,-18 34,-10 C24,-4 18,2 20,12 C10,8 4,4 0,8 C-4,4 -10,8 -20,12 C-18,2 -24,-4 -34,-10 C-24,-18 -10,-20 0,-4Z", x, y, GREEN, k), rl("M0,-2 C2,-12 6,-18 12,-24", x, y, GREEND, 7, k)]
def tomato(x, y, k=1.0, top=True):
    return [rp("M0,-40 C36,-52 58,-26 56,4 C54,34 28,46 0,46 C-28,46 -54,34 -56,4 C-58,-26 -36,-52 0,-40Z", x, y, RED, k), rp("M56,4 C54,34 28,46 0,46 C-16,46 -30,42 -40,34 C-4,42 36,26 46,-26 C54,-18 57,-8 56,4Z", x, y, REDD, k, o=70),
            rl("M-40,-6 C-40,-20 -32,-28 -22,-30", x, y, "F59A86", 7, k)] + (star(x, y - 38 * k, k) if top else [])
def tomato_face(x, y, k=1.0):
    return [el(x, y, 50 * k, 48 * k, REDD), el(x, y, 45 * k, 43 * k, "F2806A")] + \
           sum([[el(x + 25 * k * math.cos(a), y + 24 * k * math.sin(a), 11 * k, 11 * k, "D9482F"), el(x + 27 * k * math.cos(a), y + 26 * k * math.sin(a), 3.5 * k, 3.5 * k, "FBDD9A"), el(x + 20 * k * math.cos(a + .3), y + 20 * k * math.sin(a + .3), 3 * k, 3 * k, "FBDD9A")] for a in (-1.57, -.31, .94, 2.2, 3.46)], [])
def clove(x, y, k=1.0, c=GAR, d=GARD):
    return [rp("M0,-38 C8,-22 26,-8 24,16 C22,34 -20,36 -24,18 C-28,-4 -8,-20 0,-38Z", x, y, d, k), rp("M-1,-32 C4,-18 18,-6 17,14 C15,28 -16,30 -19,15 C-22,-4 -8,-16 -1,-32Z", x, y, c, k), rl("M-10,-2 C-13,6 -12,12 -9,17", x, y, WHITE, 4, k)]
def garlic(x, y, k=1.0):
    return [rp("M-8,-70 C-4,-48 -14,-42 -34,-28 C-64,-8 -58,40 -22,44 L22,44 C58,40 64,-8 34,-28 C14,-42 6,-48 8,-70Z", x, y, GAR, k), rp("M8,-70 C6,-48 14,-42 34,-28 C64,-8 58,40 22,44 L8,44 C34,28 32,-14 8,-34 C0,-44 2,-56 8,-70Z", x, y, GARD, k),
            rl("M-4,-44 C-30,-18 -32,18 -18,40", x, y, "D3B4C8", 4, k), rl("M0,-44 C2,-14 2,18 0,40", x, y, "D3B4C8", 4, k), rl("M-10,46 L10,46", x, y, WOODL, 5, k)]
def potato(x, y, k=1.0, POT=POT, POTD=POTD): return [rp("M-58,4 C-60,-30 -26,-42 4,-38 C40,-36 62,-20 58,8 C54,36 20,42 -10,38 C-40,38 -56,26 -58,4Z", x, y, POT, k), rp("M58,8 C54,36 20,42 -10,38 C-32,38 -46,32 -54,20 C-20,30 30,26 54,-12 C58,-6 59,0 58,8Z", x, y, POTD, k, o=70), el(x - 20 * k, y - 10 * k, 5 * k, 3 * k, POTD), el(x + 14 * k, y - 16 * k, 5 * k, 3 * k, POTD), el(x + 4 * k, y + 8 * k, 5 * k, 3 * k, POTD)]
def mushroom(x, y, k=1.0): return [rp("M-14,0 L14,0 C16,20 20,36 14,40 L-14,40 C-20,36 -16,20 -14,0Z", x, y, "F1E4D3", k), rp("M-48,4 C-48,-30 -22,-44 0,-44 C22,-44 48,-30 48,4 C40,14 -40,14 -48,4Z", x, y, "C9A27E", k), rl("M-30,-14 C-24,-26 -12,-32 0,-32", x, y, "E3C6A8", 6, k)]
def bellpepper(x, y, k=1.0, c=RED, d=REDD): return [rl("M0,-34 C0,-46 4,-52 12,-54", x, y, GREEND, 10, k), rp("M-6,-32 C-26,-44 -48,-34 -48,-6 C-48,28 -34,46 -18,44 C-10,42 -6,40 0,44 C6,40 10,42 18,44 C34,46 48,28 48,-6 C48,-34 26,-44 6,-32Z", x, y, c, k), rl("M-14,-20 C-22,0 -20,22 -12,34", x, y, d, 5, k), rl("M14,-20 C22,0 20,22 12,34", x, y, d, 5, k), rl("M-36,-10 C-36,0 -34,8 -32,14", x, y, "F59A86" if c == RED else WHITE, 6, k), rp("M-16,-32 C-10,-40 10,-40 16,-32 C10,-26 -10,-26 -16,-32Z", x, y, GREEN, k)]
def lemon_w(x, y, k=1.0): return [rp("M-44,14 C-30,-34 30,-34 44,14 C30,22 -30,22 -44,14Z", x, y, YELD, k), rp("M-38,10 C-26,-24 26,-24 38,10 C26,16 -26,16 -38,10Z", x, y, "FFF6CF", k), rp("M-32,8 C-22,-18 -4,-20 -3,-18 L-3,12 C-14,12 -26,11 -32,8Z", x, y, YEL, k), rp("M32,8 C22,-18 4,-20 3,-18 L3,12 C14,12 26,11 32,8Z", x, y, YEL, k)]
def prawn(x, y, k=1.0): return [rp("M-52,20 C-60,-24 -22,-54 18,-44 C50,-36 60,-6 46,18 L26,8 C32,-8 26,-18 10,-20 C-10,-22 -22,-8 -18,14Z", x, y, "F59A7B", k), rp("M-52,20 L-74,30 L-66,12 L-78,0 L-50,4Z", x, y, "E3714F", k)] + [rl(d, x, y, "FBC7B2", 4, k) for d in ("M-46,-4 L-20,2", "M-32,-32 L-14,-12", "M4,-44 L4,-22", "M36,-32 L22,-12")] + [el(x + 38 * k, y - 4 * k, 4 * k, 4 * k, PAN), rl("M44,14 C60,20 68,30 66,42", x, y, "E3714F", 3.5, k), rl("M36,14 C48,26 52,36 48,46", x, y, "E3714F", 3.5, k)]
def steak(x, y, k=1.0, c="D9675A", d="B84A42"): return [rp("M-66,6 C-70,-22 -34,-34 0,-30 C40,-34 74,-20 66,8 C60,30 24,30 -4,26 C-36,34 -62,28 -66,6Z", x, y, d, k), rp("M-62,0 C-64,-24 -32,-34 0,-30 C38,-34 68,-20 62,2 C56,20 22,18 -4,16 C-34,24 -58,20 -62,0Z", x, y, c, k), rl("M-40,-6 C-22,-16 -8,-12 4,-16 C20,-20 32,-14 42,-12", x, y, "F6CFC6", 5, k)]
def fillet(x, y, k=1.0): return [rp("M-68,18 C-70,-16 -30,-28 6,-26 C40,-24 66,-12 68,18 C40,26 -40,26 -68,18Z", x, y, "FF9A7B", k)] + [rl(f"M{a},-20 C{a - 6},-8 {a - 6},4 {a - 2},16", x, y, "FFD0BF", 5, k) for a in (-34, -8, 18, 42)]
def drum(x, y, k=1.0, c=PINK, d=PINKD): return [rp("M-56,6 C-58,-26 -20,-40 12,-34 C44,-28 60,-8 52,12 C44,32 8,30 -14,28 C-38,30 -54,24 -56,6Z", x, y, d, k), rp("M-52,0 C-52,-26 -20,-38 10,-32 C40,-26 54,-10 47,4 C38,20 8,18 -12,16 C-34,20 -50,16 -52,0Z", x, y, c, k), rl("M-30,-8 C-18,-18 -2,-20 12,-18", x, y, "FCE0D4", 6, k)]
def leg(x, y, k=1.0):
    """A cooked chicken leg, bone to the left."""
    B, BD = "FBEBD3", "D9B98E"
    return [rl("M-44,14 L-80,26", x, y, BD, 17, k), el(x - 88 * k, y + 21 * k, 11.5 * k, 10.5 * k, BD), el(x - 83 * k, y + 35 * k, 11.5 * k, 10.5 * k, BD), rl("M-44,14 L-80,26", x, y, B, 11, k), el(x - 88 * k, y + 21 * k, 8.5 * k, 7.5 * k, B), el(x - 83 * k, y + 35 * k, 8.5 * k, 7.5 * k, B),
            rp("M-62,10 C-38,2 -34,-40 8,-42 C50,-44 72,-12 60,14 C48,38 8,38 -16,32 C-36,28 -46,30 -58,28 C-66,24 -68,14 -62,10Z", x, y, "A9662B", k), rp("M-58,12 C-34,4 -30,-36 8,-38 C46,-40 66,-12 54,8 C42,28 8,28 -14,24 C-34,20 -44,22 -56,22 C-62,20 -62,14 -58,12Z", x, y, "D98E45", k), rl("M-8,-20 C2,-28 16,-29 28,-24", x, y, "F6C98C", 7, k)]
def sprig(x, y, k=1.0): return [rl("M0,34 C0,10 2,-10 0,-34", x, y, GREEND, 5, k)] + [el(x + a * k, y + b * k, 12 * k, 9 * k, c) for a, b, c in ((-12, 12, GREEN), (13, 6, GREEND), (-13, -10, GREEND), (12, -16, GREEN), (0, -34, GREEN))]

# ---------- 1. ingredient preparation ----------
def away(u, a):
    """Skin leaving its place. It goes back unseen before the loop starts again."""
    return seg(u, a, a + .3) if u < .92 else 0
def halve(name, whole, left, right, y=232, spread=52):
    @scene(name, 2.4, .62)
    def _(s):
        board(s)
        cut = .3
        s.add(whole, (200, y), op=lambda u: 1 - bump(u, cut - .01, cut + .01, .9, .99))
        for shapes, fx in ((left, -1), (right, 1)):
            s.add(shapes, (200, y + 46), move=lambda u, fx=fx: (fx * spread * seg(u, cut + .02, .5), 0), rot=lambda u, fx=fx: fx * 7 * bump(u, cut, .42, .42, .56), op=lambda u: bump(u, cut - .01, cut + .01, .88, .97))
        s.add(KNIFE, (201, 268), move=lambda u: (0, 8 - 54 * (1 - bump(u, .1, cut, .42, .62))))
halve("halve-onion", onion_w(200, 232, .95), onion_face(200, 234, .92), onion_face(200, 234, .92))
halve("halve-tomato", tomato(200, 234, .95), tomato_face(200, 234, .92), tomato_face(200, 234, .92))

@scene("peel-onion", 2.4, .5)
def _(s):
    board(s)
    s.add([rp("M0,-74 C6,-50 54,-42 54,2 C54,36 24,48 0,48 C-24,48 -54,36 -54,2 C-54,-42 -6,-50 0,-74Z", 200, 230, "E9CDE4"), rl("M-6,-48 C-32,-22 -32,18 -12,42", 200, 230, ONF, 5), rl("M6,-48 C32,-22 32,18 12,42", 200, 230, "D3A3CB", 4), rl("M2,-48 C6,-20 6,18 2,44", 200, 230, ONF, 5)])
    for fx, a in ((-1, .1), (1, .4)):
        half = [rp("M0,-74 C6,-50 54,-42 54,2 C54,36 24,48 0,48Z", 200, 230, "C98A3F", 1.04, fx), rl("M8,-46 C34,-22 34,18 14,40", 200, 230, "E3AF66", 4, 1.04, fx)]
        s.add(half, (200, 280), move=lambda u, fx=fx, a=a: (fx * 88 * away(u, a), 0), rot=lambda u, fx=fx, a=a: fx * 82 * away(u, a), scale=lambda u, a=a: 1 - .25 * away(u, a), op=lambda u: 1 - bump(u, .82, .9, .94, 1))

def cutting(name, food, piece, gap=42, n=4, secs=.9):
    """Like chop, with the food on the left and pieces moving off to the right."""
    @scene(name, secs, .02)
    def _(s):
        board(s)
        for i in range(n):
            s.add(piece(196 + i * gap, i), (196 + i * gap, 262), move=lambda u: (-gap + gap * seg(u, .45, .9), 0), op=(lambda u: 1 - seg(u, .45, .85)) if i == n - 1 else 1)
        s.add(food)
        s.add(KNIFE, (201, 268), move=lambda u: (0, 8 - 50 * bump(u, .12, .45, .62, .98)), rot=lambda u: 5 * bump(u, .12, .45, .62, .98))
def bits(x, c, d, a=13, rows=3, cols=2, jit=1):
    return sum([cube(x - (cols - 1) * a * .55 + j * a * 1.1 + jit * (r * 5 % 3 - 1), 279 - a / 2 - r * a * 1.05, a, c, d) for r in range(rows) for j in range(cols)], [])
DOME = "M-116,0 C-116,-46 -70,-70 0,-70 L0,0Z"
ONION_L = [rl("M-112,-6 L-126,-2", 196, 279, WOODL, 4), rl("M-112,-14 L-128,-14", 196, 279, WOODL, 4), rp(DOME, 196, 279, ONS), rp("M-104,0 C-104,-40 -64,-62 0,-62 L0,0Z", 196, 279, ONF)] + [rl(d, 196, 279, ONR, 4) for d in ("M-84,-2 C-84,-30 -50,-46 -2,-46", "M-60,-2 C-58,-20 -36,-30 -2,-30", "M-34,-2 C-32,-10 -20,-14 -2,-14")]
cutting("slice-onion", ONION_L, lambda x, i: [el(x, 245, 15, 34, ONS), el(x, 245, 12, 30, ONF), el(x, 247, 9, 22, ONR), el(x, 247, 6.5, 18, ONF), el(x, 249, 4, 11, ONR), el(x, 249, 2, 7, ONF)], 36)
cutting("dice-onion", ONION_L + [rl(d, 196, 279, ONSD, 3.5) for d in ("M-90,-24 L-2,-24", "M-76,-42 L-2,-42", "M-26,-64 L-26,-2", "M-50,-60 L-50,-2")], lambda x, i: bits(x, ONF, ONR, 16, 3, 2), 42)
cutting("chop-green-onion", sum([[line(f"M66,{y} L196,{y}", c, 13), line(f"M52,{y} L88,{y}", WHITE, 15), line(f"M44,{y} L36,{y - 5}", WOODL, 3), line(f"M44,{y} L36,{y + 4}", WOODL, 3), line(f"M104,{y - 3} L188,{y - 3}", GREENL, 3)] for y, c in ((238, GREEND), (254, GREEN), (270, GREEND))], []),
        lambda x, i: sum([[el(x + a, y, 8, 8, c), el(x + a, y, 4, 4, "DDF3DF")] for a, y, c in ((-7, 270, GREEND), (9, 271, GREEN), (1, 256, GREEN), (-8, 243, GREEND), (9, 244, GREEN))], []), 36)
TOM_L = [rp("M-114,-36 C-114,-72 -66,-78 0,-74 L0,0 L-70,0 C-100,0 -114,-14 -114,-36Z", 196, 279, RED), rl("M-96,-36 C-94,-52 -80,-60 -62,-62", 196, 279, "F59A86", 8)] + star(92, 226, .7)
def tslice(x, y=243, k=1.0): return [el(x, y, 17 * k, 36 * k, REDD), el(x, y, 13.5 * k, 31 * k, "F2806A"), el(x, y - 14 * k, 6 * k, 9 * k, "D9482F"), el(x, y + 14 * k, 6 * k, 9 * k, "D9482F"), el(x, y - 14 * k, 2, 3, "FBDD9A"), el(x, y + 13 * k, 2, 3, "FBDD9A")]
cutting("slice-tomato", TOM_L, lambda x, i: tslice(x), 40)
cutting("dice-tomato", TOM_L + [rl(d, 196, 279, REDD, 4) for d in ("M-104,-24 L-2,-24", "M-104,-48 L-2,-48", "M-30,-72 L-30,-2", "M-60,-72 L-60,-2")], lambda x, i: bits(x, "F2806A", REDD, 17, 3, 2) + [el(x - 6, 262, 2.5, 3, "FBDD9A"), el(x + 8, 244, 2.5, 3, "FBDD9A")], 44)
cutting("slice-garlic", [rp("M-86,-24 C-60,-34 -40,-58 0,-54 L0,0 L-30,0 C-60,0 -74,-14 -86,-24Z", 196, 279, GARD), rp("M-78,-24 C-54,-32 -36,-50 0,-48 L0,-8 L-30,-8 C-54,-8 -66,-16 -78,-24Z", 196, 279, GAR), rl("M-44,-30 C-30,-40 -16,-42 -6,-42", 196, 279, WHITE, 6)],
        lambda x, i: [el(x, 254, 11, 25, GARD), el(x, 254, 8, 21, GARL), el(x, 256, 2.5, 9, "E9DFC4")], 30, 5)
CARROT_L = [rl("M-118,-26 C-134,-44 -146,-44 -154,-40", 196, 279, GREEN, 9), rl("M-118,-24 C-136,-22 -148,-20 -156,-14", 196, 279, GREEND, 9), rp("M-112,-46 C-70,-54 -30,-50 0,-48 L0,0 C-40,2 -80,2 -112,-4 C-128,-12 -128,-38 -112,-46Z", 196, 279, ORANGE), rl("M-90,-44 L-88,-28", 196, 279, ORD, 5), rl("M-56,-4 L-58,-18", 196, 279, ORD, 5), rl("M-26,-44 L-26,-30", 196, 279, ORD, 5)]
cutting("slice-carrots", CARROT_L, lambda x, i: [el(x, 255, 16, 24, ORD), el(x - 1, 255, 13, 21, ORANGE), el(x - 1, 255, 7, 11, ORL)], 38)
cutting("dice-carrots", CARROT_L + [line("M80,248 L194,248", ORD, 4), line("M80,264 L194,264", ORD, 4)], lambda x, i: bits(x, ORANGE, ORD, 15, 3, 2), 40)

def rocking(name, pieces, colors, a, n, shape=None, secs=.8, keep=None):
    """The whole blade rocks over a pile; the smaller the pieces, the finer the cut."""
    @scene(name, secs, .52)
    def _(s):
        board(s)
        if keep: s.add(keep)
        cut = lambda u: bump(u, .1, .45, .6, .95)
        rnd = lambda i, k: (i * (.7548777 if k == 1 else .5698403) + .37 * k) % 1
        for g in range(4):
            shapes = []
            for i in range(g, n, 4):
                t = (i * .6180340 + .3) % 1; x = 74 + 220 * t; h = 56 * math.sin(math.pi * t) + 6
                y = 279 - a / 2 - rnd(i, 1) * h
                shapes += (shape or cube)(x, y, a * (.85 + .3 * rnd(i, 2)), *colors[i % len(colors)])
            s.add(shapes, (184, 279), move=lambda u, g=g: (3 * wave(u, 1, g / 4) * cut(u), -5 * cut(u) * (g % 2 + .4)))
        s.add(knife_side(70, 274, 1.12), (76, 274), rot=lambda u: 4 - 17 * cut(u), move=lambda u: (12 * wave(u, 1, .1), -4 * cut(u)))
rocking("mince-onion", None, [(ONF, ONR), (ONF, ONR), ("F1D5EC", ONS)], 9, 60)
rocking("mince-garlic", None, [(GARL, GARD), (GAR, GARD)], 7, 60)

@scene("crush-garlic", 1.8, .2)
def _(s):
    board(s)
    d = lambda u: bump(u, .18, .4, .7, .92)
    s.add(clove(160, 240, 1.25), (160, 276), scale=lambda u: (1 + .5 * d(u), 1 - .62 * d(u)), rot=0)
    for x, y in ((106, 270), (118, 274), (206, 272), (218, 268)): s.add([el(x, y, 9, 6, GARD), el(x, y - 1, 7, 4.5, GARL)], (160, 276), op=d, scale=lambda u: .5 + .5 * d(u))
    s.add([rr(66, 222, 172, 15, 5, STEEL), rr(66, 222, 172, 5, 2.5, STEELL), rr(232, 214, 104, 28, 13, PAN), el(262, 228, 4.5, 4.5, STEELD), el(304, 228, 4.5, 4.5, STEELD)], (160, 230), move=lambda u: (0, -56 + 82 * d(u) - 0))
    s.add(fist(160, 206, .92), (160, 206), move=lambda u: (0, -56 + 82 * d(u)))
@scene("peel-garlic", 2.4, .5)
def _(s):
    board(s)
    s.add(clove(200, 224, 1.5, GARL, "E8DDC2"))
    for fx, a in ((-1, .1), (1, .36)):
        s.add([rp("M0,-38 C8,-22 26,-8 24,16 C22,30 10,33 0,33Z", 200, 224, "D9B9CC" if fx > 0 else "E9CFDE", 1.56, fx), rl("M5,-20 C14,-6 15,12 10,26", 200, 224, "C79AB6", 3, 1.5, fx)], (200, 278), move=lambda u, fx=fx, a=a: (fx * 82 * away(u, a), 6 * away(u, a)), rot=lambda u, fx=fx, a=a: fx * 80 * away(u, a), scale=lambda u, a=a: 1 - .2 * away(u, a), op=lambda u: 1 - bump(u, .82, .9, .94, 1))
@scene("separate-cloves", 2.4, .55)
def _(s):
    board(s)
    sp = lambda u: bump(u, .18, .5, .82, .98)
    for i, (dx, r) in enumerate([(-108, -28), (108, 28), (-58, -14), (58, 14), (0, 0)]):
        s.add(clove(200 + dx * .16, 236, 1.2, GAR if i % 2 else GARL, GARD), (200 + dx * .16, 270), move=lambda u, dx=dx: (dx * .86 * sp(u), (6 if dx == 0 else 0) * sp(u)), rot=lambda u, r=r: r * (.5 + .8 * sp(u)))
    s.add(garlic(200, 230, 1.1), (200, 230), op=lambda u: 1 - bump(u, .16, .26, .92, .99), scale=lambda u: 1 + .1 * bump(u, .1, .2, .3, .4))
@scene("remove-stem", 2.2, .5)
def _(s):
    board(s)
    s.add(tomato(200, 228, 1.1, False) + [el(200, 188, 15, 6, "8E3324")])
    tw = lambda u: bump(u, .05, .3, .84, .99)
    s.add(star(200, 186, 1.25), (200, 190), move=lambda u: (62 * bump(u, .36, .66, .84, .99), -76 * bump(u, .3, .6, .84, .99)), rot=lambda u: 50 * wave(u * 2.2) * bump(u, .02, .1, .24, .34) + 40 * bump(u, .34, .66, .84, .99), op=lambda u: 1 - bump(u, .76, .84, .9, .99))
def masher(x, y): return [line(f"M{x},{y - 26} L{x},{y - 70}", STEELD, 12), rl("M-40,0 C-44,-30 -20,-34 0,-34 C20,-34 44,-30 40,0", x, y, STEELD, 9), rr(x - 13, y - 158, 26, 94, 12, LAVD), rr(x - 13, y - 158, 14, 94, 7, LAV), rr(x - 52, y - 8, 104, 14, 7, STEEL)]
@scene("crush-tomato", 1.2, .5)
def _(s):
    shadow(s); bowl_back(s, contents=REDD)
    d = lambda u: 1 - bump(u, .1, .42, .52, .85)
    for i, (x, y, k) in enumerate([(138, 200, .44), (262, 202, .42), (180, 206, .5), (224, 208, .5), (202, 196, .44)]):
        s.add(tomato(x, y, k, False), (x, y + 18), scale=lambda u, i=i: (1 + (.32 if i > 1 else .05) * d(u), 1 - (.46 if i > 1 else .08) * d(u)))
    s.add(masher(204, 208), (204, 208), move=lambda u: (0, -58 * (1 - d(u))))
    for i, dx in enumerate((-1, -.4, .5, 1)): s.add(el(204, 190, 6, 6, RED), (204, 190), move=lambda u, dx=dx: (dx * 90 * seg(u, .74, 1), -80 * seg(u, .74, 1) * (1 - seg(u, .74, 1)) * 3 + 8 * seg(u, .74, 1)), op=lambda u: bump(u, .74, .78, .94, 1))
    bowl_front(s)

def rinsing(name, food, secs=1.6):
    @scene(name, secs, .3)
    def _(s):
        dripping(s); colander_back(s)
        for i, (shapes, x, y) in enumerate(food): s.add(shapes, (x, y), move=lambda u, i=i: (3 * wave(u, 1, i * .31), -5 * abs(wave(u, 1, i * .23))), rot=lambda u, i=i: 7 * wave(u, 1, i * .37))
        tap(s, 138); splash(s, 134); colander_front(s)
rinsing("wash-tomatoes", [(tomato(134, 146, .62), 134, 146), (tomato(266, 146, .62), 266, 146), (tomato(200, 142, .7), 200, 142), (tomato(168, 164, .55), 168, 164), (tomato(234, 164, .55), 234, 164)])
rinsing("wash-vegetables", [(bellpepper(132, 138, .8), 132, 138), (floret(270, 132, 1.7), 270, 132), (carrot(206, 150, .8), 206, 150), (leaf(168, 160, 1.4), 168, 160), (leaf(244, 164, 1.4), 244, 164)])

# ---------- tools and containers ----------
def jug(liquid, c=GLASS, k=1.0):
    """Spout tip at 0,0, body to the right. Turned by about -55 it pours."""
    return [rl("M88,22 C118,22 118,74 86,74", 0, 0, "C3D8EA" if c == GLASS else LAVD, 11, k), rp("M0,0 L92,0 L86,88 C86,96 78,98 72,98 L26,98 C18,98 14,94 14,88 L12,20Z", 0, 0, c, k), rp("M13,30 L89,30 L85,84 C84,90 78,92 72,92 L28,92 C22,92 19,90 19,84Z", 0, 0, liquid, k)]
def bottle(body, cap, label=None, k=1.0):
    """Mouth at 0,0, body below. Turned by about -120 it pours."""
    return [rr(-9 * k, 0, 18 * k, 40 * k, 5 * k, body), rr(-11 * k, 0, 22 * k, 12 * k, 4 * k, cap), rp("M-9,30 C-9,46 -26,48 -26,66 L-26,132 C-26,140 -22,144 -14,144 L14,144 C22,144 26,140 26,132 L26,66 C26,48 9,46 9,30Z", 0, 0, body, k)] + ([rr(-26 * k, 78 * k, 52 * k, 38 * k, 2, label)] if label else [])
def spice_jar(c, lid=RED, k=1.0): return [rr(-22 * k, 12 * k, 44 * k, 70 * k, 9 * k, GLASS), rr(-18 * k, 34 * k, 36 * k, 44 * k, 6 * k, c), rr(-24 * k, 0, 48 * k, 20 * k, 7 * k, lid)]
def pinch(x=0, y=0, k=1.0, c=SKIN, d=SKIND):
    """Fingertips together at x,y, pointing down."""
    return [rl("M34,-52 L88,-112", x, y, c, 38, k), rl("M78,-101 L106,-132", x, y, LAV, 50, k), rl("M74,-97 L76,-99", x, y, LAVL, 50, k), rp("M-6,-46 C2,-76 44,-80 54,-54 C60,-36 40,-22 22,-22 C4,-22 -10,-30 -6,-46Z", x, y, c, k), rl("M4,-42 L-1,-8", x, y, c, 17, k), rl("M36,-34 C28,-18 14,-10 6,-6", x, y, c, 17, k), rl("M20,-34 C14,-22 10,-16 4,-10", x, y, d, 4, k)]
def balloon(x=0, y=0, length=150, k=1.0):
    return [rr(x - 8, y - length, 16, 74, 8, LAVD), rr(x - 8, y - length, 8, 74, 4, LAV)] + [rl(d, x, y, c, 4.5, k) for d, c in (("M0,-78 C-44,-34 -34,6 0,6 C34,6 44,-34 0,-78", STEELD), ("M0,-78 C-22,-34 -18,6 0,6 C18,6 22,-34 0,-78", STEEL), ("M0,-78 L0,6", STEELD))]
def spatula(x=0, y=0, length=150, c=RED, d=REDD): return [rr(x - 6, y - length, 12, length - 30, 6, WOOD), rr(x - 6, y - length, 5, length - 30, 2.5, WOODL), rp("M-20,-44 C-10,-52 16,-52 21,-40 L21,2 C20,12 -14,14 -20,4Z", x, y, c), rp("M13,-49 C18,-47 21,-44 21,-40 L21,2 C20,8 10,11 0,11 C14,4 14,-20 13,-49Z", x, y, d)]
def turner(x=0, y=0): return [line(R("M20,-8 L104,-96", x, y), PAN, 12), rp("M-46,-2 L20,-14 L30,-4 L-40,8Z", x, y, STEELD), rp("M-46,-2 L20,-14 L24,-10 L-44,2Z", x, y, STEELL)]
def slotted(x=0, y=0, c=STEEL): return [line(R("M34,-14 L132,-112", x, y), STEELD, 11), el(x, y, 44, 16, STEELD), el(x, y - 3, 40, 12, c)] + [el(x + a, y - 3 + b, 4, 2, "7E8896") for a, b in ((-20, 0), (-7, -4), (-6, 4), (7, -4), (8, 4), (21, 0))]
def mixer(s, y, move=None):
    s.add([rr(-46, -176, 128, 50, 24, LAV), rr(-46, -150, 128, 24, 12, LAVD), rl("M-22,-176 C-22,-212 58,-212 62,-176", 0, 0, LAVD, 13), rr(-26, -130, 9, 60, 3, STEELD), rr(20, -130, 9, 60, 3, STEELD), el(58, -152, 6, 6, YEL)], (0, 0), move=lambda u: (184 + (move(u)[0] if move else 0), y))
    for dx in (-22, 24):
        s.add([rl("M0,-74 C-30,-40 -26,4 0,4 C26,4 30,-40 0,-74", 0, 0, STEELD, 5), rl("M0,-74 L0,4", 0, 0, STEEL, 5)], (0, 0), move=lambda u, dx=dx: (184 + dx + (move(u)[0] if move else 0), y), scale=lambda u, dx=dx: (.25 + .75 * abs(wave(u, 3, .1 if dx > 0 else .35)), 1))
def brush(x=0, y=0, tip="F3D9A8"): return [line(R("M14,-26 L70,-124", x, y), WOOD, 14), rp("M-2,-34 L20,-22 L10,-4 L-12,-16Z", x, y, STEELD), rp("M-12,-16 L10,-4 C6,8 -6,16 -20,18 C-22,6 -20,-6 -12,-16Z", x, y, tip)]
def cut_pot(s, level=1.0, liquid=STOCK, inside=None, c=ORANGE, d=ORD, top=None, op=1):
    """A pot with its front cut away. `level` is how full it is, 0...1, or a function of u."""
    s.add([line("M100,206 C66,200 66,232 100,228", d, 13), line("M300,206 C334,200 334,232 300,228", d, 13), rr(100, 176, 200, 126, 24, "FFF7EA"), rr(100, 176, 200, 60, 4, "FFF7EA")])
    if level: s.add([rr(106, 196, 188, 102, 18, liquid), rr(106, 196, 188, 40, 3, liquid), rr(106, 194, 188, 9, 4, top or "FFFFFF", 100 if top else 45)], (200, 300), scale=(lambda u: (1, level(u))) if callable(level) else (1, level) if level != 1 else 1, op=op)
    if inside: inside()
    s.add([line("M102,176 L102,276 C102,292 112,300 128,300 L272,300 C288,300 298,292 298,276 L298,176", c, 13), line("M94,174 L108,174", d, 11), line("M292,174 L306,174", d, 11)])
def cutaway(name, secs=2.4, still=.3, fire=True, **kw):
    def deco(f):
        @scene(name, secs, still)
        def _(s):
            if not fire: shadow(s, 314)
            cut_pot(s, inside=lambda: f(s), **kw)
            if fire: flames(s, 348)
        return f
    return deco
def dish(s, c=LAV, d=LAVD):
    """A low dish, seen like the bowls."""
    s.add([rp("M62,238 L338,238 C334,284 312,304 282,304 L118,304 C88,304 66,284 62,238Z", 0, 0, c), rp("M318,238 L338,238 C334,284 312,304 282,304 L240,304 C290,300 314,280 318,238Z", 0, 0, d), line(arc(62, 338, 238, 24), LAVL, 6)])
def dish_back(s, inside): s.add([el(200, 238, 138, 24, LAVL), el(200, 240, 126, 18, inside)])
def plate_back(s): shadow(s, 318, 150); s.add([el(200, 290, 158, 34, LAVD), el(200, 283, 158, 34, LAV), el(200, 281, 122, 23, LAVL)])
def towel(s, x=60, y=250, w=280): s.add([rr(x, y, w, 60, 8, PAPERD), rr(x, y - 6, w, 60, 8, PAPER)] + [line(f"M{x + 14},{y + i} L{x + w - 14},{y + i}", "E3E8EF", 3) for i in (6, 20, 34)])
def meal(s): s.add([el(200, 262, 96, 26, "FFFDF6"), el(196, 250, 72, 22, "FFFDF6")] + leg(184, 236, .95) + floret(256, 238, 1.25) + floret(286, 254, 1.0), (200, 280))
def poured(s, shapes, x, y, angle, c, y1, w=11, a=.22, b=.8, rest=None, sx=0):
    """Tips a container whose mouth is at x,y and lets its contents run down to y1."""
    stream(s, x + sx, y - 2, y1, w, c, a, b)
    rest = angle * .35 if rest is None else rest
    s.add(shapes, (0, 0), move=lambda u: (x, y), rot=lambda u: rest + (angle - rest) * bump(u, a - .2, a, b - .04, b + .16))

# ---------- the rest of 1, and 3: cutting ----------
def sticks(name, foods, w, n, secs=2.0):
    """Seen from above: the knife goes across and leaves long thin pieces."""
    @scene(name, secs, .6)
    def _(s):
        board_top(s)
        run = 240 / n
        p = lambda u: seg(u, .06, .76)
        for i in range(n):
            c, d = foods[i % len(foods)] if len(foods) != 2 else foods[0 if i < n / 2 else 1]
            x = 80 + run * i; at_ = .06 + .7 * (i + .5) / n
            s.add([rr(x, 140, run + 1.2, 128, 1, c), rr(x + run - 1.2, 142, 1.8, 124, 0, d)], (x, 204), op=lambda u, a=at_: 1 - bump(u, a - .01, a + .01, .92, .99))
            s.add([rr(x + (run - w) / 2, 136 + i * 5 % 9, w, 128, w * .35, d), rr(x + (run - w) / 2, 136 + i * 5 % 9, w * .7, 128, w * .3, c)], (x + run / 2, 204), op=lambda u, a=at_: bump(u, a - .01, a + .01, .92, .99), rot=(i * 37 % 7 - 3) * (1.5 if w < 9 else .8))
        chop_ = lambda u: abs(wave(u, 4)) * bump(u, .02, .08, .72, .8)
        s.add([rr(-9, -58, 18, 176, 7, STEEL), rr(-9, -58, 6, 176, 3, STEELL), rr(-13, 112, 26, 88, 12, PAN), el(0, 134, 4, 4, STEELD), el(0, 172, 4, 4, STEELD)], (0, 0), move=lambda u: (80 + 246 * p(u) - 246 * seg(u, .86, 1), 188 + 12 * chop_(u)), op=lambda u: 1)
sticks("julienne", [(ORANGE, ORD), (CUCF, CUC)], 5, 24, 2.4)
sticks("cut-strips", [(RED, REDD), (YEL, YELD)], 15, 12)
VEG_P, VEG_D = "F8E29A", "CDA443"
POT_L = [rp("M-112,-26 C-112,-58 -70,-70 0,-68 L0,0 L-76,0 C-100,0 -112,-10 -112,-26Z", 196, 279, POTD), rp("M-104,-26 C-104,-54 -66,-63 0,-61 L0,-5 L-76,-5 C-96,-5 -104,-12 -104,-26Z", 196, 279, VEG_P)]
def grid(step): return [line(f"M{100 + 8 * (y > 236)},{y} L194,{y}", VEG_D, 3) for y in [279 - step * i for i in range(1, 9)] if y > 220] + [line(f"M{x},221 L{x},272", VEG_D, 3) for x in [196 - step * i for i in range(1, 6)] if x > 118]
cutting("small-dice", POT_L + grid(12), lambda x, i: bits(x, VEG_P, VEG_D, 9, 5, 3), 38)
cutting("dice", POT_L + grid(20), lambda x, i: bits(x, VEG_P, VEG_D, 17, 3, 2), 44)
cutting("large-dice", POT_L + grid(32), lambda x, i: cube(x, 279 - 15, 30, VEG_P, VEG_D) + cube(x + 2, 279 - 46, 30, VEG_P, VEG_D), 40)
CUC_L = [rp("M-122,-26 C-122,-46 -104,-52 -84,-52 L0,-52 L0,0 L-84,0 C-104,0 -122,-6 -122,-26Z", 196, 279, CUC), rp("M-120,-18 C-112,-8 -96,-10 0,-10 L0,0 L-84,0 C-102,0 -118,-6 -120,-18Z", 196, 279, CUCD), rl("M-98,-38 L-10,-38", 196, 279, GREENL, 5)]
def cuc(x, rx, ry=26, y=253): return [el(x, y, rx, ry, CUCD), el(x, y, rx * .82, ry * .87, CUCF), el(x, y - ry * .3, rx * .16, 3, "C5DA94"), el(x, y + ry * .35, rx * .16, 3, "C5DA94")]
cutting("slice", CUC_L, lambda x, i: cuc(x, 15), 38)
cutting("thin-slice", CUC_L, lambda x, i: [rr(x - 2.6, 228, 5.2, 51, 2.6, CUCD), rr(x - 1.2, 231, 2.8, 45, 1.4, CUCF)], 13, 11, .6)
cutting("cut-rounds", [rp("M-122,-27 C-122,-48 -104,-54 -84,-54 L0,-54 L0,0 L-84,0 C-104,0 -122,-6 -122,-27Z", 196, 279, "E7B93C"), rp("M-120,-18 C-112,-8 -96,-10 0,-10 L0,0 L-84,0 C-102,0 -118,-6 -120,-18Z", 196, 279, "C99722"), rl("M-98,-40 L-10,-40", 196, 279, "F6D77A", 5), rr(64, 244, 16, 16, 5, GREEND)],
        lambda x, i: [el(x + 8, 253, 26, 26, "D9A62C"), el(x + 8, 253, 22, 22, "FFF3C8")] + [el(x + 8 + 11 * math.cos(a), 253 + 11 * math.sin(a), 2.6, 2.6, "E8CF86") for a in (0, 1.26, 2.5, 3.77, 5.03)], 56, 3, 1.1)
def bundle(cols): return sum([[line(f"M{88 + i * 7 % 16},{274 - i * 9} L195,{274 - i * 9}", c, 8), line(f"M{92 + i * 7 % 16},{272 - i * 9} L194,{272 - i * 9}", l, 2.5)] for i, (c, l) in enumerate(cols)], [])
cutting("brunoise", bundle([(ORANGE, ORL), (CUC, GREENL), (ORANGE, ORL), (RED, "F59A86"), (ORANGE, ORL), (CUC, GREENL)]), lambda x, i: sum([cube(x - 12 + j * 7.4 + r % 2, 275 - r * 7.6, 6.4, *[(ORANGE, ORD), (CUC, CUCD), (RED, REDD)][(r + j + i) % 3]) for r in range(5) for j in range(4 - r // 2)], []), 36)
rocking("fine-chop", None, [(RED, REDD), (YEL, YELD), (GREEN, GREEND)], 13, 44)
rocking("rough-chop", None, [(RED, REDD), (ORANGE, ORD), (GREEN, GREEND), (YEL, YELD)], 27, 15)
rocking("chop-herbs", None, [(GREEN, GREEND), (GREENL, GREEND), (GREEND, GREEN)], 11, 48, lambda x, y, a, c, d: [rp("M-11,3 C-9,-8 4,-9 12,-4 C8,7 -3,9 -11,3Z", x, y, c, a / 11, 1 if int(x) % 2 else -1), rl("M-8,2 L6,-2", x, y, d, 1.8, a / 11)], keep=[line("M82,268 L58,254", GREEND, 5), line("M80,272 L52,268", GREEND, 5)])
@scene("cut-wedges", 2.6, .8)
def _(s):
    board_top(s)
    for i in range(6):
        a = math.pi / 3 * i + math.pi / 6
        pts = lambda r, w: f"M{200 + 3 * math.cos(a):.1f},{202 + 3 * math.sin(a):.1f} L{200 + r * math.cos(a - w):.1f},{202 + r * math.sin(a - w):.1f} Q{200 + r * 1.15 * math.cos(a):.1f},{202 + r * 1.15 * math.sin(a):.1f} {200 + r * math.cos(a + w):.1f},{202 + r * math.sin(a + w):.1f} Z"
        s.add([path(pts(80, .523), YELD), path(pts(73, .5), "FFF6CF"), path(pts(66, .44), YEL), line(f"M{200 + 20 * math.cos(a):.1f},{202 + 20 * math.sin(a):.1f} L{200 + 50 * math.cos(a):.1f},{202 + 50 * math.sin(a):.1f}", "FBDD83", 4)], (200, 202),
              move=lambda u, a=a: (30 * math.cos(a) * bump(u, .56, .72, .9, .99), 30 * math.sin(a) * bump(u, .56, .72, .9, .99)))
    k = lambda u: 1 + .18 * (1 - bump(u, .02, .08, .5, .58))
    s.add([rr(191, 92, 18, 150, 7, STEEL), rr(191, 92, 6, 150, 3, STEELL), rr(187, 236, 26, 82, 12, PAN), el(200, 256, 4, 4, STEELD), el(200, 294, 4, 4, STEELD)], (200, 190), rot=lambda u: 60 * seg(u, .16, .22) + 60 * seg(u, .34, .4) - 120 * seg(u, .7, .9), scale=k, move=lambda u: (120 * bump(u, .54, .66, .9, .99), 70 * bump(u, .54, .66, .9, .99)), op=lambda u: 1 - bump(u, .56, .64, .92, .99))

# ---------- 2. washing and cleaning ----------
def apple(x, y, k=1.0): return [rl("M0,-34 C0,-46 6,-52 10,-54", x, y, "8A5A2B", 6, k), rp("M4,-44 C12,-60 30,-58 36,-52 C28,-38 14,-36 4,-44Z", x, y, GREEN, k), rp("M0,-34 C18,-46 50,-36 48,-2 C46,28 24,44 0,40 C-24,44 -46,28 -48,-2 C-50,-36 -18,-46 0,-34Z", x, y, RED, k), rp("M48,-2 C46,28 24,44 0,40 C26,30 38,2 34,-34 C44,-28 49,-16 48,-2Z", x, y, REDD, k), rl("M-32,-6 C-32,-16 -26,-22 -20,-24", x, y, "F59A86", 7, k)]
def strawberry(x, y, k=1.0): return [rp("M0,32 C-20,22 -34,0 -28,-16 C-22,-30 22,-30 28,-16 C34,0 20,22 0,32Z", x, y, "E8455A", k), rp("M-24,-20 C-14,-34 14,-34 24,-20 C14,-14 6,-20 0,-12 C-6,-20 -14,-14 -24,-20Z", x, y, GREEN, k)] + [el(x + a * k, y + b * k, 2 * k, 2.6 * k, "FBDD9A") for a, b in ((-14, -4), (0, 0), (14, -4), (-7, 10), (8, 11))]
rinsing("rinse-fruit", [(apple(134, 138, .84), 134, 138), (strawberry(274, 150, 1.05), 274, 150), (strawberry(236, 144, 1.0), 236, 144), (strawberry(188, 152, 1.05), 188, 152)] + [(berry(x, y, 13), x, y) for x, y in ((166, 166), (212, 168), (252, 170), (150, 172))])
@scene("drain-vegetables", 1.6, .3)
def _(s):
    k = lambda u: (6 * wave(u, 2), -8 * abs(wave(u, 1)))
    dripping(s); colander_back(s, k)
    for i, (shapes, x, y) in enumerate([(floret(136, 140, 1.5), 136, 140), (floret(264, 138, 1.5), 264, 138), (floret(200, 132, 1.7), 200, 132), (carrot(214, 156, .55), 214, 156), (leaf(160, 164, 1.3), 160, 164), (leaf(252, 166, 1.3), 252, 166)]):
        s.add(shapes, (x, y), move=lambda u, i=i: (6 * wave(u, 2), -16 * abs(wave(u, 1, .03 * i))), rot=lambda u, i=i: 6 * wave(u, 1, i * .3))
    colander_front(s, k)
def rice_dots(n, x0, x1, y0, y1, c="E0D8C4", rx=7, ry=3.2): return [el(x0 + (x1 - x0) * ((i * .618) % 1), y0 + (y1 - y0) * ((i * .371 + .2) % 1), rx, ry, c) for i in range(n)]
@scene("wash-rice", 2, .3)
def _(s):
    shadow(s); bowl_back(s, contents="E6EEF2")
    s.add([el(200, 219, 72, 12, "FFFDF6")] + rice_dots(12, 140, 260, 212, 226), (200, 219))
    for i in range(3): s.add(rl("M-34,0 C-34,-9 34,-9 34,0", 0, 0, WHITE, 4), (0, 0), move=lambda u, i=i: (200 + 30 * math.cos(2 * math.pi * (u + i / 3)), 222 + 6 * math.sin(2 * math.pi * (u + i / 3))), op=.9)
    for i in range(9): s.add(el(0, 0, 7, 3.4, WHITE if i % 2 else "E0D8C4"), (0, 0), move=lambda u, i=i: (200 + (30 + i * 6) * math.cos(2 * math.pi * (u + i / 9)), 218 + (5 + i) * math.sin(2 * math.pi * (u + i / 9))), rot=i * 40)
    tap(s, 214, 15)
    s.add([rl("M-20,-40 L-58,-110", 0, 0, SKIN, 38), rl("M-54,-102 L-74,-139", 0, 0, LAV, 50), rl("M-51,-97 L-52,-99", 0, 0, LAVL, 50), rp("M-44,-44 C-40,-70 4,-66 10,-38 C16,-14 0,4 -12,2 C-30,0 -46,-20 -44,-44Z", 0, 0, SKIN), rl("M-22,-10 L-20,12", 0, 0, SKIN, 14), rl("M-6,-8 L-2,14", 0, 0, SKIN, 14), rl("M6,-22 L14,4", 0, 0, SKIN, 14)], (0, 0), move=lambda u: (150 + 16 * math.cos(2 * math.pi * u), 204 + 5 * math.sin(2 * math.pi * u)))
    bowl_front(s)
SPECK = [(-30, -10), (-14, -24), (4, -12), (18, -28), (30, -8), (-4, -34)]
@scene("clean-mushrooms", 2, .3)
def _(s):
    board(s); s.add(mushroom(100, 246, .8)); s.add(mushroom(306, 246, .8))
    s.add(mushroom(200, 226, 1.3))
    x_ = lambda u: 200 + 46 * wave(u, 2)
    for i, (a, b) in enumerate(SPECK): s.add(el(200 + a * 1.3, 226 + b * 1.3, 5, 4, "6B4A2F"), op=lambda u, i=i: 1 - bump(u, .1 + .08 * i, .16 + .08 * i, .92, .99))
    drops(s, 206, 210, 276, 7, 90, ("6B4A2F", "8A6544"), 3.4)
    s.add([line(R("M10,-34 L58,-132", 0, 0), WOOD, 15), rp("M-16,-42 L26,-28 L22,-14 L-22,-28Z", 0, 0, WOODD)] + [line(R(f"M{-20 + i * 8},{-26 + i * 2.6} L{-24 + i * 8},{-2 + i * 2.6}", 0, 0), CREAM, 6) for i in range(6)], (0, 0), move=lambda u: (x_(u) + 8, 180 + .0016 * (x_(u) - 200) ** 2 * 6), rot=lambda u: 10 * wave(u, 2, .25))
@scene("scrub-potatoes", 1.6, .3)
def _(s):
    dripping(s)
    s.add([el(200, 300, 124, 20, STEELD), el(200, 297, 116, 15, WATER)])
    s.add(potato(200, 224, 1.45), (200, 224), rot=lambda u: 5 * wave(u, 2))
    for i, (a, b) in enumerate([(-56, -8), (-30, 24), (-8, -30), (22, 22), (44, -20), (60, 10)]): s.add([el(200 + a, 224 + b, 11, 7, "6B4A2F")], op=lambda u, i=i: 1 - bump(u, .1 + .1 * i, .18 + .1 * i, .92, .99))
    drops(s, 200, 254, 296, 7, 90, ("7A583A",), 4)
    tap(s, 168, 16); splash(s, 166)
    s.add(fist(8, -44, .86) + [rr(-46, -34, 92, 22, 10, WOOD), rr(-46, -34, 92, 9, 4, WOODL)] + [rr(-40 + i * 12, -14, 8, 18, 3, WHITE if i % 2 else GREY) for i in range(7)], (0, 0), move=lambda u: (236 + 40 * wave(u, 2), 190 + 4 * wave(u, 4)), rot=lambda u: 12 + 12 * wave(u, 2))
@scene("pat-dry", 2, .5)
def _(s):
    shadow(s, 326, 150); towel(s, 50, 262, 300)
    d = lambda u: bump(u, .12, .34, .56, .8)
    s.add(fillet(200, 256, 1.35))
    for i, (x, y) in enumerate([(136, 246), (168, 234), (206, 238), (236, 246), (264, 254), (186, 258)]): s.add([el(x, y, 7, 6, WATER), el(x - 2, y - 2, 2, 2, WHITE)], (x, y), op=lambda u: 1 - bump(u, .3, .42, .92, .99))
    s.add([rp("M-86,-10 L86,-10 C94,-2 88,10 80,12 C40,2 -40,2 -80,12 C-90,10 -94,-2 -86,-10Z", 0, 0, PAPERD), rp("M-86,-16 L86,-16 C94,-10 88,2 80,4 C40,-6 -40,-6 -80,4 C-90,2 -94,-10 -86,-16Z", 0, 0, PAPER)] + fist(0, -30, 1.0), (0, 0), move=lambda u: (200, 158 + 62 * d(u)))
@scene("clean-seafood", 2.4, .5)
def _(s):
    board_top(s)
    p = lambda u: seg(u, .15, .75)
    s.add(prawn(186, 210, 1.7), (186, 210))
    s.add(line("M112,206 C108,166 156,142 214,152", "5A3A33", 6), (112, 206), op=lambda u: 1 - bump(u, .2, .5, .93, .99))
    s.add(rl("M0,0 C-14,18 -6,34 -20,52 C-28,64 -20,76 -26,86", 0, 0, "5A3A33", 6), (0, 0), move=lambda u: (214 + 60 * p(u), 146 - 34 * p(u)), scale=lambda u: .1 + .9 * p(u), op=lambda u: bump(u, .12, .2, .88, .97))
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (216 + 60 * p(u) * (1 - seg(u, .88, 1)), 148 - 34 * p(u) * (1 - seg(u, .88, 1))))
@scene("trim", 2.2, .5)
def _(s):
    board(s)
    a = .3
    out = lambda u: bump(u, a, .52, .84, .97)
    s.add([rp("M-60,-26 C0,-30 60,-16 92,0 C60,16 0,30 -60,26Z", 206, 250, ORANGE, 1.15), rl("M-30,-24 L-28,-10", 206, 250, ORD, 5, 1.15), rl("M12,20 L10,8", 206, 250, ORD, 5, 1.15), rl("M44,-13 L44,-4", 206, 250, ORD, 5, 1.15)], op=lambda u: 1)
    s.add([rl("M-78,0 C-98,-22 -112,-24 -124,-20", 206, 250, GREEN, 10, 1.1), rl("M-78,2 C-100,0 -116,2 -128,8", 206, 250, GREEND, 10, 1.1), rl("M-78,-2 C-94,-32 -104,-40 -116,-44", 206, 250, GREENL, 9, 1.1), rp("M-61,-26 C-86,-22 -90,-14 -90,0 C-90,14 -86,22 -61,26Z", 206, 250, ORANGE, 1.15)], (120, 262), move=lambda u: (-34 * out(u), 0), rot=lambda u: -16 * out(u), op=lambda u: 1 - bump(u, .74, .84, .88, .99))
    s.add(KNIFE, (201, 268), move=lambda u: (-66, 8 - 64 * (1 - bump(u, .1, a, .4, .6))))
@scene("drain-can", 2.6, .45)
def _(s):
    shadow(s, 338); bowl_back(s, y=246, contents="C9A08A")
    for i, x in enumerate((168, 188, 208)): s.add(rr(x - 3, 206, 6, 42, 3, "D9B49F"), (x, 206), op=lambda u, i=i: bump(u, .24, .3, .8, .9), scale=lambda u, i=i: (1 + .2 * wave(u, 4, i * .3), 1))
    s.add([line("M96,176 L40,166", STEELD, 11)])
    pile = [rr(x - 11, y - 8, 22, 15, 7, c) for x, y, c in ((150, 182, "8E3324"), (174, 188, "A5402F"), (198, 190, "8E3324"), (222, 186, "A5402F"), (240, 180, "8E3324"), (164, 172, "A5402F"), (188, 174, "8E3324"), (214, 172, "A5402F"))]
    s.add(pile, (196, 192), scale=lambda u: .3 + .7 * bump(u, .24, .62, .94, 1), op=lambda u: bump(u, .24, .32, .94, 1))
    s.add([rp("M96,168 C100,220 150,226 194,226 C240,226 288,220 292,168Z", 0, 0, STEELL, o=55), line("M96,168 C100,220 150,226 194,226 C240,226 288,220 292,168", STEELD, 6), line("M92,168 L296,168", STEEL, 8)] + [line(f"M{x},172 L{194 + (x - 194) * .6},{222 - abs(x - 194) * .12}", STEEL, 2.5) for x in range(116, 290, 22)] + [line(f"M{104 + i * 6},{184 + i * 14} L{284 - i * 6},{184 + i * 14}", STEEL, 2.5) for i in range(3)])
    for i in range(6):
        o = i / 6
        s.add(rr(-10, -7, 20, 14, 7, "A5402F" if i % 2 else "8E3324"), (0, 0), move=lambda u, i=i: (206 + (i % 3 - 1) * 10, 96 + 84 * ph(u, 1 - i / 6, 2) ** 1.6), rot=i * 50, op=lambda u, i=i: bump(ph(u, 1 - i / 6, 2), .02, .1, .84, .95) * bump(u, .24, .3, .74, .82))
    s.add([rr(0, 0, 66, 96, 6, STEEL), rr(0, 20, 66, 56, 0, REDD), rr(0, 20, 66, 56, 0, RED), el(33, 48, 17, 17, CREAM), rr(25, 43, 16, 10, 5, "8E3324"), rr(0, 0, 66, 8, 3, STEELL)], (0, 0), move=lambda u: (212, 92), rot=lambda u: -30 - 80 * bump(u, .04, .24, .76, .96))
    bowl_front(s, 246)

# ---------- 4. measuring ----------
def cup(x, y, c=LAV, d=LAVD, k=1.0): return [rr(x + 44 * k, y - 44 * k, 84 * k, 13 * k, 6 * k, d), rp("M-50,-48 L50,-48 L42,0 C40,8 34,10 28,10 L-28,10 C-34,10 -40,8 -42,0Z", x, y, c, k), rp("M36,-48 L50,-48 L42,0 C40,8 34,10 28,10 L10,10 C28,6 34,-20 36,-48Z", x, y, d, k)]
def heap(x, y, c, d, k=1.0): return [rp("M-46,0 C-34,-26 -12,-36 2,-36 C18,-36 36,-22 46,0Z", x, y, c, k), rl("M-18,-14 C-10,-20 -2,-22 6,-22", x, y, d, 4, k)]
@scene("measure-flour", 2.4, .55)
def _(s):
    shadow(s, 334, 130)
    s.add([rp("M100,170 C104,150 296,150 300,170 L300,200 L100,200Z", 0, 0, "E9D9BC"), el(200, 176, 96, 20, "FBF7EE"), el(180, 166, 50, 16, WHITE)])
    dip = lambda u: bump(u, .04, .26, .36, .62)
    s.add([rp("M-46,-48 C-34,-74 -12,-84 2,-84 C18,-84 36,-70 46,-48Z", 0, 0, WHITE), rl("M-18,-62 C-10,-68 -2,-70 6,-70", 0, 0, GREY, 4)], (0, 0), move=lambda u: (200 - 26 * dip(u), 140 + 66 * dip(u)), op=lambda u: bump(u, .28, .34, .86, .97))
    s.add(cup(0, 0), (0, 0), move=lambda u: (200 - 26 * dip(u), 140 + 66 * dip(u)), rot=lambda u: -16 * bump(u, .04, .16, .2, .36))
    drops(s, 190, 156, 184, 5, 50, (WHITE, GREY), 3, lambda u: bump(u, .44, .5, .76, .86))
    s.add([rp("M96,186 C130,206 270,206 304,186 L308,318 C308,328 302,332 292,332 L108,332 C98,332 92,328 92,318Z", 0, 0, "F6E8CB"), rp("M284,196 C292,194 300,190 304,186 L308,318 C308,328 302,332 292,332 L262,332 C282,326 286,260 284,196Z", 0, 0, "E3CFA5"), rr(136, 226, 116, 70, 12, ORANGE), line("M194,286 L194,242", WHITE, 5)] + [rp("M0,8 C-14,4 -16,-8 -12,-12 C-2,-10 2,0 0,8Z", 194 , y, WHITE, .9, fx) for y in (258, 272, 284) for fx in (1, -1)])
@scene("measure-sugar", 2.4, .6)
def _(s):
    shadow(s, 334, 100)
    p = lambda u: bump(u, .2, .74, .92, 1)
    s.add([rp("M-46,0 C-34,-26 -12,-36 2,-36 C18,-36 36,-22 46,0Z", 180, 262, WHITE, 1.4)] + [el(180 + a, 262 - b, 2.6, 2.6, "BFD3E6") for a, b in ((-30, 8), (-14, 20), (0, 34), (12, 14), (26, 10), (-4, 8), (20, 26))], (180, 262), scale=lambda u: (1, .02 + .98 * p(u)), op=lambda u: bump(u, .2, .26, .92, .99))
    drops(s, 184, 112, 236, 16, 14, (WHITE, "BFD3E6", "E6EEF6"), 3.2, lambda u: bump(u, .18, .24, .72, .8), loops=2)
    s.add(cup(180, 316, ORANGE, ORD, 1.42))
    s.add([rp("M0,0 L64,0 L60,96 L4,96Z", 0, 0, "BFD9F2"), rp("M0,0 L64,0 L63,16 L1,16Z", 0, 0, WHITE), rr(10, 36, 44, 34, 6, WHITE)] + cube(24, 54, 15, "EAF2FA", "BFD3E6") + cube(41, 54, 15, "EAF2FA", "BFD3E6"), (0, 0), move=lambda u: (192, 108), rot=lambda u: -40 - 66 * bump(u, .02, .2, .7, .92))
@scene("measure-liquid", 2.6, .6)
def _(s):
    shadow(s, 338, 100)
    p = lambda u: bump(u, .14, .7, .92, 1)
    s.add([line("M278,186 C320,186 320,276 270,276", "C3D8EA", 15), rp("M112,150 L286,150 L270,312 C268,326 260,332 248,332 L152,332 C140,332 132,326 130,312Z", 0, 0, GLASS)])
    s.add(rp("M126,196 L272,196 L262,308 C260,318 254,322 246,322 L154,322 C146,322 140,318 138,308Z", 0, 0, WATER), (200, 322), scale=lambda u: (.93 + .07 * p(u), .1 + .9 * p(u)))
    stream(s, 196, 70, 306, 13, WATER, .1, .72)
    s.add([line(f"M{140 + i * 2},{y} L{(176 if i % 2 == 0 else 162) + i * 2},{y}", RED, 5) for i, y in enumerate((196, 220, 244, 268, 292))] + [rp("M112,150 L286,150 L284,164 L98,164 C94,156 100,150 112,150Z", 0, 0, "C3D8EA"), line("M254,186 L246,300", WHITE, 6, 70)])
    s.add(jug(WATER, LAVL, .9), (0, 0), move=lambda u: (200, 72), rot=lambda u: -24 - 36 * bump(u, 0, .12, .68, .9))
def big_spoon(x, y, liquid=None): return [line(R("M40,-4 L176,-24", x, y), STEELD, 13), el(x, y, 48, 20, STEELD), el(x, y - 3, 42, 14, liquid or STEELL)]
@scene("measure-oil", 2.4, .5)
def _(s):
    p = lambda u: bump(u, .2, .6, .9, .99)
    shadow(s, 326, 80); bowl_back(s, y=246, contents=CREAM)
    s.add(big_spoon(170, 196)); s.add([el(170, 193, 42, 14, OIL), el(158, 190, 14, 4, "FBE29A")], (170, 193), scale=lambda u: .05 + .95 * p(u))
    poured(s, bottle(OIL, GREEND, CREAM), 176, 92, -112, OIL, 192, 8, .22, .66, -60)
    bowl_front(s, 246)
@scene("measure-spices", 2.4, .55)
def _(s):
    shadow(s, 336, 130)
    s.add([rr(70, 208, 116, 124, 18, GLASS), rr(78, 250, 100, 74, 12, "D9562B"), el(128, 250, 50, 9, "EC7746"), el(128, 210, 52, 10, WHITE)])
    d = lambda u: bump(u, .04, .24, .34, .6)
    s.add([line("M0,-2 L112,-58", STEELD, 11), el(114, -59, 9, 9, STEELD), el(0, 0, 26, 13, STEELD), el(0, -3, 21, 9, STEELL)], (0, 0), move=lambda u: (240 - 108 * d(u), 170 + 72 * d(u)), rot=lambda u: -34 * d(u))
    s.add([rp("M-20,-3 C-12,-19 12,-19 20,-3Z", 0, 0, "D9562B"), el(0, -3, 20, 6, "D9562B")], (0, 0), move=lambda u: (240 - 108 * d(u), 170 + 72 * d(u)), op=lambda u: bump(u, .28, .34, .86, .97))
    s.add([rr(70, 296, 116, 36, 14, "F2C9A8"), rr(80, 300, 96, 24, 8, "D9562B"), line("M84,226 L84,288", WHITE, 6, 80)])
    drops(s, 238, 178, 316, 5, 14, ("D9562B",), 2.4, lambda u: bump(u, .56, .62, .72, .8))
    s.add([line("M262,322 L334,310", STEEL, 9), el(250, 322, 20, 8, STEELD), el(250, 320, 15, 5, STEELL)])
@scene("weigh", 2.4, .6)
def _(s):
    shadow(s, 338, 120)
    p = lambda u: bump(u, .3, .5, .88, .99)
    dy = lambda u: (0, 5 * p(u))
    s.add([rp("M112,196 L288,196 L312,322 C313,330 308,334 300,334 L100,334 C92,334 87,330 88,322Z", 0, 0, RED), rp("M268,196 L288,196 L312,322 C313,330 308,334 300,334 L262,334 C286,326 282,260 268,196Z", 0, 0, REDD), el(200, 268, 52, 52, WHITE), el(200, 268, 46, 46, CREAM)] + [line(f"M{200 + 40 * math.sin(a):.1f},{268 - 40 * math.cos(a):.1f} L{200 + 33 * math.sin(a):.1f},{268 - 33 * math.cos(a):.1f}", PAN, 4) for a in [math.pi / 4 * i for i in range(8)]])
    s.add([line("M200,268 L200,238", RED, 6), el(200, 268, 7, 7, PAN)], (200, 268), rot=lambda u: 130 * p(u) + 5 * wave(u, 4) * bump(u, .44, .5, .54, .72))
    s.add([rr(190, 176, 20, 24, 4, STEELD), rp("M94,146 L306,146 C300,172 272,180 250,180 L150,180 C128,180 100,172 94,146Z", 0, 0, STEEL), line("M94,146 L306,146", STEELL, 8)], move=dy)
    for i, (x, sh) in enumerate([(150, tomato(150, 116, .62)), (246, tomato(246, 116, .62)), (198, tomato(198, 112, .7))]):
        a = .08 + .1 * i
        s.add(sh, (x, 116), move=lambda u, a=a: (0, -130 * (1 - seg(u, a, a + .2)) + 5 * p(u)), op=lambda u, a=a: bump(u, a, a + .06, .92, .99))
@scene("level-cup", 2.2, .4)
def _(s):
    shadow(s, 334, 120)
    p = lambda u: seg(u, .14, .62)
    s.add([rp("M-46,0 C-34,-26 -12,-36 2,-36 C18,-36 36,-22 46,0Z", 176, 230, WHITE, 1.56), rl("M-18,-14 C-10,-20 -2,-22 6,-22", 176, 230, GREY, 4, 1.5)], (250, 230), scale=lambda u: (1 - .98 * bump(u, .2, .58, .9, .99), 1 - .3 * bump(u, .2, .58, .9, .99)), op=lambda u: 1 - bump(u, .54, .6, .93, .99))
    s.add(cup(176, 304, k=1.56)); s.add(rr(104, 224, 144, 8, 4, WHITE))
    for i in range(6): s.add(el(0, 0, 8 - i % 3, 6 - i % 3, WHITE if i % 2 else GREY), (0, 0), move=lambda u, i=i: (250 + 9 * i, 226 + 100 * seg(u, .4 + .05 * i, .64 + .05 * i)), op=lambda u, i=i: bump(u, .38 + .05 * i, .42 + .05 * i, .84, .93))
    s.add([rr(-10, -112, 20, 136, 5, STEEL), rr(-10, -112, 7, 136, 3, STEELL), rr(-14, -180, 28, 76, 12, PAN), el(0, -160, 4, 4, STEELD), el(0, -126, 4, 4, STEELD)], (0, 0), move=lambda u: (92 + 178 * p(u) - 178 * seg(u, .74, .98), 206 - 34 * bump(u, .64, .76, .88, .99)), rot=lambda u: 14)
SHELL, SHELLD = "F7E3CB", "E6C9A6"
def shell_half(x, y, k=1.0, fx=1): return [rp("M0,-38 C-24,-38 -34,-8 -34,8 C-34,28 -18,40 0,40 L-7,28 L4,16 L-7,4 L4,-8 L-7,-22Z", x, y, SHELL, k, fx), rp("M-30,18 C-26,32 -14,40 0,40 L-7,28 C-16,30 -24,26 -30,18Z", x, y, SHELLD, k, fx)]
@scene("crack-eggs", 2.2, .5)
def _(s):
    shadow(s); bowl_back(s, contents="FFF3D0")
    for x in (152, 250): s.add([el(x, 218, 36, 9, "FFFBEF"), el(x, 215, 16, 9, YEL), el(x - 5, 212, 5, 3, "FDE59B")])
    o = lambda u: bump(u, .2, .4, .72, .9)
    s.add([path("M186,118 L214,118 L208,196 C206,206 194,206 192,196Z", "FFF6DC", 90)], (200, 118), scale=lambda u: (1, .02 + .98 * seg(u, .32, .48)), op=lambda u: bump(u, .3, .36, .52, .62))
    s.add([el(200, 0, 17, 16, YEL), el(194, -6, 5, 4, "FDE59B")], (200, 0), move=lambda u: (0, 112 + 104 * seg(u, .34, .56) ** 1.4), scale=lambda u: (1, 1 - .4 * seg(u, .5, .58)), op=lambda u: bump(u, .28, .34, .9, .98))
    for fx in (1, -1): s.add(shell_half(200, 104, 1.05, fx), (200, 78), move=lambda u, fx=fx: (-fx * 26 * o(u), -4 * o(u) + 5 * wave(u, 6) * bump(u, .02, .06, .14, .2)), rot=lambda u, fx=fx: fx * 34 * o(u))
    bowl_front(s)
def shell_cup(x, y, k=1.0): return [rp("M-38,0 L-26,-7 L-14,4 L-2,-7 L10,4 L22,-7 L38,0 C38,28 20,42 0,42 C-20,42 -38,28 -38,0Z", x, y, SHELL, k), rp("M-32,20 C-24,34 -12,42 0,42 C20,42 38,28 38,0 L30,-3 C28,24 2,36 -32,20Z", x, y, SHELLD, k)]
@scene("separate-eggs", 2.4, .3)
def _(s):
    shadow(s); bowl_back(s, contents="EEF3F2"); s.add([el(196, 218, 60, 10, "FFFFFF"), el(180, 215, 14, 3, "DDE6E6")])
    t = lambda u: bump(u, .1, .42, .6, .92)
    x_ = lambda u: 152 + 96 * t(u)
    s.add(rp("M-9,0 L9,0 L6,84 C5,94 -5,94 -6,84Z", 0, 0, "E3ECEB"), (0, 0), move=lambda u: (200, 128), scale=lambda u: (1 + .2 * wave(u, 4), .5 + .5 * abs(wave(u, 1, .1))), op=.95)
    s.add(el(0, 0, 22, 20, YEL), (0, 0), move=lambda u: (x_(u), 108 - 46 * math.sin(math.pi * t(u))))
    s.add(el(-7, -7, 6, 4, "FDE59B"), (0, 0), move=lambda u: (x_(u), 108 - 46 * math.sin(math.pi * t(u))))
    for x, sg in ((150, 1), (250, -1)): s.add(shell_cup(x, 108, 1.05), (x, 130), rot=lambda u, sg=sg: sg * (6 + 22 * (bump(u, .04, .24, .32, .5) if sg > 0 else bump(u, .54, .74, .8, .98))))
    bowl_front(s)

# ---------- 5. mixing ----------
BUTTER, BUTTERD = "FBE08A", "E6BF55"
@scene("beat-butter", 1.2, .3)
def _(s):
    shadow(s); bowl_back(s, contents=BUTTER)
    s.add([el(152, 214, 34, 13, "FDEBB0"), el(250, 215, 34, 13, "FDEBB0"), el(204, 210, 40, 11, "FFF3CC")], (200, 216), scale=lambda u: (1 + .05 * wave(u, 2), 1 + .14 * wave(u, 2, .2)))
    mixer(s, 216, lambda u: (12 * wave(u), 0))
    for x, y in ((136, 216), (262, 218)): s.add(cube(x, y - 4, 24, BUTTER, BUTTERD), (x, y), move=lambda u, x=x: (4 * wave(u, 1, x / 90), 2 * wave(u, 2)))
    bowl_front(s)
@scene("cream-butter-sugar", 2.0, .3)
def _(s):
    shadow(s); bowl_back(s, contents=BUTTER)
    s.add([el(156, 212, 36, 15, "FEF2C8"), el(246, 213, 36, 15, "FEF2C8"), el(200, 206, 40, 15, "FFF9E2")], (200, 218), scale=lambda u: (1 + .04 * wave(u, 2), 1 + .14 * wave(u, 2, .2)))
    drops(s, 132, 116, 208, 12, 13, (WHITE, "BFD3E6"), 3.2, loops=2)
    s.add([rp("M0,0 L52,0 L49,76 L3,76Z", 0, 0, "BFD9F2"), rp("M0,0 L52,0 L51,13 L1,13Z", 0, 0, WHITE)] + cube(26, 44, 20, "EAF2FA", "9DB9D3"), (0, 0), move=lambda u: (126 + 4 * wave(u), 104 + 3 * wave(u, 4)), rot=lambda u: 104 + 3 * wave(u, 4))
    s.add(wood_spoon(0, 0, 170), (0, 0), move=lambda u: (222 + 34 * math.cos(4 * math.pi * u), 226 + 6 * math.sin(4 * math.pi * u)), rot=lambda u: 20 + 7 * math.cos(4 * math.pi * u))
    bowl_front(s)
@scene("fold", 2.6, .4)
def _(s):
    shadow(s); bowl_back(s, contents="8A5638")
    s.add([rp("M-70,2 C-50,-24 10,-26 40,-14 C70,-4 60,12 20,12 C-20,14 -80,16 -70,2Z", 200, 210, WHITE), rl("M-44,0 C-20,-14 16,-12 34,-2", 200, 210, "A9714F", 7), rl("M-20,8 C0,0 20,2 44,6", 200, 210, "A9714F", 6)], (200, 216), scale=lambda u: (1 + .1 * wave(u), 1 + .22 * wave(u, 1, .25)), rot=lambda u: 5 * wave(u))
    a = lambda u: 2 * math.pi * u
    s.add(spatula(0, 0, 176), (0, 0), move=lambda u: (200 - 56 * math.cos(a(u)), 216 - 44 * max(0, math.sin(a(u))) + 10 * min(0, math.sin(a(u))) * -1), rot=lambda u: 6 + 44 * math.cos(a(u) + .5) * -.6)
    s.add([rp("M-26,8 C-24,-14 20,-16 26,4 C20,12 -20,14 -26,8Z", 0, 0, WHITE), rl("M-12,2 C-2,-4 8,-2 14,2", 0, 0, "A9714F", 5)], (0, 0), move=lambda u: (200 - 56 * math.cos(a(u)), 206 - 44 * max(0, math.sin(a(u)))), op=lambda u: bump(u, .06, .14, .36, .46))
    bowl_front(s)
@scene("mix-batter", 2, .1)
def _(s):
    shadow(s); bowl_back(s, contents="F2CF8D")
    for k, w in ((1, 7), (.62, 6), (.28, 6)): s.add(rl("M-70,0 C-70,-19 70,-19 70,0 C70,13 -40,17 -56,4", 200, 219, "FBE6B9", w, k), (200, 219), move=lambda u, k=k: (4 * math.cos(2 * math.pi * (u + k)), 2 * math.sin(2 * math.pi * (u + k))))
    s.add(wood_spoon(0, 0, 176), (0, 0), move=lambda u: (200 + 44 * math.cos(2 * math.pi * u), 226 + 7 * math.sin(2 * math.pi * u)), rot=lambda u: 18 + 8 * math.cos(2 * math.pi * u))
    s.add([rp("M-16,10 C-14,-6 12,-6 16,8 C10,18 -10,18 -16,10Z", 0, 0, "F2CF8D")], (0, 0), move=lambda u: (200 + 44 * math.cos(2 * math.pi * u), 222 + 7 * math.sin(2 * math.pi * u)))
    bowl_front(s)
def powder(x, y, c, d): return [rp("M-26,8 C-20,-14 -6,-18 2,-18 C14,-18 22,-10 26,8 C10,14 -10,14 -26,8Z", x, y, c), rl("M-8,-6 C-2,-10 4,-10 8,-8", x, y, d, 4)]
@scene("combine-dry", 2.4, .35)
def _(s):
    shadow(s); bowl_back(s, contents="F4EEE2")
    s.add([el(158, 214, 42, 14, WHITE), el(244, 216, 38, 13, "8A5638"), el(202, 209, 36, 13, "E8C88F")], (200, 218), scale=lambda u: (1, 1 + .05 * wave(u, 2)))
    falling(s, [(powder(150, 70, WHITE, GREY), 150, 70), (powder(238, 76, "8A5638", "B37E5C"), 238, 76), (powder(194, 62, "E8C88F", "FBE3B8"), 194, 62)], 210)
    drops(s, 200, 96, 208, 10, 60, (WHITE, "8A5638", "E8C88F"), 3)
    bowl_front(s)
@scene("combine-wet", 2.4, .4)
def _(s):
    shadow(s); bowl_back(s, contents="FFFDF6")
    s.add([el(236, 219, 34, 9, OIL), el(228, 217, 10, 2.6, "FBE29A")], (236, 219), scale=lambda u: (1 + .06 * wave(u), 1 + .08 * wave(u, 1, .3)))
    s.add([el(196, 214, 21, 12, YEL), el(190, 210, 6, 3, "FDE59B")])
    stream(s, 150, 116, 214, 12, WHITE); stream(s, 252, 112, 216, 8, OIL)
    s.add([rl("M-72,18 C-98,18 -98,62 -70,62", 0, 0, LAVD, 10), rp("M0,0 L-76,0 L-71,72 C-71,80 -64,82 -60,82 L-22,82 C-15,82 -12,78 -12,72 L-10,18Z", 0, 0, LAVL), rp("M-11,25 L-74,25 L-71,70 C-70,75 -65,77 -60,77 L-24,77 C-18,77 -16,74 -16,69Z", 0, 0, WHITE)], (0, 0), move=lambda u: (152, 116), rot=lambda u: 56 + 3 * wave(u))
    s.add(bottle(OIL, GREEND, CREAM, .82), (0, 0), move=lambda u: (250, 112), rot=lambda u: -116 + 3 * wave(u, 1, .3))
    bowl_front(s)
@scene("knead-dough", 1.6, .3)
def _(s):
    board(s)
    d = lambda u: .5 + .5 * wave(u)
    s.add([rp("M-92,0 C-98,-44 -50,-66 0,-66 C50,-66 98,-44 92,0 C70,8 -70,8 -92,0Z", 200, 280, DOUGHD), rp("M-86,-8 C-92,-44 -48,-62 0,-62 C48,-62 90,-44 86,-10 C60,0 -60,0 -86,-8Z", 200, 280, DOUGH), rl("M-56,-32 C-46,-44 -30,-50 -12,-51", 200, 280, DOUGHL, 8)], (200, 280), scale=lambda u: (1 + .14 * d(u), 1 - .3 * d(u)))
    for fx, x in ((1, 226), (-1, 164)): s.add(fist(0, 0, .95, fx), (0, 0), move=lambda u, x=x, fx=fx: (x + 8 * fx * d(u), 206 + 26 * d(u)), rot=lambda u, fx=fx: fx * (6 - 8 * d(u)))
    drops(s, 200, 266, 278, 6, 130, (WHITE,), 3)
@scene("blend", 1.2, .3)
def _(s):
    shadow(s, 340, 90)
    j = lambda u: (1.6 * wave(u, 6), 0)
    s.add([rp("M136,108 L264,108 L246,254 L154,254Z", 0, 0, GLASS)], move=j)
    s.add([rp("M142,150 C170,140 180,164 204,154 C226,144 240,160 258,150 L246,250 L154,250Z", 0, 0, "EE7F9B")], (200, 250), move=j, scale=lambda u: (1, 1 + .06 * wave(u, 3)))
    for i in range(7):
        c = [strawberry(0, 0, .5), berry(0, 0, 9), [rr(-9, -7, 18, 14, 5, YEL)]][i % 3]
        s.add(c, (0, 0), move=lambda u, i=i: (200 + (18 + i * 4) * math.cos(2 * math.pi * (u + i / 7)), 200 + 34 * math.sin(2 * math.pi * (u + i / 7 + .1 * i))), rot=lambda u, i=i: 360 * u + 50 * i)
    s.add(rl("M-22,0 C-10,-8 10,-8 22,0", 200, 238, STEEL, 7), (200, 238), scale=lambda u: (wave(u, 6), 1))
    s.add([line("M154,126 L166,240", WHITE, 7, 75), line("M136,108 L264,108", "C3D8EA", 7), rr(130, 88, 140, 22, 9, PAN), rr(176, 74, 48, 18, 7, PANLT), rp("M150,254 L250,254 L272,326 C273,334 268,338 260,338 L140,338 C132,338 127,334 128,326Z", 0, 0, LAV), rp("M236,254 L250,254 L272,326 C273,334 268,338 260,338 L232,338 C250,330 246,280 236,254Z", 0, 0, LAVD), el(200, 300, 17, 17, CREAM), line("M200,300 L210,290", PAN, 5)], move=j)
def saucepan_back(s, liquid, y=206): s.add([rr(288, y + 26, 104, 18, 9, PAN), rr(280, y + 24, 30, 22, 6, PANLT), el(190, y, 104, 25, STEELD), el(190, y + 2, 94, 20, "7E8896"), el(190, y + 5, 90, 17, liquid)])
def saucepan_front(s, y=206, h=84):
    b = y + h
    s.add([path(arc(86, 294, y, 25) + f" L294,{b - 22} C294,{b - 6} 284,{b} 266,{b} L114,{b} C96,{b} 86,{b - 6} 86,{b - 22} Z", STEEL), path(f"M268,{y + 20} C284,{y + 14} 294,{y + 8} 294,{y} L294,{b - 22} C294,{b - 6} 284,{b} 266,{b} L246,{b} C262,{b - 8} 268,{b - 16} 268,{b - 30} Z", STEELD), line(f"M108,{y + 36} L108,{b - 28}", WHITE, 8), line(arc(86, 294, y, 25), STEELL, 6)])
def circle(s, shapes, cx, cy, rx, ry, rot=None, n=1): s.add(shapes, (0, 0), move=lambda u: (cx + rx * math.cos(2 * math.pi * n * u), cy + ry * math.sin(2 * math.pi * n * u)), rot=rot or (lambda u: 16 + 7 * math.cos(2 * math.pi * n * u)))
@scene("emulsify", 1.6, .3)
def _(s):
    shadow(s); bowl_back(s, contents="FBEDB4")
    for k in (1, .55): s.add(rl("M-66,0 C-66,-17 66,-17 66,0 C66,12 -40,15 -54,4", 200, 219, WHITE, 6, k), (200, 219), rot=lambda u: 4 * wave(u, 2))
    stream(s, 132, 100, 216, 5, OIL)
    s.add(bottle(OIL, GREEND, CREAM, .8), (0, 0), move=lambda u: (134, 102), rot=lambda u: 112 + 3 * wave(u))
    circle(s, balloon(0, 0, 170), 222, 234, 34, 7, n=2)
    bowl_front(s)
@scene("toss-salad", 1.8, .4)
def _(s):
    shadow(s); bowl_back(s, contents=GREEND)
    s.add(leaf(140, 210, 1.6) + leaf(256, 210, 1.6) + leaf(200, 204, 1.7) + tslice(172, 208, .5) + tslice(230, 206, .5))
    for i, (sh, x) in enumerate([(leaf(0, 0, 1.5), 150), (tomato(0, 0, .34, False), 184), (leaf(0, 0, 1.4), 214), (cuc(0, 17, 17, 0), 244), (leaf(0, 0, 1.3), 180), (onion(0, 0), 226)]):
        h, dl = 78 + i * 29 % 50, .03 * i
        s.add(sh, (0, 0), move=lambda u, x=x, h=h, dl=dl: (x, 206 - h * math.sin(math.pi * min(max((u - .2 - dl) / .56, 0), 1))), rot=lambda u, i=i, dl=dl: (300 if i % 2 else -300) * seg(u, .2 + dl, .76 + dl) + (60 if i % 2 else -60) * seg(u, .86, 1))
    for fx in (1, -1): s.add([rr(-7, -150, 14, 130, 7, WOOD), rr(-7, -150, 5, 130, 2.5, WOODL), el(0, 0, 21, 32, WOOD), el(0, 3, 13, 23, WOODD)], (0, 0), move=lambda u, fx=fx: (200 + fx * (76 - 14 * bump(u, .04, .24, .4, .8)), 214 - 40 * bump(u, .1, .3, .4, .8)), rot=lambda u, fx=fx: fx * (34 - 14 * bump(u, .04, .24, .4, .8)))
    bowl_front(s)

# ---------- 6. seasoning ----------
def shaker(c, letter, holes=True): return [rp("M-24,18 L24,18 L32,92 C32,100 27,104 20,104 L-20,104 C-27,104 -32,100 -32,92Z", 0, 0, c), rp("M-26,20 C-26,-6 26,-6 26,20Z", 0, 0, STEELD)] + [el(a, b, 2.6, 2.6, PAN) for a, b in ((-9, 7), (0, 4), (9, 7))] + letter
SALT_S = [line("M9,50 C2,42 -12,46 -9,56 C-6,64 10,62 9,72 C8,80 -6,80 -10,73", STEELD, 6)]
def shaking(s, shapes, x, y, base=-128, n=4): s.add(shapes, (0, 0), move=lambda u: (x + 3 * wave(u, n, .25), y + 7 * wave(u, n)), rot=lambda u: base + 6 * wave(u, n))
@scene("add-salt", 1.6, .3)
def _(s):
    shadow(s, 290); pot_back(s, YELD)
    for x, y, c in ((150, 200, RED), (236, 197, GREEN), (258, 204, RED), (178, 206, ORL)): s.add(el(x, y, 9, 5, c), (x, y), move=lambda u, x=x: (3 * wave(u, 1, x / 90), 1.5 * wave(u, 1, x / 70)))
    drops(s, 192, 98, 198, 18, 26, ("B9C6D6", "D6DEE8"), 3, loops=2)
    shaking(s, shaker(WHITE, SALT_S) + [line("M-24,24 L-31,92", GREY, 4)], 196, 92)
    pot_front(s); steam(s, (130, 268), 160, .7)
@scene("add-pepper", 1.6, .3)
def _(s):
    s.add(pan_shapes_back()); s.add(steak(172, 234, 1.0, "B5683F", "8A4A2A"))
    s.add([el(172 + a, 224 + b, 2.6, 2, PAN) for a, b in ((-38, 0), (-20, -6), (-4, 2), (14, -8), (28, 0), (42, -2))])
    drops(s, 172, 124, 226, 16, 30, (PAN, "6A5A50"), 2.8, loops=2)
    s.add([rp("M-17,0 L17,0 L13,-34 C22,-52 22,-62 14,-74 L-14,-74 C-22,-62 -22,-52 -13,-34Z", 0, 0, WOODD), rp("M-17,0 L2,0 L0,-34 C6,-52 6,-62 0,-74 L-14,-74 C-22,-62 -22,-52 -13,-34Z", 0, 0, WOOD)], (0, 0), move=lambda u: (172, 118))
    s.add([rp("M-16,-76 L16,-76 C22,-92 14,-104 0,-104 C-14,-104 -22,-92 -16,-76Z", 172, 118, WOODD), el(172, 10, 8, 7, STEELD), rp("M-16,-76 L-2,-76 C0,-92 -2,-104 -4,-103 C-16,-102 -22,-90 -16,-76Z", 172, 118, WOOD)], (172, 40), scale=lambda u: (.86 + .14 * wave(u, 3), 1))
    s.add(pan_shapes_front()); flames(s, 334, (124, 156, 188, 220))
@scene("sprinkle-spices", 1.6, .3)
def _(s):
    board(s)
    s.add(drum(140, 252, .92) + drum(256, 252, .92))
    s.add([el(x, y, 3.4, 2.6, "D9562B") for x, y in ((112, 236), (128, 230), (146, 228), (162, 236), (134, 244), (226, 238), (244, 230), (262, 228), (280, 238), (252, 244))])
    drops(s, 196, 106, 236, 20, 74, ("D9562B", "EC7746", "B5401C"), 3.4, loops=2)
    shaking(s, spice_jar("D9562B", PAN), 196, 100, -124)
@scene("add-herbs", 2.4, .35)
def _(s):
    shadow(s, 290); pot_back(s, RED)
    s.add(leaf(150, 200, .6) + leaf(238, 203, .6) + leaf(196, 206, .55))
    falling(s, [(leaf(172, 96, .95), 172, 96), (leaf(214, 92, .9), 214, 92), (leaf(192, 104, .8), 192, 104), (leaf(226, 104, .75), 226, 104), (leaf(182, 88, .85), 182, 88)], 202)
    s.add(leaf(-14, 0, 1.0) + leaf(12, 6, .9) + pinch(0, -4, 1.0), (0, 0), move=lambda u: (198 + 5 * wave(u, 3), 92 + 3 * wave(u, 3, .2)))
    pot_front(s); steam(s, (124, 276), 160, .7)
@scene("pour-seasoning", 2.4, .5)
def _(s):
    shadow(s, 324, 130); dish_back(s, "C9762E")
    s.add(drum(146, 232, .86) + drum(250, 234, .86))
    s.add([rp("M-40,-4 C-44,-22 -10,-28 10,-24 C34,-22 42,-8 36,4 C20,10 -30,8 -40,-4Z", 198, 220, "D9562B"), el(184, 210, 4, 2, GREEN), el(206, 212, 4, 2, GREEN), el(214, 206, 3, 2, PAN)], (198, 222), scale=lambda u: .15 + .85 * bump(u, .24, .6, .92, .99), op=lambda u: bump(u, .22, .28, .92, .99))
    stream(s, 196, 100, 216, 13, "D9562B", .2, .74)
    s.add([rp("M0,0 L104,0 C102,38 78,56 52,56 C26,56 2,38 0,0Z", 0, 0, CREAM), rp("M88,0 L104,0 C102,38 78,56 52,56 C76,46 88,28 88,0Z", 0, 0, "E9D3B0"), rp("M5,8 L99,8 L99,1 L5,1Z", 0, 0, "D9562B")], (0, 0), move=lambda u: (200, 98), rot=lambda u: -8 - 52 * bump(u, .02, .2, .7, .9))
    dish(s)
@scene("rub-spices", 1.6, .3)
def _(s):
    board(s)
    s.add(drum(204, 238, 1.7, "DE8A5C", "BE6A40"), (204, 280), scale=lambda u: (1 + .02 * wave(u, 2), 1 - .03 * wave(u, 2)))
    s.add([el(204 + a, 238 + b, 3.6, 2.8, c) for a, b, c in ((-66, -8, "B5401C"), (-48, -26, "8A2F14"), (-20, -38, "B5401C"), (10, -44, "8A2F14"), (38, -36, "B5401C"), (64, -14, "8A2F14"), (-36, 4, "8A2F14"), (-6, -10, "B5401C"), (28, -4, "8A2F14"), (50, 12, "B5401C"), (-58, 18, "B5401C"), (4, 20, "8A2F14"))])
    s.add(fist(0, 0, 1.05), (0, 0), move=lambda u: (206 + 52 * wave(u, 2), 184 + 8 * abs(wave(u, 2))), rot=lambda u: 8 * wave(u, 2))
    drops(s, 210, 210, 276, 9, 110, ("B5401C", "D9562B"), 3)
CRUMB, CRUMBD = "E9B565", "C98C3C"
def nugget(x, y, k=1.0): return [rp("M-32,4 C-34,-18 -12,-24 6,-22 C26,-22 36,-8 32,8 C26,22 -26,24 -32,4Z", x, y, CRUMBD, k), rp("M-29,0 C-30,-18 -10,-22 6,-20 C24,-20 32,-8 28,4 C20,14 -22,16 -29,0Z", x, y, CRUMB, k)] + [el(x + a * k, y + b * k, 3 * k, 2.4 * k, c) for a, b, c in ((-14, -6, "F7D08E"), (0, -12, CRUMBD), (12, -4, "F7D08E"), (-4, 4, CRUMBD), (20, 2, CRUMBD))]
@scene("coat", 2.4, .5)
def _(s):
    shadow(s, 324, 130); dish_back(s, CRUMB)
    s.add([el(x, y, 5, 3, c) for x, y, c in ((92, 238, CRUMBD), (116, 244, "F7D08E"), (150, 248, CRUMBD), (250, 248, "F7D08E"), (284, 244, CRUMBD), (306, 236, "F7D08E"))])
    s.add(nugget(116, 230, .9))
    r = lambda u: seg(u, .12, .62)
    mv = lambda u: (180 + 76 * r(u), 222 - 10 * abs(math.sin(math.pi * 2 * r(u))))
    fade = lambda u: bump(u, .02, .1, .92, .99)
    s.add([rp("M-32,4 C-34,-18 -12,-24 6,-22 C26,-22 36,-8 32,8 C26,22 -26,24 -32,4Z", 0, 0, PINKD, 1.25), rp("M-29,0 C-30,-18 -10,-22 6,-20 C24,-20 32,-8 28,4 C20,14 -22,16 -29,0Z", 0, 0, PINK, 1.25)], (0, 0), move=mv, rot=lambda u: 360 * r(u), op=fade)
    s.add(nugget(0, 0, 1.27), (0, 0), move=mv, rot=lambda u: 360 * r(u), op=lambda u: seg(u, .22, .56) * (1 - seg(u, .92, .99)))
    drops(s, 214, 176, 232, 14, 90, (CRUMB, CRUMBD, "F7D08E"), 4)
    dish(s)
def marinade(name, food, glazed):
    @scene(name, 2.8, .5)
    def _(s):
        shadow(s, 324, 130); dish_back(s, "A5562A")
        f = lambda u: bump(u, .2, .7, .93, .99)
        s.add(food); s.add(glazed, op=lambda u: .8 * f(u))
        s.add([rp("M-104,2 C-80,-8 -50,4 -20,-4 C20,-12 60,4 104,0 C96,16 -92,18 -104,2Z", 200, 242, "A5562A"), el(150, 246, 9, 3, "D98A4B"), el(236, 246, 12, 3, "D98A4B")], (200, 250), scale=lambda u: (.8 + .2 * f(u), .3 + .7 * f(u)))
        s.add(leaf(142, 226, .5) + leaf(256, 226, .5) + [el(198, 214, 6, 4, GARL), el(170, 214, 5, 3.4, GARL), el(232, 212, 5, 3.4, GARL)], op=lambda u: bump(u, .4, .52, .93, .99))
        stream(s, 200, 92, 232, 12, "A5562A", .16, .76)
        s.add(jug("A5562A", GLASS, 1.0), (0, 0), move=lambda u: (204, 92), rot=lambda u: -20 - 42 * bump(u, .02, .17, .7, .9))
        dish(s)
marinade("marinate-chicken", drum(140, 226, 1.02) + drum(258, 228, 1.02), drum(140, 226, 1.02, "CF8456", "A5562A") + drum(258, 228, 1.02, "CF8456", "A5562A"))
marinade("marinate-fish", fillet(136, 224, .88) + fillet(262, 224, .88), sum([[rp("M-60,2 C-54,-20 -24,-26 6,-25 C38,-24 60,-10 64,6 C40,0 30,12 14,2 C0,-6 -10,10 -26,2 C-40,-4 -50,8 -60,2Z", x, 224, "B8602E", .88)] for x in (136, 262)], []))
@scene("taste-season", 3.0, .32)
def _(s):
    shadow(s, 290); pot_back(s, RED)
    up = lambda u: bump(u, .04, .28, .46, .62)
    mv = lambda u: (180 - 38 * up(u), 206 - 116 * up(u))
    s.add([line("M20,-4 L128,-56", WOOD, 13), el(0, 0, 34, 16, WOODD), el(0, -3, 28, 11, WOOD), el(0, -4, 24, 8, RED), el(-6, -6, 7, 2, "F59A86")], (0, 0), move=mv, rot=lambda u: -20 * (1 - up(u)))
    for x in (128, 154): s.add(line(f"M{x},66 C{x - 10},54 {x + 10},44 {x},30", STEAM, 7), (x, 66), op=lambda u: bump(u, .24, .32, .44, .5), move=lambda u: (0, -8 * seg(u, .24, .5)))
    drops(s, 216, 104, 200, 10, 18, ("B9C6D6", "D6DEE8"), 3.2, lambda u: bump(u, .68, .72, .88, .94), loops=3)
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (214 + 70 * (1 - bump(u, .56, .7, .92, 1)) + 4 * wave(u, 8) * bump(u, .68, .72, .88, .92), 100 - 60 * (1 - bump(u, .56, .7, .92, 1))), op=lambda u: bump(u, .56, .64, .93, .99))
    pot_front(s)

# ---------- 7. frying ----------
def pan_scene(name, secs, still, inside, fire=(124, 156, 188, 220), front=None, smoke=True):
    @scene(name, secs, still)
    def _(s):
        s.add(pan_shapes_back()); inside(s); s.add(pan_shapes_front())
        if front: front(s)
        if fire: flames(s, 334, fire)
        if smoke: steam(s, (100, 250), 196, .7)
def sizzle(s, y=240, c="FBD26A"): bubbles(s, [(82, y, 6), (108, y + 6, 5), (148, y + 9, 6), (196, y + 9, 5), (236, y + 6, 6), (262, y, 5)], c, 2)
def _add_onions(s):
    s.add([el(172, 240, 80, 13, HONEY)] + sum([onion(x, y) for x, y in ((130, 238), (160, 244), (196, 240), (220, 243))], []))
    for i in range(7): s.add(onion(0, 0), (0, 0), move=lambda u, i=i: (150 + 50 * ((i * .618) % 1) , 146 + 90 * ph(u, i / 7) ** 1.7), rot=lambda u, i=i: 200 * ph(u, i / 7) * (1 if i % 2 else -1), op=lambda u, i=i: bump(ph(u, i / 7), .02, .1, .88, .96))
    s.add([rr(-6, -8, 176, 18, 8, WOODD), rr(-6, -10, 176, 14, 7, WOOD)] + sum([onion(x, -20) for x in (34, 62, 92)], []) + onion(48, -36) + onion(78, -36), (0, 0), move=lambda u: (176, 146 + 3 * wave(u, 2)), rot=lambda u: -30 + 2 * wave(u, 2))
    sizzle(s)
pan_scene("add-onions", 1.8, .3, _add_onions, smoke=False)
gbit = lambda x, y: [rp("M-10,5 C-12,-6 0,-10 8,-6 C14,-2 10,7 2,8 C-4,9 -9,8 -10,5Z", x, y, "D9A85A", 1.15), rp("M-8,3 C-9,-5 0,-8 7,-5 C11,-2 8,4 2,5 C-3,6 -7,5 -8,3Z", x, y, "F7DFA6", 1.15)]
@scene("saute-garlic", 1.6, .42)
def _(s):
    tossing(s, at(gbit, (92, 236), (116, 243), (140, 234), (164, 244), (188, 235), (212, 243), (234, 236), (254, 240), (128, 239), (200, 240)))
    steam(s, (80, 270), 190, .7)
def cut_pan(s, inside, depth=58):
    """A pan with its front cut away, to show how deep the oil is."""
    s.add([rr(296, 228, 100, 18, 9, PAN), rr(60, 226, 236, depth + 10, 14, "FFF7EA")]); inside()
    s.add([line(f"M62,224 L62,{226 + depth - 10} C62,{226 + depth + 4} 70,{230 + depth} 84,{230 + depth} L272,{230 + depth} C286,{230 + depth} 294,{226 + depth + 4} 294,{226 + depth - 10} L294,224", PAN, 13)])
def oil_bits(s, spots, n=2): bubbles(s, spots, "FBE7A8", n)
def cutlet(x, y, k=1.0): return nugget(x, y, 1.45 * k)
@scene("shallow-fry", 1.8, .3)
def _(s):
    def inside():
        s.add(rr(68, 262, 220, 28, 8, OIL))
        for x in (124, 226): s.add(cutlet(x, 256), (x, 256), move=lambda u, x=x: (0, 2 * wave(u, 2, x / 300)))
        s.add(rr(68, 266, 220, 24, 8, OIL, 62))
        oil_bits(s, [(80, 270, 6), (100, 282, 5), (150, 283, 5), (174, 270, 7), (196, 282, 5), (252, 283, 5), (276, 270, 6)])
    cut_pan(s, inside, 60); flames(s, 344, (120, 156, 192, 228)); steam(s, (122, 228), 206, .8)
def fries(x, y): return [rr(x + a - 6, y + b, 12, 62, 4, c) for a, b, c in ((-44, 4, "FFF0B8"), (-30, -8, "FBDD83"), (-16, 0, "FFF0B8"), (-2, -12, "FBDD83"), (12, -2, "FFF0B8"), (26, -10, "FBDD83"), (40, 2, "FFF0B8"))]
@cutaway("deep-fry", 2.0, liquid="E8A02E", c=STEEL, d=STEELD)
def _(s):
    s.add(line("M250,214 L330,120", STEELD, 11), (200, 240), move=lambda u: (0, 3 * wave(u, 2)))
    s.add(fries(200, 214) , (200, 240), move=lambda u: (0, 3 * wave(u, 2)))
    s.add([line("M136,206 L146,280 L254,280 L264,206", STEELD, 6), line("M134,206 L266,206", STEELD, 7)] + [line(f"M{x},208 L{200 + (x - 200) * .82},278", STEELD, 2.5) for x in range(152, 260, 16)] + [line(f"M{140 + i * 3},{226 + i * 18} L{260 - i * 3},{226 + i * 18}", STEELD, 2.5) for i in range(3)], (200, 240), move=lambda u: (0, 3 * wave(u, 2)))
    s.add(rr(106, 204, 188, 92, 16, OIL, 18))
    oil_bits(s, [(122, 214, 8), (150, 202, 7), (182, 200, 8), (214, 202, 7), (246, 200, 8), (278, 214, 8), (128, 256, 6), (274, 256, 6), (200, 290, 6)])
def _panfry(s):
    s.add(el(172, 241, 84, 13, HONEY)); s.add(fillet(172, 234, 1.12), (172, 246), move=lambda u: (2.5 * wave(u, 3), 1.5 * wave(u, 4)))
    s.add(sprig(256, 228, .55), rot=0); s.add([el(88, 236, 11, 7, YELD), el(88, 235, 8, 5, "FFF6CF")]); sizzle(s, 242)
pan_scene("pan-fry", 1.6, .3, _panfry)
def _brown(s):
    s.add(el(172, 241, 84, 13, HONEY))
    b = lambda u: bump(u, .1, .6, .9, .99)
    s.add(steak(172, 232, 1.2, "E08A80", "C76258")); s.add(steak(172, 232, 1.2, "9A5A34", "6E3B1F") + [rl(d, 172, 232, "6E3B1F", 6, 1.2) for d in ("M-34,-12 L-22,8", "M-8,-18 L4,6", "M20,-20 L32,4")], op=b)
    sizzle(s, 244)
pan_scene("brown-meat", 3.0, .7, _brown)
def _flip(s):
    a = lambda u: min(max((u - .24) / .44, 0), 1)
    h = lambda u: 4 * a(u) * (1 - a(u))
    s.add([el(0, 3, 54, 13, "C98A3C"), el(0, 0, 54, 12, "E9B565"), el(0, -1, 40, 7, "D99A4A")], (0, 0), move=lambda u: (158, 236 - 118 * h(u)), rot=lambda u: 360 * a(u), scale=lambda u: (1, 1 + 1.1 * h(u)))
    s.add(turner(0, 0), (0, 0), move=lambda u: (178 + 26 * seg(u, .3, .5) - 26 * seg(u, .74, .98), 246 - 44 * bump(u, .12, .27, .32, .54)), rot=lambda u: -14 * bump(u, .14, .28, .34, .54))
pan_scene("flip", 1.8, .4, _flip)
@cutaway("remove-from-oil", 2.4, .55, liquid=OIL, c=STEEL, d=STEELD)
def _(s):
    s.add(nugget(136, 270, .8) + nugget(264, 268, .8))
    up = lambda u: bump(u, .06, .4, .8, .98)
    mv = lambda u: (200, 262 - 128 * up(u))
    s.add(slotted(), (0, 0), move=mv)
    s.add(nugget(-20, -16, .92) + nugget(20, -14, .92) + nugget(0, -30, .92), (0, 0), move=mv)
    for i, x in enumerate((176, 196, 216)):
        s.add(rp("M0,-12 C9,2 10,6 10,9 C10,22 -10,22 -10,9 C-10,6 -9,2 0,-12Z", 0, 0, OIL, .62), (0, 0), move=lambda u, x=x, i=i: (x, 154 + 46 * ph(u, i * .31, 4) ** 1.5), op=lambda u, i=i: bump(u, .4, .44, .76, .82) * bump(ph(u, i * .31, 4), .04, .16, .86, .97))
    s.add(rr(106, 204, 188, 92, 16, OIL, 40)); oil_bits(s, [(122, 206, 7), (160, 202, 7), (240, 202, 7), (280, 206, 7)])
@scene("drain-oil", 2.0, .4)
def _(s):
    shadow(s, 334, 150)
    s.add([rr(50, 306, 300, 20, 8, STEEL), rr(50, 318, 300, 8, 4, STEELD), rr(66, 292, 268, 16, 5, PAPER), rr(66, 303, 268, 5, 2, PAPERD)])
    for i, x in enumerate((112, 160, 210, 254, 292)): s.add(el(x, 299, 15, 4, OIL), (x, 299), scale=lambda u, i=i: .7 + .3 * wave(u, 1, i * .2))
    for i, x in enumerate((112, 134, 160, 184, 210, 234, 254, 290)):
        s.add(rp("M0,-12 C9,2 10,6 10,9 C10,22 -10,22 -10,9 C-10,6 -9,2 0,-12Z", 0, 0, OIL, .6), (0, 0), move=lambda u, x=x, i=i: (x, 246 + 48 * ph(u, i * .37, 2) ** 1.6), op=lambda u, i=i: bump(ph(u, i * .37, 2), .04, .16, .86, .97))
    s.add([line("M58,240 L342,240", STEELD, 8), line("M74,240 L74,304", STEELD, 8), line("M326,240 L326,304", STEELD, 8)] + [line(f"M{x},236 L{x},244", STEEL, 5) for x in range(84, 330, 20)])
    for i, x in enumerate((118, 200, 282)): s.add(nugget(x, 214, 1.22), (x, 236), scale=lambda u, i=i: 1 + .012 * wave(u, 2, i * .3))
    steam(s, (118, 200, 282), 178, .8)

# ---------- 8. on the stove ----------
@scene("boil-water", 1.6, .3)
def _(s):
    pot_back(s, WATER); s.add(el(200, 202, 76, 10, "B9E0F8"))
    bubbles(s, [(134, 199, 13), (166, 206, 15), (202, 198, 15), (238, 206, 15), (268, 199, 12), (184, 196, 10), (220, 196, 10), (150, 206, 9), (254, 206, 9)], "F2FAFF", 2)
    pot_front(s); flames(s); steam(s, (130, 176, 224, 270), 166)
@scene("boil-ingredients", 1.8, .3)
def _(s):
    pot_back(s, "CFE8F8")
    for i, (x, y, k) in enumerate([(144, 196, .5), (256, 196, .5), (200, 191, .54), (170, 206, .8), (230, 206, .8)]): s.add(potato(x, y, k, "FAE3A2", "DDB964") if k < .6 else [el(x, y, 17 * k, 11 * k, ORD), el(x, y - 2, 16 * k, 9 * k, ORANGE), el(x, y - 2, 8 * k, 4 * k, ORL)], (x, y), move=lambda u, i=i: (4 * wave(u, 1, i * .2), 4 * wave(u, 2, i * .27)), rot=lambda u, i=i: 10 * wave(u, 1, i * .31))
    bubbles(s, [(124, 200, 9), (276, 200, 9), (200, 210, 9), (150, 208, 8), (252, 208, 8)], WHITE, 2)
    pot_front(s); flames(s); steam(s, (146, 200, 254), 160)
def heat_level(name, size, secs, c1, c2, n, vapour):
    @scene(name, secs, .3)
    def _(s):
        saucepan_back(s, "F2B65A", 158)
        for x, y, c in ((140, 163, ORANGE), (184, 168, GREEN), (232, 162, ORANGE), (252, 168, GREEN)): s.add(el(x, y, 9, 5, c), (x, y), move=lambda u, x=x: ((1 + 3 * n) * wave(u, 1, x / 90), (.5 + n) * wave(u, 1 + n, x / 70)))
        bubbles(s, [(132, 164, 8), (164, 168, 10), (200, 163, 10), (232, 168, 10), (254, 163, 8), (180, 160, 8), (216, 160, 8)][:[2, 4, 7][n - 1]], "FBDDA6", n)
        saucepan_front(s, 158, 78)
        if vapour: steam(s, (140, 190, 240)[:vapour], 126, .5 + .16 * vapour)
        for i, x in enumerate((118, 154, 190, 226, 262)):
            s.add([rp("M0,-46 C22,-22 19,0 0,0 C-19,0 -22,-22 0,-46Z", x, 304, c1), rp("M0,-26 C11,-13 9,0 0,0 C-9,0 -11,-13 0,-26Z", x, 304, c2)], (x, 304), scale=lambda u, i=i: (.55 + .5 * size + .05 * wave(u, 2, i * .3), size * (1 + (.06 + .05 * n) * wave(u, 1 + n, i * .27))))
        s.add([rr(52, 302, 296, 14, 7, PAN), rr(52, 316, 296, 56, 14, STEEL), rr(52, 316, 296, 12, 4, STEELL)])
        s.add([el(200, 348, 18, 18, PAN)] + [el(200 + 28 * math.cos(a), 350 + 26 * math.sin(a), 3.6, 3.6, ORANGE if i < n else STEELD) for i, a in enumerate((math.pi, math.pi * 1.5, 0))])
        s.add(line("M200,348 L200,336", CREAM, 5), (200, 348), rot=-90 + 90 * (n - 1))
heat_level("low-heat", .34, 2.8, "5B9BE8", "BFE0FB", 1, 1)
heat_level("medium-heat", .68, 2.0, ORANGE, YEL, 2, 2)
heat_level("high-heat", 1.12, 1.4, RED, YEL, 3, 3)
@cutaway("reduce-sauce", 3.4, .55, liquid="B4472E", top="D9705A", level=lambda u: 1 - .62 * bump(u, .06, .68, .9, 1))
def _(s):
    lv = lambda u: 104 * .62 * bump(u, .06, .68, .9, 1)
    s.add([line("M124,200 L140,200", "C9A08A", 4), line("M124,262 L140,262", "C9A08A", 4), line("M132,206 L132,248", "C9A08A", 4), line("M125,242 L132,250 L139,242", "C9A08A", 4)])
    for i, (x, r) in enumerate([(160, 9), (186, 11), (214, 10), (242, 11), (268, 9)]):
        s.add([el(0, 0, r, r * .7, "E58A74"), el(-3, -2, 3, 2, WHITE)], (0, 0), move=lambda u, x=x: (x, 198 + lv(u)), scale=lambda u, i=i: .3 + .8 * seg(ph(u, i * .37, 5), .05, .8), op=lambda u, i=i: bump(ph(u, i * .37, 5), .04, .2, .82, .95))
    steam(s, (150, 200, 250), 170)
@scene("stir-occasionally", 3.6, .72)
def _(s):
    pot_back(s, "C4582F")
    on = lambda u: bump(u, .5, .56, .9, .96)
    a = lambda u: 4 * math.pi * seg(u, .52, .94)
    for x, y, c in ((150, 200, YEL), (240, 197, GREEN), (196, 206, "8E3324"), (260, 204, YEL)): s.add(el(x, y, 9, 5, c), (x, y), move=lambda u, x=x: (10 * math.cos(a(u) + x) - 10 * math.cos(x), 3 * math.sin(a(u) + x) - 3 * math.sin(x)))
    s.add(wood_spoon(0, 0, 160), (0, 0), move=lambda u: (212 + 40 * math.cos(a(u)), 222 + 7 * math.sin(a(u))), rot=lambda u: 24 + 5 * math.cos(a(u)))
    pot_front(s); flames(s); steam(s, (140,), 160, .8)
    s.add([el(92, 92, 46, 46, LAV), el(92, 92, 37, 37, WHITE)] + [el(92 + 29 * math.cos(b), 92 + 29 * math.sin(b), 2.6, 2.6, LAVD) for b in [math.pi / 2 * i for i in range(4)]])
    s.add(line("M92,92 L92,68", PAN, 5), (92, 92), rot=lambda u: 360 * u); s.add([line("M92,92 L108,92", ORANGE, 5), el(92, 92, 4.5, 4.5, PAN)])
def lid(x=200, y=196): return [rp("M-104,0 C-100,-38 -50,-50 0,-50 C50,-50 100,-38 104,0 C100,16 50,24 0,24 C-50,24 -100,16 -104,0Z", x, y, ORD), rp("M-104,-4 C-100,-40 -50,-52 0,-52 C50,-52 100,-40 104,-4 C96,10 50,17 0,17 C-50,17 -96,10 -104,-4Z", x, y, ORL), rr(x - 20, y - 72, 40, 26, 12, PAN), rl("M-74,-18 C-60,-30 -42,-34 -26,-36", x, y, CREAM, 8)]
def lidding(name, up):
    @scene(name, 2.6, .5 if up else .3)
    def _(s):
        pot_back(s, "E9A65A"); s.add([el(150, 201, 13, 7, ORANGE), el(196, 205, 14, 7, GREEN), el(244, 200, 13, 7, CREAM)])
        for i, x in enumerate((140, 200, 260)): s.add(line(f"M{x},176 C{x - 16},158 {x + 16},144 {x},124", STEAM, 9), (x, 176), move=lambda u, i=i: (0, 16 - 40 * ph(u, i / 3, 2)), op=lambda u, i=i: bump(ph(u, i / 3, 2), .05, .3, .6, .95) * (bump(u, .2, .36, .8, .92) if up else 1 - bump(u, .4, .52, .84, .98)))
        o = (lambda u: bump(u, .12, .42, .72, .96)) if up else (lambda u: 1 - bump(u, .2, .5, .82, .99))
        s.add(lid(), (200, 196), move=lambda u: (64 * o(u) * (1 if up else -.6), -104 * o(u)), rot=lambda u: 16 * o(u) * (1 if up else -.6))
        s.add([path(arc(100, 300, 196, 24) + " L300,260 C300,280 288,288 268,288 L132,288 C112,288 100,280 100,260 Z", ORANGE), path("M272,216 C288,210 300,204 300,196 L300,260 C300,280 288,288 268,288 L252,288 C268,280 272,272 272,258 Z", ORD), line("M122,232 L122,254", ORL, 9)])
        flames(s)
lidding("cover-pot", False); lidding("remove-lid", True)
def tip_out(name, items):
    """A pot pouring its cooked contents and the water into a colander."""
    @scene(name, 2.4, .5)
    def _(s):
        on = lambda u: bump(u, .2, .26, .78, .86)
        for i, x in enumerate((150, 184, 216, 250)): s.add(rr(x - 4, 300, 8, 52, 4, WATER), (x, 300), scale=lambda u, i=i: (1 + .2 * wave(u, 4, i * .3), .4 + .6 * on(u)), op=lambda u: bump(u, .26, .34, .86, .96))
        s.add([el(200, 354, 96, 12, WATER)], (200, 354), scale=lambda u: (.6 + .4 * bump(u, .24, .5, .9, 1), 1))
        s.add([line("M88,214 C58,208 58,236 90,234", STEELD, 11), line("M312,214 C342,208 342,236 310,234", STEELD, 11), el(200, 210, 116, 26, STEELL), el(200, 212, 104, 20, STEELD)])
        s.add(items(True), (200, 220), scale=lambda u: (.5 + .5 * bump(u, .24, .7, .94, 1), .15 + .85 * bump(u, .24, .7, .94, 1)), op=lambda u: bump(u, .22, .3, .94, 1))
        stream(s, 176, 92, 206, 44, "BFE2F7", .2, .84)
        for i in range(6): s.add(items(False), (0, 0), move=lambda u, i=i: (176 + (i % 3 - 1) * 13, 92 + 112 * ph(u, i / 6, 2) ** 1.5), rot=lambda u, i=i: i * 60 + 60 * ph(u, i / 6, 2), op=lambda u, i=i: bump(ph(u, i / 6, 2), .02, .1, .86, .96) * bump(u, .2, .26, .76, .84))
        s.add([path(arc(84, 316, 210, 26) + " C314,272 268,308 200,308 C132,308 86,272 84,210Z", STEEL), path("M292,227 C308,221 316,216 316,210 C314,272 268,308 200,308 C256,296 288,262 292,227Z", STEELD), line(arc(84, 316, 210, 26), STEELL, 7)] + [el(x, y, 5.5, 5.5, "7E8896") for x, y in ((124, 250), (150, 256), (176, 260), (202, 261), (228, 259), (254, 254), (142, 274), (168, 280), (194, 282), (220, 280), (246, 273))])
        s.add([rl("M136,22 C172,16 172,52 134,50", 0, 0, ORD, 12), rp("M0,0 L136,0 L132,66 C132,82 124,88 110,88 L26,88 C12,88 4,82 4,66Z", 0, 0, ORANGE), rp("M112,0 L136,0 L132,66 C132,82 124,88 110,88 L90,88 C108,80 112,40 112,0Z", 0, 0, ORD), rl("M0,0 L136,0", 0, 0, ORL, 8), rl("M22,22 L24,58", 0, 0, ORL, 8)], (0, 0), move=lambda u: (186, 98), rot=lambda u: -18 - 40 * bump(u, 0, .2, .76, .96), scale=.74)
tip_out("drain-cooked", lambda pile: sum([potato(x, y, .42, "FAE3A2", "DDB964") for x, y in ((146, 202), (178, 196), (212, 194), (246, 200), (162, 212), (200, 210), (234, 213))], []) if pile else potato(0, 0, .4, "FAE3A2", "DDB964"))
tip_out("drain-pasta", lambda pile: sum([[rl("M-44,6 C-30,-16 -6,14 10,-6 C22,-16 36,-4 44,6", x, y, c, 7)] for x, y, c in ((150, 204, YELD), (200, 196, YEL), (246, 204, YELD), (176, 210, YEL), (226, 212, YEL), (200, 206, YELD))], []) if pile else [rl("M-16,-10 C-4,-18 -2,8 16,6", 0, 0, YEL, 7), rl("M-14,4 C-2,-6 4,16 16,14", 0, 0, YELD, 7)])

# ---------- 9. oven ----------
def mitt(x, y, k=1.0, fx=1): return [rp("M-26,30 L-28,-10 C-28,-42 22,-42 24,-12 L24,-2 C34,-16 50,-6 42,8 L24,30Z", x, y, RED, k, fx), rr(x - 32 * k, y + 26 * k, 62 * k, 18 * k, 7 * k, CREAM), rl("M-14,-14 C-12,-24 -2,-28 6,-26", x, y, "F59A86", 6, k, fx)]
@scene("grease-pan", 2.0, .3)
def _(s):
    shadow(s, 330, 140)
    s.add([rp("M62,220 L338,220 L316,308 C314,318 308,322 298,322 L102,322 C92,322 86,318 84,308Z", 0, 0, STEELD), el(200, 220, 140, 34, STEELL), el(200, 224, 126, 26, "7E8896")])
    x = lambda u: 200 + 74 * wave(u)
    s.add([rl("M-92,0 C-60,-14 -40,12 -8,0 C24,-12 50,12 92,-2", 200, 226, BUTTER, 20), rl("M-80,-4 C-56,-12 -40,4 -14,-4", 200, 224, "FFF3CC", 5)], (110, 226), op=.9)
    s.add(brush(0, 0, "F9DE9A"), (0, 0), move=lambda u: (x(u), 212 + 10 * wave(u, 2, .1)), rot=lambda u: 10 * wave(u, 1, .25), scale=1.25)
    s.add([path(arc(60, 340, 220, 34) + " L316,308 C314,318 308,322 298,322 L102,322 C92,322 86,318 84,308Z", STEEL), path("M308,241 C324,234 338,228 340,220 L316,308 C314,318 308,322 298,322 L268,322 C288,318 296,300 308,241Z", STEELD), line(arc(60, 340, 220, 34), STEELL, 7)])
@scene("line-tray", 2.6, .5)
def _(s):
    s.add([rr(36, 96, 328, 226, 22, STEELD), rr(36, 90, 328, 226, 22, STEEL), rr(54, 108, 292, 190, 12, PANLT), rr(54, 108, 292, 12, 6, PAN)])
    p = lambda u: bump(u, .1, .62, .9, .99)
    s.add([rr(60, 116, 280, 174, 4, "FBF4E4")] + [line(f"M{x},124 L{x},282", "EDE0C6", 2.5) for x in (112, 168, 224, 280)], (60, 200), scale=lambda u: (.06 + .94 * p(u), 1))
    s.add([rr(-19, -98, 38, 196, 18, "E3D2AF"), rr(-19, -98, 24, 196, 12, "FBF4E4"), el(0, -90, 10, 5, "B9A277")], (0, 0), move=lambda u: (72 + 276 * p(u), 203), scale=lambda u: (1 - .5 * p(u), 1), op=lambda u: 1 - bump(u, .58, .66, .9, .98))
@scene("pour-batter", 2.6, .5)
def _(s):
    shadow(s, 334, 120)
    f = lambda u: bump(u, .22, .72, .94, 1)
    s.add([el(188, 232, 118, 26, STEELL), el(188, 235, 106, 20, "7E8896")])
    s.add([el(188, 240, 100, 17, "F2CF8D"), rl("M-50,0 C-20,-10 30,-8 52,2", 188, 239, "FBE6B9", 6)], (188, 240), scale=lambda u: .2 + .8 * f(u), op=lambda u: bump(u, .22, .28, .94, 1))
    stream(s, 184, 108, 240, 22, "F2CF8D", .18, .78)
    s.add([rp("M0,0 L128,0 C124,52 98,76 64,76 C30,76 4,52 0,0Z", 0, 0, LAV), rp("M106,0 L128,0 C124,52 98,76 64,76 C94,64 106,40 106,0Z", 0, 0, LAVD), rp("M4,2 L124,2 L123,14 L5,14Z", 0, 0, "F2CF8D"), rl("M0,0 L128,0", 0, 0, LAVL, 7)], (0, 0), move=lambda u: (186, 106), rot=lambda u: -14 - 44 * bump(u, 0, .18, .76, .94))
    s.add([path(arc(70, 306, 232, 26) + " L300,310 C299,320 294,324 284,324 L92,324 C82,324 77,320 76,310Z", STEEL), path("M280,250 C296,244 304,238 306,232 L300,310 C299,320 294,324 284,324 L258,324 C274,318 278,300 280,250Z", STEELD), line(arc(70, 306, 232, 26), STEELL, 7)])
def open_oven(s):
    shadow(s, 356, 150)
    s.add([rr(70, 40, 260, 226, 22, STEEL), rr(70, 40, 260, 50, 22, STEELL), rr(70, 66, 260, 24, 0, STEELL), el(116, 65, 12, 12, PAN), el(284, 65, 12, 12, PAN), line("M116,65 L116,56", CREAM, 4), line("M284,65 L292,60", CREAM, 4), rr(156, 56, 88, 18, 7, PAN), rr(164, 62, 72, 6, 3, ORANGE),
           rr(90, 100, 220, 150, 12, PAN), rr(98, 108, 204, 134, 8, "7A3B1D"), rr(98, 108, 204, 134, 8, ORANGE, 55), line("M104,236 L296,236", YEL, 6), line("M104,186 L296,186", STEELD, 5)])
def oven_door(s): s.add([rp("M82,258 L318,258 L346,338 C347,346 342,350 334,350 L66,350 C58,350 53,346 54,338Z", 0, 0, STEELD), rp("M82,254 L318,254 L346,332 C347,340 342,344 334,344 L66,344 C58,344 53,340 54,332Z", 0, 0, STEEL), rp("M106,266 L294,266 L312,318 L88,318Z", 0, 0, PANLT), rr(110, 326, 180, 10, 5, STEELL)])
def loaded_tray(): return [rr(-104, -10, 208, 20, 8, STEELD), rr(-104, -10, 208, 11, 5, STEELL)] + sum([[rp("M-26,0 C-28,-26 -12,-34 0,-34 C12,-34 28,-26 26,0Z", x, -9, "E3A55C"), rl("M-12,-20 C-6,-26 2,-28 8,-26", x, -9, "F7D3A0", 5)] for x in (-62, 0, 62)], [])
def tray_move(name, out):
    @scene(name, 2.8, .4)
    def _(s):
        open_oven(s); oven_door(s)
        p = (lambda u: 1 - bump(u, .1, .55, .88, .99)) if not out else (lambda u: bump(u, .1, .55, .88, .99))
        mv = lambda u: (200, 186 + 116 * p(u)); sc = lambda u: .82 + .42 * p(u)
        s.add(loaded_tray(), (0, 0), move=mv, scale=sc)
        for fx in (1, -1): s.add(mitt(0, 12, .9, fx), (0, 0), move=lambda u, fx=fx: (200 - fx * (96 * sc(u) + (60 * (1 - bump(u, 0, .08, .62, .76)) if not out else 60 * (1 - bump(u, .0, .1, .84, .96)))), 190 + 116 * p(u)), scale=sc, op=(lambda u: 1 - bump(u, .62, .74, .9, .99)) if not out else (lambda u: bump(u, .0, .08, .86, .96)))
        if out:
            for i, x in enumerate((140, 200, 260)): s.add(line(f"M{x},236 C{x - 14},220 {x + 14},208 {x},192", WHITE, 8), (x, 236), move=lambda u, i=i: (0, 10 - 30 * ph(u, i / 3, 2)), op=lambda u, i=i: bump(ph(u, i / 3, 2), .05, .3, .6, .95) * bump(u, .44, .54, .84, .94))
tray_move("tray-in", False); tray_move("remove-tray", True)
@scene("bake", 3.2, .65)
def _(s):
    def inside():
        g = lambda u: bump(u, .06, .66, .92, 1)
        s.add([rp("M-54,0 C-60,-40 -30,-50 0,-50 C30,-50 60,-40 54,0Z", 200, 236, "D99A4A"), rp("M-46,-12 C-48,-36 -24,-44 0,-44 C24,-44 48,-36 46,-12Z", 200, 236, "EFC078"), rl("M-26,-32 C-16,-38 -6,-40 4,-40", 200, 236, "FBE3B8", 5)], (200, 238), scale=lambda u: (.94 + .08 * g(u), .3 + .9 * g(u)))
        s.add([rp("M-58,0 L58,0 L50,34 L-50,34Z", 200, 234, RED), rp("M40,0 L58,0 L50,34 L30,34Z", 200, 234, REDD), rr(116, 268, 168, 6, 3, STEELD)])
        steam(s, (156, 200, 244), 190, .8)
    oven(s, lambda u: .8 + .12 * wave(u, 2), inside)
    s.add(line("M236,103 L245,107", CREAM, 4)); s.add(rr(104, 92, 76, 22, 8, PAN)); s.add(rr(110, 99, 64, 8, 4, ORANGE))
@scene("broil", 2.4, .6)
def _(s):
    def inside():
        s.add([line("M120,180 L280,180", RED, 9), line("M120,180 L280,180", YEL, 3)], op=lambda u: .82 + .18 * wave(u, 3))
        for i, x in enumerate((140, 170, 200, 230, 260)): s.add(line(f"M{x},192 L{x},208", YEL, 6), (x, 192), move=lambda u, i=i: (0, 14 * ph(u, i * .2, 2)), op=lambda u, i=i: bump(ph(u, i * .2, 2), .05, .3, .6, .95))
        b = lambda u: bump(u, .1, .6, .9, .99)
        s.add([rr(142, 238, 116, 24, 8, CRUST), rr(142, 236, 116, 16, 8, BREAD), rp("M-60,0 C-60,-14 60,-14 60,0 C56,16 44,2 34,14 C24,20 14,4 0,10 C-14,16 -22,2 -34,12 C-46,16 -56,8 -60,0Z", 200, 236, YEL)])
        s.add([el(168, 230, 11, 4, "B9652A"), el(204, 229, 15, 4, "B9652A"), el(236, 231, 10, 4, "B9652A"), el(186, 234, 6, 3, "D98A3C")], op=b)
        s.add([rr(124, 262, 152, 11, 5, STEEL)]); 
    oven(s, lambda u: .62 + .06 * wave(u, 2), inside)
    s.add(line("M236,103 L236,113", CREAM, 4)); s.add(rr(104, 92, 76, 22, 8, PAN)); s.add(rr(110, 99, 64, 8, 4, RED))
@scene("rotate-tray", 2.8, .3)
def _(s):
    r = lambda u: 180 * seg(u, .08, .42) + 180 * seg(u, .58, .92)
    s.add([rr(84, 122, 232, 160, 18, STEELD), rr(84, 118, 232, 160, 18, STEEL), rr(98, 132, 204, 132, 10, PANLT)] + sum([[el(x, y, 25, 25, "C98A3C" if x < 180 else "EFC078"), el(x - 4, y - 4, 16, 15, "DDA358" if x < 180 else "F9DDA8")] for x in (136, 200, 264) for y in (166, 230)], []), (200, 200), rot=r)
    for fx in (0, 180):
        s.add([rl("M-110,-104 C-60,-156 60,-156 104,-110", 200, 200, ORANGE, 13), rp("M124,-86 L78,-98 L114,-134Z", 200, 200, ORANGE)], (200, 200), rot=lambda u, fx=fx: fx + 12 * abs(wave(u)))
@scene("check-doneness", 2.6, .4)
def _(s):
    shadow(s, 330, 120)
    d = lambda u: bump(u, .08, .32, .46, .66)
    s.add([line("M0,0 L0,-120", STEELL, 5) , el(0, -132, 13, 13, RED), el(-4, -136, 4, 4, "F59A86")], (0, 0), move=lambda u: (208, 190 + 66 * d(u)))
    s.add([rp("M-92,20 C-104,-34 -50,-60 0,-60 C50,-60 104,-34 92,20Z", 200, 246, "D99A4A"), rp("M-82,4 C-88,-34 -44,-52 0,-52 C44,-52 88,-34 82,4Z", 200, 246, "EFC078"), rl("M-52,-28 C-36,-40 -16,-44 2,-44", 200, 246, "FBE3B8", 7), el(208, 195, 5, 2.4, "8A5A2B"), rp("M-98,0 L98,0 L84,66 C82,72 78,74 72,74 L-72,74 C-78,74 -82,72 -84,66Z", 200, 254, RED), rp("M74,0 L98,0 L84,66 C82,72 78,74 72,74 L48,74 C66,68 70,40 74,0Z", 200, 254, REDD), rr(94, 246, 212, 16, 8, "F59A86")])
    s.add([el(292, 112, 28, 28, GREEN), line("M279,112 L289,122 L306,102", WHITE, 7)], (292, 112), scale=lambda u: .2 + .8 * bump(u, .66, .76, .92, .99), op=lambda u: bump(u, .66, .72, .92, .98))
@scene("cool", 3.0, .3)
def _(s):
    shadow(s, 336, 140)
    s.add([line("M58,284 L342,284", STEELD, 9), line("M78,284 L78,330", STEELD, 9), line("M322,284 L322,330", STEELD, 9)] + [line(f"M{x},280 L{x},289", STEEL, 5) for x in range(90, 320, 18)])
    s.add([rp("M-104,0 C-122,-50 -70,-82 0,-82 C70,-82 122,-50 104,0 C80,4 -80,4 -104,0Z", 200, 276, CRUST), rp("M-94,-10 C-104,-52 -60,-74 0,-74 C60,-74 104,-52 94,-10Z", 200, 276, "DDA15C")] + [rl(f"M{x},-60 L{x + 22},-28", 200, 276, "F7D3A0", 9) for x in (-58, -12, 34)])
    for i, x in enumerate((150, 200, 250)): s.add(line(f"M{x},176 C{x - 16},158 {x + 16},144 {x},124", STEAM, 9), (x, 176), move=lambda u, i=i: (0, 10 - 40 * ph(u, i / 3, 2)), op=lambda u, i=i: bump(ph(u, i / 3, 2), .05, .3, .6, .95) * (1 - .75 * bump(u, .1, .7, .92, 1)))
    s.add([el(318, 90, 42, 42, LAV), el(318, 90, 33, 33, WHITE), el(318, 90, 4, 4, PAN), line("M318,90 L334,90", ORANGE, 5)]); s.add(line("M318,90 L318,68", PAN, 5), (318, 90), rot=lambda u: 360 * u)

# ---------- 10. special techniques ----------
CHOC, CHOCD, CHOCL = "7A4630", "5C3222", "A56A4C"
@scene("melt-chocolate", 3.0, .4)
def _(s):
    m = lambda u: bump(u, .08, .74, .93, 1)
    s.add([rr(112, 232, 176, 72, 18, STEEL), rr(264, 232, 24, 72, 14, STEELD), rr(280, 246, 104, 17, 8, PAN), line("M112,232 L288,232", STEELL, 8)])
    steam(s, (84, 322), 222, .8)
    s.add([el(200, 172, 116, 28, "EEF5FB"), el(200, 175, 104, 21, CHOCD), el(200, 178, 94, 15, CHOC), el(170, 176, 26, 4, CHOCL)])
    for i, (x, y, r) in enumerate([(148, 168, -12), (186, 160, 8), (226, 164, -6), (256, 170, 14), (206, 174, 20)]): s.add([rr(x - 19, y - 14, 38, 26, 5, CHOCD), rr(x - 19, y - 14, 38, 20, 5, CHOC), rr(x - 13, y - 10, 26, 10, 3, CHOCL)], (x, y + 12), rot=r, scale=lambda u, i=i: (1 + .2 * m(u) if m(u) < .97 else 1.2, max(.03, 1 - 1.02 * seg(m(u), .05 * i, .7 + .06 * i))), op=lambda u, i=i: 1 - seg(m(u), .6 + .06 * i, .7 + .06 * i))
    s.add(spatula(0, 0, 150), (0, 0), move=lambda u: (240 + 22 * math.cos(4 * math.pi * u), 182 + 5 * math.sin(4 * math.pi * u)), rot=lambda u: 26 + 5 * math.cos(4 * math.pi * u))
    s.add([path(arc(84, 316, 172, 28) + " C312,222 270,250 200,250 C130,250 88,222 84,172Z", "DCEBF7", 88), line("M108,206 C116,220 128,230 144,236", WHITE, 8), line(arc(84, 316, 172, 28), "C3D8EA", 6)])
    flames(s, 346)
def _meltb(s):
    m = lambda u: bump(u, .06, .74, .93, 1)
    s.add([el(172, 241, 84, 14, "F9D978"), el(150, 238, 22, 4, "FFF3CC")], (172, 241), scale=lambda u: (.35 + .65 * m(u), .4 + .6 * m(u)))
    s.add([rr(138, 204, 68, 38, 7, BUTTERD), rr(138, 200, 68, 32, 7, BUTTER), rl("M-20,0 L6,0", 172, 210, "FFF3CC", 6)], (172, 244), scale=lambda u: (1 + .1 * m(u), 1 - .84 * m(u)), move=lambda u: (10 * wave(u, 2) * m(u), 0), op=lambda u: 1 - bump(u, .7, .76, .94, .99))
    bubbles(s, [(112, 243, 6), (232, 243, 6), (204, 248, 5), (138, 248, 5)], "FFF0B8", 3)
pan_scene("melt-butter", 3.0, .3, _meltb, front=None)
seed_ = lambda c, l: (lambda x, y: [el(x, y, 7, 4.4, c), el(x - 1.5, y - 1.2, 3, 1.4, l)])
def toasting(name, kinds, n=15):
    @scene(name, 1.6, .42)
    def _(s):
        tossing(s, [(kinds[i % len(kinds)](x, y), x, y) for i, (x, y) in enumerate((84 + 176 * ((i * .618) % 1), 232 + 13 * ((i * .7548) % 1)) for i in range(n))])
        steam(s, (76, 268), 190, .8)
toasting("toast-spices", [seed_("8A5A2B", "C48A4B"), seed_("C9762E", "F0B070"), seed_(PAN, PANLT), seed_("B5401C", "E58A60")])
toasting("toast-rice", [seed_("F2E2BE", WHITE), seed_("E3C58C", "FBF0D4"), seed_("FBF4E0", WHITE)], 18)
def _caramel(s):
    b = lambda u: bump(u, .08, .7, .92, 1)
    s.add(el(172, 241, 90, 14, HONEY, 70))
    spots = [(104, 234, 0), (136, 242, 24), (168, 232, -14), (200, 243, 10), (232, 234, -26), (152, 236, 60), (214, 236, 80), (120, 240, -40), (184, 240, 40)]
    ring = lambda x, y, c, d: [rl("M-22,5 C-18,-13 18,-13 22,5", x, y, d, 9), rl("M-20,4 C-16,-11 16,-11 20,4", x, y, c, 5)]
    for i, (x, y, r) in enumerate(spots):
        mv = lambda u, i=i: (5 * wave(u, 2, i * .2), 2 * wave(u, 2, i * .3))
        s.add(ring(x, y, "FBF1F8", ONR), (x, y), rot=r, move=mv, scale=lambda u: 1 - .16 * b(u)); s.add(ring(x, y, "D98A3C", "9A5220"), (x, y), rot=r, move=mv, op=b, scale=lambda u: 1 - .16 * b(u))
    s.add([rr(-7, -160, 14, 122, 7, WOOD), rr(-7, -160, 5, 122, 2.5, WOODL), rr(-22, -46, 44, 50, 9, WOOD), rr(-3, -36, 6, 30, 3, WOODD)], (0, 0), move=lambda u: (206 + 34 * wave(u, 2), 242), rot=lambda u: 22 + 8 * wave(u, 2, .1))
pan_scene("caramelize-onions", 3.4, .7, _caramel)
@cutaway("blanch", 2.8, .5, liquid="BFE2F7", top="E6F5FD")
def _(s):
    d = lambda u: bump(u, .08, .32, .66, .9)
    mv = lambda u: (200, 128 + 118 * d(u))
    s.add([line("M42,-12 L128,-96", STEELD, 10), rp("M-52,-18 L52,-18 C48,20 26,30 0,30 C-26,30 -48,20 -52,-18Z", 0, 0, STEEL, o=60)], (0, 0), move=mv)
    s.add(floret(-26, -20, 1.25) + floret(26, -20, 1.25) + floret(0, -28, 1.4), (0, 0), move=mv)
    s.add([line("M-52,-18 C-48,20 -26,30 0,30 C26,30 48,20 52,-18", STEELD, 5), line("M-54,-18 L54,-18", STEELD, 6)] + [line(f"M{x},-14 L{x * .8},{28 - abs(x) * .3}", STEELD, 2.5) for x in (-34, -17, 0, 17, 34)], (0, 0), move=mv)
    s.add(rr(106, 200, 188, 96, 16, WATER, 30)); bubbles(s, [(124, 226, 9), (276, 222, 9), (136, 270, 7), (264, 268, 7), (156, 204, 8), (244, 204, 8), (200, 202, 9)], WHITE, 3); steam(s, (118, 282), 168)
def ice(x, y, a=30, r=0): return cube(x, y, a, "E6F5FD", "A9D6F0") + [line(f"M{x - a * .26},{y - a * .22} L{x + a * .06},{y - a * .22}", WHITE, a * .14)]
@scene("ice-bath", 2.4, .4)
def _(s):
    shadow(s); bowl_back(s, contents=WATER)
    for i, (x, y) in enumerate([(130, 208), (270, 208), (168, 202), (236, 203)]): s.add(ice(x, y), (x, y), rot=lambda u, i=i: 14 * (i - 1.5) + 6 * wave(u, 1, i * .2), move=lambda u, i=i: (0, 3 * wave(u, 2, i * .3)))
    for i, (x, k) in enumerate([(166, 1.15), (204, 1.3), (238, 1.1)]):
        s.add(floret(x, 0, k), (x, 0), move=lambda u, i=i: (0, 60 + 144 * seg(u, .06 + .07 * i, .3 + .07 * i) ** 1.4 + 3 * wave(u, 2, i * .3)), rot=lambda u, i=i: 40 * (1 - seg(u, .06 + .07 * i, .3 + .07 * i)) * (1 if i % 2 else -1), op=lambda u, i=i: bump(u, .05 + .07 * i, .1 + .07 * i, .92, .99))
    for i in range(6): s.add(el(0, 0, 5, 5, "BFE2F7"), (0, 0), move=lambda u, i=i: (200 + (i - 2.5) * 34 * seg(u, .3, .54), 208 - 230 * seg(u, .3, .54) * (1 - seg(u, .3, .54))), op=lambda u: bump(u, .3, .34, .48, .54))
    for i, (x, y) in enumerate([(148, 218), (200, 221), (254, 218)]): s.add(ice(x, y, 28), (x, y), rot=lambda u, i=i: 10 - 10 * i + 6 * wave(u, 1, i * .3), move=lambda u, i=i: (0, 3 * wave(u, 2, .2 + i * .3)))
    bowl_front(s)
    for i, (x, y) in enumerate([(78, 170), (326, 166)]): s.add([line(f"M{x + 15 * math.cos(a):.1f},{y + 15 * math.sin(a):.1f} L{x - 15 * math.cos(a):.1f},{y - 15 * math.sin(a):.1f}", "7DBBEA", 4) for a in (math.pi / 2, math.pi / 6, -math.pi / 6)], (x, y), rot=lambda u, i=i: 60 * u, scale=lambda u, i=i: 1 + .14 * wave(u, 1, i * .4))
def _deglaze(s):
    s.add([el(172, 242, 86, 13, "8E2F45")], (172, 242), scale=lambda u: .5 + .5 * bump(u, .14, .5, .93, 1), op=lambda u: bump(u, .12, .18, .94, 1))
    s.add([el(x, y, 9, 4, "6E3B1F") for x, y in ((110, 238), (140, 246), (166, 236), (196, 246), (226, 238), (248, 242))], (172, 242), op=lambda u: 1 - .8 * bump(u, .3, .7, .93, 1), move=lambda u: (4 * wave(u, 4), 0))
    stream(s, 150, 104, 240, 10, "8E2F45", .1, .6)
    s.add(bottle("4A7A55", CREAM, CREAM, .92), (0, 0), move=lambda u: (150, 104), rot=lambda u: -84 - 30 * bump(u, .0, .1, .58, .8))
    for i in range(5): s.add([el(0, 0, 17, 14, STEAM)], (0, 0), move=lambda u, i=i: (104 + i * 34, 226 - 70 * ph(u, i * .23, 2)), scale=lambda u, i=i: .5 + 1.1 * ph(u, i * .23, 2), op=lambda u, i=i: .75 * bump(ph(u, i * .23, 2), .04, .2, .5, .95) * bump(u, .16, .26, .7, .86))
    s.add(turner(0, 0), (0, 0), move=lambda u: (226 + 18 * wave(u, 3), 240), rot=lambda u: 4 * wave(u, 3))
pan_scene("deglaze", 2.8, .45, _deglaze, smoke=False)
@cutaway("braise", 2.8, liquid="9A4A2C", level=.56)
def _(s):
    s.add(steak(200, 236, 1.18, "A5623C", "7A4024") + [rl(d, 200, 236, "7A4024", 6, 1.1) for d in ("M-30,-14 L-18,6", "M-4,-18 L8,4", "M22,-20 L34,2")], (200, 250), move=lambda u: (0, 2 * wave(u, 2)))
    s.add([rr(106, 244, 188, 52, 16, "9A4A2C", 78), rr(106, 242, 188, 6, 3, "D08A62")])
    for i, (x, y, sh) in enumerate([(130, 252, [el(0, 0, 14, 10, ORANGE), el(0, 0, 7, 5, ORL)]), (268, 254, [el(0, 0, 14, 10, ORANGE), el(0, 0, 7, 5, ORL)]), (164, 278, onion(0, 0)), (236, 278, onion(0, 0)), (200, 284, [el(0, 0, 13, 9, ORANGE), el(0, 0, 7, 4, ORL)])]): s.add(sh, (0, 0), move=lambda u, i=i, x=x, y=y: (x + 3 * wave(u, 1, i * .3), y + 3 * wave(u, 2, i * .2)))
    s.add(sprig(282, 224, .7), (282, 240), rot=lambda u: 12 + 3 * wave(u, 2))
    bubbles(s, [(118, 244, 7), (154, 246, 7), (248, 246, 7), (284, 244, 7), (200, 268, 6)], "D08A62", 2); steam(s, (140, 200, 260), 172)
@cutaway("poach-eggs", 2.8, .6, liquid="BFE2F7", top="E6F5FD")
def _(s):
    p = lambda u: seg(u, .06, .34)
    s.add([rp("M-50,4 C-56,-18 -24,-28 0,-24 C26,-30 54,-16 48,6 C52,20 26,24 6,20 C-20,28 -48,22 -50,4Z", 0, 0, WHITE), rl("M-34,8 C-20,18 12,14 34,8", 0, 0, "E3EEF3", 5), el(2, -6, 18, 15, YEL), el(-4, -11, 6, 4, "FDE59B")], (0, 0), move=lambda u: (200 + 3 * wave(u, 2), 140 + 112 * p(u) + 3 * wave(u, 2, .3)), scale=lambda u: (.42 + .7 * seg(u, .26, .56), .55 + .57 * seg(u, .26, .56)), op=lambda u: bump(u, .04, .08, .93, .99))
    for i in range(4): s.add(rl("M-16,0 C-10,-7 10,-7 16,0", 0, 0, "E6F5FD", 4), (0, 0), move=lambda u, i=i: (200 + 74 * math.cos(2 * math.pi * (u + i / 4)), 250 + 28 * math.sin(2 * math.pi * (u + i / 4))))
    s.add([rp("M-36,-6 L36,-6 C34,16 18,24 0,24 C-18,24 -34,16 -36,-6Z", 0, 0, LAV), rl("M-36,-6 L36,-6", 0, 0, LAVL, 6)], (0, 0), move=lambda u: (244, 124 - 50 * seg(u, .4, .6) + 50 * seg(u, .86, .98)), rot=lambda u: -80 * bump(u, 0, .08, .26, .4), op=lambda u: 1 - bump(u, .42, .56, .88, .98))
    bubbles(s, [(122, 280, 6), (278, 278, 6), (140, 210, 6), (262, 208, 6)], WHITE, 2); steam(s, (126, 276), 172, .8)
@scene("flambe", 1.6, .3)
def _(s):
    s.add(pan_shapes_back()); s.add(el(172, 242, 88, 14, "B9652A"))
    for i, (x, k) in enumerate([(104, .9), (136, 1.35), (172, 1.75), (208, 1.4), (240, .95)]):
        s.add([rp("M0,-86 C10,-60 30,-44 28,-16 C26,2 12,6 0,6 C-12,6 -26,2 -28,-16 C-30,-36 -8,-52 0,-86Z", x, 240, RED if i % 2 == 0 else ORANGE, k), rp("M0,-54 C6,-38 18,-28 16,-10 C14,2 8,4 0,4 C-8,4 -14,2 -16,-10 C-18,-22 -6,-34 0,-54Z", x, 240, ORANGE if i % 2 == 0 else YEL, k), rp("M0,-26 C6,-16 9,-10 8,-4 C6,3 -6,3 -8,-4 C-9,-10 -4,-16 0,-26Z", x, 240, "FFF3CC", k)], (x, 244), scale=lambda u, i=i: (1 + .07 * wave(u, 3, i * .31), 1 + .13 * wave(u, 4, i * .23)), rot=lambda u, i=i: 4 * wave(u, 2, i * .27))
    s.add(steak(172, 240, .95, "B5683F", "8A4A2A")); 
    drops(s, 172, 150, 60, 8, 70, (YEL, ORANGE), 3.2)
    s.add(pan_shapes_front()); flames(s, 334, (124, 156, 188, 220))
@scene("temper-chocolate", 2.4, .4)
def _(s):
    shadow(s, 332, 160)
    s.add([rr(40, 286, 320, 36, 8, GREY), rr(40, 280, 320, 34, 8, "F4F6FA"), line("M70,296 C100,288 120,306 160,296", "D5DBE4", 4), line("M230,302 C260,294 300,308 330,298", "D5DBE4", 4)])
    x = lambda u: 190 + 70 * wave(u)
    s.add([rp("M-124,0 C-128,-16 -90,-18 -60,-14 C-20,-22 30,-20 70,-14 C100,-18 128,-14 122,0Z", 196, 281, CHOC), rl("M-86,-9 C-40,-14 10,-13 60,-9", 196, 281, CHOCL, 5)], (196, 281), scale=lambda u: (1 + .08 * wave(u, 2), 1 + .12 * wave(u, 2, .25)))
    s.add([rp("M-34,0 C-38,-26 -6,-34 6,-32 C26,-32 38,-20 34,0Z", 0, 0, CHOC), rl("M-14,-20 C-6,-25 4,-26 12,-23", 0, 0, CHOCL, 5)], (0, 0), move=lambda u: (x(u) - 26 * math.cos(2 * math.pi * u), 276), scale=lambda u: (1, .85 + .15 * wave(u, 2)))
    s.add([rp("M-44,0 L44,0 L34,-52 L-34,-52Z", 0, 0, STEEL), rp("M-44,0 L44,0 L42,-9 L-42,-9Z", 0, 0, STEELL), rr(-12, -128, 24, 80, 11, PAN)], (0, 0), move=lambda u: (x(u), 272 - 5 * abs(wave(u, 1, .25))), rot=lambda u: 18 * math.cos(2 * math.pi * u))
    s.add([line("M330,276 L330,130", GLASS, 17), el(330, 272, 15, 15, RED), line("M330,268 L330,206", RED, 8)] + [line(f"M340,{y} L352,{y}", STEELD, 4) for y in (142, 162, 182, 202, 222)]); s.add(line("M330,216 L330,170", RED, 8), (330, 216), scale=lambda u: (1, .3 + .5 * (.5 + .5 * wave(u))))
@scene("smoke", 3.2, .4)
def _(s):
    shadow(s, 334, 140)
    s.add([rr(62, 296, 276, 26, 10, WOODD), rr(62, 292, 276, 22, 10, WOOD), el(200, 290, 112, 12, "E4E8EE")])
    s.add(fillet(200, 268, 1.25) + sprig(284, 270, .5))
    for i in range(9): s.add(el(0, 0, 30, 21, "AEB9C7"), (0, 0), move=lambda u, i=i: (200 + (52 + i % 3 * 13) * math.cos(2 * math.pi * (u + i / 9)), 212 - 16 * (i % 4) + 12 * math.sin(2 * math.pi * (u * 2 + i / 5))), op=lambda u, i=i: .42 + .14 * wave(u, 1, i / 9))
    s.add([path("M84,290 C80,170 140,118 200,118 C260,118 320,170 316,290Z", GLASS, 38), line("M84,290 C80,170 140,118 200,118 C260,118 320,170 316,290", "B7CDE0", 7), line("M108,250 C108,196 132,160 162,146", WHITE, 9), el(200, 106, 15, 13, STEELD)])
    s.add([line("M340,280 C366,276 372,250 366,226", STEELD, 9), rr(350, 178, 30, 52, 8, PAN), rr(354, 168, 22, 14, 4, STEEL)])
    s.add(line("M365,160 C356,148 374,138 365,122", STEAM, 8), (365, 160), move=lambda u: (0, 8 - 24 * ph(u, 0, 2)), op=lambda u: bump(ph(u, 0, 2), .05, .35, .6, .95))

# ---------- 11. sauces and liquids ----------
def into_pan(name, liquid, vessel, x, y, angle, w, extra=None, secs=2.8, light=None):
    def inside(s):
        f = lambda u: bump(u, .22, .7, .93, 1)
        s.add(el(172, 240, 94, 17, liquid), (172, 242), scale=lambda u: .35 + .65 * f(u), op=lambda u: bump(u, .2, .26, .94, 1))
        if extra: s.add(extra)
        if light: s.add([rl("M-40,0 C-20,-9 10,8 38,-2", 172, 242, light, 5)], (172, 242), scale=lambda u: .4 + .6 * f(u), op=lambda u: bump(u, .3, .4, .93, .99))
        stream(s, x, y, 240, w, liquid, .16, .76)
        s.add(vessel, (0, 0), move=lambda u: (x + 4, y), rot=lambda u: angle * .34 + angle * .66 * bump(u, 0, .16, .74, .92))
    pan_scene(name, secs, .5, inside, smoke=False)
into_pan("pour-stock", STOCK, jug(STOCK), 160, 108, -60, 14, onion(118, 238) + onion(214, 236) + [el(150, 244, 14, 8, ORANGE), el(150, 243, 7, 4, ORL), el(236, 242, 13, 7, ORANGE), el(236, 241, 6, 3, ORL)], light="F3C987")
into_pan("add-tomato-sauce", RED, [rr(-2, 0, 72, 16, 6, STEEL), rr(-6, 14, 80, 92, 14, GLASS), rr(0, 22, 68, 78, 10, RED), rr(-6, 44, 80, 38, 2, CREAM)] + tomato(34, 63, .3), 152, 104, -104, 24, onion(112, 236) + onion(232, 236), light="F59A86")
@scene("add-cream", 2.8, .6)
def _(s):
    shadow(s, 290); pot_back(s, "F4B55A")
    a = lambda u: bump(u, .2, .34, .92, .99)
    s.add([rl("M-54,2 C-54,-14 50,-16 54,0 C54,11 -24,13 -26,3 C-26,-5 18,-6 20,0", 200, 200, WHITE, 7)], (200, 200), scale=lambda u: .3 + .7 * bump(u, .2, .7, .94, 1), op=a, rot=lambda u: 4 * wave(u))
    stream(s, 206, 100, 200, 9, WHITE, .16, .74)
    s.add(jug(WHITE, LAVL, .84), (0, 0), move=lambda u: (209, 100), rot=lambda u: -20 - 40 * bump(u, 0, .16, .72, .9))
    pot_front(s); steam(s, (128, 280), 160, .7)
@scene("whisk-sauce", 1.4, .3)
def _(s):
    saucepan_back(s, "E9B75E")
    for k in (1, .55): s.add(rl("M-66,0 C-66,-15 66,-15 66,0 C66,11 -40,13 -54,4", 190, 212, "FBE0A4", 6, k), (190, 212), rot=lambda u: 4 * wave(u, 2))
    circle(s, balloon(0, 0, 172), 190, 226, 40, 7, n=2); saucepan_front(s); flames(s, 344, (130, 170, 210, 250)); steam(s, (110, 274), 170, .7)
@scene("thicken-sauce", 3.0, .72)
def _(s):
    saucepan_back(s, "B9652A")
    up = lambda u: bump(u, .46, .66, .86, .99)
    stream(s, 140, 112, 210, 8, WHITE, .06, .4)
    s.add([rl("M-22,0 C-10,-6 10,5 24,-1", 140, 212, "F3E0C6", 6)], (140, 212), op=lambda u: bump(u, .1, .18, .4, .54), scale=lambda u: .5 + .6 * seg(u, .1, .4))
    s.add([rp("M0,0 L-54,0 L-48,40 C-46,46 -42,48 -36,48 L-18,48 C-12,48 -8,46 -6,40Z", 0, 0, LAVL), rp("M-2,2 L-52,2 L-51,10 L-3,10Z", 0, 0, WHITE)], (0, 0), move=lambda u: (138, 112), rot=lambda u: 14 + 50 * bump(u, 0, .06, .38, .5), op=lambda u: 1 - bump(u, .46, .54, .9, .99))
    for i, dx in enumerate((-14, 0, 14)): s.add(rr(-6, 0, 12, 74, 6, "B9652A"), (0, 0), move=lambda u, dx=dx: (206 + dx, 206 - 84 * up(u)), scale=lambda u, i=i: (1 + .15 * wave(u, 3, i * .3), .1 + 1.0 * up(u) - (.35 if i != 1 else 0) * bump(u, .7, .8, .84, .92)), op=lambda u: bump(u, .48, .52, .92, .98))
    s.add([line("M10,-6 L74,-112", WOOD, 14), el(0, 0, 32, 17, WOODD), el(0, -2, 30, 14, "B9652A"), el(-8, -5, 11, 3, "E3A06A")], (0, 0), move=lambda u: (206 + 26 * math.cos(6 * math.pi * u) * (1 - up(u)), 214 - 88 * up(u) + 5 * math.sin(6 * math.pi * u) * (1 - up(u))))
    saucepan_front(s); flames(s, 344, (130, 170, 210, 250))
@scene("blend-sauce", 1.4, .3)
def _(s):
    pot_back(s, RED)
    for k in (1, .55): s.add(rl("M-66,0 C-66,-15 66,-15 66,0 C66,11 -40,13 -54,4", 200, 201, "F59A86", 6, k), (200, 201), move=lambda u, k=k: (3 * wave(u, 2, k), 0), scale=lambda u: (1 + .04 * wave(u, 3), 1))
    j = lambda u: (200 + 22 * wave(u), 204 + 5 * wave(u, 2) + 1.2 * wave(u, 8))
    s.add([rr(-11, -112, 22, 112, 8, STEEL), rr(-11, -112, 8, 112, 4, STEELL), rp("M-11,-14 L11,-14 L25,6 L-25,6Z", 0, 0, STEELD), rr(-22, -196, 44, 92, 20, LAV), rr(6, -196, 16, 92, 10, LAVD), rr(-9, -176, 12, 28, 6, YEL), rr(-22, -120, 44, 14, 6, PAN)], (0, 0), move=j, rot=lambda u: 5 * wave(u, 1, .2))
    s.add([el(200, 214, 70, 8, RED)]); pot_front(s); drops(s, 200, 198, 172, 6, 80, ("F2806A",), 4); shadow(s, 296)
@scene("strain-sauce", 2.6, .5)
def _(s):
    shadow(s, 340); bowl_back(s, y=250, contents="C4582F")
    for i, x in enumerate((166, 186, 206, 226)): s.add(rr(x - 4, 204, 8, 48, 4, "C4582F"), (x, 204), op=lambda u: bump(u, .2, .28, .84, .94), scale=lambda u, i=i: (1 + .22 * wave(u, 4, i * .3), 1))
    s.add([line("M96,170 L30,160", WOOD, 13)])
    s.add([rp("M100,170 C108,208 152,214 196,214 C240,214 284,208 290,170Z", 0, 0, "C4582F")], (196, 214), scale=lambda u: (.9, .1 + .7 * bump(u, .16, .5, .8, .98)))
    s.add(onion(160, 194) + pepper(200, 198) + leaf(236, 192, .8), (196, 200), op=lambda u: bump(u, .3, .4, .92, .99))
    s.add([rp("M96,170 C100,216 150,222 194,222 C240,222 288,216 292,170Z", 0, 0, STEELL, o=35), line("M96,170 C100,216 150,222 194,222 C240,222 288,216 292,170", STEELD, 6), line("M92,170 L298,170", STEEL, 8)] + [line(f"M{x},174 L{194 + (x - 194) * .6},{218 - abs(x - 194) * .12}", STEEL, 2.5) for x in range(116, 290, 18)] + [line(f"M{104 + i * 6},{184 + i * 12} L{284 - i * 6},{184 + i * 12}", STEEL, 2.5) for i in range(3)])
    stream(s, 194, 90, 190, 20, "C4582F", .12, .74)
    s.add([line("M112,14 L176,14", PAN, 14), rp("M0,0 L112,0 L108,58 C107,66 102,70 94,70 L18,70 C10,70 5,66 4,58Z", 0, 0, STEEL), rp("M90,0 L112,0 L108,58 C107,66 102,70 94,70 L74,70 C88,64 90,36 90,0Z", 0, 0, STEELD), rp("M2,2 L110,2 L109,12 L3,12Z", 0, 0, "C4582F")], (0, 0), move=lambda u: (198, 88), rot=lambda u: -12 - 40 * bump(u, 0, .12, .72, .92), scale=.92)
    bowl_front(s, 250)
@scene("pour-sauce", 2.8, .55)
def _(s):
    plate_back(s); s.add([el(196, 268, 92, 22, "FFFDF6")] + leg(206, 242, 1.2) + floret(302, 256, 1.0))
    f = lambda u: bump(u, .22, .66, .93, .99)
    s.add([rp("M-54,2 C-50,-22 -16,-32 14,-30 C44,-26 58,-8 50,8 C48,28 38,30 34,10 C28,2 20,6 14,22 C8,36 -4,30 -6,12 C-12,2 -20,8 -26,22 C-34,28 -40,20 -38,8 C-46,12 -54,8 -54,2Z", 194, 230, "8A4A24"), rl("M-28,-12 C-14,-20 2,-22 16,-20", 194, 230, "C9824E", 5)], (194, 202), scale=lambda u: (.35 + .65 * f(u), .2 + .8 * f(u)), op=lambda u: bump(u, .2, .26, .93, .99))
    stream(s, 192, 104, 212, 12, "8A4A24", .14, .72)
    s.add([rl("M96,10 C132,2 134,50 96,48", 0, 0, LAVD, 10), rp("M0,0 C20,10 60,2 98,0 C104,40 84,62 56,62 C28,62 12,40 0,0Z", 0, 0, LAV), rp("M6,6 C30,12 66,6 97,4 L98,14 C70,16 34,20 10,16Z", 0, 0, "8A4A24"), rr(34, 58, 44, 12, 5, LAVD)], (0, 0), move=lambda u: (194, 102), rot=lambda u: -14 - 34 * bump(u, 0, .14, .7, .9))
def salad(s): s.add(leaf(136, 210, 1.6) + leaf(262, 210, 1.6) + leaf(200, 200, 1.8) + leaf(168, 216, 1.4) + leaf(232, 216, 1.4) + tomato(160, 202, .34, False) + tomato(240, 200, .34, False) + cuc(204, 17, 17, 210))
def drizzling(name, c, body, base, sway=40, run=96):
    @scene(name, 2.4, .3)
    def _(s):
        base(s)
        dx = lambda u: sway * wave(u)
        s.add(rr(-3.5, 0, 7, run, 3.5, c), (0, 0), move=lambda u: (200 + dx(u), 110), scale=lambda u: (1 + .15 * wave(u, 3), 1))
        s.add(body, (0, 0), move=lambda u: (200 + dx(u), 108), rot=lambda u: -116 + 5 * wave(u, 1, .25))
        if base is not plated: bowl_front(s)
def zig(s, y, c, w=6): s.add(rl("M-70,2 C-56,-14 -44,16 -28,0 C-14,-14 0,16 16,0 C30,-14 44,14 66,-2", 200, y, c, w), (200, y), scale=lambda u: 1 + .03 * wave(u, 2))
def salad_bowl(s): shadow(s); bowl_back(s, contents=GREEND); salad(s); zig(s, 208, "E9C46A", 7)
def plated(s): plate_back(s); s.add(sum([[el(x, y, 36, 15, REDD), el(x, y - 2, 34, 13, "F2806A"), el(x - 10, y - 3, 7, 3, "D9482F"), el(x + 10, y - 1, 7, 3, "D9482F")] for x, y in ((130, 278), (200, 284), (270, 278))], []) + sum([[el(x, y, 34, 15, "E6E9EE"), el(x, y - 3, 33, 13, WHITE)] for x, y in ((165, 270), (235, 270))], []) + leaf(150, 256, 1.0) + leaf(222, 256, 1.0)); zig(s, 268, OIL)
drizzling("drizzle-dressing", "E9C46A", bottle("E9C46A", RED, WHITE, .9), salad_bowl)
drizzling("drizzle-oil", OIL, bottle(OIL, GREEND, CREAM, .9), plated, run=154)

# ---------- 12. dough and pastry ----------
@scene("sift-flour", 1.6, .3)
def _(s):
    shadow(s); bowl_back(s, contents=WHITE)
    s.add([rp("M-70,6 C-40,-26 40,-26 70,6 C40,14 -40,14 -70,6Z", 200, 214, WHITE), rl("M-28,-8 C-12,-14 8,-15 24,-10", 200, 214, GREY, 4)])
    drops(s, 200, 130, 206, 26, 74, (WHITE, "DCE3EC", "E9EEF4"), 3.6, loops=2)
    k = lambda u: (7 * wave(u, 4), 1.5 * wave(u, 8))
    s.add([line("M282,92 L368,72", WOOD, 13), rp("M112,88 C116,128 160,136 200,136 C240,136 284,128 288,88Z", 0, 0, STEELL, o=70), rp("M122,92 C140,74 170,66 204,68 C240,68 264,78 278,92 C272,112 240,124 200,124 C160,124 128,112 122,92Z", 0, 0, WHITE), rl("M-30,0 C-12,-8 10,-9 28,-5", 200, 84, GREY, 4), line("M112,88 C116,128 160,136 200,136 C240,136 284,128 288,88", STEELD, 5), line("M106,88 L294,88", STEEL, 9)] + [line(f"M{x},94 L{200 + (x - 200) * .7},{133 - abs(x - 200) * .1}", STEEL, 2.5) for x in range(130, 280, 20)], move=k)
    bowl_front(s)
@scene("activate-yeast", 3.0, .6)
def _(s):
    shadow(s, 334, 100)
    f = lambda u: bump(u, .26, .74, .92, 1)
    s.add([line("M272,196 C318,190 318,282 266,280", "C3D8EA", 14), rp("M118,140 L282,140 L268,312 C267,324 260,330 248,330 L152,330 C140,330 133,324 132,312Z", 0, 0, GLASS), rp("M128,226 L272,226 L264,308 C263,318 256,322 246,322 L154,322 C144,322 138,318 137,308Z", 0, 0, "E8D2A6")])
    s.add([rr(127, 176, 148, 52, 8, "F6E8CB")] + [el(x, y, a, a * .8, WHITE) for x, y, a in ((146, 184, 13), (172, 178, 16), (202, 182, 15), (232, 177, 16), (256, 184, 13), (160, 204, 9), (192, 208, 10), (224, 204, 9), (250, 208, 8))], (200, 228), scale=lambda u: (1, .06 + .94 * f(u)))
    for i, x in enumerate((156, 184, 212, 242)): s.add(el(0, 0, 6, 6, "FFF8E8"), (0, 0), move=lambda u, x=x, i=i: (x, 312 - 82 * ph(u, i * .29, 3)), op=lambda u, i=i: bump(ph(u, i * .29, 3), .04, .16, .84, .96) * bump(u, .2, .3, .92, 1))
    drops(s, 196, 98, 220, 14, 26, ("B98A4E", "D6AE74"), 3.6, lambda u: bump(u, .02, .06, .26, .34), loops=3)
    s.add([rp("M0,0 L52,0 L52,66 L0,66Z", 0, 0, YEL), rp("M0,0 L52,0 L52,10 L0,10Z", 0, 0, YELD), el(26, 38, 15, 15, WHITE), rl("M-8,4 C-6,-8 6,-8 8,4", 26, 38, WOODD, 5)], (0, 0), move=lambda u: (206, 92), rot=lambda u: -60 - 50 * bump(u, .0, .06, .24, .36), op=lambda u: 1 - bump(u, .36, .46, .93, .99))
    s.add([line("M144,160 L152,304", WHITE, 8, 75), line("M118,140 L282,140", "C3D8EA", 7)])
def dough_ball(x, y, k=1.0): return [rp("M-92,0 C-104,-60 -50,-92 0,-92 C50,-92 104,-60 92,0 C70,8 -70,8 -92,0Z", x, y, DOUGHD, k), rp("M-86,-8 C-96,-60 -48,-86 0,-86 C48,-86 94,-60 84,-12 C60,-2 -60,-2 -86,-8Z", x, y, DOUGH, k), rl("M-58,-46 C-48,-62 -32,-70 -12,-72", x, y, DOUGHL, 9, k)]
@scene("roll-dough", 2.0, .3)
def _(s):
    board_top(s)
    x = lambda u: 62 * wave(u)
    s.add([rp("M-118,-6 C-120,-74 -60,-88 4,-84 C70,-90 122,-66 118,2 C120,66 60,86 -4,82 C-70,88 -118,60 -118,-6Z", 200, 204, DOUGHD), rp("M-112,-10 C-114,-72 -58,-84 4,-80 C68,-86 116,-64 112,-2 C114,58 58,78 -4,74 C-68,80 -112,54 -112,-10Z", 200, 204, DOUGH), rl("M-74,-46 C-60,-60 -40,-64 -20,-64", 200, 204, DOUGHL, 8)], (200, 204), scale=lambda u: (1 + .03 * wave(u, 2), 1 - .02 * wave(u, 2)))
    s.add([rr(-10, -152, 20, 304, 10, WOODD), rr(-25, -108, 50, 216, 16, WOODD), rr(-25, -108, 40, 216, 14, WOOD)], (0, 0), move=lambda u: (200 + x(u), 204))
    s.add([line("M-10,-76 L-10,76", WOODL, 7)], (0, 0), move=lambda u: (200 + x(u) + 9 * math.cos(2 * math.pi * u), 204))
    for i, (a, b) in enumerate([(70, 120), (336, 160), (330, 290), (66, 250), (90, 290)]): s.add(el(a, b, 4, 3, WHITE))
@scene("stretch-dough", 2.2, .5)
def _(s):
    board(s)
    d = lambda u: .5 - .5 * math.cos(2 * math.pi * u)
    s.add([rp("M-60,-20 C-30,-30 30,-30 60,-20 C70,-10 70,14 60,20 C30,2 -30,2 -60,20 C-70,14 -70,-10 -60,-20Z", 200, 226, DOUGHD), rp("M-58,-20 C-30,-29 30,-29 58,-20 C66,-10 66,6 58,12 C30,-4 -30,-4 -58,12 C-66,6 -66,-10 -58,-20Z", 200, 226, DOUGH), rl("M-40,-16 C-20,-22 10,-23 30,-20", 200, 226, DOUGHL, 5)], (200, 214), scale=lambda u: (.95 + .95 * d(u), 1.6 - .75 * d(u)))
    for fx in (1, -1): s.add(fist(0, 0, .95, fx), (0, 0), move=lambda u, fx=fx: (200 + fx * (62 + 56 * d(u)), 222 - 6 * d(u)), rot=lambda u, fx=fx: fx * 6 * d(u))
    drops(s, 200, 246, 276, 5, 90, (WHITE,), 3)
@scene("fold-dough", 2.6, .4)
def _(s):
    board(s)
    p = lambda u: bump(u, .12, .5, .82, .98)
    s.add([rr(72, 258, 256, 22, 10, DOUGHD), rr(72, 256, 256, 18, 9, DOUGH)], (72, 270), scale=lambda u: (1 - .48 * seg(p(u), .0, 1), 1))
    s.add([rp("M0,0 C40,-10 90,-8 122,-4 C132,0 132,12 122,16 C90,18 40,18 0,18Z", 0, 0, DOUGHD), rp("M0,-1 C40,-11 90,-9 122,-5 C130,-1 130,8 122,11 C90,13 40,12 0,12Z", 0, 0, DOUGHL)], (0, 0), move=lambda u: (326 - 122 * p(u), 260 - 16 * p(u)), rot=lambda u: -178 * p(u) , scale=lambda u: (.2 + .8 * bump(u, .1, .2, .9, .98), 1 - 2 * seg(p(u), .45, .55)), op=lambda u: bump(u, .12, .16, .94, .97))
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (326 - 122 * p(u) + 122 * math.cos(math.radians(178 * p(u))), 252 - 16 * p(u) - 122 * math.sin(math.radians(178 * p(u)))), op=1)
@scene("cut-dough", 2.4, .5)
def _(s):
    board(s)
    for i in range(3):
        x = 118 + i * 82
        sh = [rp("M-41,0 L-41,-52 C-20,-62 20,-62 41,-52 L41,0Z", x, 279, DOUGHD), rp("M-41,-6 L-41,-52 C-20,-62 20,-62 41,-52 L41,-6 C20,0 -20,0 -41,-6Z", x, 279, DOUGH), rl("M-24,-44 C-12,-48 4,-49 16,-47", x, 279, DOUGHL, 6)]
        s.add(sh, (x, 279), move=lambda u, i=i: ((-16 * bump(u, .24, .36, .9, .99)) if i == 0 else (16 * bump(u, .54, .66, .9, .99)) if i == 2 else 0, 0))
    x_ = lambda u: 151 + 94 * bump(u, .36, .46, .82, .98)
    s.add([rp("M-46,-66 L46,-66 L46,0 L-46,0Z", 0, 0, STEEL), rp("M-46,-12 L46,-12 L46,0 L-46,0Z", 0, 0, STEELL), rr(-52, -92, 104, 32, 14, WOOD), rr(-52, -92, 104, 13, 6, WOODL)], (0, 0), scale=(.2, 1), move=lambda u: (x_(u) + 4, 212 + 66 * bump(u, .1, .2, .26, .36) + 66 * bump(u, .44, .52, .58, .7)))
@scene("shape-bread", 2.2, .3)
def _(s):
    board(s)
    d = lambda u: .5 - .5 * math.cos(2 * math.pi * u)
    s.add(dough_ball(200, 280, .92), (200, 280), scale=lambda u: (1.14 - .18 * d(u), .82 + .22 * d(u)))
    for fx in (1, -1):
        s.add([rl("M22,-14 L96,-84", 0, 0, SKIN, 36, 1, fx), rl("M82,-71 L112,-99", 0, 0, LAV, 48, 1, fx), rl("M78,-67 L80,-69", 0, 0, LAVL, 48, 1, fx), rp("M22,-32 C2,-40 -14,-18 -12,6 C-12,26 -8,36 2,38 C14,38 20,26 26,12 C42,0 42,-24 22,-32Z", 0, 0, SKIN, 1, fx), rl("M4,30 C2,18 4,8 8,0", 0, 0, SKIND, 4, 1, fx)], (0, 0), move=lambda u, fx=fx: (200 + fx * (112 - 20 * d(u)), 238 - 4 * d(u)), rot=lambda u, fx=fx: fx * 6 * d(u))
@scene("proof-dough", 3.4, .6)
def _(s):
    shadow(s); bowl_back(s)
    g = lambda u: bump(u, .06, .76, .93, 1)
    s.add([rp("M-82,10 C-90,-60 -40,-84 0,-84 C40,-84 90,-60 82,10 C50,24 -50,24 -82,10Z", 200, 218, DOUGHD), rp("M-78,2 C-84,-58 -38,-78 0,-78 C38,-78 82,-58 76,0 C50,14 -50,14 -78,2Z", 200, 218, DOUGH), rl("M-50,-42 C-42,-56 -28,-62 -12,-64", 200, 218, DOUGHL, 8), el(230, 176, 6, 4, DOUGHD), el(176, 190, 5, 3.4, DOUGHD), el(214, 196, 4, 3, DOUGHD)], (200, 230), scale=lambda u: (.86 + .14 * g(u), .42 + .58 * g(u)))
    bowl_front(s)
    s.add([el(88, 92, 42, 42, LAV), el(88, 92, 33, 33, WHITE), el(88, 92, 4, 4, PAN), line("M88,92 L104,92", ORANGE, 5)]); s.add(line("M88,92 L88,70", PAN, 5), (88, 92), rot=lambda u: 360 * u)
    for i, y in enumerate((150, 118, 86)): s.add(rl("M-14,10 L0,-4 L14,10", 322, y + 30, ORANGE, 8), op=lambda u, i=i: .25 + .75 * bump(ph(u, -i * .16, 3), .05, .25, .45, .7))
def croissant(x, y, k=1.0): return [rp("M-96,30 C-104,-10 -60,-52 0,-52 C60,-52 104,-10 96,30 C84,38 66,30 58,14 C40,2 -40,2 -58,14 C-66,30 -84,38 -96,30Z", x, y, "C98A3C", k), rp("M-90,22 C-94,-10 -56,-46 0,-46 C56,-46 94,-10 90,22 C80,26 68,18 60,4 C40,-8 -40,-8 -60,4 C-68,18 -80,26 -90,22Z", x, y, "E9B565", k)] + [rl(d, x, y, "C98A3C", 5, k) for d in ("M-70,-18 C-62,-8 -58,0 -58,8", "M-36,-38 C-28,-24 -26,-14 -28,-4", "M0,-46 C2,-30 2,-18 0,-6", "M36,-38 C28,-24 26,-14 28,-4", "M70,-18 C62,-8 58,0 58,8")]
@scene("egg-wash", 2.2, .4)
def _(s):
    board(s); s.add(croissant(196, 250, 1.3))
    x = lambda u: 200 + 78 * wave(u)
    s.add([rl("M-62,-10 C-44,-32 -20,-38 0,-39 C20,-38 44,-32 62,-10", 196, 250, "FFE29A", 11, 1.3)], (196, 230), op=lambda u: .72 + .2 * wave(u, 2))
    s.add([rp("M322,240 L386,240 C384,268 372,280 354,280 C336,280 324,268 322,240Z", 0, 0, LAV), el(354, 240, 32, 8, YEL)], move=(lambda u: (-4, 0)))
    s.add(brush(0, 0, "F9D978"), (0, 0), scale=1.2, move=lambda u: (x(u) + 8, 178 + .0052 * (x(u) - 196) ** 2), rot=lambda u: 8 * wave(u, 1, .25))
def swirl(x, y, n=3, k=1.0, c=WHITE, d="EADFE8"):
    out = []
    for i in range(n): w = (54 - i * 15) * k; yy = y - i * 17 * k; out += [rr(x - w, yy - 22 * k, 2 * w, 26 * k, 13 * k, d), rr(x - w, yy - 22 * k, 2 * w, 20 * k, 10 * k, c)]
    return out + [rp("M-14,0 C-12,-16 2,-20 4,-32 C16,-22 18,-8 14,0Z", x, y - n * 17 * k + 0, c, k)]
def cupcake(x, y, k=1.0): return [rp("M-52,0 L52,0 L40,62 C39,68 36,70 30,70 L-30,70 C-36,70 -39,68 -40,62Z", x, y, RED, k)] + [rl(f"M{a},8 L{a * .78},60", x, y, REDD, 5, k) for a in (-34, -12, 12, 34)] + [rp("M-58,4 C-62,-22 62,-22 58,4 C50,12 -50,12 -58,4Z", x, y, "D99A4A", k)]
@scene("pipe-cream", 2.8, .6)
def _(s):
    shadow(s, 334, 110); s.add(cupcake(200, 258, 1.05))
    for i in range(3):
        w = 56 - i * 15; y = 252 - i * 18; a = .08 + .2 * i
        s.add([rr(200 - w, y - 22, 2 * w, 27, 13, "E8D9E6"), rr(200 - w, y - 22, 2 * w, 20, 10, WHITE)], (200 - w, y), scale=lambda u, a=a: (max(.02, seg(u, a, a + .2)), 1), op=lambda u, a=a: bump(u, a, a + .02, .93, .99))
    s.add(rp("M-15,2 C-12,-16 0,-20 3,-34 C16,-22 18,-8 15,2Z", 200, 194, WHITE), (200, 196), scale=lambda u: max(.02, seg(u, .66, .78)), op=lambda u: bump(u, .66, .69, .93, .99))
    def nz(u):
        i = min(int(max(u - .08, 0) / .2), 2); a = .08 + .2 * i; w = 50 - i * 15
        x = 200 - w + 2 * w * seg(u, a, a + .2) if u < .68 else 200 - 50 * seg(u, .9, 1)
        return (x, 226 - 18 * (u - .08) / .2 if .08 < u < .68 else (226 if u <= .08 else 172 - 26 * bump(u, .72, .8, .86, 1) + 54 * seg(u, .9, 1)))
    s.add([rp("M-10,-26 L10,-26 L5,0 L-5,0Z", 0, 0, STEELD), rp("M-13,-24 L13,-24 C22,-56 44,-84 34,-116 L-34,-116 C-44,-84 -22,-56 -13,-24Z", 0, 0, LAVL), rp("M6,-24 L13,-24 C22,-56 44,-84 34,-116 L14,-116 C22,-84 12,-54 6,-24Z", 0, 0, LAV), rp("M-30,-114 C-46,-140 -30,-148 -12,-146 L14,-150 C32,-150 44,-138 30,-114Z", 0, 0, LAV), rr(-32, -122, 64, 12, 5, ORANGE)], (0, 0), move=nz, rot=lambda u: 10 + 4 * wave(u, 3))
@scene("decorate-pastry", 2.6, .6)
def _(s):
    shadow(s, 334, 110); s.add(cupcake(200, 258, 1.05) + swirl(200, 254, 3, 1.04))
    cols = (RED, YEL, GREEN, LAV, ORANGE)
    s.add([rl(f"M-5,{(i % 3 - 1) * 4} L5,{-(i % 3 - 1) * 4}", x, y, cols[i % 5], 5) for i, (x, y) in enumerate([(158, 240), (182, 246), (208, 240), (236, 246), (172, 222), (200, 226), (226, 222), (188, 206), (214, 208)])], op=lambda u: bump(u, .14, .5, .93, .99))
    for i in range(12): s.add(rl("M-5,0 L5,0", 0, 0, cols[i % 5], 5), (0, 0), move=lambda u, i=i: (152 + 96 * ((i * .618) % 1), 84 + 140 * ph(u, i / 12, 2) ** 1.5), rot=lambda u, i=i: i * 47 + 200 * ph(u, i / 12, 2), op=lambda u, i=i: bump(ph(u, i / 12, 2), .03, .12, .84, .95) * bump(u, .04, .1, .46, .54))
    c = lambda u: seg(u, .54, .72)
    s.add([rl("M2,-14 C4,-34 14,-42 26,-46", 0, 0, GREEND, 5), el(0, 0, 18, 17, "D93A4E"), el(-6, -6, 5, 4, "F9B4A6")], (0, 0), move=lambda u: (202, 60 + 98 * c(u) ** 1.3), op=lambda u: bump(u, .54, .58, .93, .99))

# ---------- 13. rice, pasta and grains ----------
def mcup(x, y, fillc, level, k=1.0, handle=1): return [line(R(f"M{46 * handle},-60 C{76 * handle},-62 {76 * handle},-18 {42 * handle},-18", x, y), "C3D8EA", 10 * k), rp("M-48,-86 L48,-86 L42,0 C41,6 37,8 32,8 L-32,8 C-37,8 -41,6 -42,0Z", x, y, GLASS, k), rp(f"M{-42 - 5 * level},{-78 * level} L{42 + 5 * level},{-78 * level} L38,-2 C37,2 34,4 30,4 L-30,4 C-34,4 -37,2 -38,-2Z", x, y, fillc, k)] + [rl(f"M-40,{yy} L-24,{yy}", x, y, RED, 4, k) for yy in (-22, -42, -62)]
@scene("measure-rice-water", 3.0, .7)
def _(s):
    shadow(s, 326, 160)
    ap = lambda a: (lambda u: bump(u, a, a + .1, .92, .99)); dy = lambda a: (lambda u: (0, -46 * (1 - seg(u, a, a + .14))))
    s.add(mcup(72, 304, "FFFDF6", .8, .86) + rice_dots(9, 46, 98, 246, 296, "DACFB4", 6, 3))
    s.add([el(68, 186, 18, 18, ORANGE), line("M62,181 L70,175 L70,197", WHITE, 6)])
    s.add([line("M146,254 L146,282", ORANGE, 8), line("M132,268 L160,268", ORANGE, 8)], (146, 268), scale=lambda u: .3 + .7 * seg(u, .06, .18), op=ap(.06))
    s.add(mcup(212, 304, WATER, .8, .86), (212, 304), op=ap(.16), move=dy(.16)); s.add(mcup(316, 304, WATER, .8, .86), (316, 304), op=ap(.36), move=dy(.36))
    s.add([el(264, 186, 18, 18, "5B9BE8"), line("M257,181 C259,173 273,175 270,184 L257,196 L272,196", WHITE, 6)], (264, 186), op=ap(.48), scale=lambda u: .4 + .6 * seg(u, .48, .6))
@scene("add-rice", 2.4, .5)
def _(s):
    pot_back(s, WATER)
    s.add([el(200, 204, 58, 9, "FFFDF6")] + rice_dots(8, 156, 244, 199, 209), (200, 204), scale=lambda u: .2 + .8 * bump(u, .24, .7, .93, 1), op=lambda u: bump(u, .22, .3, .93, 1))
    s.add(rp("M-12,0 L12,0 L16,96 L-16,96Z", 186, 104, "FFFDF6"), (186, 104), op=lambda u: bump(u, .18, .24, .7, .78), scale=lambda u: (1 + .1 * wave(u, 4), seg(u, .16, .28) + .02))
    for i in range(16): s.add(el(0, 0, 6.5, 3.2, "E0D8C4" if i % 2 else "F1EADA"), (0, 0), move=lambda u, i=i: (172 + 30 * ((i * .7548) % 1), 104 + 96 * ph(u, i / 16, 3) ** 1.5), rot=i * 40, op=lambda u, i=i: bump(ph(u, i / 16, 3), .02, .1, .86, .96) * bump(u, .18, .24, .7, .78))
    s.add([line("M88,26 L168,26", LAVD, 14), rp("M0,0 L96,0 L88,62 C87,70 82,74 74,74 L22,74 C14,74 9,70 8,62Z", 0, 0, LAV), rp("M76,0 L96,0 L88,62 C87,70 82,74 74,74 L54,74 C70,68 74,40 76,0Z", 0, 0, LAVD), rp("M2,2 L94,2 L93,12 L3,12Z", 0, 0, "FFFDF6")], (0, 0), move=lambda u: (188, 102), rot=lambda u: -12 - 44 * bump(u, 0, .16, .7, .9), scale=.94)
    pot_front(s); flames(s); steam(s, (124, 280), 162, .7)
def grain_pot(name, dots, body, n, still=.6, tails=False):
    @cutaway(name, 3.2, still, liquid="D6EAF6", top="EEF8FD")
    def _(s):
        g = lambda u: bump(u, .08, .78, .93, 1)
        s.add([rr(106, 226, 188, 70, 18, body)], (200, 298), scale=lambda u: (1, .5 + .72 * g(u)))
        for i in range(n):
            x, y = 118 + 164 * ((i * .618) % 1), ((i * .7548) % 1)
            sh = [el(0, 0, 7, 4, dots[i % len(dots)])] + ([rl("M6,-2 C12,-8 16,0 11,4", 0, 0, WHITE, 2.4)] if tails else [])
            s.add(sh, (0, 0), rot=i * 47 % 180 - 90, move=lambda u, i=i, x=x, y=y: (x + 2.5 * wave(u, 2, i * .3), 288 - (26 + 50 * g(u)) * y + 2 * wave(u, 3, i * .2)), scale=lambda u: .8 + .4 * g(u))
        bubbles(s, [(130, 216, 8), (168, 210, 8), (206, 214, 9), (244, 210, 8), (274, 216, 8)], WHITE, 3); steam(s, (140, 200, 260), 170)
grain_pot("cook-rice", ("E2D8C2", WHITE, "EFE7D6"), "FFFBF0", 20)
grain_pot("cook-quinoa", ("D9B36C", "C98F4A", "B5563A"), "F0D9A8", 22, tails=True)
@scene("fluff-rice", 1.8, .3)
def _(s):
    shadow(s, 290); pot_back(s, "FFFDF6")
    s.add([el(146, 194, 40, 18, "FFFDF6"), el(252, 194, 40, 18, "FFFDF6"), el(200, 186, 52, 24, "FFFDF6")] + rice_dots(16, 118, 284, 176, 206), (200, 206), scale=lambda u: (1, 1 + .05 * wave(u, 2)))
    l = lambda u: bump(u, .12, .4, .56, .86)
    for i in range(9): s.add(el(0, 0, 7, 3.4, WHITE if i % 3 else "E0D8C4"), (0, 0), move=lambda u, i=i: (196 + (i - 4) * 14, 182 - (30 + i * 17 % 34) * math.sin(math.pi * min(max((u - .24) / .56, 0), 1))), rot=lambda u, i=i: i * 40 + 160 * u, op=lambda u: bump(u, .24, .3, .74, .82))
    s.add(fork(0, 0, 170), (0, 0), move=lambda u: (184 + 34 * l(u), 206 - 26 * l(u)), rot=lambda u: 34 - 26 * l(u))
    pot_front(s); steam(s, (122, 280), 156)
@scene("stir-pasta", 2.0, .1)
def _(s):
    pot_back(s, "CFE8F8")
    a = lambda u: 2 * math.pi * u
    for i, (k, c) in enumerate([(1, YELD), (.78, YEL), (.56, YELD), (.36, YEL)]): s.add(rl("M-66,2 C-66,-16 66,-16 66,2 C64,14 -20,15 -44,8", 200, 201, c, 7, k), (200, 201), move=lambda u, k=k: (6 * math.cos(a(u) + k * 4), 2.5 * math.sin(a(u) + k * 4)), rot=lambda u, i=i: 5 * math.sin(a(u) + i))
    s.add([rr(-7, -160, 14, 130, 7, WOOD), rr(-7, -160, 5, 130, 2.5, WOODL), el(0, -8, 22, 28, WOOD), el(0, -8, 7, 8, WOODD)] + [rr(-22 + i * 11, 6, 6, 18, 3, WOOD) for i in range(5)] + [rl("M-24,8 C-8,-8 10,14 26,0", 0, 0, YEL, 6), rl("M-26,18 C-8,6 12,24 28,10", 0, 0, YELD, 6)], (0, 0), move=lambda u: (200 + 44 * math.cos(a(u)), 208 + 7 * math.sin(a(u))), rot=lambda u: 16 + 7 * math.cos(a(u)))
    bubbles(s, [(126, 202, 8), (276, 202, 8), (164, 211, 7), (238, 211, 7)], WHITE, 2); pot_front(s); flames(s); steam(s, (134, 270), 160)
def tongs(s, mv, op_): 
    for fx in (1, -1): s.add([rl("M0,-150 C22,-110 20,-60 16,-22 L4,0", 0, 0, STEELD if fx > 0 else STEEL, 9, 1, fx), rl("M16,-26 L3,2", 0, 0, RED, 12, 1, fx)], (0, 0), move=mv, rot=lambda u, fx=fx: 14 - fx * 5 * op_(u))
@scene("toss-pasta", 2.0, .4)
def _(s):
    s.add(pan_shapes_back()); l = lambda u: bump(u, .08, .4, .54, .9)
    s.add(el(172, 242, 94, 16, "C4452F"))
    strands = lambda x, y, c: rl("M-44,4 C-32,-16 -10,14 6,-6 C20,-18 34,2 46,-4", x, y, c, 7)
    for i, (x, y) in enumerate([(118, 240), (226, 240), (172, 244), (146, 232), (200, 232)]): s.add(strands(x, y, "F0A24E" if i % 2 else YEL), (x, y), move=lambda u, i=i: (4 * wave(u, 1, i * .2), 2 * wave(u, 2, i * .3)))
    s.add([rl("M-26,-6 C-40,20 -20,40 -34,72", 0, 0, YEL, 7), rl("M-12,-2 C-22,24 0,44 -12,80", 0, 0, "F0A24E", 7), rl("M2,0 C14,26 -8,48 6,82", 0, 0, YEL, 7), rl("M14,-2 C30,22 14,44 28,74", 0, 0, "F0A24E", 7), rl("M-24,-4 C-10,-18 10,-18 24,-4", 0, 0, YEL, 9), el(-14, 26, 6, 5, "C4452F"), el(10, 44, 6, 5, "C4452F"), el(-22, 56, 5, 4, "C4452F")], (0, -4), move=lambda u: (176 + 12 * wave(u), 236 - 84 * l(u)), scale=lambda u: (1.1 - .2 * l(u), .16 + .84 * l(u)))
    s.add([el(120, 246, 9, 4, "E8604A"), el(216, 247, 10, 4, "E8604A"), el(170, 250, 8, 3, "E8604A")] + leaf(238, 236, .55))
    tongs(s, lambda u: (176 + 12 * wave(u), 238 - 86 * l(u)), lambda u: 1 - bump(u, .02, .12, .7, .94))
    s.add(pan_shapes_front()); flames(s, 334, (124, 156, 188, 220))
@scene("cook-couscous", 3.0, .45)
def _(s):
    shadow(s); bowl_back(s, contents="EBC67A")
    g = lambda u: bump(u, .24, .8, .94, 1)
    s.add([rp("M-84,6 C-60,-34 -24,-40 0,-40 C24,-40 60,-34 84,6 C50,18 -50,18 -84,6Z", 200, 214, "EBC67A")] + [el(130 + 140 * ((i * .618) % 1), 192 + 26 * ((i * .7548) % 1), 4, 3.4, "FBE6B4" if i % 2 else "CFA04E") for i in range(26)], (200, 222), scale=lambda u: (.95 + .05 * g(u), .35 + .65 * g(u)))
    stream(s, 164, 110, 204, 10, WATER, .1, .6)
    s.add([rl("M36,-34 C44,-76 116,-76 120,-28", 0, 0, PAN, 11), rp("M0,0 L30,18 L30,44 L14,26Z", 0, 0, REDD), rp("M24,56 C22,0 40,-34 78,-34 C116,-34 134,0 132,56 C131,64 126,68 118,68 L38,68 C30,68 25,64 24,56Z", 0, 0, RED), rp("M110,-20 C126,-8 134,20 132,56 C131,64 126,68 118,68 L96,68 C116,60 122,20 110,-20Z", 0, 0, REDD), el(78, -38, 10, 8, PAN), rl("M44,30 C44,8 50,-6 60,-14", 0, 0, "F59A86", 7)], (0, 0), move=lambda u: (166, 110 - 18 * (1 - bump(u, 0, .1, .56, .76))), rot=lambda u: -10 - 24 * bump(u, 0, .1, .56, .76), scale=.92)
    bowl_front(s)
    for i, x in enumerate((110, 252, 288)): s.add(line(f"M{x},176 C{x - 14},160 {x + 14},148 {x},130", STEAM, 8), (x, 176), move=lambda u, i=i: (0, 12 - 36 * ph(u, i / 3, 2)), op=lambda u, i=i: bump(ph(u, i / 3, 2), .05, .35, .6, .95) * bump(u, .2, .34, .9, .99))

# ---------- 14. finishing and plating ----------
def dropping(s, shapes, y0, a, b, pivot=(200, 280), wob=0): s.add(shapes, pivot, move=lambda u: (0, -y0 * (1 - seg(u, a, b)) ** 1.5), op=lambda u: bump(u, a, a + .05, .92, .99), rot=lambda u: wob * (1 - seg(u, a, b)))
@scene("plate-food", 3.0, .75)
def _(s):
    plate_back(s)
    dropping(s, [el(214, 266, 84, 22, "FFFDF6"), el(212, 252, 60, 20, "FFFDF6")] + rice_dots(9, 160, 268, 242, 272), 150, .04, .24)
    dropping(s, floret(286, 252, 1.25) + floret(262, 262, 1.0), 150, .24, .42, (280, 260), 24)
    dropping(s, [el(x, y, 16, 11, ORD) for x, y in ((118, 278), (142, 286))] + [el(x, y - 2, 15, 9, ORANGE) for x, y in ((118, 278), (142, 286))], 150, .38, .54, (130, 280), -24)
    dropping(s, leg(202, 234, 1.05), 160, .54, .72, (200, 240), -16)
@scene("garnish", 2.6, .65)
def _(s):
    plate_back(s); meal(s)
    p = lambda u: bump(u, .06, .42, .8, .98)
    s.add(sprig(0, 0, .8), (0, 0), move=lambda u: (190, 92 + 84 * seg(u, .06, .42)), rot=lambda u: 14, op=lambda u: bump(u, 0, .06, .93, .99))
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (194 + 26 * seg(u, .48, .74) * (1 - seg(u, .92, 1)), 70 + 84 * seg(u, .06, .42) - 84 * seg(u, .5, .8)))
    spark(s, [(74, 170), (336, 176)])
@scene("sprinkle-herbs", 1.8, .3)
def _(s):
    plate_back(s); meal(s)
    s.add([rp("M-7,3 C-5,-6 4,-6 8,-2 C5,5 -2,6 -7,3Z", x, y, c) for x, y, c in ((160, 224, GREEN), (178, 214, GREEND), (198, 212, GREEN), (214, 222, GREEND), (186, 230, GREEN), (140, 262, GREEND), (228, 252, GREEN), (244, 266, GREEND), (168, 272, GREEN))])
    for i in range(12): s.add(rp("M-7,3 C-5,-6 4,-6 8,-2 C5,5 -2,6 -7,3Z", 0, 0, GREEN if i % 2 else GREEND), (0, 0), move=lambda u, i=i: (196 + (((i * .7548) % 1) - .5) * 110 * (.3 + .7 * ph(u, i / 12)), 98 + 142 * ph(u, i / 12) ** 1.5), rot=lambda u, i=i: i * 60 + 240 * ph(u, i / 12), op=lambda u, i=i: bump(ph(u, i / 12), .03, .1, .86, .95))
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (196 + 9 * wave(u, 4), 92 + 3 * wave(u, 4, .25)))
def wedge(x, y, k=1.0): return [rp("M-38,-10 C-30,26 30,26 38,-10Z", x, y, YELD, k), rp("M-32,-9 C-25,18 25,18 32,-9Z", x, y, "FFF6CF", k), rp("M-26,-9 C-20,11 20,11 26,-9Z", x, y, YEL, k), rl("M0,-6 L0,4", x, y, "FBE9A8", 3, k), rl("M-10,-6 L-7,2", x, y, "FBE9A8", 3, k), rl("M10,-6 L7,2", x, y, "FBE9A8", 3, k)]
@scene("lemon-wedge", 2.6, .65)
def _(s):
    plate_back(s); s.add(fillet(176, 254, 1.25) + sprig(258, 240, .8))
    s.add(wedge(0, 0, 1.15), (0, 0), move=lambda u: (286, 96 + 162 * seg(u, .06, .42)), rot=lambda u: -18, op=lambda u: bump(u, 0, .06, .93, .99))
    s.add(pinch(0, 0, .9), (0, 0), move=lambda u: (290, 78 + 162 * seg(u, .06, .42) - 162 * seg(u, .5, .82)))
    spark(s, [(76, 170), (166, 156)])
@scene("final-seasoning", 1.8, .3)
def _(s):
    plate_back(s); s.add(steak(196, 256, 1.35, "A5623C", "7A4024") + [rl(d, 196, 256, "7A4024", 7, 1.3) for d in ("M-34,-14 L-22,6", "M-6,-18 L6,4", "M22,-20 L34,2")] + floret(306, 256, .95))
    s.add([rr(196 + a, 256 + b, 6, 5, 1.5, WHITE) for a, b in ((-56, -10), (-38, -22), (-14, -26), (8, -20), (30, -26), (50, -14), (-24, -8), (16, -4), (-46, 4), (40, 2))])
    for i in range(12): s.add(rr(-3.5, -3, 7, 6, 1.5, WHITE if i % 3 else "C9D5E2"), (0, 0), move=lambda u, i=i: (200 + (((i * .7548) % 1) - .5) * 120 * (.25 + .75 * ph(u, i / 12)), 98 + 136 * ph(u, i / 12) ** 1.5), rot=i * 50, op=lambda u, i=i: bump(ph(u, i / 12), .03, .1, .86, .95))
    s.add(pinch(0, 0, .95), (0, 0), move=lambda u: (200 + 8 * wave(u, 4), 92 + 3 * wave(u, 4, .25)))
@scene("wipe-plate", 2.4, .3)
def _(s):
    s.add([el(200, 208, 162, 162, "17171A", 7), el(200, 202, 160, 160, LAVD), el(200, 198, 160, 160, LAV), el(200, 198, 112, 112, LAVL)])
    s.add([el(200, 204, 74, 62, "FFFDF6")] + leg(214, 192, .95) + floret(238, 238, 1.1))
    A = lambda u: math.radians(-150 + 120 * (seg(u, .06, .6) - seg(u, .74, .98)))
    for i, d in enumerate((-128, -104, -78, -52)): s.add(el(200 + 136 * math.cos(math.radians(d)), 198 + 136 * math.sin(math.radians(d)), 11 - i % 2 * 3, 8, "8A4A24"), op=lambda u, i=i: 1 - bump(u, .14 + .1 * i, .19 + .1 * i, .93, .99))
    s.add([rp("M-34,-12 C-20,-26 20,-26 34,-14 C40,2 30,20 12,18 C-6,24 -34,18 -36,4Z", 0, 0, PAPERD), rp("M-32,-14 C-20,-27 20,-27 32,-16 C36,-2 28,12 12,11 C-6,16 -30,10 -33,0Z", 0, 0, PAPER), rl("M-20,-6 C-6,-12 8,-12 20,-6", 0, 0, RED, 4)] + fist(8, -14, .82), (0, 0), move=lambda u: (200 + 138 * math.cos(A(u)), 198 + 138 * math.sin(A(u)) - 16 * bump(u, .62, .72, .84, .98)))
@scene("slice-dish", 1.6, .02)
def _(s):
    board(s)
    for i in range(3): s.add([rp("M-17,0 C-22,-30 -20,-68 0,-70 C20,-68 22,-30 17,0Z", 216 + i * 44, 279, "8A4A2A"), rp("M-13,-5 C-17,-30 -15,-61 0,-63 C15,-61 17,-30 13,-5Z", 216 + i * 44, 279, "E9A08E"), rl("M-3,-46 C3,-38 -3,-28 2,-18", 216 + i * 44, 279, "F6CFC6", 4)], (216 + i * 44, 279), move=lambda u: (-44 + 44 * seg(u, .5, .9), 0), op=(lambda u: 1 - seg(u, .5, .85)) if i == 2 else 1, rot=8)
    s.add([rp("M-128,-20 C-132,-62 -84,-76 -40,-74 L0,-72 L0,0 L-100,0 C-120,0 -127,-8 -128,-20Z", 200, 279, "8A4A2A"), rp("M-120,-26 C-120,-58 -80,-69 -40,-67 L0,-66 L0,-30 C-40,-24 -90,-20 -120,-26Z", 200, 279, "A9633C"), rl("M-96,-46 C-84,-56 -66,-58 -48,-58", 200, 279, "D39A70", 7)] + [line(f"M{x},206 L{x - 8},278", CREAM, 4) for x in (104, 140, 176)])
    s.add(KNIFE, (201, 268), move=lambda u: (4 * wave(u, 6) * bump(u, .5, .6, .9, 1), 8 - 60 * bump(u, .08, .4, .52, .98)))
    steam(s, (110, 262), 186, .7)

# ---------- 15. food safety ----------
@scene("wash-hands", 1.8, .3)
def _(s):
    s.add([el(200, 316, 140, 22, STEELD), el(200, 312, 132, 17, WATER)])
    tap(s, 300, 18)
    r = lambda u: 9 * wave(u, 2)
    s.add([rl("M-30,34 L-104,98", 0, 0, SKIND, 38), rl("M-86,83 L-120,112", 0, 0, LAVD, 50), rp("M-40,22 C-46,-4 -22,-26 0,-32 C16,-40 46,-46 52,-36 C56,-26 40,-20 28,-14 C42,-14 50,-6 44,2 C40,12 14,30 -4,38 C-20,46 -36,38 -40,22Z", 0, 0, SKIND)], (0, 0), move=lambda u: (188 - r(u), 214 + r(u) * .5), scale=1.12)
    s.add([rl("M30,34 L104,98", 0, 0, SKIN, 38), rl("M86,83 L120,112", 0, 0, LAV, 50), rl("M82,79 L84,81", 0, 0, LAVL, 50), rp("M40,22 C46,-4 22,-26 0,-32 C-16,-40 -46,-46 -52,-36 C-56,-26 -40,-20 -28,-14 C-42,-14 -50,-6 -44,2 C-40,12 -14,30 4,38 C20,46 36,38 40,22Z", 0, 0, SKIN), rl("M-24,-14 L2,-4", 0, 0, SKIND, 4), rl("M-32,4 L-6,12", 0, 0, SKIND, 4)], (0, 0), move=lambda u: (212 + r(u), 214 + r(u) * .5), scale=1.12)
    for i, (x, y, a) in enumerate([(150, 196, 16), (174, 178, 13), (232, 180, 15), (254, 204, 13), (202, 240, 17), (166, 230, 11), (238, 234, 12)]): s.add([el(x, y, a, a, SOAP), el(x - a * .3, y - a * .3, a * .25, a * .2, WHITE)], (x, y), scale=lambda u, i=i: .8 + .25 * wave(u, 2, i * .23))
    for i, x in enumerate((130, 160, 250, 278)): s.add([el(0, 0, 9, 9, SOAP), el(-3, -3, 2.4, 2, WHITE)], (0, 0), move=lambda u, i=i, x=x: (x + 7 * wave(u, 1, i * .3), 190 - 84 * ph(u, i * .27)), op=lambda u, i=i: bump(ph(u, i * .27), .05, .2, .7, .9))
@scene("put-on-gloves", 2.8, .65)
def _(s):
    p = lambda u: bump(u, .1, .6, .88, .99)
    s.add([rl("M0,120 L0,24", 200, 206, SKIN, 62, 1.35), rr(146, 330, 108, 60, 12, LAV), rr(146, 330, 108, 16, 8, LAVL)] + palm(200, 196, 1.5))
    G, GD = "5B9BE8", "3F7CC7"
    g = palm(0, 0, 1.62, 1, G, GD)[1:]
    s.add([rr(-52, 30, 104, 82, 16, G), rr(-56, 100, 112, 17, 8, GD)] + g, (0, 0), move=lambda u: (200, 60 + 136 * p(u)), op=lambda u: 1)
    for fx in (1, -1): s.add([rl(f"M0,-14 L0,14", 200 + fx * 104, 200, ORANGE, 8), rl("M-10,6 L0,18 L10,6", 200 + fx * 104, 200, ORANGE, 8)], (200 + fx * 104, 200), move=lambda u: (0, 26 * ph(u, 0, 3) - 10), op=lambda u: bump(ph(u, 0, 3), .05, .3, .6, .95) * bump(u, .06, .12, .56, .66))
@scene("sanitize-counter", 2.4, .35)
def _(s):
    s.add([rr(20, 276, 360, 26, 8, "F4F6FA"), rr(20, 292, 360, 12, 5, GREY), rr(36, 304, 328, 70, 6, LAVL), rr(196, 312, 6, 56, 2, LAV)])
    sp = lambda u: bump(u, .02, .08, .3, .38)
    for i in range(10): s.add(el(0, 0, 5, 5, WATER), (0, 0), move=lambda u, i=i: (136 + (30 + 74 * ((i * .618) % 1)) * ph(u, i / 10, 5) + 4, 150 + (30 + 92 * ((i * .7548) % 1)) * ph(u, i / 10, 5)), scale=lambda u, i=i: .5 + ph(u, i / 10, 5), op=lambda u, i=i: sp(u) * bump(ph(u, i / 10, 5), .03, .12, .8, .96))
    for i, x in enumerate((196, 224, 252, 280, 306)): s.add([el(x, 276, 11, 4, WATER)], op=lambda u, i=i: bump(u, .14, .24, .46 + .07 * (4 - i), .52 + .07 * (4 - i)))
    s.add([rr(52, 186, 62, 92, 16, GREEN), rr(52, 186, 20, 92, 10, GREENL), rr(56, 214, 54, 34, 4, WHITE), line("M83,221 L83,241", GREEN, 6), line("M73,231 L93,231", GREEN, 6), rr(72, 158, 22, 32, 4, GREEND), rp("M62,136 L126,136 L132,150 L110,160 L66,160Z", 0, 0, PAN)])
    s.add(rp("M104,158 L114,158 L118,184 L108,182Z", 0, 0, ORANGE), (108, 158), rot=lambda u: 16 * abs(wave(u, 3)) * sp(u))
    x = lambda u: 316 - 116 * seg(u, .44, .66) + 116 * seg(u, .72, .92)
    s.add([rp("M-46,2 C-48,-18 48,-18 46,2 L42,14 L-42,14Z", 0, 0, YELD), rp("M-46,-2 C-48,-20 48,-20 46,-2 L42,8 L-42,8Z", 0, 0, YEL)] + fist(2, -20, .86), (0, 0), move=lambda u: (x(u), 262 - 14 * (1 - bump(u, .38, .46, .9, .99))))
    s.add(rp("M0,-16 Q3,-3 16,0 Q3,3 0,16 Q-3,3 -16,0 Q-3,-3 0,-16Z", 170, 236, YEL), (170, 236), scale=lambda u: .2 + .8 * bump(u, .7, .8, .92, .99), op=lambda u: bump(u, .7, .76, .92, .99))
@scene("clean-knife", 2.0, .3)
def _(s):
    x = lambda u: 146 + 62 * wave(u)
    s.add(knife_side(40, 246, 1.22))
    s.add([el(x_, y_, r_, r_, SOAP) for x_, y_, r_ in ((92, 224, 9), (124, 212, 12), (160, 206, 10), (196, 204, 12), (142, 230, 8), (182, 230, 9))], op=lambda u: .7 + .3 * wave(u, 2))
    s.add([rr(-40, -26, 80, 52, 14, YEL), rr(-40, -26, 80, 18, 8, GREEN), el(-20, 8, 4, 3, YELD), el(2, 14, 5, 3.4, YELD), el(20, 6, 4, 3, YELD)] + fist(4, -26, .92), (0, 0), move=lambda u: (x(u), 204 - 12 * (x(u) - 146) / 62), rot=-8)
    for i, a in enumerate((96, 150, 206)): s.add([el(0, 0, 8, 8, SOAP), el(-2.6, -2.6, 2.2, 1.8, WHITE)], (0, 0), move=lambda u, i=i, a=a: (a + 6 * wave(u, 1, i * .3), 270 + 50 * ph(u, i * .33)), op=lambda u, i=i: bump(ph(u, i * .33), .05, .2, .7, .92))
    spark(s, [(268, 158), (70, 170)])
@scene("clean-board", 2.0, .3)
def _(s):
    board_top(s)
    a = lambda u: 2 * math.pi * u
    s.add([el(x, y, r, r * .8, SOAP) for x, y, r in ((120, 160, 20), (150, 144, 15), (240, 150, 18), (280, 190, 22), (260, 236, 17), (150, 240, 20), (110, 214, 15), (200, 252, 16), (204, 138, 14))], (200, 200), rot=lambda u: 4 * wave(u))
    s.add([el(x, y, r, r * .8, WHITE, 80) for x, y, r in ((116, 156, 7), (236, 146, 6), (274, 184, 8), (146, 234, 7))])
    s.add([rr(-46, -30, 92, 60, 16, YEL), rr(-46, -30, 92, 20, 10, GREEN), el(-22, 10, 5, 3.4, YELD), el(4, 16, 5, 3.4, YELD), el(26, 8, 5, 3.4, YELD)] + fist(4, -22, 1.05), (0, 0), move=lambda u: (190 + 58 * math.cos(a(u)), 212 + 34 * math.sin(a(u))), rot=lambda u: 6 * math.sin(a(u)))
    for i, (x, y) in enumerate([(70, 130), (330, 260), (316, 116)]): s.add([el(x, y, 10, 10, SOAP), el(x - 3, y - 3, 2.6, 2.2, WHITE)], (x, y), scale=lambda u, i=i: .7 + .35 * wave(u, 1, i * .3))
@scene("separate-raw", 2.8, .6)
def _(s):
    b = lambda x, c, d, l: [rr(x, 214, 150, 24, 11, d), rr(x, 208, 150, 22, 11, c), rl("M0,0 L36,0", x + 18, 219, l, 4)]
    s.add([el(104, 246, 82, 8, "17171A", 9), el(296, 246, 82, 8, "17171A", 9)])
    for x0, col, sg, a in ((29, (RED, REDD, "F59A86"), -1, .04), (221, (GREEN, GREEND, GREENL), 1, .04)):
        food = drum(x0 + 75, 178, 1.05) if sg < 0 else leg(x0 + 82, 176, .9)
        s.add(b(x0, *col) + food, (x0 + 75, 210), move=lambda u, sg=sg: (-sg * 26 * (1 - bump(u, .06, .34, .88, .99)), 0))
    s.add([line(f"M200,{y} L200,{y + 14}", LAVD, 7) for y in range(110, 300, 28)], (200, 200), op=lambda u: bump(u, .22, .36, .88, .98))
    s.add([rp("M0,-26 L26,20 C28,24 26,26 22,26 L-22,26 C-26,26 -28,24 -26,20Z", 104, 294, RED), rl("M0,-10 L0,6", 104, 294, WHITE, 7), el(104, 311, 4, 4, WHITE)], (104, 300), scale=lambda u: .2 + .8 * bump(u, .36, .46, .9, .98), op=lambda u: bump(u, .36, .42, .9, .98))
    s.add([el(296, 298, 23, 23, GREEN), line("M285,298 L293,306 L308,290", WHITE, 7)], (296, 298), scale=lambda u: .2 + .8 * bump(u, .46, .56, .9, .98), op=lambda u: bump(u, .46, .52, .9, .98))
    steam(s, (276, 312), 132, .7)
@scene("store-leftovers", 2.8, .6)
def _(s):
    shadow(s, 330, 130)
    s.add([rp("M76,206 L324,206 L306,310 C304,320 298,324 288,324 L112,324 C102,324 96,320 94,310Z", 0, 0, GLASS)])
    s.add([rp("M96,250 C120,226 160,236 200,230 C246,224 280,238 304,248 L296,304 C294,312 290,314 284,314 L116,314 C110,314 106,312 104,304Z", 0, 0, "FFFDF6"), el(140, 250, 22, 13, "C4582F"), el(206, 246, 26, 14, "C4582F"), el(262, 252, 20, 12, "C4582F")] + floret(174, 240, .9) + floret(238, 238, .9) + pepper(120, 264) + rice_dots(8, 120, 280, 272, 304))
    s.add([line("M100,222 L112,300", WHITE, 9, 80), line("M76,206 L324,206", "C3D8EA", 7)])
    p = lambda u: bump(u, .16, .44, .84, .98)
    s.add([rr(62, 176, 276, 34, 12, ORANGE), rr(62, 196, 276, 14, 6, ORD), rr(96, 170, 208, 14, 7, ORL)], (200, 206), move=lambda u: (0, -86 * (1 - p(u)) + 3 * bump(u, .42, .46, .47, .52)), rot=lambda u: -7 * (1 - p(u)))
    for fx in (1, -1): s.add([rr(200 + fx * 128 - 14, 196, 28, 38, 7, ORD)], (200 + fx * 128, 198), scale=lambda u: (1, .1 + .9 * bump(u, .48, .58, .8, .86)), op=lambda u: bump(u, .46, .5, .82, .86))
@scene("refrigerate", 3.0, .4)
def _(s):
    shadow(s, 356, 110)
    s.add([rr(98, 34, 204, 318, 22, STEELD), rr(98, 34, 190, 318, 22, STEELL), rr(116, 52, 168, 282, 12, "DDF0FB"), rr(116, 132, 168, 6, 2, "A9CFE6"), rr(116, 214, 168, 6, 2, "A9CFE6"), rr(116, 286, 168, 48, 8, "BFE0F2")])
    s.add([rr(132, 82, 28, 50, 6, WHITE), rp("M132,84 L146,66 L160,84Z", 0, 0, WATER), rr(132, 98, 28, 14, 0, "5B9BE8")] + cube(196, 118, 28, YEL, YELD) + tomato(248, 112, .42) + leaf(156, 302, 1.0) + carrot(230, 308, .42))
    p = lambda u: seg(u, .2, .48)
    s.add([rr(-46, -34, 92, 32, 7, GLASS), rr(-40, -26, 80, 20, 4, "E3A35C"), rr(-50, -42, 100, 13, 6, ORANGE)], (0, 0), move=lambda u: (200 + 110 * (1 - p(u)), 214 + 40 * (1 - p(u))), scale=lambda u: 1.25 - .25 * p(u), op=lambda u: bump(u, .1, .18, .94, .99))
    d = lambda u: 1 - bump(u, .02, .16, .56, .76)
    s.add([rr(98, 34, 204, 318, 22, LAVD), rr(98, 34, 196, 318, 22, LAV), line("M98,140 L300,140", LAVD, 5), rr(270, 80, 11, 44, 5, CREAM), rr(270, 160, 11, 70, 5, CREAM), line("M116,58 L116,118", LAVL, 8)], (98, 190), scale=lambda u: (max(.001, .02 + .98 * d(u)), 1), op=lambda u: 1)
@scene("check-temperature", 2.8, .65)
def _(s):
    board(s); s.add(leg(178, 240, 1.45), (178, 270))
    d = lambda u: bump(u, .06, .28, .84, .98); h = lambda u: bump(u, .3, .62, .84, .96)
    s.add([line("M0,0 L52,-82", STEELL, 6), rp("M44,-76 L58,-84 L66,-74 L50,-64Z", 0, 0, PAN)], (0, 0), move=lambda u: (244 - 30 * d(u), 186 + 46 * d(u)))
    s.add(rp("M-22,14 C-24,-10 -8,-20 6,-18 C22,-14 24,4 12,16 C4,22 -14,22 -22,14Z", 212, 238, "D98E45"))
    s.add([el(0, 0, 50, 50, PAN), el(0, 0, 42, 42, WHITE), line("M-29,19 C-39,-3 -23,-34 0,-34", "8CC8F2", 8), line("M0,-34 C23,-34 39,-3 29,19", GREEN, 8)], (0, 0), move=lambda u: (312 - 30 * d(u), 80 + 46 * d(u)))
    s.add([line("M0,0 L0,-26", PAN, 6), el(0, 0, 6, 6, PAN)], (0, 0), move=lambda u: (312 - 30 * d(u), 80 + 46 * d(u)), rot=lambda u: -110 + 178 * h(u))
    s.add([el(96, 124, 27, 27, GREEN), line("M83,124 L93,134 L110,114", WHITE, 7)], (96, 124), scale=lambda u: .2 + .8 * bump(u, .6, .7, .84, .92), op=lambda u: bump(u, .6, .66, .84, .92))
@scene("food-waste", 2.4, .4)
def _(s):
    shadow(s, 346, 100)
    s.add([rp("M112,206 L288,206 L272,332 C271,342 264,346 254,346 L146,346 C136,346 129,342 128,332Z", 0, 0, GREEND), el(200, 206, 90, 17, "1F5C39")])
    peelc = [rl("M-24,6 C-16,-14 8,12 24,-8", 0, 0, ORANGE, 8)]; core = [rl("M0,-22 L6,-32", 0, 0, "8A5A2B", 4), rp("M-16,-22 C-8,-14 -6,10 -16,22 L16,22 C6,10 8,-14 16,-22Z", 0, 0, CREAM), rr(-19, -26, 38, 9, 4, RED), rr(-19, 18, 38, 9, 4, RED), el(0, 0, 3, 5, "8A5A2B")]
    skin = [rl("M-22,4 C-20,-18 18,-20 22,2", 0, 0, ONS, 9)]; eggs = shell_cup(0, -14, .6)
    for i, (sh, x) in enumerate([(peelc, 170), (core, 208), (skin, 186), (eggs, 222), (leaf(0, 0, 1.0), 196)]):
        s.add(sh, (0, 0), move=lambda u, i=i, x=x: (x, 86 + 130 * ph(u, i / 5) ** 1.6), rot=lambda u, i=i: (120 if i % 2 else -120) * ph(u, i / 5), op=lambda u, i=i: bump(ph(u, i / 5), .03, .12, .9, .97))
    s.add([path(arc(110, 290, 206, 17) + " L272,332 C271,342 264,346 254,346 L146,346 C136,346 129,342 128,332Z", GREEN), path("M268,218 C280,214 290,210 290,206 L272,332 C271,342 264,346 254,346 L232,346 C252,338 262,280 268,218Z", GREEND), line(arc(110, 290, 206, 17), GREENL, 7)] + [rp("M-26,16 C-30,-14 -4,-28 28,-22 C30,10 6,30 -20,20Z", 200, 284, WHITE), rl("M-22,20 C-10,2 4,-8 16,-14", 200, 284, GREEN, 5)])
    s.add([rr(-8, -8, 150, 18, 8, WOODD), rr(-8, -10, 150, 14, 7, WOOD)] + [rl("M-20,4 C-12,-12 8,10 22,-6", 50, -20, ORANGE, 8), rl("M-18,4 C-16,-14 14,-16 18,2", 92, -18, ONS, 8)], (0, 0), move=lambda u: (222, 84 + 3 * wave(u, 2)), rot=lambda u: -30 + 3 * wave(u, 2))

# ---------- used by a built-in recipe, not on the checklist ----------
@scene("soften-onions", 2.0, .1)
def _(s):
    pot_back(s, "F3E3C2")
    a = lambda u: 2 * math.pi * u
    for i in range(16):
        x, y = 128 + 144 * ((i * .618) % 1), 194 + 15 * ((i * .7548) % 1)
        s.add([rr(-10, -7, 20, 13, 3, "C79AC9"), rr(-10, -7, 20, 10, 3, "FBF1FA"), rl("M-6,-2 L6,-2", 0, 0, "DDB9DF", 2.4)], (0, 0), rot=i * 37 % 60 - 30, move=lambda u, i=i, x=x, y=y: (x + 6 * math.cos(a(u) + i), y + 2.5 * math.sin(a(u) + i)))
    s.add([rr(-7, -160, 14, 146, 7, WOOD), rr(-7, -160, 5, 146, 2.5, WOODL), el(0, -6, 21, 26, WOOD), el(0, -8, 13, 17, WOODD)], (0, 0), move=lambda u: (200 + 44 * math.cos(a(u)), 206 + 7 * math.sin(a(u))), rot=lambda u: 16 + 7 * math.cos(a(u)))
    pot_front(s); flames(s); steam(s, (132, 272), 158)
