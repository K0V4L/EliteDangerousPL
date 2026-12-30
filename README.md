# Elite Dangerous PL

Instalator spolszczenia Elite Dangerous na Maca z CrossOver oraz poprawki do tłumaczenia.

Samo spolszczenie pochodzi z projektu [Kaofan1/Elite-Dangerous-Spolszczenie](https://github.com/Kaofan1/Elite-Dangerous-Spolszczenie), a teksty w grze podmienia biblioteka [ED RU FIX](https://github.com/Gitveu/ed-localization-fix) (GPL-3.0). Słownik instalator pobiera stamtąd i sprawdza jego sumę kontrolną. Biblioteka w folderze `biblioteka/` to wersja 1.2.1 z naszą zmianą: tłumaczy też długie opisy złożone z wielu akapitów, np. w sklepie ARX.

> **Ryzyko:** [licencja Frontier](https://www.frontier.co.uk/legal/eula) zabrania tłumaczenia i modyfikowania gry. Używasz spolszczenia na własną odpowiedzialność.

## Instalacja

Potrzebna jest bieżąca wersja gry (4.5, folder `elite-dangerous-odyssey-64`). Zamknij grę i uruchom w Terminalu, w folderze tego repozytorium:

```bash
bash instaluj.sh --sprawdz     # pokazuje znalezioną grę, niczego nie zmienia
bash instaluj.sh               # instaluje
bash instaluj.sh --odinstaluj  # przywraca stan sprzed instalacji
```

W grze zostaw język angielski. Jeśli gra nie startuje albo jest po angielsku, zajrzyj do `ed_cyrillic_font.log` w folderze gry.

Dodatkowe ustawienia:

```bash
SILNIK=oryginalny bash instaluj.sh  # biblioteka ED RU FIX bez naszej zmiany
ZAPIS=1 bash instaluj.sh            # gra zapisuje nieprzetłumaczone teksty do ed_html_dump.log
```

Zapis zostaje na dysku. Może zawierać też inne teksty z ekranu, np. czat.

## Pliki

- `poprawki/poprawki.json`: ręczne poprawki (klucz tekstu i polska treść).
- `poprawki/wedlug_tekstu.json`: ręczne poprawki dla wszystkich miejsc z danym angielskim tekstem.
- `poprawki/statki.json`: opisy statków przetłumaczone od nowa.
- `poprawki/surowe.json`: teksty spoza słownika gry (np. z serwera sklepu), podmieniane tylko przy identycznej angielskiej treści. W długich opisach fragmenty krótsze niż 20 znaków wymagają przedrostka `html:`.
- `poprawki/szablony.json`: opisy ze sklepu, które różnią się tylko nazwą statku, broni lub liczbą.
- `poprawki/ed_raw_patch.json`: gotowy plik dla gry, podmienia opisy statków według angielskiej treści.
- `poprawki/ed_loc_patch.json`: gotowy plik dla gry, budowany ze wszystkich plików z poprawkami. Instalator kopiuje go do folderu gry.
- `narzedzia/spakuj.sh`: pakuje całe spolszczenie do jednego pliku ZIP.
- `biblioteka/`: nasza zmiana w ED RU FIX (`dinput8.patch`, `ed_pl_html.h`), skrypt budujący `zbuduj.sh`, test i gotowy plik. Licencja GPL-3.0.

## Jak dodać poprawkę

Dopisz ją do `poprawki/poprawki.json` (jeden klucz) albo `poprawki/wedlug_tekstu.json` (wszystkie miejsca z tym tekstem) i zbuduj plik dla gry:

```bash
python3 narzedzia/zbuduj_poprawki.py /ścieżka/do/strings.json
```

`strings.json` jest w folderze `packs/Spolszczenie-PL` projektu Kaofan1. Skrypt stosuje poprawkę do wszystkich miejsc z tym samym tekstem, poprawia kilka stałych błędów tłumacza maszynowego (np. „garnitur” zamiast „skafander”), usuwa zbędne spacje po myślnikach w krótkich tekstach, przywraca nazwy odwołań do innych tekstów (np. `Mission_Payment`), które tłumacz maszynowy zepsuł, i pilnuje znaczników takich jak `$#value;`.
