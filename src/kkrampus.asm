; .kkrampus - 64k intro, x64 assembly
; build: python tools/build.py          (assembles and packs everything, no linker)
;
; Calling convention inside the project: arguments as in Win64. Internal functions
; preserve rbx rbp rsi rdi r12-r15; xmm registers are all scratch between them.

bits 64
default rel
sectalign off
%include "win.inc"
%include "timeline.inc"

; Development builds are complete executables. The release build is a flat memory image
; that src/stub.asm carries in packed form, unpacks and jumps into.
%ifdef DEV
%include "pe.inc"
        PEHEADER 3
section .text progbits follows=.hdr align=512 vstart=IMAGEBASE+1000h
text_start:
section .data progbits follows=.text align=512 vfollows=.text valign=4096
data_start:
%else
section .text progbits start=0 vstart=PAYLOAD
text_start:
        dd bss_end, text_end-text_start, shaders, 0     ; what the stub needs to know
        jmp     start
section .data progbits follows=.text align=4096 vfollows=.text valign=4096
data_start:
%endif
section .bss nobits vfollows=.data valign=4096
bss_start:

; ================================================================ imports
%ifdef DEV
 %define K32DEV ,GetStdHandle,WriteFile,CreateFileA,ReadFile,CloseHandle
 %define GLDEV  ,glReadPixels,glGetError,glGetString
%else
 %define K32DEV
 %define GLDEV
%endif
%define L_K32 ExitProcess,CreateThread,QueryPerformanceCounter,QueryPerformanceFrequency,Sleep,GetCommandLineA,GetModuleHandleA,SetThreadPriority,SetThreadExecutionState K32DEV
%define L_U32 CreateWindowExA,RegisterClassA,DefWindowProcA,PeekMessageA,DispatchMessageA,GetDC,ShowCursor,GetSystemMetrics,SetProcessDPIAware,PostQuitMessage,MessageBoxA
%define L_G32 ChoosePixelFormat,SetPixelFormat,SwapBuffers,CreateCompatibleDC,CreateDIBSection,CreateFontA,SelectObject,TextOutA,SetTextColor,SetBkColor,SetTextAlign
%define L_OGL wglCreateContext,wglMakeCurrent,wglGetProcAddress,glGenTextures,glBindTexture,glTexImage2D,glTexParameteri,glDrawArrays,glEnable,glDisable,glBlendFunc,glViewport,glScissor,glClear,glClearColor,glFinish GLDEV
%define L_WMM waveOutOpen,waveOutPrepareHeader,waveOutWrite,waveOutGetPosition
%macro PFNNAMES 1-*
  %rep %0
        db %str(%1), 0
  %rotate 1
  %endrep
        db 0
%endmacro
section .data
%ifdef DEV
imports:
        DLLDESC ExitProcess, n_kernel32
        DLLDESC CreateWindowExA, n_user32
        DLLDESC ChoosePixelFormat, n_gdi32
        DLLDESC wglCreateContext, n_opengl32
        DLLDESC waveOutOpen, n_winmm
        times 5 dd 0
imports_end:
n_kernel32: db 'kernel32',0
n_user32:   db 'user32',0
n_gdi32:    db 'gdi32',0
n_opengl32: db 'opengl32',0
n_winmm:    db 'winmm',0
        align 8, db 0
iat_start:
        DLLTHUNKS L_K32
        DLLTHUNKS L_U32
        DLLTHUNKS L_G32
        DLLTHUNKS L_OGL
        DLLTHUNKS L_WMM
iat_end:
        DLLNAMES L_K32
        DLLNAMES L_U32
        DLLNAMES L_G32
        DLLNAMES L_OGL
        DLLNAMES L_WMM
        GPUEXPORTS
%else
; resolved by hand: a DLL, its functions, an empty string; one more empty string ends the list
imp_names:
        db 'kernel32',0
        PFNNAMES L_K32
        db 'user32',0
        PFNNAMES L_U32
        db 'gdi32',0
        PFNNAMES L_G32
        db 'opengl32',0
        PFNNAMES L_OGL
        db 'winmm',0
        PFNNAMES L_WMM
        db 0
section .bss
        alignb 8
%macro IMPSLOTS 1-*
  %rep %0
imp_%1: resq 1
  %rotate 1
  %endrep
%endmacro
imp_slots:
        IMPSLOTS L_K32
        IMPSLOTS L_U32
        IMPSLOTS L_G32
        IMPSLOTS L_OGL
        IMPSLOTS L_WMM
section .data
%endif

; GL functions beyond 1.1, nothing newer than 4.1: that is where macOS (Wine, CrossOver) ends
%define L_PFN glCreateShaderProgramv,glGenProgramPipelines,glBindProgramPipeline,glUseProgramStages,glProgramUniform4fv,glActiveTexture,glGenFramebuffers,glBindFramebuffer,glFramebufferTexture2D,glGenerateMipmap,glGenVertexArrays,glBindVertexArray,wglSwapIntervalEXT,glGetUniformLocation,glProgramUniform1i
%macro PFNSLOTS 1-*
  %rep %0
pfn_%1: resq 1
  %rotate 1
  %endrep
%endmacro
pfn_context:                            ; fetched first, from the old style context
        PFNNAMES wglCreateContextAttribsARB
pfn_names:
        PFNNAMES L_PFN
%ifdef DEV
        ; the terminator above is skipped by loading this second list
pfn_names2:
        PFNNAMES glGetProgramInfoLog
%endif
section .bss
        alignb 8
pfn_slot0:
        PFNSLOTS wglCreateContextAttribsARB
pfn_slots:
        PFNSLOTS L_PFN
%ifdef DEV
pfn_slots2:
        PFNSLOTS glGetProgramInfoLog
%endif

; ================================================================ data
NU      equ 18                          ; vec4 count of the uniform block

; texture units == texture indices; GL names in texn
T_NOISE equ 0
T_TEXT  equ 1
T_SCENE equ 2                           ; rgb = linear colour, a = distance along the ray
T_HIST  equ 3                           ; unit 3 = previous history, unit 4 = current
T_CUR   equ 4
T_POST  equ 5                           ; after depth of field, motion blur, particles
T_BLOOM equ 6                           ; 6..11
BLOOMS  equ 6
T_OUT   equ 12                          ; dev only: final image
T_SRC   equ 15                          ; unit 15 = source of the bloom passes
NTEX    equ 16

SCENES  equ 8
; program indices, in blob order
P_VS    equ 0
P_PFS   equ 1
P_TAA   equ 2
P_DOF   equ 3
P_DOWN  equ 4
P_UP    equ 5
P_FINAL equ 6
P_SCENE equ 7                           ; +2*scene fragment shader, +1 particle vertex shader
NPROG   equ P_SCENE+2*SCENES

section .data
        align 16, db 0
