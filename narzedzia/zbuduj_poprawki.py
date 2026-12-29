#!/usr/bin/env python3
"""Buduje pliki dla gry z poprawek ręcznych.

poprawki.json + statki.json -> ed_loc_patch.json (podmiana według klucza)
statki.json -> ed_raw_patch.json (podmiana według angielskiej treści, gdy tekst
nie przychodzi ze słownika gry, np. opisy w sklepie)

Użycie: python3 narzedzia/zbuduj_poprawki.py SCIEZKA/strings.json
strings.json pochodzi z paczki Kaofan1/Elite-Dangerous-Spolszczenie.
"""
import json
import re
import sys
from pathlib import Path

KATALOG = Path(__file__).resolve().parent.parent / "poprawki"
ZNACZNIKI = re.compile(r"\$[^;\s]+;|<[^>]+>|%[sd]")
MYSLNIK = re.compile(r"(?<=\w)- (?=\w)")
LIMIT_RAW = 512  # biblioteka pomija angielskie teksty o tej długości i dłuższe
MAKS_DLUGOSC = 80  # automatycznie poprawiamy tylko krótkie teksty


def bez_powtorzen(pary):
    wynik = {}
    for klucz, tekst in pary:
        if klucz in wynik:
            sys.exit(f"Powtórzony klucz: {klucz}")
        wynik[klucz] = tekst
    return wynik


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    teksty = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    baza = {x["key"].lower(): x for x in teksty}
    reczne = json.loads((KATALOG / "poprawki.json").read_text(encoding="utf-8"),
                        object_pairs_hook=bez_powtorzen)

    statki = json.loads((KATALOG / "statki.json").read_text(encoding="utf-8"),
                        object_pairs_hook=bez_powtorzen)
    if set(statki) & set(reczne):
        sys.exit("Ten sam klucz jest w poprawki.json i statki.json")
    reczne.update(statki)

    # Ten sam angielski tekst z tym samym złym tłumaczeniem dostaje tę samą poprawkę.
    wedlug_tekstu = {}
    for klucz, nowy in reczne.items():
        if klucz not in baza:
            sys.exit(f"Nieznany klucz: {klucz}")
        x = baza[klucz]
        if sorted(ZNACZNIKI.findall(x["english"])) != sorted(ZNACZNIKI.findall(nowy)):
            sys.exit(f"Zgubiony znacznik w: {klucz}")
        wedlug_tekstu[(x["english"], x["polish"])] = nowy

    wynik = {}
    for klucz, x in baza.items():
        nowy = reczne.get(klucz) or wedlug_tekstu.get((x["english"], x["polish"]))
        if nowy is None and len(x["polish"]) <= MAKS_DLUGOSC and not MYSLNIK.search(x["english"]):
            # „Fer- de- Lance” -> „Fer-de-Lance”
            kandydat = MYSLNIK.sub("-", x["polish"])
            if kandydat != x["polish"] and kandydat.count("-") <= x["english"].count("-"):
                nowy = kandydat
        if nowy is not None and nowy != x["polish"]:
            wynik[klucz] = nowy

    (KATALOG / "ed_loc_patch.json").write_text(
        json.dumps(wynik, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    raw = {baza[k]["english"]: v for k, v in statki.items()
           if len(baza[k]["english"].encode("utf-8")) < LIMIT_RAW}
    (KATALOG / "ed_raw_patch.json").write_text(
        json.dumps(raw, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Podmiana według treści: {len(raw)} z {len(statki)} opisów statków")
    print(f"Poprawki ręczne: {len(reczne)}, razem z powtórzeniami i myślnikami: {len(wynik)}")


if __name__ == "__main__":
    main()
