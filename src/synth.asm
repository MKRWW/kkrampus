; synth.asm - software synthesiser, renders the whole track into audio_buf
;
; The song is a list of clips (song.inc): instrument + pattern + place in time.
; Every 10 ms tick the sequencer runs over all clips and starts voices. A voice is
; oscillator bank -> drive -> state variable filter -> drive -> low cut -> envelope
; and runs at 88.2 kHz into five stereo buses. The buses are brought down to 44.1 kHz
; with a half band filter, then ducking, delay, reverb and the master chain follow.
;
; Register use while rendering: r15d tick, r14 clip, rbp clip state, rbx voice, rsi instrument.

SYN_VOICES      equ 96
SYN_CTL         equ 21                  ; control blocks per tick
SYN_CN          equ 42                  ; oversampled frames per control block
SYN_HIST        equ 32                  ; filter history in front of a bus
SYN_BUSB        equ (SYN_HIST+2*TICK_SAMPLES)*8
SYN_RING        equ 16384               ; frames per effect ring buffer
%define DUCK_BASS   0.97
%define DUCK_MUS    0.6
%define HIGH_SHELF  0.45
%define LIMIT_AT    1.2

B_DRUM equ 0                            ; not ducked
B_BASS equ 1                            ; gone while the kick sounds
B_MUS  equ 2                            ; pumps
B_DLY  equ 3
B_REV  equ 4

W_SAW equ 0
W_PUL equ 1
W_SIN equ 2
W_NON equ 3                             ; noise only

F_LP   equ 0                            ; filter output
F_BP   equ 1
F_HP   equ 2
F_OFF  equ 3
F_PRE  equ 4                            ; envelope in front of the drive
F_LINK equ 8                            ; the next instrument sounds together with this one
F_FAT  equ 16                           ; eight instead of four oscillators
F_DUST equ 32                           ; noise becomes sparse clicks
F_4P   equ 64                           ; 24 dB per octave

struc IN                                ; instrument, bytes
.wave   resb 1
.flag   resb 1
.tune   resb 1          ; semitones
.det    resb 1          ; detune in cents
.wid    resb 1          ; stereo width, 127 = full
.rat    resb 1          ; FM ratio *16, pulse width *256
.idx    resb 1          ; FM index *64/2pi
.idxe   resb 1          ; ... added by the filter envelope
.nse    resb 1          ; noise level
.pa     resb 1          ; pitch envelope, semitones
.pd     resb 1          ; decay of it. all times: 0.476 ms * 2^(n/8)
.a      resb 1
.d      resb 1
.s      resb 1
.r      resb 1
.cut    resb 1          ; cutoff as a note number
.res    resb 1
.fa     resb 1          ; filter envelope, semitones
.fd     resb 1
.key    resb 1          ; key tracking, 64 = full
.drv    resb 1          ; gain *4 in front of the shaper, 0 = off
.post   resb 1          ; same behind the filter
.low    resb 1          ; low cut as a note number
.vol    resb 1          ; attenuation, 8 steps = 6 dB, 8 = unity
.pan    resb 1
.dly    resb 1
.rev    resb 1
.bus    resb 1
.log    resb 1          ; envelope the picture sees, 8 = none
.lr     resb 1          ; LFO period, same scale as the times
.lp     resb 1          ; LFO to pitch, 1/32 semitones
.lc     resb 1          ; LFO to cutoff, semitones
.gld    resb 1          ; glide time
.arp    resb 1          ; ticks per arpeggio step, chords only
.flam   resb 1          ; extra attacks, one per tick
.size:
endstruc

struc VO
.ph     resd 8          ; oscillator phases
.mul    resd 8          ; frequency factors
.mph    resd 4          ; modulator phases
.s1     resd 4          ; filter states
.s2     resd 4
.s3     resd 8          ; low cut, two one-pole stages
.hp     resd 4          ; low cut coefficient
.on     resd 1          ; 0 free, 1 attack, 2 decay, 3 release
.inst   resd 1
.clip   resd 1
.gate   resd 1          ; ticks until release, 0 = when the note ends
.age    resd 1          ; ticks
.flam   resd 1
.arp    resd 1          ; three semitone offsets
.amp    resd 1
.ramp   resd 1          ; amplitude at the end of the last block
.fenv   resd 1
.penv   resd 1
.note   resd 1
.tgt    resd 1
.gli    resd 1
.lfo    resd 1
.vel    resd 1
        alignb 16
.size:
endstruc

struc CT                                ; clip state
.ptr    resd 1
.wait   resd 1
.len    resd 1
.vel    resd 1
.gate   resd 1
.lptr   resd 1
.lcnt   resd 1
.slide  resd 1
.vol    resd 1
.swp    resd 1
.pad    resd 2
.size:
endstruc

struc CP                                ; clip, bytes
.start  resb 1          ; half bars
.len    resb 1
.inst   resb 1
.tr     resb 1          ; transpose
.vol    resb 1          ; start and end, 0..15 each, 10 = 0 dB
.sw0    resb 1          ; filter sweep, semitones
.sw1    resb 1
.pat    resw 1
.size:
endstruc

section .data
        align 16, db 0
%macro SPLAT 2
%1:     dd %2,%2,%2,%2
%endmacro
        SPLAT syn_one, 1.0
        SPLAT syn_abs, 7FFFFFFFh
        SPLAT syn_8, 8.0
        SPLAT syn_16, 16.0
        SPLAT syn_sa, 0.775
        SPLAT syn_sb, 0.225
        SPLAT syn_3, 3.0
        SPLAT syn_m3, -3.0
        SPLAT syn_9, 9.0
        SPLAT syn_27, 27.0
        SPLAT syn_rn, 4.656613e-10
        SPLAT syn_dust, 0.99965
        SPLAT syn_quart, 0.25
        SPLAT syn_bias, 0.35
        SPLAT syn_2p32, 4294967296.0
        SPLAT syn_damp, 0.42
syn_rng: dd 12345679h, 0A3C59AC3h, 7F4A7C15h, 1B873593h
syn_taps: dd 0.3156,-0.098157,0.051013,-0.028959,0.016052,-0.008019,0.003195,-0.000716
syn_poly: dd 0.00133336,0.00961813,0.0555041,0.2402265,0.6931472,1.0
syn_det: db -100,82,100,-82,-33,18,33,-18
syn_mode: dd 0.0,0.0,1.0, 0.0,1.0,0.0, 1.0,-1.0,-1.0, 1.0,0.0,0.0
syn_ap:  dw 142,379,577,1021            ; diffusers
syn_fdn: dw 1433,1601,1867,2053,2251,2399,2617,2797
        ; decay per tick of the logged envelopes: kick snare hat bass lead pad bell riser
syn_ldec: dd 0.90,0.88,0.78,0.86,0.88,0.95,0.93,0.93
%include "song.inc"

section .bss
        alignb 16