pfd:    dw 40, 1
        dd 25h                          ; draw to window, support opengl, double buffer
        db 0, 32
        times 28 db 0
wfx:    dw 1, 2
        dd 44100, 176400
        dw 4, 16, 0
s_title: db '.kkrampus',0
%ifndef DEV
s_nogl: db 'This demo needs a graphics driver with OpenGL 4.1.',0
%endif
        align 4, db 0
ctxattr: dd 2091h,4, 2092h,1            ; version 4.1
        dd 9126h,1, 2094h,2, 0          ; core profile, forward compatible: macOS has no other
; GLSL 4.10 knows no layout(binding): unit and name of every sampler in common.glsl
s_uni:  db 'U',0
samplers:
        db T_NOISE,'tNoise',0, T_TEXT,'tText',0, T_SCENE,'tScene',0, T_HIST,'tHist',0
        db T_CUR,'tCur',0, T_POST,'tPost',0, T_BLOOM,'tBloom',0, T_SRC,'tSrc',0, 0FFh
%include "timeline.asm"

        align 4, db 0
halton: dd 0.0,-0.1667, -0.25,0.1667, 0.25,-0.3889, -0.375,-0.0556
        dd 0.125,0.2778, -0.125,-0.2778, 0.375,0.0556, -0.4375,0.3889
fonts:  dd s_font0, s_font1
s_font0: db 'Impact',0
s_font1: db 'Georgia',0

section .bss
        alignb 16
U:      resd NU*4                       ; uniform block, see common.glsl
U_RES   equ U
U_TIME  equ U+8
U_BEAT  equ U+12
U_SHOT  equ U+16                        ; shot time, shot 0..1, scene time, shot index in scene
U_ENV   equ U+32                        ; 8 envelopes
U_CAM   equ U+64                        ; pos|focal, right|jx, up|jy, fwd|scene 0..1
U_PREV  equ U+128
U_PAR   equ U+192                       ; PA, PB, focus distance, aperture
U_FX    equ U+208                       ; fade, flash, cut flag, frame
U_TEXT  equ U+224                       ; row, count, 0..1, seconds
U_TXTP  equ U+240                       ; x, y, size, style
U_OUT   equ U+256                       ; active width, height, offset x, y
U_MISC  equ U+272                       ; scene id

hwnd:   resq 1
hdc:    resq 1
qpf:    resq 1
qpc0:   resq 1
qpc1:   resq 1
clock:  resq 1
fbo:    resd 1
pipe:   resd 1
vao:    resd 1
frame:  resd 1
lastshot: resd 1
outw:   resd 1                          ; output size
outh:   resd 1
inw:    resd 1                          ; internal render size
inh:    resd 1
quitflag: resd 1
progs:  resd NPROG
progu:  resd NPROG                      ; location of the uniform block U
texn:   resd NTEX
texw:   resd NTEX
texh:   resd NTEX
        alignb 8
strs:   resq 4
scenesrc: resq SCENES*2+16              ; string pointers in blob order
hwo:    resq 1
mmt:    resd 4
        alignb 8
whdr:   resb 48
msg:    resb 64
wc:     resb 80
bmi:    resb 48
dibbits: resq 1
rnd:    resb 65536
shaders: resb 1<<20                     ; unpacked shader text
        alignb 16
noisebuf: resd 65536*4
env_log: resb (SONG_TICKS+4)*8          ; written by the synth: 8 bytes per 10 ms
synth_pos: resd 1                       ; samples rendered so far
        alignb 16
audio_buf: resd SONG_SAMPLES+4096       ; 16 bit stereo

; ================================================================ code
section .text

%ifndef DEV
; entered from the stub: rbx = LoadLibraryExA, rsi = GetProcAddress, stack aligned for calls
start:  sub     rsp, 0A0h
        mov     r12d, imp_names
        mov     edi, imp_slots
.dll:   mov     ecx, r12d
        xor     edx, edx
        mov     r8d, 800h               ; only from the system directory, never from ours
        call    rbx
        mov     rbp, rax
.fn:    inc     r12d                    ; next string
        cmp     byte [r12-1], 0
        jne     .fn
        cmp     byte [r12], 0
        je      .dllend
        mov     rcx, rbp
        mov     edx, r12d
        call    rsi
        stosq
        jmp     .fn
.dllend:
        inc     r12d
        cmp     byte [r12], 0
        jne     .dll
%else
start:  sub     rsp, 0A8h
%endif
        API     SetProcessDPIAware
        lea     rcx, [qpf]
        API     QueryPerformanceFrequency
%ifdef DEV
        call    dev_parse
        cmp     dword [dev_mode], 'w'
        je      dev_main.wav
        cmp     dword [dev_mode], 'p'
        je      dev_main.pack
%else
        mov     ecx, 80000003h          ; nobody touches a key for three minutes: keep the display on
        API     SetThreadExecutionState
        xor     ecx, ecx
        API     GetSystemMetrics
        mov     [outw], eax
        mov     ecx, 1
        API     GetSystemMetrics
        mov     [outh], eax
%endif
%ifdef SMOKE_W                          ; test run in a small window
        mov     dword [outw], SMOKE_W
        mov     dword [outh], SMOKE_H
%endif
        call    init_window
        call    init_gl
        call    init_text
%ifndef DEV
        ; the synth runs on its own core while the driver compiles shaders
        xor     ecx, ecx
        xor     edx, edx
        mov     r8d, synth_thread
        xor     r9d, r9d
        mov     [rsp+20h], r9
        mov     [rsp+28h], r9
        API     CreateThread
%else
        call    dev_load
%endif
        call    init_shaders
%ifdef DEV
        jmp     dev_main
%else
        call    pick_quality

        ; wait for the last sample
.wait:  mov     ecx, 10
        API     Sleep
        call    pump
        mov     ecx, [synth_pos]
        cmp     ecx, SONG_SAMPLES
        jb      .wait
%ifdef SMOKE
        mov     edi, audio_buf
        mov     ecx, SONG_SAMPLES
        xor     eax, eax
        rep     stosd
%endif
        call    play

        ; ---------------- main loop: the sound card is the master clock
        mov     ecx, qpc0
        API     QueryPerformanceCounter
        and     qword [clock], 0        ; smoothed time (double)
.loop:
        call    pump
        mov     ecx, qpc1
        API     QueryPerformanceCounter
        mov     rax, [qpc1]
        mov     rcx, rax
        sub     rax, [qpc0]
        mov     [qpc0], rcx
        cvtsi2sd xmm0, rax
        cvtsi2sd xmm1, qword [qpf]
        divsd   xmm0, xmm1
        addsd   xmm0, [clock]
        movsd   [clock], xmm0
        mov     dword [mmt], 2          ; TIME_SAMPLES
        mov     rcx, [hwo]
        mov     edx, mmt
        mov     r8d, 12
        API     waveOutGetPosition
        mov     edx, [mmt+4]
        test    eax, eax
        jz      .sound
        mov     ecx, 44100              ; no sound device: the clock runs on its own
        cvtsi2sd xmm0, ecx
        mulsd   xmm0, [clock]
        cvttsd2si edx, xmm0
