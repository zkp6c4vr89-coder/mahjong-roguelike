"""Synthesises every game sound from scratch (numpy/scipy). Nothing here reads, copies or processes any
third-party audio: the reference pack was only used to choose rough lengths and brightness.
usage: python3 -I make_sfx.py <out_dir>      (writes 16-bit mono WAV; Godot imports WAV directly)"""
import sys, os, subprocess, json
import numpy as np
from scipy import signal

SR = 44100
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)


def rng_for(name):
    return np.random.default_rng(abs(hash(name)) % (2**32) if False else sum(ord(c) * (i + 7) for i, c in enumerate(name)))


def T(d, sr=SR):
    return np.arange(int(d * sr)) / sr


def env(n, a=0.002, decay=20.0, sr=SR):
    t = np.arange(n) / sr
    e = np.exp(-decay * t)
    k = max(int(a * sr), 1)
    e[:k] *= np.linspace(0, 1, k)
    return e


def sine(f, d, decay=10.0, a=0.002, ph=0.0):
    t = T(d)
    if np.ndim(f):
        f = np.asarray(f, dtype=float)
        f = f[:len(t)] if len(f) >= len(t) else np.pad(f, (0, len(t) - len(f)), mode='edge')
    phase = 2 * np.pi * np.cumsum(f * np.ones_like(t)) / SR if np.ndim(f) else 2 * np.pi * f * t
    return np.sin(phase + ph) * env(len(t), a, decay)


def bell(f, d, decay=8.0, ratios=(1, 2.76, 5.4, 8.93), amps=(1, .5, .3, .15), a=0.001):
    out = np.zeros(int(d * SR))
    for r, am in zip(ratios, amps):
        out += am * sine(f * r, d, decay * (1 + 0.5 * r / ratios[-1] * 2), a)
    return out


def noise(d, rng):
    return rng.standard_normal(int(d * SR))


def band(x, lo, hi, order=2):
    hi = min(hi, SR / 2 - 100)
    sos = signal.butter(order, [lo, hi], btype='band', fs=SR, output='sos')
    return signal.sosfilt(sos, x)


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype='low', fs=SR, output='sos'), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype='high', fs=SR, output='sos'), x)


def swept_noise(d, f0, f1, rng, q=0.35):
    """Noise through a band whose centre glides from f0 to f1 (whooshes, slides)."""
    n = int(d * SR)
    x = noise(d, rng)
    out = np.zeros(n)
    steps = 24
    for s in range(steps):
        a, b = s * n // steps, (s + 1) * n // steps
        fc = f0 * (f1 / f0) ** ((s + .5) / steps)
        seg = band(x, fc * (1 - q), fc * (1 + q))
        w = np.hanning(2 * (b - a))
        out[a:b] += seg[a:b] * w[:b - a] * 0 + seg[a:b]
    return out


def fit(x, d, fade=0.004):
    n = int(d * SR)
    x = x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))
    k = int(fade * SR)
    x = x.copy()
    x[:min(k, 80)] *= np.linspace(0, 1, min(k, 80))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def mix(*parts, d=None):
    n = max(len(p) for p in parts) if d is None else int(d * SR)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p[:n]
    return out


def at(x, t, d=None):
    return np.concatenate([np.zeros(int(t * SR)), x])


def crackle(d, rng, density=40, lo=1500, hi=9000, decay=300):
    n = int(d * SR)
    out = np.zeros(n)
    hits = rng.random(n) < density / SR
    idx = np.nonzero(hits)[0]
    for i in idx:
        L = min(int(0.02 * SR), n - i)
        out[i:i + L] += rng.uniform(.2, 1) * rng.standard_normal(L) * np.exp(-decay * np.arange(L) / SR)
    return band(out, lo, hi)


def loopify(x, xf=1.5):
    k = int(xf * SR)
    head, tail = x[:k], x[-k:]
    w = np.linspace(0, 1, k)
    y = x[:-k].copy()
    y[:k] = head * w + tail * (1 - w)
    return y


S = {}


def reg(name, fn):
    S[name] = fn


# ---------------------------------------------------------------- cards
def card(v):
    def f():
        r = rng_for('card%d' % v)
        d = {1: .65, 3: .5}[v]
        click = band(noise(.05, r), 2200 + 600 * v, 7000) * env(int(.05 * SR), .0005, 90)
        thump = sine(150 + 20 * v, .12, 40) * .8
        return fit(mix(click * 1.2, thump, at(click * .35, .035)), d)
    return f


