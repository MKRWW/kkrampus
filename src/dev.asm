; dev.asm - headless test harness, only in development builds
;   kkrampus_dev s W H t0 dt n    n frames as f0000.bmp.. (times in ms)
;   kkrampus_dev b W H t0 dt n    GPU+CPU time per frame
;   kkrampus_dev v W H t0 fps n  n consecutive frames, raw BGR bottom-up to stdout, messages to stderr;
;                                 W must be a multiple of 4
;   kkrampus_dev p                pack in.bin to out.pak and check that it unpacks
;   kkrampus_dev w                render the track to track.wav, envelopes to env.bin
; Reads shaders.bin (plain text blob) and env.bin (optional) from the current directory.

section .data
d_shaders: db 'shaders.bin',0
d_env:     db 'env.bin',0
d_wav:     db 'track.wav',0
d_in:      db 'in.bin',0
d_pak:     db 'out.pak',0
d_name:    db 'f0000.bmp',0
d_prog:    db 'program ',0
d_nl:      db 13,10,0
d_ms:      db ' ms  ',0
d_us:      db ' us',13,10,0
        align 8, db 0
d_milli: dq 0.001
wavhdr: db 'RIFF'
        dd SONG_SAMPLES*4+36
        db 'WAVEfmt '
        dd 16
        dw 1, 2
        dd 44100, 176400
        dw 4, 16
        db 'data'
        dd SONG_SAMPLES*4
wavhdr_end:
bmphdr: db 'BM'
        dd 0
        dd 0
        dd 54
        dd 40, 0, 0
        dw 1, 24
        times 6 dd 0
bmphdr_end:
section .bss
dev_mode: resd 1
dev_t0:   resd 1
dev_dt:   resd 1
dev_n:    resd 1
dev_mask: resd 1
dev_tmp:  resd 4
dev_buf:  resb 16384
        alignb 16
pixels:   resb 3840*2160*3
section .text

; ecx = file name, edx = buffer, r8d = max bytes -> eax = bytes read
dev_read:
        push    rbx
        push    rsi
        push    rdi
        sub     rsp, 40h
        mov     esi, edx
        mov     edi, r8d
        mov     edx, 80000000h
        mov     r8d, 1
        xor     r9d, r9d
        mov     qword [rsp+20h], 3
        mov     [rsp+28h], r9
        mov     [rsp+30h], r9
        API     CreateFileA
        mov     rbx, rax
        mov     dword [dev_tmp], 0
        cmp     rax, -1
        je      .no
        mov     rcx, rax
        mov     edx, esi
        mov     r8d, edi
        mov     r9d, dev_tmp
        mov     qword [rsp+20h], 0
        API     ReadFile
        mov     rcx, rbx
        API     CloseHandle
.no:    mov     eax, [dev_tmp]
        add     rsp, 40h
        pop     rdi
        pop     rsi
        pop     rbx
        ret

; ecx = name, edx = header, r8d = header size, r9d = data, eax = data size
dev_write:
        push    rbx
        push    rsi
        push    rdi
        push    r12
        push    r13
        sub     rsp, 40h
        mov     esi, edx
        mov     edi, r8d
        mov     r12d, r9d
        mov     r13d, eax
        mov     edx, 40000000h
        xor     r8d, r8d
        xor     r9d, r9d
        mov     qword [rsp+20h], 2
        mov     [rsp+28h], r9
        mov     [rsp+30h], r9
        API     CreateFileA
        mov     rbx, rax
        mov     rcx, rbx
        mov     edx, esi
        mov     r8d, edi
        mov     r9d, dev_tmp
        mov     qword [rsp+20h], 0
        API     WriteFile
        mov     rcx, rbx
        mov     edx, r12d
        mov     r8d, r13d
        mov     r9d, dev_tmp
        mov     qword [rsp+20h], 0
        API     WriteFile
        mov     rcx, rbx
        API     CloseHandle
        add     rsp, 40h
        pop     r13
        pop     r12
        pop     rdi
        pop     rsi
        pop     rbx
        ret

