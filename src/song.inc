; song.inc - instruments, harmony, patterns and arrangement of the track
; 150 BPM, G minor. Carol of the Bells (Leontovych), Silent Night, God Rest Ye Merry
; Gentlemen and O Tannenbaum, all public domain, bent to 4/4 where the kick needs it.

; ---------------------------------------------------------------- notation
%macro OCTAVES 0
  %assign %%o 0
  %rep 9
    %assign %%b 12+12*%%o
    OCT %%o, %%b
    %assign %%o %%o+1
  %endrep
%endmacro
%macro OCT 2
  %xdefine %%k %1
n %+ C %+ %1 equ %2
n %+ Db %+ %1 equ %2+1
n %+ Cs %+ %1 equ %2+1
n %+ D %+ %1 equ %2+2
n %+ Eb %+ %1 equ %2+3
n %+ E %+ %1 equ %2+4
n %+ F %+ %1 equ %2+5
n %+ Fs %+ %1 equ %2+6
n %+ Gb %+ %1 equ %2+6
n %+ G %+ %1 equ %2+7
n %+ Ab %+ %1 equ %2+8
n %+ A %+ %1 equ %2+9
n %+ Bb %+ %1 equ %2+10
n %+ B %+ %1 equ %2+11
%endmacro
        OCTAVES
N_BASS  equ 13                          ; bass note of the chord, 1..12 are chord tones
N_KICK  equ 14                          ; note the kick is tuned to
N_CHORD equ 15                          ; the whole chord
N_REST  equ 16
N_TIE   equ 17
%define BS N_BASS
%define KB N_KICK
%define CH N_CHORD
%define RR N_REST
%define TI N_TIE
%define L(n) (80h+(n)-1)                ; note length in rows
%define TK(n) 0C1h,(n)                  ; note length in ticks, 10 per row
%define V(n) (0A0h+(n))                 ; velocity
%define G(n) (0B0h+(n))                 ; gate in ticks, 0 = whole note
%define SL 0C0h                         ; slide to the next note
%define RP(n) (0D0h+(n))                ; repeat n times ...
%define RE 0C2h                         ; ... up to here

; ---------------------------------------------------------------- instruments
%assign syn_ino 0
%macro INSTR 1
I_%1    equ syn_ino
  %assign syn_ino syn_ino+1
%endmacro
%macro OSC 9                            ; wave, flags, tune, detune, width, ratio/pw, index, index env, noise
        db %1,%2,%3,%4,%5,%6,%7,%8,%9
%endmacro
%macro ENV 6                            ; pitch env, its decay, attack, decay, sustain, release
        db %1,%2,%3,%4,%5,%6
%endmacro
%macro FLT 8                            ; cutoff, resonance, env, its decay, key track, drive, post drive, low cut
        db %1,%2,%3,%4,%5,%6,%7,%8
%endmacro
%macro MIX 6                            ; attenuation, pan, delay, reverb, bus, log
        db %1,%2,%3,%4,%5,%6
%endmacro
%macro MOD 6                            ; LFO period, to pitch, to cutoff, glide, arp, flam
        db %1,%2,%3,%4,%5,%6
%endmacro
%define NOMOD MOD 69,0,0,0,0,0

