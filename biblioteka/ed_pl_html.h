// Podmiana długich opisów w HTML (np. sklep ARX) fragment po fragmencie.
// Uzupełnienie ED RU FIX (https://github.com/Gitveu/ed-localization-fix), licencja GPL-3.0.
#pragma once
#include <cstdint>
#include <string>
#include <string_view>

namespace edpl {

constexpr size_t kMaxHtml = 65536;   // dłuższych tekstów nie ruszamy
constexpr size_t kMinFragment = 20;  // krótsze fragmenty wymagają wpisu „html:...”

inline void AppendUtf8(std::string& out, uint32_t cp) {
    if (cp < 0x80) {
        out += static_cast<char>(cp);
    } else if (cp < 0x800) {
        out += static_cast<char>(0xC0 | (cp >> 6));
        out += static_cast<char>(0x80 | (cp & 0x3F));
    } else if (cp < 0x10000) {
        out += static_cast<char>(0xE0 | (cp >> 12));
        out += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
        out += static_cast<char>(0x80 | (cp & 0x3F));
    } else {
        out += static_cast<char>(0xF0 | (cp >> 18));
        out += static_cast<char>(0x80 | ((cp >> 12) & 0x3F));
        out += static_cast<char>(0x80 | ((cp >> 6) & 0x3F));
        out += static_cast<char>(0x80 | (cp & 0x3F));
    }
}

template <typename CharT>
std::string ToUtf8(std::basic_string_view<CharT> s) {
    std::string out;
    out.reserve(s.size() + s.size() / 4);
    for (size_t i = 0; i < s.size(); ++i) {
        uint32_t cp = static_cast<uint32_t>(s[i]);
        if (sizeof(CharT) == 2) {
            cp &= 0xFFFF;
            if (cp >= 0xD800 && cp < 0xDC00 && i + 1 < s.size()) {
                const uint32_t lo = static_cast<uint32_t>(s[i + 1]) & 0xFFFF;
                if (lo >= 0xDC00 && lo < 0xE000) {
                    cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
                    ++i;
                }
            }
        }
        AppendUtf8(out, cp);
    }
    return out;
}

// Wejściem są tylko nasze pliki JSON, sprawdzone przy budowaniu. Uszkodzone bajty pomijamy.
template <typename CharT>
void AppendFromUtf8(std::basic_string<CharT>& out, std::string_view s) {
    for (size_t i = 0; i < s.size();) {
        const unsigned char c = static_cast<unsigned char>(s[i]);
        const int extra = c < 0x80 ? 0 : (c >> 5) == 6 ? 1 : (c >> 4) == 14 ? 2 : (c >> 3) == 30 ? 3 : -1;
        if (extra < 0 || i + static_cast<size_t>(extra) >= s.size()) {
            ++i;
            continue;
        }
        uint32_t cp = extra == 0 ? c : c & (0x3Fu >> extra);
        for (int k = 1; k <= extra; ++k) cp = (cp << 6) | (static_cast<unsigned char>(s[i + k]) & 0x3Fu);
        i += static_cast<size_t>(extra) + 1;
        if (sizeof(CharT) == 2 && cp >= 0x10000) {
            cp -= 0x10000;
            out += static_cast<CharT>(0xD800 + (cp >> 10));
            out += static_cast<CharT>(0xDC00 + (cp & 0x3FF));
        } else {
            out += static_cast<CharT>(cp);
        }
    }
}

inline void ReplaceAll(std::string& s, std::string_view from, std::string_view to) {
    for (size_t p = 0; (p = s.find(from, p)) != std::string::npos; p += to.size()) s.replace(p, from.size(), to);
}

// Encje i typograficzne znaki sprowadzamy do prostych, żeby klucz w JSON był przewidywalny.
inline std::string Normalize(std::string s) {
    ReplaceAll(s, "&nbsp;", " ");
    ReplaceAll(s, "\xC2\xA0", " ");
    ReplaceAll(s, "&apos;", "'");
    ReplaceAll(s, "&#39;", "'");
    ReplaceAll(s, "&quot;", "\"");
    ReplaceAll(s, "&lt;", "<");
    ReplaceAll(s, "&gt;", ">");
    ReplaceAll(s, "&amp;", "&");
    ReplaceAll(s, "\xE2\x80\x98", "'");
    ReplaceAll(s, "\xE2\x80\x99", "'");
    ReplaceAll(s, "\xE2\x80\x9C", "\"");
    ReplaceAll(s, "\xE2\x80\x9D", "\"");
    return s;
}

inline std::string EscapeHtml(std::string s) {
    ReplaceAll(s, "&", "&amp;");
    ReplaceAll(s, "<", "&lt;");
    ReplaceAll(s, ">", "&gt;");
    return s;
}

struct Result {
    bool changed = false;  // podmieniono co najmniej jeden fragment
    bool missed = false;   // został fragment z literami, którego nie ma w słowniku
};

// find(klucz) zwraca wskaźnik na tłumaczenie (std::string) albo nullptr.
// Znaczników HTML nigdy nie zmieniamy. Przy uszkodzonym HTML-u nie robimy nic.
template <typename CharT, typename Find>
Result TranslateHtml(std::basic_string_view<CharT> html, std::basic_string<CharT>& out, Find&& find) {
    Result r;
    out.clear();
    if (html.empty() || html.size() > kMaxHtml) return r;
    const auto isBreak = [](CharT c) { return c == CharT('\n') || c == CharT('\r'); };
    const auto isTrim = [&](CharT c) {
        return c == CharT(' ') || c == CharT('\t') || isBreak(c) || c == CharT(0xA0) || c == CharT(0x2022) ||
               c == CharT(0xB7);
    };
    out.reserve(html.size() * 5 / 4);
    for (size_t i = 0; i < html.size();) {
        if (html[i] == CharT('<')) {
            const size_t close = html.find(CharT('>'), i + 1);
            if (close == std::basic_string_view<CharT>::npos) {
                out.clear();
                return Result{};
            }
            out.append(html.substr(i, close + 1 - i));
            i = close + 1;
            continue;
        }
        const size_t start = i;
        if (isBreak(html[i])) {
            ++i;
        } else {
            while (i < html.size() && html[i] != CharT('<') && !isBreak(html[i])) ++i;
        }
        size_t a = start, b = i;
        while (a < b && isTrim(html[a])) ++a;
        while (b > a && isTrim(html[b - 1])) --b;
        const std::string* found = nullptr;
        if (b - a >= 2) {
            const std::string key = Normalize(ToUtf8(html.substr(a, b - a)));
            found = find(std::string("html:") + key);
            if (!found && key.size() >= kMinFragment) found = find(key);
            if (!found) {
                for (char c : key) {
                    if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) {
                        r.missed = true;
                        break;
                    }
                }
            }
        }
        if (found) {
            out.append(html.substr(start, a - start));
            AppendFromUtf8(out, EscapeHtml(*found));
            out.append(html.substr(b, i - b));
            r.changed = true;
        } else {
            out.append(html.substr(start, i - start));
        }
    }
    return r;
}

}  // namespace edpl
