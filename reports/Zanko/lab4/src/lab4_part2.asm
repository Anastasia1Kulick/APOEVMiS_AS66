.386
.model flat, stdcall
option casemap :none

; --- Прототипы WinAPI ---
GetStdHandle PROTO :DWORD
ReadConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
WriteConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ExitProcess PROTO :DWORD

; --- Прототипы пользовательских функций ---
CalculateFloat PROTO :DWORD, :DWORD
Branch1F PROTO :DWORD, :DWORD
Branch2F PROTO :DWORD, :DWORD
Branch3F PROTO :DWORD, :DWORD
PrintStr PROTO :DWORD
ReadFloat PROTO
PrintFloat PROTO :DWORD
PrintIntWin PROTO :DWORD   ; <--- Добавлен прототип

includelib kernel32.lib

.data
    promptX   db "Enter float x: ", 0
    promptY   db "Enter float y: ", 0
    resMsg    db "Result y = ", 0
    newline   db 13, 10, 0
    buffer    db 64 dup(0)
    numStr    db 64 dup(0)
    hIn       dd ?
    hOut      dd ?
    
    ; Переменные
    x_val     dd 0.0
    y_val     dd 0.0
    res_val   dd 0.0
    tempInt   dd 0      ; <--- Временная переменная для целых чисел (вместо numStr)
    
    ; Константы float
    fOne      dd 1.0
    fTwo      dd 2.0
    fThree    dd 3.0
    fHundred  dd 100.0
    fTen      dd 10.0
    fMinus5   dd -5.0
    fEight    dd 8.0
    
    bytesRead dd 0
    bytesWritten dd 0

.code
; --- Вывод строки ---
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

; --- Ввод вещественного числа ---
ReadFloat PROC uses ebx ecx edx esi edi
    invoke ReadConsoleA, hIn, addr buffer, 63, addr bytesRead, 0
    
    mov ecx, bytesRead
    mov esi, offset buffer
    xor ebx, ebx        
    xor edx, edx        
    xor edi, edi        
    mov dword ptr [tempInt], 0 

    mov byte ptr [esi+ecx-1], 0
    cmp ecx, 1
    je parse_start
    mov byte ptr [esi+ecx-2], 0

parse_start:
    cmp byte ptr [esi], '-'
    jne parse_int
    mov ebx, 1
    inc esi

parse_int:
    mov al, [esi]
    cmp al, '.'
    je parse_frac
    cmp al, 0
    je parse_done
    sub al, '0'
    imul edx, 10
    movzx eax, al
    add edx, eax
    inc esi
    jmp parse_int

parse_frac:
    inc esi
    cmp byte ptr [esi], 0
    je parse_done
parse_frac_loop:
    mov al, [esi]
    cmp al, 0
    je parse_frac_done
    sub al, '0'
    imul edi, 10
    movzx eax, al
    add edi, eax
    inc dword ptr [tempInt] 
    inc esi
    jmp parse_frac_loop
parse_frac_done:
    ret

parse_done:
    mov [x_val], edx    
    fild dword ptr [x_val]

    cmp dword ptr [tempInt], 0
    je check_sign
    mov [x_val], edi    
    fild dword ptr [x_val]
    
    fld dword ptr [fTen]
    mov ecx, [tempInt]
    dec ecx
pow_loop:
    cmp ecx, 0
    je pow_done
    fmul dword ptr [fTen]
    dec ecx
    jmp pow_loop
pow_done:
    fdivp st(1), st     
    faddp st(1), st     

check_sign:
    test ebx, ebx
    jz read_done
    fchs                
read_done:
    ret
ReadFloat ENDP

; --- Вывод float (2 знака после запятой) ---
PrintFloat PROC uses eax ebx ecx edx edi esi, val:DWORD
    fld dword ptr [val]
    ftst
    fstsw ax
    sahf
    jae pf_positive
    
    mov byte ptr [numStr], '-'
    invoke WriteConsoleA, hOut, addr numStr, 1, addr bytesWritten, 0
    fchs

