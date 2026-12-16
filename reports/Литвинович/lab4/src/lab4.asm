; Lab 4, Variant 11 — Win32 console (MASM, Visual Studio, Win32/x86)
; Section 1: integer commands (with FPU integer ops)
; Section 2: floating-point commands (FPU real ops)
;
; Variant 11:
;   (y + 2x) / (x^2 + 3y^2 + 1),   x + y > 11
;   (4xy)    / (x^2 + 2y^2 + 1),   x + y < -4
;   5x^2 + 2y^2,                   -4 <= x + y <= 11

.386
.MODEL flat, stdcall
OPTION casemap:none

; ---- Win32 API ----
GetStdHandle    PROTO :DWORD
WriteConsoleA   PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ReadConsoleA    PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
wsprintfA       PROTO C :VARARG
ExitProcess     PROTO :DWORD

STD_INPUT_HANDLE  EQU -10
STD_OUTPUT_HANDLE EQU -11

; =========================================================================
; DATA
; =========================================================================
.data
    msg_title   DB 'Lab 4, Variant 11: FPU integer and real commands', 13, 10
                DB 'y = (y+2x)/(x^2+3y^2+1) if x+y>11', 13, 10
                DB 'y = 4xy/(x^2+2y^2+1)    if x+y<-4', 13, 10
                DB 'y = 5x^2+2y^2           if -4<=x+y<=11', 13, 10
                DB 'Enter x and y as integers.', 13, 10, 13, 10
    msg_title_len EQU $ - msg_title

    msg_x       DB 'x = '
    msg_x_len   EQU $ - msg_x
    msg_y       DB 'y = '
    msg_y_len   EQU $ - msg_y

    msg_branch1 DB 13, 10, 'Branch 1: x + y > 11', 13, 10
    msg_branch1_len EQU $ - msg_branch1
    msg_branch2 DB 13, 10, 'Branch 2: x + y < -4', 13, 10
    msg_branch2_len EQU $ - msg_branch2
    msg_branch3 DB 13, 10, 'Branch 3: -4 <= x + y <= 11', 13, 10
    msg_branch3_len EQU $ - msg_branch3

    msg_res_int  DB 13, 10, 'Result (integer, Section 1): '
    msg_res_int_len EQU $ - msg_res_int
    msg_res_real DB 13, 10, 'Result (real, Section 2): '
    msg_res_real_len EQU $ - msg_res_real

    msg_crlf    DB 13, 10
    msg_crlf_len EQU $ - msg_crlf

    msg_errnum  DB 13, 10, 'Error: enter integer numbers.', 13, 10
    msg_errnum_len EQU $ - msg_errnum

    fmt_real    DB '%f', 0
    fmt_int     DB '%d', 0

    hIn         DD 0
    hOut        DD 0
    written     DD 0
    readCount   DD 0

    inBuf       DB 64 DUP(0)
    outBuf      DB 64 DUP(0)

    x_int       DD 0
    y_int       DD 0
    sum_int     DD 0

    res_int     DD 0
    res_real    REAL8 0.0

    ; temp doubles
    x8          REAL8 0.0
    y8          REAL8 0.0
    t1          REAL8 0.0
    t2          REAL8 0.0
    t3          REAL8 0.0

    CONST2      REAL8 2.0
    CONST4      REAL8 4.0
    CONST5      REAL8 5.0

; =========================================================================
; CODE
; =========================================================================
.code

; ------------------------------------------------------------
; PRINT_BUF: EDX = ptr, ECX = len
; ------------------------------------------------------------
PRINT_BUF PROC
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
PRINT_BUF ENDP

; ------------------------------------------------------------
; READ_LINE: reads a line into inBuf, returns EAX = length
; ------------------------------------------------------------
READ_LINE PROC
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH DWORD PTR 0
    PUSH OFFSET readCount
    PUSH 63
    PUSH OFFSET inBuf
    PUSH hIn
    CALL ReadConsoleA

    XOR ECX, ECX
    MOV EBX, readCount
    CMP EBX, 0
    JE RL_DONE