; ecx = zero terminated string -> stdout
dev_puts:
        push    rbx
        sub     rsp, 30h
        mov     ebx, ecx
        mov     ecx, -11
        cmp     dword [dev_mode], 'v'   ; pictures go to stdout then
        jne     .std
        dec     ecx
.std:   API     GetStdHandle
        mov     rcx, rax
        mov     edx, ebx
        or      r8d, -1
.l:     inc     r8d
        cmp     byte [rbx+r8], 0
        jne     .l
        mov     r9d, dev_tmp
        mov     qword [rsp+20h], 0
        API     WriteFile
        add     rsp, 30h
        pop     rbx
        ret
; ecx = number -> stdout
dev_putn:
        sub     rsp, 38h
        lea     r8, [dev_buf+30]
        mov     byte [r8], 0
        mov     eax, ecx
        mov     ecx, 10
.l:     xor     edx, edx
        div     ecx
        add     dl, '0'
        dec     r8
        mov     [r8], dl
        test    eax, eax
        jnz     .l
        mov     ecx, r8d
        call    dev_puts
        add     rsp, 38h
        ret

dev_parse:
        push    rbx
        push    rsi
        sub     rsp, 28h
        API     GetCommandLineA
        mov     rsi, rax
        xor     ecx, ecx                ; inside quotes
.sk:    lodsb
        cmp     al, '"'
        jne     .nq
        xor     ecx, 1
.nq:    test    al, al
        jz      .end
        cmp     al, ' '
        jne     .sk
        test    ecx, ecx
        jnz     .sk
.sp:    lodsb
        cmp     al, ' '
        je      .sp
        movzx   eax, al
        mov     [dev_mode], eax
        call    .num
        mov     [outw], ebx
        call    .num
        mov     [outh], ebx
        call    .num
        mov     [dev_t0], ebx
        call    .num
        mov     [dev_dt], ebx
        call    .num
        mov     [dev_n], ebx
.end:   cmp     dword [outw], 0
        jne     .ok
        mov     dword [outw], 320
        mov     dword [outh], 134
.ok:    add     rsp, 28h
        pop     rsi
        pop     rbx
        ret
.num:   xor     ebx, ebx
        cmp     byte [rsi], 0
        je      .nd
.nl:    movzx   eax, byte [rsi]
        inc     rsi
        cmp     al, ' '
        je      .n2
        sub     al, '0'
        cmp     al, 9
        ja      .n3
        imul    ebx, ebx, 10
        add     ebx, eax
        jmp     .nl
.n2:    test    ebx, ebx
        jz      .chk
.nd:    ret
.n3:    dec     rsi
        ret
.chk:   cmp     byte [rsi-2], '0'       ; "0 " is a number, leading blanks are not
        je      .nd
        jmp     .nl

; xmm0 = sample time number ecx
dev_time:
        cmp     dword [dev_mode], 'v'
        jne     .ms
        cvtsi2sd xmm0, ecx
        cvtsi2sd xmm1, dword [dev_dt]
        divsd   xmm0, xmm1
        cvtsi2sd xmm1, dword [dev_t0]
        mulsd   xmm1, [d_milli]
        addsd   xmm0, xmm1
        cvtsd2ss xmm0, xmm0
        ret
.ms:    imul    ecx, [dev_dt]
        add     ecx, [dev_t0]
        cvtsi2ss xmm0, ecx
        LF      xmm1, 0.001
        mulss   xmm0, xmm1
        ret

; carry set if program ebx is needed for the requested times
dev_wants:
        push    rsi
        sub     rsp, 20h
        cmp     dword [dev_mask], 0
        jne     .have
        xor     esi, esi
.l:     mov     ecx, esi
        call    dev_time
        call    update
        cvttss2si eax, [U_MISC]
        bts     [dev_mask], eax
        mov     ecx, esi                ; the warm-up frames may lie in the scene before
        call    dev_time
        LF      xmm1, 0.2
        subss   xmm0, xmm1
        xorps   xmm1, xmm1
        maxss   xmm0, xmm1
        call    update
        cvttss2si eax, [U_MISC]
        bts     [dev_mask], eax
        inc     esi
        cmp     esi, [dev_n]
        jb      .l
