@echo off
setlocal
cd /d "%~dp0"
chcp 65001 >nul
where g++ >nul 2>&1
if errorlevel 1 (
    if exist "C:\msys64\ucrt64\bin\g++.exe" set "PATH=C:\msys64\ucrt64\bin;%PATH%"
)
where g++ >nul 2>&1
if errorlevel 1 (
    echo ERROR: g++ not found. Install MSYS2 UCRT64 GCC. See README.md.
    exit /b 1
)
g++ -dumpmachine | findstr /i "x86_64-w64-mingw32" >nul
if errorlevel 1 (
    echo ERROR: Use a native Windows x86-64 MinGW-w64 g++ compiler.
    exit /b 1
)
if not exist build mkdir build
set "FLAGS=-std=c++17 -Wall -Wextra -Wpedantic -O2 -finput-charset=UTF-8 -fexec-charset=UTF-8 -static"
g++ %FLAGS% main.cpp remove_spaces.S -o build\lab3.exe || exit /b 1
g++ %FLAGS% tests_first.cpp remove_spaces.S -o build\tests_first.exe || exit /b 1
g++ %FLAGS% tests.cpp remove_spaces.S -o build\tests.exe || exit /b 1
echo Build OK: build\lab3.exe
build\tests_first.exe || exit /b 1
build\tests.exe || exit /b 1
where py >nul 2>&1
if not errorlevel 1 (
    py -3 test_cli.py build\lab3.exe || exit /b 1
) else (
    where python >nul 2>&1
    if errorlevel 1 (
        echo ERROR: Python 3 not found. Required for CLI tests.
        exit /b 1
    )
    python test_cli.py build\lab3.exe || exit /b 1
)
echo All tests passed.
