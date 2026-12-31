# Co nowego — YouTube NEXUS Hub

Lista zmian dla użytkowników aplikacji. Najnowszą wersję zawsze pobierzesz w zakładce **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)**.

---

## v4.5.5 — 2026-12-31
- **Nowy, działający i przyjazny silnik AI (`Gemini` + `Ollama` + tryb lokalny):**
  - Zaktualizowano domyślne modele Gemini API do aktualnych **`gemini-3.5-flash-lite`** (szybki) i **`gemini-3.8-flash`** (dokładny), usunięto wyłączony fallback `gemini-2.0-flash`, usunięto przestarzały parametr `temperature` i zwiększono `maxOutputTokens` do `4096` (z automatyczną migracją starych zapisów `2.5` / `2.0`).
  - Wprowadzono pełny, rekurencyjny parser JSON (`JsonParsuj`) — eliminuje fałszywe błędy przy słowach `"error"`/`"message"` w odpowiedzi, wyciek myśli modelu (`"thought": true`) oraz brak obsługi `\b`/`\f`.
  - Bezpieczna obsługa klucza Gemini (nie podmienia klucza ze schowka bez otwarcia okna i potwierdzenia), dłuższy timeout dla lokalnej Ollamy (`90 s`), sprawdzanie `aiApiGen` przed zapisaniem odpowiedzi oraz sanityzacja logów przed wysłaniem do AI.
  - Poprawiono polskie komendy głosowe/tekstowe (`(*UCP)` dla `ścisz`, `podgłoś`, `powiadomienia off`, `wyłącz dźwięki`, `hud wyłącz`, `odpal L`, `100%` przezroczystości, pytania typu „jak działa…” nie zmieniają już ustawień) oraz kalkulator (`.5 + .5`, notacja wykładnicza, `ile to 2+2?`, `^`, `100 * 20%`, walidacja sekund `< 60`).
  - Natychmiastowe wykonywanie kalkulatora i prostych komend lokalnie (nawet przy podłączonym Gemini/Ollama), poprawione skanowanie aktualizacji w AI (`nexus` + najwyższy SemVer), `else if` w diagnozie błędów oraz przyjaźniejsze komunikaty.
