#!/usr/bin/env python3
"""Draws the cooking-step animations and writes them as Lottie JSON into EatSmart/Cooking.

Original artwork for Bunny Plate, so no third-party license applies.
Run: python3 CookAnimations/make.py
The first animations are here, with the shared parts; library.py has the rest.
Each scene is drawn back to front on a 400 x 400 canvas. Motion is a function of u,
which runs 0...1 over one loop, so u=0 and u=1 must look the same.
"""
import json, math, re
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "EatSmart" / "Cooking"
FPS, STEP = 30, 2

PAN, PANIN, PANLT = "34343A", "4B4B54", "62626D"
ORANGE, ORD, ORL = "F08A24", "D4701A", "FBB266"
WOOD, WOODD, WOODL = "D99A5B", "B97A3F", "EDBE88"
STEEL, STEELL, STEELD = "C5CCD6", "E4E8EE", "9DA6B3"
CREAM, WHITE, GREY = "FFF1DC", "FFFFFF", "DDE1E8"
GREEN, GREEND, GREENL = "55AE70", "2F8352", "8CD09E"
RED, REDD, YEL, YELD = "E8604A", "C4452F", "F8CB4E", "E5A93A"
BREAD, CRUST = "F3CB8E", "BF7E42"
LAV, LAVD, LAVL = "8F87E8", "746BD0", "B5AFF3"
PINK, PINKD, PEANUT, HONEY = "F6BFA8", "E59F84", "C98A4B", "F2A71B"
STEAM, WATER = "C3CEDB", "8CC8F2"

SCENES = {}

# ---------- shapes ----------
def col(h): return [round(int(h[i:i + 2], 16) / 255, 3) for i in (0, 2, 4)] + [1]
def const(v): return {"a": 0, "k": v}
def fill(c, o=100): return {"ty": "fl", "c": const(col(c)), "o": const(o), "r": 1}
def group(*items): return {"ty": "gr", "it": [*items]}

def rr(x, y, w, h, r, c, o=100):
    return group({"ty": "rc", "d": 1, "p": const([x + w / 2, y + h / 2]), "s": const([w, h]), "r": const(r)}, fill(c, o))
def el(cx, cy, rx, ry, c, o=100):
    return group({"ty": "el", "d": 1, "p": const([cx, cy]), "s": const([rx * 2, ry * 2])}, fill(c, o))

def bez(d):
    """Absolute M, L, C, Q, Z path text to a Lottie bezier."""
    t = re.findall(r"[MLCQZ]|-?\d+\.?\d*", d)
    v, i, o, closed, n, cmd = [], [], [], False, 0, ""
    def num():
        nonlocal n; n += 1; return float(t[n - 1])
    while n < len(t):
        if t[n].isalpha(): cmd = t[n]; n += 1
        if cmd == "Z": closed = True; continue
        if cmd in "ML": v.append([num(), num()]); i.append([0, 0]); o.append([0, 0]); continue
        p0 = v[-1]
        if cmd == "C": a, b, p = [num(), num()], [num(), num()], [num(), num()]
        else:
            q, p = [num(), num()], [num(), num()]
            a = [p0[k] + (q[k] - p0[k]) * 2 / 3 for k in (0, 1)]
            b = [p[k] + (q[k] - p[k]) * 2 / 3 for k in (0, 1)]
        o[-1] = [round(a[k] - p0[k], 2) for k in (0, 1)]
        v.append(p); i.append([round(b[k] - p[k], 2) for k in (0, 1)]); o.append([0, 0])
    return {"ty": "sh", "ks": const({"c": closed, "v": v, "i": i, "o": o})}
def path(d, c, o=100): return group(bez(d), fill(c, o))
def line(d, c, w, o=100):
    return group(bez(d), {"ty": "st", "c": const(col(c)), "o": const(o), "w": const(w), "lc": 2, "lj": 2})

# ---------- motion ----------
def seg(u, a, b):
    x = min(max((u - a) / (b - a), 0), 1)
    return x * x * (3 - 2 * x)
def bump(u, a, b, c, d): return seg(u, a, b) * (1 - seg(u, c, d))
def wave(u, n=1, off=0): return math.sin(2 * math.pi * (n * u + off))
def ph(u, off, n=1): return (u * n + off) % 1

class Scene:
    def __init__(self, seconds): self.n = round(seconds * FPS); self.layers = []
    @staticmethod
    def straight(keys, i, j, off=.2):
        (t0, a), (t1, b) = keys[i], keys[j]
        return all(abs(x + (y - x) * (t - t0) / (t1 - t0) - z) <= off for t, v in keys[i + 1:j] for x, y, z in zip(a, b, v))
    def track(self, f, dims):
        if not callable(f): return const(f)
        keys = []
        for t in range(0, self.n + 1, STEP):
            v = f(t / self.n)
            keys.append((t, [round(x, 1) for x in v] if dims > 1 else [round(v, 1)]))
        if all(k[1] == keys[0][1] for k in keys): return const(keys[0][1] if dims > 1 else keys[0][1][0])
        slim, i = [keys[0]], 0   # keep only the keys a straight run can't replace; nobody sees a fifth of a point
        while i < len(keys) - 1:
            j = i + 1
            while j + 1 < len(keys) and self.straight(keys, i, j + 1): j += 1
            slim.append(keys[j]); i = j
        out = []
        for t, v in slim:
            out.append({"t": t, "s": v})   # no easing handles: the player moves evenly between keys
        return {"a": 1, "k": out}
    def add(self, shapes, pivot=(200, 200), move=None, rot=0, scale=1, op=1):
        if not isinstance(shapes, list): shapes = [shapes]
        px, py = pivot
        def pos(u): m = move(u); return [px + m[0], py + m[1]]
        def sc_(s): s = s if isinstance(s, tuple) else (s, s); return [s[0] * 100, s[1] * 100]
        def sc(u): return sc_(scale(u))
        self.layers.append({
            "ty": 4, "nm": f"l{len(self.layers)}", "sr": 1, "ao": 0, "bm": 0, "ip": 0, "op": self.n, "st": 0, "ddd": 0,
            "ks": {"a": const([px, py, 0]),
                   "p": self.track(pos, 3) if move else const([px, py, 0]),
                   "r": self.track(rot, 1),
                   "s": self.track(sc, 3) if callable(scale) else const(sc_(scale)),
                   "o": self.track((lambda u: op(u) * 100) if callable(op) else op * 100, 1)},
            "shapes": shapes[::-1]})
    def json(self, name, still):
        layers = self.layers[::-1]
        for i, l in enumerate(layers): l["ind"] = i + 1
        return {"v": "5.7.0", "nm": name, "fr": FPS, "ip": 0, "op": self.n, "w": 400, "h": 400, "ddd": 0, "assets": [],
                "markers": [{"cm": "still", "tm": round(still * self.n), "dr": 0}], "layers": layers}

def scene(name, seconds, still=0.3):
    """`still` is the moment shown when Reduce Motion is on."""
    def deco(f):
        s = Scene(seconds); f(s); SCENES[name] = s.json(name, still); return f
    return deco

# ---------- props ----------
def arc(x0, x1, y, dip):
    """The front lip of a round container, left to right."""
    m, k = (x0 + x1) / 2, (x1 - x0) / 2 * 0.55
    return f"M{x0},{y} C{x0},{y + dip * .55} {m - k},{y + dip} {m},{y + dip} C{m + k},{y + dip} {x1},{y + dip * .55} {x1},{y}"
