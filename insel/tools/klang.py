"""Erzeugt alle Klänge und die Musik nach assets/sfx. Braucht numpy und ffmpeg."""
import numpy as np, subprocess, os, wave
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); R = 32000; rng = np.random.default_rng(3)
T = lambda d: np.arange(int(R * d)) / R
env = lambda t, a, d: np.minimum(t / a, 1) * np.exp(-t / d)
sine = lambda f, t: np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / R)
N = lambda t: rng.normal(size=len(t))
def lp(x, f): X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (q / f) ** 4), len(x))
def bp(x, a, b): return lp(x, b) - lp(x, a)
def save(n, x, ogg=False, gain=.8):
    x = x / max(1e-9, np.abs(x).max()) * gain; f = f"/tmp/{n}.wav" if ogg else f"assets/sfx/{n}.wav"
    with wave.open(f, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", "4", f"assets/sfx/{n}.ogg"], check=True)
def put(a, x, s):
    i = int(s * R); m = min(len(x), len(a) - i)
    if m > 0: a[i:i + m] += x[:m]
def loop(x, k=.25): k = int(k * R); r = np.linspace(0, 1, k); x = x.copy(); x[:k] = x[:k] * r + x[-k:] * (1 - r); return x[:-k]
t = T(.1); save("klick", sine(620, t) * env(t, .002, .02) + sine(930, t) * env(t, .002, .012) * .5, gain=.45)
t = T(.3); save("plopp", sine(220 + 760 * np.exp(-t * 22), t) * env(t, .002, .05))
t = T(.4); save("boing", sine(150 + 260 * np.minimum(t / .22, 1) + 24 * np.sin(t * 95), t) * env(t, .004, .13) + .3 * sine(300 + 520 * np.minimum(t / .22, 1), t) * env(t, .004, .08))
t = T(.16); save("hopp", sine(280 + 900 * t, t) * env(t, .004, .05), gain=.5)
t = T(.25); save("landen", lp(N(t), 260) * env(t, .003, .05) * 2 + sine(95 - 120 * t, t) * env(t, .003, .05))
t = T(.1); save("schritt", bp(N(t), 180, 1100) * env(t, .004, .018), gain=.4)
t = T(.3); save("nein", lp(np.sign(sine(200 - 160 * t, t)), 700) * np.sin(np.pi * t / .3), gain=.35)
t = T(.5); save("tuer", sine(392, t) * env(t, .003, .1) + np.roll(sine(587, t) * env(t, .003, .14), int(.1 * R)), gain=.5)
t = T(1.5); save("misch", lp(np.sign(sine(58 + 26 * np.sin(np.pi * t / 1.5), t)), 380) * .5 + bp(N(t), 250, 2200) * np.clip(np.sin(t * 34), 0, 1) ** 3 * np.sin(np.pi * t / 1.5) * 2 + lp(N(t), 200) * .8)
t = T(.8); save("matsch", bp(N(t), 90, 700) * np.sin(np.pi * np.minimum(t / .5, 1)) * (.5 + .5 * np.sin(t * 60)) * 2 + sine(130 + 50 * np.sin(t * 22), t) * env(t, .02, .18))
t = T(1.6); save("bumm", lp(N(t), 380) * env(t, .003, .35) * 3 + sine(100 * np.exp(-t * 4) + 32, t) * env(t, .002, .4) * 1.6)
t = T(1.1); save("kuppel", bp(N(t), 500, 3600) * np.sin(np.pi * t / 1.1) * .8 + sine(180 + 420 * t / 1.1, t) * np.sin(np.pi * t / 1.1) * .6 + sine(270 + 630 * t / 1.1, t) * np.sin(np.pi * t / 1.1) * .3)
t = T(.7); h = lambda f, t: np.sign(sine(f, t)) + np.sign(sine(f * 1.26, t)); ga = ((t < .16) | ((t > .26) & (t < .62))) * 1.0; save("hupe", lp(h(330, t) * lp(ga, 60), 1700), gain=.45)
t = T(.8); save("tut", lp(np.sign(sine(147, t)) + .6 * np.sign(sine(110, t)), 700) * np.minimum(1, t / .05) * np.minimum(1, np.maximum(0, .8 - t) / .15), gain=.5)
t = T(.5); save("rumms", lp(N(t), 420) * env(t, .003, .08) * 3 + sine(90 * np.exp(-t * 6) + 40, t) * env(t, .002, .12) * 1.4)
t = T(.9); save("zisch", bp(N(t), 2200, 9000) * env(t, .01, .25))
t = T(.55); save("maeh", lp(np.sign(sine(310 + 18 * np.sin(t * 95), t)), 1500) * np.minimum(1, t / .04) * np.minimum(1, (.55 - t) / .12) + .3 * bp(N(t), 500, 1500) * .3, gain=.4)
a = np.zeros(int(R * .8)); [put(a, (sine(f, T(.4)) + .5 * sine(2.7 * f, T(.4))) * env(T(.4), .001, .08), i * .07) for i, f in enumerate((1568, 1976, 2349, 3136))]; save("schluessel", a, gain=.45)
a = np.zeros(int(R * .5)); [put(a, lp(np.sign(sine(f * (1 + .1 * np.sin(T(.09) * 60)), T(.09))), 1300) * np.sin(np.pi * T(.09) / .09), i * .085) for i, f in enumerate((240, 300, 260, 330, 250))]; save("plapper", a, gain=.4)
t = T(1.3); save("rakete", sine(300 + 1500 * np.minimum(t / .5, 1), t) * (t < .5) * .25 * np.minimum(t / .05, 1) + np.roll(lp(N(t), 1200) * env(t, .002, .16) * 1.6 + bp(N(t), 3000, 9000) * env(t, .01, .3) * .4, int(.5 * R)))
t = T(2.25); save("motor", loop(lp(np.sign(sine(52.0, t)) + .6 * np.sign(sine(78.0, t)), 360) * (.85 + .15 * np.sin(2 * np.pi * 12 * t)) + bp(N(t), 200, 700) * .12), True, .55)
def kal(f, d=1.4): t = T(d); return (sine(f, t) + .35 * sine(f * 2.76, t) * np.exp(-t * 14) + .15 * sine(f * 5.4, t) * np.exp(-t * 30)) * env(t, .002, .3)
m = lambda n: 440 * 2 ** ((n - 69) / 12)
a = np.zeros(int(R * 1.2)); [put(a, kal(m(n), 1.0), i * .09) for i, n in enumerate((67, 72, 76))]; save("auftrag", a, gain=.6)
a = np.zeros(int(R * 2.6)); [put(a, kal(m(n)), s) for n, s in ((60, 0), (64, .1), (67, .2), (72, .3), (76, .45), (79, .6), (84, .8), (72, .8))]; save("sieg", a, gain=.7)
t = T(2.25); save("saug", loop(bp(N(t), 350, 2400) * (.8 + .2 * np.sin(t * 2 * np.pi * 8)) + lp(np.sign(sine(118.0, t)), 500) * .35), True, .6)
t = T(2.25); save("spruehen", loop(bp(N(t), 1400, 6500) * (.8 + .2 * np.sin(t * 2 * np.pi * 14)) + lp(np.sign(sine(86.0, t)), 420) * .3), True, .55)
t = T(8.25); save("meer", loop(lp(N(t), 700) * (.45 + .35 * np.sin(2 * np.pi * t / 4 - 1) + .15 * np.sin(2 * np.pi * t / 8))), True, .6)
t = T(4.25); reg = bp(N(t), 900, 7000) * .5 + lp(N(t), 400) * .35
for _ in range(260): q = T(.05); put(reg, sine(rng.uniform(1400, 3600), q) * env(q, .001, .008) * rng.uniform(.3, 1.1), rng.uniform(0, 4.15))
save("regen", loop(reg), True, .6)
# Musik: Kalimba, weicher Bass, Shaker, Handtrommel, Luft
def pad(f, d): t = T(d); return (sine(f, t) + sine(f * 1.004, t) + .4 * sine(f * 2, t)) * np.sin(np.pi * t / d) ** .6
def bas(f): t = T(.6); return (sine(f, t) + .3 * sine(2 * f, t)) * env(t, .008, .22)
def sh(): t = T(.08); return bp(N(t), 5000, 12000) * np.sin(np.pi * t / .08) ** 2
def tr(f): t = T(.3); return sine(f * (1 + .6 * np.exp(-t * 40)), t) * env(t, .002, .07)
b = 60 / 88; AK = [(48, (60, 64, 67, 71)), (45, (57, 60, 64, 67)), (41, (57, 60, 65, 69)), (43, (59, 62, 67, 69))]
ME = [[0, 7, 12, 7, 16, 12, 7, 4], [0, 7, 12, 15, 12, 7, 3, 7], [0, 7, 12, 16, 19, 16, 12, 7], [0, 7, 14, 12, 7, 5, 2, 7]]
L = int(R * b * 4 * 16); a = np.zeros(L + R * 3)
for k in range(16):
    g, c = AK[k % 4]; z = k * 4 * b
    for n in c[:3]: put(a, pad(m(n), 4.4 * b) * .05, z)
    put(a, bas(m(g - 12)) * .5, z); put(a, bas(m(g - 5)) * .35, z + 2.5 * b)
    if k % 8 != 7:
        for i, n in enumerate(ME[k % 4]):
            if (k // 4 == 2 and i % 2) or (i == 3 and k % 2): continue
            put(a, kal(m(g + 12 + n)) * (.32 if i % 2 == 0 else .2), z + i * .5 * b)
    if k >= 4:
        for i in range(8): put(a, sh() * (.10 if i % 2 else .05), z + i * .5 * b)
        put(a, tr(150) * .3, z); put(a, tr(220) * .2, z + 1.5 * b); put(a, tr(150) * .25, z + 2.5 * b); put(a, tr(220) * .16, z + 3 * b)
    if k in (6, 7, 10, 11, 14): [put(a, kal(m(n)) * .22, z + s * b) for n, s in ((84, 0), (83, 1), (79, 1.5), (76, 3))]
a[:len(a) - L] += a[L:]; save("insel", a[:L], True, .6)

# Festmusik: schneller, mit Bläsern
b = 60 / 124; L = int(R * b * 4 * 8); a = np.zeros(L + R * 2)
def bla(f, d): t = T(d); return lp(np.sign(sine(f, t)) + np.sign(sine(f * 1.006, t)), 2100) * np.minimum(1, t / .02) * np.minimum(1, np.maximum(0, d - t) / .05) * .3
for k in range(8):
    g, c = AK[k % 4]; z = k * 4 * b
    for i in range(4): put(a, bas(m(g - 12 if i % 2 == 0 else g - 5)) * .6, z + i * b); put(a, tr(120) * .5, z + i * b); put(a, sh() * .16, z + (i + .5) * b); [put(a, bla(m(n), b * .3) * .5, z + (i + .5) * b) for n in c[:3]]
    for i, n in enumerate(ME[k % 4]): put(a, kal(m(g + 12 + n)) * .3, z + i * .5 * b)
    for s, n in [[(0, 79), (.75, 79), (1.5, 81), (2, 84), (3, 81)], [(0, 76), (.75, 76), (1.5, 79), (2, 81), (3, 79)], [(0, 77), (.75, 77), (1.5, 81), (2, 84), (3, 86)], [(0, 83), (1, 79), (2, 86), (3, 83)]][k % 4]: put(a, bla(m(n), b * .6) * .8, z + s * b)
a[:len(a) - L] += a[L:]; save("fest", a[:L], True, .6)