- **Poprawione i przyjaźniejsze `Zgłoś problem` (GitHub Issues, zero IP):**
  - Naprawiono limit długości URL (`2048` → `7500` dla `github-issue`), dzięki czemu zgłoszenia z polskimi znakami i `Logi: ON` poprawnie otwierają formularz w przeglądarce.
  - Zachowane podziały wierszy w opisie (`SanityzujTekstWieloliniowy`), poprawne maskowanie ścieżek użytkownika ze spacjami, ochrona bloków Markdown ```` ``` ````, trafne rozpoznawanie Windows 11, czyste kopiowanie treści oraz bardziej naturalne teksty.
- **Podgląd listy zmian w aplikacji:**
  - Kliknięcie numeru wersji **`v4.5.5`** w górnym pasku otwiera elegancki podgląd historii wszystkich wydań z GitHuba (`v3.7.0 → v4.5.5`) z przyciskiem przejścia do zakładki **Releases**.
- **Poprawki dokumentacji i instalatora:** `NazwaPrzegladarki("opera")` → `"Opera / GX / Air"`, sprostowanie `README.md` (`Y / R / L` konfigurowalne, `Ctrl+Alt+N` stałe; rola `.bat`), uzupełnione `[InstallDelete]` w `.iss` oraz polskie znaki w `version.json`.

## v4.5.0 — 2026-12-31
- **Obsługa nazewnictwa `YT Nexus <WERSJA> - <Wariant>.zip` i porządki w wersjonowaniu:**
  - Usprawniono spójność skanowania lokalnego folderu aktualizacji oraz podbito wersję wydania do `v4.5.0`.
  - Odświeżono badge wersji w `README.md` (`assets/badges/version.png`) do `v4.5.0`.

## v4.4.5 — 2026-12-31
- **Obsługa wariantów paczek w lokalnym folderze aktualizacji:**
  - Dodano rozpoznawanie opcjonalnych wariantów lokalnych paczek ZIP tej samej wersji (`APP_EDITION`) oraz deterministyczny priorytet podczas skanowania folderu aktualizacji (bez ryzyka pętli przeładowań).
  - Odświeżono badge wersji w `README.md` (`assets/badges/version.png`) do `v4.4.5`.

## v4.4.0 — 2026-12-30
- **Ikona aplikacji na każdym komputerze (`yt_nexus.ico`):**
  - Dołączono oficjalną wielowarstwową ikonę `yt_nexus.ico` (`256×256` PNG + `128 / 64 / 48 / 32 / 24 / 16` 32-bit DIB) bezpośrednio do paczki ZIP (7 płaskich plików), do `source/yt_nexus.ico` oraz do instalatora Inno Setup (`SetupIconFile=yt_nexus.ico` + `[Files]`).
  - Dodano `ZastosujIkoneOkna()` (`WM_SETICON` dla `ICON_BIG` / `ICON_SMALL`) oraz wspólny helper `ZnajdzSciezkeIkonyAplikacji()` (zasobnik, pasek zadań, Alt+Tab, autostart i naprawa skrótów).
  - Rozszerzono `ZastosujAktualizacjeZPliku()` o kopiowanie `yt_nexus.ico` z paczki ZIP (z ochroną ścieżki przed wyjściem z folderu tymczasowego) i odświeżanie skrótów także w trybie nieskompilowanego `.ahk`.
  - Odświeżono badge wersji w `README.md` (`assets/badges/version.png`) do `v4.4.0`.

## v4.3.5 — 2026-12-30
- **Przejrzystszy asystent AI dla użytkowników:**
  - Usunięto z publicznej wersji narzędzia typowo deweloperskie (zakładki *„Kod AHK v2”*, *„Super Prompt”*, *„Cała apka”* oraz podgląd i przeszukiwanie kodu źródłowego).
  - Zostawiono **3 czytelne zakładki:** *Asystent* (sterowanie ustawieniami po polsku, kalkulator, skan kart, opcjonalny czat Gemini/Ollama), *Diagnoza* (sprawdzenie stanu aplikacji i przycisk *Auto-Naprawa*) oraz *Zgłoś błąd / pomysł*.
- **Jawne zgłaszanie błędów i pomysłów (GitHub Issues, zero IP):**
  - Nowa zakładka *„Zgłoś błąd / pomysł”* pozwala wybrać typ (*Błąd* / *Pomysł* / *Pytanie*), opcjonalnie dołączyć oczyszczone logi konsoli (domyślnie **WYŁĄCZONE**, z automatycznym ukryciem nazwy użytkownika Windows, ścieżek profilowych i ewentualnych kluczy API), podejrzeć dokładną treść i ręcznie otworzyć wstępnie wypełniony formularz w przeglądarce (`GitHub Issues`). Aplikacja niczego nie wysyła w tle i nie zbiera adresu IP.

## v4.3.0 — 2026-12-30
- **Pełny audyt kodu źródłowego linijka po linijce (14 427 linii AHK + `.iss` + 4× `.bat`):**
  - **Bezpieczeństwo i ochrona sekretów:** blokada SSRF dla adresów lokalnych/prywatnych (`localhost`, `127.*`, `10.*`, `192.168.*`, `172.16–31.*`, `169.254.*`, `0.*`, `[::1]`, `fe80:`, `fc/fd`, `*.local`, `*.internal`) w `CzyDozwolonyUrlSieciowy("site")`, czyszczenie jawnego klucza API z ukrytego pola `aiPoleKlucz` przy zamykaniu modala i aplikacji, ochrona istniejącego wpisu `GeminiApiKey` w rejestrze przy chwilowym błędzie `SzyfrujDPAPI()` oraz limit `12` akcji na jedną odpowiedź LLM w `WykonajTagiAkcjiAI()`.
  - **Stabilność pamięci, czasu i schowka:** nowy helper `UplyneloMs()` odporny na przepełnienie `A_TickCount` (49,7 dnia) we wszystkich asynchronicznych pollerach, poprawka `PrzytnijTekstBezpiecznie()` dla `maxLen <= 3`, bezpieczne `try` przy odczycie/zapisie `A_Clipboard` (`KopiujKonsole`, `DodajZeSchowka`, `mHexCopy`, `mHexPaste`, `KonfigurujKluczGeminiGUI`, `akPaste`, `KopiujPromptAI`), limity długości `link`/`tytul`/`dlugosc` także przy migracji pojedynczego filmu z rejestru oraz `SubStr(Trim(tekst), 1, 512)` w `DodajLubWybierzLink()`.
  - **Grafika GDI+, okna i aktualizacje:** osłony `screenDC`/`memDC`/`memBM`/`bgDC`/`bgBM`/`bgPrevDC`/`bgPrevBM` przed wywołaniami `SelectObject`/`GdipCreateFromHDC` w `ZmienRozmiarBuforow()`, ochrona `w <= 0.5 || h <= 0.5` w `WypelnijGradientProstokat()`, górny limit `< 32000` w `OnWM_Move()`/`OnWM_ExitSizeMove()` oraz jasny błąd przy próbie aktualizacji z paczki `.exe`-only w trybie nieskompilowanego `.ahk`.
  - **Instalator i deinstalator:** w `YT_Nexus_Installer_v4.3.0.iss` dodano czyszczenie starych `YouTube NEXUS Hub - YT Random TIME v*.ahk` oraz nieaktualnego skrótu autostartu (gdy odznaczony); w `Odinstaluj_YT_Nexus.bat` usunięto ewentualne cudzysłowy z `REAL_DESKTOP` przed `call set` i dodano końcowy `CRLF`; przykład w `Ustaw_Folder_Update.bat` podbito do `YT Nexus 4.3.5.zip`.

## v4.2.5 — 2026-12-30
- **Pełny audyt kodu źródłowego linijka po linijce (14 311 linii):**
  - **Limity i spójność rejestru:** limit `500` filmów również przy dodawaniu w `DodajLubWybierzLink()`, ograniczenie `staryCnt <= 500` w `ZapiszUstawienia()`, ograniczenie długości `Item_Link`/`Item_Tytul` (`<= 512` zn.) i `dlugosc >= 0` w `WczytajUstawienia()` oraz górna granica współrzędnych `WinX`/`WinY < 32000`.
  - **Bezpieczeństwo i pliki tymczasowe:** maskowanie nagłówków `x-goog-api-key` w `SanityzujLog()`, ograniczony odczyt pierwszych `2500` znaków w `OdczytajWersjeZPlikuAhk()`, biała lista flag CLI w `UruchomNowszySkryptJesliIstnieje()`, `try ... finally Close()` w `UruchomSkryptCleanupBat()`, `PID` w nazwie tymczasowego pobierania GitHub oraz usuwanie pozostałości `YT_Nexus_ZipList_*.txt` w `PosprzatajSmieciPoUpdate()`.
  - **Migracja z Pulpitu:** `MigrujZPulituJesliTrzeba()` używa teraz jawnego `YT_Nexus_Hub.ahk` zamiast `.nexus_core.ahk`, dodaje `PID` do `tempDir`, waliduje ścieżki przed uruchomieniem skryptu czyszczącego i usuwa `tempDir` przy wcześniejszym wyjściu lub błędzie.
  - **Stabilność GDI+ i Audio:** natychmiastowe `waveOutUnprepareHeader` przy błędzie `waveOutWrite`, dodany warunek `!bgPrevDC` i `try ... finally ReleaseDC` w `ZmienRozmiarBuforow()` oraz zabezpieczenia przed pustym uchwytem w `WypelnijGradientProstokat()` i `RysujPoswiateRadialna()`.
## v4.2.0 — 2026-12-30
- **Wycieki i bezpieczeństwo w rdzeniu AHK v2:** zamknięto wycieki strumieni COM `ADODB.Stream` (`try ... finally Close()`) i dodano limit rozmiaru odpowiedzi (`Content-Length` + `SafeArray`) w `WyciagnijTekstUTF8ZResponse()` oraz `TekstNaBajtyUTF8()`, zwalnianie uchwytów `hGdipLib`/`hMsimgLib` po `GdiplusShutdown`, unikalne nazwy plików tymczasowych (`PID + TickCount`), limit długości linii w `UruchomSkryptCleanupBat()`, limit zasobów ikony w `WyciagnijIkoneZExe()` (`<= 64` ikon, `<= 16 MB`) oraz usunięto nieużywaną funkcję `PoliczOstrzezeniaWKonsoli()`.
- **Pewniejsze aktualizacje i deinstalacja:** zachowywanie rzeczywistego kodu HTTP (`404`/`429`/`503`) w `SprawdzOdpowiedzGeminiAsync()` przy odpowiedziach nie-JSON, zabezpieczenie `OdinstalujAplikacjeZGUI()` przed usunięciem folderu `YT Nexus Updates`, jawny plik `YT_Nexus_Hub.ahk` zamiast `.nexus_core.ahk` w awaryjnej aktualizacji, walidacja `docelowyAhk` przed startem skryptu aktualizacji oraz czyszczenie starych paczek ZIP tylko na najwyższym poziomie folderu aktualizacji.
- **Poprawki instalatora i deinstalatora:** z `YT_Nexus_Installer_v4.2.0.iss` usunięto zbyt szerokie `taskkill /FI "WINDOWTITLE eq YT Nexus Hub*"`, a `Odinstaluj_YT_Nexus.bat` odczytuje rzeczywistą ścieżkę Pulpitu (w tym OneDrive), czyści `YT_Nexus_ZipList_*.txt` i przechodzi do `%TEMP%` przed usunięciem folderu.
- **Porządki w repozytorium GitHub:** usunięto osierocony tag `v3.10.5`, wyłączono nieaktywne definicje workflow oraz odświeżono opis wydania `v3.9.5`.
## v4.1.5 — 2026-12-30
- **Czysty `Ustaw_Folder_Update.bat` (bez PowerShell i `reg add`)** — skrypt jest teraz lekkim launcherem (~1,5 KB) i wywołuje natywny wybór folderu wewnątrz podpisanego cyfrowo `AutoHotkey64.exe` (`/pick-folder`, okno `DirSelect` + natywny zapis rejestru).
- **Poprawki stabilności i bezpieczeństwa po ponownym audycie:** ograniczenie pętli odczytu listy filmów z rejestru (`Count <= 500`), zatrzymywanie wszystkich timerów przy zamykaniu (`OtworzKreatorMotywu`, `UruchomSkryptR`, `UruchomSkryptY`), limit `5 MB` przy skanowaniu pliku źródłowego w AI Studio oraz preferowanie jawnego `YT_Nexus_Hub.ahk`.
- **Czystszy opis projektu** — uproszczono opis repozytorium i `README.md` tak, aby skupiały się na funkcjach aplikacji.

## v4.1.0 — 2026-12-30
- **Przebudowany instalator bez wzorców wywołujących fałszywe alarmy antywirusów** — `Zainstaluj_YT_Nexus.bat` jest teraz lekkim launcherem (~1,8 KB): usunięto z niego `reg add`, `taskkill`, `attrib` oraz kompilowanie/przenoszenie niepodpisanego `.exe` z `%TEMP%` do `%LocalAppData%`.
- **Natywna instalacja wewnątrz podpisanego AutoHotkey v2 (`/install`)** — aplikacja kopiuje się jako zwykły, widoczny plik `YT_Nexus_Hub.ahk` do `%LocalAppData%\YT Nexus Hub`, tworzy skróty wskazujące na oficjalny `AutoHotkey64.exe` (także gdy `.ahk` jest skojarzone z innym edytorem) i zamyka starszą instancję łagodnie przez IPC bez `taskkill`.

## v4.0.5 — 2026-12-29
- **Poprawki po pełnym audycie kodu** — usunięto ryzyko podwójnego zwolnienia czcionki GDI+ przy zamykaniu aplikacji (gdy na systemie brakuje czcionki zastępczej), dodano ochronę przed bombami ZIP (limit `150 MB` po rozpakowaniu), rozszerzono walidację bezpiecznych ścieżek przy aktualizacji, dodano szybsze odrzucanie niepełnych numerów wersji oraz czytelny komunikat błędu przy wklejaniu i zapisywaniu nieprawidłowego klucza API w AI Studio.

## v4.0.0 — 2026-12-29
- **Przejście na numerację v4.0.0** — ujednolicono nazwy wszystkich plików i wydania (`v3.9.5 → v4.0.0`, dalej `v4.0.5...`) przy zachowaniu wszystkich dotychczasowych zabezpieczeń (DPAPI, `x-goog-api-key`, TLS 1.2+, ochrona `ZIP-Slip`, maskowanie logów) oraz czystego układu repozytorium.

## v3.10.5 (przejściowa przed v4.0.0) — 2026-12-29
- **Czystsze wydania i opis projektu** — z repozytorium usunięto zbędne pliki automatyzacji; na GitHubie zostały wyłącznie pliki potrzebne użytkownikom, a gotowa paczka w zakładce **Releases** zawsze zawiera płaski zestaw 6 plików do rozpakowania.

## v3.10.0 (przemianowana na GitHubie na v3.9.5) — 2026-12-29
- **Przejrzysty układ projektu** — pliki źródłowe aplikacji przeniesiono do folderu `source/`, aby strona główna repozytorium była prosta i czytelna dla wszystkich odwiedzających.

## v3.9.5 — 2026-12-29
- **Bezpieczne przechowywanie klucza AI** — opcjonalny klucz Gemini API jest szyfrowany za pomocą Windows DPAPI (przypisany wyłącznie do Twojego konta Windows), maskowany podczas wpisywania i wysyłany w bezpiecznym nagłówku HTTP zamiast w adresie URL; starsze nieszyfrowane wpisy są migrowane automatycznie.
- **Bezpieczne połączenia sieciowe** — wymuszono `HTTPS` / `TLS 1.2+` ze ścisłą weryfikacją certyfikatów i blokadą obniżania do `HTTP`, listę dozwolonych adresów aktualizacji GitHub oraz nagłówki `Cache-Control: no-store` i `X-Content-Type-Options: nosniff`.
- **Ochrona przed uszkodzonymi lub zmanipulowanymi plikami** — dodano ścisłą walidację danych wejściowych (ID filmów, kluczy, ścieżek i numerów wersji), limity rozmiaru plików i odpowiedzi API, ochronę `ZIP-Slip` przed rozpakowywaniem oraz automatyczne maskowanie sekretów w logach.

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