syn_vo:   resb VO.size*SYN_VOICES
syn_cs:   resb CT.size*SYN_CLIPS
syn_bus:  resb SYN_BUSB*5
syn_lo:   resd 2*(TICK_SAMPLES+1)*5     ; buses at 44.1 kHz
syn_tmp:  resd 2*SYN_CN
syn_rate: resd 256
syn_g8:   resd 8                        ; loop gains of the reverb lines
syn_dst:  resd 8                        ; damping states
syn_x8:   resd 8
syn_width: resd 4
syn_width2: resd 4
syn_gdry: resd 4
syn_gdly: resd 4
syn_grev: resd 4
syn_gdrv: resd 4
syn_gpost: resd 4
syn_pw:   resd 4
syn_idx:  resd 4
syn_rat:  resd 4
syn_nse:  resd 4
syn_dlp:  resd 4                        ; delay loop filters
syn_dhp:  resd 4
syn_rhp:  resd 4
syn_shl:  resd 4
syn_trim: resd 4                        ; level of the section, before the limiter
syn_trs:  resd 1
syn_slp:  resd 1
syn_duck: resd 1                        ; 1 at the kick, falls to 0
syn_dsm:  resd 1
syn_env:  resd 1                        ; limiter
syn_gs:   resd 1
syn_pos:  resd 1
syn_log:  resd 12
syn_arpn: resd 1
syn_lift: resd 1
syn_rings: resd 2*SYN_RING*(5+4+1+1)    ; 5 diffusers, 8 mono reverb lines, delay, look-ahead
%ifdef DEV
syn_evn:  resd 1
syn_vcnt: resd 1
syn_stolen: resd 1
syn_vlast: resd 1
syn_vpk:  resb 112
syn_mg:   resd 1
syn_evs:  resd 4*65536
%endif

section .text

; xmm0 = 2^xmm0, clobbers xmm1-xmm2
syn_exp2:
        cvtps2dq xmm1, xmm0
        cvtdq2ps xmm2, xmm1
        subss   xmm0, xmm2
        movss   xmm2, [syn_poly]
%assign syn_i 4
%rep 5
        mulss   xmm2, xmm0
        addss   xmm2, [syn_poly+syn_i]
%assign syn_i syn_i+4
%endrep
        pslld   xmm1, 23
        paddd   xmm2, xmm1
        movaps  xmm0, xmm2
        ret

; xmm0 = frequency as a note number -> xmm0 = cycles per oversampled frame
syn_freq:
        LF      xmm1, 0.083333333
        mulss   xmm0, xmm1
        LF      xmm1, -13.39713132
        addss   xmm0, xmm1
        jmp     syn_exp2

; filter coefficients. xmm0 = cutoff note, xmm7 = k = 1/Q -> xmm8, xmm9, xmm10 = a1, a2, a3
syn_coef:
        LF      xmm1, 135.0
        minss   xmm0, xmm1
        call    syn_freq
        LF      xmm1, 3.14159265
        mulss   xmm0, xmm1
        movaps  xmm1, xmm0              ; tan x = x (1 + x2/3 + 2 x4/15)
        mulss   xmm1, xmm1
        LF      xmm2, 0.13333
        mulss   xmm2, xmm1
        LF      xmm3, 0.33333
        addss   xmm2, xmm3
        mulss   xmm2, xmm1
        addss   xmm2, [syn_one]
        mulss   xmm0, xmm2              ; g
        movaps  xmm1, xmm0
        addss   xmm1, xmm7
        mulss   xmm1, xmm0
        addss   xmm1, [syn_one]
        movss   xmm8, [syn_one]
        divss   xmm8, xmm1
        movaps  xmm9, xmm8
        mulss   xmm9, xmm0
        movaps  xmm10, xmm9
        mulss   xmm10, xmm0
        shufps  xmm8, xmm8, 0
        shufps  xmm9, xmm9, 0
        shufps  xmm10, xmm10, 0
        ret

%macro SPL 2                            ; splat constant %2 into %1 (clobbers eax)
        LF      %1, %2
        shufps  %1, %1, 0
%endmacro

; xmm4 = four random numbers -1..1
%macro SYNRND 0
        movdqa  xmm4, [syn_rng]
        movdqa  xmm3, xmm4
        pslld   xmm3, 13
        pxor    xmm4, xmm3
        movdqa  xmm3, xmm4
        psrld   xmm3, 17
        pxor    xmm4, xmm3
        movdqa  xmm3, xmm4
        pslld   xmm3, 5
        pxor    xmm4, xmm3
        movdqa  [syn_rng], xmm4
        cvtdq2ps xmm4, xmm4
        mulps   xmm4, [syn_rn]
%endmacro

; soft clipper on %1: x (27+x2) / (27+9x2), clobbers %2, %3
%macro SHAPE 3
        minps   %1, [syn_3]
        maxps   %1, [syn_m3]
        movaps  %2, %1
        mulps   %2, %2
        movaps  %3, %2
        mulps   %3, [syn_9]
        addps   %2, [syn_27]
        addps   %3, [syn_27]
        mulps   %1, %2
        divps   %1, %3
%endmacro

; %1 = sin(2 pi %1), clobbers %2
%macro SINE 2
        roundps %2, %1, 0
        subps   %1, %2
        movaps  %2, %1
        andps   %2, [syn_abs]
        mulps   %2, [syn_16]
        subps   %2, [syn_8]
        mulps   %1, %2                  ; minus parabola
        movaps  %2, %1
        andps   %2, [syn_abs]
        mulps   %2, [syn_sb]
        addps   %2, [syn_sa]
        mulps   %1, %2
%endmacro

; %1 = integer phase -> band limited saw: ramp plus a polynomial on both sides of the step.
; xmm5 = 1/(2 increment), xmm14 = 1 - xmm5, xmm15 = 2^-31, xmm6 = 0, clobbers xmm2 xmm3
%macro PSAW 1
        cvtdq2ps %1, %1
        mulps   %1, xmm15
        movaps  xmm2, %1
        mulps   xmm2, xmm5
        movaps  xmm3, xmm14
        subps   xmm3, xmm2
        maxps   xmm3, xmm6
        mulps   xmm3, xmm3              ; just after the step
        addps   xmm2, xmm14
        maxps   xmm2, xmm6
        mulps   xmm2, xmm2              ; just before it
        addps   %1, xmm3
        subps   %1, xmm2
%endmacro

; state variable filter, states at [rbx+%1]. in xmm0, out xmm1 = band, xmm2 = low
%macro SVF 4
        movq    xmm3, [rbx+%1]
        movq    xmm4, [rbx+%1+8]
        movaps  xmm5, xmm0
        subps   xmm5, xmm4
        movaps  xmm1, xmm3
        mulps   xmm1, %2
        movaps  xmm2, xmm5
        mulps   xmm2, %3
        addps   xmm1, xmm2
        movaps  xmm2, xmm3
        mulps   xmm2, %3
        mulps   xmm5, %4
        addps   xmm2, xmm5
        addps   xmm2, xmm4
        movaps  xmm5, xmm1
        addps   xmm5, xmm5
        subps   xmm5, xmm3
        movlps  [rbx+%1], xmm5
        movaps  xmm5, xmm2
        addps   xmm5, xmm5
        subps   xmm5, xmm4
        movlps  [rbx+%1+8], xmm5
%endmacro

; instrument byte as a float
%macro IB 2
        movsx   eax, byte [rsi+IN.%2]
        cvtsi2ss %1, eax
%endmacro
; rate that belongs to a time byte
%macro RATE 2
        movzx   eax, byte [rsi+IN.%2]
        movss   %1, [syn_rate+rax*4]
%endmacro
%macro SPREAD 2                         ; store scalar xmm %2 four times
        shufps  %2, %2, 0
        movaps  [%1], %2
%endmacro

; ---------------------------------------------------------------- start a note
; eax = note, esi = instrument, rbp = clip state
syn_spawn:
        push    rsi
        mov     r9d, eax
