# YouTube NEXUS Hub — YT Random TIME (v3.7.0)

Nowoczesny, bezramkowy hub automatyzacji przeglądarek i YouTube dla Windows — zbudowany w **100% czystym AutoHotkey v2**, **GDI+ (Liquid Glass Bento UI, 60–144 FPS)**, **COM UI Automation** oraz **winmm `waveOut`**. Zero zewnętrznych runtime'ów (bez Pythona i bez dodatkowych bibliotek).

## Główne funkcje
- **Szybki skok (`Ctrl+Alt+Y`)** — wyszukuje kartę docelową (YouTube, Netflix, Prime Video, HBO Max, Disney+, LearningApps, Wordwall, Quizlet) w Opera / GX / Air, Chrome, Edge, Brave i Firefox przez COM UI Automation (+ fallback klawiaturowy), uruchamia wideo, pełny ekran, pauzuje audio i płynnie ustawia głośność. Drugie kliknięcie wraca dokładnie na poprzednią kartę lub okno.
- **Losowy moment YT (`Ctrl+Alt+R`)** — losuje sekundę z wybranego filmu lub całej bazy z uwzględnieniem `Zakres Min%–Max%` oraz `Pomiń Intro/Outro (s)`.
- **Blokada 1-klik (`Ctrl+Alt+L`)** — przełącza na kartę (lub minimalizuje aktywne okno), pauzuje audio, ustawia głośność i blokuje Windows (`LockWorkStation`).
- **YT Nexus AI — Neural Studio (w aplikacji)** — wbudowany asystent z obsługą komend po polsku, skanerem otwartych kart UIA, kalkulatorem (z nawiasami, procentami i konwersją czasu), audytorem/generatorem kodu AHK v2 oraz opcjonalnym konektorem Gemini API (`2.5-flash` / `2.5-pro`) lub lokalną Ollamą.
- **Podwójny Auto-Updater (`GitHub` domyślnie / `ZIP`)** — 1 klik na pasku statusu przełącza między aktualizacją z GitHub Releases (`releases/latest` + fallback `version.json`) a lokalnym folderem ZIP.
- **Czysta instalacja bez plików na Pulpicie** — automatyczna migracja do `%LocalAppData%\YT Nexus Hub` z czystym skrótem `.lnk` na Pulpicie (bez tworzenia dodatkowych plików `.ahk` na Pulpicie).

## Instalacja
1. Pobierz najnowszą paczkę `YT Nexus 3.7.0.zip` z zakładki **Releases** (lub sklonuj repozytorium).
2. Rozpakuj archiwum i uruchom **`Zainstaluj_YT_Nexus.bat`** (lub skompiluj własne `.exe` + instalator Inno Setup przez **`Zbuduj_EXE_i_Instalator.bat`**).
3. Aplikacja instaluje się w `%LocalAppData%\YT Nexus Hub` i tworzy czyste skróty na Pulpicie i w Menu Start.

## Konfiguracja Auto-Updatera pod własne repozytorium GitHub
1. Utwórz publiczne repozytorium na GitHubie (np. `Sn6000w/YT-Nexus-Hub`) i wrzuć zawartość tego repozytorium (albo uruchom `Publikuj_Update_GitHub.bat`).
2. W aplikacji kliknij **ikonę gałęzi Git** obok pigułki `GitHub` na pasku statusu i wpisz `Sn6000w/YT-Nexus-Hub` (lub wpisz w AI Studio: `ustaw repo Sn6000w/YT-Nexus-Hub`).
3. Przy każdym nowym wydaniu (podbicie SemVer o `+0.0.5`, np. `3.7.0`) opublikuj **Release** z tagiem `v3.7.0` i załącz paczkę `YT Nexus 3.7.0.zip` (oraz zaktualizuj `version.json`).

## Licencja
MIT — patrz plik `LICENSE`.
