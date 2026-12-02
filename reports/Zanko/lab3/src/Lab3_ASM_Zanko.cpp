#include <iostream>
#include <cstring>
#include <windows.h>

using namespace std;

static inline void collapse_spaces_impl(const char* src, char* dst) {
    __asm {
        mov esi, src
        mov edi, dst
        mov edx, dst
        mov ebx, dst
        xor ecx, ecx

        L_loop :
        mov al, [esi]
            test al, al
            jz L_end

            cmp al, ' '
            je L_space

            mov[edi], al
            mov ebx, edi
            inc edi
            inc esi
            xor ecx, ecx
            jmp L_loop

            L_space :
        inc esi
            cmp edi, edx
            je L_loop
            test ecx, ecx
            jnz L_loop

            mov byte ptr[edi], ' '
            inc edi
            mov ecx, 1
            jmp L_loop

            L_end :
        cmp edi, edx
            je L_zero
            test ecx, ecx
            jz L_zero
            mov edi, ebx

            L_zero :
        mov byte ptr[edi], 0
    }
}

#define REMOVE_EXTRA_SPACES(srcPtr, dstPtr) collapse_spaces_impl((srcPtr), (dstPtr))

int main() {
    setlocale(LC_ALL, "Russian");
    SetConsoleCP(1251);
    SetConsoleOutputCP(1251);

    char input[256];
    char output[256];

    cout << "Введите строку слов: ";
    cin.getline(input, 256);

    REMOVE_EXTRA_SPACES(input, output);

    cout << "\nИсходная строка:   \"" << input << "\"" << endl;
    cout << "Результат (вар. 7): \"" << output << "\"" << endl;

    return 0;
}