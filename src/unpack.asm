; unpack.asm - context mixing decompressor for machine code, song data and shader text
;
; Sixteen bitwise contexts plus a match model feed two small online-trained neurons, one
; weight set chosen by the bits seen so far, one by the previous byte. An adaptive table
; refines the result, an arithmetic coder turns it into bits.
; Only basic SSE arithmetic and tables made from it: every x64 CPU computes the same bits.
; Development builds contain the packer, which is this very loop fed with known bits.

NCTX    equ 16
NIN     equ 20                          ; mixer inputs: contexts, match model, padding
CMBITS  equ 21                          ; slots per context
%ifndef CM_LR
 %define CM_LR   0.0017                 ; learning rate of the mixers
 %define CM_W0   0.07                   ; initial weight
 %define CM_D0   1.05                   ; slot rate = 1 / (hits + D0)
 %define CM_LIM  3
 %define CM_MSC  0.5                    ; trust per matched byte
%endif

section .text
        align 4, db 0
; A context is a set of bytes out of the 32 bytes of state below, one bit per byte:
; the last eight bytes | their classes | word and last word | function name and argument number
cmctx:
%ifdef CM_CTX
        dd CM_CTX
%else
        dd 00000001h, 00000203h, 00000407h, 13006041h, 10007f08h, 08041011h, 000f0000h, 00d20002h
        dd 00003d00h, 00000f00h, 15000300h, 06060001h, 00000400h, 1b000006h, 15000000h, 08000008h
%endif

section .bss
        alignb 16
cm_clear:
cmp_:   resd NCTX<<CMBITS               ; probability of a one - 0.5, scaled by 4096
cmn:    resb NCTX<<CMBITS               ; hit count
cmmt:   resd 1<<18                      ; match table: where these five bytes were seen last
cmstk:  resq 256                        ; enclosing calls
cms:                                    ; state, addressed through rbp
.hist:  resq 1
.cls:   resq 1
.word:  resd 1
.lword: resd 1
.call:  resq 1
.sp:    resd 1
.mlen:  resd 1
.mpos:  resd 1
.end:   resd 1
.st:    resd NIN
.hash:  resd NCTX
.idx:   resd NCTX
cm_clear_end:
cmw:    resd NIN*512                    ; mixer weights
cmapm:  resd 65536*32
cmstr:  resd 4096                       ; ln(p/(1-p))
cmsq:   resd 8192                       ; 1/(1+exp(-x)), x = -16..16
%ifdef DEV
cmenc:  resd 1                          ; packing: next source byte, 0 = unpacking
%endif
section .text

; ecx = destination, edx = packed data (dword length, then the code stream)
; packing: destination = scratch copy, edx = output, [cmenc] = source, returns the end of the output
unpack:
        push    rbx
        push    rbp
        push    rsi
        push    rdi
        push    r12
        push    r13
        push    r14
        push    r15
        mov     ebx, ecx
        mov     esi, edx
        mov     ebp, cms
        mov     edi, cm_clear
        mov     ecx, (cm_clear_end-cm_clear)/4
        xor     eax, eax
        rep     stosd
        mov     eax, __float32__(CM_W0)
        mov     ecx, NIN*512
        rep     stosd
        mov     edi, ebx
        lodsd
        add     eax, edi
        mov     [rbp+cms.end-cms], eax

        LF      xmm7, 0.5
        LF      xmm6, 1.0
        ; logistic function by integration: p' = p (1-p)
        movaps  xmm0, xmm7
        LF      xmm3, 0.00390625
        mov     eax, 4096
.sq:    movss   [cmsq+rax*4], xmm0
        mov     ecx, 8191
        sub     ecx, eax
        movaps  xmm1, xmm6
        subss   xmm1, xmm0
        movss   [cmsq+rcx*4], xmm1
        mulss   xmm1, xmm0
        mulss   xmm1, xmm3
        addss   xmm0, xmm1
        inc     eax
        cmp     eax, 8192
        jb      .sq
        ; and its inverse: x' = 1 / (p (1-p))
        xorps   xmm0, xmm0
        LF      xmm4, 0.000244140625
        mov     eax, 2048