RL_LOOP:
    CMP ECX, EBX
    JAE RL_DONE
    MOV AL, inBuf[ECX]
    CMP AL, 13
    JE RL_DONE
    CMP AL, 10
    JE RL_DONE
    INC ECX
    JMP RL_LOOP
RL_DONE:
    MOV EAX, ECX
    POP EDX
    POP ECX
    POP EBX
    RET
READ_LINE ENDP

; ------------------------------------------------------------
; PARSE_INT: parses signed integer from inBuf (length EAX)
; returns EAX = value, CF=1 on error
; ------------------------------------------------------------
PARSE_INT PROC
    PUSH EBX
    PUSH ECX
    PUSH EDX
    PUSH ESI

    MOV ECX, EAX
    XOR ESI, ESI
    XOR EAX, EAX
    XOR EDX, EDX

SKIP_SP:
    CMP ESI, ECX
    JAE ERR
    MOV BL, inBuf[ESI]
    CMP BL, ' '
    JNE CHK_SIGN
    INC ESI
    JMP SKIP_SP

CHK_SIGN:
    MOV BL, inBuf[ESI]
    CMP BL, '-'
    JNE CHK_PLUS
    MOV EDX, 1
    INC ESI
    JMP DIGIT_LOOP
CHK_PLUS:
    CMP BL, '+'
    JNE DIGIT_LOOP
    INC ESI

DIGIT_LOOP:
    CMP ESI, ECX
    JAE DIGITS_DONE
    MOV BL, inBuf[ESI]
    CMP BL, '0'
    JB DIGITS_DONE
    CMP BL, '9'
    JA DIGITS_DONE
    SUB BL, '0'
    IMUL EAX, EAX, 10
    MOVZX EBX, BL
    ADD EAX, EBX
    INC ESI
    JMP DIGIT_LOOP

DIGITS_DONE:
    CMP EDX, 1
    JNE OK
    NEG EAX
OK:
    CLC
    JMP EXIT_PI

ERR:
    STC

EXIT_PI:
    POP ESI
    POP EDX
    POP ECX
    POP EBX
    RET
PARSE_INT ENDP

; ------------------------------------------------------------
; BRANCH 1: (y + 2x) / (x^2 + 3y^2 + 1)
; ------------------------------------------------------------
BRANCH1 PROC
    ; t1 = y + 2x
    FLD x8
    FADD ST(0), ST(0)       ; 2x
    FADD y8                 ; 2x + y
    FSTP t1

    ; t2 = x^2
    FLD x8
    FMUL ST(0), ST(0)
    FSTP t2

    ; t3 = y^2
    FLD y8
    FMUL ST(0), ST(0)
    FSTP t3

    ; denominator = x^2 + 3y^2 + 1
    FLD t3
    FLD ST(0)
    FADD ST(0), ST(0)       ; 2y^2
    FADDP ST(1), ST(0)      ; 3y^2
    FADD t2                 ; + x^2
    FLD1
    FADDP ST(1), ST(0)      ; + 1
    FSTP t2                 ; t2 = denominator

    ; res = t1 / t2
    FLD t1
    FDIV t2
    FSTP res_real
    RET
BRANCH1 ENDP

; ------------------------------------------------------------
; BRANCH 2: 4xy / (x^2 + 2y^2 + 1)
; ------------------------------------------------------------
BRANCH2 PROC
    ; t1 = 4xy
    FLD x8
    FMUL y8                 ; x*y
    FLD CONST4
    FMULP ST(1), ST(0)      ; 4xy
    FSTP t1

    ; t2 = x^2
    FLD x8
    FMUL ST(0), ST(0)
    FSTP t2

    ; t3 = y^2
    FLD y8
    FMUL ST(0), ST(0)
    FSTP t3

    ; denominator = x^2 + 2y^2 + 1
    FLD t3
    FADD ST(0), ST(0)       ; 2y^2
    FADD t2                 ; + x^2
    FLD1
    FADDP ST(1), ST(0)      ; + 1
    FSTP t2

    FLD t1
    FDIV t2
    FSTP res_real
    RET
