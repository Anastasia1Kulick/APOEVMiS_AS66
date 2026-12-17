.intel_syntax noprefix
.text
#ifdef _WIN32
#define INPUT rcx
#define OUTPUT rdx
#else
#define INPUT rdi
#define OUTPUT rsi
#endif
.global eval_integer
.global eval_real

/* The two exported functions receive a pointer to [x,y] and a result pointer.
   Each local procedure leaves its result in ST(0). */
eval_integer:
    fild dword ptr [INPUT]
    fiadd dword ptr [INPUT+4]
    ficom dword ptr [rip+i_hi]
    fnstsw ax
    sahf
    ja .Li_high
    ficom dword ptr [rip+i_lo]
    fnstsw ax
    sahf
    jb .Li_low
    fstp st(0)
    call .Li_middle_calc
    jmp .Li_store
.Li_high:
    fstp st(0)
    call .Li_high_calc
    jmp .Li_store
.Li_low:
    fstp st(0)
    call .Li_low_calc
.Li_store:
    fstp qword ptr [OUTPUT]
    ret
.Li_high_calc:
    fild dword ptr [INPUT]
    fimul dword ptr [INPUT+4]
    fimul dword ptr [rip+i_two]
    fild dword ptr [INPUT]
    fimul dword ptr [rip+i_five]
    faddp st(1), st(0)
    fiadd dword ptr [rip+i_one]
    ret
.Li_low_calc:
    fild dword ptr [INPUT]
    fimul dword ptr [INPUT+4]
    fimul dword ptr [rip+i_two]
    fiadd dword ptr [rip+i_three]
    fild dword ptr [INPUT+4]
    fimul dword ptr [INPUT+4]
    fiadd dword ptr [rip+i_four]
    fdivp st(1), st(0)
    ret
.Li_middle_calc:
    fild dword ptr [INPUT]
    fimul dword ptr [INPUT]
    fimul dword ptr [rip+i_three]
    fild dword ptr [INPUT+4]
    fimul dword ptr [INPUT+4]
    fimul dword ptr [rip+i_two]
    fsubp st(1), st(0)
    fiadd dword ptr [rip+i_one]
    ret

eval_real:
    fld qword ptr [INPUT]
    fadd qword ptr [INPUT+8]
    fcom qword ptr [rip+d_hi]
    fnstsw ax
    sahf
    ja .Ld_high
    fcom qword ptr [rip+d_lo]
    fnstsw ax
    sahf
    jb .Ld_low
    fstp st(0)
    call .Ld_middle_calc
    jmp .Ld_store
.Ld_high:
    fstp st(0)
    call .Ld_high_calc
    jmp .Ld_store
.Ld_low:
    fstp st(0)
    call .Ld_low_calc
.Ld_store:
    fstp qword ptr [OUTPUT]
    ret
.Ld_high_calc:
    fld qword ptr [INPUT]
    fmul qword ptr [INPUT+8]
    fmul qword ptr [rip+d_two]
    fld qword ptr [INPUT]
    fmul qword ptr [rip+d_five]
    faddp st(1), st(0)
    fadd qword ptr [rip+d_one]
    ret
.Ld_low_calc:
    fld qword ptr [INPUT]
    fmul qword ptr [INPUT+8]
    fmul qword ptr [rip+d_two]
    fadd qword ptr [rip+d_three]
    fld qword ptr [INPUT+8]
    fmul qword ptr [INPUT+8]
    fadd qword ptr [rip+d_four]
    fdivp st(1), st(0)
    ret
.Ld_middle_calc:
    fld qword ptr [INPUT]
    fmul qword ptr [INPUT]
    fmul qword ptr [rip+d_three]
    fld qword ptr [INPUT+8]
    fmul qword ptr [INPUT+8]
    fmul qword ptr [rip+d_two]
    fsubp st(1), st(0)
    fadd qword ptr [rip+d_one]
    ret

#ifdef _WIN32
.section .rdata,"dr"
#else
.section .rodata
#endif
.p2align 3
d_hi: .double 9
d_lo: .double -5
d_one: .double 1
d_two: .double 2
d_three: .double 3
d_four: .double 4
d_five: .double 5
i_hi: .long 9
i_lo: .long -5
i_one: .long 1
i_two: .long 2
i_three: .long 3
i_four: .long 4
i_five: .long 5
#ifndef _WIN32
.section .note.GNU-stack,"",@progbits
#endif
