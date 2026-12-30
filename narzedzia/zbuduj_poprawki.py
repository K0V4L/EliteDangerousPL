#!/usr/bin/env python3
"""Buduje pliki dla gry z poprawek ręcznych.

poprawki.json, statki.json (według klucza) i wedlug_tekstu.json (według angielskiego
tekstu) -> ed_loc_patch.json
statki.json, surowe.json i podpowiedzi z ekranu ładowania -> ed_raw_patch.json
(podmiana według angielskiej treści, gdy tekst omija słownik gry, np. opisy w sklepie)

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


def odmiana(zle, dobre):
    """Łączy odpowiadające sobie formy odmiany dwóch rzeczowników."""
    return dict(zip(zle.split(), dobre.split()))


# Błędne słowa tłumacza maszynowego. Zamiana działa tylko wtedy, gdy angielski tekst
# zawiera pierwsze wyrażenie i nie zawiera drugiego. Rodzaj gramatyczny musi się zgadzać.
SLOWA = [
    (r"\bsuits?\b", r"tuxedo|business", odmiana(
        "garnitur garnituru garniturowi garniturem garniturze garnitury garniturów garniturom garniturami garniturach",
        "skafander skafandra skafandrowi skafandrem skafandrze skafandry skafandrów skafandrom skafandrami skafandrach")),
    (r"heat ?sink", None, odmiana(
        "zlewozmywak zlewozmywaka zlewozmywakiem zlewozmywaki zlewozmywaków grzejnik grzejnika grzejnikiem grzejniki grzejników",
        "radiator radiatora radiatorem radiatory radiatorów radiator radiatora radiatorem radiatory radiatorów")),
    # „dowódcy” pomijamy: ta forma ma kilka znaczeń.
    (r"\bcommander\b", r"leader|captain|commanding|warlord|chief", odmiana(
        "dowódca dowódcę dowódcą dowódco",
        "komandor komandora komandorem komandorze")),
    (r"\bcommander\b", r"commandant", odmiana(
        "komendant komendanta komendantowi komendantem komendancie",
        "komandor komandora komandorowi komandorem komandorze")),
    (r"(white|brown|red|class \w) dwarf|dwarf star", None, odmiana(
        "krasnoludek krasnoludka krasnoludkiem krasnoludki krasnoludków krasnoludkami krasnolud krasnoludy krasnoludów",
        "karzeł karła karłem karły karłów karłami karzeł karły karłów")),
]
NAPED = re.compile(r"\b(napęd\w*) (?:zmiany|przesuwu|przesunięcia|przesuwania) (?:ramy|ramki|ram|ramek)\b", re.I)


# Tekst złożony z samych nazw innych tekstów, np. „Mission_Assassinate\\nMission_Payment”.
# Gra podstawia za nie treść, więc nie wolno ich tłumaczyć ani rozdzielać spacjami.
ODWOLANIA = re.compile(r"(?:[A-Za-z][A-Za-z0-9]*(?:_[A-Za-z0-9]+)+\s*)+")


def popraw_slowa(angielski, polski):
    for jest, brak, formy in SLOWA:
        if not re.search(jest, angielski, re.I) or (brak and re.search(brak, angielski, re.I)):
            continue

        def zamien(m):
            nowe = formy[m[0].lower()]
            if m[0].isupper():
                return nowe.upper()
            return nowe.capitalize() if m[0][0].isupper() else nowe

        polski = re.sub(r"\b(?:" + "|".join(formy) + r")\b", zamien, polski, flags=re.I)
    # Zwrot do gracza: „Komandor! Spóźniłeś się” -> „Komandorze! Spóźniłeś się”
    if re.match(r"commander[,!.]", angielski, re.I):
        polski = re.sub(r"^Komandor(?=[,!.])", "Komandorze", polski)
    if re.search(r"frame shift drive", angielski, re.I):
        polski = NAPED.sub(r"\1 FSD", polski)
    return polski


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

    ogolne = json.loads((KATALOG / "wedlug_tekstu.json").read_text(encoding="utf-8"),
                        object_pairs_hook=bez_powtorzen)
    angielskie = {x["english"] for x in teksty}
    for angielski, nowy in ogolne.items():
        if angielski not in angielskie:
            sys.exit(f"Nie ma takiego tekstu w grze: {angielski!r}")
        if sorted(ZNACZNIKI.findall(angielski)) != sorted(ZNACZNIKI.findall(nowy)):
            sys.exit(f"Zgubiony znacznik w: {angielski!r}")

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
    odwolania = 0
    for klucz, x in baza.items():
        nowy = reczne.get(klucz) or wedlug_tekstu.get((x["english"], x["polish"]))
        if nowy is None:
            nowy = ogolne.get(x["english"])
        if nowy is None and ODWOLANIA.fullmatch(x["english"]):
            nowy = x["english"]
            odwolania += 1
        if nowy is None:
            nowy = popraw_slowa(x["english"], x["polish"])
            if " _ " not in x["english"]:
                nowy = re.sub(r"(?<=\w) _ (?=\w)", "_", nowy)
            if len(nowy) <= MAKS_DLUGOSC and not MYSLNIK.search(x["english"]):
                # „Fer- de- Lance” -> „Fer-de-Lance”
                kandydat = MYSLNIK.sub("-", nowy)
                if kandydat.count("-") <= x["english"].count("-"):
                    nowy = kandydat
        nowy = nowy.replace("\u200b", "")  # niewidoczny znak, gra pokazałaby prostokąt
        if nowy != x["polish"]:
            wynik[klucz] = nowy

    (KATALOG / "ed_loc_patch.json").write_text(
        json.dumps(wynik, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    raw = {baza[k]["english"]: v for k, v in statki.items()
           if len(baza[k]["english"].encode("utf-8")) < LIMIT_RAW}
    ze_statkow = len(raw)
    # Gra wczytuje część podpowiedzi, zanim zacznie działać podmiana według klucza.
    for klucz, x in baza.items():
        tekst = x["english"]
        if (klucz.startswith("loadingscreentip") and not ZNACZNIKI.search(tekst)
                and len(tekst.encode("utf-8")) < LIMIT_RAW):
            polski = wynik.get(klucz, x["polish"])
            if polski != tekst:
                raw[tekst] = polski
    surowe = json.loads((KATALOG / "surowe.json").read_text(encoding="utf-8"),
                        object_pairs_hook=bez_powtorzen)
    for angielski in surowe:
        if len(angielski.encode("utf-8")) >= LIMIT_RAW:
            sys.exit(f"Za długi tekst w surowe.json: {angielski[:60]!r}")
    raw.update(surowe)
    szablony = json.loads((KATALOG / "szablony.json").read_text(encoding="utf-8"),
                          object_pairs_hook=bez_powtorzen)
    for angielski, polski in szablony["szablony"].items():
        nazwa = re.search(r"\{(\w+)\}", angielski)[1]
        for wartosc in szablony["wartosci"][nazwa]:
            klucz = angielski.replace("{%s}" % nazwa, wartosc)
            raw.setdefault(klucz, polski.replace("{%s}" % nazwa, wartosc))
    (KATALOG / "ed_raw_patch.json").write_text(
        json.dumps(raw, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Podmiana według treści: {len(raw)}, w tym {ze_statkow} z {len(statki)} opisów statków")
    print(f"Odwołania do innych tekstów: {odwolania}")
    print(f"Poprawki ręczne: {len(reczne)}, razem z powtórzeniami i myślnikami: {len(wynik)}")


if __name__ == "__main__":
    main()
