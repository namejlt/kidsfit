"""Generate KidsFit's original start/step/finish/stop cues.

No third-party recordings or melodies are used. Pure sine partials with short
envelopes keep the cues soft, predictable and free of sudden loud transients.
Run from the repository root with Python 3 (standard library only).
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44_100
OUT = Path("kidsfit_app/android/app/src/main/res/raw")


def note(freq: float, seconds: float, gain: float = 0.26) -> list[float]:
    frames: list[float] = []
    count = int(SAMPLE_RATE * seconds)
    for index in range(count):
        t = index / SAMPLE_RATE
        attack = min(1.0, index / (0.012 * SAMPLE_RATE))
        release = min(1.0, (count - index) / (0.09 * SAMPLE_RATE))
        envelope = attack * release * math.exp(-3.6 * t / seconds)
        fundamental = math.sin(2 * math.pi * freq * t)
        soft_octave = 0.18 * math.sin(2 * math.pi * freq * 2 * t)
        frames.append(gain * envelope * (fundamental + soft_octave))
    return frames


def silence(seconds: float) -> list[float]:
    return [0.0] * int(SAMPLE_RATE * seconds)


def mix(tracks: list[list[float]]) -> list[float]:
    size = max((len(track) for track in tracks), default=0)
    result = [0.0] * size
    for track in tracks:
        for index, value in enumerate(track):
            result[index] += value
    return [max(-0.92, min(0.92, value)) for value in result]


def write_wav(name: str, samples: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / name), "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(SAMPLE_RATE)
        target.writeframes(
            b"".join(
                struct.pack("<h", int(max(-1.0, min(1.0, value)) * 32767))
                for value in samples
            )
        )


def main() -> None:
    c5, e5, g5, c6 = 523.25, 659.25, 783.99, 1046.50
    # Start: three clear rising notes ("ready, set, go").
    start = (
        note(c5, 0.13, 0.25)
        + note(e5, 0.13, 0.25)
        + note(g5, 0.30, 0.28)
    )
    # Step: one gentle two-part ping that cannot be mistaken for finish.
    step = note(g5, 0.10, 0.20) + note(c6, 0.17, 0.19)
    # Finish: a brighter resolving arpeggio and a soft held chord.
    finish = (
        note(c5, 0.12, 0.23)
        + note(e5, 0.12, 0.23)
        + note(g5, 0.12, 0.24)
        + mix(
            [
                note(c6, 0.48, 0.26),
                [0.0] * int(SAMPLE_RATE * 0.02)
                + note(g5, 0.46, 0.12),
                [0.0] * int(SAMPLE_RATE * 0.04)
                + note(e5, 0.44, 0.10),
            ]
        )
    )
    # Stop gently: descending, lower and quieter than the celebration melody.
    stop = (
        note(g5, 0.14, 0.20)
        + note(e5, 0.14, 0.19)
        + note(c5, 0.34, 0.18)
    )
    # A short tail avoids an abrupt digital stop.
    write_wav("kidsfit_start.wav", start + silence(0.04))
    write_wav("kidsfit_step.wav", step + silence(0.04))
    write_wav("kidsfit_finish.wav", finish + silence(0.06))
    write_wav("kidsfit_stop.wav", stop + silence(0.06))


if __name__ == "__main__":
    main()