.str:   movss   [cmstr+rax*4], xmm0
        mov     ecx, 4096
        sub     ecx, eax
        xorps   xmm1, xmm1
        subss   xmm1, xmm0
        movss   [cmstr+rcx*4], xmm1
        cvtsi2ss xmm1, eax
        addss   xmm1, xmm7
        mulss   xmm1, xmm4              ; p in the middle of the step
        movaps  xmm2, xmm6
        subss   xmm2, xmm1
        mulss   xmm2, xmm1
        movaps  xmm1, xmm4
        divss   xmm1, xmm2
        addss   xmm0, xmm1
        inc     eax
        cmp     eax, 4096
        jb      .str
        ; refinement table starts as identity
        xor     ecx, ecx
.apm:   mov     eax, ecx
        and     eax, 31
        shl     eax, 7
        add     eax, 2048
        movss   xmm0, [cmsq+rax*4]
        movss   [cmapm+rcx*4], xmm0
        inc     ecx
        cmp     ecx, 65536*32
        jb      .apm

        xor     r12d, r12d              ; x1
        or      r13d, -1                ; x2
%ifdef DEV
        cmp     dword [cmenc], 0
        jne     .byte
%endif
        lodsd
        bswap   eax
        mov     r14d, eax               ; x
.byte:  xor     ebx, ebx                ; partial byte with leading one
        inc     ebx

        ; ---------------- predict
.bit:   xor     ecx, ecx
.ctx:   imul    eax, ebx, 2F0B4C47h
        xor     eax, [rbp+cms.hash-cms+rcx*4]
        imul    eax, eax, 9E3779B1h
        shr     eax, 32-CMBITS
        mov     edx, ecx
        shl     edx, CMBITS
        add     eax, edx
        mov     [rbp+cms.idx-cms+rcx*4], eax
        cvtss2si rax, [cmp_+rax*4]
        mov     eax, [cmstr+2048*4+rax*4]
        mov     [rbp+cms.st-cms+rcx*4], eax
        inc     ecx
        cmp     ecx, NCTX
        jb      .ctx

        xor     r8d, r8d                ; match model input
        mov     r9d, [rbp+cms.mlen-cms]
        test    r9d, r9d
        jz      .nomat
        mov     edx, [rbp+cms.mpos-cms]
        movzx   edx, byte [rdx]
        inc     dh
        bsr     eax, ebx
        mov     ecx, 8
        sub     ecx, eax
        mov     eax, edx
        shr     eax, cl
        cmp     eax, ebx                ; does the predicted byte agree so far?
        jne     .nomat
        mov     r8d, 31
        cmp     r9d, r8d
        cmovb   r8d, r9d
        dec     ecx
        bt      edx, ecx
        jc      .nomat
        neg     r8d
.nomat: cvtsi2ss xmm0, r8d
        LF      xmm1, CM_MSC
        mulss   xmm0, xmm1
        movss   [rbp+cms.st-cms+NCTX*4], xmm0

        imul    r8d, ebx, NIN*4
        add     r8d, cmw                ; weights by partial byte
        movzx   r9d, byte [rbp]
        mov     r10d, r9d
        imul    r9d, r9d, NIN*4
        add     r9d, cmw+NIN*4*256      ; weights by previous byte
        xor     ecx, ecx
        xorps   xmm0, xmm0