.layer:
%ifdef DEV
        ; event log for the checks, instrument range filter for solo renders
        mov     eax, [syn_evn]
        inc     dword [syn_evn]
        shl     eax, 4
        mov     [syn_evs+rax], r15d
        mov     [syn_evs+rax+4], r9d
        mov     ecx, esi
        sub     ecx, syn_ins
        mov     [syn_evs+rax+8], ecx
        mov     [syn_evs+rax+12], ebp
%endif
        movzx   eax, byte [rsi+IN.log]
        test    eax, eax
        jnz     .nk
        mov     eax, __float32__(1.0)
        test    byte [rsi+IN.flag], F_LINK
        jnz     .big
        mov     eax, __float32__(0.4)   ; single layer kicks are soft ones
.big:   mov     [syn_duck], eax
.nk:
%ifdef DEV
        cmp     dword [dev_dt], 0
        je      .play
        mov     eax, ecx
        xor     edx, edx
        mov     ecx, IN.size
        div     ecx
        cmp     eax, [dev_t0]
        jb      .skip
        cmp     eax, [dev_dt]
        ja      .skip
.play:
%endif
        ; a free voice, or the quietest one that is not new
        mov     ebx, syn_vo
        mov     edx, ebx
        mov     ecx, SYN_VOICES
        movss   xmm1, [syn_one]
.find:  cmp     dword [rbx+VO.on], 0
        je      .got
        cmp     dword [rbx+VO.age], 9
        jb      .new
        movss   xmm0, [rbx+VO.ramp]
        comiss  xmm0, xmm1
        jae     .new
        movaps  xmm1, xmm0
        mov     edx, ebx
.new:
        add     ebx, VO.size
        dec     ecx
        jnz     .find
%ifdef DEV
        inc     dword [syn_stolen]
%endif
        mov     ebx, edx
.got:   mov     edi, ebx
        mov     ecx, VO.size/4
        xor     eax, eax
        rep     stosd
        inc     eax
        mov     [rbx+VO.on], eax
        mov     [rbx+VO.inst], esi
        mov     [rbx+VO.clip], ebp
        mov     eax, [rbp+CT.gate]
        mov     [rbx+VO.gate], eax
        mov     eax, [syn_arpn]
        mov     [rbx+VO.arp], eax
        movzx   eax, byte [rsi+IN.flam]
        mov     [rbx+VO.flam], eax
        cvtsi2ss xmm0, dword [rbp+CT.vel]
        LF      xmm1, 0.06666667
        mulss   xmm0, xmm1
        movss   [rbx+VO.vel], xmm0
        movsx   eax, byte [rsi+IN.tune]
        add     eax, r9d
        cvtsi2ss xmm0, eax
        movss   [rbx+VO.note], xmm0
        movss   [rbx+VO.tgt], xmm0
        mov     eax, __float32__(1.0)
        mov     [rbx+VO.fenv], eax
        mov     [rbx+VO.penv], eax
        ; detune, random phases if there is any
        movsx   edx, byte [rsi+IN.det]
        xor     ecx, ecx
.osc:   movsx   eax, byte [syn_det+rcx]
        imul    eax, edx
        cvtsi2ss xmm0, eax
        LF      xmm1, 5.778e-6
        mulss   xmm0, xmm1
        addss   xmm0, [syn_one]
        movss   [rbx+VO.mul+rcx*4], xmm0
        test    edx, edx
        jz      .zero
        SYNRND
        movss   [rbx+VO.ph+rcx*4], xmm3 ; any bits will do
.zero:  inc     ecx
        cmp     ecx, 8
        jb      .osc
        ; low cut
        IB      xmm0, low
        call    syn_freq
        LF      xmm1, 6.2831853
        mulss   xmm0, xmm1
        movaps  xmm1, xmm0
        addss   xmm1, [syn_one]
        divss   xmm0, xmm1
        SPREAD  rbx+VO.hp, xmm0
        ; drums are logged when they are hit
        movzx   eax, byte [rsi+IN.log]
        cmp     eax, 2
        ja      .skip
        movss   xmm0, [rbx+VO.vel]
        mulss   xmm0, [rbp+CT.vol]
        maxss   xmm0, [syn_log+rax*4]
        movss   [syn_log+rax*4], xmm0
.skip:  test    byte [rsi+IN.flag], F_LINK
        lea     esi, [rsi+IN.size]
        jnz     .layer
        pop     rsi
        ret

; release all voices of clip state rbp
syn_release:
        mov     ebx, syn_vo
        mov     ecx, SYN_VOICES
.l:     cmp     [rbx+VO.clip], ebp
        jne     .n
        cmp     dword [rbx+VO.on], 0
        je      .n
        mov     dword [rbx+VO.on], 3
.n:     add     ebx, VO.size
        dec     ecx
        jnz     .l
        ret

; ---------------------------------------------------------------- one tick of a voice
syn_voice:
%ifdef DEV
        inc     dword [syn_vcnt]
%endif
        mov     esi, [rbx+VO.inst]
        ; gate, flam, arpeggio
        cmp     dword [rbx+VO.gate], 0
        je      .ng
        dec     dword [rbx+VO.gate]
        jnz     .ng
        mov     dword [rbx+VO.on], 3
.ng:    cmp     dword [rbx+VO.flam], 0
        je      .nf
        cmp     dword [rbx+VO.age], 0
        je      .nf
        dec     dword [rbx+VO.flam]
        mov     dword [rbx+VO.on], 1
.nf:    xorps   xmm13, xmm13            ; arpeggio offset
        mov     eax, [rbx+VO.age]
        inc     dword [rbx+VO.age]
        movzx   ecx, byte [rsi+IN.arp]
        jecxz   .na
        xor     edx, edx
        div     ecx
        xor     edx, edx
        mov     ecx, 3
        div     ecx
        movsx   eax, byte [rbx+VO.arp+rdx]
        cvtsi2ss xmm13, eax
.na:    movss   [rsp+8], xmm13          ; home space of this function

        ; gains that hold for the tick
        mov     ecx, [rbx+VO.clip]
        RATE    xmm0, vol
        addss   xmm0, xmm0
        LF      xmm1, 0.015625
        mulss   xmm0, [rcx+CT.vol]
        mulss   xmm0, [rbx+VO.vel]
        IB      xmm2, pan
        mulss   xmm2, xmm1
        movss   xmm3, [syn_one]
        movaps  xmm4, xmm3
        subss   xmm3, xmm2
        addss   xmm4, xmm2
        mulss   xmm3, xmm0
        mulss   xmm4, xmm0
        unpcklps xmm3, xmm4
        movaps  [syn_gdry], xmm3
        IB      xmm5, dly
        mulss   xmm5, xmm1
        shufps  xmm5, xmm5, 0
        mulps   xmm5, xmm3
        movaps  [syn_gdly], xmm5
        IB      xmm5, rev
        mulss   xmm5, xmm1
        shufps  xmm5, xmm5, 0
        mulps   xmm5, xmm3
        movaps  [syn_grev], xmm5
        IB      xmm0, nse
        mulss   xmm0, xmm1
        SPREAD  syn_nse, xmm0
        IB      xmm0, wid               ; mid/side as a 2x2 matrix
        mulss   xmm0, xmm1
        LF      xmm2, 0.25
        mulss   xmm0, xmm2
        LF      xmm2, 0.5
        movaps  xmm3, xmm2
        addss   xmm2, xmm0
        subss   xmm3, xmm0
        SPREAD  syn_width, xmm2
        SPREAD  syn_width2, xmm3
        IB      xmm0, drv
        mulss   xmm0, [syn_quart]
        SPREAD  syn_gdrv, xmm0
        IB      xmm0, post
        mulss   xmm0, [syn_quart]
        SPREAD  syn_gpost, xmm0
        movzx   eax, byte [rsi+IN.rat]
        cvtsi2ss xmm0, eax
        movd    xmm2, eax
        pslld   xmm2, 24
        SPREAD  syn_pw, xmm2
        LF      xmm2, 0.0625
        mulss   xmm2, xmm0
        SPREAD  syn_rat, xmm2

        ; level for the picture
        movzx   edx, byte [rsi+IN.log]
        cmp     edx, 3
        jb      .nl
        movss   xmm0, [rbx+VO.ramp]
        mulss   xmm0, [rbx+VO.vel]
        mulss   xmm0, [rcx+CT.vol]
        cmp     edx, 5
        jae     .held
        cvtsi2ss xmm2, dword [rbx+VO.age]       ; bass and lead: stress the attack
        LF      xmm3, 0.06
        mulss   xmm2, xmm3
        addss   xmm2, [syn_one]
        divss   xmm0, xmm2