def shadow(s, y=336, rx=120): s.add(el(200, y, rx, 11, "17171A", 9))

def steam(s, xs=(160, 200, 240), top=150, op=1.0):
    for i, x in enumerate(xs):
        o = i / len(xs)
        s.add(line(f"M{x},{top} C{x - 16},{top - 18} {x + 16},{top - 32} {x},{top - 52}", STEAM, 9), (x, top),
              move=lambda u, o=o: (3 * wave(u, 1, o), 14 - 46 * ph(u, o)),
              op=lambda u, o=o: op * bump(ph(u, o), .05, .35, .55, .92))
def flames(s, y=334, xs=(150, 183, 217, 250)):
    for i, x in enumerate(xs):
        s.add([path(f"M{x},{y - 40} C{x + 20},{y - 20} {x + 17},{y} {x},{y} C{x - 17},{y} {x - 20},{y - 20} {x},{y - 40}Z", ORANGE),
               path(f"M{x},{y - 22} C{x + 10},{y - 11} {x + 8},{y} {x},{y} C{x - 8},{y} {x - 10},{y - 11} {x},{y - 22}Z", YEL)],
              (x, y), scale=lambda u, i=i: (1 + .06 * wave(u, 2, i * .3), 1 + .16 * wave(u, 3, i * .27)))
    s.add(rr(110, y - 2, 180, 14, 7, PAN))
def bubbles(s, spots, c, n=1):
    for i, (x, y, r) in enumerate(spots):
        o = (i * .37) % 1
        s.add([el(x, y, r, r * .8, c), el(x - r * .3, y - r * .3, r * .28, r * .22, WHITE, 85)], (x, y),
              scale=lambda u, o=o: .2 + .9 * seg(ph(u, o, n), .05, .8), op=lambda u, o=o: bump(ph(u, o, n), .04, .2, .82, .93),
              move=lambda u, o=o: (0, -7 * ph(u, o, n)))

def pot_back(s, liquid, y=196):
    s.add([line(f"M104,{y + 32} C70,{y + 24} 70,{y + 58} 106,{y + 54}", ORD, 13), line(f"M296,{y + 32} C330,{y + 24} 330,{y + 58} 294,{y + 54}", ORD, 13),
           el(200, y, 100, 24, ORD), el(200, y + 2, 90, 19, "8E4712"), el(200, y + 5, 86, 16, liquid)])
def pot_front(s, y=196, h=92):
    b = y + h
    s.add([path(arc(100, 300, y, 24) + f" L300,{b - 28} C300,{b - 8} 288,{b} 268,{b} L132,{b} C112,{b} 100,{b - 8} 100,{b - 28} Z", ORANGE),
           path(f"M272,{y + 20} C288,{y + 14} 300,{y + 8} 300,{y} L300,{b - 28} C300,{b - 8} 288,{b} 268,{b} L252,{b} C268,{b - 8} 272,{b - 16} 272,{b - 30} Z", ORD),
           line(f"M122,{y + 36} L122,{b - 34}", ORL, 9), line(arc(100, 300, y, 24), ORL, 6)])
def bowl_back(s, inside=LAVD, y=212, contents=None):
    s.add([el(200, y, 108, 27, LAVL), el(200, y + 2, 97, 21, inside)])
    if contents: s.add(el(200, y + 7, 88, 16, contents))
def bowl_front(s, y=212):
    s.add([rr(160, y + 98, 80, 18, 8, LAVD),
           path(arc(92, 308, y, 27) + f" C306,{y + 66} 262,{y + 108} 200,{y + 108} C138,{y + 108} 94,{y + 66} 92,{y} Z", LAV),
           path(f"M284,{y + 17} C298,{y + 12} 308,{y + 7} 308,{y} C306,{y + 66} 262,{y + 108} 200,{y + 108} C252,{y + 98} 280,{y + 62} 284,{y + 17} Z", LAVD),
           line(f"M116,{y + 40} C122,{y + 58} 132,{y + 72} 146,{y + 82}", LAVL, 9), line(arc(92, 308, y, 27), LAVL, 6)])
def pan_shapes_back(y=236):
    return [rr(268, y - 1, 116, 20, 10, WOODD), rr(268, y - 1, 116, 13, 7, WOOD), rr(262, y - 2, 36, 22, 6, PANLT),
            el(172, y, 116, 27, PANLT), el(172, y + 2, 105, 21, PANIN)]
def pan_shapes_front(y=236):
    return [path(arc(56, 288, y, 27) + f" C284,{y + 34} 262,{y + 50} 230,{y + 50} L114,{y + 50} C82,{y + 50} 60,{y + 34} 56,{y} Z", PAN),
            line(arc(56, 288, y, 27), PANLT, 6), line(f"M84,{y + 26} C90,{y + 33} 98,{y + 37} 108,{y + 38}", PANLT, 7)]
def board(s):
    shadow(s, 330, 150)
    s.add([rr(48, 284, 304, 38, 14, WOODD), rr(48, 278, 304, 34, 14, WOOD), line("M82,296 L150,296", WOODL, 5), line("M172,296 L196,296", WOODL, 5), el(326, 295, 8, 6, WOODD)])
def slice_bread(x, y, w=1.0, toast=BREAD):
    """A slice seen from the front, centred on x with its base at y."""
    def p(k):
        a, h = 58 * w * k, 100 * w * k; b = y - 100 * w * (1 - k) / 2
        return (f"M{x - a + 8},{b} L{x + a - 8},{b} Q{x + a},{b} {x + a},{b - 8} L{x + a},{b - h * .52} C{x + a + 18 * w},{b - h * .7} {x + a},{b - h} {x + a * .55},{b - h} "
                f"L{x - a * .55},{b - h} C{x - a},{b - h} {x - a - 18 * w},{b - h * .7} {x - a},{b - h * .52} L{x - a},{b - 8} Q{x - a},{b} {x - a + 8},{b} Z")
    return [path(p(1), CRUST), path(p(.86), toast)]
def wood_spoon(x, y, length=150):
    """Bowl of the spoon at x, y; handle goes up."""
    return [rr(x - 7, y - length, 14, length, 7, WOOD), rr(x - 7, y - length, 6, length, 3, WOODL), el(x, y, 20, 27, WOOD), el(x, y + 2, 13, 19, WOODD)]
def fork(x, y, length=150):
    return [rr(x - 6, y - length, 12, length - 44, 6, STEELD), path(f"M{x - 20},{y - 40} L{x + 20},{y - 40} C{x + 20},{y - 62} {x + 8},{y - 66} {x},{y - 66} C{x - 8},{y - 66} {x - 20},{y - 62} {x - 20},{y - 40}Z", STEEL)] + \
           [rr(x - 20 + i * 11, y - 46, 7, 46, 3.5, STEEL) for i in range(4)]