syn_ins:
 INSTR MBOX                             ; music box: tine plus two short upper partials
        OSC W_SIN,F_OFF|F_LINK,0,3,70,100,0,10,0
        ENV 0,0,0,82,0,82
        FLT 127,0,0,56,0,0,0,50
        MIX 38,0,20,34,B_MUS,6
        NOMOD
 INSTR MBOX2
        OSC W_SIN,F_OFF,36,4,90,45,0,20,0
        ENV 0,0,0,58,0,58
        FLT 127,0,0,48,0,0,0,60
        MIX 55,0,10,40,B_MUS,8
        NOMOD
 INSTR ROOM
        OSC W_NON,F_LP,0,0,127,0,0,0,64
        ENV 0,0,90,0,127,90
        FLT 74,0,0,0,0,0,0,40
        MIX 30,0,0,4,B_MUS,8
        MOD 110,0,6,0,0,0
 INSTR CRACK
        OSC W_NON,F_BP|F_DUST,0,0,100,0,0,0,127
        ENV 0,0,60,0,127,80
        FLT 105,30,0,0,0,0,0,80
        MIX 15,0,0,10,B_MUS,8
        NOMOD
 INSTR DRONE
        OSC W_SAW,F_LP|F_4P|F_FAT,0,16,90,0,0,0,0
        ENV 0,0,92,0,127,92
        FLT 50,30,0,0,0,0,0,26
        MIX 33,0,0,16,B_MUS,8
        MOD 104,0,7,0,0,0
 INSTR PAD
        OSC W_SAW,F_LP|F_FAT,0,13,120,0,0,0,0
        ENV 0,0,76,0,127,76
        FLT 88,10,0,0,20,0,0,58
        MIX 34,0,0,30,B_MUS,5
        MOD 100,0,5,0,0,0
 INSTR CHOIR                            ; three formants
        OSC W_SAW,F_BP|F_FAT|F_LINK,0,11,110,0,0,0,6
        ENV 0,0,75,0,127,75
        FLT 78,98,0,0,0,0,0,50
        MIX 27,0,0,50,B_MUS,5
        MOD 70,6,2,0,0,0
 INSTR CHOIR2
        OSC W_SAW,F_BP|F_FAT|F_LINK,0,11,110,0,0,0,8
        ENV 0,0,77,0,127,75
        FLT 85,104,0,0,0,0,0,60
        MIX 30,0,0,50,B_MUS,5
        MOD 69,6,2,0,0,0
 INSTR CHOIR3
        OSC W_SAW,F_BP|F_FAT,0,11,127,0,0,0,30
        ENV 0,0,79,0,127,74
        FLT 99,104,0,0,0,0,0,80
        MIX 31,0,0,50,B_MUS,8
        MOD 70,6,2,0,0,0
 INSTR PLUCK
        OSC W_SAW,F_LP|F_4P|F_FAT,0,9,100,0,0,0,0
        ENV 0,0,0,70,0,64
        FLT 66,30,42,60,30,0,0,62
        MIX 28,0,26,18,B_MUS,4
        NOMOD
 INSTR CHIP                             ; tracker chord: one voice hops over the chord tones
        OSC W_PUL,F_OFF,12,0,0,64,0,0,0
        ENV 0,0,0,88,70,54
        FLT 127,0,0,0,0,0,0,70
        MIX 45,-30,40,12,B_MUS,4
        MOD 68,6,0,0,2,0
 INSTR CHIPL                            ; chip lead with vibrato
        OSC W_PUL,F_OFF,0,0,0,128,0,0,0
        ENV 12,40,0,90,80,58
        FLT 127,0,0,0,0,0,0,66
        MIX 39,20,44,16,B_MUS,4
        MOD 67,14,0,46,0,0
 INSTR KSOFT                            ; round kick
        OSC W_SIN,F_LP|F_PRE,0,0,0,0,0,0,0
        ENV 44,52,0,76,0,60
        FLT 86,0,20,48,0,6,0,24
        MIX 12,0,0,2,B_DRUM,0
        NOMOD
 INSTR KMED                             ; club kick
        OSC W_SIN,F_LP|F_PRE|F_LINK,0,0,0,0,0,0,0
        ENV 56,48,0,74,0,48
        FLT 84,0,40,44,0,14,4,24
        MIX 8,0,0,3,B_DRUM,0
        NOMOD
 INSTR KCLICK
        OSC W_NON,F_HP,0,0,0,0,0,0,64
        ENV 0,0,0,34,0,34
        FLT 104,0,0,0,0,0,0,70
        MIX 22,0,0,4,B_DRUM,8
        NOMOD
 INSTR KHARD                            ; hardstyle kick: punch and distorted tonal tail
        OSC W_SIN,F_LP|F_PRE|F_LINK,0,0,0,0,0,0,0
        ENV 62,45,0,56,0,38
        FLT 80,40,44,50,0,60,10,24
        MIX 6,0,0,3,B_DRUM,0
        NOMOD
 INSTR KCRUNCH                          ; the screaming middle of it
        OSC W_SIN,F_BP|F_PRE|F_LINK,0,0,0,32,0,24,0
        ENV 62,45,0,54,0,38
        FLT 92,70,20,54,0,90,24,76
        MIX 22,0,0,6,B_DRUM,8
        NOMOD
 INSTR KTOK
        OSC W_NON,F_BP,0,0,30,0,0,0,64
        ENV 0,0,0,33,0,33
        FLT 108,20,0,0,0,8,0,80
        MIX 16,0,0,8,B_DRUM,8
        NOMOD
 INSTR SNARE
        OSC W_SIN,F_OFF|F_LINK,0,0,0,24,0,20,0
        ENV 14,46,0,62,0,56
        FLT 127,0,0,46,0,8,0,50
        MIX 19,0,0,10,B_DRUM,1
        NOMOD
 INSTR SNARE2
        OSC W_NON,F_HP,0,0,80,0,0,0,64
        ENV 0,0,0,66,0,60
        FLT 92,30,-12,50,0,8,0,60
        MIX 18,0,0,20,B_DRUM,8
        NOMOD
 INSTR CLAP
        OSC W_NON,F_BP,0,0,100,0,0,0,64
        ENV 0,0,0,62,0,60
        FLT 91,60,0,0,0,10,0,74
        MIX 4,0,0,24,B_DRUM,1
        MOD 69,0,0,0,0,2
 INSTR HAT
        OSC W_NON,F_BP,0,0,60,0,0,0,64
        ENV 0,0,0,50,0,44
        FLT 121,50,0,0,0,0,0,104
        MIX 12,16,0,3,B_MUS,2
        NOMOD
 INSTR OHAT
        OSC W_NON,F_BP,0,0,100,0,0,0,64
        ENV 0,0,0,68,0,48
        FLT 117,60,0,0,0,0,0,98
        MIX 14,-10,0,5,B_MUS,2
        NOMOD
 INSTR CRASH
        OSC W_NON,F_HP|F_LINK,0,0,127,0,0,0,64
        ENV 0,0,0,90,0,90
        FLT 100,10,14,86,0,0,0,90
        MIX 18,0,0,24,B_MUS,8
        NOMOD
 INSTR CRASH2                           ; metallic part of the cymbal
        OSC W_SIN,F_HP,60,90,127,37,60,40,0
        ENV 0,0,0,84,0,84
        FLT 110,0,0,80,0,0,0,100
        MIX 31,0,0,24,B_MUS,8
        NOMOD
 INSTR TOM
        OSC W_SIN,F_LP|F_PRE,0,0,0,0,0,0,6
        ENV 16,58,0,72,0,70
        FLT 90,0,24,46,0,8,0,30
        MIX 20,0,10,26,B_DRUM,1
        NOMOD
 INSTR SLEIGH                           ; sleigh bells
        OSC W_SIN,F_HP,48,120,127,43,90,0,20
        ENV 0,0,20,60,0,58
        FLT 116,30,0,0,0,0,0,104
        MIX 30,-20,6,14,B_MUS,2
        NOMOD
 INSTR CHAIN                            ; metal percussion
        OSC W_SIN,F_BP,36,110,127,45,110,80,0
        ENV 0,0,0,66,0,64
        FLT 104,50,0,58,0,0,0,84
        MIX 16,24,24,34,B_MUS,2
        NOMOD
 INSTR IMPACT                           ; boom, fills the hall
        OSC W_SIN,F_LP|F_PRE|F_LINK,0,0,0,0,0,0,0
        ENV 30,74,0,92,0,92
        FLT 80,0,30,60,0,12,0,22
        MIX 11,0,0,40,B_DRUM,7
        NOMOD
 INSTR IMPACT2
        OSC W_NON,F_LP,0,0,127,0,0,0,64
        ENV 0,0,0,84,0,84
        FLT 70,0,50,78,0,0,0,40
        MIX 17,0,0,60,B_DRUM,8
        NOMOD
 INSTR SUBDROP
        OSC W_SIN,F_OFF|F_PRE,0,0,0,0,0,0,0
        ENV 0,0,20,0,127,60
        FLT 127,0,0,0,0,8,0,20
        MIX 11,0,0,0,B_DRUM,7
        MOD 69,0,0,86,0,0
 INSTR NOISER                           ; noise riser
        OSC W_NON,F_BP,0,0,127,0,0,0,64
        ENV 0,0,40,0,127,40
        FLT 70,60,0,0,0,0,0,60
        MIX 15,0,0,20,B_MUS,7
        MOD 62,0,3,0,0,0
 INSTR SAWR                             ; tonal riser, glides for bars
        OSC W_SAW,F_LP|F_FAT,0,30,127,0,0,0,0
        ENV 0,0,60,0,127,40
        FLT 92,20,0,0,0,0,0,66
        MIX 36,0,20,24,B_MUS,7
        MOD 58,12,0,116,0,0
 INSTR REESE
        OSC W_SAW,F_LP|F_4P|F_FAT,0,22,20,0,0,0,0
        ENV 0,0,20,0,127,50
        FLT 62,40,0,0,0,8,0,24
        MIX 20,0,0,0,B_BASS,3
        MOD 88,0,10,52,0,0
 INSTR OBASS                            ; offbeat bass: filtered saw over a sine
        OSC W_SAW,F_LP|F_4P|F_LINK,0,7,0,0,0,0,0
        ENV 0,0,9,76,60,40
        FLT 58,40,34,58,0,6,8,26
        MIX 17,0,0,0,B_BASS,3
        NOMOD
 INSTR SUB
        OSC W_SIN,F_OFF|F_PRE,0,0,0,0,0,0,0
        ENV 0,0,9,80,100,42
        FLT 127,0,0,0,0,4,0,20
        MIX 17,0,0,0,B_BASS,8
        MOD 69,0,0,46,0,0
 INSTR ACID
        OSC W_SAW,F_LP,0,0,0,0,0,0,0
        ENV 0,0,0,78,40,40
        FLT 62,116,40,62,20,2,12,54
        MIX 20,-8,22,6,B_MUS,4
        MOD 69,0,0,48,0,0
 INSTR SCREECH                          ; pulse through a howling band pass, clipped twice
        OSC W_PUL,F_BP|F_LINK,0,8,50,70,0,0,0
        ENV 4,43,9,90,110,46
        FLT 85,92,16,72,40,30,20,68
        MIX 19,0,16,12,B_MUS,4
        MOD 62,10,9,50,0,0
 INSTR SCREECH2
        OSC W_SAW,F_HP|F_FAT,0,20,127,0,0,0,0
        ENV 4,43,9,90,110,46
        FLT 90,30,0,0,20,6,0,80
        MIX 23,0,16,16,B_MUS,8
        MOD 62,10,0,50,0,0
 INSTR STAB                             ; short distorted chord stab
        OSC W_SAW,F_LP|F_FAT|F_LINK,0,14,110,0,0,0,0
        ENV 0,0,0,68,0,52
        FLT 84,30,34,62,20,3,0,64
        MIX 14,0,14,16,B_MUS,4
        NOMOD
 INSTR STAB2
        OSC W_PUL,F_LP|F_FAT,-12,10,60,90,0,0,0
        ENV 0,0,0,66,0,52
        FLT 80,40,30,58,20,4,0,60
        MIX 19,0,8,10,B_MUS,8
        NOMOD
 INSTR LEAD                             ; supersaw, two octaves and a breath of noise
        OSC W_SAW,F_HP|F_FAT|F_LINK,0,17,120,0,0,0,0
        ENV 3,46,9,90,105,60
        FLT 66,10,0,0,30,3,0,68
        MIX 17,0,22,22,B_MUS,4
        MOD 69,5,0,40,0,0
 INSTR LEAD2
        OSC W_SAW,F_HP|F_FAT|F_LINK,12,21,127,0,0,0,10
        ENV 3,46,9,90,100,58
        FLT 80,10,0,0,30,0,0,80
        MIX 28,0,22,26,B_MUS,8
        MOD 68,6,0,40,0,0
 INSTR LEAD3
        OSC W_PUL,F_LP|F_4P,-12,6,30,110,0,0,0
        ENV 0,0,9,88,90,56
        FLT 88,10,20,70,30,2,0,60
        MIX 22,0,4,8,B_MUS,8
        MOD 69,4,0,40,0,0
 INSTR GATE                             ; trance gate chords
        OSC W_SAW,F_LP|F_FAT,0,15,127,0,0,0,0
        ENV 0,0,17,76,70,44
        FLT 98,10,14,64,20,0,0,66
        MIX 31,0,10,16,B_MUS,5
        NOMOD
 INSTR WARM                             ; main theme before the drop
        OSC W_SAW,F_LP|F_4P|F_FAT|F_LINK,0,10,90,0,0,0,0
        ENV 0,0,27,88,90,62
        FLT 86,20,18,70,40,0,0,62
        MIX 27,0,26,24,B_MUS,4
        MOD 69,5,0,44,0,0
 INSTR WARM2
        OSC W_PUL,F_LP,12,4,60,100,0,0,0
        ENV 0,0,20,84,60,60
        FLT 94,10,12,66,40,0,0,72
        MIX 36,0,30,24,B_MUS,8
        MOD 68,6,0,44,0,0
 INSTR TUBE                             ; tubular bell, two inharmonic FM pairs
        OSC W_SIN,F_OFF|F_LINK,0,3,90,56,2,13,0
        ENV 0,0,0,89,0,78
        FLT 127,0,0,84,0,0,0,50
        MIX 29,0,14,44,B_MUS,6
        NOMOD
 INSTR TUBE2
        OSC W_SIN,F_OFF,12,6,110,43,2,20,0
        ENV 0,0,0,82,0,76
        FLT 127,0,0,70,0,0,0,60
        MIX 35,0,14,44,B_MUS,8
        NOMOD
 INSTR BELL                             ; bright FM bell
        OSC W_SIN,F_OFF,0,5,110,56,0,22,0
        ENV 0,0,0,69,0,69
        FLT 127,0,0,64,0,0,0,64
        MIX 29,0,30,34,B_MUS,6
        NOMOD
 INSTR ORCH                             ; orchestral hit
        OSC W_SAW,F_LP|F_FAT|F_LINK,0,18,127,0,0,0,30
        ENV 2,50,0,76,0,66
        FLT 76,10,40,66,0,2,0,50
        MIX 16,0,0,40,B_DRUM,6
        NOMOD
 INSTR ORCH2
        OSC W_SAW,F_LP|F_FAT,-12,20,127,0,0,0,0
        ENV 2,50,0,78,0,66
        FLT 70,10,40,66,0,2,0,40
        MIX 17,0,0,40,B_DRUM,8
        NOMOD
 INSTR BRASS                            ; ominous low brass
        OSC W_SAW,F_LP|F_4P|F_FAT,0,12,70,0,0,0,3
        ENV -2,60,58,90,100,66
        FLT 58,30,26,82,30,10,6,30
        MIX 21,0,0,26,B_MUS,3
        MOD 72,3,2,54,0,0
 INSTR GROWL                            ; the beast itself
        OSC W_PUL,F_BP|F_FAT|F_LINK,0,30,60,60,0,0,30
        ENV -7,80,48,90,110,57
        FLT 70,90,20,80,0,24,16,34
        MIX 23,0,0,34,B_DRUM,3
        MOD 47,40,14,0,0,0
 INSTR GROWL2
        OSC W_SIN,F_LP|F_PRE,0,0,0,8,60,60,10
        ENV -7,80,46,92,110,57
        FLT 66,40,14,80,0,20,0,26
        MIX 22,0,0,20,B_DRUM,8
        MOD 46,30,10,0,0,0
 INSTR HEART
        OSC W_SIN,F_LP|F_PRE,0,0,0,0,0,0,0
        ENV 20,48,0,66,0,60
        FLT 66,0,10,40,0,6,0,24
        MIX 12,0,0,10,B_DRUM,0
        NOMOD
 INSTR LOWBELL
        OSC W_SIN,F_OFF|F_LINK,0,2,80,22,4,16,0
        ENV 0,0,0,92,0,74
        FLT 127,0,0,86,0,0,0,30
        MIX 20,0,0,50,B_MUS,6
        NOMOD
 INSTR LOWBELL2
        OSC W_SIN,F_OFF,12,3,100,43,0,26,0
        ENV 0,0,0,86,0,74
        FLT 127,0,0,80,0,0,0,40
        MIX 28,0,0,50,B_MUS,8
        NOMOD