.held:  maxss   xmm0, [syn_log+rdx*4]
        movss   [syn_log+rdx*4], xmm0
.nl:
        movzx   eax, byte [rsi+IN.bus]
        imul    eax, eax, SYN_BUSB
        lea     edi, [rax+syn_bus+SYN_HIST*8]
        xor     r10d, r10d              ; frame in the tick
.ctl:
        ; amplitude envelope
        movss   xmm0, [rbx+VO.amp]
        mov     ecx, [rbx+VO.on]
        dec     ecx
        jnz     .dec
        RATE    xmm1, a
        addss   xmm0, xmm1
        comiss  xmm0, [syn_one]
        jb      .edone
        movss   xmm0, [syn_one]
        inc     dword [rbx+VO.on]
        jmp     .edone
.dec:   xorps   xmm2, xmm2
        dec     ecx
        jz      .sus
        RATE    xmm1, r
        jmp     .fall
.sus:   IB      xmm2, s
        LF      xmm3, 0.0078740157
        mulss   xmm2, xmm3
        RATE    xmm1, d
.fall:  subss   xmm2, xmm0
        mulss   xmm2, xmm1
        addss   xmm0, xmm2
        LF      xmm2, 0.003
        comiss  xmm0, xmm2
        ja      .edone
        mov     dword [rbx+VO.on], 0
        ret
.edone: movss   [rbx+VO.amp], xmm0
        ; the other envelopes
        RATE    xmm1, fd
        mulss   xmm1, [rbx+VO.fenv]
        movss   xmm12, [rbx+VO.fenv]    ; value for this block
        movaps  xmm2, xmm12
        subss   xmm2, xmm1
        movss   [rbx+VO.fenv], xmm2
        RATE    xmm1, pd
        movss   xmm3, [rbx+VO.penv]
        mulss   xmm1, xmm3
        movaps  xmm2, xmm3
        subss   xmm2, xmm1
        movss   [rbx+VO.penv], xmm2
        ; glide
        movss   xmm0, [rbx+VO.note]
        movss   xmm1, [rbx+VO.tgt]
        subss   xmm1, xmm0
        movss   xmm2, [rbx+VO.gli]
        addss   xmm0, xmm2
        andps   xmm1, [syn_abs]
        andps   xmm2, [syn_abs]
        comiss  xmm1, xmm2
        ja      .gl
        movss   xmm0, [rbx+VO.tgt]
.gl:    movss   [rbx+VO.note], xmm0
        ; pitch = note + arpeggio + envelope + vibrato
        IB      xmm1, pa
        mulss   xmm1, xmm3
        addss   xmm0, xmm1
        addss   xmm0, [rsp+8]
        RATE    xmm1, lr
        addss   xmm1, [rbx+VO.lfo]
        movss   [rbx+VO.lfo], xmm1
        SINE    xmm1, xmm2
        cvtsi2ss xmm2, dword [rbx+VO.age]
        LF      xmm3, 0.03              ; fades in
        mulss   xmm2, xmm3
        minss   xmm2, [syn_one]
        mulss   xmm1, xmm2
        movaps  xmm11, xmm1             ; LFO
        IB      xmm2, lp
        LF      xmm3, 0.03125
        mulss   xmm2, xmm3
        mulss   xmm1, xmm2
        addss   xmm0, xmm1
        call    syn_freq
        movaps  xmm6, xmm0
        shufps  xmm6, xmm6, 0

        ; ------------------------------------------------ oscillators
        mov     edx, syn_tmp
        xor     eax, eax
        mov     ecx, SYN_CN
        push    rdi
        mov     edi, edx
        rep     stosq
        pop     rdi
        movaps  xmm15, [syn_rn]
        movaps  xmm8, xmm6              ; increment
        xorps   xmm6, xmm6
        mov     r8d, 1
        test    byte [rsi+IN.flag], F_FAT
        jz      .one
        inc     r8d
.one:   lea     r9d, [rbx+VO.ph]
        movzx   r11d, byte [rsi+IN.wave]
        cmp     r11d, W_SIN
        je      .fm
        ja      .noise
.vec:   movaps  xmm7, xmm8              ; saw, pulse = difference of two
        mulps   xmm7, [r9+VO.mul-VO.ph]
        SPL     xmm5, 0.5
        divps   xmm5, xmm7
        movaps  xmm14, [syn_one]
        subps   xmm14, xmm5
        mulps   xmm7, [syn_2p32]
        cvtps2dq xmm7, xmm7
        movdqa  xmm0, [r9]
        xor     ecx, ecx
.saw:   paddd   xmm0, xmm7
        movdqa  xmm1, xmm0
        PSAW    xmm1
        test    r11d, r11d
        jz      .fold
        movdqa  xmm4, xmm0
        paddd   xmm4, [syn_pw]
        PSAW    xmm4
        subps   xmm1, xmm4
.fold:  movhlps xmm2, xmm1
        addps   xmm1, xmm2
        movq    xmm2, [rdx+rcx*8]
        addps   xmm1, xmm2
        movlps  [rdx+rcx*8], xmm1
        inc     ecx
        cmp     ecx, SYN_CN
        jb      .saw
        movdqa  [r9], xmm0
        add     r9d, 16
        dec     r8d
        jnz     .vec
        jmp     .noise
.fm:    IB      xmm5, idxe
        mulss   xmm5, xmm12
        IB      xmm1, idx
        addss   xmm5, xmm1
        LF      xmm1, 0.0078125         ; phases are -1..1 here
        mulss   xmm5, xmm1
        shufps  xmm5, xmm5, 0
        mulps   xmm8, [r9+VO.mul-VO.ph]
        mulps   xmm8, [syn_2p32]
        cvtps2dq xmm7, xmm8
        mulps   xmm8, [syn_rat]
        cvtps2dq xmm4, xmm8
        movdqa  xmm0, [r9]
        movdqa  xmm3, [rbx+VO.mph]
        SPL     xmm6, 0.5
        xor     ecx, ecx
