"""Sintetiza la banda sonora del tráiler (sin samples externos) a partir de timeline.json.
Uso: python make_audio.py timeline.json salida.wav"""
import json, sys, wave
import numpy as np

SR = 44100
marks = json.load(open(sys.argv[1]))
end = max(m["t"] for m in marks) + 0.3
N = int(end * SR)
rng = np.random.default_rng(7)
L = np.zeros(N); R = np.zeros(N)


def add(sig, t, pan=0.0, gain=1.0):
    i = int(t * SR)
    if i >= N or i < 0: return
    sig = sig[: N - i] * gain
    L[i:i + len(sig)] += sig * (1 - max(pan, 0) * 0.6)
    R[i:i + len(sig)] += sig * (1 + min(pan, 0) * 0.6)


def env(n, a=0.005, d=0.2):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1) * np.exp(-t / d)


def tone(f, dur, wave_="sin", a=0.005, d=0.2):
    t = np.arange(int(dur * SR)) / SR
    if wave_ == "sq": s = np.sign(np.sin(2 * np.pi * f * t)) * 0.5
    elif wave_ == "tri": s = 2 / np.pi * np.arcsin(np.sin(2 * np.pi * f * t))
    else: s = np.sin(2 * np.pi * f * t)
    return s * env(len(t), a, d)


def bell(f, dur=1.6):
    t = np.arange(int(dur * SR)) / SR
    s = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t)
    return s * np.exp(-t / 0.55) * np.minimum(t / 0.004, 1) * 0.35


def noise(dur, a=0.002, d=0.08, lp=0.0):
    s = rng.standard_normal(int(dur * SR))
    if lp:
        k = int(lp); s = np.convolve(s, np.ones(k) / k, mode="same")
    return s * env(len(s), a, d)


def tick(pitch=1.0):
    return noise(0.05, 0.0005, 0.012, 3) * 0.9 + tone(900 * pitch, 0.05, "sin", 0.0005, 0.01) * 0.6


def kick(pitch=1.0):
    t = np.arange(int(0.3 * SR)) / SR
    f = 120 * pitch * np.exp(-t * 18) + 38
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)


def first(kind): return next((m["t"] for m in marks if m["kind"] == kind), None)
def all_of(kind): return [m for m in marks if m["kind"] == kind]


cuts = all_of("cut")
t_end = first("end"); t_title = first("title"); t_glitch = first("glitch_end")
t_otra = next((m["t"] for m in marks if m["text"] == "Otra vez."), None)
t_battle = next((m["t"] for m in marks if m["kind"] == "cut" and m["text"] == "battle"), None)
t_montage = t_otra + 1.4 if t_otra else None

# --- Cama: drone que va creciendo hasta el montaje ---
t = np.arange(N) / SR
swell = np.interp(t, [0, 14, 33, t_montage or 36, t_glitch or end, t_glitch + 0.01 if t_glitch else end, t_title or end, end],
                  [0.05, 0.10, 0.12, 0.28, 0.55, 0.0, 0.0, 0.0])
drone = (np.sin(2 * np.pi * 55 * t) + 0.5 * np.sin(2 * np.pi * 82.4 * t) + 0.3 * np.sin(2 * np.pi * 110.5 * t))
L += drone * swell * 0.5; R += drone * swell * 0.5

# --- Reloj: tic-tac cada segundo hasta el bucle; luego sigue cada corte (más agudo) ---
tt = 1.0
stop = t_otra or 33
while tt < stop:
    add(tick(1.0 if int(tt) % 2 == 0 else 0.8), tt, 0.2 if int(tt) % 2 == 0 else -0.2, 0.5)
    tt += 1.0

# --- Música de caja (nostálgica) en el acto 1 ---
notes = [440.0, 523.25, 659.25, 587.33, 523.25, 659.25, 783.99, 659.25]
step = 0.6
for i in range(int(16 / step)):
    f = notes[i % len(notes)] * (0.5 if i % 4 == 0 else 1.0)
    add(bell(f), 1.8 + i * step, (i % 3 - 1) * 0.3, 0.55)