.sound: mov     eax, edx
%ifdef SMOKE
        cmp     eax, SMOKE*44100
%else
        cmp     eax, SONG_SAMPLES-4410
%endif
        jae     .exit
        cvtsi2sd xmm0, rax
        mov     eax, 44100
        cvtsi2sd xmm1, eax
        divsd   xmm0, xmm1
        subsd   xmm0, [clock]
        mov     eax, __float32__(0.05)
        movd    xmm1, eax
        cvtss2sd xmm1, xmm1
        mulsd   xmm0, xmm1
        addsd   xmm0, [clock]
        movsd   [clock], xmm0
        cvtsd2ss xmm0, xmm0
        call    render_frame
        mov     rcx, [hdc]
        API     SwapBuffers
        jmp     .loop
.exit:  xor     ecx, ecx
%ifdef SMOKE
        mov     ecx, [inh]              ; report: internal height * 65536 + frames
        shl     ecx, 16
        add     ecx, [frame]
%endif
        API     ExitProcess
%endif

; ---------------------------------------------------------------- window
wndproc:
        cmp     edx, 2                  ; WM_DESTROY
        je      .quit
        cmp     edx, 100h               ; WM_KEYDOWN
        jne     .def
        cmp     r8d, 1Bh                ; VK_ESCAPE
        jne     .def
.quit:  xor     ecx, ecx
        sub     rsp, 28h
        API     ExitProcess
.def:   jmp     [imp_DefWindowProcA]

pump:   sub     rsp, 38h
.l:     mov     ecx, msg
        xor     edx, edx
        xor     r8d, r8d
        xor     r9d, r9d
        mov     dword [rsp+20h], 1      ; PM_REMOVE
        API     PeekMessageA
        test    eax, eax
        jz      .done
        mov     ecx, msg
        API     DispatchMessageA
        jmp     .l
.done:  add     rsp, 38h
        ret

init_window:
        sub     rsp, 68h
        mov     dword [wc], 20h         ; CS_OWNDC
        mov     eax, wndproc
        mov     [wc+8], rax
        xor     ecx, ecx
        API     GetModuleHandleA
        mov     [wc+24], rax
        mov     eax, s_title
        mov     [wc+64], rax
        mov     ecx, wc
        API     RegisterClassA
        xor     eax, eax
        mov     [rsp+20h], rax          ; x
        mov     [rsp+28h], rax          ; y
        mov     ecx, [outw]
        mov     [rsp+30h], rcx
        mov     ecx, [outh]
        mov     [rsp+38h], rcx
        mov     [rsp+40h], rax
        mov     [rsp+48h], rax
        mov     rcx, [wc+24]
        mov     [rsp+50h], rcx
        mov     [rsp+58h], rax
%ifdef DEV
        mov     r9d, 80000000h          ; WS_POPUP, never shown
        xor     ecx, ecx
%else
%ifdef SMOKE_W
        mov     r9d, 90000000h          ; WS_POPUP | WS_VISIBLE, maximized would cover the screen
%else
        mov     r9d, 91000000h          ; WS_POPUP | WS_VISIBLE | WS_MAXIMIZE
%endif
        mov     ecx, 8                  ; WS_EX_TOPMOST
%endif
        mov     edx, s_title
        mov     r8d, edx
        API     CreateWindowExA
        mov     [hwnd], rax
        mov     rcx, rax
        API     GetDC
        mov     [hdc], rax
        mov     rcx, rax
        mov     edx, pfd
        API     ChoosePixelFormat
        mov     rcx, [hdc]
        mov     edx, eax
        mov     r8d, pfd
        API     SetPixelFormat
        mov     rcx, [hdc]
        API     wglCreateContext
        mov     rcx, [hdc]
        mov     rdx, rax
        API     wglMakeCurrent
%ifndef DEV
        xor     ecx, ecx
        API     ShowCursor
%endif
        add     rsp, 68h
        ret

; ---------------------------------------------------------------- GL setup
load_pfn:                               ; rbx = names, rdi = slots
        push    rbx
        push    rdi
        sub     rsp, 28h
.l:     mov     rcx, rbx
        API     wglGetProcAddress
        test    rax, rax
        jz      no_gl
        stosq
.skip:  inc     rbx
        cmp     byte [rbx-1], 0
        jne     .skip
        cmp     byte [rbx], 0
        jne     .l
        add     rsp, 28h
        pop     rdi
        pop     rbx
        ret
no_gl:                                  ; jumped to, stack is aligned
%ifndef DEV
        mov     ecx, 1
        API     ShowCursor
        mov     rcx, [hwnd]
        mov     edx, s_nogl
        mov     r8d, s_title
        mov     r9d, 10h                ; error icon
        API     MessageBoxA
%endif
        mov     ecx, 1
        API     ExitProcess

init_gl:
        push    rbx
        push    rdi
        push    rsi
        sub     rsp, 30h
        ; wglCreateContext stops at 2.1 on macOS, newer versions have to be asked for
        mov     ebx, pfn_context
        mov     edi, pfn_slot0
        call    load_pfn
        mov     rcx, [hdc]
        xor     edx, edx
        mov     r8d, ctxattr
        GL      wglCreateContextAttribsARB
        test    rax, rax
        jz      no_gl
        mov     rcx, [hdc]
        mov     rdx, rax
        API     wglMakeCurrent
        mov     ebx, pfn_names
        mov     edi, pfn_slots
        call    load_pfn
%ifdef DEV
        mov     ebx, pfn_names2
        mov     edi, pfn_slots2
        call    load_pfn
%endif
        mov     ecx, 1
        GL      wglSwapIntervalEXT
        mov     ecx, 1
        mov     edx, fbo
        GL      glGenFramebuffers
        mov     ecx, 1
        mov     edx, pipe
        GL      glGenProgramPipelines
        mov     ecx, [pipe]
        GL      glBindProgramPipeline
        mov     ecx, 1
        mov     edx, vao
        GL      glGenVertexArrays
        mov     ecx, [vao]
        GL      glBindVertexArray
        mov     ecx, NTEX
        mov     edx, texn
        API     glGenTextures

        ; random lattice for the noise functions: R = h(x,y), G = h(x-37,y-239), B, A free
        mov     eax, 2463534242
        xor     ecx, ecx
.rnd:   call    xorshift
        mov     edx, eax
        shr     edx, 13
        mov     [rnd+rcx], dl
        inc     cx
        jnz     .rnd
        mov     edi, noisebuf
        LF      xmm1, 0.00392156862745
