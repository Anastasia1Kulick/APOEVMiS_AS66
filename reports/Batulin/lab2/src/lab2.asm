.386
.model flat, stdcall
option casemap:none

GetStdHandle  PROTO :DWORD
ReadConsoleW  PROTO :DWORD, :PTR WORD, :DWORD, :PTR DWORD, :DWORD
WriteConsoleW PROTO :DWORD, :PTR WORD, :DWORD, :PTR DWORD, :DWORD
WriteConsoleA PROTO :DWORD, :PTR BYTE, :DWORD, :PTR DWORD, :DWORD
ExitProcess   PROTO :DWORD
includelib kernel32.lib

MAX_TEXT equ 100
READ_CAPACITY equ MAX_TEXT + 3
STD_INPUT_HANDLE equ -10
STD_OUTPUT_HANDLE equ -11

.const
promptText BYTE "Enter 1 to 100 characters followed by a period.", 13, 10
promptLen equ $ - promptText
ruleText BYTE "Checking whether A-Z and a-z occur equally often.", 13, 10
ruleLen equ $ - ruleText
successText BYTE "Condition is true. Replace each uppercase Russian letter", 13, 10
            BYTE "with the next letter in the alphabet. Ya wraps to A.", 13, 10
            BYTE "Result: "
successLen equ $ - successText
failText BYTE "Condition is false. The text was not transformed.", 13, 10
failLen equ $ - failText
invalidText BYTE "Invalid input. Enter 1 to 100 characters before the period.", 13, 10
invalidLen equ $ - invalidText
newlineText BYTE 13, 10
newlineLen equ $ - newlineText

.code

; Return the number of characters before the first period, or -1.
TextLength PROC USES esi, pText:PTR WORD, unitsRead:DWORD
    mov esi, pText
    mov ecx, unitsRead
    xor eax, eax

find_period:
    test ecx, ecx
    jz bad_text
    mov dx, WORD PTR [esi + eax*2]
    cmp dx, '.'
    je period_found
    cmp dx, 9
    je valid_char
    cmp dx, 32
    jb bad_text

valid_char:
    inc eax
    cmp eax, MAX_TEXT
    ja bad_text
    dec ecx
    jmp find_period

period_found:
    test eax, eax
    jnz length_done

bad_text:
    mov eax, -1

length_done:
    ret
TextLength ENDP

ReadText PROC hInput:DWORD, pText:PTR WORD
    LOCAL unitsRead:DWORD

    invoke ReadConsoleW, hInput, pText, READ_CAPACITY, ADDR unitsRead, 0
    test eax, eax
    jz read_error
    invoke TextLength, pText, unitsRead
    ret

read_error:
    mov eax, -1
    ret
ReadText ENDP

; EDX holds the count of A-Z minus the count of a-z.
HasEqualLatinCaseCounts PROC USES esi, pText:PTR WORD, cch:DWORD
    mov esi, pText
    mov ecx, cch
    xor edx, edx

count_next:
    test ecx, ecx
    jz count_done

    mov ax, WORD PTR [esi]
    cmp ax, 'A'
    jb count_advance
    cmp ax, 'Z'
    jbe count_upper
    cmp ax, 'a'
    jb count_advance
    cmp ax, 'z'
    ja count_advance
    dec edx
    jmp count_advance

count_upper:
    inc edx

count_advance:
    add esi, 2
    dec ecx
    jmp count_next

count_done:
    xor eax, eax
    test edx, edx
    sete al
    ret
HasEqualLatinCaseCounts ENDP

; Update each UTF-16 code unit in place. U+0401 is between U+0415 and U+0416.
ShiftRussianUppercase PROC USES esi, pText:PTR WORD, cch:DWORD
    mov esi, pText
    mov ecx, cch

shift_next:
    test ecx, ecx
    jz shift_done

    mov ax, WORD PTR [esi]
    cmp ax, 0401h
    je from_yo
    cmp ax, 0410h
    jb shift_advance
    cmp ax, 042Fh
    ja shift_advance
    je from_ya
    cmp ax, 0415h
    je from_ye
    inc ax
    jmp shift_write

from_yo:
    mov ax, 0416h
    jmp shift_write

from_ya:
    mov ax, 0410h
    jmp shift_write

from_ye:
    mov ax, 0401h

shift_write:
    mov WORD PTR [esi], ax

shift_advance:
    add esi, 2
    dec ecx
    jmp shift_next

shift_done:
    ret
ShiftRussianUppercase ENDP

PrintMessage PROC hOutput:DWORD, pMessage:PTR BYTE, messageLen:DWORD
    LOCAL unitsWritten:DWORD
    invoke WriteConsoleA, hOutput, pMessage, messageLen, ADDR unitsWritten, 0
    ret
PrintMessage ENDP

PrintResult PROC hOutput:DWORD, pText:PTR WORD, cch:DWORD
    LOCAL unitsWritten:DWORD
    invoke PrintMessage, hOutput, ADDR successText, successLen
    invoke WriteConsoleW, hOutput, pText, cch, ADDR unitsWritten, 0
    invoke PrintMessage, hOutput, ADDR newlineText, newlineLen
    ret
PrintResult ENDP

start PROC
    LOCAL hInput:DWORD
    LOCAL hOutput:DWORD
    LOCAL textLen:DWORD
    LOCAL inputBuffer[READ_CAPACITY]:WORD

    invoke GetStdHandle, STD_INPUT_HANDLE
    mov hInput, eax
    invoke GetStdHandle, STD_OUTPUT_HANDLE
    mov hOutput, eax

    invoke PrintMessage, hOutput, ADDR promptText, promptLen
    invoke ReadText, hInput, ADDR inputBuffer
    cmp eax, -1
    je invalid_input
    mov textLen, eax

    invoke PrintMessage, hOutput, ADDR ruleText, ruleLen
    invoke HasEqualLatinCaseCounts, ADDR inputBuffer, textLen
    test eax, eax
    jz condition_failed

    invoke ShiftRussianUppercase, ADDR inputBuffer, textLen
    invoke PrintResult, hOutput, ADDR inputBuffer, textLen
    invoke ExitProcess, 0

condition_failed:
    invoke PrintMessage, hOutput, ADDR failText, failLen
    invoke ExitProcess, 0

invalid_input:
    invoke PrintMessage, hOutput, ADDR invalidText, invalidLen
    invoke ExitProcess, 1
start ENDP

END start
