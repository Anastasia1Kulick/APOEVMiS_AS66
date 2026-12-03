// Windows x86-64, Microsoft x64 ABI, Intel syntax (GNU assembler).
// RCX = data, RDX = length, RAX = result (new length).
// R8 = read index, R9 = write index, R10B = current byte.
// Only volatile registers are used. No stack or NUL terminator is needed.
.intel_syntax noprefix
.macro REMOVE_SPACES
    xor r8, r8
    xor r9, r9
1:
    cmp r8, rdx
    jae 3f
    mov r10b, BYTE PTR [rcx + r8]
    inc r8
    cmp r10b, 0x20
    je 1b
    mov BYTE PTR [rcx + r9], r10b
    inc r9
    jmp 1b
3:
    mov rax, r9
.endm

.text
.p2align 4
.globl remove_spaces
remove_spaces:
    REMOVE_SPACES
    ret

.p2align 4
.globl remove_spaces_second
remove_spaces_second:
    REMOVE_SPACES
    ret

#ifndef _WIN32
.section .note.GNU-stack,"",@progbits
#endif