.nz:    movzx   edx, byte [rnd+rcx]
        call    .put
        mov     edx, ecx                ; dl = x, dh = y, each wraps on its own
        sub     dl, 37
        sub     dh, 239
        call    .fetch
        mov     edx, ecx
        add     dx, 113+71*256
        call    .fetch
        mov     edx, ecx
        add     dx, 199+157*256
        call    .fetch
        inc     cx
        jnz     .nz
        mov     ecx, T_NOISE
        mov     edx, 256
        mov     r8d, edx
        mov     r9d, GL_RGBA32F
        mov     eax, noisebuf
        call    make_tex
        mov     r8d, GL_REPEAT
        call    set_wrap

        add     rsp, 30h
        pop     rsi
        pop     rdi
        pop     rbx
        ret
.fetch: movzx   edx, byte [rnd+rdx]
.put:   cvtsi2ss xmm0, edx
        mulss   xmm0, xmm1
        movss   [rdi], xmm0
        add     edi, 4
        ret

xorshift:                               ; eax = next state
        mov     edx, eax
        shl     edx, 13
        xor     eax, edx
        mov     edx, eax
        shr     edx, 17
        xor     eax, edx
        mov     edx, eax
        shl     edx, 5
        xor     eax, edx
        ret

; ecx = index, edx = width, r8d = height, r9d = internal format, rax = pixels (float rgba) or 0
make_tex:
        push    rbx
        sub     rsp, 50h
        mov     [texw+rcx*4], edx
        mov     [texh+rcx*4], r8d
        mov     [rsp+40h], rax
        mov     [rsp+20h], r8d
        mov     [rsp+48h], edx
        mov     [rsp+4Ch], r9d
        mov     ebx, ecx
        add     ecx, GL_TEXTURE0
        GL      glActiveTexture
        mov     ecx, GL_TEXTURE_2D
        mov     edx, [texn+rbx*4]
        API     glBindTexture
        mov     ecx, GL_TEXTURE_2D
        xor     edx, edx
        mov     [rsp+28h], edx
        mov     dword [rsp+30h], GL_RGBA
        mov     dword [rsp+38h], GL_FLOAT
        mov     r8d, [rsp+4Ch]
        mov     r9d, [rsp+48h]
        API     glTexImage2D
        mov     ecx, GL_TEXTURE_2D
        mov     edx, GL_TEXTURE_MIN_FILTER
        mov     r8d, GL_LINEAR
        API     glTexParameteri
        mov     r8d, GL_CLAMP_TO_EDGE
        call    set_wrap
        add     rsp, 50h
        pop     rbx
        ret
set_wrap:                               ; r8d = mode
        push    rbx
        sub     rsp, 20h
        mov     ebx, r8d
        mov     ecx, GL_TEXTURE_2D
        mov     edx, GL_TEXTURE_WRAP_S
        API     glTexParameteri
        mov     ecx, GL_TEXTURE_2D
        mov     edx, GL_TEXTURE_WRAP_T
        mov     r8d, ebx
        API     glTexParameteri
        add     rsp, 20h
        pop     rbx
        ret

; all render targets for internal size inw x inh
make_targets:
        push    rbx
        sub     rsp, 20h
        mov     ebx, T_SCENE
.l:     mov     ecx, ebx
        mov     edx, [inw]
        mov     r8d, [inh]
        cmp     ebx, T_BLOOM
        jb      .full
        sub     ecx, T_BLOOM-1
        shr     edx, cl
        shr     r8d, cl
        inc     edx
        inc     r8d
        mov     ecx, ebx
.full:  mov     r9d, GL_RGBA16F
        xor     eax, eax
        call    make_tex
        inc     ebx
        cmp     ebx, T_BLOOM+BLOOMS
        jb      .l
%ifdef DEV
        mov     ecx, T_OUT
        mov     edx, [outw]
        mov     r8d, [outh]
        mov     r9d, GL_RGBA8
        xor     eax, eax
        call    make_tex
%endif
        ; active picture: 2.39:1 inside the output
        cvtsi2ss xmm0, dword [outw]
        cvtsi2ss xmm1, dword [outh]
        LF      xmm2, 2.39
        movaps  xmm3, xmm0
        divss   xmm3, xmm2              ; height from width
        movaps  xmm4, xmm1
        mulss   xmm4, xmm2              ; width from height
        movaps  xmm5, xmm0
        minss   xmm5, xmm4
        movaps  xmm2, xmm1
        minss   xmm2, xmm3
        roundss xmm5, xmm5, 0
        roundss xmm2, xmm2, 0
        movss   [U_OUT], xmm5
        movss   [U_OUT+4], xmm2
        LF      xmm3, 0.5
        subss   xmm0, xmm5
        mulss   xmm0, xmm3
        subss   xmm1, xmm2
        mulss   xmm1, xmm3
        roundss xmm0, xmm0, 1
        roundss xmm1, xmm1, 1
        movss   [U_OUT+8], xmm0
        movss   [U_OUT+12], xmm1
        mov     dword [lastshot], -1
        add     rsp, 20h
        pop     rbx
        ret

; ecx = internal height -> inw/inh (2.39:1, even)
set_internal:
        cvtsi2ss xmm0, ecx
        mov     [inh], ecx
        LF      xmm1, 2.39
        mulss   xmm0, xmm1
        cvtss2si eax, xmm0
        and     eax, -2
        mov     [inw], eax
        jmp     make_targets

; ---------------------------------------------------------------- text atlas via GDI
TEXTSIZE equ 4096                       ; 16 rows
init_text:
        push    rbx
        push    rsi
        push    rdi
        push    r12
        push    r13
        sub     rsp, 80h
        xor     ecx, ecx
        API     CreateCompatibleDC
        mov     r12, rax
        mov     dword [bmi], 40
        mov     dword [bmi+4], TEXTSIZE
        mov     dword [bmi+8], TEXTSIZE ; bottom-up: row 0 ends at v = 1
        mov     dword [bmi+12], 200001h
        xor     eax, eax
        mov     rcx, r12
        mov     edx, bmi
        xor     r8d, r8d
        mov     r9d, dibbits
        mov     [rsp+20h], rax
        mov     [rsp+28h], rax
        API     CreateDIBSection
        mov     rcx, r12
        mov     rdx, rax
        API     SelectObject
        mov     rcx, r12
        mov     edx, 0FFFFFFh
        API     SetTextColor
        mov     rcx, r12
        xor     edx, edx
        API     SetBkColor
        mov     rcx, r12
        mov     edx, 6                  ; TA_CENTER
        API     SetTextAlign
        mov     esi, texts
        xor     edi, edi                ; y