.have:  cmp     ebx, P_SCENE
        jb      .yes
        lea     eax, [rbx-P_SCENE]
        shr     eax, 1
        bt      [dev_mask], eax
        jmp     .out
.yes:   stc
.out:   lea     rsp, [rsp+20h]
        pop     rsi
        ret

; report the info log of program eax (index ebx)
dev_log:
        sub     rsp, 28h
        mov     ecx, eax
        mov     edx, 16384
        mov     r8d, dev_tmp+4
        mov     r9d, dev_buf
        mov     dword [dev_tmp+4], 0
        GL      glGetProgramInfoLog
        cmp     dword [dev_tmp+4], 0
        je      .ok
        mov     ecx, d_prog
        call    dev_puts
        push    qword [dev_buf]         ; putn uses the start of the buffer
        push    qword [dev_buf+8]
        push    qword [dev_buf+16]
        push    qword [dev_buf+24]
        mov     ecx, ebx
        sub     rsp, 20h
        call    dev_putn
        mov     ecx, d_nl
        call    dev_puts
        add     rsp, 20h
        pop     qword [dev_buf+24]
        pop     qword [dev_buf+16]
        pop     qword [dev_buf+8]
        pop     qword [dev_buf]
        mov     ecx, dev_buf
        call    dev_puts
.ok:    add     rsp, 28h
        ret

; runs between init_text and init_shaders: load the plain text blob and envelopes
dev_load:
        sub     rsp, 28h
        mov     ecx, d_shaders
        mov     edx, shaders
        mov     r8d, 1<<20
        call    dev_read
        mov     ecx, d_env
        mov     edx, env_log
        mov     r8d, SONG_TICKS*8
        call    dev_read
        test    eax, eax
        jnz     .have
        ; no track yet: fake a kick on every beat on all channels
        xor     ecx, ecx
.f:     mov     eax, ecx
        xor     edx, edx
        mov     r8d, 40
        div     r8d
        mov     eax, 39
        sub     eax, edx
        imul    eax, eax
        shr     eax, 3
        imul    eax, eax, 01010101h
        mov     [env_log+rcx*8], eax
        mov     [env_log+rcx*8+4], eax
        inc     ecx
        cmp     ecx, SONG_TICKS
        jb      .f
.have:  add     rsp, 28h
        ret

dev_main:                               ; jumped to, stack is aligned
        cmp     dword [dev_mode], 'w'
        je      .wav
        ; internal size = active picture
        cvtsi2ss xmm0, dword [outw]
        LF      xmm1, 2.39
        divss   xmm0, xmm1
        cvtss2si ecx, xmm0
        cmp     ecx, [outh]
        cmova   ecx, [outh]
        and     ecx, -2
        call    set_internal
        mov     ecx, 1F01h              ; GL_RENDERER
        API     glGetString
        mov     edi, dev_buf+64
        mov     rsi, rax
.gs:    lodsb
        stosb
        test    al, al
        jnz     .gs
        mov     ecx, dev_buf+64
        call    dev_puts
        mov     ecx, d_nl
        call    dev_puts
        xor     ebx, ebx
.sample:
        cmp     dword [dev_mode], 'v'
        jne     .single
        test    ebx, ebx                ; a film has its history from the frame before
        jnz     .go
.single:
        mov     dword [lastshot], -1
        mov     esi, 12                 ; frames of history before the picture is taken
.warm:  mov     ecx, ebx
        call    dev_time
        cvtsi2ss xmm1, esi
        LF      xmm2, 0.016666667
        mulss   xmm1, xmm2
        subss   xmm0, xmm1
        xorps   xmm1, xmm1
        maxss   xmm0, xmm1
        call    render_frame
        dec     esi
        jnz     .warm
        API     glFinish
        mov     ecx, qpc0
        API     QueryPerformanceCounter
.go:    mov     ecx, ebx
        call    dev_time
        call    render_frame
        API     glFinish
        mov     ecx, qpc1
        API     QueryPerformanceCounter
        cmp     dword [dev_mode], 'b'
        jne     .shot
        mov     ecx, ebx
        imul    ecx, [dev_dt]
        add     ecx, [dev_t0]
        call    dev_putn
        mov     ecx, d_ms
        call    dev_puts
        mov     rax, [qpc1]
        sub     rax, [qpc0]
        imul    rax, rax, 1000000
        xor     edx, edx
        div     qword [qpf]
        mov     ecx, eax
        call    dev_putn
        mov     ecx, d_us
        call    dev_puts
        jmp     .next
