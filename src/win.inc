; win.inc - PE image layout, import table macros, constants
; The executable is written byte by byte by NASM (-f bin). There is no linker.

IMAGEBASE equ 400000h           ; fixed base below 2 GB: [table+reg*4] works everywhere

; ---------------------------------------------------------------- helpers
%macro API 1                    ; call an imported function
        call [imp_%1]
%endmacro
%macro GL 1                     ; call a function fetched with wglGetProcAddress
        call [pfn_%1]
%endmacro
%macro LF 2                     ; load float constant: LF xmm0, 1.5   (clobbers eax)
        mov eax, __float32__(%2)
        movd %1, eax
%endmacro

; ---------------------------------------------------------------- imports
%macro DLLDESC 2                ; dll label, file name label
        dd 0, 0, 0, %2 - IMAGEBASE, iat_%1 - IMAGEBASE
%endmacro

; ---------------------------------------------------------------- GL constants
GL_TRIANGLES            equ 4
GL_TEXTURE_2D           equ 0DE1h
GL_FLOAT                equ 1406h
GL_UNSIGNED_BYTE        equ 1401h
GL_RGBA                 equ 1908h
GL_BGRA                 equ 80E1h
GL_BGR                  equ 80E0h
GL_RGBA8                equ 8058h
GL_RGBA16F              equ 881Ah
GL_RGBA32F              equ 8814h
GL_LINEAR               equ 2601h
GL_LINEAR_MIPMAP_LINEAR equ 2703h
GL_TEXTURE_MAG_FILTER   equ 2800h
GL_TEXTURE_MIN_FILTER   equ 2801h
GL_TEXTURE_WRAP_S       equ 2802h
GL_TEXTURE_WRAP_T       equ 2803h
GL_CLAMP_TO_EDGE        equ 812Fh
GL_REPEAT               equ 2901h
GL_FRAMEBUFFER          equ 8D40h
GL_COLOR_ATTACHMENT0    equ 8CE0h
GL_FRAGMENT_SHADER      equ 8B30h
GL_VERTEX_SHADER        equ 8B31h
GL_TEXTURE0             equ 84C0h
GL_BLEND                equ 0BE2h
GL_ONE                  equ 1
GL_COLOR_BUFFER_BIT     equ 4000h
GL_SCISSOR_TEST         equ 0C11h
GL_PACK_ALIGNMENT       equ 0D05h