pf_positive:
    fmul dword ptr [fHundred]
    fistp dword ptr [tempInt] ; <--- ИСПРАВЛЕНО: используем tempInt
    
    mov eax, [tempInt]
    xor edx, edx
    mov ebx, 100
    div ebx             
    
    invoke PrintIntWin, eax
    
    mov byte ptr [numStr], '.'
    invoke WriteConsoleA, hOut, addr numStr, 1, addr bytesWritten, 0
    
    mov eax, edx
    xor edx, edx
    mov ebx, 10
    div ebx             
    
    add al, '0'
    mov [numStr], al
    invoke WriteConsoleA, hOut, addr numStr, 1, addr bytesWritten, 0
    
    mov al, dl
    add al, '0'
    mov [numStr], al
    invoke WriteConsoleA, hOut, addr numStr, 1, addr bytesWritten, 0
    
    ret
PrintFloat ENDP

; --- Вывод целого числа ---
PrintIntWin PROC uses eax ebx ecx edx edi, val:DWORD
    mov eax, val
    mov edi, offset numStr
    add edi, 20
    mov byte ptr [edi], 0
    mov ebx, 10
conv_loop:              ; <--- ИСПРАВЛЕНО: убрана точка из названия метки
    dec edi
    xor edx, edx
    div ebx
    add dl, '0'
    mov [edi], dl
    test eax, eax
    jnz conv_loop
    
    mov eax, offset numStr
    add eax, 20
    sub eax, edi
    invoke WriteConsoleA, hOut, edi, eax, addr bytesWritten, 0
    ret
PrintIntWin ENDP

; --- Главная программа ---
main PROC
    invoke GetStdHandle, -10
    mov hIn, eax
    invoke GetStdHandle, -11
    mov hOut, eax

    invoke PrintStr, addr promptX
    invoke ReadFloat
    fstp dword ptr [x_val]

    invoke PrintStr, addr promptY
    invoke ReadFloat
    fstp dword ptr [y_val]

    invoke CalculateFloat, x_val, y_val
    fstp dword ptr [res_val]

    invoke PrintStr, addr resMsg
    invoke PrintFloat, res_val
    invoke PrintStr, addr newline

    invoke ExitProcess, 0
main ENDP

; --- Функция ветвления (FPU) ---
CalculateFloat PROC xVal:DWORD, yVal:DWORD
    fld xVal
    fadd yVal
    
    fld fEight
    fcomip st, st(1)
    ja branch1_label
    fstp st(0) 
    
    fld xVal
    fadd yVal
    fld fMinus5
    fcomip st, st(1)
    jb branch2_label
    fstp st(0) 
    
    jmp branch3_label

branch1_label:
    invoke Branch1F, xVal, yVal
    ret
branch2_label:
    invoke Branch2F, xVal, yVal
    ret
branch3_label:
    invoke Branch3F, xVal, yVal
    ret
CalculateFloat ENDP

; --- Внутренние процедуры (FPU) ---
Branch1F PROC xVal:DWORD, yVal:DWORD
    fld yVal
    fmul yVal
    fmul fTwo
    fld xVal
    fmul fThree
    faddp st(1), st
    fsub fOne
    ret
Branch1F ENDP

Branch2F PROC xVal:DWORD, yVal:DWORD
    fld xVal
    fmul yVal
    fmul fTwo
    fadd fThree
    fld yVal
    fmul yVal
    fld xVal
    fmul fTwo
    faddp st(1), st
    fadd fOne
    fdivp st(1), st
    ret
Branch2F ENDP

Branch3F PROC xVal:DWORD, yVal:DWORD
    fld xVal
    fmul xVal
    fmul fTwo
    fld yVal
    fmul yVal
    fmul fThree
    fsubp st(1), st
    fadd fTwo
    ret
Branch3F ENDP

END main