.686
.model flat, C
option casemap:none
printf PROTO C :PTR BYTE, :VARARG
scanf PROTO C :PTR BYTE, :VARARG
includelib libcmt.lib
includelib legacy_stdio_definitions.lib
.data
x REAL8 ?
y REAL8 ?
two REAL8 2.0
three REAL8 3.0
four REAL8 4.0
five REAL8 5.0
seven REAL8 7.0
upper REAL8 8.0
lower REAL8 -12.0
answer REAL8 ?
prompt BYTE "Enter x and y (real): ",0
inputFmt BYTE "%lf %lf",0
outputFmt BYTE "F(x,y) = %.12g",13,10,0
badInput BYTE "Expected two real values.",13,10,0
.code
Above PROC
    fld y
    fmul y
    fmul two
    fld x
    fmul three
    faddp st(1), st(0)
    fsub five
    ret
Above ENDP

Below PROC
    fld x
    fmul y
    fadd seven
    fld x
    fmul x
    fmul two
    fadd four
    fdivp st(1), st(0)
    ret
Below ENDP

Middle PROC
    fld x
    fmul x
    fmul four
    fld y
    fmul y
    fmul three
    fsubp st(1), st(0)
    fadd four
    ret
Middle ENDP

Evaluate PROC
    fld x
    fmul y
    fld st(0)
    fcomp upper
    fstsw ax
    sahf
    ja use_above
    fcomp lower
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