.sin:   paddd   xmm0, xmm7
        paddd   xmm3, xmm4
        cvtdq2ps xmm1, xmm3
        mulps   xmm1, xmm15
        mulps   xmm1, xmm6
        SINE    xmm1, xmm2
        mulps   xmm1, xmm5
        addps   xmm1, xmm1
        cvtdq2ps xmm2, xmm0
        mulps   xmm2, xmm15
        mulps   xmm2, xmm6
        addps   xmm1, xmm2
        SINE    xmm1, xmm2
        movhlps xmm2, xmm1
        addps   xmm1, xmm2
        movlps  [rdx+rcx*8], xmm1
        inc     ecx
        cmp     ecx, SYN_CN
        jb      .sin
        movdqa  [r9], xmm0
        movdqa  [rbx+VO.mph], xmm3
.noise: cmp     byte [rsi+IN.nse], 0
        je      .filter
        xor     ecx, ecx
.nz:    SYNRND
        test    byte [rsi+IN.flag], F_DUST
        jz      .nd
        movaps  xmm3, xmm4
        andps   xmm3, [syn_abs]
        cmpltps xmm3, [syn_dust]
        andnps  xmm3, xmm4
        movaps  xmm4, xmm3
.nd:    mulps   xmm4, [syn_nse]
        movq    xmm2, [rdx+rcx*8]
        addps   xmm4, xmm2
        movlps  [rdx+rcx*8], xmm4
        inc     ecx
        cmp     ecx, SYN_CN
        jb      .nz

        ; ------------------------------------------------ filter and drive
.filter:
        IB      xmm0, cut
        IB      xmm1, fa
        mulss   xmm1, xmm12
        mulss   xmm1, [rbx+VO.vel]      ; accents open the filter
        addss   xmm0, xmm1
        IB      xmm1, lc
        mulss   xmm1, xmm11
        addss   xmm0, xmm1
        mov     ecx, [rbx+VO.clip]
        addss   xmm0, [rcx+CT.swp]
        IB      xmm1, key
        LF      xmm2, 0.015625
        mulss   xmm1, xmm2
        movss   xmm3, [rbx+VO.note]
        LF      xmm2, 60.0
        subss   xmm3, xmm2
        mulss   xmm1, xmm3
        addss   xmm0, xmm1
        IB      xmm1, res               ; k = 2 (1 - res/128)
        LF      xmm2, -0.015625
        mulss   xmm1, xmm2
        LF      xmm7, 2.0
        addss   xmm7, xmm1
        call    syn_coef
        shufps  xmm7, xmm7, 0
        movzx   eax, byte [rsi+IN.flag]
        and     eax, 3
        imul    eax, eax, 12
        movss   xmm11, [syn_mode+rax]
        movss   xmm12, [syn_mode+rax+4]
        movss   xmm13, [syn_mode+rax+8]
        shufps  xmm11, xmm11, 0
        shufps  xmm12, xmm12, 0
        shufps  xmm13, xmm13, 0
        mulps   xmm12, xmm7
        movss   xmm14, [rbx+VO.ramp]
        movss   xmm15, [rbx+VO.amp]
        movss   [rbx+VO.ramp], xmm15
        subss   xmm15, xmm14
        LF      xmm1, 0.0238095
        mulss   xmm15, xmm1
        shufps  xmm14, xmm14, 0
        shufps  xmm15, xmm15, 0
        movzx   r11d, byte [rsi+IN.flag]
        lea     eax, [r11-F_OFF]
        test    al, 3
        jnz     .fil
        bts     r11d, 31
.fil:   movaps  xmm6, [rbx+VO.s3]
        movaps  xmm7, [rbx+VO.s3+16]
        xor     ecx, ecx
.mix:   movq    xmm0, [rdx+rcx*8]
        addps   xmm14, xmm15
        pshufd  xmm1, xmm0, 1
        mulps   xmm0, [syn_width]
        mulps   xmm1, [syn_width2]
        addps   xmm0, xmm1
        test    r11d, F_PRE
        jz      .np
        mulps   xmm0, xmm14
.np:    cmp     byte [rsi+IN.drv], 0
        je      .ndr
        mulps   xmm0, [syn_gdrv]
        addps   xmm0, [syn_bias]        ; even harmonics, the low cut removes the offset
        SHAPE   xmm0, xmm1, xmm2
.ndr:   test    r11d, r11d
        js      .n4                     ; no filter
        SVF     VO.s1, xmm8, xmm9, xmm10
        mulps   xmm0, xmm11
        mulps   xmm1, xmm12
        mulps   xmm2, xmm13
        addps   xmm0, xmm1
        addps   xmm0, xmm2
        test    r11d, F_4P
        jz      .n4
        SVF     VO.s2, xmm8, xmm9, xmm10
        mulps   xmm0, xmm11
        mulps   xmm1, xmm12
        mulps   xmm2, xmm13
        addps   xmm0, xmm1
        addps   xmm0, xmm2
.n4:    cmp     byte [rsi+IN.post], 0
        je      .npo
        mulps   xmm0, [syn_gpost]
        SHAPE   xmm0, xmm1, xmm2
.npo:   movaps  xmm3, xmm0
        subps   xmm3, xmm6
        mulps   xmm3, [rbx+VO.hp]
        addps   xmm6, xmm3
        subps   xmm0, xmm6
        movaps  xmm3, xmm0
        subps   xmm3, xmm7
        mulps   xmm3, [rbx+VO.hp]
        addps   xmm7, xmm3
        subps   xmm0, xmm7
        test    r11d, F_PRE
        jnz     .nq
        mulps   xmm0, xmm14
.nq:    movaps  xmm1, xmm0
        movaps  xmm2, xmm0
        mulps   xmm0, [syn_gdry]
        mulps   xmm1, [syn_gdly]
        mulps   xmm2, [syn_grev]
        movq    xmm3, [rdi+r10*8]
        addps   xmm0, xmm3
        movlps  [rdi+r10*8], xmm0
        movq    xmm3, [syn_bus+SYN_HIST*8+B_DLY*SYN_BUSB+r10*8]
        addps   xmm1, xmm3
        movlps  [syn_bus+SYN_HIST*8+B_DLY*SYN_BUSB+r10*8], xmm1
        movq    xmm3, [syn_bus+SYN_HIST*8+B_REV*SYN_BUSB+r10*8]
        addps   xmm2, xmm3
        movlps  [syn_bus+SYN_HIST*8+B_REV*SYN_BUSB+r10*8], xmm2
        inc     r10d
        inc     ecx
        cmp     ecx, SYN_CN
        jb      .mix
        movaps  [rbx+VO.s3], xmm6
        movaps  [rbx+VO.s3+16], xmm7
        cmp     r10d, 2*TICK_SAMPLES
        jb      .ctl
        ret

; ---------------------------------------------------------------- the whole track
synth_render:
        push    rbx
        push    rbp
        push    rsi
        push    rdi
        push    r12
        push    r13
        push    r14
        push    r15
        sub     rsp, 38h
        stmxcsr [rsp+30h]
        mov     eax, [rsp+30h]
        or      eax, 8040h              ; no denormals
        mov     [rsp+34h], eax
        ldmxcsr [rsp+34h]
        ; tables
        xor     ebx, ebx
.rt:    cvtsi2ss xmm0, ebx
        LF      xmm1, -0.125
        mulss   xmm0, xmm1
        call    syn_exp2
        movss   [syn_rate+rbx*4], xmm0
        inc     bl
        jnz     .rt
.gt:    movzx   eax, word [syn_fdn+rbx*2]
        cvtsi2ss xmm0, eax
        LF      xmm1, -7.8e-5           ; reverb time: -60 dB = 9.97/this samples
        mulss   xmm0, xmm1
        call    syn_exp2
        movss   [syn_g8+rbx*4], xmm0
        inc     ebx
        cmp     ebx, 8
        jb      .gt
        mov     dword [syn_gs], __float32__(1.0)
