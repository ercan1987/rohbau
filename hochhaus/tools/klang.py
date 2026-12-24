"""Erzeugt alle Klänge und die Musik nach assets/sfx. Braucht numpy und ffmpeg."""
import numpy as np, subprocess, os, wave
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); R = 32000; rng = np.random.default_rng(7)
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
t = T(.1); save("klick", bp(N(t), 1200, 5000) * env(t, .001, .009) + sine(520, t) * env(t, .001, .02), gain=.5)
t = T(.9); save("rumms", lp(N(t), 300) * env(t, .003, .16) * 3 + sine(80 * np.exp(-t * 6) + 38, t) * env(t, .002, .2) * 1.6 + bp(N(t), 700, 3500) * env(t, .002, .05) * .6)
t = T(.35); save("haken", sum(sine(f, t) / k for k, f in enumerate((610, 1430, 2310), 1)) * env(t, .001, .07) + bp(N(t), 2000, 7000) * env(t, .001, .01))
t = T(.4); save("los", bp(N(t), 900, 4000) * env(t, .004, .05) + sine(300 - 260 * t, t) * env(t, .003, .08))
t = T(.7); h = lambda f, t: np.sign(sine(f, t)) + np.sign(sine(f * 1.26, t)); g = ((t < .16) | ((t > .26) & (t < .62))) * 1.0; save("hupe", lp(h(370, t) * lp(g, 60), 1700), gain=.45)
t = T(.5); save("tuer", sine(660, t) * env(t, .003, .12) + np.roll(sine(520, t) * env(t, .003, .16), int(.16 * R)), gain=.5)
t = T(.34); save("ja", sine(420 + 520 * t / .34, t) * np.sin(np.pi * t / .34) + .3 * sine(840 + 1040 * t / .34, t) * np.sin(np.pi * t / .34), gain=.4)
t = T(.42); save("nein", lp(np.sign(sine(210 - 130 * t / .42 + 9 * np.sin(t * 60), t)), 1100) * np.sin(np.pi * t / .42), gain=.4)
t = T(.7); save("beton", bp(N(t), 120, 900) * (np.sin(t * 40) ** 2) * np.sin(np.pi * t / .7) * 1.5 + sine(160 + 60 * np.sin(t * 25), t) * env(t, .02, .2))
t = T(.9); f = 196 * (1 + .02 * np.exp(-t * 9)); save("seil", (sine(f, t) + .6 * sine(2 * f, t) + .4 * sine(3 * f, t)) * env(t, .001, .2) + bp(N(t), 1500, 5000) * env(t, .001, .02))
t = T(.6); save("riss", bp(N(t), 500, 6000) * (env(t, .001, .03) + np.roll(env(t, .001, .05), int(.12 * R)) + np.roll(env(t, .001, .08), int(.2 * R))))
t = T(.5); save("bumm", sine(120 * np.exp(-t * 20) + 48, t) * env(t, .002, .13))
t = T(1.2); save("grollen", lp(N(t), 110) * np.sin(np.pi * t / 1.2))
a = np.zeros(int(R * .9)); 
for i, f in enumerate([988, 1319]): t = T(.6); put(a, (sine(f, t) + .4 * sine(f * 2.01, t)) * env(t, .002, .13), i * .09)
put(a, bp(N(T(.1)), 2000, 8000) * env(T(.1), .001, .02), 0); save("kasse", a, gain=.6)
a = np.zeros(int(R * 2.8))
for i, (n, s) in enumerate([(523, 0), (523, .15), (523, .3), (698, .45), (659, .75), (698, .9), (880, 1.05), (1047, 1.35)]):
    for q in (1, 1.26, 1.5): t = T(1.0); put(a, lp(np.sign(sine(n * q / 1, t)), 2600) * env(t, .008, .22) * .4, s)
