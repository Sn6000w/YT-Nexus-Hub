# Co nowego — YouTube NEXUS Hub

Lista zmian dla użytkowników aplikacji. Najnowszą wersję zawsze pobierzesz w zakładce **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)**.

---

## v3.10.0 — 2026-12-29
- **Przejrzyste publiczne repozytorium** — usunięto z GitHuba skrypty deweloperskie (w tym `Publikuj_Update_GitHub.bat`), a pliki źródłowe aplikacji przeniesiono do folderu `source/`. Na stronie głównej repozytorium zostały tylko najważniejsze informacje dla użytkowników; gotowa paczka w **Releases** nadal zawiera płaski zestaw 6 plików do rozpakowania.
- **Dodatkowa ochrona przed wyciekami** — rozbudowano `.gitignore` (blokada skryptów roboczych, archiwów, binarek, kluczy prywatnych i plików `.env`) oraz automatyczne sprawdzanie w GitHub Actions pod kątem sekretów, lokalnych ścieżek i niechcianych plików.

## v3.9.5 — 2026-12-29
- **Bezpieczne przechowywanie klucza AI** — opcjonalny klucz Gemini API jest szyfrowany za pomocą Windows DPAPI (przypisany wyłącznie do Twojego konta Windows), maskowany podczas wpisywania i wysyłany w bezpiecznym nagłówku HTTP zamiast w adresie URL; starsze nieszyfrowane wpisy są migrowane automatycznie.
- **Bezpieczne połączenia sieciowe** — wymuszono `HTTPS` / `TLS 1.2+` ze ścisłą weryfikacją certyfikatów i blokadą obniżania do `HTTP`, listę dozwolonych adresów aktualizacji GitHub oraz nagłówki `Cache-Control: no-store` i `X-Content-Type-Options: nosniff`.
- **Ochrona przed uszkodzonymi lub zmanipulowanymi plikami** — dodano ścisłą walidację danych wejściowych (ID filmów, kluczy, ścieżek i numerów wersji), limity rozmiaru plików i odpowiedzi API, ochronę `ZIP-Slip` przed rozpakowywaniem oraz automatyczne maskowanie sekretów w logach.
- **Automatyczne skanowanie w GitHub Actions** — każda publikacja przechodzi osobny etap audytu bezpieczeństwa (brak sekretów, brak niezabezpieczonego `HTTP`, brak podejrzanych konstrukcji skryptów) z minimalnymi uprawnieniami i tygodniowym monitorowaniem zależności (Dependabot).

## v3.9.0 — 2026-12-28
- **Fabrycznie przypisane repozytorium aktualizacji** — aplikacja pobiera aktualizacje wyłącznie z oficjalnego repozytorium `Sn6000w/YT-Nexus-Hub` (usunięto możliwość zmiany adresu repozytorium w interfejsie, menu zasobnika, rejestrze i AI Studio; przycisk obok `GitHub` otwiera teraz stronę wydań).
- **Poprawka komunikatu diagnostycznego przy aktualizacji ZIP** — liczba wypakowanych plików liczona jest przed usunięciem katalogu tymczasowego, a skanowanie paczki działa bez zagnieżdżonego domknięcia.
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