%ifdef DEV
        cvtsi2ss xmm0, dword [dev_n]
        xorps   xmm1, xmm1
        subss   xmm1, xmm0
        movaps  xmm0, xmm1
        call    syn_exp2
        movss   [syn_mg], xmm0
%endif
        xor     r15d, r15d
.tick:
        ; ------------------------------------------------ sequencer
        ; chord and key of this half bar
        mov     eax, r15d
        xor     edx, edx
        mov     ecx, 80
        div     ecx
        movzx   r12d, byte [syn_prog+rax]
        lea     r12d, [r12+r12*4+syn_chords]
        xor     ecx, ecx
        sub     eax, SYN_LIFT0
        cmp     eax, SYN_LIFTN
        jae     .nolift
        mov     ecx, 2
.nolift:
        mov     [syn_lift], ecx
        mov     r14d, syn_clips
        mov     ebp, syn_cs
.clip:  movzx   eax, byte [r14+CP.start]
        imul    eax, eax, 80
        mov     ecx, r15d
        sub     ecx, eax
        js      .nextclip
        movzx   edx, byte [r14+CP.len]
        imul    edx, edx, 80
        cmp     ecx, edx
        ja      .nextclip
        jne     .run
        call    syn_release
        jmp     .nextclip
.run:   ; volume and sweep ramps
        cvtsi2ss xmm3, ecx
        cvtsi2ss xmm0, edx
        divss   xmm3, xmm0
        movzx   eax, byte [r14+CP.vol]
        mov     edx, eax
        shr     eax, 4
        and     edx, 15
        cvtsi2ss xmm0, eax
        sub     edx, eax
        cvtsi2ss xmm1, edx
        mulss   xmm1, xmm3
        addss   xmm0, xmm1
        LF      xmm1, 0.1
        mulss   xmm0, xmm1
        movss   [rbp+CT.vol], xmm0
        movsx   eax, byte [r14+CP.sw0]
        movsx   edx, byte [r14+CP.sw1]
        cvtsi2ss xmm0, eax
        sub     edx, eax
        cvtsi2ss xmm1, edx
        mulss   xmm1, xmm3
        addss   xmm0, xmm1
        movss   [rbp+CT.swp], xmm0
        movzx   eax, word [r14+CP.pat]
        lea     r13d, [syn_pats+rax]
        test    ecx, ecx
        jnz     .going
        mov     [rbp+CT.ptr], r13d
        mov     [rbp+CT.wait], ecx
        mov     [rbp+CT.gate], ecx
        mov     byte [rbp+CT.vel], 15
.going: cmp     dword [rbp+CT.wait], 0
        jne     .waiting
.fetch: mov     ecx, [rbp+CT.ptr]
        movzx   eax, byte [rcx]
        inc     dword [rbp+CT.ptr]
        test    al, al
        jns     .note
        mov     edx, eax
        and     edx, 15
        shr     eax, 4
        sub     eax, 9
        ja      .c1
        movzx   eax, byte [rcx]         ; length in rows
        and     eax, 31
        inc     eax
        imul    eax, eax, 10
        mov     [rbp+CT.len], eax
        jmp     .fetch
.c1:    dec     eax
        jnz     .c2
        mov     [rbp+CT.vel], edx
        jmp     .fetch
.c2:    dec     eax
        jnz     .c3
        mov     [rbp+CT.gate], edx
        jmp     .fetch
.c3:    dec     eax
        jnz     .c4
        dec     edx
        js      .c30
        jz      .c31
        dec     dword [rbp+CT.lcnt]     ; end of a loop
        jz      .fetch
        mov     eax, [rbp+CT.lptr]
        mov     [rbp+CT.ptr], eax
        jmp     .fetch
.c30:   inc     dword [rbp+CT.slide]
        jmp     .fetch
.c31:   movzx   eax, byte [rcx+1]       ; length in ticks
        mov     [rbp+CT.len], eax
        inc     dword [rbp+CT.ptr]
        jmp     .fetch
.c4:    mov     [rbp+CT.lcnt], edx      ; start of a loop
        inc     ecx
        mov     [rbp+CT.lptr], ecx
        jmp     .fetch
.note:  jnz     .n0
        mov     [rbp+CT.ptr], r13d      ; end of the pattern
        jmp     .fetch
.n0:    mov     edx, [rbp+CT.len]
        mov     [rbp+CT.wait], edx
        cmp     al, N_TIE
        je      .waiting
        mov     edi, eax                ; note
        cmp     dword [rbp+CT.slide], 0
        jne     .keep
        call    syn_release
.keep:  cmp     edi, N_REST
        je      .waiting
        movsx   ecx, byte [r14+CP.tr]
        add     ecx, [syn_lift]
        ; arpeggio offsets relative to the lowest chord tone
        movzx   eax, byte [r12+2]
        mov     edx, [r12+2]
        mov     ah, al
        shl     eax, 8
        mov     al, ah
        sub     edx, eax                ; tones are sorted, no borrow between the bytes
        and     edx, 0FFFFFFh
        mov     [syn_arpn], edx
        movzx   eax, byte [r14+CP.inst]
        imul    eax, eax, IN.size
        lea     esi, [rax+syn_ins]
        cmp     edi, N_CHORD
        je      .chord
        mov     eax, edi
        cmp     edi, N_KICK
        ja      .abs
        cmp     edi, N_BASS
        jb      .tone
        movzx   eax, byte [r12+rdi-N_BASS]
        jmp     .abs
.tone:  dec     eax                     ; chord tone, wraps into the next octave
        xor     edx, edx
        mov     edi, 3
        div     edi
        imul    eax, eax, 12
        movzx   edx, byte [r12+2+rdx]
        add     eax, edx
.abs:   add     eax, ecx
        cmp     dword [rbp+CT.slide], 0
        je      .spawn
        ; slide: move what is sounding
        mov     dword [rbp+CT.slide], 0
        mov     ebx, syn_vo
        mov     ecx, SYN_VOICES
.sl:    cmp     [rbx+VO.clip], ebp
        jne     .sn
        mov     edx, [rbx+VO.on]
        dec     edx
        cmp     edx, 2
        jae     .sn
        mov     edi, [rbx+VO.inst]
        movsx   edx, byte [rdi+IN.tune]
        add     edx, eax
        cvtsi2ss xmm0, edx
        movss   [rbx+VO.tgt], xmm0
        subss   xmm0, [rbx+VO.note]
        movzx   edx, byte [rdi+IN.gld]
        mulss   xmm0, [syn_rate+rdx*4]
        movss   [rbx+VO.gli], xmm0
.sn:    add     ebx, VO.size
        dec     ecx
        jnz     .sl
        jmp     .waiting
.spawn: call    syn_spawn
        jmp     .waiting
.chord: movzx   eax, byte [r12+2]
        add     eax, ecx
        cmp     byte [rsi+IN.arp], 0
        jne     .spawn
        mov     edi, ecx
        call    .sp1
        movzx   eax, byte [r12+3]
        call    .sp2
        movzx   eax, byte [r12+4]
        call    .sp2
.waiting:
        dec     dword [rbp+CT.wait]
.nextclip:
        add     ebp, CT.size
        add     r14d, CP.size
        cmp     r14d, syn_clips_end
        jb      .clip

        ; ------------------------------------------------ voices
        mov     ebx, syn_vo