; ---------------------------------------------------------------- harmony
%assign syn_cno 0
%macro CHORD 6                          ; name, bass, kick, three tones upwards
%1      equ syn_cno
  %assign syn_cno syn_cno+1
        db %2,%3,%4,%5,%6
%endmacro
syn_chords:
        CHORD cGm, nG1, nG1, nBb3, nD4, nG4
        CHORD cF,  nF1, nF1, nA3, nC4, nF4
        CHORD cEb, nEb1,nG1, nBb3, nEb4, nG4
        CHORD cD,  nD1, nA1, nA3, nD4, nFs4
        CHORD cDs, nD1, nA1, nA3, nD4, nG4
        CHORD cCm, nC2, nG1, nC4, nEb4, nG4
        CHORD cBb, nBb1,nF1, nBb3, nD4, nF4
        CHORD cGs, nG1, nG1, nBb3, nCs4, nG4    ; diminished, for the bad moments

%macro PROG 1-*                         ; one chord per bar
  %rep %0
        db %1, %1
    %rotate 1
  %endrep
%endmacro
syn_prog:
        PROG cBb,cBb,cF,cF,cBb,cBb,cEb,cGm      ; 0
        PROG cGm,cF,cEb,cD, cGm,cF,cEb          ; 8
        db cDs,cD
        PROG cGm,cF,cEb                         ; 16
        db cDs,cD
        PROG cGm,cF,cCm
        db cDs,cD
        PROG cGm,cF,cEb,cD, cEb,cBb,cCm         ; 24
        db cGm,cD
        PROG cGm,cGs,cGm,cGs, cCm,cGs,cD,cD     ; 32
        PROG cGm,cGm,cEb,cF, cGm,cGm,cCm,cD     ; 40
        PROG cGm,cGm,cEb,cF, cGm,cGm,cCm,cD     ; 48
        PROG cGm,cEb,cBb,cF, cEb,cBb,cCm,cD     ; 56
        db cGm,cGm, cEb,cBb, cEb,cBb, cD,cD     ; 64, two semitones up
        db cBb,cEb, cGm,cD, cBb,cEb, cCm,cD
        PROG cGm,cF,cEb                         ; 72
        db cDs,cD
        PROG cEb,cBb,cCm,cD
        db cGm,cGm, cGm,cCm, cGm,cD, cEb,cBb    ; 80
        db cEb,cF, cGm,cCm, cD,cD, cD,cD
        PROG cGm                                ; 88
        db cEb,cF
        PROG cGm
        db cCm,cD
        PROG cGm
        db cEb,cF
        PROG cEb,cD
        PROG cBb,cGm                            ; 96
        db cCm,cF, cBb,cF
        PROG cEb,cBb
        db cCm,cF, cF,cEb
        PROG cGm,cGm,cGm,cGs,cGm,cGm,cGm,cGm    ; 104
