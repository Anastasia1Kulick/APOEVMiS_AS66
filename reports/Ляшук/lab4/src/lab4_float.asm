
.686
.model flat, stdcall
option casemap:none

includelib msvcrt.lib

EXTERN printf:PROC
EXTERN scanf:PROC
EXTERN ExitProcess@4:PROC

.data
    msgX    db "Enter x: ", 0
    msgY    db "Enter y: ", 0
    fmtIn   db "%lf", 0
    fmtOut  db "F(x,y) = %.6f", 13, 10, 0

    x       REAL8 ?
    y       REAL8 ?
    diff    REAL8 ?
    result  REAL8 ?

    two     REAL8 2.0
    minus4  REAL8 -4.0
    three   REAL8 3.0
    four    REAL8 4.0
    five    REAL8 5.0

.code

; ==========================================
; Главная функция вычисления
; ==========================================

Calculate PROC

    ; Вычисляем x - y
    fld x
    fsub y
    fstp diff

    ; Проверяем условие x - y > 2
    fld diff
    fcomp two
    fnstsw ax
    sahf
    ja branch1_call

    ; Проверяем условие x - y < -4
    fld diff
    fcomp minus4
    fnstsw ax
    sahf
    jb branch2_call

    ; Иначе выполняется третья ветвь
    call Branch3
    ret

branch1_call:
    call Branch1
    ret

branch2_call:
    call Branch2
    ret

Calculate ENDP


; ==========================================
; Ветвь 1: (x*x - 4*y + 5) / (x*x + 2)
; Условие: x - y > 2
; ==========================================

Branch1 PROC

    ; Числитель: x*x - 4*y + 5
    fld x
    fmul x

    fld y
    fmul four

    fsubp st(1), st(0)

    fld five
    faddp st(1), st(0)

    ; Знаменатель: x*x + 2
    fld x
    fmul x

    fld two
    faddp st(1), st(0)

    ; Деление числителя на знаменатель
    fdivp st(1), st(0)

    fstp result
    ret

Branch1 ENDP


; ==========================================
; Ветвь 2: (2*x + y) / (3*x*x + 4)
; Условие: x - y < -4
; ==========================================

Branch2 PROC

    ; Числитель: 2*x + y
    fld x
    fmul two

    fld y
    faddp st(1), st(0)

    ; Знаменатель: 3*x*x + 4
    fld x
    fmul x
    fmul three

    fld four
    faddp st(1), st(0)

    ; Деление числителя на знаменатель
    fdivp st(1), st(0)

    fstp result
    ret

Branch2 ENDP


; ==========================================
; Ветвь 3: x*x - 2*y + 3
; Условие: -4 <= x - y <= 2
; ==========================================

Branch3 PROC

    fld x
    fmul x

    fld y
    fmul two

    fsubp st(1), st(0)

    fld three
    faddp st(1), st(0)

    fstp result
    ret

Branch3 ENDP


; ==========================================
; Главная процедура программы
; ==========================================

main PROC

    fninit

    ; Ввод x
    push OFFSET msgX
    call printf
    add esp, 4

    push OFFSET x
    push OFFSET fmtIn
    call scanf
    add esp, 8

    ; Ввод y
    push OFFSET msgY
    call printf
    add esp, 4

    push OFFSET y
    push OFFSET fmtIn
    call scanf
    add esp, 8

    ; Вычисление функции
    call Calculate

    ; Вывод результата
    push DWORD PTR result+4
    push DWORD PTR result
    push OFFSET fmtOut
    call printf
    add esp, 12

    ; Завершение программы
    push 0
    call ExitProcess@4

main ENDP

END main