def carrot(x, y, s=1.0):
    """Lying down, tip to the right."""
    return [line(f"M{x - 78 * s},{y} C{x - 96 * s},{y - 16 * s} {x - 104 * s},{y - 18 * s} {x - 114 * s},{y - 16 * s}", GREEN, 9 * s),
            line(f"M{x - 78 * s},{y} C{x - 98 * s},{y + 2 * s} {x - 108 * s},{y + 4 * s} {x - 118 * s},{y + 6 * s}", GREEND, 9 * s),
            path(f"M{x - 72 * s},{y - 24 * s} C{x - 20 * s},{y - 28 * s} {x + 60 * s},{y - 14 * s} {x + 88 * s},{y} C{x + 60 * s},{y + 14 * s} {x - 20 * s},{y + 28 * s} {x - 72 * s},{y + 24 * s} C{x - 92 * s},{y + 16 * s} {x - 92 * s},{y - 16 * s} {x - 72 * s},{y - 24 * s} Z", ORANGE),
            line(f"M{x - 50 * s},{y - 22 * s} L{x - 48 * s},{y - 8 * s}", ORD, 5 * s), line(f"M{x - 14 * s},{y + 21 * s} L{x - 16 * s},{y + 8 * s}", ORD, 5 * s), line(f"M{x + 22 * s},{y - 16 * s} L{x + 22 * s},{y - 5 * s}", ORD, 5 * s)]
def berry(x, y, r=11): return [el(x, y, r, r, "5B62C9"), el(x - r * .3, y - r * .35, r * .3, r * .25, "A9AEF2")]
def leaf(x, y, k=1.0):
    return [path(f"M{x - 22 * k},{y + 8 * k} C{x - 18 * k},{y - 16 * k} {x + 8 * k},{y - 18 * k} {x + 24 * k},{y - 8 * k} C{x + 16 * k},{y + 14 * k} {x - 6 * k},{y + 18 * k} {x - 22 * k},{y + 8 * k}Z", GREEN), line(f"M{x - 18 * k},{y + 6 * k} L{x + 12 * k},{y - 3 * k}", GREENL, 3 * k)]
def floret(x, y, k=1.0):
    return [rr(x - 7 * k, y, 14 * k, 24 * k, 6 * k, GREENL), el(x - 14 * k, y, 14 * k, 12 * k, GREEND), el(x + 14 * k, y, 14 * k, 12 * k, GREEND), el(x, y - 9 * k, 17 * k, 14 * k, GREEN)]
def cube(x, y, a, c, d): return [rr(x - a / 2, y - a / 2, a, a, a * .2, d), rr(x - a / 2, y - a / 2, a, a * .78, a * .2, c)]

# ---------- scenes ----------
def falling(s, items, end, spread=.8):
    """Ingredients dropping in from above, one after another."""
    for i, (shapes, x, y) in enumerate(items):
        o = 1 - i / len(items)
        s.add(shapes, (x, y), move=lambda u, o=o: (0, -10 + (end - y + 10) * ph(u, o) ** 2), rot=lambda u, o=o, i=i: (40 if i % 2 else -40) * ph(u, o),
              op=lambda u, o=o: bump(ph(u, o), .05, .16, .86, .95))

@scene("combine-pot", 2.4, .35)
def _(s):
    shadow(s, 290); pot_back(s, CREAM)
    s.add(el(200, 201, 60, 9, WHITE, 60), (200, 201), scale=lambda u: 1 + .15 * wave(u, 2))
    falling(s, [([el(160, 90, 17, 10, BREAD), line("M150,90 L170,90", CRUST, 3)], 160, 90), ([path("M200,62 C214,84 218,92 218,100 C218,122 182,122 182,100 C182,92 186,84 200,62Z", "BFD9F2"), el(193, 101, 4, 7, WHITE)], 200, 90),
                ([el(238, 86, 17, 10, BREAD), line("M228,86 L248,86", CRUST, 3)], 238, 86), ([el(180, 80, 15, 9, WOODL), line("M171,80 L189,80", CRUST, 3)], 180, 80)], 205)
    pot_front(s)

def jar(s, inside, lid):
    s.add([rr(134, 150, 132, 184, 30, "DCEBF7"), rr(142, 226, 116, 100, 22, CREAM)])
    inside()
    s.add([rr(150, 170, 10, 120, 5, WHITE, 85), rr(144, 136, 112, 22, 8, "C3D8EA")])
    if lid: s.add([rr(136, 112, 128, 34, 10, ORANGE), rr(136, 134, 128, 12, 6, ORD)])
@scene("combine-jar", 2.4, .35)
def _(s):
    shadow(s, 338, 95)
    def inside():
        s.add([rr(142, 268, 116, 24, 4, PEANUT), el(170, 306, 9, 6, WOODL), el(210, 312, 9, 6, WOODL), el(234, 302, 9, 6, WOODL)])
        falling(s, [([el(176, 70, 16, 10, BREAD), line("M167,70 L185,70", CRUST, 3)], 176, 70), ([path("M206,46 C218,66 222,74 222,82 C222,102 190,102 190,82 C190,74 194,66 206,46Z", "BFD9F2")], 206, 74), ([el(222, 66, 18, 14, PEANUT), el(216, 61, 6, 4, WOODL)], 222, 66)], 240)
    jar(s, inside, False)
@scene("chill", 3, .3)
def _(s):
    shadow(s, 338, 95)
    jar(s, lambda: s.add([rr(142, 268, 116, 24, 4, PEANUT), el(170, 306, 9, 6, WOODL), el(210, 312, 9, 6, WOODL), el(234, 302, 9, 6, WOODL)]), True)
    for i, (x, y, r) in enumerate([(92, 150, 26), (314, 200, 24), (84, 262, 18), (310, 104, 16)]):
        s.add([line(f"M{x + r * math.cos(a):.1f},{y + r * math.sin(a):.1f} L{x - r * math.cos(a):.1f},{y - r * math.sin(a):.1f}", "7DBBEA", max(4, r * .22)) for a in (math.pi / 2, math.pi / 6, -math.pi / 6)],
              (x, y), rot=lambda u, i=i: (60 if i % 2 else -60) * u, scale=lambda u, i=i: 1 + .14 * wave(u, 1, i * .25), move=lambda u, i=i: (0, 7 * wave(u, 1, i * .3)))

@scene("spoon", 2.4, .42)
def _(s):
    shadow(s); bowl_back(s, contents=WHITE)
    s.add([el(176, 214, 34, 17, WHITE), el(222, 214, 38, 19, "F4F6FA"), el(200, 206, 32, 17, WHITE)], (200, 222), scale=lambda u: (1 + .05 * bump(u, .62, .72, .74, .95), 1 - .14 * bump(u, .62, .7, .72, .95)))
    s.add([el(200, 118, 24, 17, WHITE), el(200, 111, 15, 11, WHITE), el(200, 126, 20, 9, GREY)], (200, 118),
          move=lambda u: (70 * (1 - seg(u, 0, .3)), -40 * (1 - seg(u, 0, .3)) + 88 * seg(u, .42, .64) ** 1.5), op=lambda u: bump(u, .02, .14, .62, .72))
    s.add([line("M222,132 L330,70", STEELD, 13), el(202, 136, 32, 13, STEEL), el(202, 132, 27, 8, STEELL)], (330, 70),
          move=lambda u: (70 * (1 - bump(u, 0, .3, .7, 1)), -40 * (1 - bump(u, 0, .3, .7, 1))), rot=lambda u: -13 * bump(u, .34, .46, .64, .8))
    bowl_front(s)