.row:   movzx   ebx, byte [rsi]
        inc     esi
        cmp     bl, 0FFh
        je      .upload
        push    rdi
        sub     rsp, 8+80h
        lea     rdi, [rsp+20h]
        xor     eax, eax
        mov     ecx, 11
        rep     stosq
        mov     dword [rsp+20h], 400    ; weight
        mov     dword [rsp+40h], 1      ; charset default
        mov     dword [rsp+58h], 4      ; antialiased
        mov     eax, [fonts+rbx*4]
        mov     [rsp+68h], rax
        mov     ecx, TEXTSIZE*59/1024   ; a little less than a row
        xor     edx, edx
        xor     r8d, r8d
        xor     r9d, r9d
        API     CreateFontA
        mov     rcx, r12
        mov     rdx, rax
        API     SelectObject
        add     rsp, 8+80h
        pop     rdi
        mov     r13d, esi
        or      ecx, -1
.len:   inc     ecx
        lodsb
        test    al, al
        jnz     .len
        mov     [rsp+20h], ecx
        mov     rcx, r12
        mov     edx, TEXTSIZE/2
        mov     r8d, edi
        mov     r9d, r13d
        API     TextOutA
        add     edi, TEXTSIZE/16
        jmp     .row
.upload:
        mov     ecx, T_TEXT
        mov     edx, 8                  ; allocate and set parameters
        mov     r8d, edx
        mov     r9d, GL_RGBA8
        xor     eax, eax
        call    make_tex
        mov     ecx, GL_TEXTURE_2D
        xor     edx, edx
        mov     r8d, GL_RGBA8
        mov     r9d, TEXTSIZE
        mov     [rsp+20h], r9d
        mov     [rsp+28h], edx
        mov     dword [rsp+30h], GL_BGRA
        mov     dword [rsp+38h], GL_UNSIGNED_BYTE
        mov     rax, [dibbits]
        mov     [rsp+40h], rax
        API     glTexImage2D
        mov     ecx, GL_TEXTURE_2D
        GL      glGenerateMipmap
        mov     ecx, GL_TEXTURE_2D
        mov     edx, GL_TEXTURE_MIN_FILTER
        mov     r8d, GL_LINEAR_MIPMAP_LINEAR
        API     glTexParameteri
        add     rsp, 80h
        pop     r13
        pop     r12
        pop     rdi
        pop     rsi
        pop     rbx
        ret

; ---------------------------------------------------------------- shaders
; blob: common 0 vs 0 pvs_main 0 pfs 0 taa 0 dof 0 down 0 up 0 final 0 { scene fs 0 particle fn 0 } * 8
S_COMMON equ 0
S_VS     equ 1
S_PMAIN  equ 2
S_PFS    equ 3
S_SCENE  equ 9

init_shaders:
        push    rbx
        push    rsi
        push    rdi
        sub     rsp, 30h
        ; split the blob
        mov     esi, shaders
        mov     edi, scenesrc
        mov     ecx, S_SCENE+2*SCENES
.split: mov     [rdi], rsi
        add     edi, 8
.sk:    lodsb
        test    al, al
        jnz     .sk
        loop    .split

        xor     ebx, ebx
.prog:
%ifdef DEV
        call    dev_wants
        jnc     .next
%endif
        mov     rax, [scenesrc]
        mov     [strs], rax
        mov     ecx, GL_FRAGMENT_SHADER
        mov     edx, 2                  ; string count
        lea     eax, [rbx+2]            ; P_PFS.. map to S_PFS..
        test    ebx, ebx
        jz      .vs
        cmp     ebx, P_SCENE
        jb      .get
        test    bl, 1                   ; P_SCENE is odd: odd = fragment, even = particles
        jnz     .get
        inc     edx
        mov     r8, [scenesrc+S_PMAIN*8]
        mov     [strs+16], r8
        inc     ecx                     ; GL_VERTEX_SHADER
        jmp     .get
.vs:    dec     eax
        inc     ecx
.get:   mov     rax, [scenesrc+rax*8]
        mov     [strs+8], rax
        mov     r8d, strs
        GL      glCreateShaderProgramv
        mov     [progs+rbx*4], eax
%ifdef DEV
        call    dev_log
%endif
        ; a name the program does not use has location -1, which GL ignores
        mov     ecx, [progs+rbx*4]
        mov     edx, s_uni
        GL      glGetUniformLocation
        mov     [progu+rbx*4], eax
        mov     esi, samplers
.smp:   movzx   edi, byte [rsi]
        inc     esi
        mov     ecx, [progs+rbx*4]
        mov     edx, esi
        GL      glGetUniformLocation
        mov     ecx, [progs+rbx*4]
        mov     edx, eax
        mov     r8d, edi
        GL      glProgramUniform1i
.smn:   lodsb
        test    al, al
        jnz     .smn
        cmp     byte [rsi], 0FFh
        jne     .smp
.next:
%ifndef DEV
        lea     ecx, [rbx+1]
        call    progress
%endif
        inc     ebx
        cmp     ebx, NPROG
        jb      .prog
        add     rsp, 30h
        pop     rdi
        pop     rsi
        pop     rbx
        ret

%ifndef DEV
; loading bar: a candle-coloured line, ecx = finished programs
progress:
        push    rbx
        sub     rsp, 20h
        mov     ebx, ecx
        xor     ecx, ecx
        xor     edx, edx
        mov     r8d, [outw]
        mov     r9d, [outh]
        API     glViewport
        xorps   xmm0, xmm0
        xorps   xmm1, xmm1
        xorps   xmm2, xmm2
        xorps   xmm3, xmm3
        API     glClearColor
        mov     ecx, GL_COLOR_BUFFER_BIT
        API     glClear
        mov     ecx, GL_SCISSOR_TEST
        API     glEnable
        mov     eax, [outw]
        shr     eax, 1
        mul     ebx
        mov     ecx, NPROG
        div     ecx
        mov     r8d, eax
        mov     ecx, [outw]
        shr     ecx, 2
        mov     edx, [outh]
        shr     edx, 1
        mov     r9d, 3
        API     glScissor
        LF      xmm0, 1.0
        LF      xmm1, 0.62
        LF      xmm2, 0.22
        movaps  xmm3, xmm0
        API     glClearColor
        mov     ecx, GL_COLOR_BUFFER_BIT
        API     glClear
        mov     ecx, GL_SCISSOR_TEST
        API     glDisable
        mov     rcx, [hdc]
        API     SwapBuffers
        call    pump
        add     rsp, 20h
        pop     rbx
        ret
%endif

; ---------------------------------------------------------------- drawing
; edx = destination texture index (0 = window)
set_target:
        push    rbx
        sub     rsp, 30h
        mov     ebx, edx
        mov     ecx, GL_FRAMEBUFFER
        xor     edx, edx
        test    ebx, ebx
        jz      .win
        mov     edx, [fbo]
        GL      glBindFramebuffer
        mov     ecx, GL_FRAMEBUFFER
        mov     edx, GL_COLOR_ATTACHMENT0
        mov     r8d, GL_TEXTURE_2D
        mov     r9d, [texn+rbx*4]
        mov     dword [rsp+20h], 0
        GL      glFramebufferTexture2D
        mov     r8d, [texw+rbx*4]
        mov     r9d, [texh+rbx*4]
        jmp     .vp
