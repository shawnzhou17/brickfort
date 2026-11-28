#!/usr/bin/env python3
"""Original one-shots and two short music beds. No third-party samples."""
import math
import os
import struct
import wave

SR = 22050
OUT = os.path.dirname(os.path.abspath(__file__))


def save(name, samples, normalize=True):
    peak = max(abs(sample) for sample in samples) or 1
    gain = (0.9 / peak) if normalize else 1
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        frames = bytearray()
        for sample in samples:
            value = int(max(-1, min(1, sample * gain)) * 32767)
            frames += struct.pack("<h", value)
        handle.writeframes(frames)


def whistle():
    duration = 0.62
    count = int(SR * duration)
    out = []
    seed = 3
    for index in range(count):
        t = index / SR
        freq = 1700 + (340 - 1700) * (t / duration)
        freq *= 1 + 0.012 * math.sin(2 * math.pi * 16 * t)
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        air = ((seed % 2000) / 1000 - 1) * 0.16
        sample = math.sin(2 * math.pi * freq * t) * 0.75 + air
        edge = min(1, t / 0.02) * min(1, (duration - t) / 0.08)
        out.append(sample * edge)
    return out


def thump():
    count = int(SR * 0.28)
    out = []
    for index in range(count):
        t = index / SR
        freq = 62 + 110 * math.exp(-t * 16)
        out.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 9))
    return out


def debris():
    count = int(SR * 0.3)
    seed = 9
    acc = 0
    out = []
    for index in range(count):
        t = index / SR
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        white = (seed % 2000) / 1000 - 1
        acc = acc * 0.78 + white * 0.22
        out.append(acc * math.exp(-t * 6.5))
    return out


def tap():
    count = int(SR * 0.06)
    seed = 2
    out = []
    for index in range(count):
        t = index / SR
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        white = (seed % 2000) / 1000 - 1
        sample = math.sin(2 * math.pi * 920 * t) * 0.55 + white * 0.45
        out.append(sample * math.exp(-t * 52))
    return out


def deny():
    def blip(freq):
        count = int(SR * 0.09)
        out = []
        for index in range(count):
            t = index / SR
            out.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 20))
        return out

    gap = [0.0] * int(SR * 0.07)
    return blip(430) + gap + blip(250)


def music(heavy):
    duration = 36.0
    count = int(SR * duration)
    out = [0.0] * count
    bpm = 84 if heavy else 108
    beat = 60.0 / bpm
    bars = int(duration / (beat * 4))
    roots = [110.0, 130.81, 146.83, 164.81, 196.0, 164.81, 146.83, 130.81]
    seed = 11 if heavy else 19
    for bar in range(bars):
        root = roots[bar % len(roots)] / (2 if heavy else 1)
        origin = int(bar * beat * 4 * SR)
        for beat_index, length in ((0, beat * 1.5), (2, beat * 1.2)):
            start = origin + int(beat_index * beat * SR)
            notes = int(length * SR)
            for index in range(notes):
                t = index / SR
                sample = math.sin(2 * math.pi * root * t) * (0.2 if heavy else 0.14)
                sample += math.sin(2 * math.pi * root * 2 * t) * 0.04
                sample *= min(1, t / 0.02) * math.exp(-t * (1.1 if heavy else 2.0))
                slot = start + index
                if slot < count:
                    out[slot] += sample
        kicks = (0, 2) if heavy else (0,)
        for beat_index in kicks:
            start = origin + int(beat_index * beat * SR)
            for index in range(int(0.16 * SR)):
                t = index / SR
                freq = 55 + 150 * math.exp(-t * 18)
                slot = start + index
                if slot < count:
                    out[slot] += math.sin(2 * math.pi * freq * t) * math.exp(-t * 11) * (0.32 if heavy else 0.16)
        for beat_index in ((1, 3) if heavy else (1, 2, 3)):
            start = origin + int(beat_index * beat * SR)
            length = int((0.11 if heavy else 0.04) * SR)
            acc = 0.0
            for index in range(length):
                t = index / SR
                seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
                white = (seed % 2000) / 1000 - 1
                acc = acc * 0.65 + white * 0.35
                slot = start + index
                if slot < count:
                    out[slot] += acc * math.exp(-t * (9 if heavy else 30)) * (0.14 if heavy else 0.07)
    fade = int(0.08 * SR)
    for index in range(fade):
        gain = index / fade
        out[index] *= gain
        out[-1 - index] *= gain
    return out


if __name__ == "__main__":
    save("whistle.wav", whistle())
    save("thump.wav", thump())
    save("debris.wav", debris())
    save("tap.wav", tap())
    save("deny.wav", deny())
    save("canyon.wav", music(True))
    save("city.wav", music(False))
    print("wrote beds")