SYN_LIFT0 equ 64*2                              ; this stretch sounds two semitones up
SYN_LIFTN equ 8*2

; level in front of the limiter, one byte per four bars, 64 = the drops
syn_level: db 98,98, 52,36, 30,30, 32,32, 32,38, 42,41,39,37, 40,40,39,38, 34,38, 33,33, 36,36, 39,38, 40,52

; ---------------------------------------------------------------- patterns
syn_pats:
; the hook, 16th version: 3+3+2, the quick turn at the end of the bar
%define HOOK(a,b,c) L(2),a,L(1),b,a,L(2),c, L(2),a,L(1),b,a,L(2),c, L(1),a,b,a,c
p_hook1: db HOOK(nBb4,nA4,nG4), 0
p_hook: db RP(2),HOOK(nBb4,nA4,nG4),RE, HOOK(nD5,nC5,nBb4), HOOK(nA4,nG4,nFs4), 0
p_hookf: db RP(2),HOOK(nBb4,nA4,nG4),RE, HOOK(nD5,nC5,nBb4), HOOK(nA4,nG4,nF4), 0
; as Leontovych wrote it, quarter = 4 rows, two bars
p_carol: db RP(2),L(4),nBb4,L(2),nA4,nBb4,L(4),nG4,RE, L(2),nBb4,nA4,nBb4,nG4, 0
; the second subject, four bars
p_climb: db L(4),nG5,L(2),nG5,nG5,L(4),nF5,nEb5, nD5,L(2),nD5,nD5,L(4),nC5,nBb4
         db L(4),nC5,L(2),nC5,nC5,L(4),nD5,nC5, nBb4,L(2),nA4,nBb4,L(4),nG4,L(2),nFs4,nA4, 0
