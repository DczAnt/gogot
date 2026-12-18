# -*- coding: utf-8 -*-
"""程序化合成像素风音效+BGM循环 -> assets/audio/"""
import numpy as np
import wave
import os

SR = 44100
OUT = r"E:\strataprj\gogot\assets\audio"
os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)


def save(path, sig):
    sig = np.clip(sig, -1.0, 1.0)
    data = (sig * 32767).astype(np.int16)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("saved", path, len(sig) / SR, "s")


def env(n, a=0.005, d=None):
    """attack + exponential decay envelope"""
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1.0)
    if d:
        e = e * np.exp(-t / d)
    return e


def tone(freq, dur, a=0.005, d=None, wave_fn=np.sin):
    n = int(dur * SR)
    t = np.arange(n) / SR
    ph = 2 * np.pi * freq * t
    return wave_fn(ph) * env(n, a, d)


# click: 短促2kHz滴声
save(os.path.join(OUT, "sfx", "click.wav"), tone(2000, 0.06, 0.002, 0.02) * 0.5)

# coin: 经典两音 B5->E6
sig = np.zeros(int(0.5 * SR))
n1 = tone(988, 0.12, 0.002, 0.06) * 0.5
n2 = tone(1319, 0.35, 0.002, 0.15) * 0.5
sig[:len(n1)] += n1
off = int(0.09 * SR)
sig[off:off + len(n2)] += n2
save(os.path.join(OUT, "sfx", "coin.wav"), sig * 0.6)

# sheep: 咩 = 330Hz锯齿+颤音+包络
n = int(0.6 * SR)
t = np.arange(n) / SR
vib = 1 + 0.06 * np.sin(2 * np.pi * 7 * t)
f = 330 * vib * (1 - 0.15 * t / 0.6)
ph = 2 * np.pi * np.cumsum(f) / SR
saw = 2 * (ph / (2 * np.pi) % 1.0) - 1
harm = 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)
e = np.minimum(t / 0.03, 1) * np.exp(-t / 0.35) * (1 - np.minimum(t / 0.6, 1) ** 8)
save(os.path.join(OUT, "sfx", "sheep.wav"), (saw + harm) * e * 0.35)

# alert: 柔和上行两音 660->880
n1 = tone(660, 0.18, 0.01, 0.10) * 0.4
n2 = tone(880, 0.4, 0.01, 0.18) * 0.4
sig = np.zeros(int(0.6 * SR))
sig[:len(n1)] += n1
sig[int(0.14 * SR):int(0.14 * SR) + len(n2)] += n2
save(os.path.join(OUT, "sfx", "alert.wav"), sig * 0.6)

# error: 下行 220->150 方波感
n = int(0.35 * SR)
t = np.arange(n) / SR
f = 220 * (1 - 0.3 * t / 0.35)
ph = 2 * np.pi * np.cumsum(f) / SR
sq = np.sign(np.sin(ph)) * 0.3 + np.sin(ph) * 0.3
save(os.path.join(OUT, "sfx", "error.wav"), sq * env(n, 0.005, 0.15) * 0.5)

# bgm: 16秒五声音阶拨弦循环(90BPM, 8小节) C大调五声 C D E G A
beat = 60 / 90.0
bar = 4 * beat
total = 8 * bar
N = int(total * SR)
sig = np.zeros(N)
# 拨弦音色：基音+泛音指数衰减
def pluck(freq, start, dur=1.2, amp=0.22):
    n = int(dur * SR)
    s = int(start * SR)
    if s + n > N:
        n = N - s
    t = np.arange(n) / SR
    e = np.exp(-t / 0.35) * np.minimum(t / 0.004, 1)
    w = (np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(4 * np.pi * freq * t)
         + 0.2 * np.sin(6 * np.pi * freq * t))
    sig[s:s + n] += w * e * amp

NOTE = {"C4": 261.63, "D4": 293.66, "E4": 329.63, "G4": 392.0, "A4": 440.0,
        "C5": 523.25, "D5": 587.33, "E5": 659.26, "G5": 783.99, "A3": 220.0, "E3": 164.81, "G3": 196.0, "C3": 130.81, "F3": 174.61}
# 8小节旋律(每小节4拍, 每拍1音或保持)
mel = [
    ["E4", "G4", "A4", "G4"],
    ["E4", "D4", "C4", "-"],
    ["D4", "E4", "G4", "E4"],
    ["D4", "C4", "A3", "-"],
    ["C4", "D4", "E4", "G4"],
    ["A4", "G4", "E4", "D4"],
    ["C4", "E4", "G4", "C5"],
    ["A4", "G4", "E4", "C4"],
]
# 低音伴奏(每小节根音)
bass = ["C3", "C3", "G3", "G3", "C3", "A3", "F3", "G3"]
for bar_i, notes in enumerate(mel):
    for b_i, nm in enumerate(notes):
        if nm == "-":
            continue
        pluck(NOTE[nm], bar_i * bar + b_i * beat, amp=0.20)
    pluck(NOTE[bass[bar_i]], bar_i * bar, dur=bar, amp=0.16)
    pluck(NOTE[bass[bar_i]] * 2, bar_i * bar + 2 * beat, dur=bar / 2, amp=0.10)
# 归一化防削波
m = np.max(np.abs(sig)) or 1.0
sig = sig / m * 0.5
save(os.path.join(OUT, "bgm.wav"), sig)
print("AUDIO GEN DONE")