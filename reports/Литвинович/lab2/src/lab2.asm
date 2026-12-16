; Lab 2, variant 11 — Win32 console version (MASM, Visual Studio)
; Build: x86 or x64, Console Application, MASM enabled

.386
.MODEL flat, stdcall
OPTION casemap:none

; ---- Win32 API ----
GetStdHandle    PROTO :DWORD
WriteConsoleA   PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ReadConsoleA    PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ExitProcess     PROTO :DWORD

STD_INPUT_HANDLE  EQU -10
STD_OUTPUT_HANDLE EQU -11

.data
    msg_intro   DB 'Lab 2, variant 11', 13, 10
                DB 'Condition: text must not contain both 0 and O/o.', 13, 10
                DB 'Rule: duplicate every lowercase Latin letter.', 13, 10, 13, 10
    msg_intro_len EQU $ - msg_intro

    msg_prompt  DB 'Enter text (up to 100 characters), finish with a dot: '
    msg_prompt_len EQU $ - msg_prompt

    msg_empty   DB 13, 10, 'Error: empty input is not a text.', 13, 10
    msg_empty_len EQU $ - msg_empty

    msg_long    DB 13, 10, 'Error: text is longer than 100 characters.', 13, 10
    msg_long_len EQU $ - msg_long

    msg_source  DB 13, 10, 'Source: '
    msg_source_len EQU $ - msg_source

    msg_ok      DB 13, 10, 'Condition is satisfied.', 13, 10
    msg_ok_len  EQU $ - msg_ok

    msg_fail    DB 13, 10, 'Condition is NOT satisfied: 0 and O/o occur together.', 13, 10
                DB 'The text was not changed.', 13, 10
    msg_fail_len EQU $ - msg_fail

    msg_result  DB 'Result: '
    msg_result_len EQU $ - msg_result

    msg_crlf    DB 13, 10
    msg_crlf_len EQU $ - msg_crlf

    hIn         DD 0
    hOut        DD 0
    written     DD 0
    readCount   DD 0

    source      DB 100 DUP(0)
    result      DB 200 DUP(0)
    source_len  DD 0
    result_len  DD 0
    overflow    DB 0
    inChar      DB 0

.code
; ------------------------------------------------------------
; Print buffer: EDX = ptr, ECX = length
; ------------------------------------------------------------
PRINT_BUF PROC
    PUSH EAX
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH DWORD PTR 0          ; lpReserved
    PUSH OFFSET written       ; lpNumberOfCharsWritten
    PUSH ECX                  ; nNumberOfCharsToWrite
    PUSH EDX                  ; lpBuffer
    PUSH hOut                 ; hConsoleOutput
    CALL WriteConsoleA
    POP EDX
    POP ECX
    POP EBX
    POP EAX
    RET
PRINT_BUF ENDP

; ------------------------------------------------------------
; Read one character -> AL
; ------------------------------------------------------------
READ_CHAR PROC
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH DWORD PTR 0          ; pInputControl
    PUSH OFFSET readCount     ; lpNumberOfCharsRead
    PUSH 1                    ; nNumberOfCharsToRead
    PUSH OFFSET inChar        ; lpBuffer
    PUSH hIn                  ; hConsoleInput
    CALL ReadConsoleA
    MOV AL, inChar
    POP EDX
    POP ECX
    POP EBX
    RET
READ_CHAR ENDP

; ------------------------------------------------------------
; Check condition: ESI = ptr, ECX = len
; Returns AL = 1 if OK (no both 0 and O/o), 0 otherwise
; ------------------------------------------------------------
CHECK_CONDITION PROC
    PUSH EBX
    PUSH ECX
    PUSH ESI
    XOR EBX, EBX              ; BL = found '0', BH = found 'O'/'o'
CHECK_LOOP:
    LODSB
    CMP AL, '0'
    JNE CHK_O
    MOV BL, 1
CHK_O:
    CMP AL, 'O'
    JE FOUND_O
    CMP AL, 'o'
    JNE CHK_NEXT
FOUND_O:
    MOV BH, 1
CHK_NEXT:
    LOOP CHECK_LOOP
    CMP BL, 1
    JNE COND_TRUE
    CMP BH, 1
    JE COND_FALSE
