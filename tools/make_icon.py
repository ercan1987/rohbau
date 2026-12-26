"""App-Symbol: goldener Turm mit Krone vor Neonhimmel. Schreibt docs/icon-192.png und docs/icon-512.png"""
import cairocffi as c, os
os.chdir(os.path.join(os.path.dirname(__file__), ".."))
def hx(h): return [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
for n in (192, 512):
    s = c.ImageSurface(c.FORMAT_RGB24, n, n); x = c.Context(s); x.scale(n / 100, n / 100)
    g = c.LinearGradient(0, 0, 0, 100); g.add_color_stop_rgb(0, *hx("2a1650")); g.add_color_stop_rgb(.62, *hx("ff2f92")); g.add_color_stop_rgb(1, *hx("ffb02e")); x.set_source(g); x.paint()
    for a, b, h, k in ((0, 17, 38, "1b1f3a"), (15, 15, 52, "232a4d"), (70, 15, 46, "232a4d"), (84, 18, 34, "1b1f3a")):
        x.rectangle(a, 100 - h, b, h); x.set_source_rgb(*hx(k)); x.fill()
        for q in range(int(b // 5)):
            for r in range(int(h // 7)):
                if (q * 3 + r * 5 + a) % 4: x.rectangle(a + 2 + q * 5, 100 - h + 3 + r * 7, 2.6, 3.6); x.set_source_rgb(*hx("ffd98a")); x.fill()
    x.rectangle(33, 40, 34, 60); x.set_source_rgb(*hx("e0a020")); x.fill(); x.rectangle(33, 40, 12, 60); x.set_source_rgb(*hx("ffcf4d")); x.fill()
    for q in range(4):
        for r in range(8): x.rectangle(36 + q * 7.6, 45 + r * 7.4, 5, 5); x.set_source_rgb(*hx("5a3a08" if (q + r) % 3 else "fff3c4")); x.fill()
    x.move_to(29, 40); x.line_to(25, 17); x.line_to(38, 28); x.line_to(50, 12); x.line_to(62, 28); x.line_to(75, 17); x.line_to(71, 40); x.close_path(); x.set_source_rgb(*hx("ffd23f")); x.fill_preserve(); x.set_source_rgb(*hx("121a26")); x.set_line_width(2.6); x.set_line_join(c.LINE_JOIN_ROUND); x.stroke()
    for q, k in ((38, "ff2f92"), (50, "12c8ff"), (62, "ff2f92")): x.arc(q, 34, 2.8, 0, 7); x.set_source_rgb(*hx(k)); x.fill()
    s.write_to_png(f"docs/icon-{n}.png")
