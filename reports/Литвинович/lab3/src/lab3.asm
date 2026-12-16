; Lab 3, Variant 11 — Win32 console version (MASM, Visual Studio, Win32/x86)

.386
.MODEL flat, stdcall
OPTION casemap:none

GetStdHandle    PROTO :DWORD
WriteConsoleA   PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ReadConsoleA    PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ExitProcess     PROTO :DWORD

STD_INPUT_HANDLE  EQU -10
STD_OUTPUT_HANDLE EQU -11

; =========================================================================
; MACRO DEFINITIONS
; =========================================================================

PRINT_STR MACRO msg
    LOCAL PS_LEN, PS_DONE
    PUSH EAX
    PUSH ECX
    PUSH EDX
    LEA EDX, msg
    XOR ECX, ECX
PS_LEN:
    CMP BYTE PTR [EDX], '$'
    JE PS_DONE
    INC EDX
    INC ECX
    JMP PS_LEN
PS_DONE:
    LEA EDX, msg
    CALL PRINT_BUF_PROC
    POP EDX
    POP ECX
    POP EAX
ENDM

PRINT_BUF MACRO buf, len
    PUSH EAX
    PUSH ECX
    PUSH EDX
    LEA EDX, buf
    MOV ECX, len
    CALL PRINT_BUF_PROC
    POP EDX
    POP ECX
    POP EAX
ENDM

REPLACE_WORDS MACRO src_buf, src_len, dst_buf, dst_len, target_char
    LOCAL MAIN_LOOP, COPY_SPACES, CHECK_WORD, COMPARE_CHARS
    LOCAL REPLACE_WITH_DOLLAR, SKIP_WORD_LOOP, SKIP_DONE
    LOCAL COPY_WORD_LOOP, COPY_DONE, MACRO_END, NORM_DONE

    PUSH EAX
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH ESI
    PUSH EDI

    LEA ESI, src_buf
    LEA EDI, dst_buf
    MOV ECX, src_len
    XOR EBX, EBX

    MOV DL, target_char
    CMP DL, 'a'
    JB NORM_DONE
    CMP DL, 'z'
    JA NORM_DONE
    SUB DL, 20h
NORM_DONE:

MAIN_LOOP:
    JCXZ MACRO_END

    MOV AL, [ESI]
    CMP AL, ' '
    JNE CHECK_WORD

COPY_SPACES:
    MOV [EDI], AL
    INC ESI
    INC EDI
    INC EBX
    DEC ECX
    JMP MAIN_LOOP

CHECK_WORD:
    MOV DH, AL
    CMP DH, 'a'
    JB COMPARE_CHARS
    CMP DH, 'z'
    JA COMPARE_CHARS
    SUB DH, 20h

COMPARE_CHARS:
    CMP DH, DL
    JE REPLACE_WITH_DOLLAR

COPY_WORD_LOOP:
    JCXZ COPY_DONE
    MOV AL, [ESI]
    CMP AL, ' '
    JE COPY_DONE
    MOV [EDI], AL
    INC ESI
    INC EDI
    INC EBX
    DEC ECX
    JMP COPY_WORD_LOOP

COPY_DONE:
    JMP MAIN_LOOP

REPLACE_WITH_DOLLAR:
    MOV BYTE PTR [EDI], '$'
    INC EDI
    INC EBX

SKIP_WORD_LOOP:
    JCXZ SKIP_DONE
    MOV AL, [ESI]
    CMP AL, ' '
    JE SKIP_DONE
    INC ESI
    DEC ECX
    JMP SKIP_WORD_LOOP

SKIP_DONE:
    JMP MAIN_LOOP

MACRO_END:
    MOV dst_len, EBX

    POP EDI
    POP ESI
    POP EDX
    POP ECX
    POP EBX
    POP EAX
ENDM