.win:   GL      glBindFramebuffer
        mov     r8d, [outw]
        mov     r9d, [outh]
.vp:    xor     ecx, ecx
        xor     edx, edx
        API     glViewport
        add     rsp, 30h
        pop     rbx
        ret

; ecx = program index, edx = pipeline stage bit
use_prog:
        push    rbx
        sub     rsp, 20h
        mov     ebx, ecx
        mov     ecx, [pipe]
        mov     r8d, [progs+rbx*4]
        GL      glUseProgramStages
        mov     ecx, [progs+rbx*4]
        mov     edx, [progu+rbx*4]
        mov     r8d, NU
        mov     r9d, U
        GL      glProgramUniform4fv
%ifdef DEV
        API     glGetError              ; programs without uniforms complain, that is fine
%endif
        add     rsp, 20h
        pop     rbx
        ret

; ecx = fragment program index, edx = destination
draw_pass:
        push    rbx
        sub     rsp, 20h
        mov     ebx, ecx
        call    set_target
        mov     ecx, P_VS
        mov     edx, 1
        call    use_prog
        mov     ecx, ebx
        mov     edx, 2
        call    use_prog
        mov     ecx, GL_TRIANGLES
        xor     edx, edx
        mov     r8d, 3
        API     glDrawArrays
        add     rsp, 20h
        pop     rbx
        ret

; bind texture index edx to unit ecx
bind_unit:
        push    rbx
        sub     rsp, 20h
        mov     ebx, edx
        add     ecx, GL_TEXTURE0
        GL      glActiveTexture
        mov     ecx, GL_TEXTURE_2D
        mov     edx, [texn+rbx*4]
        API     glBindTexture
        add     rsp, 20h
        pop     rbx
        ret

; xmm0 = time in seconds
render_frame:
        push    rbx
        push    rsi
        push    rdi
        sub     rsp, 20h
        call    update
        cvttss2si esi, [U_MISC]         ; scene id

        lea     ecx, [P_SCENE+rsi*2]
        mov     edx, T_SCENE
        call    draw_pass

        ; temporal anti-aliasing, history ping-pong between textures 3 and 4
        mov     ebx, [frame]
        and     ebx, 1
        mov     ecx, T_HIST
        lea     edx, [rbx+T_HIST]
        call    bind_unit
        xor     ebx, 1
        mov     ecx, P_TAA
        lea     edx, [rbx+T_HIST]
        call    draw_pass
        mov     ecx, T_CUR
        lea     edx, [rbx+T_HIST]
        call    bind_unit

        mov     ecx, P_DOF
        mov     edx, T_POST
        call    draw_pass

        ; particles, additive
        mov     ebx, [particles+rsi*4]
        test    ebx, ebx
        jz      .nopart
        mov     ecx, GL_BLEND
        API     glEnable
        mov     ecx, GL_ONE
        mov     edx, ecx
        API     glBlendFunc
        lea     ecx, [P_SCENE+1+rsi*2]
        mov     edx, 1
        call    use_prog
        mov     ecx, P_PFS
        mov     edx, 2
        call    use_prog
        mov     ecx, GL_TRIANGLES
        xor     edx, edx
        imul    r8d, ebx, 6
        API     glDrawArrays
        mov     ecx, GL_BLEND
        API     glDisable
.nopart:
        ; bloom: down the chain, then back up additively
        mov     ebx, T_BLOOM
        mov     edi, T_POST
.down:  mov     ecx, T_SRC
        mov     edx, edi
        call    bind_unit
        mov     ecx, P_DOWN
        mov     edx, ebx
        call    draw_pass
        mov     edi, ebx
        inc     ebx
        cmp     ebx, T_BLOOM+BLOOMS
        jb      .down
        mov     ecx, GL_BLEND
        API     glEnable
        mov     ecx, GL_ONE
        mov     edx, ecx
        API     glBlendFunc
        mov     ebx, T_BLOOM+BLOOMS-1
.up:    mov     ecx, T_SRC
        mov     edx, ebx
        call    bind_unit
        dec     ebx
        mov     ecx, P_UP
        mov     edx, ebx
        call    draw_pass
        cmp     ebx, T_BLOOM
        ja      .up
        mov     ecx, GL_BLEND
        API     glDisable

        mov     ecx, P_FINAL
%ifdef DEV
        mov     edx, T_OUT
%else
        xor     edx, edx
%endif
        call    draw_pass
        inc     dword [frame]
        add     rsp, 20h
        pop     rdi
        pop     rsi
        pop     rbx
        ret

; ---------------------------------------------------------------- per-frame state
; helpers on xyz in xmm registers
normalize:                              ; xmm0 -> xmm0, clobbers xmm1
        movaps  xmm1, xmm0
        dpps    xmm1, xmm1, 7Fh
        sqrtps  xmm1, xmm1
        divps   xmm0, xmm1
        ret
cross:                                  ; xmm0 x xmm1 -> xmm0, clobbers xmm1 xmm2
        movaps  xmm2, xmm0
        pshufd  xmm0, xmm0, 11001001b   ; a.yzx
        mulps   xmm0, xmm1
        pshufd  xmm1, xmm1, 11001001b
        mulps   xmm1, xmm2
        subps   xmm1, xmm0
        pshufd  xmm0, xmm1, 11001001b
        ret
lerp:                                   ; [rcx], [rdx], weight xmm7 (splat) -> xmm0, clobbers xmm1
        movups  xmm0, [rcx]
        movups  xmm1, [rdx]
        subps   xmm1, xmm0
        mulps   xmm1, xmm7
        addps   xmm0, xmm1
        ret
sincos:                                 ; xmm0 -> xmm0 = sin, xmm1 = cos
        push    rax
        movss   [rsp], xmm0
        fld     dword [rsp]
        fsincos
        fstp    dword [rsp+4]
        fstp    dword [rsp]
        movss   xmm0, [rsp]
        movss   xmm1, [rsp+4]
        pop     rax
        ret

; xmm0 = time in seconds; fills U
update:
        push    rbx
        push    rsi
        push    rdi
        sub     rsp, 40h
        cvtsi2ss xmm1, dword [inw]
        movss   [U_RES], xmm1
        cvtsi2ss xmm1, dword [inh]
        movss   [U_RES+4], xmm1
        movss   [U_TIME], xmm0
        movaps  xmm8, xmm0

        ; envelopes logged by the synth, 100 Hz, interpolated
        LF      xmm1, 100.0
        mulss   xmm1, xmm0
        cvttss2si ecx, xmm1
        cvtsi2ss xmm2, ecx
        subss   xmm1, xmm2
        shufps  xmm1, xmm1, 0
        LF      xmm5, 0.00392156862745
        shufps  xmm5, xmm5, 0
        cmp     ecx, SONG_TICKS
        jae     .noenv
        lea     ecx, [env_log+rcx*8]
        xor     edx, edx
