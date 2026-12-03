#pragma once
#include <cstddef>

// On Windows x64 the Microsoft ABI is the default. On Linux this attribute
// permits verification of the exact same assembly using the Microsoft ABI.
#if defined(LAB3_TEST_WINDOWS_ABI) && !defined(_WIN32)
#define LAB3_ABI __attribute__((ms_abi))
#else
#define LAB3_ABI
#endif

// Удаляют из data[0..length) байты 0x20 на месте и возвращают новую длину.
// data может быть nullptr только при length == 0; NUL не записывается.
extern "C" LAB3_ABI std::size_t remove_spaces(char* data, std::size_t length);
extern "C" LAB3_ABI std::size_t remove_spaces_second(char* data, std::size_t length);
