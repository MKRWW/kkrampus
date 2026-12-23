; pe.inc - the executable file format, written by hand

%macro PEHEADER 1                       ; subsystem: 2 = window, 3 = console
section .hdr progbits start=0 vstart=IMAGEBASE
hdr:
        dw 'MZ'
        times 3Ch-($-hdr) db 0
        dd pe-hdr
pe:     dd 'PE'
%ifdef STUB
        dw 8664h, 2
%else
        dw 8664h, 3
%endif
        dd 0, 0, 0
        dw opt_end-opt, 0023h           ; no relocs, executable, large address aware
opt:    dw 20Bh
        db 14, 0
        dd text_end-text_start, 0, bss_end-bss_start
        dd start-IMAGEBASE, 1000h
        dq IMAGEBASE
        dd 1000h, 200h
        dw 6,0, 0,0, 6,0
        dd 0
        dd bss_end-IMAGEBASE            ; size of image
        dd 200h, 0                      ; size of headers, checksum
        dw %1, 8100h                    ; NX compatible, terminal server aware
        dq 100000h, 10000h, 100000h, 1000h
        dd 0, 16
        dd exports-IMAGEBASE, exports_end-exports
        dd imports-IMAGEBASE, imports_end-imports
        times 10 dq 0
        dd iat_start-IMAGEBASE, iat_end-iat_start
        times 3 dq 0
opt_end:
        db '.text',0,0,0
%ifdef STUB                             ; sections must touch each other in memory
        dd PAYLOAD-1000h-IMAGEBASE-1000h
%else
        dd text_end-text_start
%endif
        dd text_start-IMAGEBASE, text_end-text_start, 200h
        dd 0,0,0, 60000020h
%ifndef STUB
        db '.data',0,0,0
        dd data_end-data_start, data_start-IMAGEBASE, data_end-data_start, 200h+(text_end-text_start)
        dd 0,0,0, 0C0000040h
%endif
        db '.bss',0,0,0,0
        dd bss_end-bss_start, bss_start-IMAGEBASE, 0, 0
        dd 0,0,0, 0C0000080h
        align 512, db 0
%endmacro

; import directory: the first function of each list names the table (iat_<first>)
%macro DLLDESC 2                        ; first function, file name label
        dd 0, 0, 0, %2 - IMAGEBASE, iat_%1 - IMAGEBASE
%endmacro
%macro DLLTHUNKS 1-*
        align 8, db 0
iat_%1:
  %rep %0
imp_%1: dq hn_%1 - IMAGEBASE
  %rotate 1
  %endrep
        dq 0
%endmacro
%macro DLLNAMES 1-*
  %rep %0
hn_%1:  dw 0
        db %str(%1), 0
  %rotate 1
  %endrep
%endmacro

; exported flags ask hybrid laptops for the fast GPU
%macro GPUEXPORTS 0
        align 4, db 0
exports:
        dd 0,0,0, x_name-IMAGEBASE, 1, 2, 2
        dd x_funcs-IMAGEBASE, x_names-IMAGEBASE, x_ords-IMAGEBASE
x_funcs: dd x_one-IMAGEBASE, x_one-IMAGEBASE
x_names: dd x_amd-IMAGEBASE, x_nv-IMAGEBASE
x_ords:  dw 0, 1
x_name:  db 'k',0
x_amd:   db 'AmdPowerXpressRequestHighPerformance',0
x_nv:    db 'NvOptimusEnablement',0
exports_end:                            ; the value must lie outside or it counts as a forwarder
        align 4, db 0
%ifdef IGPU
x_one:   dd 0                           ; test build for the integrated GPU
%else
x_one:   dd 1
%endif
%endmacro
