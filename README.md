# Canción de cuna

`CDECUNA.COM` is a 306-byte DOS program that plays Brahms' Lullaby
(*Wiegenlied*, Op. 49 No. 4) on the PC speaker. This repository holds the
original binary, a commented source file reconstructed from it, and a
port to the browser.

**Play it in your browser: https://elraro.github.io/canciondecuna/**

| File | What it is |
| --- | --- |
| `CDECUNA.COM` | The original DOS program |
| `CDECUNA.ASM` | Commented NASM source reconstructed from the binary |
| `index.html` | The same song as a web page, using the Web Audio API |
| `CDECUNA.mp3` | A recording of the song as the PC speaker plays it |
| `tools/make_mp3.py` | The script that made `CDECUNA.mp3` |

## How the original works

The program is 82 bytes of code followed by a 224-byte song table. The
table is a list of `(divisor, duration)` word pairs:

1. It loads the divisor into channel 2 of the PC's timer chip (ports
   `43h`/`42h`) and switches the speaker on (port `61h`). The tone sounds
   at `1193182 / divisor` Hz. A divisor of `0` is a rest.
2. It waits for `duration` ticks of the BIOS clock counter at
   `0000:046C`, which ticks about 18.2 times a second, then switches the
   speaker off.
3. It checks the keyboard (`INT 16h`). If a key was pressed, it quits.
4. A duration of `0` marks the end of the song. The program exits with
   `INT 21h`.

The song is in C major, from C5 to C6. An eighth note is 7 ticks
(0.38 s), a quarter 14, a dotted quarter 21 and a half 28, so the tempo
is about 78 quarter notes a minute. The whole song lasts about 39
seconds. The last entry plays 19,886 Hz for 28 ticks. That is too high
to hear, so the song ends on a pause.

## Running the original

Run it in [DOSBox](https://www.dosbox.com/) with PC speaker sound on:

```
dosbox CDECUNA.COM
```

Press any key to stop it.

## Listening without DOS

`CDECUNA.mp3` is the song rendered straight from the binary's note
table, following the program's own loop: a square wave at
`1193182 / divisor` Hz for each note, held for its number of 18.2 Hz
clock ticks. The final 19.9 kHz entry is rendered as silence, since it
is too high to hear. To make it again (needs `pip install lameenc`):

```
python tools/make_mp3.py CDECUNA.COM CDECUNA.mp3
```

## Rebuilding from source

```
nasm -f bin CDECUNA.ASM -o CDECUNA.COM
```

The original was built with a MASM/TASM-style assembler, which encodes
three register-to-register instructions differently from NASM. The
source spells those out as raw bytes so the output matches the
original byte for byte. The song table has been checked against the
binary. The rebuild itself has not been tested here.

## The web port

Play it at https://elraro.github.io/canciondecuna/, or open
`index.html` locally. It plays the same 55 notes at the same
frequencies and tick lengths as the original. The notes light up on a
piano roll as they play.

- Two sounds: a square wave like the PC speaker, or a music box.
- Speed, volume and loop controls.
- Click a note to play from there. Space plays or stops; Esc stops.
- The full note table, with each note's divisor and length in ticks.