def stir(name, heat):
    @scene(name, 2, .1)
    def _(s):
        if not heat: shadow(s, 290)
        pot_back(s, YELD)
        for x, y, c in ((150, 200, RED), (236, 197, GREEN), (184, 207, ORL), (258, 204, RED), (210, 194, GREEN)):
            s.add(el(x, y, 9, 5, c), (x, y), move=lambda u, x=x: (10 * math.cos(2 * math.pi * u + x), 3 * math.sin(2 * math.pi * u + x)))
        s.add(wood_spoon(200, 222, 170), (200, 222), move=lambda u: (46 * math.cos(2 * math.pi * u), 7 * math.sin(2 * math.pi * u)), rot=lambda u: 16 + 7 * math.cos(2 * math.pi * u))
        pot_front(s)
        if heat: flames(s)
        steam(s, (140, 262), 158, .8)
stir("stir", True)
stir("stir-in", False)

def chop(name, food, piece):
    @scene(name, .9, .02)
    def _(s):
        board(s)
        gap = 42
        for i in range(4):
            s.add(piece(196 + i * gap), (196 + i * gap, 262), move=lambda u: (-gap + gap * seg(u, .45, .9), 0), op=(lambda u: 1 - seg(u, .45, .85)) if i == 3 else 1)
        s.add(food)
        s.add([path("M186,112 L216,112 L216,268 C200,264 188,244 186,214 Z", STEEL), path("M206,112 L216,112 L216,268 C212,266 208,262 206,258Z", STEELL),
               rr(183, 46, 36, 72, 14, PAN), el(201, 66, 5, 5, STEELD), el(201, 88, 5, 5, STEELD)], (201, 268),
              move=lambda u: (0, 8 - 50 * bump(u, .12, .45, .62, .98)), rot=lambda u: 5 * bump(u, .12, .45, .62, .98))
chop("chop-vegetables", [line("M84,240 C74,232 70,222 72,212", GREEND, 12), path("M92,226 C120,214 170,216 196,228 L196,279 L104,279 C74,276 70,238 92,226Z", RED), line("M100,240 C116,232 134,231 150,232", "F59A86", 8), el(88, 236, 14, 10, GREEN)],
     lambda x: [rr(x - 13, 230, 26, 49, 11, RED), rr(x - 6, 239, 12, 31, 6, "FBD0C4")])
chop("chop-banana", [path("M70,226 C78,222 84,226 88,234 C120,246 160,240 196,232 L196,276 C150,286 96,280 78,244Z", YEL), path("M70,226 C78,222 84,226 88,234 L78,244Z", "8A5A2B"), line("M104,256 C130,266 160,264 184,260", YELD, 6)],
     lambda x: [el(x, 256, 17, 23, YEL), el(x, 256, 13, 18, "FFF3C4"), el(x, 251, 2, 3, YELD), el(x - 4, 259, 2, 3, YELD), el(x + 4, 259, 2, 3, YELD)])
chop("chop-chicken", [path("M66,258 C66,226 112,214 150,218 C170,220 186,224 196,230 L196,279 L92,279 C74,279 66,272 66,258Z", PINK), path("M66,258 C70,268 86,270 196,268 L196,279 L92,279 C74,279 66,272 66,258Z", PINKD), line("M96,242 C112,232 130,230 146,231", "FCE0D4", 8)],
     lambda x: [rr(x - 15, 234, 30, 45, 11, PINKD), rr(x - 15, 234, 30, 36, 11, PINK)])
chop("chop-tofu", [rr(74, 214, 122, 65, 9, "DDBF8A"), rr(74, 214, 122, 52, 9, "FBE6BE"), line("M92,230 L130,230", WHITE, 7)],
     lambda x: cube(x, 261, 35, "FBE6BE", "DDBF8A"))

@scene("whisk", 1.2, .2)
def _(s):
    shadow(s); bowl_back(s, contents=YEL)
    s.add([el(168, 216, 24, 8, "FBDD83"), el(240, 220, 20, 7, "FBDD83")], (200, 218), scale=lambda u: 1 + .1 * wave(u, 2))
    s.add(fork(200, 250, 190), (200, 250), move=lambda u: (44 * math.cos(2 * math.pi * u), 8 * math.sin(2 * math.pi * u)), rot=lambda u: 22 + 9 * math.cos(2 * math.pi * u))
    bowl_front(s)
    s.add([path("M52,318 C52,290 66,270 80,270 L88,282 L96,270 L104,282 L110,276 C116,288 118,302 118,318 C114,342 56,342 52,318Z", "F7E3CB"), path("M52,318 C56,342 114,342 118,318 C108,330 66,330 52,318Z", "E6C9A6")])

@scene("heat", 2, .3)
def _(s):
    s.add(pan_shapes_back())
    s.add([el(172, 241, 66, 11, HONEY), el(154, 238, 24, 4, "FCE0A0")], (172, 241), scale=lambda u: (1 + .09 * wave(u), 1 + .09 * wave(u, 1, .25)))
    bubbles(s, [(136, 240, 6), (196, 243, 7), (214, 237, 5), (164, 245, 5)], "FBD26A", 2)
    s.add(pan_shapes_front()); flames(s, 334, (124, 156, 188, 220)); steam(s, (130, 172, 214), 192, .8)

def tossing(s, items):
    def tilt(u): return -7 * bump(u, .05, .22, .3, .5) + 4 * bump(u, .3, .45, .5, .7)
    def lift(u): return (0, -10 * bump(u, .1, .25, .3, .55))
    s.add(pan_shapes_back(), (320, 246), rot=tilt, move=lift)
    for i, (shapes, x, y) in enumerate(items):
        h, d = 74 + 17 * (i * 2 % 5), .015 * i
        def hop(u, d=d): x_ = min(max((u - .16 - d) / .56, 0), 1); return 4 * x_ * (1 - x_)
        s.add(shapes, (x, y), move=lambda u, h=h, hop=hop: (0, -h * hop(u)), rot=lambda u, i=i, d=d: (360 if i % 2 else -360) * seg(u, .16 + d, .72 + d))
    s.add(pan_shapes_front(), (320, 246), rot=tilt, move=lift)
    flames(s, 334, (124, 156, 188, 220))
def fry(name, *items):
    @scene(name, 1.6, .42)
    def _(s): tossing(s, items); steam(s, (80, 270), 190, .7)
def at(f, *spots): return [(f(x, y), x, y) for x, y in spots]
pepper = lambda x, y: [rr(x - 14, y - 10, 28, 20, 7, RED), rr(x - 9, y - 6, 12, 5, 2.5, "F59A86")]
onion = lambda x, y: [rr(x - 13, y - 10, 26, 20, 8, "F4E4F2"), line(f"M{x - 6},{y + 3} C{x - 2},{y - 5} {x + 4},{y - 5} {x + 7},{y + 3}", "D9A9D2", 4)]
golden = lambda x, y: cube(x, y, 27, "F7C873", "D9973C")
meat = lambda x, y: [rr(x - 18, y - 13, 36, 26, 12, "C98046"), rr(x - 18, y - 13, 36, 19, 9, "EBAE6C"), line(f"M{x - 7},{y - 6} L{x + 4},{y - 6}", "FAD9AC", 4)]
mince = lambda x, y: [el(x, y, 14, 11, "8F5836"), el(x - 3, y - 3, 8, 6, "B57A50")]
fry("fry-vegetables", *at(pepper, (108, 236), (190, 244), (228, 234)), *at(onion, (146, 242), (206, 230), (166, 230)))
fry("fry-tofu", *at(golden, (106, 236), (140, 242), (176, 232), (208, 243), (238, 234)))
fry("fry-meat", *at(meat, (108, 236), (150, 243), (188, 233), (230, 240)))
fry("fry-mince", *at(mince, (98, 236), (124, 243), (150, 233), (176, 243), (202, 234), (226, 242), (248, 235)))
fry("stir-fry", *at(floret, (112, 230), (212, 230)), *at(pepper, (146, 242), (240, 238)), *at(lambda x, y: [el(x, y, 15, 11, ORANGE), el(x, y, 9, 6, ORL)], (178, 240), (84, 238)))