.dot:   movaps  xmm1, [r8+rcx]
        addps   xmm1, [r9+rcx]
        mulps   xmm1, [rbp+cms.st-cms+rcx]
        addps   xmm0, xmm1
        add     ecx, 16
        cmp     ecx, NIN*4
        jb      .dot
        haddps  xmm0, xmm0
        haddps  xmm0, xmm0
        mulss   xmm0, xmm7
        LF      xmm1, 11.0
        minss   xmm0, xmm1
        LF      xmm1, -11.0
        maxss   xmm0, xmm1
        LF      xmm2, 256.0
        mulss   xmm2, xmm0
        cvtss2si rax, xmm2
        movss   xmm5, [cmsq+4096*4+rax*4]       ; p
        LF      xmm1, 7.5
        minss   xmm0, xmm1
        LF      xmm1, -7.5
        maxss   xmm0, xmm1
        addss   xmm0, xmm0
        cvtss2si eax, xmm0
        shl     r10d, 8
        add     r10d, ebx
        shl     r10d, 5
        lea     r10d, [r10+rax+16]
        lea     r10d, [cmapm+r10*4]             ; refinement slot
        movss   xmm0, [r10]
        addss   xmm0, xmm5
        LF      xmm1, 32768.0
        mulss   xmm0, xmm1
        maxss   xmm0, xmm6
        LF      xmm1, 65535.0
        minss   xmm0, xmm1
        cvtss2si eax, xmm0

        ; ---------------- code one bit
        mov     ecx, r13d
        sub     ecx, r12d
        imul    rax, rcx
        shr     rax, 16
        add     eax, r12d
%ifdef DEV
        mov     r15d, [cmenc]
        test    r15d, r15d
        jz      .dec
        movzx   edx, byte [r15]
        bsr     r15d, ebx
        lea     ecx, [r15+24]
        shl     edx, cl                 ; the bit we want is now the sign
        lea     r14d, [rax+1]           ; pretend the stream says so
        test    edx, edx
        jns     .dec
        mov     r14d, eax
.dec:
%endif
        xor     edx, edx
        cmp     r14d, eax
        ja      .zero
        mov     r13d, eax
        inc     edx
        jmp     .got
.zero:  lea     r12d, [rax+1]
.got:   lea     ebx, [rbx*2+rdx]

        ; ---------------- learn
        cvtsi2ss xmm4, edx
        movaps  xmm0, xmm4
        subss   xmm0, [r10]
        LF      xmm1, 0.02
        mulss   xmm0, xmm1
        addss   xmm0, [r10]
        movss   [r10], xmm0
        movaps  xmm0, xmm4
        subss   xmm0, xmm5              ; error
        LF      xmm1, CM_LR
        mulss   xmm0, xmm1
        shufps  xmm0, xmm0, 0
        xor     ecx, ecx
.train: movaps  xmm1, [rbp+cms.st-cms+rcx]
        mulps   xmm1, xmm0
        movaps  xmm2, xmm1
        addps   xmm1, [r8+rcx]
        movaps  [r8+rcx], xmm1
        addps   xmm2, [r9+rcx]
        movaps  [r9+rcx], xmm2
        add     ecx, 16
        cmp     ecx, NIN*4
        jb      .train
        subss   xmm4, xmm7              ; +-0.5 -> +-2047
        LF      xmm1, 4094.0
        mulss   xmm4, xmm1
        LF      xmm3, CM_D0
        xor     ecx, ecx
.upd:   mov     eax, [rbp+cms.idx-cms+rcx*4]
        movzx   edx, byte [cmn+rax]
        cvtsi2ss xmm1, edx
        addss   xmm1, xmm3
        movaps  xmm0, xmm4
        subss   xmm0, [cmp_+rax*4]
        divss   xmm0, xmm1
        addss   xmm0, [cmp_+rax*4]
        movss   [cmp_+rax*4], xmm0
        cmp     dl, CM_LIM
        adc     byte [cmn+rax], 0
        inc     ecx
        cmp     ecx, NCTX
        jb      .upd

.norm:  mov     eax, r12d               ; shift out settled bytes
        xor     eax, r13d
        shr     eax, 24
        jnz     .nd
%ifdef DEV
        cmp     dword [cmenc], 0
        je      .rd
        mov     eax, r12d
        shr     eax, 24
        mov     [rsi], al
        inc     esi
        jmp     .sh
.rd:
%endif
        lodsb
        shl     r14d, 8
        mov     r14b, al
.sh:    shl     r12d, 8
        shl     r13d, 8
        mov     r13b, 255
        jmp     .norm
.nd:    test    bh, bh
        jz      .bit

        ; ---------------- a byte is complete
        mov     eax, ebx
        stosb
        movzx   ebx, al
%ifdef DEV
        cmp     dword [cmenc], 0
        je      .noenc
        inc     dword [cmenc]