p_climb2: db L(4),nG5,L(2),nG5,nG5,L(4),nF5,nEb5, nD5,L(2),nD5,nD5,L(4),nC5,nBb4
         db L(4),nC5,L(2),nC5,nC5,L(4),nD5,nC5, L(2),nD4,nE4,nFs4,nG4,L(8),nA4, 0
; long descending line of the lower voices
p_desc: db L(16),nD5,nC5,nBb4,nA4, 0
; Silent Night, 6/8 with 12 rows per bar; the last notes go wrong and slow down
p_silent: db RP(2),L(6),nF5,L(2),nG5,L(4),nF5,L(12),nD5,RE
         db L(8),nC6,L(4),nC6,L(12),nA5, L(8),nBb5,L(4),nBb5,L(12),nF5
         db L(8),nG5,L(4),nG5,L(6),nBb5,TK(22),nA5,TK(24),nG5, TK(94),nE5, 0
p_silbass: db L(4), RP(4),nBb3,nD4,nF4,RE, RP(2),nA3,nC4,nEb4,RE, RP(2),nBb3,nD4,nF4,RE
         db RP(2),nBb3,nEb4,nG4,RE, L(8),nCs4, 0
p_sour:  db L(6),nF5,L(2),nGb5,L(4),nF5,L(12),nDb5, L(7),nF5,L(3),nGb5,L(5),nF5,L(17),nDb5
         db L(9),nC6,L(5),nC6,L(18),nAb5, L(32),RR,L(8),RR, 0
; God Rest Ye Merry: first line and refrain, four bars each
p_rest1: db L(4),nG4,nD5,nD5,nC5, nBb4,nA4,nG4,nF4, nG4,nA4,nBb4,nC5, L(8),nD5,L(4),nBb4,nC5, 0
p_rest2: db L(8),nD5,L(4),nEb5,nD5, nD5,nC5,nBb4,nA4, L(4),nD5,nEb5,nF5,nG5, L(4),nD5,nC5,nBb4,nA4, 0
p_rest1q: db L(2),nG4,nD5,nD5,nC5, nBb4,nA4,nG4,nF4, nG4,nA4,nBb4,nC5, L(6),nD5,L(2),nG4, 0
p_restl: db L(8),nG2,nD3,nD3,nC3, nBb2,nA2,nG2,nF2, nG2,nA2,nBb2,nC3, L(32),nD3, 0
; O Tannenbaum in B flat, one bar of the carol per bar
p_tanne: db L(3),nBb4,L(1),nBb4,L(8),nBb4,L(4),nC5, L(3),nD5,L(1),nD5,L(8),nD5,L(4),nD5
         db L(4),nC5,nD5,nEb5,nA4, L(6),nC5,nBb4,L(4),nF4
         db L(3),nBb4,L(1),nBb4,L(8),nBb4,L(4),nC5, L(3),nD5,L(1),nD5,L(8),nD5,L(4),nD5
         db L(4),nC5,nD5,nEb5,nA4, L(6),nC5,L(10),nBb4, 0
p_tanne2: db L(16),nD4, nF4, L(8),nG4,nC4, L(12),nD4,L(4),nF4        ; its second voice
         db L(16),nG4, nBb4, L(8),nG4,nF4, L(6),nF4,L(10),nG4, 0

; chords and accompaniment
p_whole: db L(16),CH, 0
p_gate:  db L(1),G(7),CH,CH,RR,CH, CH,RR,CH,CH, RR,CH,CH,RR, CH,CH,RR,CH, 0
p_arp:   db L(1),1,2,3,4,5,4,3,2, 1,2,3,5,4,3,2,3, 0
p_arp2:  db L(1),V(15),1,V(9),3,5,V(15),4,V(9),6,5,V(15),3,V(9),4, V(15),5,V(9),7,6,V(15),4,V(9),5,3,V(15),4,V(9),2, 0
p_chip:  db L(3),CH,CH,L(2),CH,L(4),CH,CH, 0
p_trip:  db V(15),TK(13),1,V(11),TK(13),2,TK(14),3,V(15),TK(13),4,V(11),TK(13),3,TK(14),2, 0

; bass
p_bass8: db L(2),RR,BS, 0
p_bassr: db G(8),L(1),RR,BS,BS,BS, 0
p_bassl: db L(16),BS, 0
p_bassh: db L(6),BS,L(2),BS,L(6),BS,L(1),BS,BS, 0
p_acid:  db L(1),G(7),V(15),nG2,V(9),nG2,G(0),nG3,SL,nG2, G(7),V(15),nBb2,V(9),nG2,V(15),nF3,V(9),nG2
         db G(0),V(15),nD3,SL,nEb3,G(7),V(9),nG2,V(15),nG3, V(9),nG2,G(0),V(15),nCs3,SL,nD3,TI, 0
p_acid2: db L(1),G(6),V(15),nG2,nG3,V(9),nG2,V(15),nAb3, V(9),nG2,V(15),nG3,G(0),nF3,SL,nG3
         db G(6),V(9),nG2,V(15),nD3,V(9),nG2,G(0),V(15),nBb3,SL,nA3,SL,nAb3,SL,nG3,TI, 0