@scene("scramble", 2.4, .3)
def _(s):
    s.add(pan_shapes_back())
    for i, (x, y, r) in enumerate([(112, 236, 27), (150, 241, 30), (196, 235, 30), (232, 238, 25), (172, 230, 26)]):
        s.add([el(x, y, r, r * .52, YEL), el(x - 5, y - 4, r * .55, r * .22, "FDE59B")], (x, y), move=lambda u, i=i: (7 * wave(u, 1, i * .2), 2 * wave(u, 2, i * .3)), scale=lambda u, i=i: 1 + .06 * wave(u, 1, i * .23))
    s.add([rr(193, 62, 16, 130, 8, WOOD), rr(193, 62, 7, 130, 3.5, WOODL), rr(177, 180, 48, 66, 12, WOOD), rr(186, 194, 6, 36, 3, WOODD), rr(198, 194, 6, 36, 3, WOODD), rr(210, 194, 6, 36, 3, WOODD)],
          (201, 246), move=lambda u: (-30 + 52 * wave(u), 2 * wave(u, 2)), rot=lambda u: 18 + 9 * wave(u, 1, .1))
    s.add(pan_shapes_front()); flames(s, 334, (124, 156, 188, 220))

@scene("toast", 2.4, .5)
def _(s):
    shadow(s, 334, 130)
    s.add([rr(86, 190, 228, 34, 17, STEELD), rr(120, 198, 160, 12, 6, PAN)])
    def pop(u): return -94 * bump(u, .3, .42, .74, .96) - 8 * math.sin(min(max((u - .42) / .2, 0), 1) * math.pi)
    s.add(slice_bread(200, 300, .98, "EDBB73"), (200, 250), move=lambda u: (0, pop(u)))
    s.add([rr(82, 206, 236, 116, 26, RED), path("M82,284 L318,284 L318,296 C318,312 308,322 292,322 L108,322 C92,322 82,312 82,296Z", REDD), rr(102, 222, 12, 48, 6, "F59A86"), rr(108, 318, 34, 12, 5, PAN), rr(258, 318, 34, 12, 5, PAN), el(200, 258, 19, 19, "FFF1DC"), line("M200,258 L200,246", PAN, 5)])
    s.add(rr(306, 226, 30, 16, 7, PAN), (320, 234), move=lambda u: (0, 44 * (1 - bump(u, .3, .4, .78, .96))))
    steam(s, (150, 250), 108, .7)

@scene("top", 2.2, .4)
def _(s):
    shadow(s); bowl_back(s, contents=WHITE)
    s.add([el(200, 214, 62, 17, WHITE)] + berry(166, 212) + berry(222, 208) + berry(200, 217, 10) + [el(186, 204, 11, 6, BREAD), el(242, 216, 11, 6, BREAD), el(150, 219, 10, 6, BREAD)])
    falling(s, [(berry(160, 80, 13), 160, 80), ([el(204, 70, 16, 9, BREAD), line("M195,70 L213,70", CRUST, 3)], 204, 70), (berry(238, 84, 13), 238, 84), ([el(182, 90, 15, 9, WOODL), line("M174,90 L190,90", CRUST, 3)], 182, 90), ([el(222, 60, 13, 13, RED), el(218, 56, 4, 3, "F9B4A6")], 222, 60)], 206)
    bowl_front(s)

@scene("drizzle", 2.4, .3)
def _(s):
    shadow(s); bowl_back(s, contents=WHITE)
    s.add([el(200, 214, 62, 17, WHITE)] + berry(156, 213) + berry(244, 213))
    s.add(line("M168,214 C184,202 196,226 210,212 C218,204 228,206 236,214", HONEY, 9), (200, 212), scale=lambda u: 1 + .05 * wave(u))
    dx = lambda u: 26 * wave(u)
    s.add([rr(196, 122, 8, 92, 4, HONEY)], (200, 122), move=lambda u: (dx(u), 0), scale=lambda u: (1 + .15 * wave(u, 2), 1))
    s.add([el(200, 98, 28, 32, WOOD)] + [line(f"M{200 - w},{y} C{200 - w / 2},{y + 7} {200 + w / 2},{y + 7} {200 + w},{y}", WOODD, 5) for y, w in ((80, 20), (93, 26), (106, 25), (118, 16))] + [el(200, 122, 17, 10, HONEY)] +
          [line("M214,72 L246,22", WOOD, 13)], (200, 98), move=lambda u: (dx(u), 0), rot=lambda u: 6 * wave(u, 1, .25))
    bowl_front(s)

@scene("crumble", 1.8, .4)
def _(s):
    shadow(s); bowl_back(s)
    TO, TD = "FBE6BE", "DDBF8A"
    s.add(sum([cube(x, y, a, TO, TD) for x, y, a in ((140, 217, 22), (168, 212, 26), (198, 218, 24), (228, 211, 26), (256, 217, 22), (184, 204, 20), (212, 202, 20))], []))
    for i, (x, a) in enumerate([(176, 16), (204, 20), (226, 14), (190, 13), (214, 16)]):
        o = i * .2
        s.add(cube(x, 140, a, TO, TD), (x, 140), move=lambda u, o=o: (0, 66 * ph(u, o) ** 2), rot=lambda u, o=o, i=i: (70 if i % 2 else -70) * ph(u, o), op=lambda u, o=o: bump(ph(u, o), .04, .14, .86, .95))
    sq = lambda u: 5 * wave(u, 2)
    s.add([path("M150,84 L198,80 L190,100 L200,116 L190,140 L156,138 C146,136 144,92 150,84Z", TO), path("M147,120 L198,120 L190,140 L156,138 C149,136 147,128 147,120Z", TD)], (172, 110), move=lambda u: (sq(u) - 2, 0), rot=lambda u: 4 * wave(u, 2))
    s.add([path("M204,80 L250,84 C256,92 254,136 246,138 L198,140 L208,116 L198,100Z", TO), path("M206,120 L253,120 C253,130 251,136 246,138 L198,140Z", TD)], (228, 110), move=lambda u: (2 - sq(u), 0), rot=lambda u: -4 * wave(u, 2))
    bowl_front(s)

def grains(s, c): 
    for i, x in enumerate((138, 168, 206, 244, 262)): s.add(el(x, 200 + i % 2 * 5, 8, 4, c), (x, 200), move=lambda u, i=i: (4 * wave(u, 1, i * .2), 2 * wave(u, 2, i * .3)))
BUB = [(138, 200, 10), (170, 206, 12), (204, 199, 11), (236, 206, 12), (262, 199, 9), (186, 196, 8), (222, 197, 8)]
@scene("simmer", 2.4, .3)
def _(s):
    pot_back(s, CREAM); pot_front(s); flames(s)
    j = lambda u: 2.2 * wave(u, 4) * bump(u, .1, .3, .6, .9)
    s.add([path("M96,196 C100,158 150,146 200,146 C250,146 300,158 304,196 C300,212 250,220 200,220 C150,220 100,212 96,196Z", ORD), path("M96,192 C100,156 150,144 200,144 C250,144 300,156 304,192 C296,206 250,213 200,213 C150,213 104,206 96,192Z", ORL),
           rr(180, 124, 40, 26, 12, PAN), line("M126,178 C140,166 158,162 174,160", CREAM, 8)], (104, 204), rot=lambda u: -2.2 * bump(u, .1, .3, .6, .9) + .35 * j(u), move=lambda u: (0, -2 - j(u) * .6))
    steam(s, (300, 90, 318), 172)
