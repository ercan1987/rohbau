"""App-Symbol fürs Handy: gelber Helm über Ziegeln. Schreibt docs/icon-192.png und docs/icon-512.png"""
import cairocffi as c, math, os
os.chdir(os.path.join(os.path.dirname(__file__), ".."))
def hx(h): return [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
for n in (192, 512):
    s = c.ImageSurface(c.FORMAT_RGB24, n, n); x = c.Context(s); x.scale(n / 100, n / 100)
    x.set_source_rgb(*hx("1f5fae")); x.paint()
    for r in range(3):
        for k in range(-1, 5):
            x.rectangle(k * 26 + (13 if r % 2 else 0) + 1, 64 + r * 13 + 1, 24, 11); x.set_source_rgb(*hx("e8632c" if (k + r) % 3 else "c94f1f")); x.fill()
    x.set_source_rgb(*hx("f2b01e")); x.arc(50, 56, 25, math.pi, 0); x.fill(); x.rectangle(19, 54, 62, 7); x.fill()
    x.set_source_rgb(*hx("ffd673")); x.rectangle(45, 28, 10, 26); x.fill()
    s.write_to_png(f"docs/icon-{n}.png")
