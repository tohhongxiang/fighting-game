# usage: python tools/horn.py   writes the horn and the hum of Talos to game/assets/audio
import math, random, struct, wave, os

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio")


def save(name, data):
    top = max(abs(x) for x in data)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(x / top * 30000)) for x in data))


def ramp(t, a, b):
    u = min(max((t - a) / (b - a), 0.0), 1.0)
    return u * u * (3 - 2 * u)


def reed(phase, bright):
    return sum(math.sin(phase * k) * bright ** (k - 1) / k ** 0.45 for k in range(1, 15))


def horn(long=2.7):
    rng = random.Random(3)
    out, low, breath = [], 0.0, 0.0
    phases = [0.0] * 4
    tones = [(58.3, 0.0, 1.0), (58.75, 0.0, 0.7), (87.2, 0.42, 0.9), (87.7, 0.42, 0.55)]
    for i in range(int(RATE * long)):
        t = i / RATE
        end = 1.0 - ramp(t, long - 0.55, long)
        x = 0.0
        for k, (hz, start, loud) in enumerate(tones):
            on = ramp(t, start, start + 0.22) * end
            sag = 1.0 - 0.05 * (1.0 - ramp(t, start, start + 0.3)) - 0.035 * ramp(t, long - 0.6, long)
            phases[k] += 2 * math.pi * hz * sag / RATE
            x += reed(phases[k], 0.55 + 0.24 * on) * loud * on
        breath += (rng.uniform(-1, 1) - breath) * 0.12
        x = math.tanh(x * 0.55) + breath * 0.5 * ramp(t, 0, 0.1) * end
        low += (x - low) * 0.32
        out.append(low)
    return out


def hum(long=3.2):
    out = []
    a = b = 0.0
    for i in range(int(RATE * long)):
        t = i / RATE
        rise = ramp(t, 0.0, long * 0.75)
        a += 2 * math.pi * (41.0 + 14.0 * rise) / RATE
        b += 2 * math.pi * (61.7 + 21.0 * rise) / RATE
        beat = 0.75 + 0.25 * math.sin(2 * math.pi * (3.0 + 4.0 * rise) * t)
        out.append((math.sin(a) + 0.5 * math.sin(2 * a) + 0.4 * reed(b, 0.35) * rise) * beat * ramp(t, 0.0, 0.7) * (1.0 - ramp(t, long - 0.4, long)))
    return out


save("horn", horn())
save("hum", hum())