; screech answers
p_scr:   db L(2),nG4,L(1),RR,nG4,SL,L(3),nBb4,L(1),nA4, L(2),nG4,L(1),RR,nF4,L(2),nG4,SL,nD5
         db L(2),nBb4,L(1),RR,nA4,L(4),nG4,L(3),nF4,L(3),nFs4,SL,L(2),nG4, 0
p_scr2:  db L(3),nG4,nBb4,L(2),nA4,L(4),nG4,SL,L(4),nG5
         db L(3),nF5,nD5,L(2),nEb5,L(3),nD5,nC5,L(2),nA4, 0

; drums
p_k4:    db L(4),KB, 0
p_khalf: db L(10),KB,L(6),KB, 0
p_kroll: db L(4),KB,KB,KB,L(2),KB,KB, 0                 ; end of a phrase
p_kfill: db L(4),KB,KB,L(2),KB,KB,L(1),KB,KB,KB,KB, 0
p_khard: db L(4),KB,KB,L(3),KB,L(3),KB,L(2),KB, 0       ; drop 2
p_ktrip: db L(4),KB,KB,TK(13),KB,KB,TK(14),KB,TK(13),KB,KB,TK(14),KB, 0
p_kstop: db L(4),KB,KB,L(8),RR, 0
p_sn2:   db L(8),RR,nG3, 0                              ; half time back beat
p_sn4:   db L(4),RR,nG3, 0
p_off:   db L(2),RR,nG5, 0
p_h16:   db L(1),V(13),nG5,V(6),nG5,V(9),nG5,V(6),nG5, 0
p_shake: db L(2),V(15),nG5,L(1),V(8),nG5,V(11),nG5, 0
p_break: db L(4),RR,L(3),V(15),nG3,L(2),V(6),nG3,L(3),nG3,L(2),V(15),nG3,L(1),V(8),nG3,V(11),nG3, 0
p_kbrk:  db L(2),KB,L(8),KB,L(1),KB,L(5),KB, 0
p_ghost: db L(3),RR,L(1),V(6),nG3,L(3),RR,L(3),V(5),nG3,L(2),RR,L(2),V(6),nG3,L(1),nG3,V(8),nG3, 0
p_toms:  db L(3),V(15),nD3,nD3,L(2),nC3,L(3),nBb2,nBb2,L(2),nG2, 0
p_tomf:  db L(2),RR,L(1),V(12),nG3,nG3,L(2),V(15),nD3,L(1),nD3,nD3,L(2),nBb2,L(1),nBb2,nBb2,L(2),nG2,nG2, 0
; roll, speeds up over four bars
p_roll:  db V(6),RP(4),L(4),nG3,RE, V(8),RP(8),L(2),nG3,RE, V(10),RP(15),L(1),nG3,RE,nG3, V(14),RP(15),TK(5),nG3,RE,nG3, L(8),RR, 0
p_roll1: db V(7),L(2),nG3,nG3,V(9),L(1),nG3,nG3,nG3,nG3,V(12),RP(8),TK(5),nG3,RE,V(15),L(4),nG3, 0
p_heart: db L(3),V(15),nG1,L(13),V(10),nG1, 0

; one shots
p_g0:    db L(32),nG1, 0
p_g2:    db L(32),nG2, 0
p_beast: db L(4),nG1,L(28),RR, 0
p_beast4: db L(28),RR,RR,L(4),RR,nG1, 0
p_noise: db L(32),nG4,TI,TI,TI, 0
p_drone: db L(32),nG1,TI,TI,TI, 0
p_hit:   db L(32),CH, 0
p_drop:  db L(1),nG3,SL,L(31),nC1, 0
p_rise:  db L(1),nG3,SL,L(32),nG5,TI,TI,L(31),TI, 0
p_bell:  db L(32),nG3,TI,TI,TI, 0
p_bells: db L(16),nG4,nF4,nEb4,nD4, 0
p_chain: db L(3),V(15),nG4,L(5),V(9),nD4,L(2),V(12),nBb4,L(6),V(7),nG4, 0
p_chain2: db L(1),V(15),nG4,V(7),nG5,RR,V(11),nD4,RR,V(7),nBb4,V(13),nG4,RR, 0

; ---------------------------------------------------------------- arrangement
; CLIP bar, bars, instrument, pattern, [transpose, volume start<<4|end, sweep start, sweep end]
; HCLIP is the same with half bars
%macro CLIP 4-8 0,0AAh,0,0
        db (%1)*2,(%2)*2,I_%3,%5,%6,%7,%8
        dw %4-syn_pats
%endmacro
%macro HCLIP 4-8 0,0AAh,0,0
        db %1,%2,I_%3,%5,%6,%7,%8
        dw %4-syn_pats
%endmacro
syn_clips:
; 0 the music box on the table
        CLIP 0,8,MBOX,p_silent
        CLIP 0,8,MBOX,p_silbass,0,55h
        CLIP 0,12,ROOM,p_noise,0,0A4h
        CLIP 0,12,CRACK,p_noise,0,0A5h
        CLIP 5,3,DRONE,p_drone,0,1Ah,-6,6
        CLIP 7,1,NOISER,p_noise,0,05h,-10,20
; 8 into the night
        CLIP 8,8,PAD,p_whole,0,7Ah,-20,0
        CLIP 8,4,PLUCK,p_carol,0,8Ah,-14,0
        CLIP 12,4,PLUCK,p_hook,0,9Ah,-4,8
        CLIP 8,8,SUB,p_bassl,0,6Ah
        CLIP 8,8,SLEIGH,p_shake,0,5Ah
        CLIP 10,2,TOM,p_toms,0,46h
        CLIP 12,3,TOM,p_toms,0,79h
        CLIP 12,4,KSOFT,p_khalf,0,7Ah
        CLIP 12,4,CHIP,p_chip,0,4Ah
        CLIP 14,2,HAT,p_h16,0,3Ah
        CLIP 14,2,NOISER,p_noise,0,18h,-10,34
        CLIP 15,1,SNARE,p_roll1,0,69h
        CLIP 8,2,TUBE,p_bell,0,88h