.voice: cmp     dword [rbx+VO.on], 0
        je      .vfree
        call    syn_voice
.vfree: add     ebx, VO.size
        cmp     ebx, syn_vo+VO.size*SYN_VOICES
        jb      .voice

%ifdef DEV
        mov     eax, [syn_vcnt]
        mov     ecx, eax
        sub     eax, [syn_vlast]
        mov     [syn_vlast], ecx
        mov     ecx, eax
        mov     eax, r15d
        xor     edx, edx
        mov     ebx, 160
        div     ebx
        cmp     cl, [syn_vpk+rax]
        jb      .vl
        mov     [syn_vpk+rax], cl
.vl:
%endif
        ; ------------------------------------------------ down to 44.1 kHz
        mov     esi, syn_bus
        mov     edi, syn_lo
        mov     edx, 5
.bus:   xor     ecx, ecx
.fir:   lea     eax, [rcx*8]
        add     eax, eax
        add     eax, esi                ; middle tap = frame 2n+16
        movq    xmm0, [rax+16*8]
        movaps  xmm3, xmm0
        lea     r10d, [rax+15*8]
        lea     r11d, [rax+17*8]
        LF      xmm2, 0.5
        shufps  xmm2, xmm2, 0
        mulps   xmm0, xmm2
        xor     r8d, r8d
.tap:   movq    xmm1, [r10]
        movq    xmm2, [r11]
        addps   xmm1, xmm2
        movss   xmm2, [syn_taps+r8*4]
        shufps  xmm2, xmm2, 0
        mulps   xmm1, xmm2
        addps   xmm0, xmm1
        sub     r10d, 16
        add     r11d, 16
        inc     r8d
        cmp     r8d, 8
        jb      .tap
        movlps  [rdi], xmm0
        add     edi, 8
        inc     ecx
        cmp     ecx, TICK_SAMPLES
        jb      .fir
        ; keep the history, clear the rest
        push    rdi
        push    rsi
        mov     edi, esi
        lea     esi, [rsi+2*TICK_SAMPLES*8]
        mov     ecx, SYN_HIST
        rep     movsq
        mov     ecx, 2*TICK_SAMPLES
        xor     eax, eax
        rep     stosq
        pop     rsi
        pop     rdi
        add     esi, SYN_BUSB
        dec     edx
        jnz     .bus
        mov     eax, r15d
        xor     edx, edx
        mov     ecx, 640                ; four bars
        div     ecx
        movzx   eax, byte [syn_level+rax]
        cvtsi2ss xmm0, eax
        LF      xmm1, 0.015625
        mulss   xmm0, xmm1
        movss   [syn_trim], xmm0
        call    syn_mix

        ; ------------------------------------------------ envelopes for the picture
        mov     edx, r15d
        lea     edi, [env_log+rdx*8]
        xor     ecx, ecx
.log:   movss   xmm0, [syn_log+rcx*4]
        minss   xmm0, [syn_one]
        movaps  xmm1, xmm0
        mulss   xmm1, [syn_ldec+rcx*4]
        movss   [syn_log+rcx*4], xmm1
        LF      xmm1, 255.0
        mulss   xmm0, xmm1
        cvtss2si eax, xmm0
        stosb
        inc     ecx
        cmp     ecx, 8
        jb      .log
        inc     r15d
        imul    eax, r15d, TICK_SAMPLES
        mov     [synth_pos], eax
        cmp     r15d, SONG_TICKS
        jb      .tick
%ifdef DEV
        mov     ecx, .evname
        mov     edx, syn_evn
        mov     r8d, 4
        mov     r9d, syn_evs
        mov     eax, [syn_evn]
        shl     eax, 4
        call    dev_write
        xor     ebx, ebx                ; highest number of voices per bar
.vp:    movzx   ecx, byte [syn_vpk+rbx]
        call    dev_putn
        mov     ecx, .blank
        call    dev_puts
        inc     ebx
        cmp     ebx, 112
        jb      .vp
        mov     ecx, [syn_vcnt]
        call    dev_putn
        mov     ecx, .blank
        call    dev_puts
        mov     ecx, [syn_stolen]
        call    dev_putn
        mov     ecx, d_nl
        call    dev_puts
%endif
        ldmxcsr [rsp+30h]
        add     rsp, 38h
        pop     r15
        pop     r14
        pop     r13
        pop     r12
        pop     rdi
        pop     rsi
        pop     rbp
        pop     rbx
        ret
.sp2:   add     eax, edi
.sp1:   push    rdi
        call    syn_spawn
        pop     rdi
        ret
%ifdef DEV
.evname: db 'events.bin',0
.blank: db ' ',0
%endif

; ---------------------------------------------------------------- effects and master, one tick
SYN_R_AP   equ syn_rings
SYN_R_FDN  equ syn_rings+5*SYN_RING*8
SYN_R_DLY  equ syn_rings+9*SYN_RING*8
SYN_R_LA   equ syn_rings+10*SYN_RING*8
syn_mix:
        imul    eax, r15d, TICK_SAMPLES*4
        lea     r12d, [rax+audio_buf]
        xor     r13d, r13d              ; frame
.s:
        ; ducking curve
        movss   xmm0, [syn_duck]
        LF      xmm1, 6.8e-5            ; 1 / 0.33 s
        subss   xmm0, xmm1
        xorps   xmm1, xmm1
        maxss   xmm0, xmm1
        movss   [syn_duck], xmm0
        LF      xmm1, 3.0
        movaps  xmm2, xmm0
        addss   xmm2, xmm2
        subss   xmm1, xmm2
        mulss   xmm1, xmm0
        mulss   xmm1, xmm0
        movss   xmm2, [syn_dsm]
        subss   xmm1, xmm2
        LF      xmm3, 0.02
        mulss   xmm1, xmm3
        addss   xmm2, xmm1
        movss   [syn_dsm], xmm2
        shufps  xmm2, xmm2, 0
        movaps  xmm13, [syn_one]        ; bass gain
        movaps  xmm12, xmm13            ; music gain
        SPL     xmm1, DUCK_BASS
        mulps   xmm1, xmm2
        subps   xmm13, xmm1
        SPL     xmm1, DUCK_MUS
        mulps   xmm1, xmm2
        subps   xmm12, xmm1

        ; drums get their own saturation
        movq    xmm11, [syn_lo+r13*8]
        SHAPE   xmm11, xmm0, xmm1
        movq    xmm0, [syn_lo+TICK_SAMPLES*8+r13*8]
        mulps   xmm0, xmm13
        addps   xmm11, xmm0
        movq    xmm0, [syn_lo+2*TICK_SAMPLES*8+r13*8]
        mulps   xmm0, xmm12
        addps   xmm11, xmm0

        ; ping-pong delay, three rows per side
        mov     ecx, [syn_pos]
        lea     eax, [rcx-3*ROW_SAMPLES]
        and     eax, SYN_RING-1
        movq    xmm10, [SYN_R_DLY+rax*8]
        movaps  xmm0, xmm10
        shufps  xmm0, xmm0, 0E1h        ; swap sides
        SPL     xmm1, 0.55
        mulps   xmm0, xmm1
        movq    xmm1, [syn_lo+3*TICK_SAMPLES*8+r13*8]
        pshufd  xmm2, xmm1, 1
        addss   xmm1, xmm2              ; input goes to the left side only
        insertps xmm1, xmm1, 0Eh
        addps   xmm0, xmm1
        movaps  xmm1, xmm0              ; darker with every repeat
        subps   xmm1, [syn_dlp]
        SPL     xmm2, 0.4
        mulps   xmm1, xmm2
        addps   xmm1, [syn_dlp]
        movaps  [syn_dlp], xmm1
        movaps  xmm0, xmm1
        subps   xmm1, [syn_dhp]
        SPL     xmm2, 0.04
        mulps   xmm1, xmm2
        addps   xmm1, [syn_dhp]
        movaps  [syn_dhp], xmm1
        subps   xmm0, xmm1
        movlps  [SYN_R_DLY+rcx*8], xmm0

        ; reverb: predelay, four allpasses, eight line feedback network
        movq    xmm0, [syn_lo+4*TICK_SAMPLES*8+r13*8]
        SPL     xmm1, 0.3
        mulps   xmm1, xmm10
        addps   xmm0, xmm1
        movaps  xmm1, xmm0
        subps   xmm1, [syn_rhp]
        SPL     xmm2, 0.042
        mulps   xmm1, xmm2
        addps   xmm1, [syn_rhp]
        movaps  [syn_rhp], xmm1
        subps   xmm0, xmm1
        movlps  [SYN_R_AP+4*SYN_RING*8+rcx*8], xmm0
        lea     eax, [rcx-900]
        and     eax, SYN_RING-1
        movq    xmm0, [SYN_R_AP+4*SYN_RING*8+rax*8]
        SPL     xmm3, 0.65
        xor     edx, edx
        mov     r8d, SYN_R_AP
