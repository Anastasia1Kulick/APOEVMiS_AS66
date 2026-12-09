.686
.model flat, C
option casemap:none
printf PROTO C :PTR BYTE, :VARARG
scanf PROTO C :PTR BYTE, :VARARG
includelib libcmt.lib
includelib legacy_stdio_definitions.lib
.data
x SDWORD ?
y SDWORD ?
two SDWORD 2
three SDWORD 3
four SDWORD 4
five SDWORD 5
seven SDWORD 7
upper SDWORD 8
lower SDWORD -12
answer REAL8 ?
prompt BYTE "Enter x and y (integer): ",0
inputFmt BYTE "%d %d",0
outputFmt BYTE "F(x,y) = %.12g",13,10,0
badInput BYTE "Expected two integer values.",13,10,0
.code
Above PROC
    fild y
    fimul y
    fimul two
    fild x
    fimul three
    faddp st(1), st(0)
    fisub five
    ret
Above ENDP

Below PROC
    fild x
    fimul y
    fiadd seven
    fild x
    fimul x
    fimul two
    fiadd four
    fdivp st(1), st(0)
    ret
Below ENDP

Middle PROC
    fild x
    fimul x
    fimul four
    fild y
    fimul y
    fimul three
    fsubp st(1), st(0)
    fiadd four
    ret
Middle ENDP

Evaluate PROC
    fild x
    fimul y
    fld st(0)
    ficomp upper
    fstsw ax
    sahf
    ja use_above
    ficomp lower
    fstsw ax
    sahf
    jb use_below
    call Middle
    ret
use_above:
    fstp st(0)
    call Above
    ret
use_below:
    call Below
    ret
Evaluate ENDP

PUBLIC main
main PROC C
    invoke printf, OFFSET prompt
    invoke scanf, OFFSET inputFmt, OFFSET x, OFFSET y
    cmp eax, 2
    jne invalid_input
    call Evaluate
    fstp answer
    invoke printf, OFFSET outputFmt, answer
    xor eax, eax
    ret
invalid_input:
    invoke printf, OFFSET badInput
    mov eax, 1
    ret
main ENDP
END