for v in (1, 3):   # there is no card2 (the card family is card1 + card3)
    reg('card%d' % v, card(v))
reg('cardFan2', lambda: fit(mix(*[at(band(noise(.06, rng_for('f%d' % i)), 3000, 8000) * env(int(.06 * SR), .0005, 70), .09 * i) * (.5 + .08 * i) for i in range(7)]), .77))
for v, d, a, b in ((1, .45, 2500, 7000), (2, .36, 3000, 8000)):
    reg('cardSlide%d' % v, lambda v=v, d=d, a=a, b=b: fit(swept_noise(d, a, b, rng_for('cs%d' % v)) * np.hanning(int(d * SR)) ** .6 * 3, d))
reg('paper1', lambda: fit(band(noise(.07, rng_for('p')), 2000, 6000) * env(int(.07 * SR), .001, 60), .07))
for nme, d, a, b in (('whoosh', .39, 700, 3200), ('whoosh1', .6, 400, 1800), ('whoosh2', .6, 1800, 400)):
    reg(nme, lambda nme=nme, d=d, a=a, b=b: fit(swept_noise(d, a, b, rng_for(nme)) * np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 1.5 * 3, d))
reg('whoosh_long', lambda: fit(swept_noise(7.8, 300, 3000, rng_for('wl'), .5) * np.linspace(0, 1, int(7.8 * SR)) ** 2.2 * np.linspace(1, .5, int(7.8 * SR)), 7.8, .5))

# ---------------------------------------------------------------- scoring
for v, d in ((1, .25), (2, .42)):
    reg('chips%d' % v, lambda v=v, d=d: fit(mix(*[at(bell(3200 + 900 * k + 300 * v, .12, 40, (1, 2.4), (1, .4)), .045 * k) * (1 - .15 * k) for k in range(3 + v)]), d))
reg('multhit1', lambda: fit(mix(sine(np.linspace(230, 90, int(.3 * SR)), .3, 12) * 1.1, bell(740, .5, 9, (1, 1.5, 2.01), (.6, .3, .2))), .59))
reg('multhit2', lambda: fit(mix(sine(np.linspace(260, 80, int(.35 * SR)), .35, 10) * 1.2, bell(880, .6, 8, (1, 1.5, 2.01), (.7, .4, .25)), at(bell(1320, .4, 10), .08) * .6), .69))
reg('highlight1', lambda: fit(mix(sine(np.linspace(520, 1500, int(.3 * SR)), .3, 9) * .8, bell(1040, .25, 14, (1, 2), (.5, .2))), .3))
reg('highlight2', lambda: fit(mix(bell(1568, .5, 9, (1, 1.5, 2), (1, .5, .3)), at(bell(2352, .3, 12), .05) * .5), .51))
reg('timpani', lambda: fit(mix(sine(np.linspace(150, 88, int(.4 * SR)), .74, 6) * 1.2, band(noise(.05, rng_for('t')), 200, 1200) * env(int(.05 * SR), .0005, 60) * 1.5, sine(176, .74, 5) * .3), .74))
reg('gong', lambda: fit(mix(*[sine(f, 1.17, 3.2 + .4 * i) * a for i, (f, a) in enumerate(((98, 1), (146, .7), (226, .5), (317, .35), (452, .2)))], band(noise(.08, rng_for('g')), 300, 2500) * env(int(.08 * SR), .001, 40)), 1.17, .08))
reg('slice1', lambda: fit(mix(swept_noise(.25, 9000, 3000, rng_for('s'), .4) * env(int(.25 * SR), .001, 18) * 2, sine(np.linspace(3600, 2200, int(.15 * SR)), .15, 25) * .5), .3))

# ---------------------------------------------------------------- money
for v in range(1, 8):
    def coin(v=v):
        r = rng_for('coin%d' % v)
        f0 = 2300 + 330 * ((v * 3) % 5)
        gap = .05 + .01 * (v % 3)
        p1 = bell(f0, .25, 14, (1, 1.51, 2.3), (1, .5, .3))
        p2 = at(bell(f0 * 1.335, .3, 12, (1, 1.51, 2.3), (1, .5, .3)), gap) * .85
        d = [.41, .33, .34, .29, .37, .61, .36][v - 1]
        return fit(mix(p1, p2), d, .02)
    reg('coin%d' % v, coin)