.ap:    movzx   eax, word [syn_ap+rdx*2]
        neg     eax
        add     eax, ecx
        and     eax, SYN_RING-1
        movq    xmm1, [r8+rax*8]
        movaps  xmm2, xmm1
        mulps   xmm2, xmm3
        subps   xmm0, xmm2              ; w = x - g d
        movlps  [r8+rcx*8], xmm0
        mulps   xmm0, xmm3
        addps   xmm0, xmm1              ; y = d + g w
        add     r8d, SYN_RING*8
        inc     edx
        cmp     edx, 4
        jb      .ap
        mov     r8d, SYN_R_FDN
        xor     edx, edx
.rd:    movzx   eax, word [syn_fdn+rdx*2]
        neg     eax
        add     eax, ecx
        and     eax, SYN_RING-1
        mov     eax, [r8+rax*4]
        mov     [syn_x8+rdx*4], eax
        add     r8d, SYN_RING*4
        inc     edx
        cmp     edx, 8
        jb      .rd
        movlhps xmm0, xmm0
        movaps  xmm1, [syn_x8]
        movaps  xmm2, [syn_x8+16]
        movaps  xmm3, [syn_dst]
        movaps  xmm4, [syn_dst+16]
        subps   xmm1, xmm3
        subps   xmm2, xmm4
        mulps   xmm1, [syn_damp]
        mulps   xmm2, [syn_damp]
        addps   xmm1, xmm3
        addps   xmm2, xmm4
        movaps  [syn_dst], xmm1
        movaps  [syn_dst+16], xmm2
        mulps   xmm1, [syn_g8]
        mulps   xmm2, [syn_g8+16]
        movaps  xmm3, xmm1
        addps   xmm3, xmm2
        movhlps xmm4, xmm3
        movaps  xmm9, xmm3
        addps   xmm9, xmm4              ; reverb output, left and right lines
        movaps  xmm3, xmm9
        pshufd  xmm4, xmm3, 1
        addss   xmm3, xmm4
        shufps  xmm3, xmm3, 0
        mulps   xmm3, [syn_quart]
        subps   xmm1, xmm3              ; Householder
        subps   xmm2, xmm3
        addps   xmm1, xmm0
        subps   xmm2, xmm0
        movaps  [syn_x8], xmm1
        movaps  [syn_x8+16], xmm2
        mov     r8d, SYN_R_FDN
        xor     edx, edx
.wr:    mov     eax, [syn_x8+rdx*4]
        mov     [r8+rcx*4], eax
        add     r8d, SYN_RING*4
        inc     edx
        cmp     edx, 8
        jb      .wr
        SPL     xmm1, 0.32
        mulps   xmm9, xmm1
        addps   xmm9, xmm10
        mulps   xmm9, xmm12             ; the effects pump as well
        addps   xmm11, xmm9

        ; master: mono below 140 Hz, then limiter and soft clipper
        movss   xmm0, [syn_trs]
        movaps  xmm1, [syn_trim]
        subss   xmm1, xmm0
        LF      xmm2, 0.0004
        mulss   xmm1, xmm2
        addss   xmm0, xmm1
        movss   [syn_trs], xmm0
        shufps  xmm0, xmm0, 0
        mulps   xmm11, xmm0
        movaps  xmm0, xmm11             ; high shelf
        subps   xmm0, [syn_shl]
        SPL     xmm1, 0.3
        mulps   xmm1, xmm0
        addps   xmm1, [syn_shl]
        movaps  [syn_shl], xmm1
        SPL     xmm1, HIGH_SHELF
        mulps   xmm0, xmm1
        addps   xmm11, xmm0
%ifdef DEV
        movss   xmm0, [syn_mg]          ; headroom for solo renders
        shufps  xmm0, xmm0, 0
        mulps   xmm11, xmm0
%endif
        pshufd  xmm1, xmm11, 1
        movaps  xmm2, xmm11
        subss   xmm2, xmm1              ; side
        addss   xmm1, xmm11             ; mid
        movss   xmm3, [syn_slp]
        movaps  xmm4, xmm2
        subss   xmm4, xmm3
        LF      xmm5, 0.02
        mulss   xmm4, xmm5
        addss   xmm3, xmm4
        movss   [syn_slp], xmm3
        subss   xmm2, xmm3
        movaps  xmm0, xmm1
        addss   xmm0, xmm2
        subss   xmm1, xmm2
        unpcklps xmm0, xmm1
        LF      xmm1, 0.5
        shufps  xmm1, xmm1, 0
        mulps   xmm0, xmm1
        ; limiter with 1.5 ms look-ahead
        movlps  [SYN_R_LA+rcx*8], xmm0
        andps   xmm0, [syn_abs]
        pshufd  xmm1, xmm0, 1
        maxss   xmm0, xmm1
        movss   xmm1, [syn_env]
        LF      xmm2, 0.9996
        mulss   xmm1, xmm2
        maxss   xmm1, xmm0
        movss   [syn_env], xmm1
        LF      xmm2, LIMIT_AT
        maxss   xmm1, xmm2
        divss   xmm2, xmm1
        movss   xmm3, [syn_gs]
        subss   xmm2, xmm3
        LF      xmm4, 0.04
        mulss   xmm2, xmm4
        addss   xmm3, xmm2
        movss   [syn_gs], xmm3
        shufps  xmm3, xmm3, 0
        lea     eax, [rcx-66]
        and     eax, SYN_RING-1
        movq    xmm0, [SYN_R_LA+rax*8]
        mulps   xmm0, xmm3
        SHAPE   xmm0, xmm1, xmm2
        SPL     xmm1, 29000.0
        mulps   xmm0, xmm1
        cvtps2dq xmm0, xmm0
        packssdw xmm0, xmm0
        movd    [r12+r13*4], xmm0
        inc     ecx
        and     ecx, SYN_RING-1
        mov     [syn_pos], ecx
        inc     r13d
        cmp     r13d, TICK_SAMPLES
        jb      .s
        ret
