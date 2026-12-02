.386
.model flat, C
option casemap:none

GetStdHandle PROTO STDCALL :DWORD
WriteConsoleW PROTO STDCALL :DWORD, :PTR WORD, :DWORD, :PTR DWORD, :DWORD
lstrlenW PROTO STDCALL :PTR WORD
includelib kernel32.lib
includelib libcmt.lib

; Move the first matching UTF-16 unit to the last occupied position.
; Arguments: pointer to writable zero-terminated text, target WORD.
; Clobbers ESI, AX, DX and flags. Labels are private to each expansion.
MOVE_TO_END MACRO bufferPtr, wanted
    LOCAL scan, slide, place, done
    mov esi, bufferPtr
    mov dx, wanted
scan:
    mov ax, WORD PTR [esi]
    test ax, ax
    jz done
    cmp ax, dx
    je slide
    add esi, 2
    jmp scan
slide:
    mov ax, WORD PTR [esi+2]
    test ax, ax
    jz place
    mov WORD PTR [esi], ax
    add esi, 2
    jmp slide
place:
    mov WORD PTR [esi], dx
done:
ENDM

.const
lineEnd WORD 13,10
usageText WORD 'U','s','e',':',' ','l','a','b','3',' ',34,'t','e','x','t',34
          WORD ' ',34,'c',34,13,10,0

.code
PUBLIC wmain
wmain PROC C USES esi, argc:DWORD, argv:DWORD
    LOCAL nWritten:DWORD, hOut:DWORD, charCount:DWORD
    invoke GetStdHandle, -11
    mov hOut, eax
    cmp argc, 3
    jne bad_args
    mov ecx, argv
    mov eax, [ecx+8]
    mov dx, [eax]
    test dx, dx
    jz bad_args
    cmp WORD PTR [eax+2], 0
    jne bad_args
    cmp dx, 0D800h
    jb valid_target
    cmp dx, 0DFFFh
    jbe bad_args
valid_target:
    mov ecx, [ecx+4]
    MOVE_TO_END ecx, dx
    mov esi, ecx
    invoke lstrlenW, esi
    mov charCount, eax
    invoke WriteConsoleW, hOut, esi, charCount, ADDR nWritten, 0
    invoke WriteConsoleW, hOut, OFFSET lineEnd, 2, ADDR nWritten, 0
    xor eax, eax
    ret
bad_args:
    invoke lstrlenW, OFFSET usageText
    mov charCount, eax
    invoke WriteConsoleW, hOut, OFFSET usageText, charCount, ADDR nWritten, 0
    mov eax, 1
    ret
wmain ENDP
END
