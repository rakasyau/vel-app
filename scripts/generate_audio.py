"""Generate gentle pentatonic BGM loop and expressive SFX WAV assets for VEL."""
from __future__ import annotations

import math
import os
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join("app", "assets", "audio")


def write_wav(filename: str, samples: list[float], drive: float = 1.6) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    pre_scale = drive / peak if peak > 0 else 1.0
    # Soft-knee loudness shaping boosts perceived volume without harsh digital clipping.
    shaped = [math.tanh(s * pre_scale) for s in samples]
    shaped_peak = max((abs(s) for s in shaped), default=1.0)
    out_scale = 0.97 / shaped_peak if shaped_peak > 0 else 1.0
    pcm = bytearray()
    for s in shaped:
        val = max(-32767, min(32767, int(s * out_scale * 32767)))
        pcm.extend(struct.pack("<h", val))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))
    print(f"wrote {path} ({len(pcm) // 2 / SAMPLE_RATE:.2f}s, {os.path.getsize(path)} B)")


def mix_tone(
    buf: list[float],
    start_s: float,
    dur_s: float,
    freq: float,
    amp: float,
    attack_s: float = 0.015,
    overtone: float = 0.25,
    wrap_loop: bool = False,
) -> None:
    n = len(buf)
    start_i = int(start_s * SAMPLE_RATE)
    total_i = int(dur_s * SAMPLE_RATE)
    atk_i = max(1, int(attack_s * SAMPLE_RATE))
    for k in range(total_i):
        idx = start_i + k
        if wrap_loop:
            idx %= n
        elif idx < 0 or idx >= n:
            continue
        t = k / SAMPLE_RATE
        env_atk = min(1.0, k / atk_i)
        env_dec = math.exp(-4.8 * (k / max(1, total_i)))
        wave_val = math.sin(2 * math.pi * freq * t) + overtone * math.sin(4 * math.pi * freq * t)
        buf[idx] += amp * env_atk * env_dec * wave_val


def build_sfx_correct() -> None:
    # Ascending bright pentatonic chime: C5 -> E5 -> G5 -> C6
    buf = [0.0] * int(0.65 * SAMPLE_RATE)
    for idx, freq in enumerate((523.25, 659.25, 783.99, 1046.50)):
        mix_tone(buf, idx * 0.075, 0.34, freq, 0.36, attack_s=0.008, overtone=0.28)
    write_wav("sfx_correct.wav", buf, drive=1.9)


def build_sfx_wrong() -> None:
    # Friendly, gentle low wooden marimba nudge: E4 -> C4
    buf = [0.0] * int(0.45 * SAMPLE_RATE)
    mix_tone(buf, 0.0, 0.20, 329.63, 0.38, attack_s=0.010, overtone=0.10)
    mix_tone(buf, 0.13, 0.26, 261.63, 0.38, attack_s=0.010, overtone=0.08)
    write_wav("sfx_wrong.wav", buf, drive=1.8)


def build_sfx_celebrate() -> None:
    # Cheerful celebratory arpeggio + warm finishing chord
    buf = [0.0] * int(1.45 * SAMPLE_RATE)
    notes = (523.25, 659.25, 783.99, 880.00, 1046.50)
    for idx, freq in enumerate(notes):
        mix_tone(buf, idx * 0.095, 0.45, freq, 0.30, attack_s=0.010, overtone=0.30)
    for freq in (523.25, 659.25, 783.99, 1046.50):
        mix_tone(buf, 0.48, 0.92, freq, 0.20, attack_s=0.020, overtone=0.18)
    write_wav("sfx_celebrate.wav", buf, drive=1.9)


def build_sfx_tap() -> None:
    # Subtle soft bamboo woodblock click
    buf = [0.0] * int(0.11 * SAMPLE_RATE)
    mix_tone(buf, 0.0, 0.08, 698.46, 0.26, attack_s=0.004, overtone=0.15)
    write_wav("sfx_tap.wav", buf, drive=1.6)


def build_bgm_vel() -> None:
    # 16.0s seamless gentle Nusantara pentatonic marimba + warm pad loop (C-D-E-G-A)
    dur = 16.0
    n = int(dur * SAMPLE_RATE)
    buf = [0.0] * n
    # Warm soft pad chord every 4 seconds (wraps seamlessly)
    chords = [
        (0.0, (261.63, 329.63, 392.00)),  # C major warmth
        (4.0, (220.00, 261.63, 329.63)),  # Am7 feel
        (8.0, (196.00, 293.66, 392.00)),  # Gsus4 openness
        (12.0, (220.00, 293.66, 392.00)),
    ]
    for start_s, freqs in chords:
        for f in freqs:
            for k in range(int(4.2 * SAMPLE_RATE)):
                idx = (int(start_s * SAMPLE_RATE) + k) % n
                phase = k / (4.2 * SAMPLE_RATE)
                env = math.sin(math.pi * phase) ** 1.4
                buf[idx] += 0.065 * env * math.sin(2 * math.pi * f * (k / SAMPLE_RATE))

    # Gentle marimba/kalimba melody over 32 eighth-like beats (0.5s each)
    C4, D4, E4, G4, A4, C5, D5, E5 = 261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25
    melody = [
        E4, G4, A4, G4, C5, A4, G4, E4,
        D4, E4, G4, E4, A4, G4, E4, D4,
        E4, G4, C5, D5, E5, D5, C5, A4,
        G4, E4, D4, E4, G4, A4, G4, D4,
    ]
    for step, freq in enumerate(melody):
        mix_tone(
            buf,
            step * 0.5,
            0.75,
            freq,
            0.19,
            attack_s=0.012,
            overtone=0.14,
            wrap_loop=True,
        )
        if step % 4 == 0:
            mix_tone(
                buf,
                step * 0.5,
                1.1,
                freq * 0.5,
                0.12,
                attack_s=0.020,
                overtone=0.05,
                wrap_loop=True,
            )

    write_wav("bgm_vel.wav", buf, drive=1.85)


if __name__ == "__main__":
    build_sfx_correct()
    build_sfx_wrong()
    build_sfx_celebrate()
    build_sfx_tap()
    build_bgm_vel()