; =========================================================================
; DATA
; =========================================================================
.data
    msg_title   DB 'Lab 3, Variant 11: Replace words starting with a given letter by $', 13, 10, '$'
    msg_in_str  DB 'Enter string of words: $'
    msg_in_chr  DB 13, 10, 'Enter starting letter: $'
    msg_empty   DB 13, 10, 'Error: empty string entered.', 13, 10, '$'
    msg_src     DB 13, 10, 13, 10, 'Source string : $'
    msg_res     DB 13, 10, 'Result string : $'
    msg_crlf    DB 13, 10, '$'

    hIn         DD 0
    hOut        DD 0
    written     DD 0
    readCount   DD 0
    inChar      DB 0

    src_str     DB 256 DUP(0)
    src_count   DD 0
    dst_str     DB 256 DUP(0)
    dst_count   DD 0
    target_let  DB '?'

; =========================================================================
; CODE
; =========================================================================
.code

; ------------------------------------------------------------
; PRINT_BUF_PROC: EDX = ptr, ECX = length
; ------------------------------------------------------------
PRINT_BUF_PROC PROC
    PUSH EAX
    PUSH ECX
    PUSH EDX
    PUSH DWORD PTR 0
    PUSH OFFSET written
    PUSH ECX
    PUSH EDX
    PUSH hOut
    CALL WriteConsoleA
    POP EDX
    POP ECX
    POP EAX
    RET
PRINT_BUF_PROC ENDP

; ------------------------------------------------------------
; READ_CHAR_PROC: reads one char -> AL
; ------------------------------------------------------------
READ_CHAR_PROC PROC
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH DWORD PTR 0
    PUSH OFFSET readCount
    PUSH 1
    PUSH OFFSET inChar
    PUSH hIn
    CALL ReadConsoleA
    MOV AL, inChar
    POP EDX
    POP ECX
    POP EBX
    RET
READ_CHAR_PROC ENDP

; ------------------------------------------------------------
; MAIN
; ------------------------------------------------------------
MAIN PROC
    PUSH STD_INPUT_HANDLE
    CALL GetStdHandle
    MOV hIn, EAX
    PUSH STD_OUTPUT_HANDLE
    CALL GetStdHandle
    MOV hOut, EAX

    PRINT_STR msg_title
    PRINT_STR msg_in_str

    ; Read a line into src_str
    PUSH DWORD PTR 0
    PUSH OFFSET readCount
    PUSH 255
    PUSH OFFSET src_str
    PUSH hIn
    CALL ReadConsoleA

    ; Trim trailing CR/LF, count into src_count
    XOR ECX, ECX
    MOV EBX, readCount
    CMP EBX, 0
    JE EMPTY_ERROR

TRIM_LOOP:
    CMP ECX, EBX
    JAE TRIM_DONE
    MOV AL, src_str[ECX]
    CMP AL, 13
    JE TRIM_DONE
    CMP AL, 10
    JE TRIM_DONE
    INC ECX
    JMP TRIM_LOOP

TRIM_DONE:
    CMP ECX, 0
    JE EMPTY_ERROR
    MOV src_count, ECX

    ; Read target starting letter
    PRINT_STR msg_in_chr
    CALL READ_CHAR_PROC

WAIT_LETTER:
    CMP AL, 13
    JE READ_AGAIN
    CMP AL, 10
    JE READ_AGAIN
    JMP GOT_LETTER
READ_AGAIN:
    CALL READ_CHAR_PROC
    JMP WAIT_LETTER

GOT_LETTER:
    MOV target_let, AL

    REPLACE_WORDS src_str, src_count, dst_str, dst_count, target_let

    PRINT_STR msg_src
    PRINT_BUF src_str, src_count

    PRINT_STR msg_res
    PRINT_BUF dst_str, dst_count
    PRINT_STR msg_crlf
    JMP EXIT_PROG

EMPTY_ERROR:
    PRINT_STR msg_empty

EXIT_PROG:
    PUSH 0
    CALL ExitProcess
MAIN ENDP

END MAIN