@scene("boil", 1.8, .3)
def _(s):
    pot_back(s, "CFE8F8")
    for i, x in enumerate((140, 168, 196, 226, 254)):
        s.add(line(f"M{x - 16},204 C{x - 8},192 {x + 6},214 {x + 16},200", YEL, 8), (x, 202), move=lambda u, i=i: (5 * wave(u, 1, i * .23), 3 * wave(u, 2, i * .31)))
    bubbles(s, BUB, WHITE, 2); pot_front(s); flames(s); steam(s, (146, 200, 254), 166)
@scene("simmer-sauce", 2.4, .3)
def _(s):
    pot_back(s, RED)
    for x, y in ((146, 201), (188, 206), (232, 199), (258, 205)): s.add([el(x, y, 11, 6, "8E3324"), el(x - 3, y - 2, 4, 2, "D98A78")], (x, y), move=lambda u, x=x: (4 * wave(u, 1, x / 90), 2 * wave(u, 1, x / 70)))
    bubbles(s, BUB, "F38B76"); pot_front(s); flames(s); steam(s, (146, 200, 254), 166)
@scene("steam", 2, .3)
def _(s):
    pot_back(s, "CFE8F8")
    for i, (x, y, k) in enumerate([(140, 182, 1.15), (258, 183, 1.1), (200, 178, 1.35), (170, 194, 1.1), (230, 195, 1.1)]):
        s.add(floret(x, y, k), (x, y), move=lambda u, i=i: (0, 4 * wave(u, 2, i * .21)), rot=lambda u, i=i: 4 * wave(u, 1, i * .3))
    bubbles(s, [(120, 200, 8), (276, 201, 8), (200, 211, 9)], WHITE, 2)
    pot_front(s); flames(s); steam(s, (140, 200, 260), 150)

@scene("drain", 1.6, .3)
def _(s):
    s.add([el(200, 344, 104, 13, WATER), el(180, 341, 44, 5, "C5E4FA")], (200, 344), scale=lambda u: (1 + .04 * wave(u, 2), 1))
    for i, x in enumerate((146, 173, 200, 227, 254)):
        for o in (0, .5):
            y = 274 + (12 if 1 <= i <= 3 else 0)
            s.add(path(f"M{x},{y - 12} C{x + 9},{y + 2} {x + 10},{y + 6} {x + 10},{y + 9} C{x + 10},{y + 22} {x - 10},{y + 22} {x - 10},{y + 9} C{x - 10},{y + 6} {x - 9},{y + 2} {x},{y - 12}Z", WATER), (x, y),
                  move=lambda u, o=o, i=i, y=y: (0, (326 - y) * ph(u, o + i * .17) ** 1.6), op=lambda u, o=o, i=i: bump(ph(u, o + i * .17), .04, .16, .84, .95))
    k = lambda u: (4 * wave(u, 2), -3 * abs(wave(u, 2)))
    s.add([line("M88,170 C58,164 58,192 90,190", STEELD, 11), line("M312,170 C342,164 342,192 310,190", STEELD, 11), el(200, 166, 116, 28, STEELL), el(200, 168, 104, 22, STEELD)], move=k)
    for i, (x, y) in enumerate([(126, 164), (154, 156), (184, 150), (216, 150), (246, 156), (274, 164), (140, 174), (170, 170), (200, 166), (232, 170), (260, 174)]):
        s.add([rr(x - 19, y - 12, 38, 26, 10, "E3A58C"), rr(x - 19, y - 12, 38, 18, 9, "F3C4B0"), line(f"M{x - 9},{y - 5} L{x + 8},{y - 5}", "FBE3D8", 3)], (x, y), rot=(i * 37) % 50 - 25, move=lambda u, i=i: (4 * wave(u, 2), -5 * abs(wave(u, 2, i * .11))))
    s.add([path(arc(84, 316, 166, 28) + " C314,236 268,276 200,276 C132,276 86,236 84,166Z", STEEL), path("M292,184 C308,178 316,172 316,166 C314,236 268,276 200,276 C256,264 288,228 292,184Z", STEELD), line(arc(84, 316, 166, 28), STEELL, 7)] +
          [el(x, y, 5.5, 5.5, "7E8896") for x, y in ((124, 208), (150, 214), (176, 218), (202, 219), (228, 217), (254, 212), (142, 234), (168, 240), (194, 242), (220, 240), (246, 233), (182, 260), (212, 259))], move=k)

@scene("grate", 1.2, .1)
def _(s):
    shadow(s, 334, 130)
    s.add(sum([[line(f"M{x},{y} C{x + 8},{y - 9} {x + 18},{y + 5} {x + 28},{y - 4}", c, 7)] for x, y, c in ((120, 326, ORANGE), (150, 320, ORL), (178, 327, ORANGE), (212, 321, ORL), (236, 327, ORANGE), (166, 312, ORANGE), (204, 311, ORANGE), (90, 329, ORL), (262, 329, ORL))], []))
    for i, x in enumerate((168, 200, 226)):
        s.add(line(f"M{x - 12},240 C{x - 4},232 {x + 4},246 {x + 12},238", ORANGE, 7), (x, 240), move=lambda u, i=i: (0, 76 * ph(u, i / 3)), rot=lambda u, i=i: 40 * ph(u, i / 3), op=lambda u, i=i: bump(ph(u, i / 3), .05, .2, .8, .95))
    s.add([line("M172,92 C172,46 228,46 228,92", PAN, 15), path("M164,88 L236,88 L262,298 L138,298 Z", STEEL), path("M218,88 L236,88 L262,298 L238,298 Z", STEELD), rr(156, 82, 88, 18, 8, STEELL), rr(130, 288, 140, 18, 8, STEELL)] +
          [path(f"M{x - 8},{y} C{x - 8},{y - 11} {x + 8},{y - 11} {x + 8},{y}Z", "6E7886") for r, y in enumerate((130, 156, 182, 208, 234, 260)) for x in ((176, 200) if r % 2 == 0 else (164, 188, 212))])
    s.add(carrot(0, 0, .82), (0, 0), move=lambda u: (246, 168 + 46 * wave(u)), rot=164)

@scene("mash", 1.2, .5)
def _(s):
    shadow(s); bowl_back(s, contents="E2B878")
    d = lambda u: 1 - bump(u, .1, .42, .52, .85)
    for i, (x, y) in enumerate([(134, 210), (158, 202), (186, 212), (216, 203), (242, 212), (264, 206), (200, 200), (172, 218), (228, 218)]):
        s.add([el(x, y, 17, 14, "EBC888"), el(x - 5, y - 4, 5, 4, CREAM)], (x, y + 10), scale=lambda u, i=i: (1 + (.16 if 2 <= i <= 7 else .03) * d(u), 1 - (.3 if 2 <= i <= 7 else .05) * d(u)))
    s.add(fork(206, 228, 160), (206, 228), move=lambda u: (16 * (1 - d(u)), -58 * (1 - d(u))), rot=lambda u: 16 + 5 * (1 - d(u)))
    bowl_front(s)

