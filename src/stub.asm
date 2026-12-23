; stub.asm - the release executable: header, unpacker, two packed blocks
; Code and data of the demo are unpacked to PAYLOAD, the shader text behind it, then the
; code pages become executable and read-only and we jump in.

bits 64
default rel
sectalign off
%define STUB
%include "win.inc"
%include "pe.inc"

        PEHEADER 2
section .text progbits follows=.hdr align=512 vstart=IMAGEBASE+1000h
text_start:
section .bss nobits vstart=PAYLOAD-1000h
bss_start:
        resb 1000h                      ; the unpacker looks at a few zero bytes in front
        resb PAYLOAD_END-PAYLOAD
oldprot: resq 1

section .text
start:  push    rbx                     ; aligns the stack
        sub     rsp, 20h
        mov     ecx, PAYLOAD
        mov     edx, packed
        call    unpack
        mov     ecx, [abs PAYLOAD+8]
        mov     edx, packed_text
        call    unpack
        mov     ecx, PAYLOAD
        mov     edx, [abs PAYLOAD+4]
        mov     r8d, 20h                ; PAGE_EXECUTE_READ
        mov     r9d, oldprot
        API     VirtualProtect
        mov     rbx, [imp_LoadLibraryExA]
        mov     rsi, [imp_GetProcAddress]
        mov     eax, PAYLOAD+16
        jmp     rax
%include "unpack.asm"

        align 4, db 0
imports:
        DLLDESC LoadLibraryExA, n_kernel32
        times 5 dd 0
imports_end:
n_kernel32: db 'kernel32',0
iat_start:
        DLLTHUNKS LoadLibraryExA,GetProcAddress,VirtualProtect
iat_end:
        DLLNAMES LoadLibraryExA,GetProcAddress,VirtualProtect
        GPUEXPORTS
packed: incbin PACKED_CODE
packed_text: incbin PACKED_TEXT
        align 512, db 0
text_end:
section .bss
        alignb 4096
bss_end:
