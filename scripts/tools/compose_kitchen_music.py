#!/usr/bin/env python3
"""Render La cocina despierta, the original 100 BPM kitchen loop."""

import argparse
from pathlib import Path
import subprocess
import tempfile
import wave

import numpy as np


RATE = 44_100
BEAT = 0.6
BARS = 32
FRAMES = round(RATE * BEAT * 4 * BARS)
TAU = np.pi * 2

# Voicings leave the bottom register open for the bass. Notes use MIDI numbers.
CHORDS = {
    "F6": (41, (57, 60, 62, 65)),
    "Gm7": (43, (58, 62, 65, 67)),
    "Am7": (45, (55, 60, 64, 69)),
    "A7": (45, (55, 61, 64, 69)),
    "Dm9": (38, (57, 60, 64, 65)),
    "Bbmaj7": (46, (57, 62, 65, 70)),
    "Bbm6": (46, (55, 61, 65, 70)),
    "C9": (48, (58, 62, 64, 67)),
    "D7": (38, (54, 60, 64, 69)),
    "E7": (40, (56, 59, 62, 67)),
    "G7": (43, (53, 59, 62, 69)),
}
PROGRESSION = (
    "F6 Gm7 Am7 D7 Gm7 C9 F6 C9 "
    "F6 Gm7 Am7 D7 Bbmaj7 Bbm6 F6 C9 "
    "Dm9 A7 Dm9 G7 Gm7 C9 Am7 D7 "
    "F6 Gm7 Am7 D7 Bbmaj7 Bbm6 F6 C9"
).split()

# Original melody, with (beat in bar, MIDI note) pairs. The last bar leads
# back into the opening motif rather than ending on a held tonic.
MELODY = (
    ((0, 72), (0.55, 74), (1, 77), (2, 81), (3, 79), (3.55, 77)),
    ((0, 74), (1, 77), (1.55, 79), (2.55, 82), (3.55, 81)),
    ((0, 79), (0.55, 81), (1.55, 84), (2.55, 81), (3.55, 76)),
    ((0, 78), (1, 81), (2, 84), (3, 81), (3.55, 78)),
    ((0, 77), (0.55, 79), (1, 82), (2.55, 81), (3, 79)),
    ((0, 76), (1, 79), (1.55, 82), (2.55, 81), (3.55, 79)),
    ((0, 77), (1.55, 72), (2, 74), (2.55, 77), (3.55, 81)),
    ((0, 79), (1.55, 76), (2.55, 74), (3.55, 70)),
    ((0, 72), (0.55, 74), (1, 77), (2, 81), (3, 84), (3.55, 81)),
    ((0, 82), (1, 79), (1.55, 77), (2.55, 74), (3.55, 77)),
    ((0, 76), (0.55, 79), (1.55, 81), (2.55, 84), (3.55, 86)),
    ((0, 84), (1, 81), (2, 78), (3, 76), (3.55, 78)),
    ((0, 77), (0.55, 81), (1.55, 82), (2.55, 86), (3.55, 84)),
    ((0, 85), (1.55, 82), (2.55, 79), (3.55, 77)),
    ((0, 81), (1, 77), (2.55, 74), (3, 72)),
    ((0, 70), (1.55, 76), (2.55, 79), (3.55, 73)),
    ((0, 74), (1, 77), (1.55, 81), (2.55, 84), (3.55, 86)),
    ((0, 85), (1.55, 81), (2.55, 79), (3.55, 76)),
    ((0, 77), (0.55, 79), (1.55, 81), (2.55, 84), (3.55, 86)),
    ((0, 83), (1, 79), (1.55, 81), (2.55, 83), (3.55, 86)),
    ((0, 86), (1, 82), (1.55, 81), (2.55, 79), (3.55, 77)),
    ((0, 76), (1.55, 79), (2.55, 82), (3.55, 84)),
    ((0, 84), (1, 81), (1.55, 79), (2.55, 76), (3.55, 77)),
    ((0, 78), (1.55, 81), (2.55, 84), (3.55, 79)),
    ((0, 72), (0.55, 74), (1, 77), (2, 81), (3, 79), (3.55, 77)),
    ((0, 74), (1, 77), (1.55, 79), (2.55, 82), (3.55, 84)),
    ((0, 81), (0.55, 79), (1.55, 76), (2.55, 79), (3.55, 81)),
    ((0, 78), (1, 81), (2, 84), (3, 86), (3.55, 84)),
    ((0, 82), (0.55, 81), (1.55, 77), (2.55, 81), (3.55, 82)),
    ((0, 85), (1.55, 82), (2.55, 79), (3.55, 77)),
    ((0, 81), (1, 79), (1.55, 77), (2.55, 74), (3.55, 72)),
    ((0, 70), (1, 76), (1.55, 77), (2.55, 79), (3.55, 70)),
)


def time(duration):
    return np.arange(round(duration * RATE)) / RATE


def phase(t, note):
    return TAU * 440.0 * 2 ** ((note - 69) / 12) * t


def envelope(t, attack, decay, release=0.024):
    return (
        np.minimum(t / attack, 1)
        * np.exp(-t / decay)
        * np.minimum((t[-1] - t) / release, 1)
    )


