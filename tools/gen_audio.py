"""Original audio: procedural ambiences and interface cues, written as 16-bit mono WAV."""
from __future__ import annotations

import math
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'game' / 'assets' / 'audio'
SR = 22050


def write(name: str, samples: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    data = np.clip(samples, -1.0, 1.0)
    pcm = (data * 32767).astype('<i2').tobytes()
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as fh:
        fh.setnchannels(1)
        fh.setsampwidth(2)
        fh.setframerate(SR)
        fh.writeframes(pcm)
    print(f'wrote {name}.wav  {len(samples) / SR:.1f}s')


def env_adsr(n: int, a: float = 0.02, d: float = 0.1, s: float = 0.6, r: float = 0.2) -> np.ndarray:
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(0, n - a_n - d_n - r_n)
    parts = [
        np.linspace(0, 1, a_n, endpoint=False),
        np.linspace(1, s, d_n, endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, r_n),
    ]
    e = np.concatenate(parts)
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n]


def tone(freq: float, dur: float, amp: float = 0.3, harmonics=(1.0, 0.4, 0.2)) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for i, h in enumerate(harmonics, start=1):
        out += h * np.sin(2 * math.pi * freq * i * t)
    out *= amp / sum(harmonics)
    return out * env_adsr(len(t))


def ambience(name: str, base: float, seed: int, dur: float = 16.0, brightness: float = 1.0) -> None:
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    drone = 0.22 * np.sin(2 * math.pi * base * t)
    drone += 0.12 * np.sin(2 * math.pi * base * 1.5 * t + 0.7)
    drone += 0.08 * np.sin(2 * math.pi * base * 2.02 * t + 1.9)
    lfo = 0.5 + 0.5 * np.sin(2 * math.pi * 0.05 * t)
    drone *= 0.6 + 0.4 * lfo
    noise = rng.normal(0, 1, n)
    kernel = np.ones(48) / 48
    noise = np.convolve(noise, kernel, mode='same') * 0.35 * brightness
    air = np.sin(2 * math.pi * base * 4.01 * t) * 0.02 * brightness
    mix = drone + noise + air
    fade = int(1.5 * SR)
    mix[:fade] *= np.linspace(0, 1, fade)
    mix[-fade:] *= np.linspace(1, 0, fade)
    mix *= 0.55
    write(name, mix)


def main() -> None:
    ambience('amb_ring', 55.0, 3, 16.0, 0.8)
    ambience('amb_hydro', 73.0, 7, 16.0, 1.4)
    ambience('amb_core', 41.0, 11, 16.0, 1.0)

    write('sfx_step', tone(120, 0.11, 0.35, (1.0, 0.5)) * 0.5 + np.random.default_rng(1).normal(0, 0.02, int(0.11 * SR)))
    write('sfx_jump', tone(220, 0.18, 0.3, (1.0, 0.3)), )
    write('sfx_pulse', np.concatenate([tone(660, 0.25, 0.4, (1.0, 0.6)), tone(990, 0.35, 0.2, (1.0, 0.4))]))
    write('sfx_pickup', np.concatenate([tone(880, 0.12, 0.35), tone(1320, 0.2, 0.3)]))
    write('sfx_solve', np.concatenate([tone(523, 0.16, 0.35), tone(659, 0.16, 0.35), tone(784, 0.4, 0.4)]))
    write('sfx_ui', tone(1000, 0.06, 0.22, (1.0, 0.2)))
    write('sfx_error', np.concatenate([tone(180, 0.18, 0.3, (1.0, 0.5)), tone(140, 0.22, 0.3, (1.0, 0.5))]))
    write('sfx_door', np.concatenate([tone(90, 0.5, 0.3, (1.0, 0.6, 0.3)), tone(60, 0.6, 0.25, (1.0, 0.4))]))
    write('sfx_dialogue', tone(440, 0.05, 0.16, (1.0, 0.15)))

if __name__ == '__main__':
    main()
