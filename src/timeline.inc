; timeline.inc - shot list format
;
; 150 BPM, 4/4. 1 beat = 0.4 s, 1 bar = 1.6 s, one 16th row = 0.1 s = 4410 samples.
; The demo is 112 bars = 448 beats = 179.2 s.
;
; A shot is 32 dwords. ALL numbers except the scene id / ease flag must be written
; as floats (with a dot), otherwise NASM stores an integer bit pattern.

SONG_BARS       equ 112
ROW_SAMPLES     equ 4410
SONG_SAMPLES    equ SONG_BARS*16*ROW_SAMPLES
TICK_SAMPLES    equ 441                 ; one envelope log entry every 10 ms
SONG_TICKS      equ SONG_SAMPLES/TICK_SAMPLES

struc SH
.beats  resd 1          ; duration in beats
.scene  resd 1          ; scene id | ease<<8  (ease 1 = smoothstep)
.pos0   resd 3          ; quadratic bezier camera path
.pos1   resd 3
.pos2   resd 3
.tgt0   resd 3          ; look-at target, linear
.tgt1   resd 3
.foc0   resd 1          ; focal length: 1/tan(fov/2). 1.0 = wide, 2.0 = normal, 4.0 = tele
.foc1   resd 1
.roll0  resd 1          ; radians
.roll1  resd 1
.fd0    resd 1          ; focus distance
.fd1    resd 1
.aper   resd 1          ; aperture, 0.0 = everything sharp
.a0     resd 1          ; free shader parameter PA
.a1     resd 1
.b0     resd 1          ; free shader parameter PB
.b1     resd 1
.fin    resd 1          ; fade in, beats (0.0 = hard cut)
.fout   resd 1          ; fade out, beats
.flash  resd 1          ; white flash at shot start, decays
.shake  resd 1          ; camera shake driven by the kick
endstruc

%macro SHOT 3           ; beats, scene id, ease
        dd %1, (%2) | ((%3)<<8)
%endmacro
%macro POS 9
        dd %1,%2,%3, %4,%5,%6, %7,%8,%9
%endmacro
%macro TGT 6
        dd %1,%2,%3, %4,%5,%6
%endmacro
%macro LENS 7           ; focal0, focal1, roll0, roll1, focus0, focus1, aperture
        dd %1,%2,%3,%4,%5,%6,%7
%endmacro
%macro PAR 4            ; a0, a1, b0, b1
        dd %1,%2,%3,%4
%endmacro
%macro FX 4             ; fade in, fade out, flash, shake
        dd %1,%2,%3,%4
%endmacro
