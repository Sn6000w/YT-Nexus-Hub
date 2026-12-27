# Changelog — YouTube NEXUS Hub

Wszystkie istotne zmiany w projekcie **YouTube NEXUS Hub — YT Random TIME**.
Wersjonowanie projektu rośnie dokładnie o `+0.0.5` przy każdym wydaniu (`3.6.5 -> 3.7.0 -> 3.7.5 -> 3.8.0`).

---

## [v3.7.5] — 2026-12-27

### Dodano
- **Automatyczny pipeline wydań GitHub Actions (`.github/workflows/release.yml`):** każda zmiana `version.json` na gałęzi `main` lub nowy tag `v*` automatycznie audytuje wszystkie 6 plików głównych (CRLF, BOM, 7-bit ASCII, spójność wersji, `>U+FFFF = 0`), buduje płaskie archiwum `YT Nexus <WERSJA>.zip`, weryfikuje SHA-256 i publikuje wydanie w **GitHub Releases** (`latest`).
- **Odnowiony `README.md` + wektorowy baner `assets/banner.svg`** w stylu Liquid Glass Aurora (dynamiczne badge Release, Downloads, Release CI, License, Windows, AutoHotkey v2, diagram Mermaid auto-updatera oraz czytelne sekcje zwijane).
- **`.gitattributes`** gwarantujący zachowanie końców linii CRLF dla `.ahk`, `.iss`, `.bat`, `.md`, `.json`, `.yml` oraz integralność plików binarnych.
- **`CHANGELOG.md`** z historią wydań.

### Zmieniono
- Ulepszono `Publikuj_Update_GitHub.bat` — automatyczne tagowanie `v3.7.5`, push na `main` z tagiem oraz bezpieczne sprawdzenie, czy wydanie zostało już utworzone przez GitHub Actions.
- Podbicie wersji do **`v3.7.5`** we wszystkich plikach projektu (`+0.0.5`, przykład w `Ustaw_Folder_Update.bat`: `YT Nexus 3.8.0.zip`).
- Zaktualizowano metadane repozytorium GitHub (opis, strona główna Releases, tagi/topics).

---

## [v3.7.0] — 2026-12-27

### Naprawiono
- Cytowanie ścieżek ze spacjami w `Start-Process -ArgumentList` (`Zainstaluj_YT_Nexus.bat`, `MigrujZPulituJesliTrzeba()`, `ZastosujAktualizacjeZPliku()` w `.ahk`).
- Brak metadanych wersji `;@Ahk2Exe-SetVersion` oraz fałszywe odrzucanie aktualizacji `.exe` dziedziczących `FileVersion = 2.0.x` bazy AutoHotkey v2.
- Bezpieczna kompilacja w `Zainstaluj_YT_Nexus.bat` do pliku tymczasowego (stare `.exe` nie maskuje już błędu kompilacji).
- Podwójne cudzysłowy blokujące samousuwanie folderu w `Odinstaluj_YT_Nexus.bat` (L33).
- Nieunescapowane nawiasy w bloku `else (...)` w `Publikuj_Update_GitHub.bat` (L51).
- Wyszukiwanie `ISCC.exe` w rejestrze (`HKLM` / `WOW6432Node` / `HKCU`) w `Zbuduj_EXE_i_Instalator.bat`.
- Końcowy znak nowej linii CRLF na EOF `.ahk` oraz komentarz `NEURAL STUDIO v3.7.0`.

### Zmieniono
- Podpięto publiczne repozytorium `Sn6000w/YT-Nexus-Hub` w `.ahk` i `version.json` oraz opublikowano pierwsze wydanie GitHub Release.

---

## [v3.6.5] — 2026-12-27

- Podwójny Auto-Updater (`GitHub` domyślnie + lokalny `ZIP`).
- Automatyczna migracja z Pulpitu do `%LocalAppData%\YT Nexus Hub` bez tworzenia luźnych plików `.ahk`.
- Poprawione skróty `/script` i ulepszone AI Studio (historia czatu, kalkulator, audytor AHK v2).
