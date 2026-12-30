#!/bin/bash
# Spolszczenie Elite Dangerous dla Maca z CrossOver.
#   bash instaluj.sh              instaluje lub aktualizuje
#   bash instaluj.sh --sprawdz    tylko pokazuje, co znajdzie; niczego nie zmienia
#   bash instaluj.sh --odinstaluj przywraca stan sprzed instalacji
# Gdy gra nie zostanie znaleziona, podaj folder z EliteDangerous64.exe:
#   GRA="/ścieżka/elite-dangerous-odyssey-64" bash instaluj.sh
set -euo pipefail

TU="$(cd "$(dirname "$0")" && pwd)"
BUTELKI="${CX_BOTTLE_PATH:-$HOME/Library/Application Support/CrossOver/Bottles}"
PLIKI="DINPUT8.dll ed_loc_ru.bin ed_loc_config.ini ed_loc_patch.json ed_raw_patch.json"
TRYB="${1:-}"

# Własna wersja biblioteki (folder biblioteka/) podmienia też długie opisy, np. w sklepie.
# SILNIK=oryginalny bash instaluj.sh   wraca do wydania ED RU FIX bez tej zmiany
# ZAPIS=1 bash instaluj.sh             zapisuje nieprzetłumaczone teksty do ed_html_dump.log i ed_raw_dump.log
NASZ_SHA="c6fc8df0417e111ae6552fe02f1d7d2c3e17d5c934275d4101cc313ffa518726"
RODZAJ="${SILNIK:-nasz}"
case "${ZAPIS:-0}" in 0|1) ZAPIS="${ZAPIS:-0}" ;; *) echo "ZAPIS musi być 0 albo 1" >&2; exit 1 ;; esac

# Wersje i sumy kontrolne są przypięte, żeby zmiana w cudzym repozytorium nie trafiła do gry sama.
SILNIK_URL="https://raw.githubusercontent.com/Gitveu/ed-localization-fix/154b74ffce39b74ef352386c1f83b784008c3c32/cyrillic-hook/DINPUT8.dll"
SILNIK_SHA="7fa97d47d2413540006e571b5febb580c768b1b8c8a800f0d8c7904a63ecb403"
TEKSTY="https://raw.githubusercontent.com/Kaofan1/Elite-Dangerous-Spolszczenie/37c9e55869bf15f49fde1ef160956f5cf6801313/packs/Spolszczenie-PL/files/ed_loc_ru.bin"
TEKSTY_SHA="3e80a278fc0825cc78800c75ab273c393fa3e045317c48b31e8b9749abc9b088"

blad() { echo "BŁĄD: $*" >&2; exit 1; }

case "$TRYB" in ""|--sprawdz|--odinstaluj) ;; *) blad "Nieznana opcja: $TRYB" ;; esac

if [ -z "${GRA:-}" ]; then
  [ -d "$BUTELKI" ] || blad "Nie ma folderu butelek CrossOver: $BUTELKI"
  ZNALEZIONE="$(find "$BUTELKI" -type d -path '*/Products/elite-dangerous-odyssey-64' -prune -print 2>/dev/null || true)"
  if [ -z "$ZNALEZIONE" ]; then
    STARA="$(find "$BUTELKI" -type d -path '*/Products/elite-dangerous-64' -prune -print 2>/dev/null || true)"
    [ -z "$STARA" ] || blad "Jest tylko starsza wersja gry (Legacy). Spolszczenie działa z bieżącą wersją 4.5; pobierz ją w launcherze gry."
    blad "Nie znaleziono gry. Podaj folder w zmiennej GRA (opis na początku skryptu)."
  fi
  [ "$(printf '%s\n' "$ZNALEZIONE" | wc -l)" -eq 1 ] || blad "Znaleziono kilka kopii gry, wybierz jedną zmienną GRA:
$ZNALEZIONE"
  GRA="$ZNALEZIONE"
fi
[ -f "$GRA/EliteDangerous64.exe" ] || blad "W tym folderze nie ma EliteDangerous64.exe: $GRA"
KOPIA="$GRA/.spolszczenie-kopia"
echo "Gra: $GRA"

