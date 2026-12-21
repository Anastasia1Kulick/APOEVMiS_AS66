.386
.model flat, C
option casemap:none

includelib msvcrtd.lib
includelib oldnames.lib
includelib legacy_stdio_definitions.lib
includelib ucrt.lib

EXTERN printf:PROC
EXTERN scanf:PROC
EXTERN ExitProcess@4:PROC

.data
    msgX    db "Enter x: ", 0
    msgY    db "Enter y: ", 0
    fmtIn   db "%d", 0
    fmtOut  db "F(x,y) = %d", 13, 10, 0
    msgZero db "Error: division by zero!", 13, 10, 0

    x       dd ?
    y       dd ?
    result  dd ?

.code

main PROC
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

    ; Сравнение x - y
    mov eax, x
    sub eax, y

    cmp eax, 2
    jg branch1

    cmp eax, -4
    jl branch2

    ; Ветка 3:
    ; F = x*x - 2*y + 3

    mov eax, x
    imul eax, x

    mov ebx, y
    imul ebx, 2

    sub eax, ebx
    add eax, 3

    mov result, eax
    jmp print_result

branch1:
    ; Ветка 1:
    ; F = (x*x - 4*y + 5) / (x*x + 2)

    mov eax, x
    imul eax, x
    mov ecx, eax

    mov ebx, y
    imul ebx, 4

    sub ecx, ebx
    add ecx, 5

    mov eax, x
    imul eax, x
    add eax, 2

    cmp eax, 0
    je division_error

    mov ebx, eax
    mov eax, ecx
    cdq
    idiv ebx

    mov result, eax
    jmp print_result

branch2:
    ; Ветка 2:
    ; F = (2*x + y) / (3*x*x + 4)

    mov eax, x
    imul eax, 2
    add eax, y
    mov ecx, eax

    mov eax, x
    imul eax, x
    imul eax, 3
    add eax, 4

    cmp eax, 0
    je division_error

    mov ebx, eax
    mov eax, ecx
    cdq
    idiv ebx

    mov result, eax
    jmp print_result

print_result:
    push result
    push OFFSET fmtOut
    call printf
    add esp, 8
    jmp finish

division_error:
    push OFFSET msgZero
    call printf
    add esp, 4

finish:
    push 0
    call ExitProcess@4

main ENDP

END main