reg('gold_seal', lambda: fit(mix(bell(1318, .5, 7, (1, 1.5, 2, 3), (1, .6, .4, .2)), at(bell(1760, .4, 8), .06) * .7, band(noise(.3, rng_for('gs')), 6000, 12000) * env(int(.3 * SR), .003, 14) * .3), .54, .03))

# ---------------------------------------------------------------- ui
reg('button', lambda: fit(mix(sine(620, .15, 28) * .8, band(noise(.02, rng_for('b')), 1500, 7000) * env(int(.02 * SR), .0003, 150), sine(1240, .1, 35) * .3), .5, .03))
reg('cancel', lambda: fit(mix(sine(np.linspace(330, 250, int(.2 * SR)), .2, 11) * .8, at(sine(np.linspace(250, 190, int(.25 * SR)), .25, 9), .1) * .8), .49, .03))
reg('generic1', lambda: fit(mix(sine(900, .08, 45) * .7, band(noise(.01, rng_for('gn')), 2000, 6000) * env(int(.01 * SR), .0003, 200)), .17))
reg('other1', lambda: fit(mix(swept_noise(.3, 800, 2200, rng_for('o')) * np.hanning(int(.3 * SR)) * 1.5, at(bell(660, .3, 12, (1, 2), (.7, .3)), .12)), .52, .03))

# ---------------------------------------------------------------- packs
for v, d in zip(range(1, 6), (.74,) * 5):
    reg('crumple%d' % v, lambda v=v, d=d: fit(crackle(d, rng_for('cr%d' % v), 90 + 10 * v, 1200, 8000) * np.hanning(int(d * SR)) ** .4 * 1.4, d))
for v in (1, 2):
    reg('crumpleLong%d' % v, lambda v=v: fit(crackle(3.96, rng_for('cl%d' % v), 70, 900, 7000) * (.5 + .5 * np.sin(np.linspace(0, 9, int(3.96 * SR)) ** .9)) ** 1.3 * 1.4, 3.96, .1))


def magic(d, seed, base):
    def f():
        r = rng_for('mc%d' % seed)
        parts = [crackle(d, r, 40, 900, 6000) * .6]
        for i in range(int(d * 3.5)):
            parts.append(at(bell(base * (1, 1.25, 1.5, 2, 2.5)[i % 5], .5, 6, (1, 2.01), (.6, .2)), min(i * .28, d - .3)) * .4)
        return fit(mix(*parts, d=d) * np.hanning(int(d * SR)) ** .3, d, .08)
    return f


reg('magic_crumple', magic(6.39, 1, 330))
reg('magic_crumple2', magic(2.49, 2, 392))
reg('magic_crumple3', magic(1.57, 3, 440))

# ---------------------------------------------------------------- consumables, editions
reg('tarot1', lambda: fit(mix(bell(523, .34, 10, (1, 2, 3), (1, .4, .2)), at(bell(784, .3, 11), .06) * .6), .34, .03))
reg('tarot2', lambda: fit(mix(bell(587, .45, 8, (1, 2, 3), (1, .4, .2)), at(bell(880, .35, 9), .09) * .6, at(bell(1175, .3, 10), .17) * .4), .45, .03))
for v in (1, 2):
    reg('foil%d' % v, lambda v=v: fit(mix(*[sine(f * (1 + .004 * v), .65, 4, .01) * a for f, a in ((392, 1), (494, .7), (587, .6), (784, .4))], band(noise(.65, rng_for('fo%d' % v)), 5000, 11000) * (.5 + .5 * np.sin(2 * np.pi * 9 * T(.65))) * env(int(.65 * SR), .01, 4) * .25), .65, .05))