BRANCH2 ENDP

; ------------------------------------------------------------
; BRANCH 3: 5x^2 + 2y^2
; ------------------------------------------------------------
BRANCH3 PROC
    ; t1 = 5x^2
    FLD x8
    FMUL ST(0), ST(0)       ; x^2
    FLD CONST5
    FMULP ST(1), ST(0)      ; 5x^2
    FSTP t1

    ; t2 = 2y^2
    FLD y8
    FMUL ST(0), ST(0)       ; y^2
    FADD ST(0), ST(0)       ; 2y^2
    FSTP t2

    ; result = t1 + t2
    FLD t1
    FADD t2
    FSTP res_real
    RET
BRANCH3 ENDP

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

    FINIT

    LEA EDX, msg_title
    MOV ECX, msg_title_len
    CALL PRINT_BUF

    ; --- read x ---
    LEA EDX, msg_x
    MOV ECX, msg_x_len
    CALL PRINT_BUF
    CALL READ_LINE
    CALL PARSE_INT
    JC BAD_INPUT
    MOV x_int, EAX

    ; --- read y ---
    LEA EDX, msg_y
    MOV ECX, msg_y_len
    CALL PRINT_BUF
    CALL READ_LINE
    CALL PARSE_INT
    JC BAD_INPUT
    MOV y_int, EAX

    ; integer sum
    MOV EAX, x_int
    ADD EAX, y_int
    MOV sum_int, EAX

    ; convert x, y to double
    FILD x_int
    FSTP x8
    FILD y_int
    FSTP y8

    ; --- choose branch (integer comparison) ---
    CMP sum_int, 11
    JG  DO_B1
    CMP sum_int, -4
    JL  DO_B2
    JMP DO_B3

DO_B1:
    LEA EDX, msg_branch1
    MOV ECX, msg_branch1_len
    CALL PRINT_BUF
    CALL BRANCH1
    JMP SHOW_RES

DO_B2:
    LEA EDX, msg_branch2
    MOV ECX, msg_branch2_len
    CALL PRINT_BUF
    CALL BRANCH2
    JMP SHOW_RES

DO_B3:
    LEA EDX, msg_branch3
    MOV ECX, msg_branch3_len
    CALL PRINT_BUF
    CALL BRANCH3

SHOW_RES:
    ; --- Section 2: real result via wsprintfA ---
    LEA EDX, msg_res_real
    MOV ECX, msg_res_real_len
    CALL PRINT_BUF

    FLD res_real
    SUB ESP, 8
    FSTP QWORD PTR [ESP]    ; push double argument
    PUSH OFFSET fmt_real
    PUSH OFFSET outBuf
    CALL wsprintfA
    ADD ESP, 20             ; cdecl: 4 args * 4 + 8 bytes double = 20? (fmt, out, double, alignment)
    LEA EDX, outBuf
    MOV ECX, EAX            ; wsprintfA returns length in EAX
    CALL PRINT_BUF

    ; --- Section 1: integer result (truncated) ---
    LEA EDX, msg_res_int
    MOV ECX, msg_res_int_len
    CALL PRINT_BUF

    FLD res_real
    FISTP res_int
    MOV EAX, res_int
    PUSH EAX
    PUSH OFFSET fmt_int
    PUSH OFFSET outBuf
    CALL wsprintfA
    ADD ESP, 12
    LEA EDX, outBuf
    MOV ECX, EAX
    CALL PRINT_BUF

    LEA EDX, msg_crlf
    MOV ECX, msg_crlf_len
    CALL PRINT_BUF
    JMP EXIT_PROG

BAD_INPUT:
    LEA EDX, msg_errnum
    MOV ECX, msg_errnum_len
    CALL PRINT_BUF

EXIT_PROG:
    PUSH 0
    CALL ExitProcess
MAIN ENDP

END MAIN
