#!/bin/bash
# Pakuje całe spolszczenie do jednego pliku ZIP.
#   bash narzedzia/spakuj.sh SCIEZKA/ed_loc_ru.bin WYNIK.zip
# ed_loc_ru.bin pochodzi z packs/Spolszczenie-PL/files w projekcie Kaofan1.
set -euo pipefail
[ $# -eq 2 ] || { sed -n 2,4p "$0"; exit 1; }
TU="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
D="$TMP/Elite-Dangerous-PL"
mkdir -p "$D/slownik" "$D/poprawki" "$D/biblioteka" "$D/windows"
cp "$1" "$D/slownik/ed_loc_ru.bin"
cp "$TU/instaluj.sh" "$D/"
cp "$TU"/poprawki/ed_*.json "$D/poprawki/"
cp "$TU"/biblioteka/* "$D/biblioteka/"
cp "$1" "$TU/biblioteka/DINPUT8.dll" "$TU"/poprawki/ed_*.json "$D/windows/"
printf '%s\n' config_version=1 enable_loc=1 enable_raw=1 auto_ru_only=1 ui_fov_fix=0 \
  ui_lang_en=0 custom_fonts=0 disable_font_fix=0 en_key_hints=1 overlay_lang=2 debug_dump=0 > "$D/windows/ed_loc_config.ini"
cat > "$D/CZYTAJ.txt" <<'T'
SPOLSZCZENIE ELITE DANGEROUS (gra w wersji 4.5, folder elite-dangerous-odyssey-64)

Mac z CrossOver
1. Zamknij grę.
2. Otwórz Terminal, wpisz "cd " (ze spacją), przeciągnij na okno ten folder i naciśnij Enter.
3. Wpisz: bash instaluj.sh
Usuwanie: bash instaluj.sh --odinstaluj

Windows (niesprawdzone)
1. Zamknij grę.
2. Skopiuj wszystkie pliki z folderu "windows" obok pliku EliteDangerous64.exe,
   np. Steam\steamapps\common\Elite Dangerous\Products\elite-dangerous-odyssey-64
Usuwanie: skasuj te pliki.

W grze zostaw język angielski. Internet nie jest potrzebny do instalacji.
Launcher (okno z przyciskiem PLAY) zostaje po angielsku.

Ryzyko: licencja Frontier zabrania tłumaczenia i modyfikowania gry.
Używasz spolszczenia na własną odpowiedzialność.

Słownik: https://github.com/Kaofan1/Elite-Dangerous-Spolszczenie
Biblioteka: https://github.com/Gitveu/ed-localization-fix (GPL-3.0, zmiany w folderze "biblioteka")
Poprawki: https://github.com/K0V4L/EliteDangerousPL
T
python3 -c 'import shutil,sys; shutil.make_archive(sys.argv[1][:-4],"zip",sys.argv[2],"Elite-Dangerous-PL")' "$(python3 -c 'import os,sys;print(os.path.abspath(sys.argv[1]))' "$2")" "$TMP"
echo "Gotowe: $2"