.shot:  xor     ecx, ecx
        xor     edx, edx
        mov     r8d, [outw]
        mov     r9d, [outh]
        mov     dword [rsp+20h], GL_BGR
        mov     dword [rsp+28h], GL_UNSIGNED_BYTE
        mov     dword [rsp+30h], pixels
        mov     dword [rsp+34h], 0
        API     glReadPixels
        cmp     dword [dev_mode], 'v'
        jne     .bmp
        mov     ecx, -11
        API     GetStdHandle
        mov     rcx, rax
        mov     edx, pixels
        mov     r8d, [outw]
        imul    r8d, [outh]
        lea     r8d, [r8+r8*2]
        mov     r9d, dev_tmp
        mov     qword [rsp+20h], 0
        API     WriteFile
        test    eax, eax
        jnz     .next
        mov     ecx, 1                  ; the reader is gone
        API     ExitProcess
.bmp:   mov     eax, [outw]
        mov     [bmphdr+18], eax
        lea     eax, [rax+rax*2+3]
        and     eax, -4
        mov     ecx, [outh]
        mov     [bmphdr+22], ecx
        imul    eax, ecx
        mov     [rsp+40h], eax
        lea     ecx, [rax+54]
        mov     [bmphdr+2], ecx
        mov     eax, ebx                ; file number
        mov     edi, d_name+4
        mov     ecx, 10
.dig:   xor     edx, edx
        div     ecx
        add     dl, '0'
        mov     [rdi], dl
        dec     edi
        cmp     edi, d_name
        ja      .dig
        mov     ecx, d_name
        mov     edx, bmphdr
        mov     r8d, bmphdr_end-bmphdr
        mov     r9d, pixels
        mov     eax, [rsp+40h]
        call    dev_write
.next:  inc     ebx
        cmp     ebx, [dev_n]
        jb      .sample
        API     glGetError
        mov     ecx, eax
        API     ExitProcess

; in.bin -> out.pak, then unpack that again and compare
.pack:  mov     ecx, d_in
        mov     edx, pixels
        mov     r8d, 1<<20
        call    dev_read
        mov     edi, eax
        mov     [pixels+(1<<22)], eax
        mov     dword [cmenc], pixels
        mov     ecx, audio_buf+64
        mov     edx, pixels+(1<<22)
        call    unpack
        and     dword [cmenc], 0
        sub     eax, pixels+(1<<22)+4
        mov     ecx, d_pak
        mov     edx, pixels+(1<<22)
        mov     r8d, 4
        mov     r9d, pixels+(1<<22)+4
        call    dev_write
        mov     ecx, audio_buf+64+(1<<21)
        mov     edx, pixels+(1<<22)
        call    unpack
        mov     ecx, edi
        mov     esi, pixels
        mov     edi, audio_buf+64+(1<<21)
        repe    cmpsb
        setne   cl
        movzx   ecx, cl
        API     ExitProcess             ; exit code 1 = round trip failed

.wav:   mov     ecx, qpc0
        API     QueryPerformanceCounter
        call    synth_render
        mov     ecx, qpc1
        API     QueryPerformanceCounter
        mov     rax, [qpc1]
        sub     rax, [qpc0]
        imul    rax, rax, 1000000
        xor     edx, edx
        div     qword [qpf]
        mov     ecx, eax
        call    dev_putn
        mov     ecx, d_us
        call    dev_puts
        mov     ecx, d_wav
        mov     edx, wavhdr
        mov     r8d, wavhdr_end-wavhdr
        mov     r9d, audio_buf
        mov     eax, SONG_SAMPLES*4
        call    dev_write
        mov     ecx, d_env
        mov     edx, env_log
        mov     r8d, 8
        mov     r9d, env_log+8
        mov     eax, SONG_TICKS*8-8
        call    dev_write
        xor     ecx, ecx
        API     ExitProcess
