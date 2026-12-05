.386
.model flat, stdcall
option casemap :none

; --- Прототипы функций WinAPI ---
GetStdHandle PROTO :DWORD
ReadConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
WriteConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ExitProcess PROTO :DWORD

; --- Прототипы пользовательских функций ---
CalculateFunc PROTO :DWORD, :DWORD
Branch1 PROTO :DWORD, :DWORD
Branch2 PROTO :DWORD, :DWORD
Branch3 PROTO :DWORD, :DWORD
PrintStr PROTO :DWORD
ReadInt PROTO
PrintInt PROTO :DWORD

includelib kernel32.lib

.data
    promptX   db "Enter integer x: ", 0
    promptY   db "Enter integer y: ", 0
    resMsg    db "Result y = ", 0
    newline   db 13, 10, 0
    buffer    db 32 dup(0)
    numStr    db 32 dup(0)
    hIn       dd ?
    hOut      dd ?
    x         dd 0
    y         dd 0
    res       dd 0
    bytesRead dd 0
    bytesWritten dd 0

.code
; --- Вспомогательная функция: вывод строки ---
PrintStr PROC uses ebx esi, pStr:DWORD
    mov esi, pStr
    xor ebx, ebx
len_loop:
    cmp byte ptr [esi+ebx], 0
    je len_done
    inc ebx
    jmp len_loop
len_done:
    invoke WriteConsoleA, hOut, pStr, ebx, addr bytesWritten, 0
    ret
PrintStr ENDP

; --- Вспомогательная функция: ввод целого числа ---
ReadInt PROC uses ebx ecx edx esi
    invoke ReadConsoleA, hIn, addr buffer, 31, addr bytesRead, 0
    mov ecx, bytesRead
    mov esi, offset buffer
    xor ebx, ebx        ; флаг отрицательного числа
    xor edx, edx        ; накопленное значение
next_char:
    mov al, [esi]
    cmp al, 13
    je done_read
    cmp al, 10
    je done_read
    cmp al, '-'
    jne is_digit
    mov ebx, 1          ; отмечаем отрицательное число
    jmp next_step
is_digit:
    sub al, '0'
    imul edx, 10
    movzx eax, al
    add edx, eax
next_step:
    inc esi
    loop next_char
done_read:
    mov eax, edx
    test ebx, ebx
    jz ret_read
    neg eax
ret_read:
    ret
ReadInt ENDP

; --- Вспомогательная функция: вывод целого числа ---
PrintInt PROC uses eax ebx ecx edx edi, val:DWORD
    mov eax, val
    mov edi, offset numStr
    add edi, 31
    mov byte ptr [edi], 0
    mov ebx, 10
    test eax, eax
    jns convert
    neg eax
    mov byte ptr [edi-1], '-'
    dec edi
convert:
    dec edi
    xor edx, edx
    div ebx
    add dl, '0'
    mov [edi], dl
    test eax, eax
    jnz convert
    invoke PrintStr, edi
    ret
PrintInt ENDP

; --- Главная программа ---
main PROC
    invoke GetStdHandle, -10    ; STD_INPUT_HANDLE
    mov hIn, eax
    invoke GetStdHandle, -11    ; STD_OUTPUT_HANDLE
    mov hOut, eax

    ; Ввод X
    invoke PrintStr, addr promptX
    invoke ReadInt
    mov x, eax

    ; Ввод Y
    invoke PrintStr, addr promptY
    invoke ReadInt
    mov y, eax

    ; Вычисление
    invoke CalculateFunc, x, y
    mov res, eax

    ; Вывод результата
    invoke PrintStr, addr resMsg
    invoke PrintInt, res
    invoke PrintStr, addr newline

    invoke ExitProcess, 0
main ENDP

; --- Функция ветвления ---
CalculateFunc PROC xVal:DWORD, yVal:DWORD
    mov eax, xVal
    add eax, yVal
    cmp eax, 8
    jg  branch1_label
    cmp eax, -5
    jl  branch2_label
    jmp branch3_label

branch1_label:
    invoke Branch1, xVal, yVal
    ret
branch2_label:
    invoke Branch2, xVal, yVal
    ret
branch3_label:
    invoke Branch3, xVal, yVal
    ret
CalculateFunc ENDP

; --- Внутренние процедуры ---
Branch1 PROC xVal:DWORD, yVal:DWORD
    mov eax, yVal
    imul eax, eax
    mov ebx, 2
    imul eax, ebx
    mov ebx, xVal
    mov edx, 3
    imul ebx, edx
    add eax, ebx
    sub eax, 1
    ret
Branch1 ENDP

Branch2 PROC xVal:DWORD, yVal:DWORD
    mov eax, xVal
    imul eax, yVal
    mov ebx, 2
    imul eax, ebx
    add eax, 3
    mov edx, eax

    mov eax, yVal
    imul eax, eax
    mov ebx, xVal
    mov ecx, 2
    imul ebx, ecx
    add eax, ebx
    add eax, 1
    mov ebx, eax

    mov eax, edx
    cdq
    idiv ebx
    ret
Branch2 ENDP

Branch3 PROC xVal:DWORD, yVal:DWORD
    mov eax, xVal
    imul eax, eax
    mov ebx, 2
    imul eax, ebx
    mov ebx, yVal
    imul ebx, ebx
    mov ecx, 3
    imul ebx, ecx
    sub eax, ebx
    add eax, 2
    ret
Branch3 ENDP

END main