@scene("wrap", 3, .72)
def _(s):
    board(s)
    T, TD = "F5D9A6", "D9AE6C"
    r = lambda u: bump(u, .22, .5, .86, .98)
    s.add([rr(62, 262, 276, 17, 8.5, TD), rr(62, 260, 276, 13, 6.5, T)], (338, 270), scale=lambda u: (1 - .52 * r(u), 1))
    fade = lambda u: 1 - bump(u, .3, .42, .88, .97)
    s.add(leaf(130, 250, 1.1) + leaf(178, 250, 1.1) + leaf(226, 250, 1.1) + leaf(272, 250, 1.0) + [el(150, 238, 22, 13, PINK), el(186, 234, 24, 14, PINKD), el(222, 238, 22, 13, PINK), line("M136,232 L156,226", ORANGE, 6), line("M196,224 L218,228", ORANGE, 6)], (200, 260), op=fade, move=lambda u: (24 * r(u), 0))
    s.add([el(200, 226, 60, 54, TD), el(200, 224, 58, 51, T), line("M200,224 C212,212 226,226 214,240 C198,256 168,240 172,216 C176,192 216,186 234,206", TD, 7), el(199, 226, 13, 10, GREEN), el(209, 232, 6, 5, ORANGE)], (200, 278),
          move=lambda u: (-110 + 132 * seg(u, .22, .5), 0), rot=lambda u: -300 * (1 - seg(u, .22, .5)) * 0, scale=lambda u: .2 + .8 * r(u) + .05 * bump(u, .48, .54, .56, .64), op=lambda u: bump(u, .2, .3, .88, .97))

def oven(s, glow, inside):
    shadow(s, 340, 132)
    s.add([rr(78, 74, 244, 260, 24, STEEL), rr(78, 74, 244, 58, 24, STEELL), rr(78, 104, 244, 28, 0, STEELL), rr(104, 328, 40, 14, 5, PAN), rr(256, 328, 40, 14, 5, PAN)])
    s.add(rr(100, 158, 200, 152, 18, PAN))
    s.add(rr(112, 170, 176, 128, 12, "5A3422"))
    s.add([rr(112, 170, 176, 128, 12, ORANGE), el(200, 292, 78, 6, YEL)], op=glow)
    inside()
    s.add([rr(112, 144, 176, 13, 6.5, STEELD), path("M128,176 L158,176 L124,222 L124,182 Q124,176 128,176Z", WHITE, 28)])
    s.add([el(236, 103, 14, 14, PAN), el(276, 103, 14, 14, PAN), line("M276,103 L276,94", CREAM, 4)])
@scene("preheat", 2.8, .6)
def _(s):
    g = lambda u: .12 + .78 * bump(u, .1, .55, .8, .98)
    def inside():
        s.add([rr(116, 246, 168, 6, 3, STEELD)])
        for i, x in enumerate((150, 200, 250)):
            s.add(line(f"M{x},226 C{x - 12},214 {x + 12},202 {x},190", YEL, 7), (x, 210), move=lambda u, i=i: (0, 5 * wave(u, 2, i * .2)), op=lambda u: bump(u, .3, .6, .8, .95))
    oven(s, g, inside)
    s.add(line("M236,103 L236,94", CREAM, 4), (236, 103), rot=lambda u: 150 * bump(u, .02, .2, .86, .99))
    s.add([rr(104, 92, 76, 22, 8, PAN)])
    s.add(rr(110, 99, 64, 8, 4, ORANGE), (110, 103), scale=lambda u: (.12 + .88 * bump(u, .1, .55, .82, .98), 1))
def roast(name, food):
    @scene(name, 2.4, .3)
    def _(s):
        def inside():
            s.add(food, (200, 262), scale=lambda u: (1, 1 + .03 * wave(u, 2)))
            s.add([rr(124, 262, 152, 13, 6, STEEL), rr(130, 266, 140, 14, 7, STEELD)])
            steam(s, (156, 200, 244), 232, .9)
        oven(s, lambda u: .82 + .12 * wave(u, 2), inside)
        s.add(line("M236,103 L245,107", CREAM, 4)); s.add(rr(104, 92, 76, 22, 8, PAN)); s.add(rr(110, 99, 64, 8, 4, ORANGE))
roast("roast-vegetables", sum([cube(x, y, 25, "FFC078", "C95F14") for x, y in ((146, 252), (174, 252), (202, 252), (230, 252), (256, 252), (160, 231), (188, 230), (217, 231), (243, 232))], []))
roast("roast-salmon", floret(142, 244, .8) + floret(262, 244, .8) + [path("M160,262 C158,236 176,226 204,228 C230,230 246,240 246,262Z", "FF9A7B"), line("M182,234 C178,244 178,252 180,260", "FFD0BF", 5), line("M204,232 C200,242 200,252 202,260", "FFD0BF", 5), line("M226,236 C222,244 222,252 224,260", "FFD0BF", 5)])

@scene("spread", 2.4, .45)
def _(s):
    shadow(s, 334, 130)
    s.add(slice_bread(186, 322, 1.95))
    s.add(path("M112,190 C122,166 158,176 186,168 C216,162 250,168 260,190 C268,214 254,236 262,260 C264,292 236,300 206,294 C176,300 130,304 114,284 C104,262 118,240 110,220 C106,208 108,198 112,190Z", PEANUT), (186, 170), scale=lambda u: (1, .12 + .88 * bump(u, .02, .55, .88, .99)), op=lambda u: bump(u, .01, .08, .9, .99))
    sw = lambda u: bump(u, .02, .55, .88, .99)
    s.add([rr(-4, -11, 128, 24, 11, STEEL), rr(-4, -11, 128, 11, 5, STEELL), rr(118, -13, 74, 28, 13, ORANGE), el(18, 3, 30, 13, PEANUT)], (0, 0), move=lambda u: (176 + 46 * wave(u, 3) * sw(u), 172 + 112 * sw(u)), rot=lambda u: -24)

@scene("peel", 1.4, .5)
def _(s):
    board(s)
    s.add(carrot(196, 247, 1.42))
    p = lambda u: seg(u, .08, .62)
    s.add(line("M112,214 C160,209 210,215 262,223", ORL, 13), (112, 214), scale=lambda u: (max(.02, p(u)), 1), op=lambda u: bump(u, .06, .12, .8, .97))
    s.add([line("M0,0 C-14,-26 -40,-22 -36,-4 C-32,10 -14,4 -18,-8", ORANGE, 9)], (0, 0), move=lambda u: (112 + 150 * p(u), 205 + 8 * p(u) + 60 * seg(u, .64, .95)), rot=lambda u: 60 * p(u) + 40 * seg(u, .64, .95), scale=lambda u: .3 + .8 * p(u), op=lambda u: bump(u, .06, .16, .8, .96))
    s.add([rr(-8, -118, 24, 78, 12, LAVD), rr(-8, -118, 13, 78, 6.5, LAV), line("M4,-44 C-20,-32 -22,-16 -20,-2", STEELD, 9), line("M4,-44 C28,-32 28,-16 24,0", STEELD, 9), line("M-20,-2 L24,2", STEELL, 9)], (0, 0),
          move=lambda u: (116 + 150 * p(u) - 150 * seg(u, .68, .98), 209 + 9 * p(u) - 9 * seg(u, .68, .98) - 34 * bump(u, .62, .76, .84, .99)), rot=24)