reg('holo1', lambda: fit(mix(*[sine(f, 1.12, 2.5, .04) * a * (.7 + .3 * np.sin(2 * np.pi * (4 + i) * T(1.12))) for i, (f, a) in enumerate(((330, 1), (440, .7), (554, .6), (660, .5), (880, .3)))]), 1.12, .1))
reg('polychrome1', lambda: fit(mix(*[at(bell(f, .6, 6, (1, 2, 3), (1, .4, .2)), .13 * i) * (1 - .1 * i) for i, f in enumerate((523, 659, 784, 1047, 1319))]), 1.54, .1))
reg('negative', lambda: fit(mix(sine(np.linspace(220, 110, int(1.09 * SR)), 1.09, 2.5, .03), sine(np.linspace(233, 104, int(1.09 * SR)), 1.09, 2.5, .03), sine(np.linspace(110, 55, int(1.09 * SR)), 1.09, 2, .03) * .8) * .6, 1.09, .1))
for v in range(1, 7):
    def glass(v=v):
        r = rng_for('gl%d' % v)
        parts = [band(noise(.04, r), 3000, 12000) * env(int(.04 * SR), .0003, 80) * 1.2]
        for i in range(14):
            parts.append(at(bell(r.uniform(3200, 9500), .3, r.uniform(14, 30), (1, 2.9), (1, .3)), r.uniform(0, .38)) * r.uniform(.12, .35))
        return fit(mix(*parts), .75, .05)
    reg('glass%d' % v, glass)

# ---------------------------------------------------------------- booms
reg('explosion1', lambda: fit(mix(lp(noise(3.04, rng_for('e')), 450, 3) * env(int(3.04 * SR), .002, 1.6) * 3, sine(np.linspace(90, 38, int(1.5 * SR)), 1.5, 2.2) * 1.2, band(noise(.5, rng_for('e2')), 400, 4000) * env(int(.5 * SR), .001, 7)), 3.04, .2))
reg('explosion_buildup1', lambda: fit(mix(swept_noise(2.06, 200, 3500, rng_for('eb'), .5) * np.linspace(0, 1, int(2.06 * SR)) ** 2, sine(np.linspace(60, 240, int(2.06 * SR)), 2.06, 0, .01) * np.linspace(0, 1, int(2.06 * SR)) ** 2 * .6), 2.06, .05))
reg('explosion_release1', lambda: fit(mix(lp(noise(1.75, rng_for('er')), 500, 3) * env(int(1.75 * SR), .002, 2.4) * 3, sine(np.linspace(100, 42, int(1.2 * SR)), 1.2, 2.8) * 1.2), 1.75, .12))

# ---------------------------------------------------------------- voices (formant blips)
VOW = [(700, 1100), (500, 1800), (300, 2200), (500, 900), (350, 800), (650, 1400)]
for v in range(1, 12):
    def voice(v=v):
        r = rng_for('v%d' % v)
        f0 = r.uniform(190, 330)
        n = int(.17 * SR)
        t = np.arange(n) / SR
        glide = f0 * (1 + .12 * np.sin(np.pi * t / .17 + r.uniform(0, 1)))
        saw = signal.sawtooth(2 * np.pi * np.cumsum(glide) / SR)
        f1, f2 = VOW[v % len(VOW)]
        x = band(saw, f1 * .8, f1 * 1.2) + .7 * band(saw, f2 * .85, f2 * 1.15)
        return fit(x * np.sin(np.pi * t / .17) ** .7, .17, .01)
    reg('voice%d' % v, voice)


# ---------------------------------------------------------------- loops and music
def fire(v):
    def f():
        r = rng_for('fire%d' % v)
        d = 37.92 + 1.9
        base = lp(noise(d, r), [180, 600, 320][v - 1], 2) * [.9, .35, .6][v - 1]
        base *= (1 + .35 * np.sin(2 * np.pi * (.17 + .05 * v) * T(d)))
        pops = crackle(d, r, [25, 60, 40][v - 1], [1500, 2500, 800][v - 1], [7000, 9000, 6000][v - 1], 260) * [.6, 1.1, .9][v - 1]
        return loopify(mix(base, pops), 1.9)
    return f


for v in (1, 2, 3):
    reg('ambientFire%d' % v, fire(v))


def organ():
    d = 22.81 + 1.9
    t = T(d)
    out = np.zeros_like(t)
    for f, a in ((55, 1), (110, .8), (165, .5), (220, .4), (330, .2), (440, .1)):
        out += a * np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * .13 * t)) * (.8 + .2 * np.sin(2 * np.pi * (.2 + f / 900) * t))
    return loopify(lp(out, 1800), 1.9)


reg('ambientOrgan1', organ)