save("sieg", a)
a = np.zeros(int(R * 1.7))
for i, f in enumerate([330, 311, 294, 220]): t = T(.8); put(a, lp(np.sign(sine(f + 5 * np.sin(t * 32), t)), 1200) * env(t, .012, .24), i * .24)
save("pech", a)
L = 4.0; t = T(L); x = lp(N(t), 900) - lp(N(t), 180); m = .6 + .3 * np.sin(2 * np.pi * t / L) + .2 * np.sin(6 * np.pi * t / L + 1); x *= m; k = int(.3 * R); r = np.linspace(0, 1, k); x[:k] = x[:k] * r + x[-k:] * (1 - r); save("wind", x[:-k], True, .7)
t = T(2.0); save("motor", lp(np.sign(sine(55.0, t)) + .5 * np.sign(sine(110.5, t)), 500) + bp(N(t), 300, 900) * .1, True, .5)
# Musik: Tuba, Akkordeon, Marimba, Werkzeugschlagzeug
m = lambda n: 440 * 2 ** ((n - 69) / 12)
def tuba(f, d=.3): t = T(d); return lp(np.sign(sine(f, t)) + sine(f, t) * 1.5, 420) * np.minimum(1, t / .015) * np.minimum(1, np.maximum(0, d - t) / .06)
def akk(f, d=.16): t = T(d); return lp(np.sign(sine(f, t)) + np.sign(sine(f * 1.007, t)), 2300) * np.minimum(1, t / .012) * np.minimum(1, np.maximum(0, d - t) / .04) * .3
def mar(f): t = T(.6); return (sine(f, t) + .35 * sine(3.93 * f, t) * np.exp(-t * 26)) * env(t, .002, .13)
def ham(): t = T(.14); return (sine(1830, t) + .6 * sine(2790, t)) * env(t, .001, .025)
def saege(): t = T(.16); return bp(N(t), 2500, 7000) * np.sin(np.pi * t / .16) ** 2
def kick(): t = T(.22); return sine(140 * np.exp(-t * 26) + 48, t) * env(t, .002, .08) * 1.6
AK = [(48, (60, 64, 67)), (45, (57, 60, 64)), (41, (57, 60, 65)), (43, (59, 62, 65))]
ME = [[(0, 72), (.5, 76), (1, 79), (1.5, 76), (2, 81), (3, 79)], [(0, 76), (.5, 72), (1, 76), (2, 72), (2.5, 69)], [(0, 77), (.5, 81), (1, 84), (1.5, 81), (2, 79), (2.5, 77)], [(0, 74), (1, 71), (1.5, 74), (2, 79)],
      [(0, 84), (1, 79), (1.5, 76), (2, 79)], [(0, 81), (1, 76), (2, 72), (3, 76)], [(0, 77), (.5, 76), (1, 77), (1.5, 81), (2, 84)], [(0, 83), (1, 79), (2, 74), (3, 67)]]
def lied(bpm, takte, sturm):
    b = 60 / bpm; L = int(R * b * 4 * takte); a = np.zeros(L + R)
    for k in range(takte):
        g, c = AK[k % 4]; z = k * 4 * b
        if sturm: g, c = [(45, (57, 60, 64)), (45, (57, 60, 64)), (41, (57, 60, 65)), (40, (56, 59, 64))][k % 4]
        for i in range(4):
            put(a, tuba(m(g - (5 if i == 2 else 0) - 12), b * .7) * .6, z + i * b)
            for n in c: put(a, akk(m(n), b * .32) * .5, z + (i + .5) * b)
            put(a, kick() * .7, z + i * b) if i % 2 == 0 or sturm else put(a, ham() * .4, z + i * b)
            put(a, saege() * .22, z + (i + .5) * b)
            if sturm: put(a, ham() * .25, z + (i + .75) * b)
        if sturm:
            for i in range(8): put(a, mar(m([69, 72, 76, 72, 77, 76, 72, 71][i] + (-1 if k % 4 == 3 and i in (0,) else 0))) * .35, z + i * .5 * b)
        elif k % 16 < 12:
            for s, n in ME[k % 8]: put(a, mar(m(n)) * .42, z + s * b)
    a[:len(a) - L] += a[L:]; return a[:L]
save("bau", lied(116, 16, False), True, .6); save("sturm", lied(150, 8, True), True, .6)
