"""python lumina.py <folder with the rendered lumina-sfx wav files>: cuts and mixes the round 12 effects into assets/sounds"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

from finish import read
from synth import SR

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOURCES = {
    "Tame": [("quest-completed-chime", 0, 1, 1)],
    "Room": [("rune-puzzle-solved", 0, 1, 1)],
    "Rush": [("portal-unfold", 0, 1, 1), ("bright-feature-highlight", 1.0, 1, .8)],
    "Near": [("celluloid-whip-cut", 0, 1.3, 1)],
    "Gate": [("quest-accepted-chime", 0, 1.12, 1)],
    "Power": [("healing-spell-bloom", 0, 1.12, 1)],
    "Chest": [("wooden-chest-open", 0, 1, 1), ("crystal-pickup-tick", .42, 1.1, 1), ("crystal-pickup-tick", .52, 1.38, .8)],
    "Bell": [("sheep-bell-jingle", 0, .8, 1)],
    "Heart": [("low-health-heartbeat-loop", 0, 2.7, 1)],
    "Step": [("crystal-pickup-tick", 0, 1, 1)],
    "Rep": [("checkpoint-save-cue", .05, 1.12, 1), ("leather-strap-flex", 0, 1.2, .5)],
}
LONG = {"Heart": .3, "Rep": .42}


def pitch(x, k):
    return x if k == 1 else np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def build(folder, name, rows):
    out = np.zeros(int(SR * 4))
    end = 0
    for file, at, rate, gain in rows:
        x = pitch(read(f"{folder}/gat-{file}.wav"), rate)
        if name == "Heart":
            x = np.tanh(x / np.abs(x).max() * 5)
        a = int(at * SR)
        out[a:a + len(x)] += x * gain
        end = max(end, a + len(x))
    out = out[:min(end, int(LONG.get(name, 9) * SR))]
    fade = min(len(out) // 4, int(.06 * SR))
    out[-fade:] *= np.linspace(1, 0, fade)
    out[:64] *= np.linspace(0, 1, 64)
    return out / np.abs(out).max() * .84


def save(x, path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", "5", path], check=True)


if __name__ == "__main__":
    for name, rows in SOURCES.items():
        x = build(sys.argv[1], name, rows)
        save(x, f"{ROOT}/assets/sounds/{name}.ogg")
        spec = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / SR)
        print(f"{name:6s} {len(x) / SR:.2f} s, centre {(spec * f).sum() / spec.sum():.0f} Hz, above 150 Hz {spec[f > 150].sum() / spec.sum():.0%}")