; 16 title
        CLIP 16,2,IMPACT,p_g0
        CLIP 16,2,ORCH,p_hit
        CLIP 16,2,CRASH,p_g2
        CLIP 16,8,TUBE,p_bells,0,0AAh
        CLIP 16,8,CHOIR,p_whole,0,0A9h
        CLIP 16,8,PLUCK,p_hook,0,9Ah,0,14
        CLIP 16,8,REESE,p_bassh,0,8Ah,-6,10
        CLIP 16,8,SUB,p_bassh,0,99h
        CLIP 16,7,KSOFT,p_khalf,0,0BBh
        CLIP 16,7,SNARE,p_sn2,0,0AAh
        CLIP 16,3,TOM,p_ghost
        CLIP 20,3,TOM,p_toms,0,88h
        CLIP 19,1,TOM,p_tomf
        CLIP 16,8,HAT,p_h16,0,8Ah
        CLIP 16,8,SLEIGH,p_shake,0,88h
        CLIP 20,4,CHIP,p_chip,0,8Ah
        CLIP 20,4,CHIPL,p_desc,12,77h
        CLIP 16,2,SUBDROP,p_drop
        CLIP 20,4,STAB,p_hook,0,46h,-20,0
        CLIP 23,1,SNARE,p_roll1
        CLIP 23,1,KSOFT,p_k4
        CLIP 22,2,NOISER,p_noise,0,28h,-6,34
; 24 the village: main theme
        CLIP 24,2,CRASH,p_g2
        CLIP 24,4,WARM,p_carol
        CLIP 28,4,WARM,p_climb
        CLIP 28,4,BELL,p_climb,0,77h
        CLIP 24,4,BELL,p_desc,0,66h
        CLIP 24,8,PAD,p_whole,0,0AAh,4,8
        CLIP 24,8,PLUCK,p_arp,0,77h,0,8
        CLIP 24,7,KMED,p_k4
        CLIP 31,1,KMED,p_kroll
        CLIP 24,8,OBASS,p_bass8
        CLIP 24,8,CLAP,p_sn4,0,88h
        CLIP 24,8,OHAT,p_off
        CLIP 24,8,HAT,p_h16,0,77h
        CLIP 24,8,SLEIGH,p_shake,0,77h
        CLIP 28,4,CHIP,p_chip,0,77h
        CLIP 31,1,TOM,p_tomf,0,99h
; 32 it turns
        CLIP 32,2,IMPACT,p_g0
        CLIP 32,2,CRASH,p_g2,0,88h
        CLIP 32,4,GROWL,p_g0,0,55h
        CLIP 32,2,KMED,p_k4,0,0A9h
        CLIP 34,2,KMED,p_kbrk
        CLIP 32,4,REESE,p_bassl,0,0AAh,-8,12
        CLIP 32,4,SUB,p_bassl
        CLIP 32,4,SNARE,p_break,0,77h
        CLIP 32,4,HAT,p_h16,0,88h
        HCLIP 64,15,PLUCK,p_hook1,0,8Ah,-10,22
        HCLIP 64,15,ACID,p_acid,0,3Bh,-24,16
        CLIP 32,6,CHOIR,p_whole,0,79h
        CLIP 36,3,CHIP,p_chip,0,5Ah
        CLIP 36,4,SNARE,p_roll,0,6Ah
        HCLIP 72,7,NOISER,p_noise,0,1Ch,-10,44
        HCLIP 72,7,SAWR,p_rise,0,3Ch,-10,16
        CLIP 36,3,KMED,p_k4,0,86h
        HCLIP 78,1,KMED,p_kfill
        HCLIP 79,1,GROWL,p_beast,0,0AAh
; 40 DROP 1
        CLIP 40,2,IMPACT,p_g0,0,44h
        CLIP 40,2,CRASH,p_g2
        CLIP 48,2,CRASH,p_g2
        CLIP 40,3,KHARD,p_k4
        CLIP 43,1,KHARD,p_kroll
        CLIP 44,3,KHARD,p_k4
        CLIP 47,1,KHARD,p_kfill
        CLIP 48,3,KHARD,p_k4
        CLIP 51,1,KHARD,p_kroll
        CLIP 52,3,KHARD,p_k4
        CLIP 55,1,KHARD,p_kstop
        CLIP 40,15,OBASS,p_bass8,0,0AAh,0,8
        CLIP 40,15,CLAP,p_sn4,0,99h
        CLIP 40,15,OHAT,p_off
        CLIP 44,11,HAT,p_h16,0,99h
        CLIP 40,4,STAB,p_hookf,0,0AAh,0,6
        CLIP 44,4,STAB,p_hook,0,0AAh,4,12
        CLIP 48,4,STAB,p_hookf,12,99h,0,6
        CLIP 52,3,STAB,p_hook,12,99h,2,8
        CLIP 40,8,GROWL,p_beast4,0,66h
        CLIP 44,4,ACID,p_acid,0,9Bh,-10,14
        CLIP 48,4,SCREECH,p_scr,0,0AAh,-4,8
        CLIP 52,3,SCREECH,p_scr2,0,0AAh,0,10
        CLIP 52,3,ACID,p_acid2,0,0AAh,0,18
        CLIP 52,3,CHIP,p_chip,0,88h
        CLIP 47,1,TOM,p_tomf
        CLIP 55,1,TOM,p_tomf
        CLIP 55,1,SNARE,p_roll1
        CLIP 54,2,NOISER,p_noise,0,29h,-6,36
        CLIP 40,1,ORCH,p_hit
        CLIP 48,1,ORCH,p_hit