# Butelka to pierwszy folder ponad drive_c. Gra może też leżeć poza butelką, wtedy podaj BUTELKA.
if [ -z "${BUTELKA:-}" ]; then
  case "$GRA" in */drive_c/*) BUTELKA="$(basename "${GRA%%/drive_c/*}")" ;; *) BUTELKA="" ;; esac
fi
WINE=""
for APP in /Applications/CrossOver*.app "$HOME"/Applications/CrossOver*.app; do
  K="$APP/Contents/SharedSupport/CrossOver/bin/wine"
  if [ -x "$K" ]; then WINE="$K"; break; fi
done
KLUCZ='HKEY_CURRENT_USER\Software\Wine\AppDefaults\EliteDangerous64.exe\DllOverrides'
echo "Butelka: ${BUTELKA:-nieznana}"
echo "CrossOver: ${WINE:-nie znaleziono}"
[ "$TRYB" != "--sprawdz" ] || exit 0

if pgrep -f 'EliteDangerous64\.exe' >/dev/null 2>&1; then blad "Najpierw zamknij grę."; fi

if [ "$TRYB" = "--odinstaluj" ]; then
  [ -d "$KOPIA" ] || blad "Nie ma śladu instalacji spolszczenia w tym folderze."
  for P in $PLIKI; do
    rm -f "$GRA/$P"
    if [ -f "$KOPIA/$P" ]; then mv "$KOPIA/$P" "$GRA/$P"; fi
  done
  rmdir "$KOPIA"
  if [ -n "$WINE" ] && [ -n "$BUTELKA" ]; then
    "$WINE" --bottle "$BUTELKA" reg delete "$KLUCZ" /v dinput8 /f >/dev/null 2>&1 || true
  fi
  echo "Gotowe. Gra jest znowu po angielsku."
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
pobierz() {
  echo "Pobieram $2..."
  curl -fsSL --retry 3 -o "$TMP/$2" "$1" || blad "Nie udało się pobrać $2."
  [ "$(shasum -a 256 "$TMP/$2" | cut -d' ' -f1)" = "$3" ] || blad "Zła suma kontrolna pliku $2. Nic nie zmieniono."
}
case "$RODZAJ" in
  nasz)
    cp "$TU/biblioteka/DINPUT8.dll" "$TMP/DINPUT8.dll"
    [ "$(shasum -a 256 "$TMP/DINPUT8.dll" | cut -d' ' -f1)" = "$NASZ_SHA" ] || blad "Zła suma kontrolna biblioteka/DINPUT8.dll. Nic nie zmieniono." ;;
  oryginalny) pobierz "$SILNIK_URL" DINPUT8.dll "$SILNIK_SHA" ;;
  *) blad "SILNIK musi być: nasz albo oryginalny" ;;
esac
if [ -f "$TU/slownik/ed_loc_ru.bin" ]; then
  # Paczka ZIP ma słownik w środku, więc nic nie trzeba pobierać.
  cp "$TU/slownik/ed_loc_ru.bin" "$TMP/ed_loc_ru.bin"
  [ "$(shasum -a 256 "$TMP/ed_loc_ru.bin" | cut -d' ' -f1)" = "$TEKSTY_SHA" ] || blad "Zła suma kontrolna slownik/ed_loc_ru.bin. Nic nie zmieniono."
else
  pobierz "$TEKSTY" ed_loc_ru.bin "$TEKSTY_SHA"
fi
cp "$TU/poprawki/ed_loc_patch.json" "$TMP/ed_loc_patch.json"
cp "$TU/poprawki/ed_raw_patch.json" "$TMP/ed_raw_patch.json"
# ui_lang_en=0 włącza polskie teksty, gdy gra jest ustawiona na angielski.
printf '%s\n' config_version=1 enable_loc=1 enable_raw=1 auto_ru_only=1 ui_fov_fix=0 \
  ui_lang_en=0 custom_fonts=0 disable_font_fix=0 en_key_hints=1 overlay_lang=2 "debug_dump=$ZAPIS" > "$TMP/ed_loc_config.ini"

# Kopię robimy tylko raz, żeby aktualizacja nie nadpisała oryginałów.
if [ ! -d "$KOPIA" ]; then
  mkdir "$KOPIA"
  for P in $PLIKI; do
    if [ -f "$GRA/$P" ]; then cp -p "$GRA/$P" "$KOPIA/$P"; fi
  done
fi
for P in $PLIKI; do cp "$TMP/$P" "$GRA/$P"; done
echo "Pliki skopiowane."

# Bez tego ustawienia Wine użyłby własnej biblioteki dinput8 zamiast naszej.
if [ -n "$WINE" ] && [ -n "$BUTELKA" ] &&
   "$WINE" --bottle "$BUTELKA" reg add "$KLUCZ" /v dinput8 /d native,builtin /f >/dev/null; then
  echo "Gotowe. Zostaw w grze język angielski i uruchom ją jak zwykle."
else
  echo "UWAGA: ustaw ręcznie w CrossOver: butelka > Wine Configuration > Libraries > dinput8 = native, builtin."
fi
