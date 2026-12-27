<div align="center">

<img src="assets/banner.svg" alt="YouTube NEXUS Hub — YT Random TIME" width="100%"/>

<br/><br/>

[![Release](https://img.shields.io/github/v/release/Sn6000w/YT-Nexus-Hub?style=for-the-badge&color=EC4899&label=Release)](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Sn6000w/YT-Nexus-Hub/total?style=for-the-badge&color=22D3EE&label=Downloads)](https://github.com/Sn6000w/YT-Nexus-Hub/releases)
[![Release CI](https://img.shields.io/github/actions/workflow/status/Sn6000w/YT-Nexus-Hub/release.yml?style=for-the-badge&label=Release%20CI&color=8B5CF6)](https://github.com/Sn6000w/YT-Nexus-Hub/actions/workflows/release.yml)
[![License](https://img.shields.io/github/license/Sn6000w/YT-Nexus-Hub?style=for-the-badge&color=34D399)](LICENSE)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?style=for-the-badge&logo=windows11&logoColor=white)](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)
[![AutoHotkey](https://img.shields.io/badge/AutoHotkey-v2.0-1F2937?style=for-the-badge)](https://www.autohotkey.com/)

<br/>

**Nowoczesny, bezramkowy hub automatyzacji przeglądarek i YouTube dla Windows.**<br/>
100% czysty **AutoHotkey v2** + **GDI+ (Liquid Glass Bento UI, 60–144 FPS)** + **COM UI Automation** + **winmm `waveOut`**.<br/>
Zero Pythona. Zero Electrona. Zero śmieci na Pulpicie.

<br/>

[**Pobierz najnowsze wydanie (v3.7.5)**](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)
&nbsp;&nbsp;|&nbsp;&nbsp;
[Lista zmian](CHANGELOG.md)
&nbsp;&nbsp;|&nbsp;&nbsp;
[Zgłoś błąd](https://github.com/Sn6000w/YT-Nexus-Hub/issues)

<br/>

[Funkcje](#dlaczego-youtube-nexus-hub) · [Skróty](#skróty-klawiszowe) · [AI Studio](#yt-nexus-ai--neural-studio) · [Instalacja](#instalacja-w-3-krokach) · [Auto-Updater](#jak-działa-auto-updater) · [Wydania](#automatyczne-wydania-github-releases) · [Struktura](#struktura-repozytorium)

</div>

---

## Dlaczego YouTube NEXUS Hub?

| Cecha | Opis |
| :--- | :--- |
| **Natywny silnik Win32 + GDI+** | Brak ciężkiego Chromium/Electrona — błyskawiczny start, niskie zużycie RAM, wypalane tło `bgDC`, `120–144 FPS` podczas interakcji, `60 FPS` w oknie aktywnym i oszczędne `20 FPS` bez fokusu. |
| **4 motywy + Kreator własny** | `Aurora`, `Emerald`, `Crimson`, `Arctic` oraz tryb `Własny` (własne kolory akcentów, styl i regulowana przezroczystość szkła) z płynnym mieszaniem palet i przeciągalnymi splitterami Bento. |
| **COM UI Automation** | Precyzyjne wyszukiwanie i przełączanie kart w tle bez ślepego klikania, z inteligentnym fallbackiem klawiaturowym i powrotem dokładnie na poprzednie okno lub kartę. |
| **Ochrona AltGr (polskie znaki)** | Funkcja `BudujWzorzecHotkey` izoluje lewy `Alt`, dzięki czemu prawy `Alt` (`AltGr`: `ą ć ę ł ń ó ś ź ż`) **nigdy** nie odpala żadnego skrótu. |
| **Podwójny Auto-Updater** | Domyślnie pobiera najnowsze wydania z **GitHub Releases** (z fallbackiem `version.json`), a jednym kliknięciem można przełączyć się na lokalny folder **ZIP**. |
| **Czysta instalacja bez `.ahk` na Pulpicie** | Automatyczna migracja do `%LocalAppData%\YT Nexus Hub`, ustawienia zapisywane w rejestrze (`HKCU\Software\YT_Nexus_Hub`), na Pulpicie zostaje tylko jeden skrót `.lnk` z ikoną. |
| **Wbudowany dźwięk RAM (`waveOut`)** | Syntetyzowane w pamięci subtelne dźwięki interfejsu i płynne wyciszanie audio (`KrokFadeAudio`) — zero plików `.wav` na dysku. |

---

## Skróty klawiszowe

| Skrót domyślny | Funkcja | Działanie |
| :--- | :--- | :--- |
| `Ctrl+Alt+Y` | **Szybki skok (`Y`)** | Wyszukuje kartę docelową (YouTube, Netflix, Prime Video, HBO Max, Disney+, LearningApps, Wordwall, Quizlet) w otwartej przeglądarce, uruchamia wideo, przechodzi w pełny ekran, pauzuje audio i płynnie ustawia głośność. Drugie naciśnięcie wraca na poprzednią kartę/okno. |
| `Ctrl+Alt+R` | **Losowy moment YT (`R`)** | Losuje sekundę z aktywnego filmu lub całej bazy z poszanowaniem `Zakres Min%–Max%` oraz `Pomiń Intro/Outro (s)`. |
| `Ctrl+Alt+L` | **Blokada 1-klik (`L`)** | Przełącza na docelową kartę (lub minimalizuje aktywne okno), pauzuje audio, ustawia głośność i blokuje system (`LockWorkStation`). |
| `Ctrl+Alt+N` | **Tryb Stealth** | Błyskawicznie pokazuje lub ukrywa okno aplikacji do zasobnika systemowego. |

**Obsługiwane przeglądarki:** Opera / Opera GX / Opera Air, Google Chrome, Microsoft Edge, Brave, Mozilla Firefox.

---

## YT Nexus AI — Neural Studio

Wbudowany w aplikację asystent (bez zewnętrznych okien i bez Pythona):

- Obsługa poleceń w języku polskim z oddzielną historią rozmowy.
- Skaner otwartych kart przeglądarek przez COM UI Automation.
- Kalkulator z nawiasami, procentami i konwersją formatów czasu.
- Audytor i generator fragmentów kodu **AutoHotkey v2**.
- Opcjonalne podłączenie **Gemini API** (`gemini-2.5-flash` / `gemini-2.5-pro`) lub lokalnej **Ollamy**.

---

## Instalacja w 3 krokach

1. Przejdź do **[Najnowszego wydania (Releases)](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)** i pobierz paczkę `YT.Nexus.<WERSJA>.zip` (aktualnie **`v3.7.5`**).
2. Rozpakuj archiwum do dowolnego folderu.
3. Uruchom **`Zainstaluj_YT_Nexus.bat`** — instalator automatycznie:
   - zamknie ewentualną poprzednią instancję,
   - skompiluje `.exe` (jeśli wykryje `Ahk2Exe.exe` — najpierw do pliku tymczasowego z weryfikacją kodu wyjścia) albo skonfiguruje tryb `HOST_SCRIPT` / `AHK_V2`,
   - przeniesie aplikację do `%LocalAppData%\YT Nexus Hub`,
   - posprząta luźne pliki ze starszych instalacji z Pulpitu i utworzy czyste skróty w Pulpicie, Menu Start i Autostarcie.

> **Wymagania:** Windows 10 lub Windows 11. Dla trybu źródłowego lub kompilacji EXE zalecany jest **AutoHotkey v2** (`https://www.autohotkey.com/`).

<details>
<summary><b>Kompilacja własnego <code>YT_Nexus_Hub.exe</code> i instalatora <code>Setup.exe</code> (Inno Setup 6)</b></summary>

<br/>

1. Upewnij się, że masz zainstalowane **AutoHotkey v2** (zawiera `Ahk2Exe.exe`).
2. *(Opcjonalnie)* Zainstaluj **Inno Setup 6** — `Zbuduj_EXE_i_Instalator.bat` wykrywa `ISCC.exe` automatycznie zarówno w standardowych folderach, jak i w rejestrze (`HKLM` / `WOW6432Node` / `HKCU`).
3. Uruchom **`Zbuduj_EXE_i_Instalator.bat`** — otrzymasz:
   - `build\YT_Nexus_Hub.exe` (z osadzonymi metadanymi wersji `;@Ahk2Exe-SetVersion`),
   - `Output\YT_Nexus_Setup_v3.7.5.exe` (gdy zainstalowany jest Inno Setup 6).

</details>

<details>
<summary><b>Konfiguracja lokalnego folderu ZIP i deinstalacja</b></summary>

<br/>

- **Zmiana folderu aktualizacji (tryb `ZIP`):** uruchom `Ustaw_Folder_Update.bat` lub kliknij ikonę folderu w aplikacji (domyślnie `%USERPROFILE%\Downloads\YT Nexus Updates`).
- **Pełna deinstalacja:** użyj opcji *Odinstaluj całkowicie...* w menu zasobnika albo uruchom `Odinstaluj_YT_Nexus.bat` — usuwa procesy, skróty, wpis autostartu, klucz rejestru `HKCU\Software\YT_Nexus_Hub` i folder aplikacji.

</details>

---

## Jak działa Auto-Updater?

Domyślnym źródłem aktualizacji od wersji **v3.7.0** jest publiczne repozytorium **`Sn6000w/YT-Nexus-Hub`**. Na pasku statusu aplikacji możesz jednym kliknięciem przełączać tryb `GitHub` / `ZIP`.

```mermaid
flowchart LR
    A["YT Nexus Hub (vX.Y.Z)"] --> B{"Tryb aktualizacji"}
    B -->|GitHub domyślnie| C["GET releases/latest"]
    C -->|HTTP 200 i nowszy tag| D["Pobierz .exe / .zip / .ahk"]
    C -->|Brak lub błąd| E["Fallback: raw/main/version.json"]
    E -->|Nowsza wersja| D
    B -->|Lokalny ZIP| F["Skanuj YT Nexus Updates"]
    F -->|Nowsza paczka| G["Rozpakuj i sprawdź SemVer"]
    D --> G
    G --> H["Kompiluj EXE (Ahk2Exe) lub .nexus_core.ahk"]
    H --> I["Podmiana atomowa i restart /reload"]
```

*(Jeśli używasz jeszcze starszej wersji **v3.6.5**, wpisz w aplikacji po kliknięciu ikony gałęzi Git `Sn6000w/YT-Nexus-Hub` albo raz zainstaluj paczkę z zakładki Releases — każda kolejna aktualizacja pobierze się już automatycznie.)*

---

## Automatyczne wydania (GitHub Releases)

Repozytorium korzysta z workflow **[`.github/workflows/release.yml`](.github/workflows/release.yml)**, dzięki któremu **każde nowe wydanie trafia automatycznie do zakładki Releases**:

1. Po podbiciu wersji (`+0.0.5`, np. `3.7.5` -> `3.8.0`) w 6 plikach głównych oraz w `version.json` i wypchnięciu zmian na gałąź `main` (lub wypchnięciu tagu `v3.8.0`):
2. GitHub Actions automatycznie:
   - sprawdza spójność wersji we wszystkich plikach (`.ahk`, `.iss`, 4× `.bat`, `Publikuj_Update_GitHub.bat`, `version.json`),
   - audytuje kodowanie i końce linii (**100% CRLF**, UTF-8 z BOM dla `.iss`, UTF-8 bez BOM dla `.ahk`/`.bat`, czysty **7-bit ASCII** w `.bat`, limit `< 8191` znaków, zero emoji `>U+FFFF` w `.ahk`),
   - buduje płaską paczkę `YT Nexus <WERSJA>.zip` z **dokładnie 6 plikami głównymi** i weryfikuje SHA-256 każdego pliku wewnątrz archiwum,
   - publikuje nowy **GitHub Release** (`v<WERSJA>`, oznaczony jako `latest`) z załączonym ZIP-em, sumą kontrolną SHA-256 oraz opisem zmian pobranym z `version.json`.
3. Opublikowany Release staje się natychmiast widoczny dla auto-updatera w aplikacji.

*(Lokalnie można również uruchomić `Publikuj_Update_GitHub.bat` — wypchnie zmiany na `main` oraz tag `v<WERSJA>` i uruchomi automatyczne wydanie w GitHub Actions.)*

---

## Struktura repozytorium

| Plik | Rola | W paczce Release ZIP? |
| :--- | :--- | :---: |
| `YouTube NEXUS Hub - YT Random TIME v3.7.5.ahk` | Główny kod aplikacji (AutoHotkey v2, GDI+, COM UIA, AI Studio, Auto-Updater) | Tak |
| `YT_Nexus_Installer_v3.7.5.iss` | Skrypt instalatora Inno Setup 6 (UTF-8 z BOM) | Tak |
| `Zainstaluj_YT_Nexus.bat` | Instalator i migrator do `%LocalAppData%\YT Nexus Hub` | Tak |
| `Zbuduj_EXE_i_Instalator.bat` | Kompilator `Ahk2Exe` + `ISCC.exe` (`build\` i `Output\`) | Tak |
| `Ustaw_Folder_Update.bat` | Wybór lokalnego folderu aktualizacji dla trybu `ZIP` | Tak |
| `Odinstaluj_YT_Nexus.bat` | Pełny deinstalator aplikacji, skrótów i wpisów rejestru | Tak |
| `version.json` | Manifest aktualizacji (fallback dla auto-updatera oraz źródło wersji dla CI) | — |
| `Publikuj_Update_GitHub.bat` | Pomocnik publikacji zmian i tagu wydania na GitHubie | — |
| `.github/workflows/release.yml` | Automatyczna walidacja, budowanie ZIP i publikacja w **Releases** | — |
| `.gitattributes` | Ochrona końców linii CRLF i binarności plików w Git | — |
| `assets/banner.svg` | Wektorowy baner repozytorium (Liquid Glass Aurora) | — |
| `CHANGELOG.md` | Historia zmian kolejnych wydań | — |
| `README.md` / `LICENSE` / `.gitignore` | Dokumentacja, licencja MIT i ignorowane artefakty buildu | — |

---

## Licencja

Projekt jest udostępniany na licencji **[MIT](LICENSE)**.