def pad(d, seed, chords):
    def f():
        t = T(d)
        out = np.zeros_like(t)
        seg = d / len(chords)
        for i, ch in enumerate(chords):
            for fr in ch:
                w = np.clip(np.sin(np.pi * np.clip((t - i * seg) / seg, 0, 1)), 0, 1) ** .6
                out += np.sin(2 * np.pi * fr * t + .5 * np.sin(2 * np.pi * .2 * t)) * w * .35
        return loopify(lp(out, 2600), 2.0)
    return f


reg('introPad1', pad(28.64 + 2.0, 1, [(262, 330, 392), (220, 262, 330), (175, 220, 262), (196, 247, 294)]))


def splash():
    d = 24.13
    t = T(d)
    r = rng_for('splash')
    prog = (t / d) ** 2
    out = swept_noise(d, 150, 4000, r, .5) * prog * .6
    for i, f in enumerate((55, 82, 110, 165)):
        out += np.sin(2 * np.pi * f * t * (1 + .02 * prog)) * prog * .5 / (i + 1)
    pulse = (np.sin(2 * np.pi * (1 + 5 * prog) * t) > .9).astype(float)
    out += lp(noise(d, r), 900) * pulse * prog * .6
    return fit(out, d, .5)


reg('splash_buildup', splash)
reg('win', lambda: fit(mix(*[at(bell(f, .9, 4, (1, 2, 3), (1, .5, .25)), .16 * i) for i, f in enumerate((262, 330, 392, 523, 659, 784))], at(mix(*[bell(f, 1.6, 3, (1, 2), (1, .4)) for f in (523, 659, 784)]), 1.0) * .9, sine(131, 3.1, 1.3) * .6), 3.16, .1))


# ---------------------------------------------------------------- render
def write(name, x):
    x = np.asarray(x, dtype=np.float64)
    x -= x.mean()
    peak = np.abs(x).max() or 1.0
    x = x / peak * (10 ** (-1 / 20))            # -1 dB peak, offline, for every file
    rate = SR
    full = x
    if len(x) > 12 * SR:
        x = signal.resample_poly(x, 1, 2)
        x = x / (np.abs(x).max() or 1.0) * (10 ** (-1 / 20))
        rate = SR // 2
    pcm = (np.clip(x, -1, 1) * 32767).astype('<i2')
    import wave
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(pcm.tobytes())
    return full


def measure(name, x):
    """x is what write() returned: full rate, -1 dB peak. Long files are stored at half rate, which does not
    change their length in seconds, so everything here is computed from the full-rate array."""
    n = len(x)
    d = n / SR
    e = np.abs(signal.hilbert(x))
    k = int(.005 * SR)
    sm = np.convolve(e, np.ones(k) / k, mode='same')
    att = float(np.argmax(sm) / SR)
    sp = np.abs(np.fft.rfft(x * np.hanning(n)))
    fr = np.fft.rfftfreq(n, 1 / SR)
    cen = float((sp * fr).sum() / max(sp.sum(), 1e-9))
    hits = []
    if d < 3 and not name.startswith(('ambient', 'crumple', 'magic', 'whoosh', 'explosion', 'voice', 'foil', 'holo', 'negative', 'glass')):
        k2 = int(.012 * SR)
        sm2 = np.convolve(e, np.ones(k2) / k2, mode='same')
        pk, _ = signal.find_peaks(sm2, height=sm2.max() * .45, distance=int(.045 * SR), prominence=sm2.max() * .25)
        hits = [round(float(p / SR), 3) for p in pk][:8]
    elif name.startswith('glass'):
        hits = [round(att, 3)]   # one crack, then shards: the animation cracks on the attack
    shape = 'loop' if name.startswith('ambient') or name == 'introPad1' else 'one_hit'
    if shape != 'loop':
        half = n // 2
        if d > 1 and sm[:half].mean() < sm[half:].mean() * .5:
            shape = 'rising_build'
        elif len(hits) >= 2:
            shape = 'few_hits'
    return {'duration': round(d, 3), 'attack': round(att, 3), 'centroid_hz': round(cen),
            'brightness': 'bright' if cen > 6000 else ('dark' if cen < 1500 else 'middle'), 'shape': shape, 'hits': hits}


meas = {}
for name in sorted(S):
    x = write(name, S[name]())
    meas[name] = measure(name, x)
json.dump(meas, open(os.path.join(os.path.dirname(OUT.rstrip('/')), 'sfx_measurements.json'), 'w'), indent=1)
print(len(S), 'sounds written to', OUT)