.env:   pmovzxbd xmm3, [rcx+rdx]
        pmovzxbd xmm4, [rcx+rdx+8]
        cvtdq2ps xmm3, xmm3
        cvtdq2ps xmm4, xmm4
        subps   xmm4, xmm3
        mulps   xmm4, xmm1
        addps   xmm3, xmm4
        mulps   xmm3, xmm5
        movaps  [U_ENV+rdx*4], xmm3
        add     edx, 4
        cmp     edx, 8
        jb      .env
.noenv:
        ; ---------------- find the shot
        LF      xmm9, 2.5
        mulss   xmm8, xmm9              ; beat
        movss   [U_BEAT], xmm8
        mov     esi, shots
        xorps   xmm2, xmm2              ; shot start
        or      r10d, -1                ; current scene
        xor     r11d, r11d              ; shot index inside the scene
.find:  movzx   eax, byte [rsi+SH.scene]
        cmp     eax, r10d
        je      .same
        mov     r10d, eax
        movaps  xmm3, xmm2              ; scene start
        xor     r11d, r11d
.same:  movaps  xmm4, xmm2
        addss   xmm4, [rsi]             ; shot end
        comiss  xmm8, xmm4
        jb      .found
        lea     eax, [rsi+SH_size]
        cmp     eax, shots_end
        jae     .found
        mov     esi, eax
        movaps  xmm2, xmm4
        inc     r11d
        jmp     .find
.found:
        mov     edi, esi                ; scene end
        movaps  xmm5, xmm4
.send:  add     edi, SH_size
        cmp     edi, shots_end
        jae     .gotend
        cmp     [rdi+SH.scene], r10b
        jne     .gotend
        addss   xmm5, [rdi]
        jmp     .send
.gotend:
        cvtsi2ss xmm0, r10d
        movss   [U_MISC], xmm0
        cvtsi2ss xmm0, r11d
        movss   [U_SHOT+12], xmm0
        ; scene progress / time
        movaps  xmm0, xmm8
        subss   xmm0, xmm3
        movaps  xmm1, xmm0
        subss   xmm5, xmm3
        divss   xmm1, xmm5
        movss   [U_CAM+60], xmm1
        divss   xmm0, xmm9
        movss   [U_SHOT+8], xmm0
        ; shot progress / time
        movaps  xmm10, xmm8
        subss   xmm10, xmm2             ; beats into the shot
        movaps  xmm11, xmm4
        subss   xmm11, xmm8             ; beats left
        movaps  xmm0, xmm10
        divss   xmm0, xmm9
        movss   [U_SHOT], xmm0
        movaps  xmm7, xmm10
        divss   xmm7, [rsi]
        LF      xmm6, 1.0
        minss   xmm7, xmm6
        movss   [U_SHOT+4], xmm7
        test    byte [rsi+SH.scene+1], 1
        jz      .linear
        movaps  xmm0, xmm7              ; smoothstep
        addss   xmm0, xmm0
        LF      xmm1, 3.0
        subss   xmm1, xmm0
        mulss   xmm1, xmm7
        mulss   xmm7, xmm1
.linear:
        shufps  xmm7, xmm7, 0

        ; ---------------- fade, flash
        movaps  xmm0, xmm6
        movss   xmm1, [rsi+SH.fin]
        xorps   xmm3, xmm3
        comiss  xmm1, xmm3
        jbe     .nofin
        movaps  xmm0, xmm10
        divss   xmm0, xmm1
.nofin: movaps  xmm2, xmm6
        movss   xmm1, [rsi+SH.fout]
        comiss  xmm1, xmm3
        jbe     .nofout
        movaps  xmm2, xmm11
        divss   xmm2, xmm1
.nofout:
        minss   xmm0, xmm2
        minss   xmm0, xmm6
        maxss   xmm0, xmm3
        movss   [U_FX], xmm0
        movaps  xmm0, xmm10             ; flash / (1 + 8 b^2)
        mulss   xmm0, xmm0
        LF      xmm1, 8.0
        mulss   xmm0, xmm1
        addss   xmm0, xmm6
        movss   xmm1, [rsi+SH.flash]
        divss   xmm1, xmm0
        movss   [U_FX+4], xmm1
        cvtsi2ss xmm0, dword [frame]
        movss   [U_FX+12], xmm0

        ; ---------------- parameters: pairs (from,to) laid out next to each other
        movups  xmm0, [rsi+SH.a0]       ; a0 a1 b0 b1
        movaps  xmm1, xmm0
        shufps  xmm0, xmm0, 10001000b   ; a0 b0
        shufps  xmm1, xmm1, 11011101b   ; a1 b1
        subps   xmm1, xmm0
        mulps   xmm1, xmm7
        addps   xmm0, xmm1
        movlps  [U_PAR], xmm0
        movss   xmm0, [rsi+SH.fd1]
        subss   xmm0, [rsi+SH.fd0]
        mulss   xmm0, xmm7
        addss   xmm0, [rsi+SH.fd0]
        movss   [U_PAR+8], xmm0
        mov     eax, [rsi+SH.aper]
        mov     [U_PAR+12], eax

        ; ---------------- camera
        movaps  xmm0, [U_CAM]           ; last frame becomes the previous camera
        movaps  xmm1, [U_CAM+16]
        movaps  xmm2, [U_CAM+32]
        movaps  xmm3, [U_CAM+48]
        movaps  [U_PREV], xmm0
        movaps  [U_PREV+16], xmm1
        movaps  [U_PREV+32], xmm2
        movaps  [U_PREV+48], xmm3

        lea     rcx, [rsi+SH.pos0]
        lea     rdx, [rsi+SH.pos1]
        call    lerp
        movaps  xmm12, xmm0
        lea     rcx, [rsi+SH.pos1]
        lea     rdx, [rsi+SH.pos2]
        call    lerp
        subps   xmm0, xmm12
        mulps   xmm0, xmm7
        addps   xmm12, xmm0             ; position
        lea     rcx, [rsi+SH.tgt0]
        lea     rdx, [rsi+SH.tgt1]
        call    lerp
        movaps  xmm13, xmm0             ; target

        ; shake: three detuned sines on the target, amplitude = shake * kick
        movss   xmm14, [rsi+SH.shake]
        mulss   xmm14, [U_ENV]
        movss   xmm15, [U_TIME]
        LF      xmm0, 71.0
        mulss   xmm0, xmm15
        call    sincos
        movss   [rsp+20h], xmm0
        LF      xmm0, 93.0
        mulss   xmm0, xmm15
        call    sincos
        movss   [rsp+24h], xmm0
        movss   [rsp+28h], xmm1
        mov     dword [rsp+2Ch], 0
        shufps  xmm14, xmm14, 0
        mulps   xmm14, [rsp+20h]
        addps   xmm13, xmm14

        movaps  xmm0, xmm13
        subps   xmm0, xmm12
        call    normalize
        movaps  xmm13, xmm0             ; forward
        xorps   xmm1, xmm1
        insertps xmm1, [one], 10h       ; world up
        call    cross
        call    normalize
        movaps  xmm14, xmm0             ; right
        movaps  xmm1, xmm13
        call    cross
        movaps  xmm15, xmm0             ; up
        movss   xmm0, [rsi+SH.roll1]
        subss   xmm0, [rsi+SH.roll0]
        mulss   xmm0, xmm7
        addss   xmm0, [rsi+SH.roll0]
        call    sincos
        shufps  xmm0, xmm0, 0
        shufps  xmm1, xmm1, 0
        movaps  xmm2, xmm14
        mulps   xmm2, xmm1
        movaps  xmm3, xmm15
        mulps   xmm3, xmm0
        addps   xmm2, xmm3              ; right' = c r + s u
        mulps   xmm15, xmm1
        mulps   xmm14, xmm0
        subps   xmm15, xmm14            ; up' = c u - s r

        movss   xmm0, [rsi+SH.foc1]
        subss   xmm0, [rsi+SH.foc0]
        mulss   xmm0, xmm7
        addss   xmm0, [rsi+SH.foc0]
        insertps xmm12, xmm0, 30h
        movaps  [U_CAM], xmm12
        mov     eax, [frame]
        and     eax, 7
        insertps xmm2, [halton+rax*8], 30h
        insertps xmm15, [halton+rax*8+4], 30h
        movaps  [U_CAM+16], xmm2
        movaps  [U_CAM+32], xmm15
        insertps xmm13, [U_CAM+60], 30h
        movaps  [U_CAM+48], xmm13

        ; a cut has no history and no motion blur
        xor     eax, eax
        cmp     esi, [lastshot]
        mov     [lastshot], esi
        je      .nocut
        movaps  [U_PREV], xmm12
        movaps  [U_PREV+16], xmm2
        movaps  [U_PREV+32], xmm15
        movaps  [U_PREV+48], xmm13
        mov     eax, [one]
