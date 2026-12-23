; timeline.asm - shot list (one include per section) and text cues

        align 16, db 0
shots:
%include "shots/01_globe.inc"           ; bars   0..8    ( 32 beats) music box
%include "shots/02_alps.inc"            ; bars   8..24   ( 64 beats) journey, beat builds up
%include "shots/03_village.inc"         ; bars  24..40   ( 64 beats) theme, riser from bar 32
%include "shots/04_forge.inc"           ; bars  40..56   ( 64 beats) DROP 1
%include "shots/05_baubles.inc"         ; bars  56..72   ( 64 beats) DROP 1b, lead
%include "shots/06_ice.inc"             ; bars  72..80   ( 32 beats) breakdown
%include "shots/07_krampus.inc"         ; bars  80..96   ( 64 beats) build, DROP 2 at bar 88
%include "shots/08_tree.inc"            ; bars  96..104  ( 32 beats) DROP 2b, finale
%include "shots/09_outro.inc"           ; bars 104..112  ( 32 beats) outro, globe again
shots_end:

; ---------------------------------------------------------------- text
; cue: start beat, length in beats, first row, row count, x, y, size, style
; x,y: centre in screen units (y -1..1, x -2.39..2.39), size = row height in the same units
; style 0 = soft fade, 1 = hard glitch, 2 = frost
%macro CUE 8
        dd %1, %2, __float32__(%3), __float32__(%4), %5, %6, %7, %8
%endmacro
cues:
        CUE   8.0,  7.0, 0.0, 1.0,  0.0, -0.62, 0.30, 0.0
        CUE  16.0,  8.0, 1.0, 2.0,  0.0, -0.62, 0.26, 0.0
        CUE  64.0, 12.0, 3.0, 1.0,  0.0, -0.06, 1.25, 2.0
        CUE 352.0,  4.0, 3.0, 1.0,  0.0,  0.10, 1.40, 1.0
        CUE 417.0,  7.0, 4.0, 3.0, -1.20,  0.35, 0.22, 0.0
        CUE 428.0,  8.0, 7.0, 5.0, -1.10,  0.12, 0.23, 0.0
        CUE 437.0,  8.0, 12.0, 2.0, 0.75,  0.12, 0.34, 0.0
cues_end:

; rows of the text atlas: font id, string. 16 rows max.
texts:
        db 1, "MKRWW", 0
        db 1, "zeigt eine Weihnachtsgeschichte", 0
        db 1, "in 65536 Bytes", 0
        db 0, "KKRAMPUS", 0
        db 1, "Code, Klang und Bild", 0
        db 1, "x64 Assembler und GLSL", 0
        db 1, "MKRWW 2026", 0
        db 1, "Gr", 252, 223, "e an", 0
        db 1, "Farbrausch  Conspiracy", 0
        db 1, "Fairlight  Haujobb", 0
        db 1, "Speckdrumm  Mercury  Still", 0
        db 1, "und alle von der Evoke", 0
        db 1, "Frohe Weihnachten", 0
        db 1, "bleibt brav", 0
        db 0FFh
