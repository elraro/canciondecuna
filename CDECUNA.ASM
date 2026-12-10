; CDECUNA.COM - "Cancion de cuna" (Brahms' Lullaby, Wiegenlied Op. 49 No. 4)
; Reconstructed from the 306-byte DOS .COM binary.
;
; Plays the melody on the PC speaker using PIT channel 2. Each note is timed
; against the BIOS tick counter (0000:046C, ~18.2 ticks/s). Pressing any key
; between notes stops playback.
;
; Assemble (NASM):  nasm -f bin CDECUNA.ASM -o CDECUNA.COM
;
; Note: the original was built with a MASM/TASM-style assembler. Three
; register-to-register instructions (mov al,cl / mov al,ch / add ax,cx) were
; encoded with the opposite direction bit (8A/03 instead of NASM's 88/01).
; The DB lines below reproduce those bytes so the output matches the original
; byte for byte. Each has its mnemonic in a comment.

        org     100h

start:
        mov     bx, 0                   ; BX = byte offset into song table
        mov     es, bx                  ; ES = 0000h (BIOS data area)

next_note:
        mov     cx, [song + bx]         ; CX = PIT divisor (0 = rest)
        cmp     cx, 0
        je      .wait                   ; rest: leave the speaker off

        mov     al, 0B6h                ; PIT ch2, lo/hi byte, mode 3 (square wave)
        out     43h, al
        db      8Ah, 0C1h               ; mov al, cl   (divisor low byte)
        out     42h, al
        db      8Ah, 0C5h               ; mov al, ch   (divisor high byte)
        out     42h, al
        in      al, 61h                 ; speaker on: gate ch2 + speaker data
        or      al, 03h
        out     61h, al

.wait:
        add     bx, 2
        mov     ax, [song + bx]         ; AX = duration in timer ticks
        cmp     ax, strict word 0
        je      quit                    ; duration 0 = end of song

        mov     cx, [es:046Ch]          ; current BIOS tick count (low word)
        db      03h, 0C1h               ; add ax, cx   (target tick)
.spin:
        cmp     ax, [es:046Ch]
        jne     .spin                   ; busy-wait until the target tick

        in      al, 61h                 ; speaker off
        and     al, 0FCh
        out     61h, al

        add     bx, 2                   ; next (divisor, duration) pair

        mov     ah, 01h                 ; INT 16h/01: key available?
        int     16h
        jz      next_note               ; no key: keep playing
        mov     ah, 00h                 ; yes: take the key out of the buffer
        int     16h

quit:
        mov     ax, 0                   ; INT 21h/AH=00: terminate program
        int     21h

; ---------------------------------------------------------------------------
; Song table: (divisor, duration) word pairs.
;   frequency = 1193182 / divisor Hz
;   7 ticks ~ 0.38 s (eighth), 14 ~ 0.77 s (quarter), 21 ~ 1.15 s (dotted
;   quarter), 28 ~ 1.54 s (half). Tempo is about 78 quarter notes a minute.
; ---------------------------------------------------------------------------
C5      equ     08E5h                   ;  524.0 Hz
D5      equ     07EDh                   ;  588.1 Hz
E5      equ     0710h                   ;  659.9 Hz
F5      equ     06A9h                   ;  699.8 Hz
G5      equ     05F2h                   ;  784.0 Hz
A5      equ     054Ch                   ;  879.9 Hz
B5      equ     04B8h                   ;  987.7 Hz
C6      equ     0473h                   ; 1047.6 Hz
SILENT  equ     003Ch                   ; 19886 Hz: too high to hear

E8      equ     7                       ; eighth note
Q       equ     14                      ; quarter note
DQ      equ     21                      ; dotted quarter
H       equ     28                      ; half note

song:
        ; "Lullaby and goodnight..."
        dw      E5,E8, E5,E8, G5,H
        dw      E5,E8, E5,E8, G5,H
        dw      E5,E8, G5,E8, C6,Q, B5,DQ, A5,E8, A5,Q, G5,Q
        dw      D5,E8, E5,E8, F5,Q, D5,Q
        dw      D5,E8, E5,E8, F5,H
        dw      D5,E8, F5,E8, B5,E8, A5,E8, G5,Q, B5,Q, C6,H
        ; second half
        dw      C5,E8, C5,E8, C6,H, A5,E8, F5,E8, G5,H
        dw      E5,E8, C5,E8, F5,Q, G5,Q, A5,Q, E5,Q, G5,Q
        dw      C5,E8, C5,E8, C6,H, A5,E8, F5,E8, G5,H
        dw      E5,E8, C5,E8, F5,Q, G5,E8, F5,E8, E5,Q, D5,Q, C5,H
        dw      SILENT,H                ; ultrasonic "note": a silent pause at the end
        dw      0, 0                    ; end of song
