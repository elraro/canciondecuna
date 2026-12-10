"""Render CDECUNA.COM's song the way the program plays it, as an MP3.

Reads the (divisor, duration) table straight from the binary at offset 52h
and follows the program's loop: set PIT channel 2 to the divisor (square wave
at 1193182/divisor Hz), hold it for `duration` BIOS ticks (18.2065 Hz),
speaker off, next pair; a duration of 0 ends the song.

Usage: python make_mp3.py CDECUNA.COM out.mp3
"""
import math
import struct
import sys
from array import array

import lameenc

PIT_HZ = 1193182
TICK_HZ = 1193182 / 65536  # BIOS timer tick, about 18.2065 Hz
SR = 44100
AMP = 0.35
AUDIBLE_MAX = 16000  # the final 19.9 kHz entry is an inaudible pause


def polyblep(t, dt):
    if t < dt:
        t /= dt
        return t + t - t * t - 1.0
    if t > 1.0 - dt:
        t = (t - 1.0) / dt
        return t * t + t + t + 1.0
    return 0.0


def render(com):
    table = com[0x52:]
    out = array("h")
    i = 0
    while True:
        div, dur = struct.unpack_from("<HH", table, i)
        i += 4
        if dur == 0:
            break
        n = round(dur / TICK_HZ * SR)
        if div == 0 or PIT_HZ / div > AUDIBLE_MAX:
            out.extend([0] * n)
            continue
        f = PIT_HZ / div
        dt = f / SR
        phase = 0.0  # writing the divisor restarts the PIT counter
        for _ in range(n):
            # band-limited square: naive square with PolyBLEP at both edges
            s = 1.0 if phase < 0.5 else -1.0
            s += polyblep(phase, dt)
            s -= polyblep((phase + 0.5) % 1.0, dt)
            out.append(int(s * AMP * 32767))
            phase += dt
            if phase >= 1.0:
                phase -= 1.0
    return out


def main():
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, "rb") as fh:
        pcm = render(fh.read())
    enc = lameenc.Encoder()
    enc.set_bit_rate(128)
    enc.set_in_sample_rate(SR)
    enc.set_channels(1)
    enc.set_quality(2)
    data = enc.encode(pcm.tobytes()) + enc.flush()
    with open(dst, "wb") as fh:
        fh.write(data)
    print(f"{len(pcm) / SR:.2f} s, {len(data)} bytes -> {dst}")


if __name__ == "__main__":
    main()
