<div align="center">

<img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/banner.png" alt="YouTube NEXUS Hub" width="100%"/>

<br/><br/>

<a href="https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest"><img src="https://raw.githubusercontent.com/Sn6000w/YT-Nexus-Hub/main/assets/badges/version.png" alt="Wersja v4.1.0" height="32"/></a>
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
- **Losowy moment na YouTube** — jednym skrótem przenosi do losowej sekundy wybranego filmu lub filmu z Twojej listy (z możliwością ustawienia zakresu procentowego i pomijania intra/outra).
- **Blokada komputera 1 kliknięciem** — przełącza lub minimalizuje okno, zatrzymuje audio, ustawia głośność i blokuje system Windows.
- **Nowoczesny interfejs i motywy** — płynny, bezramkowy wygląd z 4 gotowymi motywami (*Aurora*, *Emerald*, *Crimson*, *Arctic*) oraz kreatorem własnych kolorów.
- **Wbudowany asystent AI Studio** — pomaga w obsłudze aplikacji po polsku, skanuje otwarte karty, ma kalkulator z przeliczaniem czasu i opcjonalnie łączy się z Gemini API lub lokalną Ollamą.
- **Automatyczne aktualizacje** — aplikacja sama sprawdza nowe wydania na GitHubie i aktualizuje się jednym kliknięciem (albo korzysta z lokalnego folderu ZIP).
- **Czysty Pulpit** — instaluje się w `%LocalAppData%\YT Nexus Hub` i zostawia na Pulpicie tylko jeden skrót z ikoną.
- **Pełne wsparcie dla polskich znaków** — prawy `Alt` (`AltGr`: `ą ć ę ł ń ó ś ź ż`) nigdy nie uruchamia skrótów.

---

## Domyślne skróty klawiszowe

| Skrót | Funkcja | Co robi |
| :--- | :--- | :--- |
| `Ctrl + Alt + Y` | **Szybki skok** | Przełącza na wybraną stronę/film i z powrotem |
| `Ctrl + Alt + R` | **Losowy moment YT** | Otwiera losowy fragment filmu z bazy |
| `Ctrl + Alt + L` | **Blokada 1-klik** | Pauzuje audio, ustawia głośność i blokuje Windows |
| `Ctrl + Alt + N` | **Pokaż / ukryj okno** | Chowa lub przywraca okno aplikacji z zasobnika |

*Wszystkie skróty można wygodnie zmienić wewnątrz aplikacji.*

**Obsługiwane przeglądarki:** Opera / GX / Air, Chrome, Edge, Brave, Firefox.<br/>
**Obsługiwane serwisy:** YouTube, Netflix, Prime Video, HBO Max, Disney+, LearningApps, Wordwall, Quizlet.

---

## Jak zainstalować? (Zalecany sposób — bez plików `.bat` i bez niepodpisanego `.exe`)

1. Zainstaluj bezpłatny, oficjalnie podpisany cyfrowo **[AutoHotkey v2](https://www.autohotkey.com/)**.
2. Pobierz najnowszy plik ZIP ze strony **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)** i rozpakuj archiwum.
3. Kliknij dwukrotnie **`YouTube NEXUS Hub - YT Random TIME v4.1.0.ahk`** (albo uruchom uproszczony `Zainstaluj_YT_Nexus.bat`, który uruchomi ten sam skrypt z parametrem `/install`).

> **Wymagania:** Windows 10 lub Windows 11 + bezpłatny **[AutoHotkey v2](https://www.autohotkey.com/)**. Dzięki uruchamianiu bezpośrednio w podpisanym cyfrowo środowisku `AutoHotkey64.exe` nie powstaje w `%TEMP%` żaden niepodpisany plik `.exe`, co znacząco ogranicza fałszywe alarmy antywirusów (np. Bitdefender, Malwarebytes).

---

## Aktualizacje i odinstalowanie

- **Automatyczne aktualizacje:** aplikacja ma już wbudowane połączenie z tym repozytorium (`Sn6000w/YT-Nexus-Hub`). Gdy pojawi się nowa wersja w zakładce **Releases**, możesz zaktualizować program bez ponownego ręcznego pobierania.
- **Tryb lokalnego ZIP (opcjonalnie):** możesz przełączyć źródło aktualizacji w pasku statusu aplikacji na lokalny folder (np. `Pobrane\YT Nexus Updates`), zmieniany także przez `Ustaw_Folder_Update.bat`.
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

Projekt jest **w 100% otwarty** — cały kod źródłowy aplikacji leży jawnie w folderze [`source/`](source/) i można go przejrzeć linijka po linijce. Ponieważ aplikacja jest darmowym projektem bez płatnego certyfikatu podpisu cyfrowego (EV/OV Code Signing) i legalnie korzysta ze skrótów klawiszowych (`InstallKeybdHook`), niektóre skanery heurystyczne (np. Bitdefender, Malwarebytes) potrafią zgłosić **fałszywy alarm**.

W wersji **v4.1.0** usunęliśmy z `Zainstaluj_YT_Nexus.bat` wszystkie operacje wywołujące alerty heurystyczne (brak `reg add`, `taskkill`, `attrib` oraz kompilowania `.exe` w `%TEMP%` i przenoszenia go do `%LocalAppData%`). Najpewniejszym sposobem jest instalacja przez oficjalnie podpisany **`AutoHotkey64.exe`** (bezpośrednie uruchomienie pliku `.ahk` lub przez nowy lekki `Zainstaluj_YT_Nexus.bat`). Jeśli Twój antywirus nadal oznacza niepodpisany plik `.bat` lub samodzielnie zbudowany `.exe`, możesz zgłosić fałszywy alarm do producenta antywirusa (Bitdefender / Malwarebytes / Microsoft Security Intelligence).

W aplikacji zastosowano również zabezpieczenia danych i połączeń: szyfrowanie opcjonalnego klucza Gemini API przez Windows DPAPI, maskowanie pola wpisywania i logów, wymuszenie `HTTPS` / `TLS 1.2+`, listę dozwolonych adresów aktualizacji, ochronę przed ZIP-Slip oraz limity rozmiaru pobieranych plików.

</details>

<details>
<summary><b>Czy aplikacja wysyła gdzieś moje dane?</b></summary>

<br/>

Nie. Wszystkie ustawienia i lista filmów są zapisywane lokalnie w Twoim systemie Windows (opcjonalny klucz Gemini API jest szyfrowany przez **Windows DPAPI**, maskowany w interfejsie i przesyłany wyłącznie w nagłówku `x-goog-api-key` przez `HTTPS / TLS 1.2+`). Sieć wykorzystywana jest wyłącznie do:
- sprawdzania i pobierania nowych wersji z tego repozytorium GitHub,
- pobierania tytułów/miniaturek z YouTube dla dodanych linków,
- opcjonalnych zapytań do AI Studio, **tylko jeśli sam podasz własny klucz Gemini API** lub uruchomisz lokalną Ollamę.

</details>

<details>
<summary><b>Używam jeszcze starej wersji (v3.6.5 lub starszej) — jak włączyć auto-update?</b></summary>

<br/>

Pobierz i uruchom raz najnowszą paczkę z **[Releases](https://github.com/Sn6000w/YT-Nexus-Hub/releases/latest)** — od tej pory aktualizacje będą działać w pełni automatycznie.

</details>

---

## Licencja

Projekt udostępniany na licencji **[MIT](LICENSE)** — możesz go swobodnie używać, modyfikować i rozwijać.