# --- Impactos de cada título ---
for m in all_of("caption"):
    if m["t"] < 40:
        add(kick(0.7) * 0.9, m["t"], 0, 0.7)
        add(noise(0.6, 0.01, 0.3, 40), m["t"], 0, 0.25)

# --- Alarma del despertador en "Otra vez." ---
if t_otra:
    for k in range(4):
        add(tone(2200, 0.09, "sq", 0.001, 0.2) * 0.4, t_otra - 1.6 + k * 0.16, 0, 0.5)
        add(tone(2200, 0.09, "sq", 0.001, 0.2) * 0.4, t_otra - 1.6 + k * 0.16 + 0.08, 0.3, 0.3)

# --- Combate: arpegio chiptune ---
if t_battle:
    prog = [[220, 261.6, 329.6], [174.6, 220, 261.6], [196, 246.9, 293.7], [164.8, 207.7, 246.9]]
    sp = 0.12
    for i in range(int(8.6 / sp)):
        ch = prog[(i // 16) % 4]
        f = ch[i % 3] * (2 if (i // 3) % 2 else 1)
        add(tone(f, sp * 1.6, "sq", 0.002, 0.07) * 0.22, t_battle + i * sp, 0.25, 0.8)
        if i % 4 == 0: add(kick(1.0) * 0.8, t_battle + i * sp, 0, 0.8)
        if i % 4 == 2: add(noise(0.08, 0.001, 0.03, 2) * 0.5, t_battle + i * sp, 0, 0.5)
        add(tone(ch[0] / 2, sp * 1.8, "tri", 0.003, 0.14) * 0.5, t_battle + i * sp, 0, 0.9)

# --- Montaje: golpe por corte con tono creciente y riser de ruido ---
if t_montage and t_glitch:
    mont = [c for c in cuts if t_montage <= c["t"] < t_glitch]
    for i, c in enumerate(mont):
        p = 1.0 + i * 0.08
        add(kick(p) * 1.0, c["t"], 0, 0.9)
        add(tick(p) * 1.0, c["t"], 0.3 if i % 2 else -0.3, 0.8)
    n = int((t_glitch - t_montage) * SR)
    tr = np.arange(n) / SR
    rise = rng.standard_normal(n)
    k = 6
    rise = np.convolve(rise, np.ones(k) / k, mode="same")
    rise *= (tr / tr[-1]) ** 2.2 * 0.35
    add(rise, t_montage, 0, 1.0)
    # sirena ascendente
    f = 300 + 900 * (tr / tr[-1]) ** 2
    add(np.sin(2 * np.pi * np.cumsum(f) / SR) * (tr / tr[-1]) * 0.15, t_montage, 0, 1.0)

# --- Silencio y latido tras el corte seco ---
if t_glitch:
    for k in range(3):
        add(kick(0.55) * 1.0, t_glitch + 0.25 + k * 0.5, 0, 0.9)

# --- Título: acorde cálido + campanas ---
if t_title:
    chord = [220.0, 261.63, 329.63, 392.0]
    for i, f in enumerate(chord):
        add(bell(f, 4.5) * 1.2, t_title + 0.15 + i * 0.22, (i - 1.5) * 0.3, 1.0)
        add(tone(f / 2, 5.0, "tri", 0.4, 2.0) * 0.4, t_title, 0, 0.8)
    add(kick(0.6) * 1.2, t_title + 0.1, 0, 1.0)
    add(noise(1.5, 0.05, 0.6, 60) * 0.3, t_title, 0, 0.7)

# --- Fundido final y limitador suave ---
fade = np.clip((end - t) / 0.8, 0, 1)
L *= fade; R *= fade
peak = max(np.abs(L).max(), np.abs(R).max(), 1e-6)
L = np.tanh(L / peak * 1.6) * 0.85; R = np.tanh(R / peak * 1.6) * 0.85
pcm = np.stack([L, R], 1)
pcm = (pcm * 32767).astype(np.int16)
with wave.open(sys.argv[2], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
print("audio", end)