; 56 euphoria
        CLIP 56,2,CRASH,p_g2
        CLIP 64,2,CRASH,p_g2
        CLIP 56,2,IMPACT,p_g0,0,44h
        CLIP 56,4,LEAD,p_carol,12
        CLIP 60,4,LEAD,p_climb2
        CLIP 64,4,LEAD,p_rest1
        CLIP 68,4,LEAD,p_rest2
        CLIP 56,8,BELL,p_desc,12,77h
        CLIP 64,8,BELL,p_arp2,12,77h
        CLIP 56,16,GATE,p_gate,0,0AAh,0,8
        CLIP 56,16,PAD,p_whole,0,88h,8,14
        CLIP 56,4,PLUCK,p_hookf,12,88h,4,8
        CLIP 60,12,PLUCK,p_hook,12,88h,6,14
        CLIP 68,4,CHIPL,p_rest2,12,88h
        CLIP 56,16,CHIP,p_chip,0,77h
        CLIP 56,15,OBASS,p_bassr
        CLIP 56,16,CLAP,p_sn4
        CLIP 56,16,OHAT,p_off
        CLIP 56,16,HAT,p_h16,0,99h
        CLIP 56,16,SLEIGH,p_shake,0,99h
        CLIP 56,7,KMED,p_k4,0,0BBh
        CLIP 63,1,KMED,p_kfill,0,0BBh
        CLIP 64,7,KMED,p_k4,0,0BBh
        CLIP 71,1,KMED,p_kfill,0,0BBh
        CLIP 63,1,SNARE,p_roll1
        CLIP 71,1,TOM,p_tomf
        CLIP 62,2,NOISER,p_noise,0,28h,-6,34
; 72 the ice
        CLIP 72,2,IMPACT,p_g0
        CLIP 72,2,SUBDROP,p_drop
        CLIP 72,2,CRASH,p_g2
        CLIP 72,8,CHOIR,p_whole,0,0AAh
        CLIP 72,8,TUBE,p_bells,0,0AAh
        CLIP 72,4,BELL,p_carol,12,99h
        CLIP 76,4,MBOX,p_climb,0,0EEh
        CLIP 74,6,PLUCK,p_arp,0,27h,-20,4
        CLIP 72,8,SUB,p_bassl,0,88h
        CLIP 72,8,HEART,p_heart
        CLIP 72,8,SLEIGH,p_shake,0,44h
        CLIP 78,2,NOISER,p_noise,0,06h,-20,10
; 80 the beast wakes up
        CLIP 80,2,IMPACT,p_g0
        CLIP 80,8,BRASS,p_restl,0,8Bh,0,16
        CLIP 80,6,BRASS,p_restl,-12,88h
        CLIP 80,7,GROWL,p_g0,0,48h
        CLIP 80,4,HEART,p_heart
        CLIP 80,4,CHAIN,p_chain
        CLIP 84,3,CHAIN,p_chain2
        CLIP 80,4,TOM,p_toms,-5,79h
        CLIP 84,3,TOM,p_toms,0,9Ah
        CLIP 84,2,KSOFT,p_k4
        CLIP 86,1,KSOFT,p_kfill
        HCLIP 168,7,PLUCK,p_hook1,0,4Ah,-20,20
        CLIP 84,4,SNARE,p_roll,0,6Ah
        HCLIP 168,7,NOISER,p_noise,0,1Ch,-10,44
        HCLIP 168,7,SAWR,p_rise,0,3Ch,-10,16
        CLIP 82,5,CHOIR,p_whole,0,49h
        HCLIP 175,1,GROWL,p_beast,0,0CCh
; 88 DROP 2
        CLIP 88,2,IMPACT,p_g0,0,44h
        CLIP 88,2,CRASH,p_g2
        CLIP 92,2,CRASH,p_g2
        CLIP 88,1,ORCH,p_hit
        CLIP 88,3,KHARD,p_khard,0,0BBh
        CLIP 91,1,KHARD,p_ktrip,0,0BBh
        CLIP 92,3,KHARD,p_khard,0,0BBh
        CLIP 95,1,KHARD,p_kfill,0,0BBh
        CLIP 88,8,SCREECH,p_rest1q,0,0AAh,0,10
        CLIP 88,8,LEAD,p_rest1q,12,77h
        CLIP 88,8,STAB,p_hook,0,99h,4,14
        CLIP 92,4,ACID,p_acid2,0,0BBh,4,22
        CLIP 88,8,OBASS,p_bassr,0,0AAh,6,14
        CLIP 88,8,CLAP,p_sn4
        CLIP 88,8,HAT,p_h16,0,0AAh
        CLIP 88,8,OHAT,p_off
        CLIP 91,1,CHIPL,p_trip,24
        CLIP 95,1,CHIPL,p_trip,24
        CLIP 94,2,NOISER,p_noise,0,28h,-6,36
        CLIP 95,1,SNARE,p_roll1
; 96 the tree
        CLIP 96,2,CRASH,p_g2
        CLIP 100,2,CRASH,p_g2
        CLIP 96,2,IMPACT,p_g0,0,44h
        CLIP 96,1,ORCH,p_hit
        CLIP 96,8,LEAD,p_tanne,0,0AAh
        CLIP 96,8,LEAD,p_tanne2,0,77h
        CLIP 96,8,TUBE,p_tanne,0,88h
        CLIP 96,8,PLUCK,p_hookf,12,99h,4,16
        CLIP 96,8,GATE,p_gate,0,0AAh,4,12
        CLIP 96,8,CHOIR,p_whole,0,99h
        CLIP 96,8,BELL,p_arp2,12,88h
        CLIP 100,4,CHIP,p_chip,0,88h
        CLIP 96,8,OBASS,p_bassr
        CLIP 96,8,CLAP,p_sn4
        CLIP 96,8,OHAT,p_off
        CLIP 96,8,HAT,p_h16
        CLIP 96,8,SLEIGH,p_shake,0,0AAh
        CLIP 96,7,KHARD,p_k4,0,0AAh
        CLIP 103,1,KHARD,p_kfill,0,0AAh
; 104 it is not over
        CLIP 104,2,IMPACT,p_g0
        CLIP 104,2,SUBDROP,p_drop,0,88h
        CLIP 104,2,CRASH,p_g2,0,88h
        CLIP 104,5,DRONE,p_drone,0,0A2h,4,-10
        CLIP 104,6,MBOX,p_sour,0,0A8h
        CLIP 104,7,ROOM,p_noise,0,0A2h
        CLIP 104,7,CRACK,p_noise,0,0A4h
        CLIP 106,2,HEART,p_heart,0,95h
        HCLIP 217,5,LOWBELL,p_bell,-12,0BBh
        HCLIP 217,2,GROWL,p_g0,0,88h
syn_clips_end:
SYN_CLIPS equ (syn_clips_end-syn_clips)/CP.size
SYN_INSTRUMENTS equ syn_ino