def mallet(note, duration):
    t = time(duration)
    p = phase(t, note)
    body = np.sin(p) + 0.28 * np.sin(2 * p) * np.exp(-10 * t)
    strike = 0.29 * np.sin(3.98 * p) * np.exp(-42 * t)
    return (body + strike) * envelope(t, 0.005, 0.23)


def pluck(note, duration):
    t = time(duration)
    p = phase(t, note)
    string = np.sin(p) + 0.42 * np.sin(2 * p) + 0.18 * np.sin(3 * p)
    string += 0.07 * np.sin(5 * p) * np.exp(-20 * t)
    return string * envelope(t, 0.009, 0.17)


def bass(note, duration):
    t = time(duration)
    p = phase(t, note)
    body = np.sin(p) + 0.25 * np.sin(2 * p) + 0.10 * np.sin(3 * p)
    return body * envelope(t, 0.009, 0.28, 0.04)


def kick():
    t = time(0.18)
    p = TAU * (50 * t + 62 * (1 - np.exp(-45 * t)) / 45)
    return np.sin(p) * envelope(t, 0.004, 0.04)


def hat(rng, duration):
    t = time(duration)
    noise = rng.normal(0, 1, len(t))
    return np.diff(noise, prepend=0) * envelope(t, 0.002, duration / 4)


def clap(rng):
    t = time(0.13)
    noise = rng.normal(0, 1, len(t))
    softened = np.convolve(noise, np.ones(8) / 8, mode="same")
    pulse = np.exp(-np.maximum(t - 0.008, 0) * 55)
    return softened * (1 + 0.65 * pulse) * envelope(t, 0.004, 0.028)


def add(track, sound, beat, gain, pan=0.0):
    start = round(beat * BEAT * RATE) % FRAMES
    stereo = sound[:, None] * gain * np.sqrt((0.5 - pan / 2, 0.5 + pan / 2))
    stop = min(start + len(sound), FRAMES)
    track[start:stop] += stereo[:stop - start]
    track[:len(sound) - (stop - start)] += stereo[stop - start:]


def compose():
    mix = np.zeros((FRAMES, 2), dtype=np.float32)
    lead = np.zeros_like(mix)
    rng = np.random.default_rng(42)
    kick_sample = kick()
    for bar, chord in enumerate(PROGRESSION):
        start = bar * 4
        root, voicing = CHORDS[chord]
        next_root = CHORDS[PROGRESSION[(bar + 1) % BARS]][0]
        approach = next_root - 1 if next_root > root else next_root + 1
        for beat, note, duration in ((0, root, 0.52), (1.55, root + 7, 0.21),
                                     (2, root + 12, 0.37), (3.55, approach, 0.19)):
            add(mix, bass(note, duration), start + beat, 0.18 if beat == 0 else 0.12)

        strums = (0, 1.55, 2.55) if bar % 2 == 0 else (0.55, 2, 3.55)
        for stroke in strums:
            for index, note in enumerate(voicing):
                add(mix, pluck(note, 0.33), start + stroke + index * 0.017,
                    0.043 if index == 0 else 0.032, -0.37 + index * 0.13)

        for index, (beat, note) in enumerate(MELODY[bar]):
            following = MELODY[bar][index + 1][0] if index + 1 < len(MELODY[bar]) else 4.0
            duration = min((following - beat) * BEAT + 0.10, 0.76)
            add(lead, mallet(note, duration), start + beat, 0.21 if beat == 0 else 0.16, 0.24)

        for beat in range(4):
            add(mix, kick_sample, start + beat, (0.20, 0.095, 0.15, 0.095)[beat])
            add(mix, hat(rng, 0.042), start + beat, 0.021, 0.41)
            add(mix, hat(rng, 0.068), start + beat + 0.55, 0.015, -0.31)
        for beat in (1, 3):
            add(mix, clap(rng), start + beat, 0.14, -0.12)
        if bar % 4 == 3:
            add(mix, clap(rng), start + 3.55, 0.065, 0.27)

    # Circular delay carries the last melody tails into the first bar.
    mix += lead
    mix += 0.15 * np.roll(lead[:, ::-1], round(0.21 * RATE), axis=0)
    mix += 0.065 * np.roll(lead, round(0.42 * RATE), axis=0)
    mix *= 0.56 / np.max(np.abs(mix))
    return mix


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default = Path(__file__).resolve().parents[2] / "assets/audio/la_cocina_despierta.ogg"
    parser.add_argument("--output", type=Path, default=default)
    output = parser.parse_args().output
    mix = compose()
    with tempfile.TemporaryDirectory() as directory:
        pcm = Path(directory) / "music.wav"
        with wave.open(str(pcm), "wb") as stream:
            stream.setparams((2, 2, RATE, FRAMES, "NONE", "not compressed"))
            stream.writeframes(np.rint(mix * 32767).astype("<i2").tobytes())
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", str(pcm), "-c:a", "libvorbis",
             "-q:a", "6", "-metadata", "title=La cocina despierta", str(output)],
            check=True,
        )


if __name__ == "__main__":
    main()