.noenc:
%endif
        mov     edx, [rbp+cms.mpos-cms]
        mov     ecx, [rbp+cms.mlen-cms]
        test    ecx, ecx
        jz      .mm
        cmp     [rdx], bl
        mov     r8d, 0
        lea     ecx, [rcx+1]
        cmovne  ecx, r8d
        inc     edx
        mov     [rbp+cms.mpos-cms], edx
.mm:    mov     [rbp+cms.mlen-cms], ecx
        shl     qword [rbp], 8
        mov     [rbp], bl
        ; character class, word hash
        mov     ecx, ebx
        or      ecx, 20h
        sub     ecx, 'a'
        cmp     ecx, 26
        mov     cl, 'a'
        jb      .alnum
        lea     ecx, [rbx-'0']
        cmp     ecx, 10
        mov     cl, '0'
        jb      .alnum
        mov     ecx, ebx
        xor     eax, eax
        xchg    eax, [rbp+cms.word-cms]
        test    eax, eax
        jz      .cls
        mov     [rbp+cms.lword-cms], eax
        jmp     .cls
.alnum: mov     eax, [rbp+cms.word-cms]
        lea     eax, [rax+rbx+1]
        imul    eax, eax, 2F0B4C47h
        mov     [rbp+cms.word-cms], eax
.cls:   shl     qword [rbp+cms.cls-cms], 8
        mov     [rbp+cms.cls-cms], cl
        ; which argument of which function
        mov     rdx, [rbp+cms.call-cms]
        movzx   eax, byte [rbp+cms.sp-cms]
        cmp     bl, '('
        jne     .n1
        mov     [cmstk+rax*8], rdx
        inc     eax
        xor     edx, edx
        xchg    edx, [rbp+cms.lword-cms]
        shr     edx, 8
.n1:    cmp     bl, ')'
        jne     .n2
        dec     al
        mov     rdx, [cmstk+rax*8]
.n2:    cmp     bl, ','
        jne     .n3
        mov     r8, 1<<32               ; argument number lives in the fifth byte
        add     rdx, r8
.n3:    cmp     bl, ';'
        jne     .n4
        xor     eax, eax
        xor     edx, edx
.n4:    mov     [rbp+cms.sp-cms], al
        mov     [rbp+cms.call-cms], rdx
        ; look the last five bytes up
        mov     rax, [rbp]
        shl     rax, 24
        mov     rdx, 9E3779B97F4A7C15h
        imul    rax, rdx
        shr     rax, 46
        mov     edx, edi
        xchg    edx, [cmmt+rax*4]
        test    edx, edx
        jz      .nom
        cmp     dword [rbp+cms.mlen-cms], 0
        jne     .nom
        mov     [rbp+cms.mpos-cms], edx
        xor     ecx, ecx                ; (32 zero bytes in front of the output keep this in bounds)
.len:   mov     al, [rdx+rcx-1]
        cmp     al, [rdi+rcx-1]
        jne     .len2
        dec     rcx
        cmp     rcx, -32
        jne     .len
.len2:  neg     ecx
        mov     [rbp+cms.mlen-cms], ecx
.nom:   ; hash the contexts for the next byte
        xor     ecx, ecx
.hash:  mov     r8d, [cmctx+rcx*4]
        xor     eax, eax
        xor     edx, edx
.hb:    bt      r8d, edx
        jnc     .hs
        movzx   r9d, byte [rbp+rdx]
        lea     eax, [rax+r9+1]
        imul    eax, eax, 2F0B4C47h
.hs:    inc     edx
        cmp     edx, 32
        jb      .hb
        mov     [rbp+cms.hash-cms+rcx*4], eax
        inc     ecx
        cmp     ecx, NCTX
        jb      .hash
        cmp     edi, [rbp+cms.end-cms]
        jb      .byte
%ifdef DEV
        mov     eax, r13d
        bswap   eax
        mov     [rsi], eax
        lea     eax, [rsi+4]
%endif
        pop     r15
        pop     r14
        pop     r13
        pop     r12
        pop     rdi
        pop     rsi
        pop     rbp
        pop     rbx
        ret
