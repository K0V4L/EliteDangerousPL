# Elite Dangerous PL

Poprawki do polskiego tłumaczenia Elite Dangerous.

Samo spolszczenie pochodzi z projektu [Kaofan1/Elite-Dangerous-Spolszczenie](https://github.com/Kaofan1/Elite-Dangerous-Spolszczenie), a teksty w grze podmienia biblioteka [ED RU FIX](https://github.com/Gitveu/ed-localization-fix) (GPL-3.0). To repozytorium ich nie zawiera.

> **Ryzyko:** [licencja Frontier](https://www.frontier.co.uk/legal/eula) zabrania tłumaczenia i modyfikowania gry. Używasz spolszczenia na własną odpowiedzialność.

## Pliki

- `poprawki/poprawki.json`: ręczne poprawki (klucz tekstu i polska treść).
- `poprawki/ed_loc_patch.json`: gotowy plik dla gry, budowany z powyższego. Zastępuje pusty plik o tej samej nazwie w paczce spolszczenia.

## Jak dodać poprawkę

Dopisz ją do `poprawki/poprawki.json` i zbuduj plik dla gry:

```bash
python3 narzedzia/zbuduj_poprawki.py /ścieżka/do/strings.json
```

`strings.json` jest w folderze `packs/Spolszczenie-PL` projektu Kaofan1. Skrypt stosuje poprawkę do wszystkich miejsc z tym samym tekstem, usuwa zbędne spacje po myślnikach w krótkich tekstach i pilnuje znaczników takich jak `$#value;`.
