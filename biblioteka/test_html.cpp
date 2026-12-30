// g++ -std=c++20 biblioteka/test_html.cpp -o /tmp/test_html && /tmp/test_html
#include "ed_pl_html.h"
#include <cstdio>
#include <map>

static int bledy = 0;
static const std::map<std::string, std::string> slownik = {
    {"html:Includes:", "Zawiera:"},
    {"To use a pre-built ship, deploy it.", "Aby użyć gotowego statku, odbierz go."},
    {"Those who don't want to do the work & rest.", "Ci, którym nie chce się pracować & reszta."},
    {"Crew", "Załoga"},
};

static edpl::Result tlumacz(const std::u16string& we, std::u16string& wy) {
    return edpl::TranslateHtml<char16_t>(std::u16string_view(we), wy, [](const std::string& k) {
        auto it = slownik.find(k);
        return it != slownik.end() ? &it->second : nullptr;
    });
}

static void sprawdz(const char* nazwa, const std::u16string& we, const std::u16string& chce, bool zmiana, bool brak) {
    std::u16string wy;
    const auto r = tlumacz(we, wy);
    const bool ok = r.changed == zmiana && r.missed == brak && (!zmiana || wy == chce);
    std::printf("%s: %s\n", ok ? "OK" : "BŁĄD", nazwa);
    if (!ok) ++bledy, std::printf("  %s\n", edpl::ToUtf8(std::u16string_view(wy)).c_str());
}

int main() {
    sprawdz("akapity i lista", u"<p>To use a pre-built ship, deploy it.</p><p>Includes:</p><ul><li>Other</li></ul>",
            u"<p>Aby użyć gotowego statku, odbierz go.</p><p>Zawiera:</p><ul><li>Other</li></ul>", true, true);
    sprawdz("encje i cudzysłowy", u"<p> Those who don\u2019t want to do the work &amp; rest. </p>",
            u"<p> Ci, którym nie chce się pracować &amp; reszta. </p>", true, false);
    sprawdz("podział wierszy", u"<font>Includes:\r\n\u2022 To use a pre-built ship, deploy it.\n</font>",
            u"<font>Zawiera:\r\n\u2022 Aby użyć gotowego statku, odbierz go.\n</font>", true, false);
    sprawdz("krótkie słowo bez zmian", u"<p>Crew</p><p>x</p>", u"", false, true);
    sprawdz("uszkodzony HTML", u"<p>Includes:</p", u"", false, false);
    sprawdz("sam tekst", u"To use a pre-built ship, deploy it.", u"Aby użyć gotowego statku, odbierz go.", true, false);
    sprawdz("znaki spoza BMP", u"<p>\U0001F680</p><p>Includes:</p>", u"<p>\U0001F680</p><p>Zawiera:</p>", true, false);
    std::u16string dlugi = u"<p>" + std::u16string(70000, u'a') + u"</p>";
    sprawdz("za długi", dlugi, u"", false, false);
    return bledy ? 1 : 0;
}
