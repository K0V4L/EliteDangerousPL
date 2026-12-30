#!/bin/bash
# Buduje własną wersję biblioteki DINPUT8.dll na Linuksie lub Macu.
#   pip install ziglang==0.17.1
#   bash biblioteka/zbuduj.sh
set -euo pipefail
TU="$(cd "$(dirname "$0")" && pwd)"
WERSJA=154b74ffce39b74ef352386c1f83b784008c3c32
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git clone -q https://github.com/Gitveu/ed-localization-fix "$TMP/zrodlo"
cd "$TMP/zrodlo"
git checkout -q "$WERSJA"
git -c core.autocrlf=false apply "$TU/dinput8.patch"
cp "$TU/ed_pl_html.h" cyrillic-hook/
cd cyrillic-hook
ZIG_GLOBAL_CACHE_DIR="${ZIG_GLOBAL_CACHE_DIR:-$TMP/cache}" python3 -m ziglang c++ -target x86_64-windows-gnu -std=c++20 -O2 -shared \
  -fms-extensions -Wno-everything -s '-DED_FIX_GIT_HASH="pl"' dinput8.cpp dinput8.def -luser32 -lgdi32 -o "$TMP/DINPUT8.dll"
cp "$TMP/DINPUT8.dll" "$TU/DINPUT8.dll"
echo "Gotowe: $TU/DINPUT8.dll"
python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$TU/DINPUT8.dll"
