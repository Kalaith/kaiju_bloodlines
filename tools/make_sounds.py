"""Makes every sound in assets/sound from nothing but maths, the same each time.
Run: python tools/make_sounds.py   (needs numpy and scipy), then let Godot import:
godot --path . --headless --import
"""
import pathlib
import wave

import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sound"
rng = np.random.default_rng(7)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * RATE))


def band(x, low, high, order=2):
    if low <= 0:
        sos = butter(order, high, "low", fs=RATE, output="sos")
    elif high >= RATE / 2:
        sos = butter(order, low, "high", fs=RATE, output="sos")
    else:
        sos = butter(order, [low, high], "band", fs=RATE, output="sos")
    return sosfilt(sos, x)


def curve(t, points):
    """Straight lines through (time, value) pairs."""
    xs, ys = zip(*points)
    return np.interp(t, xs, ys)


def swept(t, hz):
    return 2 * np.pi * np.cumsum(hz) / RATE


def saw(phase, bright=14):
    return sum(np.sin(phase * k) / k for k in range(1, bright + 1))


def room(x, seconds=0.7, wet=0.25):
    """A little space around a sound."""
    t = times(seconds)
    tail = band(noise(seconds) * np.exp(-t * 6 / seconds), 150, 3500)
    tail /= np.sqrt(np.sum(tail ** 2))
    return np.concatenate([x, np.zeros(len(t))]) + wet * fftconvolve(np.concatenate([x, np.zeros(len(t))]), tail)[:len(x) + len(t)]


