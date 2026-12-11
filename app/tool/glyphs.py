# SF Symbols "regular" ağırlığına yakın, çizgiden dış hatta çevrilmiş glifler (28x28 ızgara).
import math, os, sys
W = 2.3  # çizgi kalınlığı (CupertinoIcons düzenli ağırlığına yakın)
N = 48   # çember parça sayısı

def area(p):
    return sum(p[i][0]*p[(i+1)%len(p)][1]-p[(i+1)%len(p)][0]*p[i][1] for i in range(len(p)))/2

def orient(p, cw=True):
    # SVG (y aşağı) koordinatında: pozitif alan = saat yönü
    a = area(p)
    return p if (a > 0) == cw else p[::-1]

def circle(cx, cy, r, n=N):
    return [(cx + r*math.cos(2*math.pi*i/n), cy + r*math.sin(2*math.pi*i/n)) for i in range(n)]

def ring(cx, cy, r, w=W):
    return [orient(circle(cx, cy, r+w/2)), orient(circle(cx, cy, r-w/2), cw=False)]

def rrect(x0, y0, x1, y1, r, n=10):
    pts = []
    for cx, cy, a0 in [(x1-r, y0+r, -90), (x1-r, y1-r, 0), (x0+r, y1-r, 90), (x0+r, y0+r, 180)]:
        for i in range(n+1):
            a = math.radians(a0 + 90*i/n)
            pts.append((cx + r*math.cos(a), cy + r*math.sin(a)))
    return pts

def rrect_ring(x0, y0, x1, y1, r, w=W):
    h = w/2
    return [orient(rrect(x0-h, y0-h, x1+h, y1+h, r+h)), orient(rrect(x0+h, y0+h, x1-h, y1-h, max(r-h, 0.2)), cw=False)]

def capsule(x0, y0, x1, y1, w=W, n=12):
    dx, dy = x1-x0, y1-y0; L = math.hypot(dx, dy); a = math.atan2(dy, dx); r = w/2
    pts = []
    for i in range(n+1):
        t = a - math.pi/2 + math.pi*i/n
        pts.append((x1 + r*math.cos(t), y1 + r*math.sin(t)))
    for i in range(n+1):
        t = a + math.pi/2 + math.pi*i/n
        pts.append((x0 + r*math.cos(t), y0 + r*math.sin(t)))
    return [orient(pts)]

def arc(cx, cy, r, a0, a1, w=W, n=24):
    # a0->a1 derece, yuvarlak uçlu
    h = w/2
    outer = [(cx+(r+h)*math.cos(math.radians(a0+(a1-a0)*i/n)), cy+(r+h)*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    inner = [(cx+(r-h)*math.cos(math.radians(a0+(a1-a0)*i/n)), cy+(r-h)*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)][::-1]
    pts = outer + inner
    shapes = [orient(pts)]
    for a in (a0, a1):
        shapes.append(orient(circle(cx+r*math.cos(math.radians(a)), cy+r*math.sin(math.radians(a)), h, 16)))
    return shapes

def polyline(points, w=W):
    out = []
    for i in range(len(points)-1):
        out += capsule(*points[i], *points[i+1], w=w)
    return out

def dot(cx, cy, r):
    return [orient(circle(cx, cy, r, 24))]

def svg(shapes):
    d = ''.join('M' + ' L'.join(f'{x:.3f} {y:.3f}' for x, y in s) + 'Z' for s in shapes)
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 28"><path d="{d}"/></svg>'

G = {}
# Anahtar: sol üstte halka, sağ alta uzanan gövde, iki diş
s = math.sqrt(0.5)
key = ring(9.5, 9.5, 5.0)
sx, sy = 9.5 + 6.0*s, 9.5 + 6.0*s
key += capsule(sx, sy, 22.5, 22.5)
for t in (17.6, 20.6):
    key += capsule(t, t, t + 2.8*s, t - 2.8*s)
G['key'] = key
# Cüzdan: gövde, kapak cebi ve düğme
wal = rrect_ring(4, 8, 24, 22, 3.2)
wal += polyline([(7, 8), (19, 4.6), (21, 8)])
wal += rrect_ring(17, 12.2, 24, 17.8, 2.6)
wal += dot(20.2, 15, 1.25)
G['wallet'] = wal
# Tişört: omuzlar, kollar, gövde ve yaka
tee = polyline([(10.5, 5), (4.8, 7.6), (2.6, 13.2), (6.6, 14.6), (7.2, 13.0), (7.2, 23.4), (20.8, 23.4), (20.8, 13.0), (21.4, 14.6), (25.4, 13.2), (23.2, 7.6), (17.5, 5)])
tee += arc(14, 5, 3.5, 0, 180)
G['tshirt'] = tee
# Sırt çantası: gövde, sap, ön cep
bp = rrect_ring(6, 8.5, 22, 24, 4.2)
bp += arc(14, 8.5, 3.6, 180, 360)
bp += rrect_ring(9.5, 15.5, 18.5, 21, 2.0)
bp += capsule(11.5, 15.5, 16.5, 15.5)
G['backpack'] = bp

out = sys.argv[1]
for name, shapes in G.items():
    open(os.path.join(out, f'{name}.svg'), 'w').write(svg(shapes))
print('ok', list(G))

def dart(G, path):
    lines = ["// Otomatik üretildi (tools: glyphs.py). Elle düzenlemeyin.",
             "// SF Symbols düzenli ağırlığına yakın, dış hatta çevrilmiş glifler; 28x28 ızgara.",
             "part of 'glyph_icon.dart';", "",
             "const Map<CustomGlyph, List<List<double>>> _glyphContours = {"]
    for name, shapes in G.items():
        lines.append(f"  CustomGlyph.{name}: [")
        for s in shapes:
            flat = ', '.join(f'{x:.2f}, {y:.2f}' for x, y in s)
            lines.append(f"    [{flat}],")
        lines.append("  ],")
    lines.append("};")
    open(path, 'w').write('\n'.join(lines) + '\n')

if len(sys.argv) > 2:
    dart(G, sys.argv[2])
    print('dart ok')
