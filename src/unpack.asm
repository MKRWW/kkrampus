; unpack.asm - context mixing decompressor for the shader text (see tools/pack.py)
; Seven bitwise contexts (orders 1..6 and the current word), each with an adaptive
; probability, mixed in the logistic domain by a small online-trained neuron.

NCTX    equ 7
CMBITS  equ 21

section .data
        align 2, db 0
sqtab:  dw 1,2,3,6,10,16,27,45,73,120,194,310,488,747,1101,1546,2047,2549,2994,3348
        dw 3607,3785,3901,3975,4022,4050,4068,4079,4085,4089,4092,4093,4094
section .bss
        alignb 16
cmtab:  resd NCTX<<CMBITS
cmw:    resd NCTX*256                   ; mixer weights, one set per partial byte
cmh:    resd NCTX
cmix:   resd NCTX
cmst:   resd NCTX
cmdt:   resd 1024
stretch: resw 4096
section .text

squash:                                 ; eax = logit -> eax = probability, clobbers ecx edx
        cmp     eax, 2047
        jg      .hi
        cmp     eax, -2047
        jl      .lo
        mov     edx, eax
        and     edx, 127
        sar     eax, 7
        add     eax, 16
        movzx   ecx, word [sqtab+rax*2+2]
        imul    ecx, edx
        neg     edx
        add     edx, 128
        movzx   eax, word [sqtab+rax*2]
        imul    eax, edx
        lea     eax, [rax+rcx+64]
        shr     eax, 7
        ret
.hi:    mov     eax, 4095
        ret
.lo:    xor     eax, eax
        ret

; ecx = destination, edx = packed data (dword length, then the code stream)
unpack:
        push    rbx
        push    rbp
        push    rsi
        push    rdi
        push    r12
        push    r13
        push    r14
        push    r15
        mov     edi, ecx
        mov     esi, edx
        lodsd
        lea     r15d, [rdi+rax]         ; end of output

        ; stretch = inverse of squash
        xor     r8d, r8d
        mov     ebx, -2047
.st:    mov     eax, ebx
        call    squash
.sf:    cmp     r8d, eax
        ja      .sn
        mov     [stretch+r8*2], bx
        inc     r8d
        jmp     .sf
.sn:    inc     ebx
        cmp     ebx, 2048
        jl      .st
        mov     ecx, NCTX*256-1
.w:     mov     dword [cmw+rcx*4], CM_W0
        dec     ecx
        jns     .w
        xor     ecx, ecx
.dt:    imul    ebx, ecx, 10            ; rate = 65536 / (n + 1.6)
        add     ebx, 16
        mov     eax, 655360
        xor     edx, edx
        div     ebx
        mov     [cmdt+rcx*4], eax
        inc     ecx
        cmp     ecx, 1024
        jb      .dt

        xor     r12d, r12d              ; x1
        or      r13d, -1                ; x2
        lodsd
        bswap   eax
        mov     r14d, eax               ; x
        xor     r11d, r11d              ; last eight bytes
        xor     r10d, r10d              ; word hash
.byte:  mov     ebp, 1                  ; partial byte with leading one
.bit:   xor     ebx, ebx
        xor     r9d, r9d
        imul    r8d, ebp, NCTX*4        ; weight set
        add     r8d, cmw
.ctx:   imul    eax, ebp, 2F0B4C47h
        xor     eax, [cmh+rbx*4]
        imul    eax, eax, 9E3779B1h
        shr     eax, 32-CMBITS
        mov     ecx, ebx
        shl     ecx, CMBITS
        add     eax, ecx
        mov     [cmix+rbx*4], eax
        mov     eax, [cmtab+rax*4]
        sar     eax, 20
        add     eax, 2048
        movsx   rax, word [stretch+rax*2]
        mov     [cmst+rbx*4], eax
        movsxd  rcx, dword [r8+rbx*4]
        imul    rax, rcx
        add     r9, rax
        inc     ebx
        cmp     ebx, NCTX
        jb      .ctx
        sar     r9, 16
        cmp     r9, 2047                ; clamp before the 32 bit squash
        jle     .c1
        mov     r9d, 2047
.c1:    cmp     r9, -2047
        jge     .c2
        mov     r9, -2047
.c2:    mov     eax, r9d
        call    squash
        test    eax, eax
        jnz     .nz
        inc     eax
.nz:    mov     r9d, eax                ; probability of a one, 1..4095

        mov     eax, r13d               ; split the range
        sub     eax, r12d
        shr     eax, 12
        imul    eax, r9d
        add     eax, r12d
        cmp     r14d, eax
        ja      .zero
        mov     r13d, eax
        mov     edx, 4096
        stc
        jmp     .got
.zero:  lea     r12d, [rax+1]
        xor     edx, edx                ; clears carry
.got:   adc     ebp, ebp                ; shift the bit in
        sub     edx, r9d
        imul    edx, edx, CM_LR         ; error
        mov     r9d, edx

        ; train weights and probabilities
        xor     ebx, ebx
.upd:   mov     eax, [cmst+rbx*4]
        imul    eax, r9d
        add     eax, 8000h
        sar     eax, 16
        add     [r8+rbx*4], eax
        mov     ecx, [cmix+rbx*4]
        lea     ecx, [cmtab+rcx*4]
        mov     edx, [rcx]
        push    rdx
        push    r10
        mov     eax, edx
        and     eax, 1023               ; hit count
        mov     eax, [cmdt+rax*4]       ; adaptation rate for that count
        sar     edx, 10                 ; probability, signed 22 bit
        mov     r10d, 1FFFFFh           ; target
        test    ebp, 1
        jnz     .one
        not     r10d
.one:   sub     r10d, edx
        movsxd  r10, r10d
        imul    rax, r10
        sar     rax, 16
        add     eax, edx
        shl     eax, 10
        pop     r10
        pop     rdx
        and     edx, 1023
        cmp     edx, CM_LIM
        adc     edx, 0
        or      eax, edx
        mov     [rcx], eax
        inc     ebx
        cmp     ebx, NCTX
        jb      .upd

.norm:  mov     eax, r12d               ; shift out settled bytes
        xor     eax, r13d
        test    eax, 0FF000000h
        jnz     .nd
        shl     r12d, 8
        shl     r13d, 8
        mov     r13b, 255
        shl     r14d, 8
        lodsb
        mov     r14b, al
        jmp     .norm
.nd:    test    ebp, 256
        jz      .bit

        mov     eax, ebp
        stosb
        shl     r11, 8
        mov     r11b, al
        ; contexts for the next byte
        xor     ebx, ebx
        mov     ecx, 56
.hash:  mov     rax, r11
        shl     rax, cl
        mov     rdx, 9E3779B97F4A7C15h
        imul    rax, rdx
        shr     rax, 32
        mov     [cmh+rbx*4], eax
        sub     ecx, 8
        inc     ebx
        cmp     ebx, NCTX-1
        jb      .hash
        movzx   eax, bpl
        mov     edx, eax
        or      edx, 20h
        sub     edx, 'a'
        cmp     edx, 26
        jb      .alpha
        lea     edx, [rax-'0']
        cmp     edx, 10
        jb      .alpha
        xor     r10d, r10d
        jmp     .wd
.alpha: lea     r10d, [r10+rax+1]
        imul    r10d, r10d, 2F0B4C47h
.wd:    mov     [cmh+(NCTX-1)*4], r10d
        cmp     edi, r15d
        jb      .byte

        pop     r15
        pop     r14
        pop     r13
        pop     r12
        pop     rdi
        pop     rsi
        pop     rbp
        pop     rbx
        ret