COND_TRUE:
    MOV AL, 1
    JMP CHECK_EXIT
COND_FALSE:
    XOR AL, AL
CHECK_EXIT:
    POP ESI
    POP ECX
    POP EBX
    RET
CHECK_CONDITION ENDP

; ------------------------------------------------------------
; Transform: ESI = src, EDI = dst, ECX = len
; Returns EAX = result length
; ------------------------------------------------------------
TRANSFORM_TEXT PROC
    PUSH EBX
    PUSH ECX
    PUSH ESI
    PUSH EDI
    XOR EBX, EBX
TR_LOOP:
    LODSB
    STOSB
    INC EBX
    CMP AL, 'a'
    JB TR_NEXT
    CMP AL, 'z'
    JA TR_NEXT
    STOSB
    INC EBX
TR_NEXT:
    LOOP TR_LOOP
    MOV EAX, EBX
    POP EDI
    POP ESI
    POP ECX
    POP EBX
    RET
TRANSFORM_TEXT ENDP

; ------------------------------------------------------------
; Main
; ------------------------------------------------------------
main PROC
    ; Get handles
    PUSH STD_INPUT_HANDLE
    CALL GetStdHandle
    MOV hIn, EAX
    PUSH STD_OUTPUT_HANDLE
    CALL GetStdHandle
    MOV hOut, EAX

    ; Intro
    LEA EDX, msg_intro
    MOV ECX, msg_intro_len
    CALL PRINT_BUF

    ; Prompt
    LEA EDX, msg_prompt
    MOV ECX, msg_prompt_len
    CALL PRINT_BUF

    ; Read loop
    XOR EBX, EBX              ; number of stored chars
    MOV overflow, 0
READ_LOOP:
    CALL READ_CHAR
    CMP AL, '.'
    JE INPUT_DONE
    CMP AL, 13                ; ignore CR (Enter) if user presses Enter
    JE READ_LOOP
    CMP AL, 10                ; ignore LF
    JE READ_LOOP
    CMP EBX, 100
    JAE TOO_LONG
    MOV source[EBX], AL
    INC EBX
    JMP READ_LOOP
TOO_LONG:
    MOV overflow, 1
    JMP READ_LOOP

INPUT_DONE:
    MOV source_len, EBX

    CMP overflow, 1
    JE DO_TOO_LONG
    CMP source_len, 0
    JE DO_EMPTY

    ; Print source
    LEA EDX, msg_source
    MOV ECX, msg_source_len
    CALL PRINT_BUF
    LEA EDX, source
    MOV ECX, source_len
    CALL PRINT_BUF
    LEA EDX, msg_crlf
    MOV ECX, msg_crlf_len
    CALL PRINT_BUF

    ; Check condition
    LEA ESI, source
    MOV ECX, source_len
    CALL CHECK_CONDITION
    CMP AL, 1
    JNE DO_FAIL

    LEA EDX, msg_ok
    MOV ECX, msg_ok_len
    CALL PRINT_BUF

    ; Transform
    LEA ESI, source
    LEA EDI, result
    MOV ECX, source_len
    CALL TRANSFORM_TEXT
    MOV result_len, EAX

    LEA EDX, msg_result
    MOV ECX, msg_result_len
    CALL PRINT_BUF
    LEA EDX, result
    MOV ECX, result_len
    CALL PRINT_BUF
    LEA EDX, msg_crlf
    MOV ECX, msg_crlf_len
    CALL PRINT_BUF
    JMP EXIT_PROGRAM

DO_FAIL:
    LEA EDX, msg_fail
    MOV ECX, msg_fail_len
    CALL PRINT_BUF
    JMP EXIT_PROGRAM

DO_EMPTY:
    LEA EDX, msg_empty
    MOV ECX, msg_empty_len
    CALL PRINT_BUF
    JMP EXIT_PROGRAM

DO_TOO_LONG:
    LEA EDX, msg_long
    MOV ECX, msg_long_len
    CALL PRINT_BUF

EXIT_PROGRAM:
    PUSH 0
    CALL ExitProcess
main ENDP

END main