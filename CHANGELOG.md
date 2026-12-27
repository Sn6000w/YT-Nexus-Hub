# Co nowego — YouTube NEXUS Hub

Lista zmian dla użytkowników aplikacji. Najnowszą wersję zawsze pobierzesz w zakładce **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)**.

---

## v3.8.5 — 2026-12-27
- **Automatyczna naprawa starego adresu repozytorium GitHub** — po aktualizacji ze starszej wersji (np. v3.6.5) aplikacja sama podmienia zapisany wcześniej stary adres w rejestrze na `Sn6000w/YT-Nexus-Hub`, dzięki czemu sprawdzanie aktualizacji na GitHubie działa od razu bez błędu `HTTP 404`.
- **Pewniejsze rozpakowywanie aktualizacji ZIP** — dodano ponowienie skanowania i awaryjne rozpakowywanie oraz dokładniejszy komunikat w razie ingerencji antywirusa.
## v3.8.0 — 2026-12-27
- **Uproszczony i czytelny instalator oraz deinstalator** — usunięto ukryte polecenia PowerShell i ukrywanie plików, aby zmniejszyć ryzyko fałszywych alarmów ze strony programów antywirusowych.
- **Szybsze i prostsze aktualizacje** — rozpakowywanie paczek ZIP używa teraz wbudowanego w Windows narzędzia `tar.exe`, a skróty tworzone są bezpośrednio przez aplikację.
- **Odnowiona strona projektu na GitHubie** — przejrzysty opis dla użytkowników, wyraźny baner i poprawione ikony/badge.

## v3.7.5 — 2026-12-27
- **Automatyczne publikowanie wydań** — każda nowa wersja pojawia się od razu w zakładce **Releases** jako gotowa paczka ZIP do pobrania i auto-aktualizacji.

## v3.7.0 — 2026-12-27
- **Poprawka instalacji i aktualizacji w folderach ze spacjami** — naprawiono uruchamianie aplikacji po instalacji oraz migracji.
- **Poprawka rozpoznawania wersji plików `.exe`** i samousuwania folderu przy deinstalacji.
- **Podłączenie automatycznych aktualizacji z GitHuba** — aplikacja sama wykrywa i pobiera nowe wersje.

## v3.6.5 — 2026-12-27
- Podwójny tryb aktualizacji (GitHub oraz lokalny folder ZIP).
- Automatyczna instalacja do `%LocalAppData%\YT Nexus Hub` (czysty Pulpit).
- Ulepszone AI Studio (historia rozmowy, kalkulator czasu i procentów).
