<div align="center">

<img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/banner.png" alt="YouTube NEXUS Hub" width="100%"/>

<br/><br/>

<a href="https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/version.png" alt="Wersja v4.5.5" height="32"/></a>
<a href="https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/windows.png" alt="Windows 10 / 11" height="32"/></a>
<a href="https://www.autohotkey.com/"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/autohotkey.png" alt="AutoHotkey v2.0" height="32"/></a>
<a href="https://github.com/Sn6000w/YT-Nexus-Hub/releases"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/releases.png" alt="GitHub Releases" height="32"/></a>
<a href="LICENSE"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/license.png" alt="Licencja MIT" height="32"/></a>

<br/><br/>

**Lekki, szybki i nowoczesny hub skrótów oraz automatyzacji przeglądarek dla Windows.**<br/>
Jedno kliknięcie lub skrót klawiszowy przełącza Cię na film, losuje ciekawy moment YouTube albo blokuje komputer z wyciszeniem dźwięku.

<br/>

<a href="https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/download-btn.png" alt="Pobierz najnowszą wersję" height="48"/></a>

<br/>

[Lista zmian](CHANGELOG.md)
&nbsp;&nbsp;•&nbsp;&nbsp;
[Wszystkie wydania](https://github.com/Sn6000w/YT-Nexus-Hub/releases)
&nbsp;&nbsp;•&nbsp;&nbsp;
[Zgłoś problem](https://github.com/Sn6000w/YT-Nexus-Hub/issues)

</div>

---

## Co potrafi aplikacja?

- **Błyskawiczny skok do karty wideo** — automatycznie znajduje otwartą kartę w przeglądarce, włącza odtwarzanie i pełny ekran, pauzuje muzykę w tle oraz płynnie ustawia głośność. Drugie naciśnięcie wraca dokładnie tam, gdzie byłeś.
- **Losowy moment na YouTube** — jednym skrótem przenosi do losowej sekundy wybranego filmu lub filmu z Twojej listy (z zakresem procentowym i pomijaniem intra/outra).
- **Blokada komputera 1 kliknięciem** — przełącza lub minimalizuje okno, zatrzymuje audio, ustawia głośność i blokuje system Windows.
- **Nowoczesny interfejs i motywy** — płynny, bezramkowy wygląd z 4 gotowymi motywami (*Aurora*, *Emerald*, *Crimson*, *Arctic*) oraz kreatorem własnych kolorów.
- **Wbudowany asystent AI** — pomaga w obsłudze aplikacji po polsku, sprawdza stan otwartych kart, ma kalkulator (w tym procenty i przeliczanie czasu), podgląd listy zmian po kliknięciu numeru wersji, jawny formularz **Zgłoś problem** (GitHub Issues, bez zbierania IP i bez wysyłania danych w tle) oraz opcjonalne połączenie z Gemini API (`gemini-3.5-flash-lite` / `gemini-3.8-flash`) lub lokalną Ollamą.
- **Czysty Pulpit** — instaluje się w `%LocalAppData%\YT Nexus Hub` i zostawia na Pulpicie tylko jeden skrót z ikoną.
- **Pełne wsparcie dla polskich znaków** — prawy `Alt` (`AltGr`: `ą ć ę ł ń ó ś ź ż`) nigdy nie uruchamia skrótów.
- **Prywatność i bezpieczeństwo** — opcjonalny klucz Gemini API szyfrowany przez Windows DPAPI, maskowany w polu wpisywania i wysyłany wyłącznie przez `HTTPS / TLS 1.2+`.

---

## Domyślne skróty klawiszowe

| Skrót | Funkcja | Co robi |
| :--- | :--- | :--- |
| `Ctrl + Alt + Y` | **Szybki skok** | Przełącza na wybraną stronę/film i z powrotem |
| `Ctrl + Alt + R` | **Losowy moment YT** | Otwiera losowy fragment filmu z bazy |
| `Ctrl + Alt + L` | **Blokada 1-klik** | Pauzuje audio, ustawia głośność i blokuje Windows |
| `Ctrl + Alt + N` | **Pokaż / ukryj okno** | Chowa lub przywraca okno aplikacji z zasobnika |

*Skróty `Y`, `R` i `L` można wygodnie zmienić wewnątrz aplikacji; skrót `Ctrl + Alt + N` (pokaż / ukryj okno) jest stały.*

**Obsługiwane przeglądarki:** Opera / GX / Air, Chrome, Edge, Brave, Firefox.<br/>
**Obsługiwane serwisy:** YouTube, Netflix, Prime Video, HBO Max, Disney+, LearningApps, Wordwall, Quizlet.

---

## Jak zainstalować? (Zalecany sposób — bez plików `.bat` i bez niepodpisanego `.exe`)

1. Zainstaluj bezpłatny, oficjalnie podpisany cyfrowo **[AutoHotkey v2](https://www.autohotkey.com/)**.
2. Pobierz najnowszy plik ZIP ze strony **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)** i rozpakuj archiwum.
3. Kliknij dwukrotnie **`YouTube NEXUS Hub - YT Random TIME v4.5.5.ahk`** (albo uruchom lekki `Zainstaluj_YT_Nexus.bat`, który odpali ten sam skrypt z parametrem `/install`). Ikona aplikacji (`yt_nexus.ico`) znajduje się w tej samej paczce (7 plików) i jest automatycznie używana w zasobniku, na pasku zadań i na skrótach.

> **Wymagania:** Windows 10 lub Windows 11 + bezpłatny **[AutoHotkey v2](https://www.autohotkey.com/)**. Launchery `Zainstaluj_YT_Nexus.bat` i `Ustaw_Folder_Update.bat` są lekkie — nie zawierają PowerShella, `reg add`, `taskkill` ani kompilacji `.exe` w `%TEMP%` (pełne czyszczenie i zamykanie procesów wykonuje wyłącznie `Odinstaluj_YT_Nexus.bat`).

---

## Nowe wersje i odinstalowanie

- **Nowe wersje:** zawsze dostępne w zakładce **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)** (możesz też sprawdzić dostępność bezpośrednio w aplikacji lub wskazać lokalny folder z paczkami ZIP przez `Ustaw_Folder_Update.bat`).
- **Odinstalowanie:** kliknij *Odinstaluj całkowicie...* w ikonie aplikacji obok zegara albo uruchom `Odinstaluj_YT_Nexus.bat` — usuwa pliki, skróty, autostart i ustawienia.

<details>
<summary><b>Chcesz samodzielnie zbudować plik <code>.exe</code> lub instalator?</b></summary>

<br/>

1. Zainstaluj **[AutoHotkey v2](https://www.autohotkey.com/)** (i opcjonalnie **Inno Setup 6**).
2. Rozpakuj paczkę i uruchom **`Zbuduj_EXE_i_Instalator.bat`**.
3. Gotowe pliki pojawią się w folderach `build\YT_Nexus_Hub.exe` oraz `Output\YT_Nexus_Setup_v*.exe`.

</details>

---

## Najczęstsze pytania (FAQ)

<details>
<summary><b>Dlaczego antywirus czasem ostrzega przed plikiem <code>.bat</code> lub <code>.exe</code>?</b></summary>

<br/>

Projekt jest **w 100% otwarty** — cały kod źródłowy leży jawnie w folderze [`source/`](source/) i można go przejrzeć linijka po linijce. Ponieważ aplikacja jest darmowym projektem bez płatnego certyfikatu podpisu cyfrowego (EV/OV Code Signing) i legalnie korzysta ze skrótów klawiszowych (`InstallKeybdHook`), niektóre skanery heurystyczne (np. Bitdefender, Malwarebytes) potrafią zgłosić **fałszywy alarm**.

W wersjach **v4.1.0–v4.5.5** usunęliśmy z `Zainstaluj_YT_Nexus.bat` i `Ustaw_Folder_Update.bat` PowerShella, `reg add`, `taskkill`, `attrib` oraz kompilowanie `.exe` w `%TEMP%`. Najpewniejszym sposobem jest uruchamianie pliku `.ahk` przez oficjalnie podpisany **`AutoHotkey64.exe`**. Jeśli Twój antywirus nadal oznacza niepodpisany plik `.bat` lub samodzielnie zbudowany `.exe`, możesz zgłosić fałszywy alarm do jego producenta (Bitdefender / Malwarebytes / Microsoft Security Intelligence).

</details>

<details>
<summary><b>Czy aplikacja wysyła gdzieś moje dane?</b></summary>

<br/>

Nie. Wszystkie ustawienia i lista filmów są zapisywane lokalnie w Windows (opcjonalny klucz Gemini API jest szyfrowany przez **Windows DPAPI**, maskowany w interfejsie i przesyłany wyłącznie w nagłówku `x-goog-api-key` przez `HTTPS / TLS 1.2+`). Sieć wykorzystywana jest wyłącznie do:
- pobierania tytułów/miniaturek z YouTube dla dodanych linków,
- sprawdzania, czy w zakładce Releases pojawiła się nowsza wersja aplikacji,
- opcjonalnych zapytań do AI Studio, **tylko jeśli sam podasz własny klucz Gemini API** lub uruchomisz lokalną Ollamę.

</details>

---

## Licencja

Projekt udostępniany na licencji **[MIT](LICENSE)** — możesz go swobodnie używać, modyfikować i rozwijać.