.nocut: mov     [U_FX+8], eax

        ; ---------------- text cue
        mov     dword [U_TEXT+4], 0
        mov     ecx, cues
.cue:   movaps  xmm0, xmm8
        subss   xmm0, [rcx]
        xorps   xmm1, xmm1
        comiss  xmm0, xmm1
        jb      .nextcue
        comiss  xmm0, [rcx+4]
        jae     .nextcue
        movlps  xmm1, [rcx+8]
        movlps  [U_TEXT], xmm1
        movaps  xmm1, xmm0
        divss   xmm0, [rcx+4]
        movss   [U_TEXT+8], xmm0
        divss   xmm1, xmm9
        movss   [U_TEXT+12], xmm1
        movups  xmm1, [rcx+16]
        movaps  [U_TXTP], xmm1
.nextcue:
        add     ecx, 32
        cmp     ecx, cues_end
        jb      .cue

        add     rsp, 40h
        pop     rdi
        pop     rsi
        pop     rbx
        ret

section .data
        align 4, db 0
one:    dd 1.0
particles:                              ; sprites per scene
%include "particles.inc"
section .text

%ifndef DEV
; ---------------------------------------------------------------- automatic resolution
; Render every scene once at 720 lines and scale so the slowest one fits in a 60 Hz frame.
pick_quality:
        push    rbx
        push    rsi
        push    rdi
        sub     rsp, 20h
        mov     ecx, 720
        call    set_internal
        mov     esi, shots
        xorps   xmm12, xmm12            ; beat
        xorps   xmm13, xmm13            ; slowest, seconds
.shot:  movss   xmm14, [rsi]
        LF      xmm0, 0.5
        mulss   xmm0, xmm14
        addss   xmm0, xmm12
        LF      xmm1, 0.4
        mulss   xmm0, xmm1
        movaps  xmm15, xmm0
        addss   xmm12, xmm14
        mov     ebx, 2                  ; first run warms the driver up
.run:   call    pump
        movss   [tq_t], xmm15
        movss   [tq_b], xmm12
        movss   [tq_m], xmm13
        mov     ecx, qpc0
        API     QueryPerformanceCounter
        movss   xmm0, [tq_t]
        call    render_frame
        API     glFinish
        mov     ecx, qpc1
        API     QueryPerformanceCounter
        movss   xmm15, [tq_t]
        movss   xmm12, [tq_b]
        movss   xmm13, [tq_m]
        dec     ebx
        jnz     .run
        mov     rax, [qpc1]
        sub     rax, [qpc0]
        cvtsi2ss xmm0, rax
        cvtsi2ss xmm1, qword [qpf]
        divss   xmm0, xmm1
        maxss   xmm13, xmm0
        add     esi, SH_size
        cmp     esi, shots_end
        jb      .shot
        LF      xmm0, 0.013
        divss   xmm0, xmm13
        sqrtss  xmm0, xmm0
        LF      xmm1, 720.0
        mulss   xmm0, xmm1
        LF      xmm1, 400.0
        maxss   xmm0, xmm1
        minss   xmm0, [U_OUT+4]
        cvtss2si ecx, xmm0
        and     ecx, -2
        call    set_internal
        mov     dword [frame], 0
        add     rsp, 20h
        pop     rdi
        pop     rsi
        pop     rbx
        ret
section .bss
tq_t:   resd 1
tq_b:   resd 1
tq_m:   resd 1
section .text

; ---------------------------------------------------------------- audio output
play:   sub     rsp, 38h
        mov     ecx, hwo
        or      edx, -1                 ; WAVE_MAPPER
        mov     r8d, wfx
        xor     r9d, r9d
        mov     [rsp+20h], r9
        mov     [rsp+28h], r9
        API     waveOutOpen
        mov     eax, audio_buf
        mov     [whdr], rax
        mov     dword [whdr+8], SONG_SAMPLES*4
        mov     rcx, [hwo]
        mov     edx, whdr
        mov     r8d, 48
        API     waveOutPrepareHeader
        mov     rcx, [hwo]
        mov     edx, whdr
        mov     r8d, 48
        API     waveOutWrite
        add     rsp, 38h
        ret

synth_thread:
        sub     rsp, 28h
        call    synth_render
        xor     eax, eax
        add     rsp, 28h
        ret

%endif
%include "synth.asm"
%ifdef DEV
%include "unpack.asm"
%include "dev.asm"
%endif

; ================================================================ tail
section .text
        align 512, db 0
text_end:
section .data
        align 512, db 0
data_end:
section .bss
        alignb 4096
bss_end:
