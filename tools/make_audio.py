#!/usr/bin/env python3
"""Synthesizes the game's music and sound effects into audio/ (16-bit WAV).

Everything is computed here: no samples, only Python's standard library.
The tune is original. Run with:  make audio
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 32000                      # the SNES sample rate
OUT = Path(__file__).resolve().parent.parent / "audio"
random.seed(7)                    # same files on every run

# ---------------------------------------------------------------- helpers

NOTES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5,
         "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def freq(name):
    """'A4' -> 440.0"""
    pitch, octave = name[:-1], int(name[-1])
    midi = NOTES[pitch] + 12 * (octave + 1)
    return 440.0 * 2 ** ((midi - 69) / 12)


_tables = {}
TABLE = 2048


def table(shape, f):
    """One cycle of a band limited wave (only harmonics that will not alias)."""
    harmonics = max(1, min(40, int(14000 / f)))
    key = (shape, harmonics)
    if key not in _tables:
        cycle = [0.0] * TABLE
        for n in range(1, harmonics + 1):
            if shape.startswith("pulse"):
                duty = int(shape[5:]) / 100
                amp = 2 / (n * math.pi) * math.sin(n * math.pi * duty)
                wave_fn, shift = math.cos, duty / 2
            elif shape == "triangle":
                amp = 0 if n % 2 == 0 else 8 / (math.pi * n) ** 2 * (-1) ** (n // 2)
                wave_fn, shift = math.sin, 0
            else:  # saw
                amp = 2 / (math.pi * n) * (-1) ** (n + 1)
                wave_fn, shift = math.sin, 0
            if amp:
                for i in range(TABLE):
                    cycle[i] += amp * wave_fn(2 * math.pi * n * (i / TABLE - shift))
        _tables[key] = cycle
    return _tables[key]


def envelope(i, total, attack, decay, sustain, release):
    t = i / RATE
    left = (total - i) / RATE
    if t < attack:
        level = t / attack
    elif t < attack + decay:
        level = 1 - (1 - sustain) * (t - attack) / decay
    else:
        level = sustain
    if left < release:
        level *= left / release
    return level


class Mix:
    """A stereo buffer. If it loops, sounds running past the end wrap around."""

    def __init__(self, seconds, loop=False):
        self.n = round(seconds * RATE)
        self.left = [0.0] * self.n
        self.right = [0.0] * self.n
        self.loop = loop

    def add(self, start, samples, volume, pan=0.0):
        first = round(start * RATE)
        gl = volume * min(1.0, 1 - pan)
        gr = volume * min(1.0, 1 + pan)
        for i, s in enumerate(samples):
            j = first + i
            if j >= self.n:
                if not self.loop:
                    break
                j %= self.n
            self.left[j] += s * gl
            self.right[j] += s * gr

    def echo(self, delay, amount, feedback=0.35):
        """Ping-pong echo, the SNES trademark."""
        d = round(delay * RATE)
        dry_l, dry_r = self.left[:], self.right[:]
        wet_l, wet_r = [0.0] * self.n, [0.0] * self.n
        # A loop is processed twice so the echo of the end is heard at the start.
        for _ in range(2 if self.loop else 1):
            for i in range(self.n):
                j = i - d
                if j < 0 and not self.loop:
                    continue
                wet_l[i] = dry_r[j] * amount + wet_r[j] * feedback
                wet_r[i] = dry_l[j] * amount + wet_l[j] * feedback
        self.left = [a + b for a, b in zip(dry_l, wet_l)]
        self.right = [a + b for a, b in zip(dry_r, wet_r)]

    def save(self, name, peak=0.85):
        top = max(max(map(abs, self.left)), max(map(abs, self.right))) or 1.0
        gain = peak * 32767 / top
        data = bytearray()
        for l, r in zip(self.left, self.right):
            data += struct.pack("<hh", int(l * gain), int(r * gain))
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(bytes(data))
        print(f"  audio/{name}.wav  {self.n / RATE:.2f}s")


# ------------------------------------------------------------ instruments

def tone(shape, f, seconds, attack=0.005, decay=0.08, sustain=0.6,
         release=0.04, vibrato=0.0, slide_to=None):
    total = round(seconds * RATE)
    cycle = table(shape, max(f, slide_to or f))
    phase, out = 0.0, []
    for i in range(total):
        current = f
        if slide_to:
            current = f * (slide_to / f) ** (i / total)
        if vibrato and i > RATE * 0.15:
            current *= 1 + vibrato * math.sin(2 * math.pi * 5.5 * i / RATE)
        phase = (phase + current / RATE) % 1.0
        out.append(cycle[int(phase * TABLE)]
                   * envelope(i, total, attack, decay, sustain, release))
    return out


def fm(f, seconds, ratio, index, decay, sustain=0.0, attack=0.003, release=0.03):
    """Two operator FM, the sound of the Mega Drive: basses and bells."""
    total = round(seconds * RATE)
    out = []
    for i in range(total):
        t = i / RATE
        bright = index * math.exp(-t / decay)
        mod = math.sin(2 * math.pi * f * ratio * t) * bright
        out.append(math.sin(2 * math.pi * f * t + mod)
                   * envelope(i, total, attack, decay * 3, sustain, release))
    return out


def noise(seconds, decay, lowpass=1.0, highpass=0.0):
    total = round(seconds * RATE)
    low, previous, out = 0.0, 0.0, []
    for i in range(total):
        white = random.uniform(-1, 1)
        low += lowpass * (white - low)
        value = low - previous * highpass
        previous = low
        out.append(value * math.exp(-i / RATE / decay))
    return out


def kick():
    total = round(0.16 * RATE)
    phase, out = 0.0, []
    for i in range(total):
        t = i / RATE
        phase += (50 + 110 * math.exp(-t / 0.025)) / RATE
        out.append(math.sin(2 * math.pi * phase) * math.exp(-t / 0.07))
    return out


def snare():
    body = fm(190, 0.14, 1.6, 2.0, 0.03)
    hiss = noise(0.14, 0.045, lowpass=0.8, highpass=0.6)
    return [0.5 * a + b for a, b in zip(body, hiss)]


# ------------------------------------------------------------------ music

# One string per bar, one item per eighth note: a note, "-" holds, "." rests.
THEME = [
    ("C", "E5 - G5 - C6 - B5 A5"), ("G", "G5 - - D5 G5 - . ."),
    ("Am", "A5 - C6 - E6 - D6 C6"), ("F", "C6 - A5 - F5 - . A5"),
    ("C", "G5 - E5 G5 C6 - E6 -"), ("G", "D6 - B5 - G5 - A5 B5"),
    ("F", "C6 - A5 C6 F6 - E6 D6"), ("G", "D6 - - - G5 A5 B5 D6"),
]
BRIDGE = [
    ("F", "A5 . A5 . C6 - A5 -"), ("G", "B5 . B5 . D6 - B5 -"),
    ("Em", "G5 - B5 - E6 - D6 B5"), ("Am", "C6 - - A5 E5 - . ."),
    ("Dm", "F5 - A5 - D6 - C6 A5"), ("G", "B5 - D6 - G6 - F6 D6"),
    ("C", "E6 - C6 - G5 - C6 E6"), ("G", "D6 - B5 - G5 - . ."),
]
CHORDS = {
    "C": ("C", ["C4", "E4", "G4"]), "G": ("G", ["B3", "D4", "G4"]),
    "Am": ("A", ["A3", "C4", "E4"]), "F": ("F", ["A3", "C4", "F4"]),
    "Em": ("E", ["B3", "E4", "G4"]), "Dm": ("D", ["A3", "D4", "F4"]),
}


def melody_notes(bar):
    """'E5 - G5 .' -> [(start, length, note)] in eighths."""
    notes = []
    for i, item in enumerate(bar.split()):
        if item == "-" and notes and notes[-1][0] + notes[-1][1] == i:
            notes[-1][1] += 1
        elif item not in "-.":
            notes.append([i, 1, item])
    return notes


def music():
    eighth = 60 / 132 / 2
    bars = THEME + BRIDGE + THEME
    mix = Mix(len(bars) * 8 * eighth, loop=True)
    lead_bus = Mix(len(bars) * 8 * eighth, loop=True)
    drum_hits = {"kick": kick(), "snare": snare(),
                 "hat": noise(0.05, 0.012, highpass=0.95)}

    for number, (chord, line) in enumerate(bars):
        start = number * 8 * eighth
        root, triad = CHORDS[chord]
        final_theme = number >= 16

        # Lead: square-ish with vibrato. The bridge uses a thinner pulse.
        shape = "pulse12" if 8 <= number < 16 else "pulse25"
        for at, length, note in melody_notes(line):
            sound = tone(shape, freq(note), length * eighth * 0.95,
                         sustain=0.65, vibrato=0.006)
            lead_bus.add(start + at * eighth, sound, 0.22, pan=0.1)
            if final_theme:  # sparkle an octave up the last time round
                lead_bus.add(start + at * eighth,
                             fm(freq(note) * 2, length * eighth, 3.5, 1.5, 0.08), 0.05, pan=-0.4)

        # Bass: bouncing FM octaves.
        for i, octave in enumerate("22322232"):
            mix.add(start + i * eighth,
                    fm(freq(root + octave), eighth * 0.85, 1.0, 2.4, 0.07, sustain=0.5), 0.30)

        # Chord stabs on the off beats.
        for beat in range(4):
            for k, note in enumerate(triad):
                mix.add(start + (beat * 2 + 1) * eighth,
                        tone("triangle", freq(note), eighth * 0.7, decay=0.05, sustain=0.3),
                        0.11, pan=(k - 1) * 0.5)

        # Arpeggio in sixteenths, soft and to the left.
        for i in range(16):
            note = triad[(0, 1, 2, 1)[i % 4]]
            mix.add(start + i * eighth / 2,
                    tone("pulse50", freq(note) * 2, eighth * 0.4, decay=0.04, sustain=0.2),
                    0.035, pan=-0.6)

        # Drums, with a little fill at the end of each 8 bar part.
        for beat in range(4):
            at = start + beat * 2 * eighth
            mix.add(at, drum_hits["kick" if beat % 2 == 0 else "snare"], 0.42 if beat % 2 == 0 else 0.22)
            mix.add(at, drum_hits["hat"], 0.07, pan=0.3)
            mix.add(at + eighth, drum_hits["hat"], 0.12, pan=0.3)
        mix.add(start + 5 * eighth, drum_hits["kick"], 0.25)
        if number % 8 == 7:
            for i in range(4):
                mix.add(start + (6 + i * 0.5) * eighth, drum_hits["snare"], 0.10 + 0.04 * i)

    lead_bus.echo(eighth * 1.5, 0.28)
    for i in range(mix.n):
        mix.left[i] += lead_bus.left[i]
        mix.right[i] += lead_bus.right[i]
    mix.save("music", peak=0.8)


# ------------------------------------------------------------- cave music

# Slower and darker than the theme above, in A minor, for the Ice Caverns.
CAVE = [
    ("Am", "E5 - - . A5 - G5 -"), ("Am", "E5 - - - . . C5 D5"),
    ("F", "F5 - - . C6 - A5 -"), ("F", "F5 - - - . . . ."),
    ("Dm", "D5 - F5 - A5 - - G5"), ("Dm", "F5 - - - D5 - . ."),
    ("E", "E5 - G#5 - B5 - - A5"), ("E", "G#5 - - - . . . ."),
    ("Am", "A5 - C6 - E6 - - D6"), ("G", "B5 - - - G5 - . ."),
    ("F", "A5 - F5 - C6 - - B5"), ("E", "G#5 - - - E5 - . ."),
    ("Am", "C6 - B5 - A5 - E5 -"), ("G", "D6 - - B5 G5 - . ."),
    ("F", "C6 - - A5 F5 - A5 -"), ("E", "B5 - - - . . . ."),
]
CAVE_CHORDS = {
    "Am": ("A", ["A3", "C4", "E4"]), "F": ("F", ["A3", "C4", "F4"]),
    "Dm": ("D", ["A3", "D4", "F4"]), "E": ("E", ["G#3", "B3", "E4"]),
    "G": ("G", ["G3", "B3", "D4"]),
}


def cave_music():
    eighth = 60 / 96 / 2
    seconds = len(CAVE) * 8 * eighth
    mix = Mix(seconds, loop=True)
    far = Mix(seconds, loop=True)    # what echoes around the cave
    drops = random.Random(11)        # the same water on every run
    tick = noise(0.04, 0.008, highpass=0.95)

    for number, (chord, line) in enumerate(CAVE):
        start = number * 8 * eighth
        root, triad = CAVE_CHORDS[chord]

        # Ice bells.
        for at, length, note in melody_notes(line):
            far.add(start + at * eighth,
                    fm(freq(note), length * eighth + 0.25, 3.5, 1.6, 0.18, sustain=0.25,
                       release=0.2), 0.20, pan=0.15)

        # A held chord, and a low drone under it.
        for k, note in enumerate(triad):
            mix.add(start, tone("triangle", freq(note), 8 * eighth, attack=0.35, sustain=0.8,
                                release=0.35), 0.09, pan=(k - 1) * 0.6)
        for half in (0, 4):
            mix.add(start + half * eighth,
                    fm(freq(root + "2"), 4 * eighth * 0.95, 0.5, 1.2, 0.5, sustain=0.7,
                       attack=0.03, release=0.1), 0.30)

        # Footsteps of an arpeggio, one note to a beat.
        for beat in range(4):
            note = triad[(0, 2, 1, 2)[beat]]
            far.add(start + (beat * 2 + 1) * eighth,
                    tone("pulse12", freq(note) * 2, eighth * 0.4, decay=0.05, sustain=0.2),
                    0.035, pan=-0.6)

        # Very little drumming, from the second half on.
        if number >= 8:
            mix.add(start, kick(), 0.30)
            mix.add(start + 4 * eighth, kick(), 0.18)
            for beat in range(4):
                mix.add(start + (beat * 2 + 1) * eighth, tick, 0.07, pan=0.4)

        # Water dripping somewhere.
        if number % 2 == 1:
            pitch = drops.uniform(900, 1500)
            far.add(start + drops.randint(0, 7) * eighth,
                    tone("triangle", pitch, 0.07, attack=0.002, sustain=0.4, slide_to=pitch * 1.8),
                    0.12, pan=drops.uniform(-0.8, 0.8))

    far.echo(eighth * 3, 0.4, 0.4)
    for i in range(mix.n):
        mix.left[i] += far.left[i]
        mix.right[i] += far.right[i]
    mix.save("cave_music", peak=0.8)


# ---------------------------------------------------------- sound effects

def jump():
    mix = Mix(0.2)
    mix.add(0, tone("pulse25", 260, 0.17, decay=0.1, sustain=0.5, slide_to=720), 1.0)
    mix.save("jump", peak=0.55)


def land():
    mix = Mix(0.12)
    mix.add(0, noise(0.1, 0.022, lowpass=0.12), 1.0)
    mix.add(0, tone("triangle", 130, 0.08, sustain=0.3, slide_to=60), 0.5)
    mix.save("land", peak=0.5)


def bounce():
    mix = Mix(0.3)
    mix.add(0, tone("triangle", 180, 0.26, decay=0.12, sustain=0.6, slide_to=900), 1.0)
    mix.add(0, tone("pulse25", 360, 0.14, sustain=0.3, slide_to=1100), 0.3)
    mix.save("bounce", peak=0.6)


def boom():
    mix = Mix(0.6)
    mix.add(0, noise(0.55, 0.14, lowpass=0.09), 1.0)
    mix.add(0, tone("triangle", 150, 0.4, decay=0.2, sustain=0.4, slide_to=38), 0.9)
    mix.save("boom", peak=0.85)


def coin():
    mix = Mix(0.45)
    for i, note in enumerate(["A5", "E6", "A6"]):
        mix.add(i * 0.045, fm(freq(note), 0.3, 3.0, 1.2, 0.07), 0.8)
    mix.save("coin", peak=0.6)


def meow():
    """A buzzing voice pushed through two moving resonances: 'mi-a-ow'."""
    seconds = 0.65
    total = round(seconds * RATE)

    def path(points, x):
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            if x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return points[-1][1]

    def resonator(samples, points, q):
        low = band = 0.0
        out = []
        for i, s in enumerate(samples):
            f = 2 * math.sin(math.pi * path(points, i / total) / RATE)
            low += f * band
            high = s - low - band / q
            band += f * high
            out.append(band / q)
        return out

    saw = table("saw", 900)
    phase, voice = 0.0, []
    for i in range(total):
        x = i / total
        pitch = path([(0, 520), (0.3, 780), (0.65, 720), (1, 430)], x)
        phase = (phase + pitch * (1 + 0.012 * math.sin(2 * math.pi * 6 * i / RATE)) / RATE) % 1.0
        loud = path([(0, 0), (0.12, 0.8), (0.4, 1), (0.75, 0.7), (1, 0)], x)
        voice.append(saw[int(phase * TABLE)] * loud)

    first = resonator(voice, [(0, 450), (0.45, 1050), (1, 550)], 4)
    second = resonator(voice, [(0, 2500), (0.45, 1700), (1, 950)], 6)
    mix = Mix(seconds)
    mix.add(0, [a + 0.6 * b for a, b in zip(first, second)], 1.0)
    mix.save("meow", peak=0.6)


def bark():
    """Two short 'woof's: a falling buzz with breath in it."""
    mix = Mix(0.45)
    for at, pitch in ((0.0, 390), (0.2, 350)):
        mix.add(at, tone("saw", pitch, 0.14, attack=0.008, decay=0.06, sustain=0.6,
                         release=0.07, slide_to=pitch * 0.5), 0.6)
        mix.add(at, tone("pulse25", pitch * 2.6, 0.12, attack=0.008, sustain=0.4,
                         release=0.06, slide_to=pitch * 1.4), 0.2)
        mix.add(at, noise(0.12, 0.04, lowpass=0.35, highpass=0.5), 0.45)
    mix.save("bark", peak=0.65)


def rawr(name, seconds, pitch, first, second, seed, peak=0.6):
    """A friendly 'rrraow': a smooth voice that rolls its r, then opens and
    closes its mouth, which two moving resonances do."""
    total = round(seconds * RATE)
    breathing = random.Random(seed)    # its own, so as not to change the other sounds

    def path(points, x):
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            if x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return points[-1][1]

    def resonator(samples, points, q):
        low = band = 0.0
        out = []
        for i, s in enumerate(samples):
            f = 2 * math.sin(math.pi * path(points, i / total) / RATE)
            low += f * band
            high = s - low - band / q
            band += f * high
            out.append(band / q)
        return out

    saw = table("saw", max(f for _, f in pitch))
    phase, breath, voice = 0.0, 0.0, []
    for i in range(total):
        x, t = i / total, i / RATE
        phase = (phase + path(pitch, x) * (1 + 0.015 * math.sin(2 * math.pi * 7 * t)) / RATE) % 1.0
        breath += 0.3 * (breathing.uniform(-1, 1) - breath)
        roll = path([(0, 0.85), (0.22, 0.7), (0.4, 0), (1, 0)], x)
        trill = 1 - roll * (0.5 + 0.5 * math.sin(2 * math.pi * 24 * t))
        loud = path([(0, 0), (0.08, 0.6), (0.45, 1), (0.75, 0.75), (1, 0)], x)
        voice.append((saw[int(phase * TABLE)] + 0.12 * breath) * trill * loud)

    mix = Mix(seconds + 0.2)
    mix.add(0, [a + 0.5 * b for a, b in zip(resonator(voice, first, 3.5),
                                            resonator(voice, second, 5.0))], 1.0)
    mix.echo(0.07, 0.12, 0.2)
    mix.save(name, peak=peak)


def roar():
    """The cat where a lion would roar: one big meow."""
    rawr("roar", 0.9,
         [(0, 380), (0.4, 640), (0.7, 580), (1, 360)],
         [(0, 450), (0.45, 1050), (1, 550)],
         [(0, 2300), (0.45, 1800), (1, 1100)], seed=5)


def growl():
    """The dog's turn: a lower 'rrrouf'."""
    rawr("growl", 0.75,
         [(0, 180), (0.35, 300), (1, 150)],
         [(0, 350), (0.4, 700), (1, 350)],
         [(0, 900), (0.4, 1200), (1, 800)], seed=29)


def splash():
    mix = Mix(0.7)
    mix.add(0, noise(0.6, 0.14, lowpass=0.35, highpass=0.4), 1.0)
    for i in range(7):  # bubbles
        f = random.uniform(300, 700)
        mix.add(0.08 + i * 0.065, tone("triangle", f, 0.06, sustain=0.4, slide_to=f * 2), 0.3,
                pan=random.uniform(-0.6, 0.6))
    mix.save("splash", peak=0.65)


def bite():
    """Two quick crunches and a falling note."""
    mix = Mix(0.55)
    for at in (0.0, 0.09):
        mix.add(at, noise(0.06, 0.025, lowpass=0.5, highpass=0.2), 0.9)
    mix.add(0.16, tone("pulse25", freq("E4"), 0.34, sustain=0.6, slide_to=freq("E2")), 0.45)
    mix.save("bite", peak=0.65)


def chest():
    mix = Mix(0.8)
    mix.add(0, tone("saw", 90, 0.22, attack=0.03, sustain=0.6, vibrato=0.02, slide_to=170), 0.35)
    mix.add(0.2, noise(0.08, 0.02, lowpass=0.3), 0.8)
    for i, note in enumerate(["C6", "E6", "G6", "B6", "C7", "E7"]):
        mix.add(0.22 + i * 0.055, fm(freq(note), 0.3, 3.5, 1.4, 0.06), 0.35,
                pan=(i - 2.5) / 4)
    mix.save("chest", peak=0.65)


def victory():
    """Short fanfare. It starts late so the chest sound is heard first."""
    mix = Mix(3.2)
    begin, step = 0.55, 0.12
    for at, note, length in [(0, "G5", 1), (1, "C6", 1), (2, "E6", 1), (3, "G6", 3),
                             (6, "E6", 2), (8, "G6", 8)]:
        mix.add(begin + at * step, tone("pulse25", freq(note), length * step * 0.95,
                                        sustain=0.7, vibrato=0.008), 0.35)
    for at, root, triad, length in [(0, "C3", ["E4", "G4", "C5"], 6),
                                    (6, "F3", ["F4", "A4", "C5"], 2),
                                    (8, "C3", ["E4", "G4", "C5"], 8)]:
        mix.add(begin + at * step, fm(freq(root), length * step, 1.0, 2.2, 0.12, sustain=0.6), 0.35)
        for k, note in enumerate(triad):
            mix.add(begin + at * step, tone("triangle", freq(note), length * step, sustain=0.5),
                    0.15, pan=(k - 1) * 0.5)
    mix.echo(0.18, 0.25, 0.3)
    mix.save("victory", peak=0.75)


def life():
    """A new life: a quick rising run. It starts just after the coin's ring."""
    mix = Mix(0.75)
    for i, note in enumerate(["C5", "E5", "G5", "C6", "E6", "G6"]):
        mix.add(0.12 + i * 0.07, tone("pulse25", freq(note), 0.16 if i < 5 else 0.3,
                                       sustain=0.6), 0.5)
    mix.save("life", peak=0.65)


def lever():
    mix = Mix(0.2)
    mix.add(0, noise(0.04, 0.008, lowpass=0.5), 1.0)
    mix.add(0.05, tone("triangle", 190, 0.1, sustain=0.4, slide_to=110), 0.9)
    mix.save("lever", peak=0.6)


def gate():
    """Ice grinding against stone."""
    mix = Mix(0.4)
    mix.add(0, noise(0.34, 0.2, lowpass=0.18), 1.0)
    mix.add(0, tone("saw", 70, 0.3, attack=0.03, sustain=0.5, vibrato=0.05, slide_to=95), 0.3)
    mix.save("gate", peak=0.55)


def key():
    mix = Mix(0.6)
    for i, note in enumerate(["E6", "B6", "G#6", "E7"]):
        mix.add(i * 0.08, fm(freq(note), 0.3, 3.5, 1.3, 0.08), 0.6)
    mix.save("key", peak=0.6)


def crumble():
    mix = Mix(0.45)
    for i in range(5):
        mix.add(i * 0.06, noise(0.12, 0.03, lowpass=0.25), 1.0 - i * 0.12)
    mix.save("crumble", peak=0.6)


def shatter():
    mix = Mix(0.35)
    mix.add(0, noise(0.25, 0.05, highpass=0.8), 0.8)
    for i, note in enumerate(["D7", "A6", "F7"]):
        mix.add(i * 0.02, fm(freq(note), 0.2, 2.7, 2.0, 0.04), 0.4)
    mix.save("shatter", peak=0.55)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    print("Synthesizing audio:")
    for make in (music, jump, land, coin, meow, splash, chest, victory, bite, life,
                 lever, gate, key, crumble, shatter, bounce, boom, cave_music, bark, roar, growl):
        make()