def save(name, x, peak=0.85, fade=True):
    x = np.asarray(x) - np.mean(x)
    x = np.tanh(1.4 * x / np.max(np.abs(x)))
    if fade:
        ends = int(0.012 * RATE)
        x[:ends // 4] *= np.linspace(0, 1, ends // 4)
        x[-ends * 4:] *= np.linspace(1, 0, ends * 4)
    x = x / np.max(np.abs(x)) * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


# --- voices ---

def growl(seconds, hz, rough, throat, breathy):
    """A throat: a rasping buzz through a few resonances that open and close."""
    t = times(seconds)
    pitch = hz * curve(t, [(0, 0.75), (0.12 * seconds, 1.25), (0.35 * seconds, 1.1), (seconds, 0.55)])
    wobble = band(noise(seconds), 0, 26)
    wobble /= np.max(np.abs(wobble))
    phase = swept(t, pitch * (1 + 0.16 * rough * wobble))
    # Two cords slightly apart, and one an octave below, tear at each other.
    buzz = saw(phase) + 0.7 * saw(phase * 1.013 + 1) + 0.8 * saw(phase * 0.5)
    buzz *= 1 + 0.65 * rough * np.sign(np.sin(phase * 0.25 + 5 * wobble))
    air = noise(seconds) * (0.6 + 0.4 * np.sin(phase))
    source = buzz * (1 - breathy) + air * 3 * breathy
    opening = curve(t, [(0, 0.2), (0.15 * seconds, 1), (0.6 * seconds, 0.8), (seconds, 0.1)])
    closed = sum(band(source, f * 0.7, f * 1.05) * g for f, g in throat)
    opened = sum(band(source, f * 1.05, min(f * 1.6, 9000)) * g for f, g in throat)
    body = closed * (1 - opening) + opened * opening + 0.5 * band(source, 0, 160)
    loud = curve(t, [(0, 0), (0.06 * seconds, 0.7), (0.18 * seconds, 1), (0.55 * seconds, 0.75), (seconds, 0)])
    return body * loud


def element_noise(element, seconds):
    t = times(seconds)
    away = np.exp(-t * 4.5 / seconds)
    if element == "fire":
        crackle = np.where(rng.random(len(t)) > 0.9985, 1.0, 0.0) * rng.uniform(0.3, 1, len(t))
        return band(noise(seconds), 90, 900) * 2.2 * away + band(np.convolve(crackle, np.exp(-times(0.01) * 700), "same"), 900, 6000) * 1.5 * away
    if element == "water":
        drops = np.zeros(len(t))
        for _ in range(int(26 * seconds)):
            at = rng.uniform(0, seconds * 0.7)
            hz = rng.uniform(350, 1500)
            d = np.clip(t - at, 0, None)
            drops += (t > at) * np.sin(2 * np.pi * (hz * d + hz * 3 * d * d)) * np.exp(-d * 45) * rng.uniform(0.2, 0.7)
        return drops * 0.5 + band(noise(seconds), 400, 3800) * away * 1.1
    if element == "electric":
        gate = band(noise(seconds), 0, 60)
        gate = (gate > 0.25 * np.max(gate)).astype(float)
        return band(np.sign(np.sin(swept(t, 118 + 0 * t))) * 0.6 + noise(seconds), 700, 8000) * (gate + 0.12) * away * 1.6
    if element == "nature":
        rustle = band(noise(seconds), 1400, 6500) * (0.4 + 0.6 * np.abs(band(noise(seconds), 0, 22)) * 8)
        creak = np.sin(swept(t, 170 + 60 * np.sin(2 * np.pi * 3 * t))) * (np.sin(2 * np.pi * 34 * t) > 0.4) * 0.35
        return (rustle * 0.8 + band(creak, 150, 2500)) * away
    if element == "ice":
        glass = np.zeros(len(t))
        for _ in range(34):
            at = rng.exponential(0.16) * seconds
            d = np.clip(t - at, 0, None)
            glass += (t > at) * np.sin(2 * np.pi * rng.uniform(1700, 7200) * d) * np.exp(-d * rng.uniform(14, 40)) * rng.uniform(0.2, 1)
        return glass * 0.5 + band(noise(seconds), 2500, 9000) * np.exp(-t * 28) * 2
    if element == "void":
        hum = np.sin(swept(t, curve(t, [(0, 95), (seconds, 38)]))) + 0.6 * np.sin(swept(t, curve(t, [(0, 143), (seconds, 52)])))
        swell = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 0.7
        return (hum + band(noise(seconds), 300, 1300) * np.linspace(0.1, 1.4, len(t))) * swell
    bubbles = np.zeros(len(t))
    for _ in range(int(30 * seconds)):
        at = rng.uniform(0, seconds * 0.8)
        d = np.clip(t - at, 0, None)
        hz = rng.uniform(110, 480)
        bubbles += (t > at) * np.sin(2 * np.pi * (hz * d + hz * 5 * d * d)) * np.exp(-d * 26)
    return bubbles * 0.6 + band(noise(seconds), 2200, 6000) * 0.5 * away


# Pitch, roughness, resonances and breath of each element's roar.
ROARS = {
    "fire": (78, 1.0, [(420, 1.0), (980, 0.7), (2300, 0.3)], 0.25),
    "water": (66, 0.55, [(330, 1.0), (720, 0.9), (1500, 0.25)], 0.2),
    "electric": (96, 1.0, [(600, 1.0), (1600, 0.8), (3400, 0.5)], 0.15),
    "nature": (60, 0.8, [(300, 1.0), (640, 0.8), (1900, 0.3)], 0.35),
    "ice": (104, 0.5, [(700, 1.0), (1900, 0.8), (3900, 0.5)], 0.35),
    "void": (46, 0.9, [(210, 1.0), (520, 0.9), (1200, 0.4)], 0.3),
    "poison": (72, 1.3, [(380, 1.0), (860, 0.6), (2700, 0.5)], 0.45),
}


def pluck(hz, seconds, soft=1.0):
    t = times(seconds)
    x = sum(np.sin(2 * np.pi * hz * k * t) * np.exp(-t * (1.6 + 1.5 * k)) * g for k, g in ((1, 1), (2, 0.42), (3, 0.2 * soft), (4, 0.09 * soft)))
    return x * np.minimum(t * 300, 1)


def chime(notes, length):
    """Notes [(second, note)] one after another."""
    out = np.zeros(int((notes[-1][0] + length) * RATE) + 2)
    for at, note in notes:
        tone = pluck(hz(note), length)
        out[int(at * RATE):int(at * RATE) + len(tone)] += tone
    return out


def song(seconds, notes, voice):
    """Notes [(beat second, hz, loudness)] wrapped around, so that it loops."""
    out = np.zeros(int(seconds * RATE))
    for at, hz, loud in notes:
        tone = voice(hz) * loud
        where = (int(at * RATE) + np.arange(len(tone))) % len(out)
        np.add.at(out, where, tone)
    return out


def looping(x):
    """Room without a tail that is cut at the loop."""
    t = times(1.8)
    tail = band(rng.uniform(-1, 1, len(t)) * np.exp(-t * 3), 200, 2600)
    tail /= np.sqrt(np.sum(tail ** 2))
    spectrum = np.fft.rfft(x) * np.fft.rfft(tail, len(x))
    return x + 0.35 * np.fft.irfft(spectrum, len(x))


def drum(hz, seconds=0.55):
    t = times(seconds)
    return np.sin(swept(t, hz * (1 + 1.6 * np.exp(-t * 38)))) * np.exp(-t * 9) + band(noise(seconds), 100, 900) * np.exp(-t * 40) * 0.6


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def pad(seconds, chords):
    """Slow chords, each fading into the next and the last into the first."""
    count = int(seconds * RATE)
    out = np.zeros(count)
    each = seconds / len(chords)
    t = times(each * 2)
    swell = np.sin(np.pi * np.linspace(0, 1, len(t))) ** 2
    for i, chord in enumerate(chords):
        tone = sum(np.sin(2 * np.pi * hz(n) * t + n) + 0.5 * np.sin(2 * np.pi * hz(n) * 1.003 * t) for n in chord) * swell
        where = (int(i * each * RATE) + np.arange(len(t))) % count
        np.add.at(out, where, tone)
    return out


def paddock():
    beat = 60 / 66
    seconds = beat * 48
    scale = [57, 60, 62, 64, 67, 69, 72, 74, 76]
    # A wandering line that leaves room, over four slow chords.
    line = [(0, 4), (1.5, 5), (2, 6), (4, 5), (5.5, 4), (6, 2), (8, 3), (9.5, 4), (12, 6), (13, 7), (14, 6), (16, 5), (18, 3), (20, 4), (21.5, 2), (22, 1),
            (24, 4), (25.5, 6), (26, 7), (28, 8), (29.5, 7), (30, 6), (32, 5), (33.5, 6), (36, 4), (37, 3), (38, 2), (40, 3), (42, 1), (44, 2), (45.5, 0)]
    notes = [(b * beat, hz(scale[n]), rng.uniform(0.6, 1)) for b, n in line]
    low = [(b * beat, hz(n), 0.8) for b, n in ((0, 45), (6, 52), (12, 41), (18, 48), (24, 45), (30, 52), (36, 43), (42, 50))]
    x = song(seconds, notes, lambda f: pluck(f, 2.6)) + song(seconds, low, lambda f: pluck(f, 3.6, 0.4)) * 0.9
    return looping(x) + 0.13 * pad(seconds, [(57, 60, 64), (53, 57, 60), (57, 62, 65), (55, 59, 62)])


def fight():
    beat = 60 / 104
    seconds = beat * 32
    out = np.zeros(int(seconds * RATE))
    for bar in range(8):
        for b, pitch, loud in ((0, 52, 1), (0.75, 52, 0.55), (1.5, 70, 0.7), (2, 52, 0.95), (3, 70, 0.8), (3.5, 82, 0.5 if bar % 2 else 0)):
            tone = drum(pitch) * loud
            np.add.at(out, (int((bar * 4 + b) * beat * RATE) + np.arange(len(tone))) % len(out), tone)
    root = [38, 38, 41, 36, 38, 38, 43, 45]
    bass = [((bar * 4 + b * 0.5) * beat, hz(root[bar] + (12 if b in (3, 6) else 0)), 0.5 if b % 2 else 0.8) for bar in range(8) for b in range(8)]

    def low(f):
        t = times(0.3)
        return band(saw(2 * np.pi * f * t, 8), 0, 700) * np.exp(-t * 9)
    brass = pad(seconds, [(50, 57), (50, 57), (53, 60), (48, 55), (50, 57), (50, 58), (55, 62), (57, 61)])
    return looping(out * 1.1 + song(seconds, bass, low) * 0.55) + 0.12 * brass


def siren():
    """Two horns across the city, rising and falling, a little apart."""
    t = times(7.0)
    way = 0.5 - 0.5 * np.cos(2 * np.pi * t / 3.5)
    horns = sum(saw(swept(t, base * (1 + 0.5 * way)), 6) for base in (292, 297))
    return room(band(horns, 200, 1800) * curve(t, [(0, 0), (0.6, 1), (5.8, 1), (7.0, 0)]), 1.6, 0.55)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for element, (pitch, rough, throat, breathy) in ROARS.items():
        voice = growl(1.9, pitch, rough, throat, breathy)
        voice = voice / np.max(np.abs(voice))
        colour = element_noise(element, 1.9)
        save(f"roar_{element}", room(voice + 0.16 * colour / np.max(np.abs(colour)) * np.linspace(1, 0.4, len(voice)), 0.9, 0.3))
        save(f"burst_{element}", room(element_noise(element, 0.9), 0.4, 0.2), 0.8)
    t = times(0.4)
    save("step", np.sin(swept(t, 62 * (1 + np.exp(-t * 40)))) * np.exp(-t * 14) + band(noise(0.4), 80, 500) * np.exp(-t * 28) * 0.7)
    t = times(0.45)
    thud = np.sin(swept(t, 90 * (1 + 1.4 * np.exp(-t * 45)))) * np.exp(-t * 13)
    slap = band(noise(0.45), 500, 3500) * np.exp(-t * 34)
    save("hit", thud + slap * 1.1)
    t = times(0.9)
    save("hit_hard", room(1.4 * np.sin(swept(t, 58 * (1 + 2 * np.exp(-t * 30)))) * np.exp(-t * 6) + band(noise(0.9), 200, 3000) * np.exp(-t * 15) * 1.5, 0.7, 0.35))
    t = times(0.3)
    save("swing", band(noise(0.3), 500, 2600) * np.sin(np.pi * t / 0.3) ** 2, 0.5)
    t = times(1.6)
    rubble = np.convolve(np.where(rng.random(len(t)) > 0.9975, rng.uniform(-1, 1, len(t)), 0), np.exp(-times(0.03) * 160), "same")
    save("fall", room(1.5 * np.sin(swept(t, 44 * (1 + 1.5 * np.exp(-t * 20)))) * np.exp(-t * 4) + band(noise(1.6), 60, 900) * np.exp(-t * 5) + band(rubble, 300, 4000) * 1.6 * np.exp(-t * 2.2), 0.8, 0.3))
    t = times(1.1)
    crack = np.convolve(np.where(rng.random(len(t)) > 0.998, rng.uniform(0.4, 1, len(t)), 0), np.exp(-times(0.012) * 500), "same")
    chirp = np.sin(swept(t, 900 + 500 * np.sin(2 * np.pi * 5 * t))) * np.clip(np.sin(2 * np.pi * 2.5 * (t - 0.45)), 0, 1) * (t > 0.45) * (t < 1.05)
    save("hatch", room(band(crack, 800, 7000) * 1.6 * (t < 0.6) + chirp * 0.45, 0.4, 0.2), 0.7)
    t = times(2.0)
    rise = band(noise(2.0), 300, 5000) * (t / 2) ** 2 * 0.7 + sum(np.sin(swept(t, f * (1 + 0.5 * t / 2))) for f in (110, 165, 220, 331)) * (t / 2) ** 1.5 * 0.4
    save("change", rise * np.where(t > 1.93, (2.0 - t) / 0.07, 1), 0.7)
    t = times(4.5)
    choir = sum(np.sin(2 * np.pi * hz(n) * k * t + n * k + 0.6 * np.sin(2 * np.pi * 4.6 * t)) / k ** 1.4 for n in (45, 52, 57, 61, 64, 69) for k in (1, 2, 3))
    save("legend", room(choir * curve(t, [(0, 0), (0.5, 1), (2.2, 0.8), (4.5, 0)]) * 0.3 + np.sin(2 * np.pi * hz(33) * t) * np.exp(-t * 0.8), 1.5, 0.5), 0.8)
    save("click", pluck(620, 0.09) + 0.3 * pluck(1240, 0.09), 0.35)
    save("night", room(chime([(0, 69), (0.12, 64), (0.24, 57), (0.36, 62)], 1.6), 0.8, 0.4), 0.5)
    save("won", room(chime([(0, 57), (0.15, 61), (0.3, 64), (0.45, 69), (0.6, 73)], 1.8), 0.8, 0.4), 0.7)
    save("lost", room(chime([(0, 57), (0.35, 53), (0.7, 50)], 2.0), 0.9, 0.4), 0.6)
    save("song_paddock", paddock(), 0.7, False)
    save("song_fight", fight(), 0.8, False)
    count = int(8 * RATE)
    air = np.fft.rfft(rng.uniform(-1, 1, count))
    hertz = np.fft.rfftfreq(count, 1 / RATE)
    air *= 1 / (1 + (hertz / 240) ** 2) * (hertz > 40)
    save("wind", np.fft.irfft(air, count) * (0.7 + 0.3 * np.sin(2 * np.pi * np.arange(count) / count)), 0.5, False)

    save("siren", siren())


if __name__ == "__main__":
    main()
