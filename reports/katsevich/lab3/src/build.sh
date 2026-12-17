#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Linux || "$(uname -m)" != x86_64 ]]; then
    echo 'This verification script requires Linux x86-64.' >&2
    exit 1
fi
mkdir -p build
flags=(-std=c++17 -O2 -Wall -Wextra -DLAB3_TEST_WINDOWS_ABI)
for name in main tests tests_first; do
    g++ "${flags[@]}" "$name.cpp" remove_spaces.S -o "build/$name"
done
build/tests_first
build/tests
python3 test_cli.py ./build/main