def serve(name, food, hot=True):
    @scene(name, 2.6, .5)
    def _(s):
        shadow(s); bowl_back(s)
        s.add(food, (200, 226), scale=lambda u: (1 + .03 * wave(u), 1 + .035 * wave(u, 1, .5)))
        bowl_front(s)
        if hot: steam(s, (150, 200, 250), 156)
        for i, (x, y) in enumerate([(84, 130), (322, 116), (336, 196)]):
            s.add(path(f"M{x},{y - 16} Q{x + 3},{y - 3} {x + 16},{y} Q{x + 3},{y + 3} {x},{y + 16} Q{x - 3},{y + 3} {x - 16},{y} Q{x - 3},{y - 3} {x},{y - 16}Z", YEL), (x, y), scale=lambda u, i=i: .25 + .85 * (.5 + .5 * wave(u, 1, i * .33)), rot=lambda u, i=i: 20 * wave(u, 1, i * .33))
RICE = [el(200, 212, 88, 34, "FFFDF6"), el(168, 192, 40, 22, "FFFDF6"), el(216, 188, 52, 26, "FFFDF6")] + [el(x, y, 7, 3.5, "E9E2D0") for x, y in ((130, 208), (150, 192), (124, 220), (272, 206), (258, 194), (142, 214))]
serve("serve-rice", RICE + [path("M150,206 C146,176 176,162 206,164 C240,164 262,184 256,208 C240,226 166,226 150,206Z", "C4582F")] + pepper(182, 184) + pepper(232, 194) + floret(210, 180, .8) + [el(170, 202, 11, 8, "8E3324"), el(206, 208, 11, 8, "8E3324"), el(242, 208, 9, 7, YEL)])
serve("serve-chicken", RICE + meat(172, 184) + meat(208, 178) + meat(192, 202) + floret(246, 188, 1.05) + floret(140, 196, .85))
serve("serve-tofu", RICE + golden(168, 184) + golden(204, 178) + golden(188, 204) + pepper(228, 200) + floret(248, 186, 1.0) + floret(140, 196, .85) + [el(222, 178, 13, 9, ORANGE)])
@scene("serve-dip", 2.4, .1)
def _(s):
    shadow(s); bowl_back(s, contents="E9C88F")
    s.add([line("M136,220 C160,206 180,232 206,218 C222,210 240,212 256,220", CREAM, 6), el(170, 222, 6, 4, ORANGE)])
    s.add([rr(-13, -120, 26, 140, 11, ORANGE), rr(-13, -120, 11, 140, 5.5, ORL), rr(-13, -4, 26, 24, 10, "E9C88F")], (0, 0), move=lambda u: (226 + 6 * wave(u), 226 - 34 * bump(u, .05, .4, .55, .95)), rot=lambda u: 20 + 4 * wave(u))
    for x, r in ((128, -20), (152, -9)): s.add([rr(-12, -88, 24, 120, 10, ORANGE), rr(-12, -88, 10, 120, 5, ORL)], (0, 0), move=lambda u, x=x: (x, 214), rot=r)
    bowl_front(s)
def plate(name, food, hot=True, tray=False):
    @scene(name, 2.6, .5)
    def _(s):
        shadow(s, 318, 150)
        if tray: s.add([line("M58,268 L342,268", STEELD, 12), rr(66, 262, 268, 48, 16, STEEL), rr(66, 292, 268, 18, 9, STEELD), rr(82, 266, 236, 20, 10, PANLT)])
        else: s.add([el(200, 290, 158, 34, LAVD), el(200, 283, 158, 34, LAV), el(200, 281, 122, 23, LAVL)])
        s.add(food, (200, 288), scale=lambda u: (1 + .015 * wave(u), 1 + .03 * wave(u, 1, .5)))
        if hot: steam(s, (150, 200, 250), 168)
        for i, (x, y) in enumerate([(76, 164), (326, 150), (342, 226)]):
            s.add(path(f"M{x},{y - 16} Q{x + 3},{y - 3} {x + 16},{y} Q{x + 3},{y + 3} {x},{y + 16} Q{x - 3},{y + 3} {x - 16},{y} Q{x - 3},{y - 3} {x},{y - 16}Z", YEL), (x, y), scale=lambda u, i=i: .25 + .85 * (.5 + .5 * wave(u, 1, i * .33)), rot=lambda u, i=i: 20 * wave(u, 1, i * .33))
plate("serve-tray", floret(112, 246, 1.3) + floret(150, 238, 1.2) + sum([cube(x, y, 28, "FFC078", "D4701A") for x, y in ((250, 262), (282, 262), (266, 238), (296, 248))], []) +
      [path("M138,282 C134,246 160,232 196,234 C230,236 250,250 250,282 C220,290 166,290 138,282Z", "FF9A7B"), line("M168,242 C162,256 162,268 166,280", "FFD0BF", 6), line("M196,240 C190,254 190,268 194,282", "FFD0BF", 6), line("M224,246 C218,256 218,270 222,282", "FFD0BF", 6)], tray=True)
plate("serve-sandwich", [rr(110, 252, 180, 30, 13, CRUST), rr(116, 250, 168, 24, 11, BREAD)] + leaf(140, 246, 1.2) + leaf(188, 246, 1.2) + leaf(236, 246, 1.2) + leaf(264, 246, 1.0) +
      [rr(118, 220, 164, 22, 11, "E2B878"), el(150, 224, 8, 6, CREAM), el(196, 230, 8, 6, CREAM), el(240, 224, 8, 6, CREAM), line("M166,226 L178,232", ORANGE, 6), line("M212,223 L226,229", ORANGE, 6),
       path("M108,222 C104,186 134,174 200,174 C266,174 296,186 292,222Z", CRUST), path("M116,214 C116,190 142,182 200,182 C258,182 284,190 284,214Z", BREAD)], False)

@scene("cook", 2.4, .2)   # for a step that says no more than "cook"
def _(s):
    shadow(s, 334, 90)
    s.add([rr(154, 180, 12, 140, 6, STEELD), path("M134,146 L186,146 C186,178 172,190 160,190 C148,190 134,178 134,146Z", STEEL)] + [rr(134 + i * 14.3, 100, 9, 54, 4.5, STEEL) for i in range(4)], (160, 320), rot=lambda u: -8 + 5 * wave(u))
    s.add([rr(233, 170, 14, 150, 7, WOOD), rr(233, 170, 6, 150, 3, WOODL), el(240, 142, 30, 42, WOOD), el(240, 146, 20, 30, WOODD)], (240, 320), rot=lambda u: 8 - 5 * wave(u))

exec(compile((Path(__file__).parent / "library.py").read_text(), "library.py", "exec"))   # the rest of LIBRARY.md, drawn with the same parts

OUT.mkdir(parents=True, exist_ok=True)
for old in OUT.glob("cook-*.json"): old.unlink()
def short(x):
    """Tenths are enough for a 400-point drawing; colors keep their three decimals."""
    if isinstance(x, float): return int(x) if x == int(x) else x
    if isinstance(x, list): return [short(v) for v in x]
    if isinstance(x, dict): return {k: short(v) for k, v in x.items()}
    return x
for name, data in SCENES.items(): (OUT / f"cook-{name}.json").write_text(json.dumps(short(data), separators=(",", ":")))
print(len(SCENES), "animations,", sum(f.stat().st_size for f in OUT.glob("cook-*.json")) // 1024, "KB")
