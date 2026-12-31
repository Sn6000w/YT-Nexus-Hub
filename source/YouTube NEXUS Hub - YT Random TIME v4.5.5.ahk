#Requires AutoHotkey v2.0
;@Ahk2Exe-SetVersion 4.5.5.0
;@Ahk2Exe-SetProductVersion 4.5.5.0
;@Ahk2Exe-SetProductName YT Nexus Hub
;@Ahk2Exe-SetDescription YouTube NEXUS Hub - YT Random TIME
#SingleInstance Off
Persistent(true)
InstallKeybdHook(true, true)
A_MenuMaskKey := "vkE8"
ProcessSetPriority "High"
SetWinDelay 0
SetKeyDelay 10, 15

APP_VERSION := "4.5.5"
APP_EDITION := ""
APP_TITLE := "YT Nexus Hub v" APP_VERSION
hGdipLib := 0
hMsimgLib := 0

; ============================================================
; ODCZYT ARGUMENTÓW STARTU (/tray = autostart, /reload = przeładowanie)
; ============================================================
startWTray := false
startZReload := false
startZInstall := false
startZPickFolder := false
for arg in A_Args {
    if (arg = "/tray" || arg = "-tray")
        startWTray := true
    else if (arg = "/reload" || arg = "-reload")
        startZReload := true
    else if (arg = "/install" || arg = "-install")
        startZInstall := true
    else if (arg = "/pick-folder" || arg = "-pick-folder")
        startZPickFolder := true
}

if startZPickFolder {
    WybierzFolderAktualizacjiStandalone()
    ExitApp()
}

if A_IsCompiled && UruchomNowszySkryptJesliIstnieje() {
    ExitApp()
}

if startZReload
    Sleep 350

; ============================================================
; POJEDYNCZA INSTANCJA (AUTO-PODMIANA STARSZYCH WERSJI)
; ============================================================
if ObsluzIstniejaceInstancje() {
    ExitApp()
}

ZamknijStareSkryptyYT()
if (!A_IsCompiled && startZInstall && ZainstalujNatywnieZAhk()) {
    ExitApp()
}
if MigrujZPulituJesliTrzeba() {
    ExitApp()
}
PosprzatajSmieciPoUpdate()

; ============================================================
; KONFIGURACJA W REJESTRZE (ZERO PLIKÓW OBOK .EXE)
; ============================================================
regUstawienia := "HKCU\Software\YT_Nexus_Hub"
nazwaFolderuUpdate := "YT Nexus Updates"
folderAktualizacji := ""
updStartUwaga := ""
ZainicjalizujFolderAktualizacjiPrzyStarcie()
ostatniSprawdzonyPlik := ""
autoUpdateWToku := false
updAnimTryb := "" ; "", "check", "found", "done"
updAnimT := 0.0
updAnimPhase := 0.0
updVis := 0.0
updOczekujacyPlik := ""
updOczekujacaWersja := ""
optUpdateZrodlo := "github" ; "github" (domyślnie) lub "zip"
GITHUB_REPO := "Sn6000w/YT-Nexus-Hub" ; Stałe, fabryczne repozytorium aktualizacji (zablokowane przed zmianą)
ghAsyncReq := 0
ghAsyncGen := 0
ghAsyncStart := 0
ghAsyncFaza := "" ; "", "release", "manifest", "download"
ghAsyncRecznie := false
ghAsyncVer := ""
ghAsyncUrl := ""
ghAsyncExt := ""
ostatniCheckGitHubTick := 0

hWinIconBig := 0
hWinIconSmall := 0
if !A_IsCompiled {
    startIcoPath := ZnajdzSciezkeIkonyAplikacji()
    if (startIcoPath != "") {
        try TraySetIcon(startIcoPath)
    } else if CzyHostSkompilowany() {
        ; Zachowaj dokładnie tę samą ikonę z pliku YT_Nexus_Hub.exe również w trybie /script
        try TraySetIcon(A_AhkPath, 1)
    }
}

; Domyślny stan (po KILL lub autostarcie: tylko Y)
aktywnyY := true
aktywnyR := false
aktywnyL := false

; Konfigurowalne skróty
skrotY := "^!y"
skrotR := "^!r"
skrotL := "^!l"
skrotStealth := "^!n"

; Opcje systemu, przeglądarki, audio i motywu
optGlosnosc20 := true
optGlosnoscPoziom := 20
optFullscreen := true
optSpotify := true
optAudioTryb := "auto" ; "auto", "spotify", "media"
optAutostart := true
optChowajPoSkoku := true ; Zamykaj/chowaj okno aplikacji do tła po uruchomieniu skryptu (Y/R/L)
optHud := true
optAudioFade := true
optDzwiekiUI := true
optZapamietajStan := true ; Zapamiętaj aktywne skróty (Y/R/L) i ustawienia po restarcie PC / KILL
optPrzegladarka := "auto" ; "auto", "opera", "chrome", "edge", "brave", "firefox"
optMotyw := "aurora" ; "aurora", "emerald", "crimson", "arctic", "custom"
customAccent1 := 0xFFEC4899
customAccent2 := 0xFF22D3EE
customStyl := 2 ; 1=Subtelny, 2=Zrównoważony, 3=Żywy
customPrzezr := 0 ; 0..55% przezroczystość okna i szkła dla motywu Własny

; Multi-baza filmów i zakres losowania (% oraz pomijanie intra/outra w sekundach)
bazaLista := []
bazaIndex := 1
optTrybLosowania := "jeden" ; "jeden" lub "lista"
optZakresMin := 15
optZakresMax := 85
optPominIntro := 0
optPominOutro := 0

; 8 konfigurowalnych kafelków stron (bez otwartego pola wpisywania)
presetyStron := PobierzDomyslnePresetyStron()
aktywnyPresetIdx := 1
optCelStrona := "YouTube"
optCelTrybAkcji := "auto" ; "auto", "wideo", "f11", "max", "brak"


; Syntetyzowane w RAM subtelne dźwięki UI (ZERO plików .wav na dysku)
dzwiekiWav := Map()
dzwiekiInitIdx := 0
audioVoices := []
audioVoiceIdx := 0
fadeAktywny := false
fadeStartVol := 0.0
fadeCelVol := 0.0
fadeStartT := 0.0
fadeDur := 0.16
fadeWyciszPo := false

; Proporcje kafelków Bento (użytkownik może ręcznie przeciągać granice między kafelkami!)
splitCol := 0.655
splitYR := 0.50
splitV := [0.265, 0.125, 0.220, 0.230, 0.160] ; [Y/R, L, Strona, System, Konsola]
przeciaganySplitter := ""
splitterBrudny := false
hoveredSplitter := ""
skanStrony := {
    zrodlo: "YouTube",
    url: "https://www.youtube.com",
    kategoria: "Wideo",
    odtworzK: true,
    klawiszPlay: "k",
    fullscreen: "f",
    maksymalizuj: false,
    pauzaAudio: true,
    ustawGlosnosc: true,
    tagi: "YouTube • K + F",
    werdykt: "Wideo: Play (K) + Fullscreen (F)",
    wTrakcie: false,
    blad: false
}

bazaStatusTekst := "Gotowy • Y aktywny • Cel: YouTube"
bazaStatusKolor := 0xFF34D399
animStatusKolor := 0xFF34D399

; Niezależny stan dla skrótów Y i L
stanYT := Map(
    "Y", {
        poprzednieOkno: 0,
        celOkno: 0,
        celTrybFs: "f",
        celByloWideo: true,
        celKlawiszPlay: "k",
        zminimalizowanoAktywne: false,
        jestNaYT: false,
        wTrakcie: false,
        staraGlosnosc: -1,
        byloWyciszone: false,
        zapisanoGlosnosc: false,
        audioZatrzymane: "",
        trybPowrotu: "minimalizuj",
        startoweOknoPrzegl: 0,
        startowaKartaTytul: "",
        krokiPowrotu: 0,
        przywrocOknoNexus: false,
        bylWNexusie: false
    },
    "L", {
        poprzednieOkno: 0,
        celOkno: 0,
        celTrybFs: "f",
        celByloWideo: true,
        celKlawiszPlay: "k",
        zminimalizowanoAktywne: false,
        jestNaYT: false,
        wTrakcie: false,
        staraGlosnosc: -1,
        byloWyciszone: false,
        zapisanoGlosnosc: false,
        audioZatrzymane: "",
        trybPowrotu: "minimalizuj",
        startoweOknoPrzegl: 0,
        startowaKartaTytul: "",
        krokiPowrotu: 0,
        przywrocOknoNexus: false,
        bylWNexusie: false
    }
)

; Niezależny stan dla skrótu R
r_poprzednieOkno := 0
r_jestNaYT := false
r_wTrakcie := false
r_staraGlosnosc := -1
r_byloWyciszone := false
r_zapisanoGlosnosc := false
r_audioZatrzymane := ""
r_trybPowrotu := "minimalizuj"
r_startoweOknoPrzegl := 0
r_ostatniaSekunda := -1
r_ostatniFilmId := ""
r_ostatniSkokStr := "—"
r_przywrocOknoNexus := false
r_bylWNexusie := false

; Asynchroniczne zapytania sieciowe
infoAsyncReq := 0
infoAsyncGen := 0
infoAsyncStart := 0
infoAsyncVid := ""
infoAsyncCb := 0

thumbAsyncReq := 0
thumbAsyncGen := 0
thumbAsyncStart := 0
thumbAsyncVid := ""

siteAsyncReq := 0
siteAsyncGen := 0
siteAsyncStart := 0
siteAsyncCel := ""
siteAsyncUrl := ""
siteAsyncPendGen := 0
siteAsyncPendCel := ""
siteAsyncPendUrl := ""

; Stan kontrolek GUI i nagrywania skrótu
nagrywanieSkrotu := ""
aktivnyHook := 0
przeciaganieSuwaka := false
przeciaganyZakres := "" ; "", "min", "max"
zakresPrzedPrzeciaganiem := ""
ignorujZmianePola := false

; HUD Toast GDI+ (zamiast systemowego ToolTip)
hudGui := 0
hudTekst := ""
hudKolor := 0xFF34D399
hudAlpha := 0.0
hudSlide := 1.0
hudSlideVel := 0.0
hudLastTime := 0.0
hudFaza := "idle" ; "idle", "in", "hold", "out"
hudHoldDo := 0.0
hudMemDC := 0, hudMemBM := 0, hudOldBM := 0, pHudG := 0, hudBufW := 0, hudBufH := 0
pHudPath := 0, pHudBrush := 0, pHudPen := 0

; Wbudowana konsola zdarzeń (KEY / ACT / OK / WARN / ERR)
logLista := []
logMax := 80
logScroll := 0
animLogScroll := 0.0

; Precyzyjny zegar 1ms (winmm) + delta-time dla płynności jak w macOS
szybkiTimerAktywny := false
qpcFreq := 0.0
DllCall("QueryPerformanceFrequency", "int64*", &qpcFreqInt := 0)
qpcFreq := (qpcFreqInt > 0) ? (qpcFreqInt + 0.0) : 1000.0

; Nazwy pozycji w menu zasobnika
menuY := "Szybki skok (Y)"
menuR := "Losowy moment YT (R)"
menuL := "Blokada 1-klik (L)"
menuAuto := "Autostart z Windows"
menuZapamietaj := "Zapamiętaj stan (Y/R/L) przy starcie"
menuChowajSkok := "Chowaj okno po skrócie (Y/R/L)"
menuHud := "Powiadomienia HUD (róg ekranu)"
menuDzwieki := "Efekty dźwiękowe UI"
menuUpdSrc := "Aktualizacje z GitHub (domyślne)"

oknoZmaksymalizowane := false
winBazX := 0
winBazY := 0
winMaPozycje := false
optGeminiApiKey := ""
optGeminiModel := "gemini-3.5-flash-lite" ; "gemini-3.5-flash-lite" lub "gemini-3.8-flash"

WczytajUstawienia()

if (!optZapamietajStan && !startZReload) {
    aktywnyY := true
    aktywnyR := false
    aktywnyL := false
}

if startZInstall {
    NaprawSkrotyAplikacji()
    PosprzatajSmieciPoUpdate()
}
SynchronizujAutostart()
A_IconHidden := false

; ============================================================
; REJESTRACJA SKRÓTÓW Z HOOKIEM "$"
; ============================================================
try Hotkey(BudujWzorzecHotkey(skrotStealth), (*) => PrzelaczWidocznoscOkna(), "On")
ZarejestrujSkrotY(skrotY, aktywnyY)
ZarejestrujSkrotR(skrotR, aktywnyR)
ZarejestrujSkrotL(skrotL, aktywnyL)

; ============================================================
; MENU ZASOBNIKA SYSTEMOWEGO (TRAY)
; ============================================================
A_TrayMenu.Delete()
A_TrayMenu.Add("Otwórz YT Nexus v" APP_VERSION, (*) => PokazOknoPlynnie())
A_TrayMenu.Add()
A_TrayMenu.Add(menuY, (*) => PrzelaczSkrypt("Y"))
A_TrayMenu.Add(menuR, (*) => PrzelaczSkrypt("R"))
A_TrayMenu.Add(menuL, (*) => PrzelaczSkrypt("L"))
A_TrayMenu.Add(menuAuto, (*) => PrzelaczOpcje("autostart"))
A_TrayMenu.Add(menuZapamietaj, (*) => PrzelaczOpcje("zapamietaj"))
A_TrayMenu.Add(menuChowajSkok, (*) => PrzelaczOpcje("chowajSkok"))
A_TrayMenu.Add(menuHud, (*) => PrzelaczOpcje("hud"))
A_TrayMenu.Add(menuDzwieki, (*) => PrzelaczOpcje("dzwieki"))
A_TrayMenu.Add()
A_TrayMenu.Add("✦ YT Nexus AI Studio (W aplikacji)...", (*) => OtworzOknoAI())
A_TrayMenu.Add("Kreator własnego motywu...", (*) => OtworzKreatorMotywu())
A_TrayMenu.Add("Resetuj układ kafelków", (*) => ResetujUkladKafelkow())
A_TrayMenu.Add()
A_TrayMenu.Add("Dodaj link YT ze schowka", (*) => DodajZeSchowka(true))
A_TrayMenu.Add("Sprawdź aktualizacje", (*) => SprawdzAktualizacje(true))
A_TrayMenu.Add(menuUpdSrc, (*) => PrzelaczZrodloAktualizacji())
A_TrayMenu.Add("Otwórz wydania na GitHub", (*) => OtworzWydaniaGitHub())
A_TrayMenu.Add("Zmień folder aktualizacji (ZIP)", (*) => WybierzFolderAktualizacjiGUI())
A_TrayMenu.Add("Napraw skróty (Pulpit / Menu Start)", (*) => NaprawSkrotyAplikacji())
A_TrayMenu.Add()
A_TrayMenu.Add("Przeładuj", (*) => PrzeladujAplikacje())
A_TrayMenu.Add("Odinstaluj całkowicie...", (*) => OdinstalujAplikacjeZGUI())
A_TrayMenu.Add("KILL — Zamknij całkowicie", (*) => ZabijProcesNatychmiast())
A_TrayMenu.Default := "Otwórz YT Nexus v" APP_VERSION
A_TrayMenu.ClickCount := 1

; ============================================================
; SILNIK GRAFICZNY GDI+ (KOMPAKTOWY BENTO UI + 4 MOTYWY + 60 FPS)
; ============================================================
logW := 920
logH := 844
scale := A_ScreenDPI / 96.0
MonitorGetWorkArea(MonitorGetPrimary(), &monL0, &monT0, &monR0, &monB0)
stdW := Min(Round(logW * scale), Round((monR0 - monL0) * 0.94))
stdH := Min(Round(logH * scale), Round((monB0 - monT0) * 0.92))
physW := stdW
physH := stdH
bufCapW := 0
bufCapH := 0
oknoWarstwaAktywna := false
uiScale := scale
uiOffX := 0.0
uiOffY := 0.0
uiW := logW + 0.0
uiH := logH + 0.0
ui := 0
ostatniEditFontPt := 9.5

; Stan wbudowanego szklanego Kreatora Motywu GDI+
modalTryb := "" ; "", "motyw", "ai", "aiKey"
modalZamykanie := false
modalAnim := 0.0
modalHoverId := ""
modalHoverAnim := Map()
modalHitboxes := []
modalCardRect := { x: 0, y: 0, w: 0, h: 0 }
modalSwatches := [
    0xFFA855F7, 0xFFEC4899, 0xFFF43F5E, 0xFFF97316, 0xFFF59E0B, 0xFF10B981,
    0xFF14B8A6, 0xFF06B6D4, 0xFF38BDF8, 0xFF3B82F6, 0xFF6366F1, 0xFFE2E8F0
]
modalDuety := [
    { nazwa: "Neon",     c1: 0xFFEC4899, c2: 0xFF22D3EE },
    { nazwa: "Sunset",   c1: 0xFFF97316, c2: 0xFFEC4899 },
    { nazwa: "Cyber",    c1: 0xFFA855F7, c2: 0xFF10B981 },
    { nazwa: "Gold",     c1: 0xFFF59E0B, c2: 0xFFEF4444 },
    { nazwa: "Ocean",    c1: 0xFF0EA5E9, c2: 0xFF6366F1 },
    { nazwa: "Sakura",   c1: 0xFFF472B6, c2: 0xFF818CF8 },
    { nazwa: "Amethyst", c1: 0xFF9333EA, c2: 0xFF38BDF8 },
    { nazwa: "Mint",     c1: 0xFF10B981, c2: 0xFF38BDF8 },
    { nazwa: "Magma",    c1: 0xFFF43F5E, c2: 0xFFF59E0B },
    { nazwa: "Frost",    c1: 0xFF60A5FA, c2: 0xFFC084FC }
]
modC1 := customAccent1
modC2 := customAccent2
modAnimC1 := customAccent1
modAnimC2 := customAccent2
modStyl := customStyl
modPrzezr := customPrzezr
modAnimPrzezr := customPrzezr + 0.0
przeciaganyModPrzezr := false
modPrzezrTrack := { x: 0.0, w: 200.0 }
modOrigMotyw := optMotyw
modOrigC1 := customAccent1
modOrigC2 := customAccent2
modOrigStyl := customStyl
modOrigPrzezr := customPrzezr

; Wbudowany asystent YT Nexus AI — Neural Studio STRICTE w aplikacji (0 osobnych okien!)
aiPoleWejscie := 0
aiPoleWynik := 0
aiPoleKlucz := 0
aiKluczStatus := ""
ostatniAiFontPt := 9.5
przeciaganyAiScroll := "" ; "", "in", "out"
aiTryb := "chat" ; "chat", "diag", "report"
aiReportTyp := "bug" ; "bug", "idea", "question"
aiReportLogs := false ; Jawna zgoda użytkownika (domyślnie wyłączone, 0 zbierania IP)
aiCopyFlash := 0.0
aiGenFlash := 0.0
aiStatusInfo := "Asystent gotowy — zapytaj, zdiagnozuj problem lub zgłoś błąd / pomysł"
aiAnalizaInfo := "Tryb pomocniczy — zero zbierania danych w tle"
aiZdrowieInfo := "System: OK"
aiZdrowieOk := true
aiPromptStats := ""
aiApiReq := 0
aiApiGen := 0
aiApiStart := 0
aiApiWToku := false
aiApiPhase := 0.0
aiApiOstatniPrompt := ""
aiApiTryb := "chat"
aiApiModelAkt := ""
aiApiFallbackUsed := false
aiCzatLog := ""
aiHistoria := [] ; Historia wieloturowej rozmowy z AI

gdipToken := 0
gdipLoaded := false
memDC := 0, memBM := 0, memOldBM := 0, pG := 0
bgDC := 0, bgBM := 0, bgOldBM := 0, pBgG := 0
bgPrevDC := 0, bgPrevBM := 0, bgPrevOldBM := 0
pSharedBrush := 0, pSharedPen := 0, pSharedPath := 0
gRcBuf := Buffer(16, 0), gPt1Buf := Buffer(8, 0), gPt2Buf := Buffer(8, 0)
pCardRightPath := 0
pThumbPath := 0
pConsoleClipPath := 0
pThumbBmp := 0
thumbLoadedId := ""
cursorSprite := 0
animSplAlpha := 0.0, animSplId := ""
bokehMotes := [
    { bx: 0.09, by: 0.18, r: 2.0, sp: 0.018, ph: 0.4, ci: 1 },
    { bx: 0.24, by: 0.74, r: 2.4, sp: 0.014, ph: 1.7, ci: 2 },
    { bx: 0.41, by: 0.32, r: 1.8, sp: 0.020, ph: 2.9, ci: 3 },
    { bx: 0.57, by: 0.84, r: 2.2, sp: 0.016, ph: 4.1, ci: 1 },
    { bx: 0.72, by: 0.22, r: 2.0, sp: 0.021, ph: 5.2, ci: 2 },
    { bx: 0.86, by: 0.64, r: 2.5, sp: 0.013, ph: 0.9, ci: 3 },
    { bx: 0.16, by: 0.48, r: 1.9, sp: 0.019, ph: 3.5, ci: 2 },
    { bx: 0.92, by: 0.34, r: 2.1, sp: 0.015, ph: 2.1, ci: 1 }
]

; Szybkie wskaźniki funkcji natywnych (zero lookupów stringowych w pętli RenderUI!)
fnFillPath := 0, fnDrawPath := 0, fnResetPath := 0, fnAddPathArc := 0, fnClosePathFigure := 0
fnSetSolidFillColor := 0, fnSetPenColor := 0, fnSetPenWidth := 0, fnDrawString := 0
fnFillEllipse := 0, fnDrawEllipse := 0, fnDrawImageRect := 0, fnDrawLine := 0, fnDrawBezier := 0
fnGraphicsClear := 0, fnCreateLineBrush := 0, fnDeleteBrush := 0, fnSetClipPath := 0, fnResetClip := 0
fnResetWorldTransform := 0, fnScaleWorldTransform := 0
fnBitBlt := 0, fnAlphaBlend := 0, fnFillRect := 0, fnGetDC := 0, fnReleaseDC := 0
renderWToku := false
zapisanoPrzyWyjsciu := false
ostatniInterwalAnim := 0
czcionki := Map()
formaty := Map()

oknoOtwarte := false
oknoZminimalizowane := false
oknoPrzeciagane := false
winAnimTryb := "idle" ; "idle", "open", "close", "minimize", "restore"
winAnimT := 1.0
lastWinY := -99999
lastWinAlpha := -1
animLastTime := 0.0

animVol := optGlosnoscPoziom + 0.0
volSnapLocked := 0
volSnapPulse := 0.0
volPrzedSuwakiem := optGlosnoscPoziom
wavePhase := 0.0
auroraPhase := 0.0
uiReveal := 1.0
hoveredId := ""
myszSledzona := false
mouseLX := -999.0
mouseLY := -999.0
smoothMouseX := -999.0
smoothMouseY := -999.0
cursorGlowAlpha := 0.0

; Animacja kliknięcia (ripple) i płynnego przejścia motywu
clickX := 0.0
clickY := 0.0
clickPulse := 0.0
statusAnim := 1.0
ostatniStatusTekst := ""
verdictAnim := 1.0
ostatniWerdyktTekst := ""
scanVis := 0.0
scanPhase := 0.0
scanColMix := 0.0
scanDoneFlash := 0.0
logEntryAnim := 1.0
thumbAnim := 1.0
themeMix := 1.0
palStart := 0
palCel := 0
animZakresMin := optZakresMin + 0.0
animZakresMax := optZakresMax + 0.0
animPreset := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
animPreset[Clamp(aktywnyPresetIdx, 1, 8)] := 1.0

; Prędkości sprężyn macOS dla przełączników (tactile spring physics)
velTgl := Map(
    "Y", 0.0, "R", 0.0, "L", 0.0,
    "glosnosc", 0.0,
    "fullscreen", 0.0, "zapamietaj", 0.0, "spotify", 0.0,
    "autostart", 0.0, "chowajSkok", 0.0, "hud", 0.0,
    "fade", 0.0, "dzwieki", 0.0
)

animTgl := Map(
    "Y", aktywnyY ? 1.0 : 0.0,
    "R", aktywnyR ? 1.0 : 0.0,
    "L", aktywnyL ? 1.0 : 0.0,
    "glosnosc", optGlosnosc20 ? 1.0 : 0.0,
    "fullscreen", optFullscreen ? 1.0 : 0.0,
    "zapamietaj", optZapamietajStan ? 1.0 : 0.0,
    "spotify", optSpotify ? 1.0 : 0.0,
    "autostart", optAutostart ? 1.0 : 0.0,
    "chowajSkok", optChowajPoSkoku ? 1.0 : 0.0,
    "hud", optHud ? 1.0 : 0.0,
    "fade", optAudioFade ? 1.0 : 0.0,
    "dzwieki", optDzwiekiUI ? 1.0 : 0.0
)

animHover := Map(
    "btnVersion", 0.0, "btnMotyw", 0.0, "btnMotywEdit", 0.0,
    "navY", 0.0, "navR", 0.0, "navL", 0.0, "navAuto", 0.0,
    "btnMin", 0.0, "btnMax", 0.0, "btnCloseBg", 0.0, "btnKill", 0.0, "btnUpdateSrc", 0.0, "btnUpdateDir", 0.0, "btnUpdate", 0.0,
    "keyY", 0.0, "cardY", 0.0,
    "keyR", 0.0, "cardR", 0.0,
    "keyL", 0.0, "cardL", 0.0,
    "rngMinDec", 0.0, "rngMinInc", 0.0, "rngMaxDec", 0.0, "rngMaxInc", 0.0,
    "introDec", 0.0, "introInc", 0.0, "outroDec", 0.0, "outroInc", 0.0, "rngSlider", 0.0,
    "btnBrowser", 0.0, "btnSiteMode", 0.0,
    "sitePre1", 0.0, "sitePre2", 0.0, "sitePre3", 0.0, "sitePre4", 0.0,
    "sitePre5", 0.0, "sitePre6", 0.0, "sitePre7", 0.0, "sitePre8", 0.0,
    "btnSiteScan", 0.0,
    "btnTrybBazy", 0.0, "btnClear", 0.0, "btnPaste", 0.0, "btnDel", 0.0, "btnPrev", 0.0, "btnNext", 0.0,
    "optGlosnosc", 0.0, "volSlider", 0.0,
    "optFullscreen", 0.0, "optZapamietaj", 0.0, "optSpotify", 0.0, "btnAudioMode", 0.0,
    "optAutostart", 0.0, "optChowajSkok", 0.0, "optHud", 0.0,
    "optFade", 0.0, "optDzwieki", 0.0,
    "btnLogAi", 0.0, "btnLogCopy", 0.0, "btnLogClear", 0.0
)

; Interaktywne obszary — budowane dynamicznie przez ObliczUkladUI() przy każdym rozmiarze okna
hitboxes := []

okno := Gui("-Caption +Border +MaximizeBox +MinimizeBox -DPIScale +0x02000000", APP_TITLE)
ZastosujIkoneOkna(okno.Hwnd)
lastWinAlpha := 255
okno.BackColor := "060713"
try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", okno.Hwnd, "int", 33, "int*", 2, "int", 4)

okno.SetFont("s9.5 Norm", "Segoe UI")
poleLink := okno.Add("Edit", Format("x{} y{} w{} h{} -E0x200 Background0B112B cF1F5F9",
    Round(626 * scale), Round(152 * scale), Round(220 * scale), Round(21 * scale)), PobierzAktywnyLink())
poleLink.OnEvent("Change", OnZmianaPolaLinku)
poleLink.OnEvent("Focus", (*) => (nagrywanieSkrotu != "" ? AnulujNagrywanieSkrotu() : 0))

okno.SetFont("s9.5 Norm", "Segoe UI")
aiPoleWejscie := okno.Add("Edit", "x0 y0 w100 h40 Hidden -E0x200 +Multi +WantReturn -VScroll -HScroll +0x0040 Background0B112B cF8FAFC", "")
aiPoleWejscie.OnEvent("Focus", (*) => (nagrywanieSkrotu != "" ? AnulujNagrywanieSkrotu() : 0))
aiPoleWejscie.OnEvent("Change", OnZmianaPolaAiReport)

okno.SetFont("s9.0 Norm", "Consolas")
aiPoleWynik := okno.Add("Edit", "x0 y0 w100 h100 Hidden -E0x200 +Multi +ReadOnly -VScroll -HScroll +0x0040 Background060716 cE2E8F0", "")

okno.SetFont("s9.5 Norm", "Consolas")
aiPoleKlucz := okno.Add("Edit", "x0 y0 w100 h22 Hidden -E0x200 +Password Background0B112B cF8FAFC", "")
aiPoleKlucz.OnEvent("Focus", (*) => (nagrywanieSkrotu != "" ? AnulujNagrywanieSkrotu() : 0))




okno.OnEvent("Close", (*) => SchowajDoTla(false))

InicjalizujGrafike()
if optDzwiekiUI
    SetTimer(InicjalizujDzwiekiUIKrok, 20)
DopasujKontrolkiEdit()
ZastosujMotyw()
ZastosujAnalizeStrony(optCelStrona)
OdswiezMenuTray()
OdswiezStatusBazy()
ostatniStatusTekst := bazaStatusTekst
statusAnim := 1.0
if (updStartUwaga != "")
    LogujZdarzenie("WARN", updStartUwaga)
SetTimer(() => PosprzatajStarePaczkiUpdate(true), -1200)
SetTimer(() => SprawdzAktualizacje(false), -4500)
SetTimer(SprawdzAktualizacje, 30000)

OnMessage(0x0709, OnWM_WakeUp)
OnMessage(0x070A, OnWM_ReplaceSelf)
OnMessage(0x0024, OnWM_GetMinMaxInfo)
OnMessage(0x0100, OnWM_KeyDown)
OnMessage(0x0102, OnWM_Char)
OnMessage(0x000F, OnWM_Paint)
OnMessage(0x0014, OnWM_EraseBkgnd)
OnMessage(0x0003, OnWM_Move)
OnMessage(0x0005, OnWM_Size)
OnMessage(0x0231, OnWM_EnterSizeMove)
OnMessage(0x0232, OnWM_ExitSizeMove)
OnMessage(0x0200, OnWM_MouseMove)
OnMessage(0x02A3, OnWM_MouseLeave)
OnMessage(0x0201, OnWM_LButtonDown)
OnMessage(0x0203, OnWM_LButtonDown) ; Podwójny klik traktowany jak natychmiastowy klik (zero czekania!)
OnMessage(0x0202, OnWM_LButtonUp)
OnMessage(0x0204, OnWM_RButtonDown)
OnMessage(0x0215, OnWM_CaptureChanged)
OnMessage(0x020A, OnWM_MouseWheel)
OnMessage(0x0020, OnWM_SetCursor)
OnExit(PosprzatajGrafike)

LogujZdarzenie("OK", "Uruchomiono YT Nexus v" APP_VERSION " • Cel: " optCelStrona)

if !startWTray
    PokazOknoPlynnie()

if (bazaLista.Length > 0)
    SetTimer(() => SynchronizujAktywnyFilmW_Tle(), -300)

SetTimer(() => SkanujWlasciwosciStronyAsync(optCelStrona), -450)

; ============================================================
; MOTYWY KOLORYSTYCZNE UI (AURORA / EMERALD / CRIMSON / ARCTIC)
; ============================================================
PobierzDoceloweAlfaOkna() {
    global optMotyw, customPrzezr
    if (optMotyw != "custom" || customPrzezr <= 0)
        return 255
    return Clamp(Round(255.0 * (100.0 - Clamp(customPrzezr, 0, 55)) / 100.0), 110, 255)
}

PobierzPaleteMotywu() {
    global optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    switch optMotyw {
        case "emerald":
            return {
                nazwa: "Emerald",
                bg1: 0xFF030B0A, bg2: 0xFF071F1D,
                dwmBorder: 0x0081B910,
                orb1: 0x9C10B981, orb2: 0x8A06B6D4, orb3: 0x7C14B8A6, orb4: 0x6E34D399,
                accent1: 0xFF10B981, accent2: 0xFF22D3EE, accent3: 0xFF6EE7B7,
                y1a: 0xD210B981, y1b: 0xD214B8A6, y2a: 0x9E043B2E, y2b: 0x9E074A45, yAccent: 0xFF34D399,
                r1a: 0xD20EA5E9, r1b: 0xD206B6D4, r2a: 0x9E072D4A, r2b: 0x9E0A3D52, rAccent: 0xFF38BDF8,
                l1a: 0xD214B8A6, l1b: 0xD222C55E, l2a: 0x9E063532, l2b: 0x9E084028, lAccent: 0xFF2DD4BF,
                autoAccent: 0xFF34D399,
                cardBg: 0xA8051415, cardBorder: 0x5E34D399, glassBg: 0x72061A1C, trackBg: 0x6C0C2C2E, inputBg: 0xFF071A1C,
                toggleOn: 0xFF10B981, wave1: 0x6210B981, wave2: 0x6206B6D4, waveCore: 0xB06EE7B7
            }
        case "crimson":
            return {
                nazwa: "Crimson",
                bg1: 0xFF0E040A, bg2: 0xFF220816,
                dwmBorder: 0x005E3FF4,
                orb1: 0x9CF43F5E, orb2: 0x8AFB923C, orb3: 0x7CC026D3, orb4: 0x6EEC4899,
                accent1: 0xFFF43F5E, accent2: 0xFFFB923C, accent3: 0xFFFDA4AF,
                y1a: 0xD2F43F5E, y1b: 0xD2E11D48, y2a: 0x9E4D0A22, y2b: 0x9E610F2E, yAccent: 0xFFFB7185,
                r1a: 0xD2F97316, r1b: 0xD2FB923C, r2a: 0x9E501A08, r2b: 0x9E61230D, rAccent: 0xFFFB923C,
                l1a: 0xD2C026D3, l1b: 0xD2EC4899, l2a: 0x9E410A38, l2b: 0x9E540D3E, lAccent: 0xFFF472B6,
                autoAccent: 0xFFFB923C,
                cardBg: 0xA8180712, cardBorder: 0x60FB7185, glassBg: 0x72200A18, trackBg: 0x6C381326, inputBg: 0xFF1E0A16,
                toggleOn: 0xFFF43F5E, wave1: 0x62F43F5E, wave2: 0x62FB923C, waveCore: 0xB0FDA4AF
            }
        case "arctic":
            return {
                nazwa: "Arctic",
                bg1: 0xFF040915, bg2: 0xFF0C1D3A,
                dwmBorder: 0x00F8BD38,
                orb1: 0x9C0284C7, orb2: 0x8A38BDF8, orb3: 0x7C6366F1, orb4: 0x6E06B6D4,
                accent1: 0xFF38BDF8, accent2: 0xFF818CF8, accent3: 0xFFBAE6FD,
                y1a: 0xD23B82F6, y1b: 0xD22563EB, y2a: 0x9E0D2459, y2b: 0x9E142F6E, yAccent: 0xFF60A5FA,
                r1a: 0xD206B6D4, r1b: 0xD20EA5E9, r2a: 0x9E08314D, r2b: 0x9E0C425E, rAccent: 0xFF38BDF8,
                l1a: 0xD26366F1, l1b: 0xD2818CF8, l2a: 0x9E1C1957, l2b: 0x9E26236E, lAccent: 0xFFA5B4FC,
                autoAccent: 0xFF38BDF8,
                cardBg: 0xA8071228, cardBorder: 0x5E7DD3FC, glassBg: 0x720A1834, trackBg: 0x6C162C54, inputBg: 0xFF0A1730,
                toggleOn: 0xFF38BDF8, wave1: 0x6238BDF8, wave2: 0x62818CF8, waveCore: 0xB0BAE6FD
            }
        case "custom":
            return ZbudujPaleteWlasna(customAccent1, customAccent2, customStyl, customPrzezr)
        default:
            return {
                nazwa: "Aurora",
                bg1: 0xFF060716, bg2: 0xFF120D33,
                dwmBorder: 0x00E096F8,
                orb1: 0xA28B5CF6, orb2: 0x8E06B6D4, orb3: 0x86D946EF, orb4: 0x7238BDF8,
                accent1: 0xFFA855F7, accent2: 0xFF38BDF8, accent3: 0xFFE9D5FF,
                y1a: 0xD68B5CF6, y1b: 0xD66366F1, y2a: 0x9E2E1478, y2b: 0x9E1E1B5E, yAccent: 0xFFC4B5FD,
                r1a: 0xD40EA5E9, r1b: 0xD42563EB, r2a: 0x9E0B2D59, r2b: 0x9E0F3B68, rAccent: 0xFF38BDF8,
                l1a: 0xD4C026D3, l1b: 0xD4EC4899, l2a: 0x9E4A1063, l2b: 0x9E590E4D, lAccent: 0xFFF472B6,
                autoAccent: 0xFF34D399,
                cardBg: 0xA80A0E28, cardBorder: 0x5EA5B4FC, glassBg: 0x720C1232, trackBg: 0x6C1F1A48, inputBg: 0xFF0B112B,
                toggleOn: 0xFFA855F7, wave1: 0x648B5CF6, wave2: 0x6438BDF8, waveCore: 0xB2E9D5FF
            }
    }
}

MieszajPalety(p1, p2, t) {
    if (!IsObject(p1) || t >= 0.999)
        return p2
    if (t <= 0.001)
        return p1
    return {
        nazwa: p2.nazwa,
        bg1: MieszajKolor(p1.bg1, p2.bg1, t),
        bg2: MieszajKolor(p1.bg2, p2.bg2, t),
        dwmBorder: p2.dwmBorder,
        orb1: p2.orb1, orb2: p2.orb2, orb3: p2.orb3, orb4: p2.orb4,
        accent1: MieszajKolor(p1.accent1, p2.accent1, t),
        accent2: MieszajKolor(p1.accent2, p2.accent2, t),
        accent3: MieszajKolor(p1.accent3, p2.accent3, t),
        y1a: MieszajKolor(p1.y1a, p2.y1a, t),
        y1b: MieszajKolor(p1.y1b, p2.y1b, t),
        y2a: MieszajKolor(p1.y2a, p2.y2a, t),
        y2b: MieszajKolor(p1.y2b, p2.y2b, t),
        yAccent: MieszajKolor(p1.yAccent, p2.yAccent, t),
        r1a: MieszajKolor(p1.r1a, p2.r1a, t),
        r1b: MieszajKolor(p1.r1b, p2.r1b, t),
        r2a: MieszajKolor(p1.r2a, p2.r2a, t),
        r2b: MieszajKolor(p1.r2b, p2.r2b, t),
        rAccent: MieszajKolor(p1.rAccent, p2.rAccent, t),
        l1a: MieszajKolor(p1.l1a, p2.l1a, t),
        l1b: MieszajKolor(p1.l1b, p2.l1b, t),
        l2a: MieszajKolor(p1.l2a, p2.l2a, t),
        l2b: MieszajKolor(p1.l2b, p2.l2b, t),
        lAccent: MieszajKolor(p1.lAccent, p2.lAccent, t),
        autoAccent: MieszajKolor(p1.autoAccent, p2.autoAccent, t),
        cardBg: MieszajKolor(p1.cardBg, p2.cardBg, t),
        cardBorder: MieszajKolor(p1.cardBorder, p2.cardBorder, t),
        glassBg: MieszajKolor(p1.glassBg, p2.glassBg, t),
        trackBg: MieszajKolor(p1.trackBg, p2.trackBg, t),
        inputBg: MieszajKolor(p1.inputBg, p2.inputBg, t),
        toggleOn: MieszajKolor(p1.toggleOn, p2.toggleOn, t),
        wave1: MieszajKolor(p1.wave1, p2.wave1, t),
        wave2: MieszajKolor(p1.wave2, p2.wave2, t),
        waveCore: MieszajKolor(p1.waveCore, p2.waveCore, t)
    }
}

PobierzAktywnaPalete() {
    global palStart, palCel, themeMix
    if !IsObject(palCel)
        palCel := PobierzPaleteMotywu()
    if (!IsObject(palStart) || themeMix >= 0.999)
        return palCel
    eased := 1.0 - (1.0 - themeMix) ** 3
    return MieszajPalety(palStart, palCel, eased)
}

ZwolnijSpriteyPoswiaty() {
    global cursorSprite
    if cursorSprite {
        try DllCall("gdiplus\GdipDisposeImage", "ptr", cursorSprite)
        cursorSprite := 0
    }
}

ZastosujMotyw(plynnie := false) {
    global okno, poleLink, aiPoleWejscie, aiPoleWynik, aiPoleKlucz, oknoOtwarte, oknoZminimalizowane, modalTryb
    global cursorSprite
    global palStart, palCel, themeMix, bgDC, bgPrevDC, physW, physH, fnBitBlt, fnAlphaBlend
    nowaPal := PobierzPaleteMotywu()

    if (plynnie && bgDC && bgPrevDC && physW > 0 && physH > 0) {
        if (themeMix < 0.99 && fnAlphaBlend) {
            eOld := 1.0 - (1.0 - themeMix) ** 3
            aOld := Clamp(Round(eOld * 255), 0, 255)
            DllCall(fnAlphaBlend, "ptr", bgPrevDC, "int", 0, "int", 0, "int", physW, "int", physH,
                "ptr", bgDC, "int", 0, "int", 0, "int", physW, "int", physH, "uint", (aOld << 16))
        } else if fnBitBlt {
            DllCall(fnBitBlt, "ptr", bgPrevDC, "int", 0, "int", 0, "int", physW, "int", physH,
                "ptr", bgDC, "int", 0, "int", 0, "uint", 0x00CC0020)
        }
    }

    if (plynnie && IsObject(palCel)) {
        palStart := PobierzAktywnaPalete()
        palCel := nowaPal
        themeMix := 0.0
    } else {
        palStart := nowaPal
        palCel := nowaPal
        themeMix := 1.0
    }

    try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", okno.Hwnd, "int", 34, "int*", nowaPal.dwmBorder, "int", 4)
    try poleLink.Opt("+Background" ArgbNaHex6(nowaPal.inputBg))
    if aiPoleWejscie
        try aiPoleWejscie.Opt("+Background" ArgbNaHex6(nowaPal.inputBg))
    if aiPoleWynik
        try aiPoleWynik.Opt("+Background" ArgbNaHex6(nowaPal.bg1))
    if aiPoleKlucz
        try aiPoleKlucz.Opt("+Background" ArgbNaHex6(nowaPal.inputBg))
    if (oknoOtwarte && !oknoZminimalizowane) {
        if (modalTryb = "") {
            try DllCall("RedrawWindow", "ptr", poleLink.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
        } else if (modalTryb = "ai") {
            if aiPoleWejscie
                try DllCall("RedrawWindow", "ptr", aiPoleWejscie.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
            if aiPoleWynik
                try DllCall("RedrawWindow", "ptr", aiPoleWynik.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
        } else if (modalTryb = "aiKey") {
            if aiPoleKlucz
                try DllCall("RedrawWindow", "ptr", aiPoleKlucz.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
        }
    }

    ZwolnijSpriteyPoswiaty()
    cursorSprite := UtworzSpritePoswiaty(64, (0x26 << 24) | (nowaPal.accent3 & 0xFFFFFF))

    global winAnimTryb
    OdswiezStatusBazy()
    ZbudujStatyczneTlo()
    if (!plynnie && bgDC && bgPrevDC && fnBitBlt && physW > 0 && physH > 0) {
        DllCall(fnBitBlt, "ptr", bgPrevDC, "int", 0, "int", 0, "int", physW, "int", physH,
            "ptr", bgDC, "int", 0, "int", 0, "uint", 0x00CC0020)
    }
    if (!oknoOtwarte || oknoZminimalizowane)
        return
    if (winAnimTryb = "idle")
        UstawAlfaOknaSzybko(okno.Hwnd, PobierzDoceloweAlfaOkna())
    RenderUI()
}

ArgbNaBgr(argb) {
    r := (argb >> 16) & 0xFF
    g := (argb >> 8) & 0xFF
    b := argb & 0xFF
    return (b << 16) | (g << 8) | r
}

ArgbNaHex6(argb) {
    return Format("{:06X}", argb & 0xFFFFFF)
}

HslNaArgb(h, s, l) {
    h := Mod(h, 360.0)
    if (h < 0)
        h += 360.0
    c := (1.0 - Abs(2.0 * l - 1.0)) * s
    x := c * (1.0 - Abs(Mod(h / 60.0, 2.0) - 1.0))
    m := l - c * 0.5
    r := 0.0, g := 0.0, b := 0.0
    if (h < 60) {
        r := c, g := x
    } else if (h < 120) {
        r := x, g := c
    } else if (h < 180) {
        g := c, b := x
    } else if (h < 240) {
        g := x, b := c
    } else if (h < 300) {
        r := x, b := c
    } else {
        r := c, b := x
    }
    ri := Clamp(Round((r + m) * 255), 0, 255)
    gi := Clamp(Round((g + m) * 255), 0, 255)
    bi := Clamp(Round((b + m) * 255), 0, 255)
    return 0xFF000000 | (ri << 16) | (gi << 8) | bi
}

LosujHarmonijnyDuet() {
    h1 := Random(0, 359)
    przes := [38, 52, 68, 125, 155, 205]
    h2 := Mod(h1 + przes[Random(1, przes.Length)], 360)
    return { c1: HslNaArgb(h1, 0.84, 0.60), c2: HslNaArgb(h2, 0.86, 0.56) }
}

ZbudujPaleteWlasna(c1, c2, styl := 2, przezr := 0) {
    a1 := 0xFF000000 | (c1 & 0xFFFFFF)
    a2 := 0xFF000000 | (c2 & 0xFFFFFF)
    a3 := MieszajKolor(a1, 0xFFFFFFFF, 0.44)
    mid := MieszajKolor(a1, a2, 0.52)
    triad := MieszajKolor(mid, 0xFFFFFFFF, 0.14)

    pFrac := Clamp(przezr / 55.0, 0.0, 1.0)
    bgTint1 := (styl = 1) ? 0.05 : ((styl = 3) ? 0.13 : 0.08)
    bgTint2 := (styl = 1) ? 0.09 : ((styl = 3) ? 0.21 : 0.14)
    cardTop := (styl = 1) ? 0.44 : ((styl = 3) ? 0.12 : 0.26)
    cardBot := (styl = 1) ? 0.78 : ((styl = 3) ? 0.52 : 0.66)
    orbA1   := (styl = 1) ? 0x58 : ((styl = 3) ? 0xA2 : 0x82)
    orbA2   := (styl = 1) ? 0x4C : ((styl = 3) ? 0x90 : 0x72)

    bg1 := MieszajKolor(0xFF050714, a1, bgTint1)
    bg2 := MieszajKolor(0xFF0B1026, a2, bgTint2)
    cBgA := Round(0xA8 - 38 * pFrac)
    gBgA := Round(0x72 - 26 * pFrac)
    cardBg := (cBgA << 24) | (MieszajKolor(0xFF070B1E, a1, bgTint1 + 0.03) & 0xFFFFFF)
    glassBg := (gBgA << 24) | (MieszajKolor(0xFF090F26, a2, bgTint1 + 0.04) & 0xFFFFFF)
    trackBg := (0x6C << 24) | (MieszajKolor(0xFF151C36, a1, 0.14) & 0xFFFFFF)
    inputBg := 0xFF000000 | (MieszajKolor(0xFF080D1F, a1, bgTint1 + 0.05) & 0xFFFFFF)

    return {
        nazwa: "Własny",
        bg1: bg1, bg2: bg2,
        dwmBorder: ArgbNaBgr(a1),
        orb1: (Min(255, orbA1 + 24) << 24) | (a1 & 0xFFFFFF),
        orb2: (Min(255, orbA2 + 22) << 24) | (a2 & 0xFFFFFF),
        orb3: (Round(Min(255, orbA2 + 18) * 0.90) << 24) | (mid & 0xFFFFFF),
        orb4: (Round(Min(255, orbA2 + 16) * 0.78) << 24) | (a3 & 0xFFFFFF),
        accent1: a1, accent2: a2, accent3: a3,
        y1a: (0xD4 << 24) | (MieszajKolor(a1, bg2, cardTop * 0.72) & 0xFFFFFF),
        y1b: (0xD4 << 24) | (MieszajKolor(MieszajKolor(a1, mid, 0.45), bg2, cardTop * 0.72) & 0xFFFFFF),
        y2a: (0x9E << 24) | (MieszajKolor(a1, bg1, cardBot * 0.88) & 0xFFFFFF),
        y2b: (0x9E << 24) | (MieszajKolor(mid, bg1, cardBot * 0.88) & 0xFFFFFF),
        yAccent: MieszajKolor(a1, 0xFFFFFFFF, 0.26),
        r1a: (0xD4 << 24) | (MieszajKolor(a2, bg2, cardTop * 0.72) & 0xFFFFFF),
        r1b: (0xD4 << 24) | (MieszajKolor(MieszajKolor(a2, mid, 0.40), bg2, cardTop * 0.72) & 0xFFFFFF),
        r2a: (0x9E << 24) | (MieszajKolor(a2, bg1, cardBot * 0.88) & 0xFFFFFF),
        r2b: (0x9E << 24) | (MieszajKolor(mid, bg1, cardBot * 0.88) & 0xFFFFFF),
        rAccent: MieszajKolor(a2, 0xFFFFFFFF, 0.24),
        l1a: (0xD4 << 24) | (MieszajKolor(mid, bg2, cardTop * 0.75) & 0xFFFFFF),
        l1b: (0xD4 << 24) | (MieszajKolor(MieszajKolor(a1, a2, 0.68), bg2, cardTop * 0.75) & 0xFFFFFF),
        l2a: (0x9E << 24) | (MieszajKolor(mid, bg1, cardBot * 0.90) & 0xFFFFFF),
        l2b: (0x9E << 24) | (MieszajKolor(a1, bg1, cardBot * 0.90) & 0xFFFFFF),
        lAccent: triad,
        autoAccent: a2,
        cardBg: cardBg,
        cardBorder: (0x60 << 24) | (a3 & 0xFFFFFF),
        glassBg: glassBg,
        trackBg: trackBg,
        inputBg: inputBg,
        toggleOn: a1,
        wave1: (0x62 << 24) | (a1 & 0xFFFFFF),
        wave2: (0x62 << 24) | (a2 & 0xFFFFFF),
        waveCore: (0xB0 << 24) | (a3 & 0xFFFFFF)
    }
}

WybierzKolorWindows(domyslnyARGB, ownerHwnd := 0) {
    static custColors := Buffer(64, 0)
    static zainicjowano := false
    if !zainicjowano {
        dom := [0xFFA855F7, 0xFF38BDF8, 0xFF10B981, 0xFFF43F5E, 0xFFF59E0B, 0xFFEC4899, 0xFF6366F1, 0xFF22D3EE,
                0xFFFF2D55, 0xFF0EA5E9, 0xFF9333EA, 0xFFEA580C, 0xFF14B8A6, 0xFF2563EB, 0xFFFB7185, 0xFF34D399]
        for i, col in dom
            NumPut("uint", ArgbNaBgr(col), custColors, (i - 1) * 4)
        zainicjowano := true
    }

    ps := A_PtrSize
    cc := Buffer(9 * ps, 0)
    NumPut("uint", cc.Size, cc, 0)
    NumPut("ptr", ownerHwnd, cc, ps)
    NumPut("uint", ArgbNaBgr(domyslnyARGB), cc, 3 * ps)
    NumPut("ptr", custColors.Ptr, cc, 4 * ps)
    ; CC_RGBINIT (0x1) | CC_FULLOPEN (0x2) | CC_ANYCOLOR (0x100) = 0x103
    NumPut("uint", 0x103, cc, 5 * ps)

    if !DllCall("comdlg32\ChooseColorW", "ptr", cc, "int")
        return 0

    bgr := NumGet(cc, 3 * ps, "uint")
    r := bgr & 0xFF
    g := (bgr >> 8) & 0xFF
    b := (bgr >> 16) & 0xFF
    return 0xFF000000 | (r << 16) | (g << 8) | b
}

OtworzKreatorMotywu() {
    global okno, oknoOtwarte, oknoZminimalizowane, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, nagrywanieSkrotu
    global modC1, modC2, modAnimC1, modAnimC2, modStyl, modPrzezr, modAnimPrzezr, przeciaganyModPrzezr
    global modOrigMotyw, modOrigC1, modOrigC2, modOrigStyl, modOrigPrzezr
    global poleLink, ostatniInterwalAnim

    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (!oknoOtwarte || oknoZminimalizowane)
        PokazOknoPlynnie(true)

    OdtworzDzwiekUI("theme")
    if (modalTryb != "motyw") {
        modOrigMotyw := optMotyw
        modOrigC1 := customAccent1
        modOrigC2 := customAccent2
        modOrigStyl := customStyl
        modOrigPrzezr := customPrzezr
    }
    modC1 := customAccent1
    modC2 := customAccent2
    modAnimC1 := customAccent1
    modAnimC2 := customAccent2
    modStyl := customStyl
    modPrzezr := customPrzezr
    modAnimPrzezr := customPrzezr + 0.0
    przeciaganyModPrzezr := false

    modalTryb := "motyw"
    modalZamykanie := false
    modalAnim := 0.0
    modalHoverId := ""
    modalHoverAnim := Map()

    UkryjKontrolkiAI()
    try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 0)
    try DllCall("SetFocus", "ptr", okno.Hwnd)

    if (ostatniInterwalAnim != 7) {
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
    RenderUI()
}

UstawModalPrzezrZSuwaka(lx) {
    global okno, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global modC1, modC2, modStyl, modPrzezr, modPrzezrTrack
    if (modPrzezrTrack.w <= 1.0)
        return
    frac := Clamp((lx - modPrzezrTrack.x) / modPrzezrTrack.w, 0.0, 1.0)
    nowy := Clamp(Round(frac * 55.0), 0, 55)
    if (nowy != modPrzezr) {
        modPrzezr := nowy
        customPrzezr := modPrzezr
        customAccent1 := modC1
        customAccent2 := modC2
        customStyl := modStyl
        optMotyw := "custom"
        docA := PobierzDoceloweAlfaOkna()
        UstawAlfaOknaSzybko(okno.Hwnd, docA)
    }
}

ZakonczPrzeciaganieModPrzezr() {
    global przeciaganyModPrzezr
    if !przeciaganyModPrzezr
        return
    przeciaganyModPrzezr := false
    try DllCall("ReleaseCapture")
    ZastosujMotyw(false)
    OdtworzDzwiekUI("click")
}

ZapiszModalMotyw() {
    global optMotyw, customAccent1, customAccent2, customStyl, customPrzezr, modC1, modC2, modStyl, modPrzezr
    customAccent1 := modC1
    customAccent2 := modC2
    customStyl := modStyl
    customPrzezr := modPrzezr
    optMotyw := "custom"
    ZastosujMotyw(true)
    ZapiszUstawienia()
    LogujZdarzenie("OK", "Zapisano własny motyw (#" ArgbNaHex6(modC1) " + #" ArgbNaHex6(modC2) " • Przezroczystość: " modPrzezr "%)")
    PokazHUD("Zapisano motyw: Własny (" modPrzezr "%)", modC1)
    OdtworzDzwiekUI("update")
    ZamknijModalOverlay(false)
}

ZamknijModalOverlay(anuluj := true, natychmiast := false) {
    global okno, poleLink, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, modalHitboxes, przeciaganyModPrzezr, przeciaganyAiScroll
    global modOrigMotyw, modOrigC1, modOrigC2, modOrigStyl, modOrigPrzezr, oknoOtwarte, oknoZminimalizowane

    if (modalTryb = "")
        return

    if przeciaganyModPrzezr {
        przeciaganyModPrzezr := false
        try DllCall("ReleaseCapture")
    }
    if (przeciaganyAiScroll != "") {
        przeciaganyAiScroll := ""
        try DllCall("ReleaseCapture")
    }
    UkryjKontrolkiAI()

    if (anuluj && modalTryb = "motyw") {
        optMotyw := modOrigMotyw
        customAccent1 := modOrigC1
        customAccent2 := modOrigC2
        customStyl := modOrigStyl
        customPrzezr := modOrigPrzezr
        ZastosujMotyw(true)
    }

    try DllCall("SetFocus", "ptr", okno.Hwnd)

    if natychmiast {
        modalTryb := ""
        modalZamykanie := false
        modalAnim := 0.0
        modalHoverId := ""
        modalHoverAnim := Map()
        modalHitboxes := []
        try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 5)
        try DllCall("RedrawWindow", "ptr", poleLink.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
        if (oknoOtwarte && !oknoZminimalizowane)
            RenderUI()
    } else {
        modalZamykanie := true
        modalHoverId := ""
    }
}

PrzelaczMotyw() {
    global optMotyw
    switch optMotyw {
        case "aurora":  optMotyw := "emerald"
        case "emerald": optMotyw := "crimson"
        case "crimson": optMotyw := "arctic"
        case "arctic":  optMotyw := "custom"
        default:        optMotyw := "aurora"
    }
    ZastosujMotyw(true)
    ZaplanujZapisUstawien()
    pal := PobierzPaleteMotywu()
    OdtworzDzwiekUI("theme")
    LogujZdarzenie("ACT", "Zmieniono motyw na: " pal.nazwa)
    PokazHUD("Motyw: " pal.nazwa, pal.accent1)
}

; ============================================================
; SUBTELNE EFEKTY DŹWIĘKOWE UI W RAM (ZERO PLIKÓW NA DYSKU)
; ============================================================
ZbudujMajestatycznyChime(nuty, durMs, masterAmp := 0.38, attackMs := 6.0) {
    ; Studyjna synteza STEREO 44.1 kHz 16-bit PCM w pamięci RAM (zero trzasków, przestrzenny pogłos, naturalne harmoniczne)
    sr := 44100
    nSamples := Max(512, Round(sr * durMs / 1000.0))
    dataSize := nSamples * 4
    buf := Buffer(44 + dataSize, 0)

    StrPut("RIFF", buf.Ptr + 0, 4, "CP0")
    NumPut("uint", 36 + dataSize, buf, 4)
    StrPut("WAVE", buf.Ptr + 8, 4, "CP0")
    StrPut("fmt ", buf.Ptr + 12, 4, "CP0")
    NumPut("uint", 16, buf, 16)
    NumPut("ushort", 1, buf, 20)      ; PCM
    NumPut("ushort", 2, buf, 22)      ; Stereo
    NumPut("uint", sr, buf, 24)
    NumPut("uint", sr * 4, buf, 28)
    NumPut("ushort", 4, buf, 32)
    NumPut("ushort", 16, buf, 34)
    StrPut("data", buf.Ptr + 36, 4, "CP0")
    NumPut("uint", dataSize, buf, 40)

    pi := 3.14159265359
    twoPi := 6.28318530718
    invSr := 1.0 / sr
    mixL := Buffer(nSamples * 4, 0)
    mixR := Buffer(nSamples * 4, 0)
    attS := Max(88, Round(sr * attackMs / 1000.0)) ; 2.5 ms = natychmiastowy klik bez trzasku, 6–12 ms = majestatyczne wejście

    for n in nuty {
        wL := twoPi * (n.f * 0.9987)
        wR := twoPi * (n.f * 1.0013)
        w2 := twoPi * (n.f * 2.0)
        w3 := twoPi * (n.f * 3.0)
        wSub := twoPi * (n.f * 0.5)
        startI := Max(0, Round(sr * n.del / 1000.0))
        dec := n.dec
        dec2 := dec * 2.15
        dec3 := dec * 3.60
        decSub := dec * 1.25
        wgt := n.w
        shim := n.sh
        subW := n.HasOwnProp("sub") ? n.sub : 0.16
        airW := shim * 0.28
        panL := n.HasOwnProp("pan") ? Clamp(0.76 - n.pan * 0.34, 0.36, 1.0) : 0.74
        panR := n.HasOwnProp("pan") ? Clamp(0.76 + n.pan * 0.34, 0.36, 1.0) : 0.74
        count := nSamples - startI
        Loop count {
            loc := A_Index - 1
            idx := startI + loc
            t := loc * invSr
            att := (loc < attS) ? (0.5 * (1.0 - Cos(pi * loc / attS))) : 1.0
            env := att * Exp(-dec * t)
            body := subW * Sin(wSub * t) * Exp(-decSub * t)
            over := shim * Sin(w2 * t) * Exp(-dec2 * t) + airW * Sin(w3 * t) * Exp(-dec3 * t)
            sL := (0.72 * Sin(wL * t) + body + over) * wgt * env * panL
            sR := (0.72 * Sin(wR * t + 0.08) + body + over) * wgt * env * panR
            off := idx * 4
            NumPut("float", NumGet(mixL, off, "float") + sL, mixL, off)
            NumPut("float", NumGet(mixR, off, "float") + sR, mixR, off)
        }
    }

    peak := 0.001
    Loop nSamples {
        off := (A_Index - 1) * 4
        v := Max(Abs(NumGet(mixL, off, "float")), Abs(NumGet(mixR, off, "float")))
        if (v > peak)
            peak := v
    }
    norm := masterAmp / Max(peak, 0.85)
    tailStart := Floor(nSamples * 0.66)
    tailLen := Max(1, nSamples - tailStart)

    Loop nSamples {
        idx := A_Index - 1
        off := idx * 4
        fade := (idx >= tailStart) ? (0.5 * (1.0 + Cos(pi * (idx - tailStart) / tailLen))) : 1.0
        xL := NumGet(mixL, off, "float") * norm * fade
        xR := NumGet(mixR, off, "float") * norm * fade
        softL := xL / (1.0 + 0.14 * Abs(xL))
        softR := xR / (1.0 + 0.14 * Abs(xR))
        NumPut("short", Clamp(Round(softL * 32767.0), -32767, 32767), buf, 44 + idx * 4)
        NumPut("short", Clamp(Round(softR * 32767.0), -32767, 32767), buf, 46 + idx * 4)
    }
    return buf
}

OtworzSilnikAudioUI() {
    global audioVoices
    if (audioVoices.Length > 0)
        return true
    wfx := Buffer(18, 0)
    NumPut("ushort", 1, wfx, 0)         ; WAVE_FORMAT_PCM
    NumPut("ushort", 2, wfx, 2)         ; Stereo
    NumPut("uint", 44100, wfx, 4)       ; 44.1 kHz
    NumPut("uint", 44100 * 4, wfx, 8)   ; AvgBytesPerSec
    NumPut("ushort", 4, wfx, 12)        ; BlockAlign
    NumPut("ushort", 16, wfx, 14)       ; BitsPerSample
    NumPut("ushort", 0, wfx, 16)        ; cbSize
    hdrSize := (A_PtrSize = 8) ? 48 : 32
    Loop 4 {
        hOut := 0
        res := DllCall("winmm\waveOutOpen", "ptr*", &hOut, "uint", 0xFFFFFFFF, "ptr", wfx.Ptr, "uptr", 0, "uptr", 0, "uint", 0, "uint")
        if (res = 0 && hOut)
            audioVoices.Push({ hOut: hOut, hdr: Buffer(hdrSize, 0), prepared: false, bufRef: 0 })
        else
            break
    }
    return (audioVoices.Length > 0)
}

ZamknijSilnikAudioUI() {
    global audioVoices
    hdrSize := (A_PtrSize = 8) ? 48 : 32
    for v in audioVoices {
        if v.hOut {
            try DllCall("winmm\waveOutReset", "ptr", v.hOut)
            if v.prepared {
                try DllCall("winmm\waveOutUnprepareHeader", "ptr", v.hOut, "ptr", v.hdr.Ptr, "uint", hdrSize)
                v.prepared := false
            }
            try DllCall("winmm\waveOutClose", "ptr", v.hOut)
            v.hOut := 0
        }
    }
    audioVoices := []
}

ZbudujPojedynczyDzwiekUI(nazwa) {
    global dzwiekiWav
    if dzwiekiWav.Has(nazwa)
        return
    switch nazwa {
        case "click": ; Natychmiastowy (2.5 ms) kryształowy dotyk (F#5 + C#6)
            dzwiekiWav["click"] := ZbudujMajestatycznyChime([
                { f: 739.99, del: 0,  w: 0.72, dec: 18.0, sh: 0.20, sub: 0.24, pan: -0.16 },
                { f: 1108.73,del: 6,  w: 0.34, dec: 21.0, sh: 0.14, sub: 0.08, pan:  0.16 }
            ], 155, 0.32, 2.5)
        case "stepUp": ; Natychmiastowy (2.5 ms) wznoszący kryształ dla "+" (G5 + D6)
            dzwiekiWav["stepUp"] := ZbudujMajestatycznyChime([
                { f: 783.99, del: 0,  w: 0.72, dec: 17.5, sh: 0.22, sub: 0.22, pan: -0.20 },
                { f: 1174.66,del: 7,  w: 0.38, dec: 20.0, sh: 0.15, sub: 0.08, pan:  0.22 }
            ], 165, 0.33, 2.5)
        case "stepDown": ; Natychmiastowy (2.5 ms) ciepły kryształ dla "-" (E5 + B5)
            dzwiekiWav["stepDown"] := ZbudujMajestatycznyChime([
                { f: 659.25, del: 0,  w: 0.72, dec: 17.5, sh: 0.18, sub: 0.24, pan:  0.18 },
                { f: 987.77, del: 7,  w: 0.32, dec: 20.5, sh: 0.12, sub: 0.08, pan: -0.18 }
            ], 165, 0.32, 2.5)
        case "check": ; Eteryczny impuls skanowania aktualizacji (D5-A5-E6)
            dzwiekiWav["check"] := ZbudujMajestatycznyChime([
                { f: 587.33, del: 0,  w: 0.60, dec: 7.4, sh: 0.18, sub: 0.18, pan: -0.32 },
                { f: 880.00, del: 32, w: 0.50, dec: 8.0, sh: 0.16, sub: 0.10, pan:  0.00 },
                { f: 1318.51,del: 64, w: 0.36, dec: 8.8, sh: 0.14, sub: 0.04, pan:  0.32 }
            ], 360, 0.35, 5.0)
        case "on": ; Majestatyczny, aksamitny akord Cmaj9 (C5-G5-B5-D6)
            dzwiekiWav["on"] := ZbudujMajestatycznyChime([
                { f: 523.25, del: 0,  w: 0.66, dec: 6.4, sh: 0.18, sub: 0.26, pan: -0.32 },
                { f: 783.99, del: 24, w: 0.58, dec: 6.9, sh: 0.17, sub: 0.14, pan:  0.26 },
                { f: 987.77, del: 48, w: 0.44, dec: 7.5, sh: 0.14, sub: 0.06, pan: -0.16 },
                { f: 1174.66,del: 72, w: 0.32, dec: 8.2, sh: 0.11, sub: 0.04, pan:  0.30 }
            ], 440, 0.38, 4.5)
        case "off": ; Jedwabiste, ciepłe wyciszenie (G5-D5-C5)
            dzwiekiWav["off"] := ZbudujMajestatycznyChime([
                { f: 783.99, del: 0,  w: 0.54, dec: 8.2, sh: 0.12, sub: 0.14, pan:  0.24 },
                { f: 587.33, del: 24, w: 0.60, dec: 7.5, sh: 0.10, sub: 0.22, pan: -0.18 },
                { f: 523.25, del: 48, w: 0.46, dec: 6.9, sh: 0.08, sub: 0.26, pan:  0.10 }
            ], 370, 0.34, 4.5)
        case "preset": ; Świetlisty akord harfy (E5-B5-F#6)
            dzwiekiWav["preset"] := ZbudujMajestatycznyChime([
                { f: 659.25, del: 0,  w: 0.62, dec: 6.4, sh: 0.18, sub: 0.22, pan: -0.26 },
                { f: 987.77, del: 22, w: 0.50, dec: 7.2, sh: 0.16, sub: 0.10, pan:  0.28 },
                { f: 1479.98,del: 46, w: 0.30, dec: 8.6, sh: 0.11, sub: 0.04, pan: -0.12 }
            ], 400, 0.36, 4.5)
        case "theme": ; Filmowy, przestrzenny akord Fmaj9 (F4-C5-G5-A5-E6)
            dzwiekiWav["theme"] := ZbudujMajestatycznyChime([
                { f: 349.23, del: 0,   w: 0.58, dec: 5.0, sh: 0.14, sub: 0.18, pan: -0.36 },
                { f: 523.25, del: 24,  w: 0.56, dec: 5.4, sh: 0.16, sub: 0.14, pan:  0.34 },
                { f: 783.99, del: 48,  w: 0.48, dec: 6.0, sh: 0.15, sub: 0.08, pan: -0.22 },
                { f: 880.00, del: 72,  w: 0.36, dec: 6.6, sh: 0.12, sub: 0.04, pan:  0.24 },
                { f: 1318.51,del: 96,  w: 0.26, dec: 7.4, sh: 0.10, sub: 0.02, pan:  0.00 }
            ], 540, 0.39, 7.0)
        case "update": ; Triumfalna, symfoniczna fanfara harfy (C5-E5-G5-B5-D6-G6)
            dzwiekiWav["update"] := ZbudujMajestatycznyChime([
                { f: 523.25, del: 0,   w: 0.58, dec: 4.1, sh: 0.17, sub: 0.26, pan: -0.38 },
                { f: 659.25, del: 42,  w: 0.54, dec: 4.3, sh: 0.17, sub: 0.18, pan:  0.34 },
                { f: 783.99, del: 84,  w: 0.54, dec: 4.6, sh: 0.17, sub: 0.12, pan: -0.28 },
                { f: 987.77, del: 126, w: 0.46, dec: 4.9, sh: 0.15, sub: 0.06, pan:  0.28 },
                { f: 1174.66,del: 168, w: 0.42, dec: 5.2, sh: 0.13, sub: 0.04, pan: -0.14 },
                { f: 1567.98,del: 210, w: 0.32, dec: 5.8, sh: 0.10, sub: 0.02, pan:  0.14 }
            ], 720, 0.42, 7.5)
        case "warn": ; Aksamitny, łagodny dzwon uwagi (G4-E4)
            dzwiekiWav["warn"] := ZbudujMajestatycznyChime([
                { f: 392.00, del: 0,  w: 0.64, dec: 8.4, sh: 0.08, sub: 0.20, pan: -0.18 },
                { f: 329.63, del: 76, w: 0.58, dec: 8.0, sh: 0.06, sub: 0.22, pan:  0.18 }
            ], 340, 0.34, 5.0)
    }
}

InicjalizujDzwiekiUIKrok() {
    global dzwiekiInitIdx
    static kolejnosc := ["click", "stepUp", "stepDown", "on", "off", "preset", "check", "theme", "warn", "update"]
    if (dzwiekiInitIdx = 0)
        OtworzSilnikAudioUI()
    dzwiekiInitIdx += 1
    if (dzwiekiInitIdx > kolejnosc.Length) {
        SetTimer(InicjalizujDzwiekiUIKrok, 0)
        return
    }
    ZbudujPojedynczyDzwiekUI(kolejnosc[dzwiekiInitIdx])
    if (dzwiekiInitIdx >= kolejnosc.Length)
        SetTimer(InicjalizujDzwiekiUIKrok, 0)
}

OdtworzDzwiekUI(nazwa := "click") {
    global optDzwiekiUI, dzwiekiWav, audioVoices, audioVoiceIdx
    if !optDzwiekiUI
        return
    if !dzwiekiWav.Has(nazwa)
        ZbudujPojedynczyDzwiekUI(nazwa)
    if !dzwiekiWav.Has(nazwa)
        return
    buf := dzwiekiWav[nazwa]

    ; 4-głosowy silnik waveOut (< 2 ms opóźnienia, pełna polifonia — szybkie klikanie "+" gra za KAŻDYM razem!)
    if (audioVoices.Length = 0)
        OtworzSilnikAudioUI()
    if (audioVoices.Length > 0) {
        hdrSize := (A_PtrSize = 8) ? 48 : 32
        flagOff := (A_PtrSize = 8) ? 24 : 16
        wybrany := 0
        for v in audioVoices {
            if (!v.prepared || (NumGet(v.hdr, flagOff, "uint") & 1)) {
                wybrany := v
                break
            }
        }
        if !wybrany {
            audioVoiceIdx := Mod(audioVoiceIdx, audioVoices.Length) + 1
            wybrany := audioVoices[audioVoiceIdx]
        }
        if wybrany.prepared {
            if !(NumGet(wybrany.hdr, flagOff, "uint") & 1)
                try DllCall("winmm\waveOutReset", "ptr", wybrany.hOut)
            try DllCall("winmm\waveOutUnprepareHeader", "ptr", wybrany.hOut, "ptr", wybrany.hdr.Ptr, "uint", hdrSize)
            wybrany.prepared := false
        }
        NumPut("ptr", buf.Ptr + 44, wybrany.hdr, 0)
        NumPut("uint", buf.Size - 44, wybrany.hdr, A_PtrSize)
        NumPut("uint", 0, wybrany.hdr, flagOff)
        NumPut("uint", 0, wybrany.hdr, flagOff + 4)
        wybrany.bufRef := buf
        if (DllCall("winmm\waveOutPrepareHeader", "ptr", wybrany.hOut, "ptr", wybrany.hdr.Ptr, "uint", hdrSize, "uint") = 0) {
            wybrany.prepared := true
            if (DllCall("winmm\waveOutWrite", "ptr", wybrany.hOut, "ptr", wybrany.hdr.Ptr, "uint", hdrSize, "uint") = 0)
                return
            try DllCall("winmm\waveOutUnprepareHeader", "ptr", wybrany.hOut, "ptr", wybrany.hdr.Ptr, "uint", hdrSize)
            wybrany.prepared := false
        }
    }
    ; Bezpieczny fallback do PlaySoundW
    try DllCall("winmm\PlaySoundW", "ptr", 0, "ptr", 0, "uint", 0)
    try DllCall("winmm\PlaySoundW", "ptr", buf.Ptr, "ptr", 0, "uint", 0x0007)
}

; ============================================================
; PŁYNNE WYCISZANIE / PODGŁAŚNIANIE (AUDIO FADE-IN / FADE-OUT 300ms)
; ============================================================
UstawGlosnoscPlynnie(celVol, czasMs := 300, wyciszPo := false) {
    global optAudioFade, fadeAktywny, fadeStartVol, fadeCelVol, fadeStartT, fadeDur, fadeWyciszPo
    SetTimer(KrokFadeAudio, 0)
    fadeAktywny := false
    cel := Clamp(celVol + 0.0, 0.0, 100.0)

    try {
        if (!optAudioFade || czasMs <= 0) {
            if !wyciszPo
                SoundSetMute(false)
            SoundSetVolume(cel)
            if wyciszPo
                SoundSetMute(true)
            return
        }

        bylWyciszony := SoundGetMute()
        startVol := SoundGetVolume()

        if !wyciszPo {
            if bylWyciszony {
                SoundSetVolume(0)
                SoundSetMute(false)
                startVol := 0.0
            }
            if (Abs(cel - startVol) < 1.5) {
                SoundSetVolume(cel)
                return
            }
        } else {
            if (bylWyciszony || startVol <= 1.5) {
                SoundSetMute(true)
                SoundSetVolume(cel)
                return
            }
        }

        fadeStartVol := startVol + 0.0
        fadeCelVol := cel
        fadeStartT := PobierzCzasSek()
        fadeDur := Max(0.05, czasMs / 1000.0)
        fadeWyciszPo := wyciszPo
        fadeAktywny := true
        SetTimer(KrokFadeAudio, 12)
    }
}

KrokFadeAudio() {
    global fadeAktywny, fadeStartVol, fadeCelVol, fadeStartT, fadeDur, fadeWyciszPo
    if !fadeAktywny {
        SetTimer(KrokFadeAudio, 0)
        return
    }
    try {
        el := (PobierzCzasSek() - fadeStartT) / fadeDur
        if (el >= 1.0) {
            fadeAktywny := false
            SetTimer(KrokFadeAudio, 0)
            if fadeWyciszPo {
                SoundSetMute(true)
                SoundSetVolume(fadeCelVol)
            } else {
                SoundSetVolume(fadeCelVol)
            }
            return
        }
        e := el * el * (3.0 - 2.0 * el)
        if fadeWyciszPo
            SoundSetVolume(Clamp(fadeStartVol * (1.0 - e), 0.0, 100.0))
        else
            SoundSetVolume(Clamp(fadeStartVol + (fadeCelVol - fadeStartVol) * e, 0.0, 100.0))
    } catch {
        fadeAktywny := false
        SetTimer(KrokFadeAudio, 0)
    }
}

; ============================================================

; ============================================================
; MULTI-PRZEGLĄDARKA (AUTO / OPERA / CHROME / EDGE / BRAVE / FIREFOX)
; ============================================================
PrzelaczPrzegladarke() {
    global optPrzegladarka
    switch optPrzegladarka {
        case "auto":    optPrzegladarka := "opera"
        case "opera":   optPrzegladarka := "chrome"
        case "chrome":  optPrzegladarka := "edge"
        case "edge":    optPrzegladarka := "brave"
        case "brave":   optPrzegladarka := "firefox"
        default:        optPrzegladarka := "auto"
    }
    ZaplanujZapisUstawien()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    LogujZdarzenie("ACT", "Wybrano przeglądarkę: " NazwaPrzegladarki(optPrzegladarka))
    PokazHUD("Przeglądarka: " NazwaPrzegladarki(optPrzegladarka), 0xFF38BDF8)
}

NazwaPrzegladarki(kod) {
    switch kod {
        case "opera":   return "Opera / GX / Air"
        case "chrome":  return "Chrome"
        case "edge":    return "Edge"
        case "brave":   return "Brave"
        case "firefox": return "Firefox"
        default:        return "Auto"
    }
}

PobierzProcesyPrzegladarki() {
    global optPrzegladarka
    switch optPrzegladarka {
        case "opera":   return ["opera.exe"]
        case "chrome":  return ["chrome.exe"]
        case "edge":    return ["msedge.exe"]
        case "brave":   return ["brave.exe"]
        case "firefox": return ["firefox.exe"]
        default:        return ["opera.exe", "chrome.exe", "msedge.exe", "brave.exe", "firefox.exe"]
    }
}

CzyToObslugiwanaPrzegladarka(hwnd) {
    if !hwnd
        return false
    proc := ""
    try proc := StrLower(WinGetProcessName(hwnd))
    if (proc = "")
        return false
    for p in PobierzProcesyPrzegladarki() {
        if (proc = p)
            return true
    }
    return false
}

CzyKlasaPrzegladarki(klasa, proc) {
    if (proc = "firefox.exe")
        return (klasa = "MozillaWindowClass")
    return (klasa = "Chrome_WidgetWin_1")
}

CzyOknoPrzegladarkiPrawidlowe(hwnd, proc) {
    try {
        klasa := WinGetClass(hwnd)
        if !CzyKlasaPrzegladarki(klasa, proc)
            return false
        if !(WinGetStyle(hwnd) & 0x10000000)
            return false
        tytul := PobierzTytul(hwnd)
        if (tytul = "" || InStr(tytul, "DevTools") || InStr(tytul, "Obraz w obrazie") || InStr(tytul, "Picture-in-Picture") || InStr(tytul, "Picture in picture"))
            return false
        if (WinGetMinMax(hwnd) != -1) {
            WinGetPos(, , &w, &h, hwnd)
            if (w < 300 || h < 200)
                return false
        }
        return true
    }
    return false
}

PobierzOknaPrzegladarki() {
    wynik := []
    seen := Map()
    aktywne := WinExist("A")

    ; Jeśli aktualnie jesteśmy w obsługiwanej przeglądarce (i nie jest to PiP/popup), sprawdź ją jako pierwszą
    if (aktywne && CzyToObslugiwanaPrzegladarka(aktywne)) {
        try {
            proc := StrLower(WinGetProcessName(aktywne))
            if CzyOknoPrzegladarkiPrawidlowe(aktywne, proc) {
                wynik.Push(aktywne)
                seen[aktywne] := true
            }
        }
    }

    for proc in PobierzProcesyPrzegladarki() {
        for hwnd in WinGetList("ahk_exe " proc) {
            if seen.Has(hwnd)
                continue
            if CzyOknoPrzegladarkiPrawidlowe(hwnd, proc) {
                wynik.Push(hwnd)
                seen[hwnd] := true
            }
        }
    }
    return wynik
}

ZnajdzSciezkePrzegladarki() {
    ; 1. Jeśli któraś z wybranych przeglądarek już działa — użyj jej ścieżki
    for proc in PobierzProcesyPrzegladarki() {
        if WinExist("ahk_exe " proc) {
            try return WinGetProcessPath("ahk_exe " proc)
        }
    }

    localApp := EnvGet("LOCALAPPDATA")
    pf := EnvGet("PROGRAMFILES")
    pf86 := EnvGet("PROGRAMFILES(X86)")

    mapa := Map(
        "opera.exe", [
            localApp "\Programs\Opera\opera.exe",
            localApp "\Programs\Opera GX\opera.exe",
            localApp "\Programs\Opera Air\opera.exe",
            pf "\Opera\opera.exe",
            pf86 "\Opera\opera.exe"
        ],
        "chrome.exe", [
            pf "\Google\Chrome\Application\chrome.exe",
            pf86 "\Google\Chrome\Application\chrome.exe",
            localApp "\Google\Chrome\Application\chrome.exe"
        ],
        "msedge.exe", [
            pf86 "\Microsoft\Edge\Application\msedge.exe",
            pf "\Microsoft\Edge\Application\msedge.exe"
        ],
        "brave.exe", [
            pf "\BraveSoftware\Brave-Browser\Application\brave.exe",
            localApp "\BraveSoftware\Brave-Browser\Application\brave.exe"
        ],
        "firefox.exe", [
            pf "\Mozilla Firefox\firefox.exe",
            pf86 "\Mozilla Firefox\firefox.exe"
        ]
    )

    for proc in PobierzProcesyPrzegladarki() {
        if mapa.Has(proc) {
            for s in mapa[proc] {
                if FileExist(s)
                    return s
            }
        }
        ; Fallback: rejestr Windows App Paths (działa nawet przy instalacji na innym dysku, np. D:\)
        for root in ["HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\", "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\"] {
            try {
                regPath := Trim(RegRead(root . proc, ""), '" ')
                if (regPath != "" && FileExist(regPath))
                    return regPath
            }
        }
    }
    return ""
}

; ============================================================
; AUDIO MULTI-PLAYER (SPOTIFY / TIDAL / APPLE MUSIC / YT MUSIC / FOOBAR)
; ============================================================
PrzelaczTrybAudio() {
    global optAudioTryb
    switch optAudioTryb {
        case "auto":    optAudioTryb := "spotify"
        case "spotify": optAudioTryb := "media"
        default:        optAudioTryb := "auto"
    }
    ZaplanujZapisUstawien()
    LogujZdarzenie("ACT", "Tryb audio: " NazwaTrybuAudio(optAudioTryb))
    PokazHUD("Audio: " NazwaTrybuAudio(optAudioTryb), 0xFFA855F7)
}

NazwaTrybuAudio(kod) {
    switch kod {
        case "spotify": return "Spotify"
        case "media":   return "Media Key"
        default:        return "Auto"
    }
}

CzyInnyOdtwarzaczUruchomiony() {
    staryStan := DetectHiddenWindows(true)
    znaleziono := false
    try {
        ; Sprawdź, czy odtwarzacz ma w tytule nazwę utworu (żeby nie uruchamiać zapauzowanego/pustego playera)
        sprawdzTytul := Map(
            "vlc.exe", ["VLC media player"],
            "foobar2000.exe", ["foobar2000"],
            "AIMP.exe", ["AIMP"],
            "MusicBee.exe", ["MusicBee"],
            "TIDAL.exe", ["TIDAL"],
            "AppleMusic.exe", ["Apple Music", "Music"]
        )
        for proc, puste in sprawdzTytul {
            if !ProcessExist(proc)
                continue
            for hwnd in WinGetList("ahk_exe " proc) {
                try {
                    if !(WinGetStyle(hwnd) & 0x10000000)
                        continue
                } catch {
                    continue
                }
                tyt := Trim(PobierzTytul(hwnd))
                if (tyt = "" || InStr(tyt, "Default IME") || InStr(tyt, "AngleHiddenWindow") || InStr(tyt, "MSCTFIME") || RegExMatch(tyt, "i)(?:^|[\s\[\(\-–—])(paused|wstrzyman[oa]|stopped|zatrzyman[oa])(?:$|[\s\]\)\-–—])"))
                    continue
                jestPusty := false
                for p in puste {
                    if (StrLower(tyt) = StrLower(p)) {
                        jestPusty := true
                        break
                    }
                }
                if !jestPusty {
                    znaleziono := true
                    break 2
                }
            }
        }
        if !znaleziono {
            for hwnd in WinGetList("YouTube Music") {
                try {
                    if !(WinGetStyle(hwnd) & 0x10000000)
                        continue
                } catch {
                    continue
                }
                tyt := OczyscTytulKarty(PobierzTytul(hwnd))
                if (tyt != "" && StrLower(tyt) != "youtube music") {
                    znaleziono := true
                    break
                }
            }
        }
    } finally {
        DetectHiddenWindows(staryStan)
    }
    return znaleziono
}

ZatrzymajAudioJesliGra() {
    global optAudioTryb
    if (optAudioTryb = "spotify") {
        return ZatrzymajSpotifyJesliGra() ? "spotify" : ""
    }
    if (optAudioTryb = "media") {
        SendEvent "{Media_Play_Pause}"
        return "media"
    }
    ; Tryb AUTO: najpierw precyzyjna obsługa Spotify, a jeśli nie gra — sprawdź inne odtwarzacze
    if ZatrzymajSpotifyJesliGra()
        return "spotify"
    if CzyInnyOdtwarzaczUruchomiony() {
        SendEvent "{Media_Play_Pause}"
        return "media"
    }
    return ""
}

WznowAudioJesliZatrzymane(typ) {
    if (typ = "spotify") {
        WznowSpotify()
    } else if (typ = "media") {
        SendEvent "{Media_Play_Pause}"
    }
}

; ============================================================
; WŁASNY HUD TOAST GDI+ (ZAMIAST SYSTEMOWEGO TOOLTIP)
; ============================================================
; ============================================================
; PROCEDURY BEZPIECZEŃSTWA (DPAPI, TLS 1.2+, HTTPS, WALIDACJA, ZIP-SLIP)
; ============================================================
SanityzujLog(tekst) {
    s := String(tekst)
    s := RegExReplace(s, "[\x00-\x08\x0B\x0C\x0E-\x1F\r\n]+", " ")
    s := RegExReplace(s, "AIza[0-9A-Za-z_\-]{15,}", "[UKRYTY_KLUCZ_API]")
    s := RegExReplace(s, "(?:ghp|gho)_[0-9A-Za-z]{16,}", "[UKRYTY_TOKEN_GH]")
    s := RegExReplace(s, "github_pat_[0-9A-Za-z_]{16,}", "[UKRYTY_TOKEN_GH]")
    s := RegExReplace(s, "sk-[0-9A-Za-z_\-]{18,}", "[UKRYTY_KLUCZ_API]")
    s := RegExReplace(s, "AKIA[0-9A-Z]{16}", "[UKRYTY_KLUCZ]")
    s := RegExReplace(s, "i)([?&]key=)[^&\s]+", "$1[UKRYTY]")
    s := RegExReplace(s, "i)(x-goog-api-key\s*[:=]\s*)\S+", "$1[UKRYTY]")
    s := RegExReplace(s, "i)(Bearer\s+)[A-Za-z0-9._\-]{16,}", "$1[UKRYTY]")
    return s
}

PrzytnijTekstBezpiecznie(tekst, maxLen := 240) {
    s := Trim(SanityzujLog(tekst))
    if (maxLen <= 3)
        return SubStr(s, 1, Max(0, maxLen))
    if (StrLen(s) > maxLen)
        return SubStr(s, 1, maxLen - 3) "..."
    return s
}

MaskujKluczAPI(klucz) {
    k := Trim(String(klucz))
    if (k = "")
        return ""
    if (SubStr(StrLower(k), 1, 6) = "ollama")
        return k
    if (StrLen(k) <= 10)
        return "****"
    return SubStr(k, 1, 4) "..." SubStr(k, -4)
}

WalidujKluczAPI(klucz) {
    k := Trim(String(klucz))
    if (k = "")
        return { ok: true, wartosc: "" }
    if (StrLen(k) > 128)
        return { ok: false, wartosc: "" }
    if RegExMatch(k, "[\x00-\x20\x7F]")
        return { ok: false, wartosc: "" }
    if (StrLower(k) = "ollama")
        return { ok: true, wartosc: "ollama:llama3.2" }
    if RegExMatch(k, "i)^ollama:[A-Za-z0-9._:\-/]{1,64}$")
        return { ok: true, wartosc: k }
    if RegExMatch(k, "^AIza[0-9A-Za-z_\-]{20,100}$")
        return { ok: true, wartosc: k }
    return { ok: false, wartosc: "" }
}

CzyPoprawnyVideoId(vid) {
    return (RegExMatch(String(vid), "^[A-Za-z0-9_\-]{11}$") != 0)
}

CzyBezpiecznaSciezkaDlaBat(sciezka) {
    p := String(sciezka)
    if (p = "" || StrLen(p) > 400)
        return false
    if RegExMatch(p, '[\x00-\x1F"&|<>%^!]')
        return false
    if InStr(p, Chr(96))
        return false
    return true
}

CzyDozwolonyUrlSieciowy(url, tryb) {
    u := Trim(String(url))
    maxLen := (tryb = "github-issue") ? 7500 : 2048
    if (u = "" || StrLen(u) > maxLen)
        return false
    if RegExMatch(u, "[\x00-\x20\x7F]")
        return false
    switch tryb {
        case "github":
            return (RegExMatch(u, "i)^https://(?:api\.github\.com/repos/Sn6000w/YT-Nexus-Hub/|raw\.githubusercontent\.com/Sn6000w/YT-Nexus-Hub/|github\.com/Sn6000w/YT-Nexus-Hub/|objects\.githubusercontent\.com/|release-assets\.githubusercontent\.com/)") != 0)
        case "github-issue":
            return (RegExMatch(u, "i)^https://github\.com/Sn6000w/YT-Nexus-Hub/issues/new\?") != 0)
        case "gemini":
            return (RegExMatch(u, "i)^https://generativelanguage\.googleapis\.com/v1beta/models/gemini-(?:3\.5-flash-lite|3\.8-flash|2\.5-flash-lite):generateContent$") != 0)
        case "ollama":
            return (RegExMatch(u, "i)^http://(?:127\.0\.0\.1|localhost):11434/api/chat$") != 0)
        case "youtube":
            return (RegExMatch(u, "i)^https://(?:www\.youtube\.com/watch\?v=|i\.ytimg\.com/vi/)[A-Za-z0-9_\-]{11}(?:/mqdefault\.jpg)?$") != 0)
        case "site":
            if !RegExMatch(u, "i)^https://([^/?#@:\s]+)(?::\d+)?(?:[/?#]|$)", &mhSite)
                return false
            hostSite := StrLower(Trim(mhSite[1], "[]"))
            if (hostSite = "" || hostSite = "localhost" || RegExMatch(hostSite, "\.(?:local|internal|localhost)$"))
                return false
            if RegExMatch(hostSite, "^(?:127\.|10\.|0\.|169\.254\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.)")
                return false
            if (InStr(hostSite, ":") && RegExMatch(hostSite, "i)^(?:::1|0*:0*:0*:0*:0*:0*:0*:1|fe80:|fc|fd)"))
                return false
            return true
    }
    return false
}

UplyneloMs(startTick) {
    return ((A_TickCount - startTick) & 0xFFFFFFFF)
}

KonfigurujBezpiecznyWinHttp(req) {
    ; Option(4)=SslErrorIgnoreFlags (0=ścisła weryfikacja certyfikatu TLS)
    ; Option(12)=EnableHttpsToHttpRedirects (false=blokada downgrade HTTPS->HTTP)
    ; Option(9)=SecureProtocols (0x2800=TLS 1.2 + 1.3; fallback 0x0800=TLS 1.2)
    try req.Option[4] := 0
    try req.Option[12] := false
    try {
        req.Option[9] := 0x2800
    } catch {
        try req.Option[9] := 0x0800
    }
    try req.SetRequestHeader("Cache-Control", "no-store")
    try req.SetRequestHeader("Pragma", "no-cache")
    try req.SetRequestHeader("X-Content-Type-Options", "nosniff")
}

PobierzContentLengthWinHttp(req) {
    try {
        hdr := Trim(req.GetResponseHeader("Content-Length"))
        if RegExMatch(hdr, "^\d+$")
            return Integer(hdr)
    }
    return 0
}

SzyfrujDPAPI(tekst) {
    s := String(tekst)
    if (s = "")
        return ""
    cbIn := StrPut(s, "UTF-8") - 1
    if (cbIn <= 0)
        return ""
    inBytes := Buffer(cbIn, 0)
    StrPut(s, inBytes, cbIn, "UTF-8")

    blobIn := Buffer(A_PtrSize * 2, 0)
    NumPut("uint", cbIn, blobIn, 0)
    NumPut("ptr", inBytes.Ptr, blobIn, A_PtrSize)
    blobOut := Buffer(A_PtrSize * 2, 0)

    wynik := ""
    try {
        if !DllCall("crypt32\CryptProtectData", "ptr", blobIn.Ptr, "wstr", "YT Nexus Hub", "ptr", 0, "ptr", 0, "ptr", 0, "uint", 0x1, "ptr", blobOut.Ptr, "int")
            return ""
        cbOut := NumGet(blobOut, 0, "uint")
        pbOut := NumGet(blobOut, A_PtrSize, "ptr")
        if (cbOut = 0 || !pbOut)
            return ""
        try {
            cch := 0
            if !DllCall("crypt32\CryptBinaryToStringW", "ptr", pbOut, "uint", cbOut, "uint", 0x40000001, "ptr", 0, "uint*", &cch, "int")
                return ""
            b64Buf := Buffer(cch * 2, 0)
            if DllCall("crypt32\CryptBinaryToStringW", "ptr", pbOut, "uint", cbOut, "uint", 0x40000001, "ptr", b64Buf.Ptr, "uint*", &cch, "int")
                wynik := "DPAPI:" StrGet(b64Buf, "UTF-16")
        } finally {
            DllCall("kernel32\LocalFree", "ptr", pbOut)
        }
    } finally {
        DllCall("kernel32\RtlZeroMemory", "ptr", inBytes.Ptr, "uptr", cbIn)
    }
    return wynik
}

OdszyfrujDPAPI(dane) {
    s := Trim(String(dane))
    if (SubStr(s, 1, 6) != "DPAPI:")
        return ""
    b64 := SubStr(s, 7)
    if (b64 = "" || StrLen(b64) > 4096)
        return ""

    cbBin := 0
    if !DllCall("crypt32\CryptStringToBinaryW", "wstr", b64, "uint", 0, "uint", 0x1, "ptr", 0, "uint*", &cbBin, "ptr", 0, "ptr", 0, "int")
        return ""
    if (cbBin = 0 || cbBin > 4096)
        return ""

    binBuf := Buffer(cbBin, 0)
    if !DllCall("crypt32\CryptStringToBinaryW", "wstr", b64, "uint", 0, "uint", 0x1, "ptr", binBuf.Ptr, "uint*", &cbBin, "ptr", 0, "ptr", 0, "int")
        return ""

    blobIn := Buffer(A_PtrSize * 2, 0)
    NumPut("uint", cbBin, blobIn, 0)
    NumPut("ptr", binBuf.Ptr, blobIn, A_PtrSize)
    blobOut := Buffer(A_PtrSize * 2, 0)

    if !DllCall("crypt32\CryptUnprotectData", "ptr", blobIn.Ptr, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "uint", 0x1, "ptr", blobOut.Ptr, "int")
        return ""

    cbOut := NumGet(blobOut, 0, "uint")
    pbOut := NumGet(blobOut, A_PtrSize, "ptr")
    wynik := ""
    try {
        if (cbOut > 0 && cbOut <= 1024 && pbOut)
            wynik := StrGet(pbOut, cbOut, "UTF-8")
    } finally {
        if (pbOut) {
            if (cbOut > 0)
                DllCall("kernel32\RtlZeroMemory", "ptr", pbOut, "uptr", cbOut)
            DllCall("kernel32\LocalFree", "ptr", pbOut)
        }
    }
    return wynik
}

SprawdzBezpieczenstwoZip(zipPath, maxWpisow := 100) {
    if !CzyBezpiecznaSciezkaDlaBat(zipPath)
        return { ok: false, powod: "Niebezpieczne znaki w ścieżce archiwum ZIP" }
    listFile := A_Temp "\YT_Nexus_ZipList_" ProcessExist() "_" A_TickCount ".txt"
    if !CzyBezpiecznaSciezkaDlaBat(listFile)
        return { ok: false, powod: "Niebezpieczna ścieżka tymczasowa" }
    try {
        try FileDelete(listFile)
        kod := 1
        cmdList := 'cmd.exe /c "tar.exe -tf "' zipPath '" > "' listFile '" 2>nul"'
        try kod := RunWait(cmdList, , "Min")
        if (kod != 0 || !FileExist(listFile))
            return { ok: false, powod: "Nie udało się zweryfikować zawartości archiwum ZIP" }
        rawList := ""
        try rawList := FileRead(listFile, "UTF-8")
        if (Trim(rawList) = "")
            return { ok: false, powod: "Archiwum ZIP jest puste" }
        wpisy := StrSplit(StrReplace(rawList, "`r"), "`n")
        liczba := 0
        for wpis in wpisy {
            e := Trim(wpis)
            if (e = "")
                continue
            liczba += 1
            if (liczba > maxWpisow)
                return { ok: false, powod: "Archiwum ZIP zawiera zbyt wiele plików (limit: " maxWpisow ")" }
            if (SubStr(e, 1, 1) = "/" || SubStr(e, 1, 1) = "\" || InStr(e, ":"))
                return { ok: false, powod: "Zablokowano niebezpieczną ścieżkę absolutną w ZIP" }
            if RegExMatch(e, "(?:^|[\\/])\.\.(?:[\\/]|$)")
                return { ok: false, powod: "Zablokowano próbę wyjścia poza folder (ZIP-Slip)" }
            if RegExMatch(e, "[\x00-\x1F]")
                return { ok: false, powod: "Zablokowano nieprawidłową nazwę pliku w ZIP" }
        }
        if (liczba = 0)
            return { ok: false, powod: "Archiwum ZIP jest puste" }
        return { ok: true, powod: "" }
    } finally {
        try FileDelete(listFile)
    }
}

LogujZdarzenie(typ, tekst) {
    global logLista, logMax, logScroll, logEntryAnim
    czas := Format("{:02}:{:02}:{:02}", A_Hour, A_Min, A_Sec)
    kolor := 0xFFCBD5E1
    switch typ {
        case "KEY":  kolor := 0xFFC084FC
        case "ACT":  kolor := 0xFF38BDF8
        case "OK":   kolor := 0xFF34D399
        case "WARN": kolor := 0xFFFBBF24
        case "ERR":  kolor := 0xFFF43F5E
    }
    bezpTekst := SanityzujLog(tekst)
    logLista.Push({ czas: czas, typ: typ, tekst: bezpTekst, kolor: kolor })
    while (logLista.Length > logMax)
        logLista.RemoveAt(1)
    logScroll := 0
    logEntryAnim := 0.0
}

WyczyscKonsole() {
    global logLista, logScroll, animLogScroll
    logLista := []
    logScroll := 0
    animLogScroll := 0.0
    LogujZdarzenie("OK", "Wyczyszczono konsolę zdarzeń")
}

KopiujKonsole() {
    global logLista
    if (logLista.Length = 0) {
        PokazHUD("Konsola jest pusta", 0xFFFBBF24)
        return
    }
    out := ""
    for item in logLista {
        out .= "[" item.czas "] [" item.typ "] " item.tekst "`r`n"
    }
    try {
        A_Clipboard := out
    } catch {
        LogujZdarzenie("WARN", "Nie udało się zapisać logów do schowka (schowek zajęty)")
        PokazHUD("Schowek jest chwilowo zajęty", 0xFFFBBF24)
        return
    }
    LogujZdarzenie("OK", "Skopiowano logi (" logLista.Length " wpisów) do schowka")
    PokazHUD("Skopiowano logi do schowka", 0xFF34D399)
}

OczyscTytulKarty(tytul) {
    t := StrReplace(Trim(tytul), Chr(0x200B), "")
    ; Edge: np. " i 4 inne strony — Osobiste — Microsoft Edge" lub " and 3 more pages - Work - Microsoft Edge"
    t := RegExReplace(t, "i)(?:\s+(?:i|and)\s+\d+\s+(?:inne?\s+stron[ay]?|more\s+pages?))?(?:\s*[-–—]\s*[^-–—]+)?\s*[-–—]\s*Microsoft\s*Edge\s*$")
    ; Opera / Opera GX / Air / Chrome / Brave / Firefox (tylko sufiks na samym końcu, bez niszczenia tytułów filmów!)
    t := RegExReplace(t, "i)\s*[-–—]\s*(Opera(\s+(GX|Air))?|Google Chrome|Brave|Mozilla Firefox|Firefox Developer Edition)(?:\s*\([^)]*\)|\s*[-–—]\s*(?:Prywatne|Private|Incognito|InPrivate|Gość|Guest|Profil[^-–—]*|Profile[^-–—]*))?\s*$")
    ; Sufiksy stanu karty UIA (dźwięk, wyciszenie, przypięcie, grupa kart, uśpienie — z myślnikiem lub przecinkiem)
    Loop 4 {
        noweT := RegExReplace(t, "i)(?:\s*[-–—]\s*|,\s*)(Odtwarzanie\s+dźwięku|Audio\s+playing|Dźwięk\s+wyciszony|Audio\s+muted|Wyciszono|Muted|Przypięta(?:\s+karta)?|Pinned|Uśpiona(?:\s+karta)?|Sleeping|Karta\s+w\s+grupie.*|Tab\s+in\s+group.*|Część\s+grupy.*|Part\s+of\s+group.*)\s*$")
        if (noweT = t)
            break
        t := noweT
    }
    t := RegExReplace(t, "^\(\d+\)\s*")
    return Trim(t)
}

CzyNaYouTubeJestFilm(tytul, url := "") {
    u := StrLower(Trim(url))
    if (u != "" && (InStr(u, "youtube.com") || InStr(u, "youtu.be"))) {
        if (InStr(u, "/watch") || InStr(u, "/shorts/") || InStr(u, "/live/") || InStr(u, "/embed/") || InStr(u, "youtu.be/"))
            return true
        return false
    }

    t := OczyscTytulKarty(tytul)
    if (t = "" || StrLower(t) = "youtube")
        return false

    if !RegExMatch(t, "i)^(.*?)\s*[-–—]\s*YouTube$", &m)
        return false

    nazwa := StrLower(Trim(m[1]))
    if (nazwa = "")
        return false

    ; Strony YouTube bez odtwarzanego filmu (feed, subskrypcje, historia, wyniki, studio)
    static nieFilmy := Map(
        "home", 1, "główna", 1, "strona główna", 1,
        "subskrypcje", 1, "subscriptions", 1,
        "historia", 1, "history", 1,
        "shorts", 1, "biblioteka", 1, "library", 1,
        "do obejrzenia", 1, "watch later", 1,
        "polubione filmy", 1, "liked videos", 1,
        "na czasie", 1, "trending", 1, "explore", 1, "odkrywaj", 1,
        "youtube studio", 1, "twoje filmy", 1, "your videos", 1,
        "playlisty", 1, "playlists", 1, "wyniki wyszukiwania", 1, "search", 1,
        "powiadomienia", 1, "notifications", 1, "ustawienia", 1, "settings", 1
    )
    if nieFilmy.Has(nazwa)
        return false

    return true
}

PobierzCzasSek() {
    global qpcFreq
    cnt := 0
    DllCall("QueryPerformanceCounter", "int64*", &cnt)
    return cnt / qpcFreq
}

UstawSzybkiTimer(wlacz) {
    global szybkiTimerAktywny, hudFaza
    potrzebny := wlacz || (hudFaza != "idle")
    if (potrzebny && !szybkiTimerAktywny) {
        try DllCall("winmm\timeBeginPeriod", "uint", 1)
        szybkiTimerAktywny := true
    } else if (!potrzebny && szybkiTimerAktywny) {
        try DllCall("winmm\timeEndPeriod", "uint", 1)
        szybkiTimerAktywny := false
    }
}

KrokSprezyny(&pos, &vel, target, stiffness, damping, dt) {
    force := (target - pos) * stiffness
    vel := (vel + force * dt) * Exp(-damping * dt)
    pos += vel * dt
    if (Abs(target - pos) < 0.0015 && Abs(vel) < 0.01) {
        pos := target
        vel := 0.0
    }
}

PrzesunOknoSzybko(hwnd, x, y) {
    global lastWinY
    iy := Round(y)
    if (iy = lastWinY)
        return
    lastWinY := iy
    ; SWP_NOSIZE (0x1) | SWP_NOZORDER (0x4) | SWP_NOACTIVATE (0x10) = 0x15
    DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", Round(x), "int", iy, "int", 0, "int", 0, "uint", 0x0015)
}

UstawWarstweOkna(hwnd, wlacz) {
    global oknoWarstwaAktywna
    if (wlacz = oknoWarstwaAktywna)
        return
    fnGet := (A_PtrSize = 8) ? "GetWindowLongPtrW" : "GetWindowLongW"
    fnSet := (A_PtrSize = 8) ? "SetWindowLongPtrW" : "SetWindowLongW"
    ex := DllCall(fnGet, "ptr", hwnd, "int", -20, "ptr")
    noweEx := wlacz ? (ex | 0x80000) : (ex & ~0x80000)
    if (noweEx != ex)
        DllCall(fnSet, "ptr", hwnd, "int", -20, "ptr", noweEx, "ptr")
    oknoWarstwaAktywna := wlacz
}

UstawAlfaOknaSzybko(hwnd, alfa) {
    global lastWinAlpha, oknoWarstwaAktywna
    a := (alfa = "Off") ? 255 : Clamp(Round(alfa), 0, 255)
    if (a = lastWinAlpha && ((a < 255) = oknoWarstwaAktywna))
        return
    lastWinAlpha := a
    if (a < 255) {
        UstawWarstweOkna(hwnd, true)
        DllCall("SetLayeredWindowAttributes", "ptr", hwnd, "uint", 0, "uchar", a, "uint", 2)
    } else if oknoWarstwaAktywna {
        DllCall("SetLayeredWindowAttributes", "ptr", hwnd, "uint", 0, "uchar", 255, "uint", 2)
        UstawWarstweOkna(hwnd, false)
    }
}

UkryjHUDNatychmiast() {
    global hudGui, hudAlpha, hudSlide, hudSlideVel, hudFaza
    SetTimer(HudTick, 0)
    hudAlpha := 0.0
    hudSlide := 1.0
    hudSlideVel := 0.0
    hudFaza := "idle"
    if hudGui {
        try hudGui.Hide()
    }
    UstawSzybkiTimer(false)
}

PokazHUD(tekst, kolor := 0) {
    global optHud, hudGui, hudTekst, hudKolor, hudAlpha, hudSlide, hudSlideVel, hudLastTime, hudFaza, hudHoldDo

    if !optHud
        return

    if (kolor = 0) {
        pal := PobierzPaleteMotywu()
        kolor := pal.accent1
    }

    hudTekst := tekst
    hudKolor := kolor
    if (hudFaza = "idle" || hudFaza = "out") {
        hudSlide := 1.0
        hudSlideVel := 0.0
    }
    hudFaza := "in"
    hudLastTime := PobierzCzasSek()
    hudHoldDo := hudLastTime + 2.35

    if !hudGui {
        hudGui := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x80000 +E0x20 -DPIScale", "YT Nexus HUD")
    }

    UstawSzybkiTimer(true)
    RenderHUD()
    if !DllCall("IsWindowVisible", "ptr", hudGui.Hwnd)
        try hudGui.Show("NA")
    SetTimer(HudTick, 7)
}

ZwolnijBuforHUD() {
    global hudMemDC, hudMemBM, hudOldBM, pHudG, hudBufW, hudBufH, pHudPath, pHudBrush, pHudPen
    if pHudPath {
        try DllCall("gdiplus\GdipDeletePath", "ptr", pHudPath)
        pHudPath := 0
    }
    if pHudBrush {
        try DllCall("gdiplus\GdipDeleteBrush", "ptr", pHudBrush)
        pHudBrush := 0
    }
    if pHudPen {
        try DllCall("gdiplus\GdipDeletePen", "ptr", pHudPen)
        pHudPen := 0
    }
    if pHudG {
        try DllCall("gdiplus\GdipDeleteGraphics", "ptr", pHudG)
        pHudG := 0
    }
    if hudMemDC {
        if hudOldBM
            try DllCall("SelectObject", "ptr", hudMemDC, "ptr", hudOldBM)
        if hudMemBM
            try DllCall("DeleteObject", "ptr", hudMemBM)
        try DllCall("DeleteDC", "ptr", hudMemDC)
        hudMemDC := 0
        hudMemBM := 0
        hudOldBM := 0
    }
    hudBufW := 0
    hudBufH := 0
}

ZapewnijBuforHUD(screenDC, pw, ph) {
    global hudMemDC, hudMemBM, hudOldBM, pHudG, hudBufW, hudBufH, pHudPath, pHudBrush, pHudPen, scale
    static bi := Buffer(40, 0)

    if (hudMemDC && pHudG && pHudPath && pHudBrush && pHudPen && hudBufW = pw && hudBufH = ph)
        return true

    ZwolnijBuforHUD()
    hudMemDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    if !hudMemDC
        return false

    NumPut("uint", 40, bi, 0)
    NumPut("int", pw, bi, 4)
    NumPut("int", -ph, bi, 8)
    NumPut("ushort", 1, bi, 12)
    NumPut("ushort", 32, bi, 14)

    pBits := 0
    hudMemBM := DllCall("CreateDIBSection", "ptr", hudMemDC, "ptr", bi, "uint", 0, "ptr*", &pBits, "ptr", 0, "uint", 0, "ptr")
    if !hudMemBM {
        ZwolnijBuforHUD()
        return false
    }
    hudOldBM := DllCall("SelectObject", "ptr", hudMemDC, "ptr", hudMemBM, "ptr")

    DllCall("gdiplus\GdipCreateFromHDC", "ptr", hudMemDC, "ptr*", &pHudG)
    if !pHudG {
        ZwolnijBuforHUD()
        return false
    }
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", pHudG, "int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", pHudG, "int", 4)
    if (scale != 1.0)
        DllCall("gdiplus\GdipScaleWorldTransform", "ptr", pHudG, "float", scale, "float", scale, "int", 0)

    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &pHudPath)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &pHudBrush)
    DllCall("gdiplus\GdipCreatePen1", "uint", 0xFFFFFFFF, "float", 1.25, "int", 2, "ptr*", &pHudPen)
    hudBufW := pw
    hudBufH := ph
    return true
}

HudTick() {
    global hudGui, hudAlpha, hudSlide, hudSlideVel, hudLastTime, hudFaza, hudHoldDo

    if (!hudGui || hudFaza = "idle") {
        SetTimer(HudTick, 0)
        UstawSzybkiTimer(false)
        return
    }

    teraz := PobierzCzasSek()
    dt := Clamp(teraz - hudLastTime, 0.002, 0.033)
    hudLastTime := teraz

    if (hudFaza = "in") {
        KrokSprezyny(&hudSlide, &hudSlideVel, 0.0, 290.0, 22.0, dt)
        hudAlpha := Min(1.0, hudAlpha + dt * 6.4)
        if (hudAlpha >= 0.995 && Abs(hudSlide) < 0.004) {
            hudAlpha := 1.0
            hudSlide := 0.0
            hudSlideVel := 0.0
            hudFaza := "hold"
        }
    } else if (hudFaza = "hold") {
        if (teraz >= hudHoldDo) {
            hudFaza := "out"
            hudSlideVel := 0.0
        }
    } else if (hudFaza = "out") {
        KrokSprezyny(&hudSlide, &hudSlideVel, 1.0, 210.0, 20.0, dt)
        hudAlpha := Max(0.0, hudAlpha - dt * 4.8)
        if (hudAlpha <= 0.005) {
            hudAlpha := 0.0
            hudSlide := 1.0
            hudSlideVel := 0.0
            hudFaza := "idle"
            try hudGui.Hide()
            SetTimer(HudTick, 0)
            UstawSzybkiTimer(false)
            return
        }
    }

    RenderHUD()
}

RenderHUD() {
    global hudGui, hudTekst, hudKolor, hudAlpha, hudSlide, hudHoldDo, hudFaza, scale, czcionki, formaty, gdipLoaded
    global hudMemDC, pHudG, pHudPath, pHudBrush, pHudPen, renderWToku
    global fnGraphicsClear, fnCreateLineBrush, fnFillPath, fnDeleteBrush, fnSetPenColor, fnSetPenWidth, fnDrawPath
    global fnSetSolidFillColor, fnFillEllipse, fnDrawString
    static ptSrc := Buffer(8, 0), ptDst := Buffer(8, 0), sz := Buffer(8, 0), blend := Buffer(4, 0)
    static hPt1 := Buffer(8, 0), hPt2 := Buffer(8, 0), hRc := Buffer(16, 0)

    if (!hudGui || !gdipLoaded || renderWToku)
        return
    Critical("On")
    screenDC := 0
    try {
        pal := PobierzAktywnaPalete()
        lw := Clamp(Round(StrLen(hudTekst) * 7.8 + 74), 228, 464)
        lh := 44
        pw := Round(lw * scale)
        ph := Round(lh * scale)

        MonitorGetWorkArea(MonitorGetPrimary(), &wL, &wT, &wR, &wB)
        slideOffset := Round(hudSlide * 54 * scale)
        posX := wR - pw - Round(20 * scale) + slideOffset
        posY := wB - ph - Round(20 * scale)

        screenDC := DllCall("GetDC", "ptr", 0, "ptr")
        if !screenDC
            return
        if !ZapewnijBuforHUD(screenDC, pw, ph)
            return

        DllCall(fnGraphicsClear, "ptr", pHudG, "uint", 0x00000000)

        ; 100% odizolowane rysowanie HUD na prywatnych obiektach GDI+ (ZERO kolizji z pSharedPath w RenderUI!)
        WypelnijSciezkeZaokraglona(pHudPath, 2.0, 2.0, lw - 4.0, lh - 4.0, 15.0)
        NumPut("float", 2.0, "float", 2.0, hPt1)
        NumPut("float", lw - 2.0, "float", lh - 2.0, hPt2)
        pB1 := 0
        DllCall(fnCreateLineBrush, "ptr", hPt1, "ptr", hPt2,
            "uint", (0xEC << 24) | (pal.bg1 & 0xFFFFFF),
            "uint", (0xEC << 24) | (pal.bg2 & 0xFFFFFF), "int", 3, "ptr*", &pB1)
        if pB1 {
            DllCall(fnFillPath, "ptr", pHudG, "ptr", pB1, "ptr", pHudPath)
            DllCall(fnDeleteBrush, "ptr", pB1)
        }
        DllCall(fnSetPenColor, "ptr", pHudPen, "uint", (0xB8 << 24) | (hudKolor & 0xFFFFFF))
        DllCall(fnSetPenWidth, "ptr", pHudPen, "float", 1.25)
        DllCall(fnDrawPath, "ptr", pHudG, "ptr", pHudPen, "ptr", pHudPath)

        DllCall(fnSetSolidFillColor, "ptr", pHudBrush, "uint", (0x48 << 24) | (hudKolor & 0xFFFFFF))
        DllCall(fnFillEllipse, "ptr", pHudG, "ptr", pHudBrush, "float", 14.0, "float", 14.0, "float", 16.0, "float", 16.0)
        DllCall(fnSetSolidFillColor, "ptr", pHudBrush, "uint", hudKolor)
        DllCall(fnFillEllipse, "ptr", pHudG, "ptr", pHudBrush, "float", 18.0, "float", 18.0, "float", 8.0, "float", 8.0)

        NumPut("float", 34.0, "float", 2.0, "float", lw - 46.0, "float", lh - 7.0, hRc)
        DllCall(fnSetSolidFillColor, "ptr", pHudBrush, "uint", 0xFFF8FAFC)
        DllCall(fnDrawString, "ptr", pHudG, "wstr", hudTekst, "int", -1, "ptr", czcionki["pill"], "ptr", hRc, "ptr", formaty["leftM"], "ptr", pHudBrush)

        ; Ultra-płynny pasek czasu trwania na dole powiadomienia (prywatny pHudPath)
        pozostalo := Clamp((hudHoldDo - PobierzCzasSek()) / 2.35, 0.0, 1.0)
        if (hudFaza = "out")
            pozostalo := 0.0
        if (pozostalo > 0.005) {
            barW := Max(5.0, (lw - 28.0) * pozostalo)
            WypelnijSciezkeZaokraglona(pHudPath, 14.0, lh - 6.0, barW, 2.5, 1.25)
            NumPut("float", 14.0, "float", lh - 6.0, hPt1)
            NumPut("float", 14.0 + barW, "float", lh - 3.5, hPt2)
            pB2 := 0
            DllCall(fnCreateLineBrush, "ptr", hPt1, "ptr", hPt2,
                "uint", (0x95 << 24) | (hudKolor & 0xFFFFFF),
                "uint", (0xE8 << 24) | (MieszajKolor(hudKolor, 0xFFFFFFFF, 0.45) & 0xFFFFFF), "int", 3, "ptr*", &pB2)
            if pB2 {
                DllCall(fnFillPath, "ptr", pHudG, "ptr", pB2, "ptr", pHudPath)
                DllCall(fnDeleteBrush, "ptr", pB2)
            }
        }

        NumPut("int", posX, "int", posY, ptDst)
        NumPut("int", pw, "int", ph, sz)
        NumPut("uchar", 0, "uchar", 0, "uchar", Round(Clamp(hudAlpha, 0.0, 1.0) * 248), "uchar", 1, blend)

        DllCall("UpdateLayeredWindow", "ptr", hudGui.Hwnd, "ptr", screenDC, "ptr", ptDst, "ptr", sz,
            "ptr", hudMemDC, "ptr", ptSrc, "uint", 0, "ptr", blend, "uint", 2)
    } finally {
        if screenDC
            try DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
        Critical("Off")
    }
}

; ============================================================
; REJESTRACJA I NAGRYWANIE WŁASNYCH SKRÓTÓW
; ============================================================
BudujWzorzecHotkey(skrot) {
    ; Zamienia ogólny Alt ("!") na Lewy Alt ("<!") wyłącznie w prefiksie modyfikatorów,
    ; dzięki czemu Prawy Alt (AltGr) od polskich znaków NIGDY nie odpala żadnego skrótu!
    czysty := RegExReplace(skrot, "^\$+")
    if RegExMatch(czysty, "^((?:[<>]?[\^!+#])*)(.+)$", &m) {
        mods := StrReplace(StrReplace(m[1], "<!", "!"), ">!", "!")
        mods := StrReplace(mods, "!", "<!")
        return "$" . mods . m[2]
    }
    return "$" . czysty
}

NormalizujSkrotDoZapisu(skrot) {
    czysty := RegExReplace(skrot, "^\$+")
    if RegExMatch(czysty, "^((?:[<>]?[\^!+#])*)(.+)$", &m) {
        mods := StrReplace(StrReplace(m[1], "<!", "!"), ">!", "!")
        mods := StrReplace(StrReplace(mods, "<^", "^"), ">^", "^")
        return mods . m[2]
    }
    return czysty
}

CzySkrotKoliduje(cel, kandydat) {
    global skrotY, skrotR, skrotL, skrotStealth
    kLow := StrLower(NormalizujSkrotDoZapisu(kandydat))
    if (kLow = StrLower(skrotStealth))
        return true
    if (cel != "Y" && kLow = StrLower(skrotY))
        return true
    if (cel != "R" && kLow = StrLower(skrotR))
        return true
    if (cel != "L" && kLow = StrLower(skrotL))
        return true
    return false
}

ZarejestrujSkrotY(nowySkrot, stan) {
    global skrotY
    czysty := NormalizujSkrotDoZapisu(nowySkrot)
    try {
        Hotkey(BudujWzorzecHotkey(czysty), UruchomSkryptY, stan ? "On" : "Off")
        skrotY := czysty
    } catch {
        if !CzySkrotKoliduje("Y", "^!y") {
            skrotY := "^!y"
            try Hotkey(BudujWzorzecHotkey("^!y"), UruchomSkryptY, stan ? "On" : "Off")
        }
    }
}

ZarejestrujSkrotR(nowySkrot, stan) {
    global skrotR
    czysty := NormalizujSkrotDoZapisu(nowySkrot)
    try {
        Hotkey(BudujWzorzecHotkey(czysty), UruchomSkryptR, stan ? "On" : "Off")
        skrotR := czysty
    } catch {
        if !CzySkrotKoliduje("R", "^!r") {
            skrotR := "^!r"
            try Hotkey(BudujWzorzecHotkey("^!r"), UruchomSkryptR, stan ? "On" : "Off")
        }
    }
}

ZarejestrujSkrotL(nowySkrot, stan) {
    global skrotL
    czysty := NormalizujSkrotDoZapisu(nowySkrot)
    try {
        Hotkey(BudujWzorzecHotkey(czysty), UruchomSkryptL, stan ? "On" : "Off")
        skrotL := czysty
    } catch {
        if !CzySkrotKoliduje("L", "^!l") {
            skrotL := "^!l"
            try Hotkey(BudujWzorzecHotkey("^!l"), UruchomSkryptL, stan ? "On" : "Off")
        }
    }
}

RozpocznijNagrywanieSkrotu(cel) {
    global nagrywanieSkrotu, aktivnyHook, skrotY, skrotR, skrotL

    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()

    nagrywanieSkrotu := cel
    LogujZdarzenie("KEY", "Nagrywanie nowego skrótu dla " cel " — wciśnij kombinację...")
    try Hotkey(BudujWzorzecHotkey(skrotY), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotR), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotL), "Off")

    ih := InputHook("L0")
    ih.KeyOpt("{All}", "ES")
    ih.KeyOpt("{LCtrl}{RCtrl}{LAlt}{RAlt}{LShift}{RShift}{LWin}{RWin}", "-E-S")
    ih.OnEnd := ZakonczNagrywanieSkrotu
    aktivnyHook := ih
    ih.Start()
}

AnulujNagrywanieSkrotu() {
    global nagrywanieSkrotu, aktivnyHook, skrotY, skrotR, skrotL, aktywnyY, aktywnyR, aktywnyL
    if (nagrywanieSkrotu != "")
        LogujZdarzenie("ACT", "Anulowano nagrywanie skrótu " nagrywanieSkrotu)
    nagrywanieSkrotu := ""
    if aktivnyHook {
        try aktivnyHook.Stop()
        aktivnyHook := 0
    }
    ZarejestrujSkrotY(skrotY, aktywnyY)
    ZarejestrujSkrotR(skrotR, aktywnyR)
    ZarejestrujSkrotL(skrotL, aktywnyL)
}

ZakonczNagrywanieSkrotu(ih) {
    global nagrywanieSkrotu, aktivnyHook, skrotY, skrotR, skrotL, skrotStealth
    global aktywnyY, aktywnyR, aktywnyL

    cel := nagrywanieSkrotu
    nagrywanieSkrotu := ""
    aktivnyHook := 0

    if (cel = "")
        return

    klawisz := ih.EndKey
    if (klawisz = "" || klawisz = "Escape") {
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    if GetKeyState("RAlt", "P") {
        UstawStatusBazy("Nie używaj prawego Alt (AltGr) — kolizja z polskimi znakami", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("ERR", "Odrzucono prawy Alt (AltGr) — kolizja z polskimi znakami")
        PokazHUD("Użyj lewego Alt zamiast prawego (AltGr)", 0xFFF43F5E)
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    if (GetKeyState("LWin", "P") || GetKeyState("RWin", "P")) {
        UstawStatusBazy("Nie używaj klawisza Win — kolizja ze skrótami Windows", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("WARN", "Odrzucono klawisz Win — kolizja ze skrótami Windows")
        PokazHUD("Użyj Ctrl/Alt zamiast klawisza Win", 0xFFF43F5E)
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    if (StrLen(klawisz) = 1 && InStr("!^+#$<>", klawisz)) {
        UstawStatusBazy("Ten znak specjalny nie może być skrótem", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("WARN", "Odrzucono znak specjalny modyfikatora jako skrót")
        PokazHUD("Wybierz literę, cyfrę lub F1–F12", 0xFFF43F5E)
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    mCtrl := GetKeyState("LCtrl", "P") || GetKeyState("RCtrl", "P")
    mAlt := GetKeyState("LAlt", "P")
    mShift := GetKeyState("LShift", "P") || GetKeyState("RShift", "P")
    czyFunkcyjny := RegExMatch(klawisz, "^F\d{1,2}$")

    if (!czyFunkcyjny && !mCtrl && !mAlt) {
        UstawStatusBazy("Użyj Ctrl lub Alt (albo klawisza F1–F12)", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("WARN", "Nieprawidłowy skrót — użyj Ctrl/Alt (samo Shift blokuje pisanie) lub F1–F12")
        PokazHUD("Użyj Ctrl/Alt lub klawisza F1–F12", 0xFFF43F5E)
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    nowy := (mCtrl ? "^" : "") . (mAlt ? "!" : "") . (mShift ? "+" : "") . (StrLen(klawisz) = 1 ? StrLower(klawisz) : klawisz)

    if CzySkrotKoliduje(cel, nowy) {
        UstawStatusBazy("Ten skrót jest już zajęty", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("ERR", "Skrót " FormatujSkrot(nowy) " jest już zajęty")
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    ; Próbna rejestracja przed nadpisaniem starego skrótu
    celFn := (cel = "Y") ? UruchomSkryptY : ((cel = "R") ? UruchomSkryptR : UruchomSkryptL)
    try {
        Hotkey(BudujWzorzecHotkey(nowy), celFn, "Off")
    } catch {
        UstawStatusBazy("Windows odrzucił kombinację: " FormatujSkrot(nowy), 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -4000)
        LogujZdarzenie("ERR", "Nieobsługiwana kombinacja klawiszy: " FormatujSkrot(nowy))
        PokazHUD("Nieobsługiwana kombinacja klawiszy", 0xFFF43F5E)
        ZarejestrujSkrotY(skrotY, aktywnyY)
        ZarejestrujSkrotR(skrotR, aktywnyR)
        ZarejestrujSkrotL(skrotL, aktywnyL)
        return
    }

    if (cel = "Y") {
        skrotY := nowy
    } else if (cel = "R") {
        skrotR := nowy
    } else if (cel = "L") {
        skrotL := nowy
    }

    ZarejestrujSkrotY(skrotY, aktywnyY)
    ZarejestrujSkrotR(skrotR, aktywnyR)
    ZarejestrujSkrotL(skrotL, aktywnyL)
    ZapiszUstawienia()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    LogujZdarzenie("KEY", "Zmieniono skrót " cel " na: " FormatujSkrot(nowy))
    PokazHUD("Zapisano skrót " cel ": " FormatujSkrot(nowy), 0xFF34D399)
}

FormatujSkrot(skrot) {
    czesci := []
    if InStr(skrot, "^")
        czesci.Push("CTRL")
    if InStr(skrot, "!")
        czesci.Push("ALT")
    if InStr(skrot, "+")
        czesci.Push("SHIFT")
    baza := StrUpper(RegExReplace(skrot, "^[\^!+#$<>]+"))
    czesci.Push(baza)
    wynik := ""
    for i, c in czesci {
        wynik .= (i > 1 ? " + " : "") . c
    }
    return wynik
}

; ============================================================
; WSPÓLNA WYSZUKIWARKA KARTY DOCELOWEJ W PRZEGLĄDARCE (Y ORAZ L)
; ============================================================
UiaPobierzObiekt() {
    static uia := 0
    if !uia {
        try uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
    }
    return uia
}

UiaPobierzTypElementu(elemPtr) {
    ctrlType := 0
    try ComCall(21, elemPtr, "int*", &ctrlType)
    return ctrlType
}

UiaPobierzNazweElementu(elemPtr) {
    bstrPtr := 0
    wynik := ""
    try {
        ComCall(23, elemPtr, "ptr*", &bstrPtr)
        if bstrPtr {
            wynik := StrGet(bstrPtr, "UTF-16")
            DllCall("oleaut32\SysFreeString", "ptr", bstrPtr)
        }
    }
    return wynik
}

UiaCzyKartaZaznaczona(elemPtr) {
    static iidSel := 0
    if !iidSel {
        iidSel := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "wstr", "{a8efa66a-0fda-421a-9194-38021f3578ea}", "ptr", iidSel)
    }
    patPtr := 0
    isSel := 0
    try {
        ComCall(14, elemPtr, "int", 10010, "ptr", iidSel, "ptr*", &patPtr)
        if patPtr {
            try {
                ComCall(6, patPtr, "int*", &isSel)
            } finally {
                ObjRelease(patPtr)
            }
        }
    }
    return (isSel != 0)
}

UiaWybierzKarte(elemPtr) {
    static iidSel := 0, iidLeg := 0, iidInv := 0
    if !iidSel {
        iidSel := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "wstr", "{a8efa66a-0fda-421a-9194-38021f3578ea}", "ptr", iidSel)
        iidLeg := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "wstr", "{828055ad-355b-4435-86d5-3b51c14a9b1b}", "ptr", iidLeg)
        iidInv := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "wstr", "{fb377fbe-8ea6-46d5-9c73-6499642d3059}", "ptr", iidInv)
    }

    ; 1. IUIAutomationSelectionItemPattern::Select()
    patPtr := 0
    try {
        ComCall(14, elemPtr, "int", 10010, "ptr", iidSel, "ptr*", &patPtr)
        if patPtr {
            try {
                ComCall(3, patPtr)
                return true
            } finally {
                ObjRelease(patPtr)
            }
        }
    }

    ; 2. IUIAutomationLegacyIAccessiblePattern::DoDefaultAction()
    patPtr := 0
    try {
        ComCall(14, elemPtr, "int", 10018, "ptr", iidLeg, "ptr*", &patPtr)
        if patPtr {
            try {
                ComCall(4, patPtr)
                return true
            } finally {
                ObjRelease(patPtr)
            }
        }
    }

    ; 3. IUIAutomationInvokePattern::Invoke()
    patPtr := 0
    try {
        ComCall(14, elemPtr, "int", 10000, "ptr", iidInv, "ptr*", &patPtr)
        if patPtr {
            try {
                ComCall(3, patPtr)
                return true
            } finally {
                ObjRelease(patPtr)
            }
        }
    }

    return false
}

UiaZnajdzIPrzelaczKarte(hwnd, preferujFilmYT := false, dokladnaNazwa := "", zezwalajNaFallback := true) {
    wynik := { znaleziono: false, kroki: 0, startNazwa: "", liczbaKart: 0, maFallback: false }
    uia := UiaPobierzObiekt()
    if (!uia || !hwnd)
        return wynik

    walkerPtr := 0
    rootPtr := 0
    celPtr := 0
    fallbackPtr := 0
    stack := []

    try {
        ComCall(14, uia, "ptr*", &walkerPtr)
        if !walkerPtr
            return wynik
        ComCall(6, uia, "ptr", hwnd, "ptr*", &rootPtr)
        if !rootPtr
            return wynik

        stack.Push({ ptr: rootPtr, depth: 0 })
        rootPtr := 0

        tabCount := 0
        startIdx := 0
        startNazwa := ""
        celIdx := 0
        fallbackIdx := 0
        odwiedzone := 0
        dokladnaCzysta := (dokladnaNazwa != "") ? OczyscTytulKarty(dokladnaNazwa) : ""

        while (stack.Length > 0 && odwiedzone < 1500) {
            node := stack.Pop()
            curPtr := node.ptr
            curDepth := node.depth
            odwiedzone += 1
            zachowaj := false

            ctrlType := UiaPobierzTypElementu(curPtr)
            if (ctrlType = 50019) {
                ; UIA_TabItemControlTypeId (karta na pasku przeglądarki)
                tabCount += 1
                nazwaKarty := Trim(UiaPobierzNazweElementu(curPtr))

                if (startIdx = 0 && UiaCzyKartaZaznaczona(curPtr)) {
                    startIdx := tabCount
                    startNazwa := nazwaKarty
                }

                if (dokladnaNazwa != "") {
                    if (!celPtr && nazwaKarty != "") {
                        kartaCzysta := OczyscTytulKarty(nazwaKarty)
                        if (nazwaKarty = dokladnaNazwa || (dokladnaCzysta != "" && kartaCzysta = dokladnaCzysta)) {
                            celPtr := curPtr
                            celIdx := tabCount
                            zachowaj := true
                        } else if (!fallbackPtr && (InStr(nazwaKarty, dokladnaNazwa) = 1 || (dokladnaCzysta != "" && InStr(kartaCzysta, dokladnaCzysta) = 1))) {
                            fallbackPtr := curPtr
                            fallbackIdx := tabCount
                            zachowaj := true
                        }
                    }
                } else if (nazwaKarty != "" && CzyTytulDocelowejStrony(nazwaKarty)) {
                    if (preferujFilmYT && CzyTytulYouTube(nazwaKarty)) {
                        if CzyNaYouTubeJestFilm(nazwaKarty) {
                            if !celPtr {
                                celPtr := curPtr
                                celIdx := tabCount
                                zachowaj := true
                            }
                        } else if !fallbackPtr {
                            fallbackPtr := curPtr
                            fallbackIdx := tabCount
                            zachowaj := true
                        }
                    } else if !celPtr {
                        celPtr := curPtr
                        celIdx := tabCount
                        zachowaj := true
                    }
                }
            } else if (ctrlType != 50030 && ctrlType != 50009 && ctrlType != 50014 && ctrlType != 50017 && curDepth < 16) {
                ; Pomiń Document (50030), Menu (50009), ScrollBar (50014) i StatusBar (50017)
                dzieci := []
                childPtr := 0
                try ComCall(4, walkerPtr, "ptr", curPtr, "ptr*", &childPtr)
                while (childPtr && dzieci.Length < 200) {
                    dzieci.Push(childPtr)
                    nextPtr := 0
                    try ComCall(6, walkerPtr, "ptr", childPtr, "ptr*", &nextPtr)
                    childPtr := nextPtr
                }
                if childPtr
                    ObjRelease(childPtr)
                ; Wrzucamy od końca, żeby karty były przeglądane od lewej do prawej
                idxD := dzieci.Length
                while (idxD >= 1) {
                    stack.Push({ ptr: dzieci[idxD], depth: curDepth + 1 })
                    idxD -= 1
                }
            }

            if !zachowaj
                ObjRelease(curPtr)

            if (celPtr && (dokladnaNazwa != "" || startIdx > 0))
                break
        }

        wynik.liczbaKart := tabCount
        wynik.startNazwa := startNazwa
        wynik.maFallback := (fallbackPtr != 0)

        wybranyPtr := celPtr ? celPtr : (zezwalajNaFallback ? fallbackPtr : 0)
        wybranyIdx := celPtr ? celIdx : (zezwalajNaFallback ? fallbackIdx : 0)
        if !wybranyPtr
            return wynik

        staryTytul := PobierzTytul(hwnd)
        if !UiaWybierzKarte(wybranyPtr)
            return wynik

        startWait := A_TickCount
        while (A_TickCount - startWait < 380) {
            curTytul := PobierzTytul(hwnd)
            if (dokladnaNazwa != "") {
                if (curTytul != staryTytul)
                    break
            } else if CzyTytulDocelowejStrony(curTytul) {
                break
            }
            Sleep 10
        }

        poTytul := PobierzTytul(hwnd)
        czySukces := (dokladnaNazwa != "")
            ? (poTytul != staryTytul || InStr(poTytul, dokladnaNazwa) > 0)
            : CzyTytulDocelowejStrony(poTytul)

        if czySukces {
            wynik.znaleziono := true
            wynik.kroki := (startIdx > 0 && wybranyIdx > 0) ? (wybranyIdx - startIdx) : 0
        }
    } finally {
        for item in stack {
            if item.ptr
                try ObjRelease(item.ptr)
        }
        if rootPtr
            try ObjRelease(rootPtr)
        if celPtr
            try ObjRelease(celPtr)
        if fallbackPtr
            try ObjRelease(fallbackPtr)
        if walkerPtr
            try ObjRelease(walkerPtr)
    }
    return wynik
}

WyslijZmianeKartyZPrzelamaniem(hwnd, kierunek := "next", proc := "", maxWait := 360) {
    if !WinActive(hwnd)
        AktywujOkno(hwnd)

    klaw := (kierunek = "prev") ? "{Ctrl down}{PgUp}{Ctrl up}" : "{Ctrl down}{PgDn}{Ctrl up}"
    staryTytul := PobierzTytul(hwnd)

    SendEvent klaw
    start := A_TickCount
    while (PobierzTytul(hwnd) = staryTytul && (A_TickCount - start < maxWait))
        Sleep 5

    nowyTytul := PobierzTytul(hwnd)
    if (nowyTytul != staryTytul)
        return { zmieniono: true, tytul: nowyTytul, kroki: 1 }

    ; Jeśli strona na karcie (np. Arkusze Google, PDF, iframe, aplikacja WWW) przechwyciła Ctrl+PgDn/PgUp:
    ; przenieś fokus na pasek adresu przeglądarki (Ctrl+L) i ponów skrót zmiany karty
    if !WinActive(hwnd)
        AktywujOkno(hwnd)
    SendEvent "{Ctrl down}l{Ctrl up}"
    Sleep 35
    SendEvent klaw

    start := A_TickCount
    while (PobierzTytul(hwnd) = staryTytul && (A_TickCount - start < 240))
        Sleep 5

    nowyTytul := PobierzTytul(hwnd)
    if (nowyTytul != staryTytul)
        return { zmieniono: true, tytul: nowyTytul, kroki: 1 }

    ; Druga próba ucieczki z fokusu strony przez F6 (pasek narzędzi przeglądarki)
    if (kierunek = "next") {
        SendEvent "{F6}"
        Sleep 35
        SendEvent klaw

        start := A_TickCount
        while (PobierzTytul(hwnd) = staryTytul && (A_TickCount - start < 200))
            Sleep 5

        nowyTytul := PobierzTytul(hwnd)
        if (nowyTytul != staryTytul)
            return { zmieniono: true, tytul: nowyTytul, kroki: 1 }
    }

    ; Trzecia próba (Chrome / Edge / Brave / Firefox): Ctrl+Tab / Ctrl+Shift+Tab nie może zostać zablokowane przez stronę WWW
    if (proc != "opera.exe") {
        SendEvent (kierunek = "prev") ? "{Ctrl down}{Shift down}{Tab}{Shift up}{Ctrl up}" : "{Ctrl down}{Tab}{Ctrl up}"

        start := A_TickCount
        while (PobierzTytul(hwnd) = staryTytul && (A_TickCount - start < 220))
            Sleep 5

        nowyTytul := PobierzTytul(hwnd)
        if (nowyTytul != staryTytul)
            return { zmieniono: true, tytul: nowyTytul, kroki: 1 }
    }

    return { zmieniono: false, tytul: nowyTytul, kroki: 0 }
}

CzyWykrytoPelnyCyklKart(odwiedzone) {
    n := odwiedzone.Length
    if (n < 6)
        return false

    ; Dla małych okien (2-3 karty) wymagamy 3 pełnych powtórzeń, żeby układ A,B,C,A,B,C,YT nie przerwał na 6. karcie
    Loop 2 {
        p := A_Index + 1 ; p = 2 lub 3
        if (n >= p * 3) {
            pasuje := true
            Loop (p * 2) {
                if (odwiedzone[n - p * 2 + A_Index] != odwiedzone[n - p * 3 + A_Index]) {
                    pasuje := false
                    break
                }
            }
            if pasuje
                return true
        }
    }

    ; Dla większych okien (4+ karty): sprawdź czy ostatnie 4 tytuły dokładnie powtarzają początkowe 4 karty
    if (n >= 8) {
        if (odwiedzone[n - 3] = odwiedzone[1]
            && odwiedzone[n - 2] = odwiedzone[2]
            && odwiedzone[n - 1] = odwiedzone[3]
            && odwiedzone[n] = odwiedzone[4]) {
            return true
        }
    }
    return false
}

ZnajdzIPrzelaczNaCelWPrzegladarce(okna, bylWPrzegl, startOkno, preferujFilmYT := false) {
    wynik := { znaleziono: false, przelaczono: false, ytOkno: 0, krokiDoYT: 0, startowaKartaTytul: "", metoda: "" }
    zminimalizowane := Map()
    fallbackOkno := 0

    ; 1. Natychmiastowy przeskok, jeśli docelowa karta (z włączonym filmem dla YT) jest już na wierzchu
    for hwnd in okna {
        tyt := PobierzTytul(hwnd)
        if CzyTytulDocelowejStrony(tyt) {
            if (preferujFilmYT && CzyTytulYouTube(tyt) && !CzyNaYouTubeJestFilm(tyt)) {
                if !fallbackOkno
                    fallbackOkno := hwnd
                continue
            }
            byloAktywne := WinActive(hwnd)
            byloMin := CzyZminimalizowane(hwnd)
            if AktywujOkno(hwnd) {
                if byloMin
                    zminimalizowane[hwnd] := true
                wynik.ytOkno := hwnd
                wynik.krokiDoYT := 0
                wynik.znaleziono := true
                wynik.przelaczono := !byloAktywne
                wynik.metoda := "Aktywna"
                return wynik
            }
        }
    }

    ; 2. Bezpośredni skok przez UI Automation paska kart + pancerny fallback klawiaturowy
    for hwnd in okna {
        byloMin := CzyZminimalizowane(hwnd)
        if !AktywujOkno(hwnd)
            continue
        if byloMin
            zminimalizowane[hwnd] := true

        proc := ""
        try proc := StrLower(WinGetProcessName(hwnd))

        poczatkowyTytul := PobierzTytul(hwnd)
        if CzyTytulDocelowejStrony(poczatkowyTytul) {
            if !(preferujFilmYT && CzyTytulYouTube(poczatkowyTytul) && !CzyNaYouTubeJestFilm(poczatkowyTytul)) {
                wynik.ytOkno := hwnd
                wynik.krokiDoYT := 0
                wynik.znaleziono := true
                wynik.przelaczono := true
                wynik.metoda := "Aktywna"
                return wynik
            } else if !fallbackOkno {
                fallbackOkno := hwnd
            }
        }

        ; 2a. Natychmiastowe wyszukiwanie i przełączenie karty przez UIA (omija przechwytywanie Ctrl+PgDn i limit kart)
        uiaWyn := UiaZnajdzIPrzelaczKarte(hwnd, preferujFilmYT, "", !preferujFilmYT)
        if uiaWyn.znaleziono {
            wynik.ytOkno := hwnd
            wynik.krokiDoYT := uiaWyn.kroki
            wynik.startowaKartaTytul := uiaWyn.startNazwa
            wynik.znaleziono := true
            wynik.przelaczono := true
            wynik.metoda := "UIA"
            return wynik
        }
        if (uiaWyn.maFallback && !fallbackOkno)
            fallbackOkno := hwnd

        ; 2b. Fallback klawiaturowy (pomiń, gdy UIA potwierdziło dokładnie 1 kartę w oknie)
        odwiedzone := [poczatkowyTytul]
        brakZmiany := 0
        kroki := 0
        limitKart := (uiaWyn.liczbaKart = 1) ? 0 : Max(100, uiaWyn.liczbaKart + 8)

        Loop limitKart {
            maxWait := (brakZmiany = 0) ? 380 : 220
            ruch := WyslijZmianeKartyZPrzelamaniem(hwnd, "next", proc, maxWait)
            kroki += ruch.kroki
            nowyTytul := ruch.tytul

            if (ruch.zmieniono && CzyTytulTymczasowy(nowyTytul)) {
                startLad := A_TickCount
                while (CzyTytulTymczasowy(PobierzTytul(hwnd)) && (A_TickCount - startLad < 350))
                    Sleep 10
                nowyTytul := PobierzTytul(hwnd)
            }

            if CzyTytulDocelowejStrony(nowyTytul) {
                if (preferujFilmYT && CzyTytulYouTube(nowyTytul) && !CzyNaYouTubeJestFilm(nowyTytul)) {
                    if !fallbackOkno
                        fallbackOkno := hwnd
                } else {
                    wynik.ytOkno := hwnd
                    wynik.krokiDoYT := kroki
                    wynik.startowaKartaTytul := uiaWyn.startNazwa
                    wynik.znaleziono := true
                    wynik.przelaczono := true
                    wynik.metoda := "Klawiatura"
                    return wynik
                }
            }

            if !ruch.zmieniono {
                brakZmiany += 1
                if (brakZmiany >= 2)
                    break
            } else {
                brakZmiany := 0
                odwiedzone.Push(nowyTytul)
                if CzyWykrytoPelnyCyklKart(odwiedzone)
                    break
            }
        }

        ; Jeśli nie znaleziono w tym oknie, wróć na początkową kartę (UIA lub Ctrl+PgUp z przełamaniem)
        if (kroki > 0 && poczatkowyTytul != "" && PobierzTytul(hwnd) != poczatkowyTytul) {
            powrotUia := (uiaWyn.startNazwa != "") ? UiaZnajdzIPrzelaczKarte(hwnd, false, uiaWyn.startNazwa) : { znaleziono: false }
            if !powrotUia.znaleziono {
                brakCofniecia := 0
                Loop Min(kroki, 100) {
                    if (PobierzTytul(hwnd) = poczatkowyTytul)
                        break
                    cof := WyslijZmianeKartyZPrzelamaniem(hwnd, "prev", proc, 200)
                    if !cof.zmieniono {
                        brakCofniecia += 1
                        if (brakCofniecia >= 3)
                            break
                    } else {
                        brakCofniecia := 0
                    }
                }
            }
        }

        if zminimalizowane.Has(hwnd) {
            try WinMinimize(hwnd)
            zminimalizowane.Delete(hwnd)
        }
    }

    ; Jeśli w żadnym oknie nie było filmu YT, użyj zapamiętanego okna ze stroną główną YT jako fallbacku
    if (fallbackOkno && WinExist(fallbackOkno) && AktywujOkno(fallbackOkno)) {
        if !CzyTytulDocelowejStrony(PobierzTytul(fallbackOkno)) {
            fbUia := UiaZnajdzIPrzelaczKarte(fallbackOkno, false, "", true)
            if fbUia.znaleziono {
                wynik.krokiDoYT := fbUia.kroki
                wynik.startowaKartaTytul := fbUia.startNazwa
            }
        }
        if CzyTytulDocelowejStrony(PobierzTytul(fallbackOkno)) {
            wynik.ytOkno := fallbackOkno
            wynik.znaleziono := true
            wynik.przelaczono := true
            wynik.metoda := "Fallback"
            return wynik
        }
    }

    if (bylWPrzegl && startOkno && WinExist(startOkno) && !WinActive(startOkno)) {
        AktywujOkno(startOkno)
    }

    return wynik
}

; ============================================================
; SKRÓTY 1 I 3: SZYBKI SKOK (Y) + BLOKADA 1-KLIK (L)
; ============================================================
UruchomSkryptY(*) => WykonajPrzelacznikPrzegladarki("Y")
UruchomSkryptL(*) => WykonajPrzelacznikPrzegladarki("L")

CzyToOknoNexus(hwnd) {
    global okno
    return hwnd && (hwnd = okno.Hwnd)
}

ZastosujGlosnoscBlokadyL(stan) {
    global optGlosnosc20
    if !optGlosnosc20
        return
    docVol := PobierzDocelowaGlosnosc()
    if !stan.zapisanoGlosnosc {
        try {
            stan.staraGlosnosc := SoundGetVolume()
            stan.byloWyciszone := SoundGetMute()
            stan.zapisanoGlosnosc := true
        }
    }
    UstawGlosnoscPlynnie(docVol, 160, false)
    LogujZdarzenie("ACT", "Ustawiono głośność: " docVol "%")
}

CofnijPrzelaczenieKartyPoBledzie(stan, celHwnd, aktywnePrzed) {
    if (celHwnd && WinExist(celHwnd)) {
        if (stan.trybPowrotu = "karta_przegl") {
            wroconoUia := false
            if (stan.startowaKartaTytul != "") {
                powUia := UiaZnajdzIPrzelaczKarte(celHwnd, false, stan.startowaKartaTytul)
                wroconoUia := powUia.znaleziono
            }
            if (!wroconoUia && stan.krokiPowrotu != 0) {
                procCel := ""
                try procCel := StrLower(WinGetProcessName(celHwnd))
                kierPowr := (stan.krokiPowrotu > 0) ? "prev" : "next"
                Loop Min(Abs(stan.krokiPowrotu), 100) {
                    WyslijZmianeKartyZPrzelamaniem(celHwnd, kierPowr, procCel, 200)
                }
            }
        } else if (stan.trybPowrotu = "okno_przegl") {
            if (stan.startoweOknoPrzegl && WinExist(stan.startoweOknoPrzegl))
                AktywujOkno(stan.startoweOknoPrzegl)
        } else if (stan.trybPowrotu = "minimalizuj") {
            MinimalizujOkno(celHwnd)
            if (aktywnePrzed && !CzyToOknoNexus(aktywnePrzed) && WinExist(aktywnePrzed))
                try WinActivate(aktywnePrzed)
        }
    }
    stan.krokiPowrotu := 0
    stan.startowaKartaTytul := ""
    stan.trybPowrotu := "minimalizuj"
}

PrzywrocOknoNexusPoPowrocie(czyByloOtwarte, czyBylWNexusie, oknoDoAktywacji := 0) {
    global okno, oknoOtwarte, oknoZminimalizowane
    if !czyByloOtwarte
        return
    if (oknoOtwarte && !oknoZminimalizowane) {
        if czyBylWNexusie {
            try WinActivate(okno.Hwnd)
        } else if (oknoDoAktywacji && oknoDoAktywacji != okno.Hwnd && WinExist(oknoDoAktywacji)) {
            try WinActivate(oknoDoAktywacji)
        }
        return
    }
    if czyBylWNexusie {
        PokazOknoPlynnie(true)
    } else {
        PokazOknoPlynnie(false)
        if (oknoDoAktywacji && oknoDoAktywacji != okno.Hwnd && WinExist(oknoDoAktywacji))
            try WinActivate(oknoDoAktywacji)
    }
}

WykonajPrzelacznikPrzegladarki(tryb) {
    global okno, oknoOtwarte, oknoZminimalizowane, aktywnyY, aktywnyL, skrotY, skrotL, stanYT
    global optGlosnosc20, optFullscreen, optSpotify, optCelStrona, optPrzegladarka, optChowajPoSkoku

    czyBlokada := (tryb = "L")
    stan := stanYT[tryb]
    czyAktywny := czyBlokada ? aktywnyL : aktywnyY
    skrot := czyBlokada ? skrotL : skrotY

    if (!czyAktywny || stan.wTrakcie)
        return
    stan.wTrakcie := true
    LogujZdarzenie("KEY", "Skrót " tryb " (" FormatujSkrot(skrot) ") — cel: " optCelStrona)

    try {
        SetWinDelay 0
        SetKeyDelay 10, 15
        CzekajNaZwolnienieSkrotu(skrot)

        if !(czyBlokada ? aktywnyL : aktywnyY)
            return

        bylWNexusie := CzyToOknoNexus(WinExist("A"))
        byloOknoNexusOtwarte := (oknoOtwarte && !oknoZminimalizowane)
        if optChowajPoSkoku {
            if oknoOtwarte
                SchowajDoTla(true)
            if bylWNexusie
                Sleep 30
        }

        aktywne := WinExist("A")
        if CzyToOknoNexus(aktywne)
            aktywne := 0
        bylWPrzegl := (aktywne && CzyToObslugiwanaPrzegladarka(aktywne))

        ; FAZA POWROTU (2. kliknięcie)
        maCoPrzywrocicL := (stan.celOkno && WinExist(stan.celOkno))
            || (stan.poprzednieOkno && WinExist(stan.poprzednieOkno))
            || stan.zapisanoGlosnosc
            || (stan.audioZatrzymane != "")

        if (czyBlokada && stan.jestNaYT && !maCoPrzywrocicL) {
            stan.jestNaYT := false
            stan.celOkno := 0
            stan.zminimalizowanoAktywne := false
        }

        czyFazaPowrotu := czyBlokada
            ? stan.jestNaYT
            : (stan.jestNaYT && CzyOknoToPrzegladarkaDocelowa(aktywne))

        if czyFazaPowrotu {
            celHwnd := (stan.celOkno && WinExist(stan.celOkno)) ? stan.celOkno : aktywne

            if (celHwnd && CzyToObslugiwanaPrzegladarka(celHwnd) && !stan.zminimalizowanoAktywne) {
                if !WinActive(celHwnd)
                    AktywujOkno(celHwnd)

                if (!czyBlokada && stan.celByloWideo && CzyOknoToPrzegladarkaDocelowa(celHwnd)) {
                    WyjdzZPolaTekstowego()
                    SendEvent (stan.celKlawiszPlay != "" ? stan.celKlawiszPlay : "k")
                    Sleep 40
                }

                WyjdzZFullscreenuInteligentnie(celHwnd, stan.celTrybFs)

                if (stan.trybPowrotu = "karta_przegl") {
                    wroconoUia := false
                    if (stan.startowaKartaTytul != "") {
                        powUia := UiaZnajdzIPrzelaczKarte(celHwnd, false, stan.startowaKartaTytul)
                        wroconoUia := powUia.znaleziono
                    }
                    if (!wroconoUia && stan.krokiPowrotu != 0) {
                        procCel := ""
                        try procCel := StrLower(WinGetProcessName(celHwnd))
                        kierPowr := (stan.krokiPowrotu > 0) ? "prev" : "next"
                        Loop Min(Abs(stan.krokiPowrotu), 100) {
                            WyslijZmianeKartyZPrzelamaniem(celHwnd, kierPowr, procCel, 200)
                        }
                    }
                } else if (stan.trybPowrotu = "okno_przegl") {
                    if (stan.startoweOknoPrzegl && WinExist(stan.startoweOknoPrzegl))
                        AktywujOkno(stan.startoweOknoPrzegl)
                } else if (stan.trybPowrotu = "minimalizuj") {
                    MinimalizujOkno(celHwnd)
                }
            }

            if stan.zapisanoGlosnosc {
                if (stan.staraGlosnosc >= 0)
                    UstawGlosnoscPlynnie(stan.staraGlosnosc, 160, stan.byloWyciszone)
                else
                    try SoundSetMute(stan.byloWyciszone)
                stan.zapisanoGlosnosc := false
            }

            if ((stan.trybPowrotu = "minimalizuj" || stan.zminimalizowanoAktywne)
                && stan.poprzednieOkno && stan.poprzednieOkno != okno.Hwnd && WinExist(stan.poprzednieOkno)) {
                if CzyZminimalizowane(stan.poprzednieOkno) {
                    try WinRestore(stan.poprzednieOkno)
                    Sleep 50
                }
                if !WinActive(stan.poprzednieOkno) {
                    try WinActivate(stan.poprzednieOkno)
                }
            }

            if (stan.audioZatrzymane != "") {
                Sleep 50
                WznowAudioJesliZatrzymane(stan.audioZatrzymane)
                stan.audioZatrzymane := ""
            }

            przywrocNexus := stan.przywrocOknoNexus
            bylWNex := stan.bylWNexusie
            docAktyw := (stan.trybPowrotu = "okno_przegl" && stan.startoweOknoPrzegl) ? stan.startoweOknoPrzegl : (stan.trybPowrotu = "minimalizuj" ? stan.poprzednieOkno : 0)

            stan.jestNaYT := false
            stan.celOkno := 0
            stan.poprzednieOkno := 0
            stan.zminimalizowanoAktywne := false
            stan.krokiPowrotu := 0
            stan.startowaKartaTytul := ""
            stan.przywrocOknoNexus := false
            stan.bylWNexusie := false
            stan.trybPowrotu := "minimalizuj"
            LogujZdarzenie("ACT", "Powrót ze skrótu " tryb " — przywrócono stan sprzed skoku")
            PrzywrocOknoNexusPoPowrocie(przywrocNexus, bylWNex, docAktyw)
            return
        }

        ; FAZA WEJŚCIA (1. kliknięcie)
        stan.startoweOknoPrzegl := bylWPrzegl ? aktywne : 0
        stan.zminimalizowanoAktywne := false
        stan.celOkno := 0
        stan.przywrocOknoNexus := optChowajPoSkoku ? false : byloOknoNexusOtwarte
        stan.bylWNexusie := bylWNexusie

        if (aktywne && !bylWPrzegl && !CzyToOknoNexus(aktywne))
            stan.poprzednieOkno := aktywne
        else
            stan.poprzednieOkno := 0

        okna := PobierzOknaPrzegladarki()

        if (okna.Length = 0) {
            if czyBlokada {
                if (optSpotify && stan.audioZatrzymane = "")
                    stan.audioZatrzymane := ZatrzymajAudioJesliGra()
                ZastosujGlosnoscBlokadyL(stan)
                if (aktywne && !CzyToOknoNexus(aktywne)) {
                    MinimalizujOkno(aktywne)
                    stan.zminimalizowanoAktywne := true
                }
                stan.trybPowrotu := "minimalizuj"
                stan.jestNaYT := true
                ZablokujEkranBezpiecznie(skrot)
                return
            }
            stan.jestNaYT := false
            stan.przywrocOknoNexus := false
            stan.bylWNexusie := false
            LogujZdarzenie("ERR", "Brak otwartej przeglądarki (" NazwaPrzegladarki(optPrzegladarka) ")")
            PokazHUD("Brak otwartej przeglądarki (" NazwaPrzegladarki(optPrzegladarka) ")", 0xFFF43F5E)
            PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
            return
        }

        preferujFilmYT := (!czyBlokada && WyciagnijKluczStrony(optCelStrona) = "youtube")
        szuk := ZnajdzIPrzelaczNaCelWPrzegladarce(okna, bylWPrzegl, stan.startoweOknoPrzegl, preferujFilmYT)

        if szuk.znaleziono {
            stan.startowaKartaTytul := szuk.startowaKartaTytul
            if !bylWPrzegl {
                stan.trybPowrotu := "minimalizuj"
                stan.krokiPowrotu := 0
            } else if (szuk.ytOkno != stan.startoweOknoPrzegl) {
                stan.trybPowrotu := "okno_przegl"
                stan.krokiPowrotu := 0
            } else if (szuk.krokiDoYT != 0 || szuk.startowaKartaTytul != "") {
                stan.trybPowrotu := "karta_przegl"
                stan.krokiPowrotu := szuk.krokiDoYT
            } else {
                stan.trybPowrotu := "zostan"
                stan.krokiPowrotu := 0
            }

            if szuk.przelaczono
                Sleep 120

            terazAktywne := WinExist("A")
            if (!CzyOknoToPrzegladarkaDocelowa(terazAktywne) && szuk.ytOkno && WinExist(szuk.ytOkno)) {
                AktywujOkno(szuk.ytOkno)
                Sleep 35
                terazAktywne := WinExist("A")
                if !CzyOknoToPrzegladarkaDocelowa(terazAktywne)
                    terazAktywne := szuk.ytOkno
            }
            if CzyOknoToPrzegladarkaDocelowa(terazAktywne) {
                tytulKarty := PobierzTytul(terazAktywne)
                urlKarty := OdczytajUrlZPrzegladarkiUIA(terazAktywne)
                akcja := AnalizujWlasciwosciStrony(tytulKarty, urlKarty)

                ; Sprawdzenie: jeśli to YouTube, ale nie jest otwarty żaden film (np. strona główna / feed)
                czyYTBezFilmu := CzyTytulYouTube(tytulKarty) && !CzyNaYouTubeJestFilm(tytulKarty, urlKarty)
                if czyYTBezFilmu {
                    if !czyBlokada {
                        CofnijPrzelaczenieKartyPoBledzie(stan, terazAktywne, aktywne)
                        stan.jestNaYT := false
                        stan.przywrocOknoNexus := false
                        stan.bylWNexusie := false
                        LogujZdarzenie("ERR", "Brak włączonego filmu na YouTube — włącz film, aby kontynuować!")
                        PokazHUD("Włącz film na YouTube, aby kontynuować!", 0xFFF43F5E)
                        PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
                        return
                    } else {
                        LogujZdarzenie("WARN", "YouTube bez otwartego filmu — blokuję ekran bez odtwarzacza")
                    }
                }

                stan.celOkno := terazAktywne
                stan.celTrybFs := (optFullscreen && !czyYTBezFilmu) ? akcja.fullscreen : "none"
                stan.celByloWideo := akcja.odtworzK && !czyYTBezFilmu
                stan.celKlawiszPlay := akcja.HasOwnProp("klawiszPlay") && akcja.klawiszPlay != "" ? akcja.klawiszPlay : "k"

                if (optSpotify && (czyBlokada || akcja.pauzaAudio) && stan.audioZatrzymane = "") {
                    stan.audioZatrzymane := ZatrzymajAudioJesliGra()
                    if (stan.audioZatrzymane != "")
                        LogujZdarzenie("ACT", "Wstrzymano audio (" stan.audioZatrzymane ")")
                }

                if (optGlosnosc20 && (czyBlokada || akcja.ustawGlosnosc)) {
                    docVol := PobierzDocelowaGlosnosc()
                    if !stan.zapisanoGlosnosc {
                        try {
                            stan.staraGlosnosc := SoundGetVolume()
                            stan.byloWyciszone := SoundGetMute()
                            stan.zapisanoGlosnosc := true
                        }
                    }
                    UstawGlosnoscPlynnie(docVol, 160, false)
                    LogujZdarzenie("ACT", "Ustawiono głośność: " docVol "%")
                }

                potrzebnyKlawiszStrony := (!czyBlokada && akcja.odtworzK && !czyYTBezFilmu) || (optFullscreen && !czyYTBezFilmu && akcja.fullscreen = "f")
                if potrzebnyKlawiszStrony
                    WyjdzZPolaTekstowego()

                if (!czyBlokada && akcja.odtworzK && !czyYTBezFilmu) {
                    SendEvent stan.celKlawiszPlay
                }

                if akcja.maksymalizuj {
                    try {
                        if (WinGetMinMax(terazAktywne) = 0)
                            WinMaximize(terazAktywne)
                    }
                }

                if (optFullscreen && !czyYTBezFilmu) {
                    Sleep 70
                    WejdzWFullscreenInteligentnie(terazAktywne, akcja.fullscreen, 2)
                }

                stan.jestNaYT := true

                if czyBlokada {
                    LogujZdarzenie("ACT", "Blokada ekranu Windows (1-klik)")
                    ZablokujEkranBezpiecznie(skrot)
                } else {
                    LogujZdarzenie("OK", "Przełączono na " optCelStrona " (" akcja.kategoria " • " szuk.metoda ")")
                }
            } else {
                if czyBlokada {
                    if (optSpotify && stan.audioZatrzymane = "")
                        stan.audioZatrzymane := ZatrzymajAudioJesliGra()
                    ZastosujGlosnoscBlokadyL(stan)
                    if (aktywne && !CzyToOknoNexus(aktywne)) {
                        MinimalizujOkno(aktywne)
                        stan.zminimalizowanoAktywne := true
                    }
                    stan.jestNaYT := true
                    ZablokujEkranBezpiecznie(skrot)
                } else {
                    stan.jestNaYT := false
                }
            }
        } else {
            if czyBlokada {
                if (optSpotify && stan.audioZatrzymane = "")
                    stan.audioZatrzymane := ZatrzymajAudioJesliGra()
                ZastosujGlosnoscBlokadyL(stan)
                if (!bylWPrzegl && aktywne && !CzyToOknoNexus(aktywne) && WinExist(aktywne)) {
                    MinimalizujOkno(aktywne)
                    stan.zminimalizowanoAktywne := true
                }
                stan.trybPowrotu := "minimalizuj"
                stan.jestNaYT := true
                ZablokujEkranBezpiecznie(skrot)
            } else {
                stan.jestNaYT := false
                stan.przywrocOknoNexus := false
                stan.bylWNexusie := false
                if (!bylWPrzegl && aktywne && aktywne != okno.Hwnd && WinExist(aktywne)) {
                    try WinActivate(aktywne)
                }
                LogujZdarzenie("ERR", "Nie znaleziono otwartej karty: " optCelStrona)
                PokazHUD("Nie znaleziono karty: " optCelStrona, 0xFFFBBF24)
                PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
            }
        }
    } finally {
        stan.wTrakcie := false
    }
}

ZablokujEkranBezpiecznie(skrot) {
    CzekajNaZwolnienieSkrotu(skrot)
    Sleep 80
    DllCall("user32\LockWorkStation")
}

; ============================================================
; SKRÓT 2: LOSOWY MOMENT YT (MULTI-PRZEGLĄDARKA + HUD)
; ============================================================
PrzywrocAudioPoBledzieR() {
    global r_zapisanoGlosnosc, r_staraGlosnosc, r_byloWyciszone, r_audioZatrzymane
    if r_zapisanoGlosnosc {
        if (r_staraGlosnosc >= 0)
            UstawGlosnoscPlynnie(r_staraGlosnosc, 250, r_byloWyciszone)
        else
            try SoundSetMute(r_byloWyciszone)
        r_zapisanoGlosnosc := false
    }
    if (r_audioZatrzymane != "") {
        WznowAudioJesliZatrzymane(r_audioZatrzymane)
        r_audioZatrzymane := ""
    }
}

UruchomSkryptR(*) {
    global okno, oknoOtwarte, oknoZminimalizowane, aktywnyR, skrotR, bazaLista, bazaIndex, optTrybLosowania, poleLink
    global optZakresMin, optZakresMax, optPominIntro, optPominOutro
    global r_poprzednieOkno, r_jestNaYT, r_wTrakcie, r_przywrocOknoNexus, r_bylWNexusie
    global r_staraGlosnosc, r_byloWyciszone, r_zapisanoGlosnosc, r_audioZatrzymane
    global r_trybPowrotu, r_startoweOknoPrzegl
    global r_ostatniaSekunda, r_ostatniFilmId, r_ostatniSkokStr
    global optGlosnosc20, optFullscreen, optSpotify, optChowajPoSkoku

    if (!aktywnyR || r_wTrakcie)
        return
    r_wTrakcie := true
    LogujZdarzenie("KEY", "Skrót R (" FormatujSkrot(skrotR) ") — Losowy moment YT")

    try {
        SetWinDelay 0
        SetKeyDelay 10, 15
        CzekajNaZwolnienieSkrotu(skrotR)

        if !aktywnyR
            return

        wpisanyLink := Trim(poleLink.Value)
        if (wpisanyLink != "" && WyciagnijIdYouTube(wpisanyLink) != "") {
            aktywnyFilmPrzed := PobierzAktywnyFilm()
            if (!aktywnyFilmPrzed || aktywnyFilmPrzed.id != WyciagnijIdYouTube(wpisanyLink))
                DodajLubWybierzLink(wpisanyLink, false, true)
        }

        if (!r_jestNaYT && bazaLista.Length = 0) {
            LogujZdarzenie("ERR", "Baza filmów YT jest pusta — wklej link, aby użyć R")
            PokazHUD("Baza filmów jest pusta — wklej link YouTube", 0xFFFBBF24)
            return
        }

        bylWNexusie := CzyToOknoNexus(WinExist("A"))
        byloOknoNexusOtwarte := (oknoOtwarte && !oknoZminimalizowane)
        if optChowajPoSkoku {
            if oknoOtwarte
                SchowajDoTla(true)
            if bylWNexusie
                Sleep 30
        }

        aktywne := WinExist("A")
        if CzyToOknoNexus(aktywne)
            aktywne := 0
        bylWPrzegl := (aktywne && CzyToObslugiwanaPrzegladarka(aktywne))

        ; FAZA ODWRÓCENIA R
        if (r_jestNaYT && CzyOknoToPrzegladarkaYT(aktywne)) {
            WyjdzZPolaTekstowego()
            SendEvent "k"
            Sleep 40
            WyjdzZFullscreenuYT(aktywne)

            if CzyOknoToPrzegladarkaYT(WinExist("A")) {
                SendEvent "^w"
                Sleep 140
            }

            if r_zapisanoGlosnosc {
                if (r_staraGlosnosc >= 0)
                    UstawGlosnoscPlynnie(r_staraGlosnosc, 300, r_byloWyciszone)
                else
                    try SoundSetMute(r_byloWyciszone)
                r_zapisanoGlosnosc := false
            }

            if (r_trybPowrotu = "minimalizuj") {
                if WinExist(aktywne)
                    MinimalizujOkno(aktywne)
                if (r_poprzednieOkno && r_poprzednieOkno != okno.Hwnd && WinExist(r_poprzednieOkno)) {
                    if CzyZminimalizowane(r_poprzednieOkno) {
                        try WinRestore(r_poprzednieOkno)
                        Sleep 40
                    }
                    if !WinActive(r_poprzednieOkno) {
                        try WinActivate(r_poprzednieOkno)
                    }
                }
            } else if (r_trybPowrotu = "okno_przegl") {
                if (r_startoweOknoPrzegl && WinExist(r_startoweOknoPrzegl) && !WinActive(r_startoweOknoPrzegl))
                    AktywujOkno(r_startoweOknoPrzegl)
            }

            if (r_audioZatrzymane != "") {
                Sleep 50
                WznowAudioJesliZatrzymane(r_audioZatrzymane)
                r_audioZatrzymane := ""
            }

            przywrocNexusR := r_przywrocOknoNexus
            bylWNexR := r_bylWNexusie
            docAktywR := (r_trybPowrotu = "okno_przegl" && r_startoweOknoPrzegl) ? r_startoweOknoPrzegl : r_poprzednieOkno

            r_jestNaYT := false
            r_poprzednieOkno := 0
            r_przywrocOknoNexus := false
            r_bylWNexusie := false
            r_trybPowrotu := "minimalizuj"
            LogujZdarzenie("ACT", "Powrót ze skrótu R — zamknięto kartę YT")
            PrzywrocOknoNexusPoPowrocie(przywrocNexusR, bylWNexR, docAktywR)
            return
        }

        ; FAZA PRZEJŚCIA R
        if (bazaLista.Length = 0) {
            r_jestNaYT := false
            r_przywrocOknoNexus := false
            r_bylWNexusie := false
            LogujZdarzenie("ERR", "Baza filmów YT jest pusta — wklej link, aby użyć R")
            PokazHUD("Baza filmów jest pusta — wklej link YouTube", 0xFFFBBF24)
            PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
            return
        }

        r_przywrocOknoNexus := optChowajPoSkoku ? false : byloOknoNexusOtwarte
        r_bylWNexusie := bylWNexusie
        r_startoweOknoPrzegl := bylWPrzegl ? aktywne : 0
        if (aktywne && !bylWPrzegl && aktywne != okno.Hwnd) {
            r_poprzednieOkno := aktywne
            r_trybPowrotu := "minimalizuj"
        } else if !bylWPrzegl {
            r_poprzednieOkno := 0
            r_trybPowrotu := "minimalizuj"
        } else {
            r_poprzednieOkno := 0
            r_trybPowrotu := "karta_przegl"
        }

        wybranyIdx := Clamp(bazaIndex, 1, bazaLista.Length)
        if (optTrybLosowania = "lista" && bazaLista.Length > 1) {
            wybranyIdx := Random(1, bazaLista.Length)
            Loop 8 {
                if (bazaLista[wybranyIdx].id != r_ostatniFilmId)
                    break
                wybranyIdx := Random(1, bazaLista.Length)
            }
        }
        film := bazaLista[wybranyIdx]

        if (film.dlugosc = 0) {
            dane := PobierzInfoYouTube(film.id)
            film.dlugosc := dane.dlugosc
            if (dane.tytul != "")
                film.tytul := dane.tytul
            ZapiszUstawienia()
        }

        if (film.dlugosc > 10) {
            minPct := Max(1, Round(film.dlugosc * optZakresMin / 100.0))
            maxPct := Min(film.dlugosc - 3, Round(film.dlugosc * optZakresMax / 100.0))
            minSec := Max(1, optPominIntro)
            maxSec := film.dlugosc - Max(3, optPominOutro)
            minS := Max(minPct, minSec)
            maxS := Min(maxPct, maxSec)
            if (maxS <= minS) {
                ; Jeśli ograniczenia się zazębiają, zachowaj priorytet sekund intra/outra (lub bezpieczny środek)
                minS := Clamp(minSec, 1, Max(1, film.dlugosc - 3))
                maxS := Clamp(maxSec, minS + 1, Max(2, film.dlugosc - 2))
                if (maxS <= minS) {
                    minS := 1
                    maxS := Max(2, film.dlugosc - 2)
                }
            }
        } else {
            minS := Max(10, optPominIntro)
            maxS := Max(minS + 30, 540 - optPominOutro)
        }

        sekundy := Random(minS, maxS)
        if (film.id = r_ostatniFilmId && r_ostatniaSekunda >= 0 && (maxS - minS) > 30) {
            Loop 5 {
                if (Abs(sekundy - r_ostatniaSekunda) >= 15)
                    break
                sekundy := Random(minS, maxS)
            }
        }

        r_ostatniaSekunda := sekundy
        r_ostatniFilmId := film.id
        r_ostatniSkokStr := FormatujCzas(sekundy)

        if (wybranyIdx != bazaIndex) {
            bazaIndex := wybranyIdx
            UstawPoleLinku(film.link)
            ZaladujMiniatureDoRAM(film.id)
        }
        OdswiezStatusBazy()

        if (optSpotify && r_audioZatrzymane = "")
            r_audioZatrzymane := ZatrzymajAudioJesliGra()

        docVol := PobierzDocelowaGlosnosc()
        if optGlosnosc20 {
            if !r_zapisanoGlosnosc {
                try {
                    r_staraGlosnosc := SoundGetVolume()
                    r_byloWyciszone := SoundGetMute()
                    r_zapisanoGlosnosc := true
                }
            }
            UstawGlosnoscPlynnie(docVol, 300, false)
        }

        oknaPrzed := PobierzOknaPrzegladarki()
        przeglBylaOtwarta := (oknaPrzed.Length > 0)
        staryTytulPrzegl := przeglBylaOtwarta ? PobierzTytul(oknaPrzed[1]) : ""
        fragmentTytulu := (film.tytul != "") ? SubStr(film.tytul, 1, Min(StrLen(film.tytul), 18)) : ""
        czyTytulBylInny := (fragmentTytulu != "" && !InStr(staryTytulPrzegl, fragmentTytulu))

        linkStartowy := "https://www.youtube.com/watch?v=" film.id "&t=" sekundy "s"

        otwarto := false
        przeglSciezka := ZnajdzSciezkePrzegladarki()
        if (przeglSciezka != "") {
            try {
                Run('"' przeglSciezka '" "' linkStartowy '"')
                otwarto := true
            }
        }
        if !otwarto {
            try {
                Run(linkStartowy)
                otwarto := true
            }
        }
        if !otwarto {
            r_przywrocOknoNexus := false
            r_bylWNexusie := false
            PrzywrocAudioPoBledzieR()
            PokazHUD("Nie udało się otworzyć linku w przeglądarce", 0xFFF43F5E)
            PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
            return
        }

        Sleep 280
        limitMs := przeglBylaOtwarta ? 900 : 4500
        startWait := A_TickCount
        while (A_TickCount - startWait < limitMs) {
            if CzyToObslugiwanaPrzegladarka(WinExist("A"))
                break
            Sleep 40
        }

        ytHwnd := WinExist("A")
        if !CzyToObslugiwanaPrzegladarka(ytHwnd) {
            oknaPo := PobierzOknaPrzegladarki()
            if (oknaPo.Length > 0 && AktywujOkno(oknaPo[1]))
                ytHwnd := oknaPo[1]
        }

        if (ytHwnd && CzyToObslugiwanaPrzegladarka(ytHwnd)) {
            if (bylWPrzegl && ytHwnd != r_startoweOknoPrzegl)
                r_trybPowrotu := "okno_przegl"

            startCzek := A_TickCount
            while (A_TickCount - startCzek < 7500) {
                if !WinActive(ytHwnd)
                    break
                tytul := PobierzTytul(ytHwnd)
                if (CzyTytulYouTube(tytul) && !CzyTytulTymczasowy(tytul) && !InStr(tytul, "youtube.com/")) {
                    if (!czyTytulBylInny || InStr(tytul, fragmentTytulu)
                        || (tytul != staryTytulPrzegl && CzyNaYouTubeJestFilm(tytul))
                        || InStr(OdczytajUrlZPrzegladarkiUIA(ytHwnd), film.id))
                        break
                }
                Sleep 50
            }

            aktywnePo := WinExist("A")
            if CzyOknoToPrzegladarkaYT(aktywnePo) {
                if optFullscreen {
                    Sleep 850
                    WejdzWFullscreenYT(aktywnePo, 4)
                }
                r_jestNaYT := true
                LogujZdarzenie("OK", "Otwarto losowy moment YT: " r_ostatniSkokStr)
                PokazHUD("Skok YT: " r_ostatniSkokStr, 0xFF38BDF8)
            } else {
                r_jestNaYT := false
                r_przywrocOknoNexus := false
                r_bylWNexusie := false
                PrzywrocAudioPoBledzieR()
                PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
            }
        } else {
            r_jestNaYT := false
            r_przywrocOknoNexus := false
            r_bylWNexusie := false
            PrzywrocAudioPoBledzieR()
            PokazHUD("Nie udało się aktywować przeglądarki", 0xFFF43F5E)
            PrzywrocOknoNexusPoPowrocie(byloOknoNexusOtwarte, bylWNexusie, aktywne)
        }
    } finally {
        r_wTrakcie := false
    }
}

; ============================================================
; ANALIZA WŁAŚCIWOŚCI STRONY (URL + HTML + UIA)
; ============================================================
PobierzDomyslnePresetyStron() {
    return [
        { nazwa: "YouTube",      cel: "YouTube",      c1: 0xFFFF2D55, c2: 0xFFDC2626 },
        { nazwa: "LearningApps", cel: "LearningApps", c1: 0xFFF59E0B, c2: 0xFFEA580C },
        { nazwa: "Wordwall",     cel: "Wordwall",     c1: 0xFF0EA5E9, c2: 0xFF2563EB },
        { nazwa: "Quizlet",      cel: "Quizlet",      c1: 0xFF6366F1, c2: 0xFF7C3AED },
        { nazwa: "Netflix",      cel: "Netflix",      c1: 0xFFE50914, c2: 0xFF991B1B },
        { nazwa: "Prime Video",  cel: "Prime Video",  c1: 0xFF00A8E1, c2: 0xFF0284C7 },
        { nazwa: "HBO Max",      cel: "HBO Max",      c1: 0xFF9333EA, c2: 0xFF4F46E5 },
        { nazwa: "Disney+",      cel: "Disney+",      c1: 0xFF1D4ED8, c2: 0xFF06B6D4 }
    ]
}

PobierzAktywnyPreset() {
    global presetyStron, aktywnyPresetIdx
    if (!IsObject(presetyStron) || presetyStron.Length < 8)
        presetyStron := PobierzDomyslnePresetyStron()
    aktywnyPresetIdx := Clamp(aktywnyPresetIdx, 1, 8)
    return presetyStron[aktywnyPresetIdx]
}

WybierzPresetSlot(idx) {
    global presetyStron, aktywnyPresetIdx, optCelStrona
    if (!IsObject(presetyStron) || presetyStron.Length < 8)
        presetyStron := PobierzDomyslnePresetyStron()
    idx := Clamp(idx, 1, 8)
    aktywnyPresetIdx := idx
    p := presetyStron[idx]
    optCelStrona := p.cel
    OdtworzDzwiekUI("preset")
    LogujZdarzenie("ACT", "Wybrano stronę: " p.nazwa)
    ZastosujAnalizeStrony(optCelStrona)
    ZapiszUstawienia()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    SkanujWlasciwosciStronyAsync(optCelStrona)
}

PrzelaczTrybAkcjiStrony() {
    global optCelTrybAkcji, optCelStrona
    switch optCelTrybAkcji {
        case "auto":  optCelTrybAkcji := "wideo"
        case "wideo": optCelTrybAkcji := "f11"
        case "f11":   optCelTrybAkcji := "max"
        case "max":   optCelTrybAkcji := "brak"
        default:      optCelTrybAkcji := "auto"
    }
    ZastosujAnalizeStrony(optCelStrona)
    ZaplanujZapisUstawien()
    OdswiezStatusBazy()
    LogujZdarzenie("ACT", "Tryb akcji strony: " optCelTrybAkcji)
}

WyciagnijKluczStrony(tekst) {
    static subIgnorowane := Map(
        "www", 1, "m", 1, "mobile", 1, "pl", 1, "en", 1, "de", 1, "fr", 1, "es", 1,
        "portal", 1, "app", 1, "web", 1, "open", 1, "play", 1, "login", 1, "my", 1, "student", 1
    )
    static subSpecjalne := Map(
        "docs", "docs", "sheets", "sheets", "slides", "slides",
        "drive", "drive", "classroom", "classroom", "mail", "mail", "meet", "meet"
    )

    t := Trim(tekst)
    if (t = "")
        return "youtube"

    low := StrLower(t)
    if (low = "youtube" || InStr(low, "youtube.com") || InStr(low, "youtu.be"))
        return "youtube"
    if (low = "learningapps" || InStr(low, "learningapps.org"))
        return "learningapps"
    if (low = "wordwall" || InStr(low, "wordwall.net"))
        return "wordwall"
    if (low = "quizlet" || InStr(low, "quizlet.com"))
        return "quizlet"
    if (low = "netflix" || InStr(low, "netflix.com"))
        return "netflix"
    if (low = "prime video" || low = "primevideo" || low = "amazon prime" || low = "amazon prime video" || InStr(low, "primevideo.com"))
        return "primevideo"
    if (low = "hbo max" || low = "hbomax" || low = "hbo" || low = "max" || InStr(low, "hbomax.com") || RegExMatch(low, "(?:^|[/.])max\.com(?:$|[/\?#])"))
        return "hbomax"
    if (low = "disney+" || low = "disney plus" || low = "disneyplus" || low = "disney" || InStr(low, "disneyplus.com"))
        return "disneyplus"
    if (low = "apple tv+" || low = "apple tv" || InStr(low, "tv.apple.com"))
        return "appletv"
    if (low = "canal+" || low = "canal plus" || InStr(low, "canalplus.com"))
        return "canalplus"

    t := RegExReplace(t, "i)^https?://")
    if RegExMatch(t, "^([^/\?#:\s]+)", &m) {
        host := StrLower(m[1])
        if InStr(host, ".") {
            czesci := StrSplit(host, ".")
            if (czesci.Length >= 3 && (czesci[czesci.Length - 1] = "com" || czesci[czesci.Length - 1] = "co" || czesci[czesci.Length - 1] = "edu" || czesci[czesci.Length - 1] = "gov" || czesci[czesci.Length - 1] = "org"))
                czesci.Pop()
            if (czesci.Length >= 2)
                czesci.Pop()

            if (czesci.Length >= 2 && subSpecjalne.Has(czesci[1]) && czesci[2] = "google")
                return subSpecjalne[czesci[1]]

            while (czesci.Length > 1 && subIgnorowane.Has(czesci[1]))
                czesci.RemoveAt(1)

            if (czesci.Length >= 1 && czesci[czesci.Length] != "")
                return czesci[czesci.Length]
        }
    }
    return StrLower(t)
}

ZbudujUrlDoSkanowania(cel) {
    t := Trim(cel)
    klucz := WyciagnijKluczStrony(t)
    if (klucz = "" || klucz = "youtube")
        return "https://www.youtube.com"
    if (klucz = "learningapps")
        return "https://learningapps.org"
    if (klucz = "wordwall")
        return "https://wordwall.net"
    if (klucz = "quizlet")
        return "https://quizlet.com"
    if (klucz = "netflix")
        return "https://www.netflix.com"
    if (klucz = "primevideo")
        return "https://www.primevideo.com"
    if (klucz = "hbomax")
        return "https://www.max.com"
    if (klucz = "disneyplus")
        return "https://www.disneyplus.com"
    if (klucz = "kahoot")
        return "https://kahoot.it"
    if (klucz = "twitch")
        return "https://www.twitch.tv"
    if RegExMatch(t, "i)^https?://")
        return t
    if InStr(t, ".") && !InStr(t, " ")
        return "https://" t
    return ""
}

ZastosujAnalizeStrony(cel, url := "", html := "", czyBlad := false) {
    global skanStrony, verdictAnim, ostatniWerdyktTekst
    akcja := AnalizujWlasciwosciStrony(cel, url, html)
    skanStrony := akcja
    skanStrony.zrodlo := cel
    skanStrony.url := (url != "") ? url : ZbudujUrlDoSkanowania(cel)
    skanStrony.wTrakcie := false
    skanStrony.blad := czyBlad
    if (skanStrony.werdykt != ostatniWerdyktTekst) {
        ostatniWerdyktTekst := skanStrony.werdykt
        verdictAnim := 0.0
    }
}

AnalizujWlasciwosciStrony(tytul, url := "", html := "") {
    global optCelTrybAkcji, optCelStrona, skanStrony

    cel := (tytul != "") ? tytul : optCelStrona
    t := StrLower(cel " " url)
    h := StrLower(SubStr(html, 1, 45000))

    if (optCelTrybAkcji = "wideo") {
        klaw := InStr(t, "youtube") ? "k" : "{Space}"
        klawOpis := (klaw = "k") ? "K" : "Spacja"
        return {
            zrodlo: cel, url: url, kategoria: "Wideo",
            odtworzK: true, klawiszPlay: klaw, fullscreen: "f", maksymalizuj: false,
            pauzaAudio: true, ustawGlosnosc: true,
            tagi: "Ręczny: Wideo",
            werdykt: "Wideo: Play (" klawOpis ") + Fullscreen (F)",
            wTrakcie: false
        }
    }
    if (optCelTrybAkcji = "f11") {
        return {
            zrodlo: cel, url: url, kategoria: "Pełny ekran",
            odtworzK: false, klawiszPlay: "", fullscreen: "f11", maksymalizuj: true,
            pauzaAudio: false, ustawGlosnosc: false,
            tagi: "Ręczny: F11",
            werdykt: "Strona: Maks + F11 (bez K)",
            wTrakcie: false
        }
    }
    if (optCelTrybAkcji = "max") {
        return {
            zrodlo: cel, url: url, kategoria: "Okno",
            odtworzK: false, klawiszPlay: "", fullscreen: "max", maksymalizuj: true,
            pauzaAudio: false, ustawGlosnosc: false,
            tagi: "Ręczny: Maksymalizuj",
            werdykt: "Okno: Maksymalizuj (bez F11)",
            wTrakcie: false
        }
    }
    if (optCelTrybAkcji = "brak") {
        return {
            zrodlo: cel, url: url, kategoria: "Karta",
            odtworzK: false, klawiszPlay: "", fullscreen: "none", maksymalizuj: false,
            pauzaAudio: false, ustawGlosnosc: false,
            tagi: "Ręczny: Bez akcji",
            werdykt: "Tylko przełącz kartę",
            wTrakcie: false
        }
    }

    if (h = "" && IsObject(skanStrony) && skanStrony.HasOwnProp("zrodlo")
        && WyciagnijKluczStrony(skanStrony.zrodlo) = WyciagnijKluczStrony(cel)
        && !skanStrony.wTrakcie && InStr(skanStrony.tagi, "HTML:")) {
        return skanStrony
    }

    ; Bezpośrednie dopasowanie dla znanych presetów (priorytet nad przypadkowymi słowami w tytule filmu)
    kluczAktywnegoCelu := WyciagnijKluczStrony(optCelStrona)
    czyCelPasuje := (WyciagnijKluczStrony(cel) = kluczAktywnegoCelu) || CzyTytulDocelowejStrony(cel)
    scoreVideo := 0
    scoreApp := 0
    scoreDocs := 0
    wykryteTagi := []

    czyYT := (InStr(t, "youtube") && !InStr(t, "youtube music")) || (czyCelPasuje && kluczAktywnegoCelu = "youtube")
    if czyYT {
        scoreVideo += 10
        wykryteTagi.Push("YouTube")
    }
    if InStr(t, "netflix") || InStr(t, "prime video") || InStr(t, "primevideo") || InStr(t, "amazon prime")
        || InStr(t, "hbo") || InStr(t, "hbomax") || RegExMatch(t, "i)(?:^|[\s/.])max\.com(?:$|[\s/\?#])") || RegExMatch(t, "i)(?:^|[\-–—|•]\s*)max(?:\s*[\-–—|•,]|$)")
        || InStr(t, "disney+") || InStr(t, "disney plus") || InStr(t, "disneyplus") || InStr(t, "disney")
        || InStr(t, "twitch") || InStr(t, "kick.com") || InStr(t, "vimeo") || InStr(t, "cda.pl") || InStr(t, "dailymotion")
        || InStr(t, "player.pl") || InStr(t, "canal+") || InStr(t, "canalplus") || InStr(t, "skyshowtime")
        || InStr(t, "apple tv") || InStr(t, "crunchyroll") || InStr(t, "tvp vod") || InStr(t, "polsat box go") {
        scoreVideo += 10
        wykryteTagi.Push("Streaming")
    }
    if InStr(t, "learningapps") || InStr(t, "wordwall") || InStr(t, "kahoot")
        || InStr(t, "quizlet") || InStr(t, "quizizz") || InStr(t, "eduelo") || InStr(t, "geogebra")
        || InStr(t, "genially") || InStr(t, "canva") || InStr(t, "scratch")
        || InStr(t, "blooket") || InStr(t, "gimkit") || InStr(t, "padlet") || InStr(t, "miro") || InStr(t, "figma") || InStr(t, "desmos") {
        scoreApp += (czyYT ? 2 : 10)
        wykryteTagi.Push("App/Quiz")
    }
    if InStr(t, "wikipedia") || InStr(t, "docs.google") || InStr(t, "dokumenty google")
        || InStr(t, "sheets.google") || InStr(t, "arkusze google") || InStr(t, "slides.google") || InStr(t, "prezentacje google")
        || InStr(t, "drive.google") || InStr(t, "dysk google") || InStr(t, "classroom")
        || InStr(t, "notion") || InStr(t, "librus") || InStr(t, "vulcan")
        || InStr(t, "brainly") || InStr(t, "stackoverflow") || InStr(t, "github")
        || InStr(t, "chatgpt") || InStr(t, "gemini") || InStr(t, "claude") || InStr(t, "teams") {
        scoreDocs += (czyYT ? 2 : 9)
        wykryteTagi.Push("Tekst")
    }

    if (h != "" && scoreVideo < 10 && scoreApp < 10 && scoreDocs < 9) {
        if InStr(h, 'og:type" content="video') || InStr(h, "video.other") || InStr(h, "<video") {
            scoreVideo += 4
            wykryteTagi.Push("HTML:<video>")
        }
        if InStr(h, "<iframe") || InStr(h, "<canvas") || InStr(h, "learningapps") || InStr(h, "quiz") {
            scoreApp += 3
            wykryteTagi.Push("HTML:iFrame")
        }
        if InStr(h, "<article") || InStr(h, "mw-parser-output") || InStr(h, 'og:type" content="article') {
            scoreDocs += 3
            wykryteTagi.Push("HTML:<article>")
        }
        if InStr(h, "allowfullscreen") || InStr(h, "requestfullscreen") {
            wykryteTagi.Push("HTML:Fullscreen")
        }
    }

    tagiStr := ""
    for i, tg in wykryteTagi {
        if (i <= 3)
            tagiStr .= (i > 1 ? " • " : "") . tg
    }
    if (tagiStr = "")
        tagiStr := (h != "") ? "HTML: Strona WWW" : "Domena / tytuł"

    if (scoreVideo >= scoreApp && scoreVideo >= scoreDocs && scoreVideo > 0) {
        klaw := czyYT ? "k" : "{Space}"
        klawOpis := (klaw = "k") ? "K" : "Spacja"
        czyShorts := (czyYT && InStr(StrLower(url), "/shorts/"))
        trybFs := czyShorts ? "f11" : "f"
        fsOpis := czyShorts ? "F11" : "F"
        return {
            zrodlo: cel, url: url, kategoria: "Wideo",
            odtworzK: true, klawiszPlay: klaw, fullscreen: trybFs, maksymalizuj: false,
            pauzaAudio: true, ustawGlosnosc: true,
            tagi: tagiStr,
            werdykt: "Wideo: Play (" klawOpis ") + Fullscreen (" fsOpis ")",
            wTrakcie: false
        }
    }

    if (scoreApp >= scoreDocs && scoreApp > 0) {
        return {
            zrodlo: cel, url: url, kategoria: "Aplikacja",
            odtworzK: false, klawiszPlay: "", fullscreen: "f11", maksymalizuj: true,
            pauzaAudio: false, ustawGlosnosc: false,
            tagi: tagiStr,
            werdykt: "App/Quiz: Maks + F11 (bez K)",
            wTrakcie: false
        }
    }

    if (scoreDocs > 0) {
        return {
            zrodlo: cel, url: url, kategoria: "Dokument",
            odtworzK: false, klawiszPlay: "", fullscreen: "max", maksymalizuj: true,
            pauzaAudio: false, ustawGlosnosc: false,
            tagi: tagiStr,
            werdykt: "Tekst: Maksymalizuj okno",
            wTrakcie: false
        }
    }

    return {
        zrodlo: cel, url: url, kategoria: "Strona",
        odtworzK: false, klawiszPlay: "", fullscreen: "f11", maksymalizuj: true,
        pauzaAudio: false, ustawGlosnosc: false,
        tagi: tagiStr,
        werdykt: "Strona: Maks + F11",
        wTrakcie: false
    }
}

AnulujSkanowanieStrony() {
    global siteAsyncReq, siteAsyncGen, siteAsyncCel, siteAsyncUrl
    global siteAsyncPendGen, siteAsyncPendCel, siteAsyncPendUrl
    SetTimer(UruchomZapytanieStronyAsync, 0)
    SetTimer(SprawdzSkanStronyAsync, 0)
    siteAsyncGen += 1
    if siteAsyncReq {
        try siteAsyncReq.Abort()
        siteAsyncReq := 0
    }
    siteAsyncCel := ""
    siteAsyncUrl := ""
    siteAsyncPendGen := 0
    siteAsyncPendCel := ""
    siteAsyncPendUrl := ""
}

SkanujWlasciwosciStronyAsync(cel) {
    global siteAsyncGen, siteAsyncPendGen, siteAsyncPendCel, siteAsyncPendUrl, skanStrony
    global scanPhase, scanVis, oknoOtwarte, oknoZminimalizowane, ostatniInterwalAnim

    AnulujSkanowanieStrony()
    url := ZbudujUrlDoSkanowania(cel)
    if (url = "") {
        ZastosujAnalizeStrony(cel)
        return
    }

    if (scanVis < 0.05)
        scanPhase := 0.0
    skanStrony.wTrakcie := true
    skanStrony.tagi := "Sprawdzanie strony..."

    if (oknoOtwarte && !oknoZminimalizowane && ostatniInterwalAnim != 8) {
        ostatniInterwalAnim := 8
        SetTimer(AnimTick, 8)
    }

    siteAsyncGen += 1
    siteAsyncPendGen := siteAsyncGen
    siteAsyncPendCel := cel
    siteAsyncPendUrl := url
    ; Opóźnienie 35ms pozwala animacji kliknięcia i paska ruszyć w 125 FPS zanim WinHttp zainicjuje połączenie
    SetTimer(UruchomZapytanieStronyAsync, -35)
}

UruchomZapytanieStronyAsync() {
    global siteAsyncReq, siteAsyncGen, siteAsyncStart, siteAsyncCel, siteAsyncUrl
    global siteAsyncPendGen, siteAsyncPendCel, siteAsyncPendUrl, optCelStrona, scanDoneFlash

    gen := siteAsyncPendGen
    cel := siteAsyncPendCel
    url := siteAsyncPendUrl
    siteAsyncPendGen := 0
    siteAsyncPendCel := ""
    siteAsyncPendUrl := ""

    if (gen = 0 || gen != siteAsyncGen || cel != optCelStrona || url = "")
        return

    if RegExMatch(url, "i)^http://")
        url := "https://" SubStr(url, 8)
    if !CzyDozwolonyUrlSieciowy(url, "site") {
        ZastosujAnalizeStrony(cel, url, "", true)
        scanDoneFlash := 1.0
        return
    }

    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2000, 2000, 2000, 3500)
        req.Open("GET", url, true)
        KonfigurujBezpiecznyWinHttp(req)
        req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
        req.Send()

        siteAsyncReq := req
        siteAsyncCel := cel
        siteAsyncUrl := url
        siteAsyncStart := A_TickCount
        SetTimer(SprawdzSkanStronyAsync, 50)
    } catch {
        ZastosujAnalizeStrony(cel, url, "", true)
        scanDoneFlash := 1.0
    }
}

SprawdzSkanStronyAsync() {
    global siteAsyncReq, siteAsyncGen, siteAsyncStart, siteAsyncCel, siteAsyncUrl, optCelStrona, skanStrony, scanDoneFlash

    if !siteAsyncReq {
        SetTimer(SprawdzSkanStronyAsync, 0)
        return
    }

    if (UplyneloMs(siteAsyncStart) > 4200) {
        cel := siteAsyncCel
        url := siteAsyncUrl
        AnulujSkanowanieStrony()
        ZastosujAnalizeStrony(cel, url, "", true)
        scanDoneFlash := 1.0
        return
    }

    gotowe := false
    try {
        gotowe := siteAsyncReq.WaitForResponse(0)
    } catch {
        cel := siteAsyncCel
        url := siteAsyncUrl
        AnulujSkanowanieStrony()
        ZastosujAnalizeStrony(cel, url, "", true)
        scanDoneFlash := 1.0
        return
    }

    if !gotowe
        return

    SetTimer(SprawdzSkanStronyAsync, 0)
    req := siteAsyncReq
    cel := siteAsyncCel
    url := siteAsyncUrl
    gen := siteAsyncGen
    siteAsyncReq := 0
    siteAsyncCel := ""
    siteAsyncUrl := ""

    if (gen != siteAsyncGen || cel != optCelStrona)
        return

    html := ""
    try html := WyciagnijTekstUTF8ZResponse(req, 46000)
    ZastosujAnalizeStrony(cel, url, html)
    scanDoneFlash := 1.0
    LogujZdarzenie("OK", "Przeskanowano stronę " cel " → " skanStrony.werdykt)
}

UiaPobierzWartoscElementu(elemPtr) {
    static iidVal := 0
    if !iidVal {
        iidVal := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "wstr", "{a94cd8b1-0844-4cd6-9d2d-640537ab39e9}", "ptr", iidVal)
    }
    patPtr := 0
    wynik := ""
    try {
        ComCall(14, elemPtr, "int", 10002, "ptr", iidVal, "ptr*", &patPtr)
        if patPtr {
            bstrPtr := 0
            try {
                ComCall(4, patPtr, "ptr*", &bstrPtr)
                if bstrPtr {
                    wynik := Trim(StrGet(bstrPtr, "UTF-16"))
                    DllCall("oleaut32\SysFreeString", "ptr", bstrPtr)
                }
            } finally {
                ObjRelease(patPtr)
            }
        }
    }
    return wynik
}

OdczytajUrlZPrzegladarkiUIA(hwnd := 0) {
    uia := UiaPobierzObiekt()
    if !uia
        return ""
    celHwnd := hwnd ? hwnd : WinExist("A")
    if !celHwnd
        return ""

    walkerPtr := 0
    rootPtr := 0
    stack := []
    wynik := ""
    try {
        ComCall(14, uia, "ptr*", &walkerPtr)
        if !walkerPtr
            return ""
        ComCall(6, uia, "ptr", celHwnd, "ptr*", &rootPtr)
        if !rootPtr
            return ""

        stack.Push({ ptr: rootPtr, depth: 0 })
        rootPtr := 0
        odwiedzone := 0
        while (stack.Length > 0 && odwiedzone < 320) {
            node := stack.Pop()
            curPtr := node.ptr
            curDepth := node.depth
            odwiedzone += 1

            ctrlType := UiaPobierzTypElementu(curPtr)
            if (ctrlType = 50004) {
                ; UIA_EditControlTypeId — pasek adresu przeglądarki (ValuePattern::CurrentValue)
                val := UiaPobierzWartoscElementu(curPtr)
                if (val != "" && !InStr(val, " ") && RegExMatch(val, "i)^(?:https?://)?[a-z0-9-]+(?:\.[a-z0-9-]+)+(?::\d+)?(?:/|\?|#|$)")) {
                    wynik := val
                    ObjRelease(curPtr)
                    break
                }
            } else if (ctrlType != 50030 && ctrlType != 50009 && ctrlType != 50014 && ctrlType != 50017 && ctrlType != 50019 && curDepth < 12) {
                dzieci := []
                childPtr := 0
                try ComCall(4, walkerPtr, "ptr", curPtr, "ptr*", &childPtr)
                while (childPtr && dzieci.Length < 80) {
                    dzieci.Push(childPtr)
                    nextPtr := 0
                    try ComCall(6, walkerPtr, "ptr", childPtr, "ptr*", &nextPtr)
                    childPtr := nextPtr
                }
                if childPtr
                    ObjRelease(childPtr)
                idxD := dzieci.Length
                while (idxD >= 1) {
                    stack.Push({ ptr: dzieci[idxD], depth: curDepth + 1 })
                    idxD -= 1
                }
            }
            ObjRelease(curPtr)
        }
    } finally {
        for item in stack {
            if item.ptr
                try ObjRelease(item.ptr)
        }
        if rootPtr
            try ObjRelease(rootPtr)
        if walkerPtr
            try ObjRelease(walkerPtr)
    }
    return wynik
}

; ============================================================
; FULLSCREEN DLA PRZEGLĄDAREK / YOUTUBE
; ============================================================
CzyOknoWFullscreenie(hwnd) {
    try {
        if (!hwnd || !WinExist(hwnd) || WinGetMinMax(hwnd) = -1)
            return false

        style := WinGetStyle(hwnd)
        bezRamki := !(style & 0x00040000)

        WinGetClientPos(&cx, &cy, &cw, &ch, hwnd)
        if (cw <= 0 || ch <= 0)
            return bezRamki

        midX := cx + (cw // 2)
        midY := cy + (ch // 2)

        Loop MonitorGetCount() {
            MonitorGet(A_Index, &mL, &mT, &mR, &mB)
            if (midX >= mL && midX <= mR && midY >= mT && midY <= mB) {
                mW := mR - mL
                mH := mB - mT
                pelnyRozmiar := (cw >= mW - 12 && ch >= mH - 12)
                MonitorGetWorkArea(A_Index, &wL, &wT, &wR, &wB)
                pasekWidoczny := ((mR - mL) - (wR - wL) >= 16) || ((mB - mT) - (wB - wT) >= 16)
                zakrywaPasek := pasekWidoczny && pelnyRozmiar
                return (pelnyRozmiar && bezRamki) || zakrywaPasek
            }
        }
        return bezRamki
    }
    return false
}

WejdzWFullscreenYT(hwnd, maxProby := 3) {
    if CzyOknoWFullscreenie(hwnd)
        return true

    WyjdzZPolaTekstowego()
    proby := Min(maxProby, 3)

    Loop proby {
        if !WinActive(hwnd)
            return false
        if CzyOknoWFullscreenie(hwnd)
            return true

        SendEvent "f"

        start := A_TickCount
        while (A_TickCount - start < 550) {
            if CzyOknoWFullscreenie(hwnd)
                return true
            Sleep 20
        }
    }
    return CzyOknoWFullscreenie(hwnd)
}

WyjdzZFullscreenuYT(hwnd) {
    ; Nie wysyłaj Esc, jeśli okno nie jest w trybie pełnoekranowym (na Netflix/Prime/Max/Disney+ zamyka to odtwarzacz)
    if !CzyOknoWFullscreenie(hwnd)
        return
    Loop 3 {
        SendEvent "{Esc}"
        start := A_TickCount
        while (A_TickCount - start < 380) {
            if !CzyOknoWFullscreenie(hwnd) {
                Sleep 45
                return
            }
            Sleep 20
        }
    }
}

WejdzWFullscreenInteligentnie(hwnd, trybFs := "f", maxProby := 4) {
    if (trybFs = "none")
        return false
    if (trybFs = "max") {
        try {
            if (WinGetMinMax(hwnd) = 0)
                WinMaximize(hwnd)
        }
        return true
    }
    if (trybFs = "f11") {
        if CzyOknoWFullscreenie(hwnd)
            return true
        Loop Min(maxProby, 2) {
            if !WinActive(hwnd)
                return false
            SendEvent "{F11}"
            start := A_TickCount
            while (A_TickCount - start < 700) {
                if CzyOknoWFullscreenie(hwnd)
                    return true
                Sleep 25
            }
        }
        return CzyOknoWFullscreenie(hwnd)
    }
    return WejdzWFullscreenYT(hwnd, maxProby)
}

WyjdzZFullscreenuInteligentnie(hwnd, trybFs := "f") {
    if (trybFs = "none" || trybFs = "max")
        return
    if (trybFs = "f11") {
        if CzyOknoWFullscreenie(hwnd) {
            SendEvent "{F11}"
            Sleep 120
        }
        return
    }
    WyjdzZFullscreenuYT(hwnd)
}

; ============================================================
; STEROWANIE SKRÓTAMI, OPCJAMI, AUTOSTARTEM I OKNEM
; ============================================================
PobierzDocelowaGlosnosc() {
    global optGlosnoscPoziom
    return optGlosnoscPoziom
}

PrzelaczSkrypt(ktory) {
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL
    global stanYT, r_jestNaYT

    if (ktory = "Y") {
        aktywnyY := !aktywnyY
        ZarejestrujSkrotY(skrotY, aktywnyY)
        if !aktywnyY
            stanYT["Y"].jestNaYT := false
    } else if (ktory = "R") {
        aktywnyR := !aktywnyR
        ZarejestrujSkrotR(skrotR, aktywnyR)
        if !aktywnyR
            r_jestNaYT := false
    } else if (ktory = "L") {
        aktywnyL := !aktywnyL
        ZarejestrujSkrotL(skrotL, aktywnyL)
        if !aktywnyL
            stanYT["L"].jestNaYT := false
    }

    ZaplanujZapisUstawien()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    czyOn := (ktory = "Y" ? aktywnyY : (ktory = "R" ? aktywnyR : aktywnyL))
    OdtworzDzwiekUI(czyOn ? "on" : "off")
    LogujZdarzenie("ACT", "Przełączono skrót " ktory ": " (czyOn ? "ON" : "OFF"))
}

PrzelaczOpcje(ktora) {
    global optGlosnosc20, optFullscreen, optSpotify, optAutostart, optChowajPoSkoku, optHud
    global optAudioFade, optDzwiekiUI, optZapamietajStan

    opis := ""
    stan := false
    if (ktora = "glosnosc") {
        optGlosnosc20 := !optGlosnosc20
        opis := "Docelowa głośność"
        stan := optGlosnosc20
    } else if (ktora = "fullscreen") {
        optFullscreen := !optFullscreen
        opis := "Pełny ekran (F / F11)"
        stan := optFullscreen
    } else if (ktora = "spotify") {
        optSpotify := !optSpotify
        opis := "Pauza audio"
        stan := optSpotify
    } else if (ktora = "autostart") {
        optAutostart := !optAutostart
        SynchronizujAutostart()
        opis := "Autostart z Windows"
        stan := optAutostart
    } else if (ktora = "chowajSkok") {
        optChowajPoSkoku := !optChowajPoSkoku
        opis := "Chowaj okno po skrócie (Y/R/L)"
        stan := optChowajPoSkoku
        PokazHUD(stan ? "Chowaj po skoku: ON — okno zamyka się do tła" : "Chowaj po skoku: OFF — okno zostaje otwarte", stan ? PobierzPaleteMotywu().accent1 : 0xFF94A3B8)
    } else if (ktora = "hud") {
        optHud := !optHud
        opis := "Powiadomienia HUD (róg ekranu)"
        stan := optHud
        if !optHud
            UkryjHUDNatychmiast()
        else
            PokazHUD("Powiadomienia HUD: ON", 0xFF34D399)
    } else if (ktora = "fade") {
        optAudioFade := !optAudioFade
        opis := "Płynny Audio Fade (300 ms)"
        stan := optAudioFade
        PokazHUD("Audio Fade (300 ms): " (stan ? "ON" : "OFF"), stan ? 0xFF38BDF8 : 0xFF94A3B8)
    } else if (ktora = "dzwieki") {
        optDzwiekiUI := !optDzwiekiUI
        opis := "Efekty dźwiękowe UI"
        stan := optDzwiekiUI
        if optDzwiekiUI {
            SetTimer(InicjalizujDzwiekiUIKrok, 20)
        } else {
            SetTimer(InicjalizujDzwiekiUIKrok, 0)
            ZamknijSilnikAudioUI()
        }
        PokazHUD("Efekty dźwiękowe UI: " (stan ? "ON" : "OFF"), stan ? 0xFFA855F7 : 0xFF94A3B8)
    } else if (ktora = "zapamietaj") {
        optZapamietajStan := !optZapamietajStan
        opis := "Zapamiętaj stan (Y/R/L) przy starcie"
        stan := optZapamietajStan
        PokazHUD(stan ? "Zapamiętaj stan: ON — skróty zostaną po restarcie" : "Zapamiętaj stan: OFF — reset do Y po restarcie", stan ? PobierzPaleteMotywu().autoAccent : 0xFF94A3B8)
    }

    if (ktora != "dzwieki" || optDzwiekiUI)
        OdtworzDzwiekUI(stan ? "on" : "off")
    OdswiezMenuTray()
    ZaplanujZapisUstawien()
    if (opis != "")
        LogujZdarzenie("ACT", opis ": " (stan ? "ON" : "OFF"))
}

ZmienZakres(kierunek) {
    global optZakresMin, optZakresMax
    stMin := optZakresMin
    stMax := optZakresMax
    switch kierunek {
        case "minDec": optZakresMin := Max(0, optZakresMin - 5)
        case "minInc": optZakresMin := Min(optZakresMax - 10, optZakresMin + 5)
        case "maxDec": optZakresMax := Max(optZakresMin + 10, optZakresMax - 5)
        case "maxInc": optZakresMax := Min(100, optZakresMax + 5)
    }
    if (optZakresMin != stMin || optZakresMax != stMax) {
        OdtworzDzwiekUI(InStr(kierunek, "Inc") ? "stepUp" : "stepDown")
        ZaplanujZapisUstawien()
        LogujZdarzenie("ACT", "Zakres losowania R: " optZakresMin "% – " optZakresMax "%")
    } else {
        OdtworzDzwiekUI("click")
    }
}

ZmienIntroOutro(kierunek) {
    global optPominIntro, optPominOutro
    stIn := optPominIntro
    stOut := optPominOutro
    switch kierunek {
        case "introDec": optPominIntro := Max(0, optPominIntro - 5)
        case "introInc": optPominIntro := Min(300, optPominIntro + 5)
        case "outroDec": optPominOutro := Max(0, optPominOutro - 5)
        case "outroInc": optPominOutro := Min(300, optPominOutro + 5)
    }
    if (optPominIntro != stIn || optPominOutro != stOut) {
        OdtworzDzwiekUI(InStr(kierunek, "Inc") ? "stepUp" : "stepDown")
        ZaplanujZapisUstawien()
        LogujZdarzenie("ACT", "Pomijanie R: Intro " optPominIntro "s / Outro " optPominOutro "s")
    } else {
        OdtworzDzwiekUI("click")
    }
}

RozpocznijPrzeciaganieZakresu(mx) {
    global okno, ui, optZakresMin, optZakresMax, przeciaganyZakres, zakresPrzedPrzeciaganiem
    if !IsObject(ui)
        return
    rngX := ui.cardRX + 18.0
    rngW := Max(1.0, ui.cardRW - 36.0)
    pct := Clamp(((mx - rngX) / rngW) * 100.0, 0.0, 100.0)
    dMin := Abs(pct - optZakresMin)
    dMax := Abs(pct - optZakresMax)
    przeciaganyZakres := (dMin <= dMax) ? "min" : "max"
    zakresPrzedPrzeciaganiem := optZakresMin "-" optZakresMax
    DllCall("SetCapture", "ptr", okno.Hwnd)
    UstawZakresZSuwaka(mx)
}

UstawZakresZSuwaka(mx) {
    global ui, optZakresMin, optZakresMax, przeciaganyZakres
    if (!IsObject(ui) || przeciaganyZakres = "")
        return
    rngX := ui.cardRX + 18.0
    rngW := Max(1.0, ui.cardRW - 36.0)
    rawPct := Clamp(((mx - rngX) / rngW) * 100.0, 0.0, 100.0)
    snapped := Round(rawPct / 5.0) * 5
    if (przeciaganyZakres = "min") {
        optZakresMin := Clamp(snapped, 0, optZakresMax - 10)
    } else {
        optZakresMax := Clamp(snapped, optZakresMin + 10, 100)
    }
}

ZakonczPrzeciaganieZakresu() {
    global przeciaganyZakres, zakresPrzedPrzeciaganiem, optZakresMin, optZakresMax
    if (przeciaganyZakres = "")
        return
    przeciaganyZakres := ""
    try DllCall("ReleaseCapture")
    ZapiszUstawienia()
    terazStr := optZakresMin "-" optZakresMax
    if (terazStr != zakresPrzedPrzeciaganiem) {
        OdtworzDzwiekUI("click")
        LogujZdarzenie("ACT", "Zakres losowania R: " optZakresMin "% – " optZakresMax "%")
    }
}

UstawGlosnoscZSuwaka(mx) {
    global optGlosnoscPoziom, optGlosnosc20, volSnapLocked, volSnapPulse, ui

    vTrX := IsObject(ui) ? ui.volTrackX : 230.0
    vTrW := IsObject(ui) ? ui.volTrackW : 324.0
    procent := Clamp((mx - vTrX) / Max(1.0, vTrW), 0.0, 1.0)
    rawVal := 5.0 + procent * 95.0
    nearest10 := Clamp(Round(rawVal / 10.0) * 10, 10, 100)

    ; Mocne magnetyczne punkty zatrzymania co 10% (histereza wejścia 3.2%, wyjścia 4.6%)
    if (volSnapLocked > 0) {
        if (Abs(rawVal - volSnapLocked) <= 4.6) {
            nowaVol := volSnapLocked
        } else {
            volSnapLocked := 0
            if (Abs(rawVal - nearest10) <= 3.2) {
                volSnapLocked := nearest10
                nowaVol := nearest10
                volSnapPulse := 1.0
            } else {
                nowaVol := Clamp(Round(rawVal), 5, 100)
            }
        }
    } else {
        if (Abs(rawVal - nearest10) <= 3.2) {
            volSnapLocked := nearest10
            nowaVol := nearest10
            volSnapPulse := 1.0
        } else {
            nowaVol := Clamp(Round(rawVal), 5, 100)
        }
    }

    optGlosnoscPoziom := nowaVol
    optGlosnosc20 := true
}

ZakonczPrzeciaganieSuwaka() {
    global przeciaganieSuwaka, volSnapLocked, volPrzedSuwakiem, optGlosnoscPoziom
    if !przeciaganieSuwaka
        return
    przeciaganieSuwaka := false
    volSnapLocked := 0
    try DllCall("ReleaseCapture")
    ZapiszUstawienia()
    if (optGlosnoscPoziom != volPrzedSuwakiem) {
        LogujZdarzenie("ACT", "Głośność docelowa: " volPrzedSuwakiem "% → " optGlosnoscPoziom "%")
        volPrzedSuwakiem := optGlosnoscPoziom
    }
}

CzyHostSkompilowany() {
    return (!A_IsCompiled && A_AhkPath != "" && !InStr(StrLower(A_AhkPath), "autohotkey"))
}

BudujArgumentySkryptu(sciezkaAhk, ekstraArg := "") {
    prefix := CzyHostSkompilowany() ? "/script " : ""
    return prefix '"' sciezkaAhk '"' (ekstraArg != "" ? (" " ekstraArg) : "")
}

PobierzSciezkeHostExe() {
    if A_IsCompiled
        return A_ScriptFullPath
    if CzyHostSkompilowany()
        return A_AhkPath
    return ""
}

SynchronizujAutostart() {
    global optAutostart
    skrotLnk := A_Startup "\YT_Nexus_Hub.lnk"
    kluczRun := "HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
    hostExe := PobierzSciezkeHostExe()
    czyHostScript := CzyHostSkompilowany()

    if optAutostart {
        utworzonoLnk := false
        try {
            if (hostExe != "") {
                SplitPath(hostExe, , &hostDir)
                argAut := czyHostScript ? BudujArgumentySkryptu(A_ScriptFullPath, "/tray") : "/tray"
                FileCreateShortcut(hostExe, skrotLnk, hostDir, argAut, "YT Nexus Hub", hostExe)
            } else {
                icoAut := ZnajdzSciezkeIkonyAplikacji()
                FileCreateShortcut(A_AhkPath, skrotLnk, A_ScriptDir, '"' A_ScriptFullPath '" /tray', "YT Nexus Hub", (icoAut != "") ? icoAut : A_AhkPath)
            }
            if FileExist(skrotLnk)
                utworzonoLnk := true
        }
        if utworzonoLnk {
            try RegDelete(kluczRun, "YT_Nexus_Hub")
        } else {
            if (hostExe != "")
                komenda := czyHostScript
                    ? ('"' hostExe '" ' BudujArgumentySkryptu(A_ScriptFullPath, "/tray"))
                    : ('"' hostExe '" /tray')
            else
                komenda := '"' A_AhkPath '" "' A_ScriptFullPath '" /tray'
            try RegWrite(komenda, "REG_SZ", kluczRun, "YT_Nexus_Hub")
        }
    } else {
        try RegDelete(kluczRun, "YT_Nexus_Hub")
        if FileExist(skrotLnk) {
            try FileDelete(skrotLnk)
        }
    }
}

ObliczWycentrowanyRozmiarOkna(&outX, &outY, &outW, &outH) {
    global okno, stdW, stdH, scale
    hMon := DllCall("MonitorFromWindow", "ptr", okno.Hwnd, "uint", 2, "ptr")
    wL := 0, wT := 0, wR := A_ScreenWidth, wB := A_ScreenHeight
    if hMon {
        mi := Buffer(40, 0)
        NumPut("uint", 40, mi, 0)
        if DllCall("GetMonitorInfoW", "ptr", hMon, "ptr", mi) {
            wL := NumGet(mi, 20, "int"), wT := NumGet(mi, 24, "int")
            wR := NumGet(mi, 28, "int"), wB := NumGet(mi, 32, "int")
        }
    }
    monW := Max(800, wR - wL)
    monH := Max(680, wB - wT)
    outW := Clamp(stdW, Round(820 * scale), Round(monW * 0.94))
    outH := Clamp(stdH, Round(720 * scale), Round(monH * 0.92))
    outX := wL + Round((monW - outW) * 0.5)
    outY := wT + Round((monH - outH) * 0.5)
}

UstawNormalnyPlacementOkna() {
    global okno, winBazX, winBazY, winMaPozycje, stdW, stdH
    ObliczWycentrowanyRozmiarOkna(&cx, &cy, &cw, &ch)
    if !winMaPozycje {
        winBazX := cx
        winBazY := cy
        winMaPozycje := true
    }
    wp := Buffer(44, 0)
    NumPut("uint", 44, wp, 0)
    if DllCall("GetWindowPlacement", "ptr", okno.Hwnd, "ptr", wp) {
        NumPut("int", winBazX,      wp, 28)
        NumPut("int", winBazY,      wp, 32)
        NumPut("int", winBazX + cw, wp, 36)
        NumPut("int", winBazY + ch, wp, 40)
        DllCall("SetWindowPlacement", "ptr", okno.Hwnd, "ptr", wp)
    }
}

PrzelaczMaksymalizacjeOkna() {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, nagrywanieSkrotu
    global winBazX, winBazY, winMaPozycje, scale
    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (!oknoOtwarte || oknoZminimalizowane)
        return

    if (oknoZmaksymalizowane || DllCall("IsZoomed", "ptr", okno.Hwnd)) {
        UstawNormalnyPlacementOkna()
        try WinRestore(okno.Hwnd)
        try {
            WinGetPos(&rx, &ry, &rw, &rh, okno.Hwnd)
            if (rw < Round(780 * scale) || rh < Round(680 * scale)) {
                ObliczWycentrowanyRozmiarOkna(&cx, &cy, &cw, &ch)
                winBazX := cx, winBazY := cy, winMaPozycje := true
                DllCall("SetWindowPos", "ptr", okno.Hwnd, "ptr", 0, "int", cx, "int", cy, "int", cw, "int", ch, "uint", 0x0014)
            }
        }
        LogujZdarzenie("ACT", "Przywrócono normalny rozmiar okna")
    } else {
        try {
            WinGetPos(&wx, &wy, &ww, &wh, okno.Hwnd)
            if (ww >= Round(780 * scale) && wh >= Round(680 * scale)) {
                winBazX := wx, winBazY := wy, winMaPozycje := true
            }
        }
        try WinMaximize(okno.Hwnd)
        LogujZdarzenie("ACT", "Zmaksymalizowano okno na pełny ekran")
    }
}

MinimalizujNaPasek() {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, winAnimTryb, winAnimT
    global winBazX, winBazY, winMaPozycje, lastWinY, animLastTime, nagrywanieSkrotu, ostatniInterwalAnim, modalTryb

    if (modalTryb != "")
        ZamknijModalOverlay(true, true)
    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (!oknoOtwarte || oknoZminimalizowane || winAnimTryb = "minimize" || winAnimTryb = "kill")
        return

    if !oknoZmaksymalizowane {
        try {
            WinGetPos(&wx, &wy, , , okno.Hwnd)
            winBazX := wx
            winBazY := wy
            winMaPozycje := true
        }
    }

    LogujZdarzenie("ACT", "Zminimalizowano okno na pasek zadań")
    RenderUI() ; 1 czysta klatka przed płynnym zjazdem GPU (DWM)
    lastWinY := -99999
    winAnimTryb := "minimize"
    winAnimT := 0.0
    animLastTime := PobierzCzasSek()
    UstawSzybkiTimer(true)
    ostatniInterwalAnim := 7
    SetTimer(AnimTick, 7)
}

SchowajDoTla(natychmiast := false) {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, winAnimTryb, winAnimT
    global winBazX, winBazY, winMaPozycje, lastWinY, animLastTime, hoveredId, nagrywanieSkrotu, ostatniInterwalAnim, modalTryb

    if (modalTryb != "")
        ZamknijModalOverlay(true, true)
    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (!oknoOtwarte || winAnimTryb = "kill")
        return

    if (natychmiast || oknoZminimalizowane) {
        SetTimer(AnimTick, 0)
        if (winMaPozycje && !oknoZminimalizowane && !oknoZmaksymalizowane) {
            PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY)
        }
        try okno.Hide()
        UstawAlfaOknaSzybko(okno.Hwnd, PobierzDoceloweAlfaOkna())
        oknoOtwarte := false
        oknoZminimalizowane := false
        winAnimTryb := "idle"
        winAnimT := 0.0
        hoveredId := ""
        UstawSzybkiTimer(false)
        return
    }

    if (winAnimTryb != "close") {
        if !DllCall("IsZoomed", "ptr", okno.Hwnd) {
            try {
                WinGetPos(&wx, &wy, , , okno.Hwnd)
                winBazX := wx
                winBazY := wy
                winMaPozycje := true
            }
        }
        LogujZdarzenie("ACT", "Schowano okno do tła (skróty działają)")
        RenderUI()
        lastWinY := -99999
        winAnimTryb := "close"
        winAnimT := 0.0
        animLastTime := PobierzCzasSek()
        UstawSzybkiTimer(true)
        ostatniInterwalAnim := 7
    SetTimer(AnimTick, 7)
    }
}

ZabijProcesNatychmiast(natychmiast := true) {
    global okno, oknoOtwarte, oknoZminimalizowane, winAnimTryb, winAnimT
    global winBazX, winBazY, winMaPozycje, lastWinY, animLastTime, ostatniInterwalAnim
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL, skrotStealth, zapisanoPrzyWyjsciu, optZapamietajStan

    try Hotkey(BudujWzorzecHotkey(skrotY), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotR), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotL), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotStealth), "Off")
    SetTimer(HudTick, 0)
    AnulujZapytanieGeminiAsync()
    ZamknijModalOverlay(false, true)

    if (!natychmiast && oknoOtwarte && !oknoZminimalizowane && winAnimTryb != "kill") {
        if !DllCall("IsZoomed", "ptr", okno.Hwnd) {
            try {
                WinGetPos(&wx, &wy, , , okno.Hwnd)
                winBazX := wx
                winBazY := wy
                winMaPozycje := true
            }
        }
        lastWinY := -99999
        winAnimTryb := "kill"
        winAnimT := 0.0
        animLastTime := PobierzCzasSek()
        UstawSzybkiTimer(true)
        ostatniInterwalAnim := 7
    SetTimer(AnimTick, 7)
        return
    }

    oknoOtwarte := false
    oknoZminimalizowane := false
    SetTimer(AnimTick, 0)
    try okno.Hide()
    A_IconHidden := true

    if !optZapamietajStan {
        aktywnyY := true
        aktywnyR := false
        aktywnyL := false
    }
    zapisanoPrzyWyjsciu := true
    ZapiszUstawienia()
    ExitApp()
}

PrzeladujAplikacje() {
    ZapiszUstawienia()
    try {
        if A_IsCompiled {
            Run('"' A_ScriptFullPath '" /reload')
        } else {
            Run('"' A_AhkPath '" ' BudujArgumentySkryptu(A_ScriptFullPath, "/reload"))
        }
    }
    ExitApp()
}

PrzelaczWidocznoscOkna() {
    global okno, oknoOtwarte, oknoZminimalizowane
    if (oknoOtwarte && !oknoZminimalizowane && WinActive(okno.Hwnd)) {
        SchowajDoTla(false)
    } else {
        PokazOknoPlynnie()
    }
}

OdswiezMenuTray() {
    global APP_VERSION, aktywnyY, aktywnyR, aktywnyL, optAutostart, optZapamietajStan, optChowajPoSkoku, optHud, optDzwiekiUI, optCelStrona, optPrzegladarka
    global optUpdateZrodlo
    global menuY, menuR, menuL, menuAuto, menuZapamietaj, menuChowajSkok, menuHud, menuDzwieki, menuUpdSrc

    aktywnyY ? A_TrayMenu.Check(menuY) : A_TrayMenu.Uncheck(menuY)
    aktywnyR ? A_TrayMenu.Check(menuR) : A_TrayMenu.Uncheck(menuR)
    aktywnyL ? A_TrayMenu.Check(menuL) : A_TrayMenu.Uncheck(menuL)
    optAutostart ? A_TrayMenu.Check(menuAuto) : A_TrayMenu.Uncheck(menuAuto)
    optZapamietajStan ? A_TrayMenu.Check(menuZapamietaj) : A_TrayMenu.Uncheck(menuZapamietaj)
    optChowajPoSkoku ? A_TrayMenu.Check(menuChowajSkok) : A_TrayMenu.Uncheck(menuChowajSkok)
    optHud ? A_TrayMenu.Check(menuHud) : A_TrayMenu.Uncheck(menuHud)
    optDzwiekiUI ? A_TrayMenu.Check(menuDzwieki) : A_TrayMenu.Uncheck(menuDzwieki)
    (optUpdateZrodlo = "github") ? A_TrayMenu.Check(menuUpdSrc) : A_TrayMenu.Uncheck(menuUpdSrc)

    updTag := (optUpdateZrodlo = "github") ? "GH" : "ZIP"
    tip := "YT Nexus v" APP_VERSION " • " NazwaPrzegladarki(optPrzegladarka) " • " optCelStrona " • Upd:" updTag " • Y:" (aktywnyY ? "ON" : "OFF") " R:" (aktywnyR ? "ON" : "OFF") " L:" (aktywnyL ? "ON" : "OFF")
    A_IconTip := (StrLen(tip) > 125) ? (SubStr(tip, 1, 124) "…") : tip
}

; ============================================================
; MULTI-BAZA FILMÓW + ASYNCHRONICZNA MINIATURKA W RAM
; ============================================================
UstawPoleLinku(wartosc) {
    global poleLink, ignorujZmianePola
    SetTimer(PrzetworzZmianeLinku, 0)
    ignorujZmianePola := true
    try poleLink.Value := wartosc
    ignorujZmianePola := false
}

OnZmianaPolaLinku(*) {
    global ignorujZmianePola
    if ignorujZmianePola
        return
    SetTimer(PrzetworzZmianeLinku, -500)
}

PobierzAktywnyFilm() {
    global bazaLista, bazaIndex
    if (bazaLista.Length = 0)
        return 0
    bazaIndex := Clamp(bazaIndex, 1, bazaLista.Length)
    return bazaLista[bazaIndex]
}

PobierzAktywnyLink() {
    f := PobierzAktywnyFilm()
    return f ? f.link : ""
}

PoPobraniuInfoFilmu(vid, dane) {
    global bazaLista, oknoOtwarte, oknoZminimalizowane
    zmieniono := false
    for item in bazaLista {
        if (item.id = vid) {
            if (dane.dlugosc > 0)
                item.dlugosc := dane.dlugosc
            if (dane.tytul != "")
                item.tytul := dane.tytul
            zmieniono := true
            break
        }
    }
    if zmieniono
        ZapiszUstawienia()
    OdswiezStatusBazy()
    if (oknoOtwarte && !oknoZminimalizowane)
        RenderUI()
}

SynchronizujAktywnyFilmW_Tle() {
    f := PobierzAktywnyFilm()
    if !f
        return
    if (f.dlugosc = 0 || f.tytul = "") {
        PobierzInfoYouTubeAsync(f.id, PoPobraniuInfoFilmu)
    }
    ZaladujMiniatureDoRAM(f.id)
}

PrzelaczFilm(delta) {
    global bazaLista, bazaIndex
    if (bazaLista.Length <= 1)
        return
    bazaIndex += delta
    if (bazaIndex < 1)
        bazaIndex := bazaLista.Length
    if (bazaIndex > bazaLista.Length)
        bazaIndex := 1

    f := bazaLista[bazaIndex]
    UstawPoleLinku(f.link)
    ZaplanujZapisUstawien()
    OdswiezStatusBazy()
    LogujZdarzenie("ACT", "Film w bazie: " bazaIndex "/" bazaLista.Length " (" (f.tytul != "" ? SubStr(f.tytul, 1, 36) : f.id) ")")
    ZaladujMiniatureDoRAM(f.id)
    if (f.dlugosc = 0 || f.tytul = "")
        PobierzInfoYouTubeAsync(f.id, PoPobraniuInfoFilmu)
}

UsunAktywnyFilm() {
    global bazaLista, bazaIndex
    if (bazaLista.Length = 0)
        return
    usuniety := bazaLista[bazaIndex]
    bazaLista.RemoveAt(bazaIndex)
    LogujZdarzenie("ACT", "Usunięto film z bazy: " (usuniety.tytul != "" ? SubStr(usuniety.tytul, 1, 36) : usuniety.id))
    if (bazaIndex > bazaLista.Length)
        bazaIndex := Max(1, bazaLista.Length)

    if (bazaLista.Length = 0) {
        UstawPoleLinku("")
        AnulujPobieranieMiniatury()
        ZwolnijMiniature()
    } else {
        f := bazaLista[bazaIndex]
        UstawPoleLinku(f.link)
        ZaladujMiniatureDoRAM(f.id)
    }
    ZapiszUstawienia()
    OdswiezStatusBazy()
}

PrzelaczTrybBazy() {
    global optTrybLosowania
    optTrybLosowania := (optTrybLosowania = "jeden") ? "lista" : "jeden"
    ZaplanujZapisUstawien()
    LogujZdarzenie("ACT", "Tryb bazy YT: " (optTrybLosowania = "lista" ? "Losuj z listy" : "1 aktywny film"))
}

PrzetworzZmianeLinku() {
    global poleLink
    tekst := Trim(poleLink.Value)
    if (tekst = "")
        return
    vid := WyciagnijIdYouTube(tekst)
    if (vid = "")
        return
    DodajLubWybierzLink(tekst, false)
}

DodajZeSchowka(zTraya := false) {
    schowek := ""
    try schowek := Trim(A_Clipboard)
    if (WyciagnijIdYouTube(schowek) = "") {
        if zTraya {
            PokazHUD("W schowku nie ma linku YouTube", 0xFFF43F5E)
        } else {
            UstawStatusBazy("Brak linku YouTube w schowku", 0xFFF43F5E)
            SetTimer(OdswiezStatusBazy, -4000)
            LogujZdarzenie("WARN", "W schowku nie ma poprawnego linku YouTube")
        }
        return
    }
    UstawPoleLinku(schowek)
    DodajLubWybierzLink(schowek, zTraya)
    if zTraya
        PokazHUD("Dodano film do bazy YT", 0xFF34D399)
}

WyczyscPoleLinku() {
    UstawPoleLinku("")
    LogujZdarzenie("ACT", "Wyczyszczono pole linku YT")
}

DodajLubWybierzLink(tekst, zTraya := false, synchronicznie := false) {
    global bazaLista, bazaIndex

    bezpTekst := SubStr(Trim(tekst), 1, 512)
    vid := WyciagnijIdYouTube(bezpTekst)
    if (vid = "")
        return

    for i, item in bazaLista {
        if (item.id = vid) {
            bazaIndex := i
            item.link := bezpTekst
            ZapiszUstawienia()
            OdswiezStatusBazy()
            ZaladujMiniatureDoRAM(vid)
            if (item.dlugosc = 0 || item.tytul = "") {
                if synchronicznie {
                    dane := PobierzInfoYouTube(vid)
                    if (dane.dlugosc > 0)
                        item.dlugosc := dane.dlugosc
                    if (dane.tytul != "")
                        item.tytul := dane.tytul
                    ZapiszUstawienia()
                    OdswiezStatusBazy()
                } else {
                    PobierzInfoYouTubeAsync(vid, PoPobraniuInfoFilmu)
                }
            }
            return
        }
    }

    if (bazaLista.Length >= 500) {
        LogujZdarzenie("WARN", "Osiągnięto limit bazy filmów YT (500) — usuń starszy wpis, aby dodać nowy")
        UstawStatusBazy("Baza YT pełna (limit 500 filmów)", 0xFFFBBF24)
        SetTimer(OdswiezStatusBazy, -4000)
        PokazHUD("Osiągnięto limit bazy YT (500)", 0xFFFBBF24)
        return
    }

    if synchronicznie {
        dane := PobierzInfoYouTube(vid)
        nowyFilm := { link: bezpTekst, id: vid, tytul: dane.tytul, dlugosc: dane.dlugosc }
        bazaLista.Push(nowyFilm)
        bazaIndex := bazaLista.Length
        ZapiszUstawienia()
        OdswiezStatusBazy()
        ZaladujMiniatureDoRAM(vid)
        return
    }

    nowyFilm := { link: bezpTekst, id: vid, tytul: "", dlugosc: 0 }
    bazaLista.Push(nowyFilm)
    bazaIndex := bazaLista.Length
    ZapiszUstawienia()
    LogujZdarzenie("OK", "Dodano nowy film YT do bazy (ID: " vid ")")

    UstawStatusBazy("Pobieranie tytułu i miniaturki...", PobierzPaleteMotywu().accent2)
    RenderUI()

    PobierzInfoYouTubeAsync(vid, PoPobraniuInfoFilmu)
    ZaladujMiniatureDoRAM(vid)
}

ZwolnijMiniature() {
    global pThumbBmp, thumbLoadedId
    if pThumbBmp {
        try DllCall("gdiplus\GdipDisposeImage", "ptr", pThumbBmp)
        pThumbBmp := 0
    }
    thumbLoadedId := ""
}

AnulujPobieranieMiniatury() {
    global thumbAsyncReq, thumbAsyncVid, thumbAsyncGen
    SetTimer(SprawdzMiniatureAsync, 0)
    thumbAsyncGen += 1
    if thumbAsyncReq {
        try thumbAsyncReq.Abort()
        thumbAsyncReq := 0
    }
    thumbAsyncVid := ""
}

AnulujPobieranieInfo() {
    global infoAsyncReq, infoAsyncVid, infoAsyncCb, infoAsyncGen
    SetTimer(SprawdzInfoAsync, 0)
    infoAsyncGen += 1
    if infoAsyncReq {
        try infoAsyncReq.Abort()
        infoAsyncReq := 0
    }
    infoAsyncVid := ""
    infoAsyncCb := 0
}

ZaladujMiniatureDoRAM(videoId) {
    global thumbLoadedId, thumbAsyncReq, thumbAsyncGen, thumbAsyncStart, thumbAsyncVid

    if (videoId = "" || !CzyPoprawnyVideoId(videoId)) {
        AnulujPobieranieMiniatury()
        ZwolnijMiniature()
        return
    }
    if (videoId = thumbLoadedId) {
        AnulujPobieranieMiniatury()
        return
    }
    if (thumbAsyncReq && thumbAsyncVid = videoId)
        return

    AnulujPobieranieMiniatury()
    ZwolnijMiniature()

    thumbUrl := "https://i.ytimg.com/vi/" videoId "/mqdefault.jpg"
    if !CzyDozwolonyUrlSieciowy(thumbUrl, "youtube")
        return

    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2000, 2000, 2000, 3500)
        req.Open("GET", thumbUrl, true)
        KonfigurujBezpiecznyWinHttp(req)
        req.Send()

        thumbAsyncGen += 1
        thumbAsyncReq := req
        thumbAsyncVid := videoId
        thumbAsyncStart := A_TickCount
        SetTimer(SprawdzMiniatureAsync, 30)
    }
}

SprawdzMiniatureAsync() {
    global thumbAsyncReq, thumbAsyncGen, thumbAsyncStart, thumbAsyncVid
    global pThumbBmp, thumbLoadedId, thumbAnim, oknoOtwarte, oknoZminimalizowane

    if !thumbAsyncReq {
        SetTimer(SprawdzMiniatureAsync, 0)
        return
    }

    if (UplyneloMs(thumbAsyncStart) > 4500) {
        AnulujPobieranieMiniatury()
        return
    }

    gotowe := false
    try {
        gotowe := thumbAsyncReq.WaitForResponse(0)
    } catch {
        AnulujPobieranieMiniatury()
        return
    }

    if !gotowe
        return

    SetTimer(SprawdzMiniatureAsync, 0)
    req := thumbAsyncReq
    vid := thumbAsyncVid
    gen := thumbAsyncGen
    thumbAsyncReq := 0
    thumbAsyncVid := ""

    aktywny := PobierzAktywnyFilm()
    if (!aktywny || aktywny.id != vid || gen != thumbAsyncGen)
        return

    try {
        if (req.Status != 200)
            return
        clThumb := PobierzContentLengthWinHttp(req)
        if (clThumb > 5242880)
            return

        arr := req.ResponseBody
        if (ComObjType(arr) != 0x2011)
            return

        pSA := ComObjValue(arr)
        lb := 0, ub := 0
        DllCall("oleaut32\SafeArrayGetLBound", "ptr", pSA, "uint", 1, "int*", &lb)
        DllCall("oleaut32\SafeArrayGetUBound", "ptr", pSA, "uint", 1, "int*", &ub)
        size := ub - lb + 1
        if (size <= 0 || size > 5242880)
            return

        hMem := DllCall("GlobalAlloc", "uint", 0x0002, "uptr", size, "ptr")
        if !hMem
            return

        pMem := DllCall("GlobalLock", "ptr", hMem, "ptr")
        if !pMem {
            DllCall("GlobalFree", "ptr", hMem)
            return
        }

        pData := 0
        if (DllCall("oleaut32\SafeArrayAccessData", "ptr", pSA, "ptr*", &pData) != 0) {
            DllCall("GlobalUnlock", "ptr", hMem)
            DllCall("GlobalFree", "ptr", hMem)
            return
        }
        DllCall("RtlMoveMemory", "ptr", pMem, "ptr", pData, "uptr", size)
        DllCall("oleaut32\SafeArrayUnaccessData", "ptr", pSA)
        DllCall("GlobalUnlock", "ptr", hMem)

        pStream := 0
        if (DllCall("ole32\CreateStreamOnHGlobal", "ptr", hMem, "int", 1, "ptr*", &pStream) = 0 && pStream) {
            pBmp := 0
            if (DllCall("gdiplus\GdipCreateBitmapFromStream", "ptr", pStream, "ptr*", &pBmp) = 0 && pBmp) {
                ZwolnijMiniature()
                pThumbBmp := pBmp
                thumbLoadedId := vid
                thumbAnim := 0.0
                if (oknoOtwarte && !oknoZminimalizowane)
        RenderUI()
            }
            ObjRelease(pStream)
        } else {
            DllCall("GlobalFree", "ptr", hMem)
        }
    }
}

UstawStatusBazy(tekst, kolor) {
    global bazaStatusTekst, bazaStatusKolor, ostatniStatusTekst, statusAnim
    bazaStatusTekst := tekst
    bazaStatusKolor := kolor
    if (bazaStatusTekst != ostatniStatusTekst) {
        ostatniStatusTekst := bazaStatusTekst
        statusAnim := 0.0
    }
}

OdswiezStatusBazy() {
    global bazaLista, aktywnyY, aktywnyR, aktywnyL, skrotR, optCelStrona, optPrzegladarka
    global bazaStatusTekst, bazaStatusKolor, ostatniStatusTekst, statusAnim

    pal := PobierzPaleteMotywu()
    aktywne := ""
    if aktywnyY
        aktywne .= "Y"
    if aktywnyR
        aktywne .= (aktywne != "" ? " + " : "") . "R"
    if aktywnyL
        aktywne .= (aktywne != "" ? " + " : "") . "L"

    if (aktywne = "") {
        bazaStatusTekst := "Wszystkie skróty wyłączone — kliknij kartę, aby aktywować"
        bazaStatusKolor := 0xFF94A3B8
    } else if (aktywnyR && bazaLista.Length = 0) {
        bazaStatusTekst := "Aktywne: " aktywne "  •  Dodaj film YT po prawej (dla " FormatujSkrot(skrotR) ")"
        bazaStatusKolor := pal.rAccent
    } else {
        ile := bazaLista.Length
        bazaStatusTekst := "Aktywne: " aktywne "  •  " NazwaPrzegladarki(optPrzegladarka) "  •  Cel: " optCelStrona "  •  Baza: " ile
        bazaStatusKolor := pal.autoAccent
    }
    if (bazaStatusTekst != ostatniStatusTekst) {
        ostatniStatusTekst := bazaStatusTekst
        statusAnim := 0.0
    }
}

; ============================================================
; ZAPIS I ODCZYT W REJESTRZE (ZERO PLIKÓW NA DYSKU)
; ============================================================
WczytajUstawienia() {
    global regUstawienia, bazaLista, bazaIndex, optTrybLosowania
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL
    global optGlosnosc20, optGlosnoscPoziom
    global optFullscreen, optSpotify, optAudioTryb, optAutostart, optChowajPoSkoku, optHud
    global optAudioFade, optDzwiekiUI, optZapamietajStan
    global optZakresMin, optZakresMax, optPominIntro, optPominOutro, optCelStrona, optCelTrybAkcji
    global optPrzegladarka, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global presetyStron, aktywnyPresetIdx, splitCol, splitYR, splitV
    global oknoZmaksymalizowane, winBazX, winBazY, winMaPozycje
    global optGeminiApiKey, optGeminiModel, optUpdateZrodlo

    try aktywnyY := (Integer(RegRead(regUstawienia, "AktywnyY")) = 1)
    try aktywnyR := (Integer(RegRead(regUstawienia, "AktywnyR")) = 1)
    try aktywnyL := (Integer(RegRead(regUstawienia, "AktywnyL")) = 1)
    try skrotY := RegRead(regUstawienia, "SkrotY")
    try skrotR := RegRead(regUstawienia, "SkrotR")
    try skrotL := RegRead(regUstawienia, "SkrotL")
    try optGlosnosc20 := (Integer(RegRead(regUstawienia, "Glosnosc20")) = 1)
    try optGlosnoscPoziom := Clamp(Integer(RegRead(regUstawienia, "GlosnoscPoziom")), 5, 100)
    try optFullscreen := (Integer(RegRead(regUstawienia, "Fullscreen")) = 1)
    try optSpotify := (Integer(RegRead(regUstawienia, "Spotify")) = 1)
    try optAudioTryb := RegRead(regUstawienia, "AudioTryb")
    try optAutostart := (Integer(RegRead(regUstawienia, "Autostart")) = 1)
    try optChowajPoSkoku := (Integer(RegRead(regUstawienia, "ChowajPoSkoku")) = 1)
    try optHud := (Integer(RegRead(regUstawienia, "PokazHUD")) = 1)
    try optAudioFade := (Integer(RegRead(regUstawienia, "AudioFade")) = 1)
    try optDzwiekiUI := (Integer(RegRead(regUstawienia, "DzwiekiUI")) = 1)
    try optZapamietajStan := (Integer(RegRead(regUstawienia, "ZapamietajStan")) = 1)
    try optTrybLosowania := RegRead(regUstawienia, "TrybLosowania")
    try optZakresMin := Clamp(Integer(RegRead(regUstawienia, "ZakresMin")), 0, 90)
    try optZakresMax := Clamp(Integer(RegRead(regUstawienia, "ZakresMax")), 10, 100)
    try optPominIntro := Clamp(Integer(RegRead(regUstawienia, "PominIntro")), 0, 300)
    try optPominOutro := Clamp(Integer(RegRead(regUstawienia, "PominOutro")), 0, 300)
    try optCelStrona := RegRead(regUstawienia, "CelStrona")
    try optCelTrybAkcji := RegRead(regUstawienia, "CelTrybAkcji")
    try optPrzegladarka := RegRead(regUstawienia, "Przegladarka")
    try optMotyw := RegRead(regUstawienia, "Motyw")
    try customAccent1 := 0xFF000000 | (Integer(RegRead(regUstawienia, "CustomAccent1")) & 0xFFFFFF)
    try customAccent2 := 0xFF000000 | (Integer(RegRead(regUstawienia, "CustomAccent2")) & 0xFFFFFF)
    try customStyl := Clamp(Integer(RegRead(regUstawienia, "CustomStyl")), 1, 3)
    try customPrzezr := Clamp(Integer(RegRead(regUstawienia, "CustomPrzezr")), 0, 55)
    rawGeminiKey := ""
    try rawGeminiKey := Trim(RegRead(regUstawienia, "GeminiApiKey"))
    if (SubStr(rawGeminiKey, 1, 6) = "DPAPI:") {
        decKey := OdszyfrujDPAPI(rawGeminiKey)
        walKey := WalidujKluczAPI(decKey)
        optGeminiApiKey := walKey.ok ? walKey.wartosc : ""
    } else if (rawGeminiKey != "") {
        walKey := WalidujKluczAPI(rawGeminiKey)
        if walKey.ok {
            optGeminiApiKey := walKey.wartosc
            encMig := SzyfrujDPAPI(optGeminiApiKey)
            if (encMig != "")
                try RegWrite(encMig, "REG_SZ", regUstawienia, "GeminiApiKey")
        } else {
            optGeminiApiKey := ""
            try RegWrite("", "REG_SZ", regUstawienia, "GeminiApiKey")
        }
    } else {
        optGeminiApiKey := ""
    }
    try optGeminiModel := Trim(RegRead(regUstawienia, "GeminiModel"))
    if (optGeminiModel = "gemini-2.5-pro" || optGeminiModel = "gemini-3.8-flash")
        optGeminiModel := "gemini-3.8-flash"
    else if (optGeminiModel = "gemini-2.5-flash-lite")
        optGeminiModel := "gemini-2.5-flash-lite"
    else
        optGeminiModel := "gemini-3.5-flash-lite"
    try optUpdateZrodlo := StrLower(Trim(RegRead(regUstawienia, "UpdateZrodlo")))
    if (optUpdateZrodlo != "zip")
        optUpdateZrodlo := "github"
    ; Usuń ewentualny stary klucz GithubRepo — repozytorium jest ustawione fabrycznie i zablokowane
    try RegDelete(regUstawienia, "GithubRepo")

    try oknoZmaksymalizowane := (Integer(RegRead(regUstawienia, "WinMax")) = 1)
    try {
        wxReg := Integer(RegRead(regUstawienia, "WinX"))
        wyReg := Integer(RegRead(regUstawienia, "WinY"))
        if (wxReg > -10000 && wyReg > -10000 && wxReg < 32000 && wyReg < 32000) {
            winBazX := wxReg
            winBazY := wyReg
            winMaPozycje := true
        }
    }

    ; 8 oficjalnych, stałych kafelków stron (gwarantowana czystość i niezawodność)
    presetyStron := PobierzDomyslnePresetyStron()
    try aktywnyPresetIdx := Clamp(Integer(RegRead(regUstawienia, "AktywnyPresetIdx")), 1, 8)

    dopasowano := false
    if (optCelStrona != "") {
        for i, pr in presetyStron {
            if (StrLower(pr.cel) = StrLower(optCelStrona) || WyciagnijKluczStrony(pr.cel) = WyciagnijKluczStrony(optCelStrona)) {
                aktywnyPresetIdx := i
                optCelStrona := pr.cel
                dopasowano := true
                break
            }
        }
    }
    if !dopasowano {
        aktywnyPresetIdx := Clamp(aktywnyPresetIdx, 1, 8)
        optCelStrona := presetyStron[aktywnyPresetIdx].cel
    }

    ; Wczytaj zapisane proporcje kafelków (splittery)
    try splitCol := Clamp(Integer(RegRead(regUstawienia, "SplitCol")) / 1000.0, 0.50, 0.74)
    try splitYR := Clamp(Integer(RegRead(regUstawienia, "SplitYR")) / 1000.0, 0.36, 0.64)
    wagiSuma := 0.0
    noweV := []
    Loop 5 {
        wVal := 0
        try wVal := Integer(RegRead(regUstawienia, "SplitV" A_Index))
        if (wVal >= 60 && wVal <= 600) {
            noweV.Push(wVal / 1000.0)
            wagiSuma += wVal / 1000.0
        }
    }
    if (noweV.Length = 5 && wagiSuma > 0.5) {
        Loop 5
            splitV[A_Index] := noweV[A_Index] / wagiSuma
    }

    if (optZakresMax - optZakresMin < 10) {
        optZakresMax := Min(100, optZakresMin + 10)
        optZakresMin := Max(0, optZakresMax - 10)
    }

    if (skrotY = "" || StrLen(skrotY) > 32 || RegExMatch(skrotY, "[\x00-\x1F]"))
        skrotY := "^!y"
    if (skrotR = "" || StrLen(skrotR) > 32 || RegExMatch(skrotR, "[\x00-\x1F]"))
        skrotR := "^!r"
    if (skrotL = "" || StrLen(skrotL) > 32 || RegExMatch(skrotL, "[\x00-\x1F]"))
        skrotL := "^!l"
    if (optTrybLosowania != "lista")
        optTrybLosowania := "jeden"
    if (optCelTrybAkcji != "wideo" && optCelTrybAkcji != "f11" && optCelTrybAkcji != "max" && optCelTrybAkcji != "brak")
        optCelTrybAkcji := "auto"
    if (optAudioTryb != "spotify" && optAudioTryb != "media")
        optAudioTryb := "auto"
    if (optPrzegladarka != "opera" && optPrzegladarka != "chrome" && optPrzegladarka != "edge" && optPrzegladarka != "brave" && optPrzegladarka != "firefox")
        optPrzegladarka := "auto"
    if (optMotyw != "emerald" && optMotyw != "crimson" && optMotyw != "arctic" && optMotyw != "custom")
        optMotyw := "aurora"

    bazaLista := []
    cnt := 0
    hasCount := false
    try {
        cnt := Integer(RegRead(regUstawienia, "Count"))
        hasCount := true
    }

    if hasCount {
        cnt := Clamp(cnt, 0, 500)
        if (cnt > 0) {
            Loop cnt {
                idx := A_Index
                lnk := "", vid := "", tyt := "", dl := 0
                try lnk := RegRead(regUstawienia, "Item" idx "_Link")
                try vid := RegRead(regUstawienia, "Item" idx "_Id")
                try tyt := RegRead(regUstawienia, "Item" idx "_Tytul")
                try dl := Integer(RegRead(regUstawienia, "Item" idx "_Dlugosc"))
                if (CzyPoprawnyVideoId(vid))
                    bazaLista.Push({ link: SubStr(lnk, 1, 512), id: vid, tytul: SubStr(tyt, 1, 512), dlugosc: Max(0, dl) })
            }
            try bazaIndex := Clamp(Integer(RegRead(regUstawienia, "ActiveIdx")), 1, Max(1, bazaLista.Length))
        }
    } else {
        oldLink := "", oldId := "", oldTyt := "", oldDl := 0
        try oldLink := RegRead(regUstawienia, "Link")
        try oldId := RegRead(regUstawienia, "Id")
        try oldTyt := RegRead(regUstawienia, "Tytul")
        try oldDl := Integer(RegRead(regUstawienia, "Dlugosc"))
        if (CzyPoprawnyVideoId(oldId)) {
            bazaLista.Push({ link: SubStr(oldLink, 1, 512), id: oldId, tytul: SubStr(oldTyt, 1, 512), dlugosc: Max(0, oldDl) })
            bazaIndex := 1
        }
    }
}

ZaplanujZapisUstawien() {
    SetTimer(ZapiszUstawienia, -300)
}

ZapiszUstawienia() {
    SetTimer(ZapiszUstawienia, 0)
    global regUstawienia, bazaLista, bazaIndex, optTrybLosowania
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL
    global optGlosnosc20, optGlosnoscPoziom
    global optFullscreen, optSpotify, optAudioTryb, optAutostart, optChowajPoSkoku, optHud
    global optAudioFade, optDzwiekiUI, optZapamietajStan
    global optZakresMin, optZakresMax, optPominIntro, optPominOutro, optCelStrona, optCelTrybAkcji
    global optPrzegladarka, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global presetyStron, aktywnyPresetIdx, splitCol, splitYR, splitV
    global oknoZmaksymalizowane, winBazX, winBazY, winMaPozycje
    global optGeminiApiKey, optGeminiModel, optUpdateZrodlo

    try {
        RegWrite(aktywnyY ? 1 : 0, "REG_DWORD", regUstawienia, "AktywnyY")
        RegWrite(aktywnyR ? 1 : 0, "REG_DWORD", regUstawienia, "AktywnyR")
        RegWrite(aktywnyL ? 1 : 0, "REG_DWORD", regUstawienia, "AktywnyL")
        RegWrite(skrotY, "REG_SZ", regUstawienia, "SkrotY")
        RegWrite(skrotR, "REG_SZ", regUstawienia, "SkrotR")
        RegWrite(skrotL, "REG_SZ", regUstawienia, "SkrotL")
        RegWrite(optGlosnosc20 ? 1 : 0, "REG_DWORD", regUstawienia, "Glosnosc20")
        RegWrite(optGlosnoscPoziom, "REG_DWORD", regUstawienia, "GlosnoscPoziom")
        RegWrite(optFullscreen ? 1 : 0, "REG_DWORD", regUstawienia, "Fullscreen")
        RegWrite(optSpotify ? 1 : 0, "REG_DWORD", regUstawienia, "Spotify")
        RegWrite(optAudioTryb, "REG_SZ", regUstawienia, "AudioTryb")
        RegWrite(optAutostart ? 1 : 0, "REG_DWORD", regUstawienia, "Autostart")
        RegWrite(optChowajPoSkoku ? 1 : 0, "REG_DWORD", regUstawienia, "ChowajPoSkoku")
        RegWrite(optHud ? 1 : 0, "REG_DWORD", regUstawienia, "PokazHUD")
        RegWrite(optAudioFade ? 1 : 0, "REG_DWORD", regUstawienia, "AudioFade")
        RegWrite(optDzwiekiUI ? 1 : 0, "REG_DWORD", regUstawienia, "DzwiekiUI")
        RegWrite(optZapamietajStan ? 1 : 0, "REG_DWORD", regUstawienia, "ZapamietajStan")
        RegWrite(optTrybLosowania, "REG_SZ", regUstawienia, "TrybLosowania")
        RegWrite(optZakresMin, "REG_DWORD", regUstawienia, "ZakresMin")
        RegWrite(optZakresMax, "REG_DWORD", regUstawienia, "ZakresMax")
        RegWrite(optPominIntro, "REG_DWORD", regUstawienia, "PominIntro")
        RegWrite(optPominOutro, "REG_DWORD", regUstawienia, "PominOutro")
        RegWrite(optCelStrona, "REG_SZ", regUstawienia, "CelStrona")
        RegWrite(optCelTrybAkcji, "REG_SZ", regUstawienia, "CelTrybAkcji")
        RegWrite(optPrzegladarka, "REG_SZ", regUstawienia, "Przegladarka")
        RegWrite(optMotyw, "REG_SZ", regUstawienia, "Motyw")
        RegWrite(customAccent1 & 0xFFFFFF, "REG_DWORD", regUstawienia, "CustomAccent1")
        RegWrite(customAccent2 & 0xFFFFFF, "REG_DWORD", regUstawienia, "CustomAccent2")
        RegWrite(customStyl, "REG_DWORD", regUstawienia, "CustomStyl")
        RegWrite(customPrzezr, "REG_DWORD", regUstawienia, "CustomPrzezr")
        if (optGeminiApiKey = "") {
            RegWrite("", "REG_SZ", regUstawienia, "GeminiApiKey")
        } else {
            encKey := SzyfrujDPAPI(optGeminiApiKey)
            if (encKey != "")
                RegWrite(encKey, "REG_SZ", regUstawienia, "GeminiApiKey")
            else
                LogujZdarzenie("WARN", "Nie udało się zaszyfrować klucza API przez DPAPI — zachowano poprzedni wpis")
        }
        RegWrite(optGeminiModel, "REG_SZ", regUstawienia, "GeminiModel")
        RegWrite(optUpdateZrodlo, "REG_SZ", regUstawienia, "UpdateZrodlo")
        RegWrite(aktywnyPresetIdx, "REG_DWORD", regUstawienia, "AktywnyPresetIdx")
        RegWrite(Round(splitCol * 1000), "REG_DWORD", regUstawienia, "SplitCol")
        RegWrite(Round(splitYR * 1000), "REG_DWORD", regUstawienia, "SplitYR")
        Loop 5
            RegWrite(Round(splitV[A_Index] * 1000), "REG_DWORD", regUstawienia, "SplitV" A_Index)
        RegWrite(oknoZmaksymalizowane ? 1 : 0, "REG_DWORD", regUstawienia, "WinMax")
        if winMaPozycje {
            RegWrite(String(winBazX), "REG_SZ", regUstawienia, "WinX")
            RegWrite(String(winBazY), "REG_SZ", regUstawienia, "WinY")
        }

        staryCnt := 0
        try staryCnt := Clamp(Integer(RegRead(regUstawienia, "Count")), 0, 500)
        RegWrite(bazaLista.Length, "REG_DWORD", regUstawienia, "Count")
        RegWrite(bazaIndex, "REG_DWORD", regUstawienia, "ActiveIdx")

        for i, f in bazaLista {
            RegWrite(f.link, "REG_SZ", regUstawienia, "Item" i "_Link")
            RegWrite(f.id, "REG_SZ", regUstawienia, "Item" i "_Id")
            RegWrite(f.tytul, "REG_SZ", regUstawienia, "Item" i "_Tytul")
            RegWrite(f.dlugosc, "REG_DWORD", regUstawienia, "Item" i "_Dlugosc")
        }

        if (staryCnt > bazaLista.Length) {
            Loop (staryCnt - bazaLista.Length) {
                k := bazaLista.Length + A_Index
                try RegDelete(regUstawienia, "Item" k "_Link")
                try RegDelete(regUstawienia, "Item" k "_Id")
                try RegDelete(regUstawienia, "Item" k "_Tytul")
                try RegDelete(regUstawienia, "Item" k "_Dlugosc")
            }
        }
    }
}

; ============================================================
; ANIMACJE GŁÓWNEGO OKNA (60 FPS + EASE-OUT CUBIC)
; ============================================================
SprawdzWidocznoscPozycjiOkna() {
    global winBazX, winBazY, stdW, stdH, winMaPozycje
    if !winMaPozycje
        return
    try {
        midX := winBazX + (stdW // 2)
        midY := winBazY + (stdH // 2)
        widoczne := false
        Loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index, &wL, &wT, &wR, &wB)
            if (midX >= wL && midX <= wR && midY >= wT && midY <= wB) {
                widoczne := true
                break
            }
        }
        if !widoczne
            winMaPozycje := false
    }
}

PokazOknoPlynnie(aktywuj := true) {
    global okno, poleLink, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, winAnimTryb, winAnimT
    global winBazX, winBazY, stdW, stdH, winMaPozycje, lastWinY, animLastTime, scale, ostatniInterwalAnim, uiReveal

    UstawSzybkiTimer(true)
    animLastTime := PobierzCzasSek()
    lastWinY := -99999
    showPrefix := aktywuj ? "Restore" : "NA"

    if !oknoOtwarte {
        SprawdzWidocznoscPozycjiOkna()
        oknoOtwarte := true
        oknoZminimalizowane := false
        UstawAlfaOknaSzybko(okno.Hwnd, 0)
        if oknoZmaksymalizowane {
            UstawNormalnyPlacementOkna()
            okno.Show(aktywuj ? "Maximize" : "Maximize NA")
        } else if winMaPozycje {
            okno.Show(showPrefix " x" winBazX " y" (winBazY + Round(26 * scale)) " w" stdW " h" stdH)
        } else {
            okno.Show(showPrefix " w" stdW " h" stdH)
            try {
                WinGetPos(&wx, &wy, , , okno.Hwnd)
                winBazX := wx
                winBazY := wy
                winMaPozycje := true
                PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY + Round(26 * scale))
            }
        }
        try PostMessage(0x00B1, -1, 0, , poleLink.Hwnd)
        if aktywuj
            try DllCall("SetFocus", "ptr", okno.Hwnd)
        RenderUI()
        winAnimTryb := "open"
        winAnimT := 0.0
        uiReveal := 0.0
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    } else if (oknoZminimalizowane || CzyZminimalizowane(okno.Hwnd)) {
        oknoZminimalizowane := false
        UstawAlfaOknaSzybko(okno.Hwnd, 0)
        if oknoZmaksymalizowane {
            UstawNormalnyPlacementOkna()
            okno.Show(aktywuj ? "Maximize" : "Maximize NA")
        } else {
            if aktywuj {
                try WinRestore(okno.Hwnd)
            } else {
                try okno.Show("NA")
            }
            if !winMaPozycje {
                try {
                    WinGetPos(&wx, &wy, , , okno.Hwnd)
                    winBazX := wx
                    winBazY := wy
                    winMaPozycje := true
                }
            }
            PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY + Round(40 * scale))
        }
        RenderUI()
        winAnimTryb := "restore"
        winAnimT := 0.0
        uiReveal := 0.0
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    } else {
        if (winAnimTryb = "close" || winAnimTryb = "minimize") {
            winAnimTryb := "open"
            winAnimT := Max(0.0, 1.0 - winAnimT)
        }
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
    if aktywuj
        try WinActivate(okno.Hwnd)
}

AnimTick() {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, oknoPrzeciagane, winAnimTryb, winAnimT
    global winBazX, winBazY, winMaPozycje, animLastTime, scale, animVol, volSnapPulse, clickPulse, themeMix
    global statusAnim, verdictAnim, scanVis, scanPhase, scanColMix, scanDoneFlash, logEntryAnim, thumbAnim, logScroll, animLogScroll
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, modalHitboxes, poleLink, aiCopyFlash, aiGenFlash, aiApiWToku, aiApiPhase
    global bazaStatusKolor, animStatusKolor, modC1, modC2, modAnimC1, modAnimC2, modPrzezr, modAnimPrzezr
    global updAnimTryb, updAnimT, updAnimPhase, updVis, autoUpdateWToku
    global animZakresMin, animZakresMax, optZakresMin, optZakresMax, animPreset, skanStrony
    global mouseLX, mouseLY, smoothMouseX, smoothMouseY, cursorGlowAlpha, uiW, uiH, splitterBrudny, hoveredSplitter, przeciaganySplitter, animSplAlpha, animSplId
    global wavePhase, auroraPhase, animTgl, velTgl, animHover, hoveredId
    global ostatniInterwalAnim
    global aktywnyY, aktywnyR, aktywnyL, optGlosnosc20, optGlosnoscPoziom
    global optFullscreen, optZapamietajStan, optSpotify, optAutostart, optChowajPoSkoku, optHud, optAudioFade, optDzwiekiUI, aktywnyPresetIdx, uiReveal

    if (!oknoOtwarte || oknoZminimalizowane || oknoPrzeciagane) {
        SetTimer(AnimTick, 0)
        UstawSzybkiTimer(false)
        return
    }

    teraz := PobierzCzasSek()
    dt := Clamp(teraz - animLastTime, 0.002, 0.033)
    animLastTime := teraz

    ; 1. Czysto sprzętowe (DWM GPU 144 FPS) animacje okna — ZERO przerysowywania GDI+ podczas zjazdu/wjazdu!
    if (winAnimTryb = "open" || winAnimTryb = "restore") {
        czasTrwania := (winAnimTryb = "restore") ? 0.20 : 0.18
        dystans := (winAnimTryb = "restore") ? 40.0 : 26.0

        winAnimT := Min(1.0, winAnimT + dt / czasTrwania)
        eased := 1.0 - (1.0 - winAnimT) ** 4 ; macOS quartic ease-out

        if (winMaPozycje && !oknoZmaksymalizowane) {
            curY := winBazY + Round(dystans * scale * (1.0 - eased))
            PrzesunOknoSzybko(okno.Hwnd, winBazX, curY)
        }

        docAlfa := PobierzDoceloweAlfaOkna()
        if (winAnimT >= 0.995) {
            winAnimT := 1.0
            winAnimTryb := "idle"
            if (winMaPozycje && !oknoZmaksymalizowane)
                PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY)
            UstawAlfaOknaSzybko(okno.Hwnd, docAlfa)
        } else {
            UstawAlfaOknaSzybko(okno.Hwnd, Round(Min(1.0, eased * 1.12) * docAlfa))
            return ; Zatrzymaj się na GPU — 0.1 ms na klatkę!
        }
    } else if (winAnimTryb = "minimize") {
        docAlfa := PobierzDoceloweAlfaOkna()
        winAnimT := Min(1.0, winAnimT + dt / 0.17)
        eased := winAnimT * winAnimT * (3.0 - 2.0 * winAnimT) ; gładki smoothstep

        if (winMaPozycje && !oknoZmaksymalizowane) {
            curY := winBazY + Round(56 * scale * eased)
            PrzesunOknoSzybko(okno.Hwnd, winBazX, curY)
        }
        UstawAlfaOknaSzybko(okno.Hwnd, Max(0, Round((1.0 - eased) * docAlfa)))

        if (winAnimT >= 0.995) {
            winAnimT := 1.0
            winAnimTryb := "idle"
            oknoZminimalizowane := true
            SetTimer(AnimTick, 0)
            UstawSzybkiTimer(false)
            try WinMinimize(okno.Hwnd)
            UstawAlfaOknaSzybko(okno.Hwnd, docAlfa)
        }
        return ; Czysty GPU DWM — zero zacięć!
    } else if (winAnimTryb = "close") {
        docAlfa := PobierzDoceloweAlfaOkna()
        winAnimT := Min(1.0, winAnimT + dt / 0.16)
        eased := winAnimT * winAnimT * (3.0 - 2.0 * winAnimT)

        if (winMaPozycje && !oknoZmaksymalizowane) {
            curY := winBazY + Round(28 * scale * eased)
            PrzesunOknoSzybko(okno.Hwnd, winBazX, curY)
        }
        UstawAlfaOknaSzybko(okno.Hwnd, Max(0, Round((1.0 - eased) * docAlfa)))

        if (winAnimT >= 0.995) {
            winAnimT := 0.0
            winAnimTryb := "idle"
            try okno.Hide()
            if (winMaPozycje && !oknoZmaksymalizowane)
                PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY)
            UstawAlfaOknaSzybko(okno.Hwnd, docAlfa)
            oknoOtwarte := false
            oknoZminimalizowane := false
            hoveredId := ""
            SetTimer(AnimTick, 0)
            UstawSzybkiTimer(false)
        }
        return ; Czysty GPU DWM — zero zacięć!
    } else if (winAnimTryb = "kill") {
        docAlfa := PobierzDoceloweAlfaOkna()
        winAnimT := Min(1.0, winAnimT + dt / 0.14)
        eased := winAnimT * winAnimT * (3.0 - 2.0 * winAnimT)

        if (winMaPozycje && !oknoZmaksymalizowane) {
            curY := winBazY + Round(32 * scale * eased)
            PrzesunOknoSzybko(okno.Hwnd, winBazX, curY)
        }
        UstawAlfaOknaSzybko(okno.Hwnd, Max(0, Round((1.0 - eased) * docAlfa)))

        if (winAnimT >= 0.995) {
            winAnimTryb := "idle"
            ZabijProcesNatychmiast(true)
        }
        return ; Czysty GPU DWM — płynne wygaszenie przy KILL!
    }

    ; 1b. Płynne pojawianie się kart (Liquid Reveal po otwarciu okna)
    if (uiReveal < 1.0) {
        uiReveal := Min(1.0, uiReveal + dt * 3.8)
    }

    ; 2. Płynne przejście motywu (niezależne od FPS)
    if (themeMix < 1.0) {
        themeMix := Min(1.0, themeMix + dt * 3.8)
    }

    ; 3. Płynny impuls kliknięcia (ripple)
    if (clickPulse > 0.0) {
        clickPulse := Max(0.0, clickPulse - dt * 3.4)
    }
    if (volSnapPulse > 0.0) {
        volSnapPulse := Max(0.0, volSnapPulse - dt * 4.2)
    }

    ; Płynne animacje tekstu statusu, werdyktu strony, paska skanowania, konsoli i miniaturki
    if (statusAnim < 1.0)
        statusAnim := Min(1.0, statusAnim + dt * 6.0)
    if (verdictAnim < 1.0)
        verdictAnim := Min(1.0, verdictAnim + dt * 5.8)
    if (logEntryAnim < 1.0)
        logEntryAnim := Min(1.0, logEntryAnim + dt * 5.6)
    if (thumbAnim < 1.0)
        thumbAnim := Min(1.0, thumbAnim + dt * 4.4)

    ; Ultra-płynna widoczność, kolor i faza paska skanowania (zero skoków i szarpania)
    celScan := skanStrony.wTrakcie ? 1.0 : 0.0
    if (scanVis != celScan) {
        sRate := skanStrony.wTrakcie ? 14.0 : 8.5
        sDiffV := celScan - scanVis
        scanVis := (Abs(sDiffV) < 0.003) ? celScan : (scanVis + sDiffV * (1.0 - Exp(-sRate * dt)))
    }
    if (scanColMix != celScan) {
        cDiff := celScan - scanColMix
        scanColMix := (Abs(cDiff) < 0.003) ? celScan : (scanColMix + cDiff * (1.0 - Exp(-11.0 * dt)))
    }
    if (scanVis > 0.003) {
        scanPhase += dt * 0.78
        if (scanPhase >= 1.0)
            scanPhase -= Floor(scanPhase)
    }
    if (scanDoneFlash > 0.0) {
        scanDoneFlash := Max(0.0, scanDoneFlash - dt * 1.9)
    }

    ; Płynna interpolacja koloru diody statusu (zero nagłych przeskoków barw!)
    statusKolRuch := false
    if (animStatusKolor != bazaStatusKolor) {
        cMix := 1.0 - Exp(-12.0 * dt)
        nowySK := MieszajKolor(animStatusKolor, bazaStatusKolor, cMix)
        if (nowySK = animStatusKolor)
            animStatusKolor := bazaStatusKolor
        else {
            animStatusKolor := nowySK
            statusKolRuch := true
        }
    }

    ; Płynne pojawianie się / znikanie + jedwabisty hover + płynny morph kolorów w Kreatorze Motywu
    modalRuch := false
    if (modalTryb != "") {
        if modalZamykanie {
            modalAnim := Max(0.0, modalAnim - dt * 6.2)
            modalRuch := true
            if (modalAnim <= 0.005) {
                modalTryb := ""
                modalZamykanie := false
                modalAnim := 0.0
                modalHoverId := ""
                modalHoverAnim := Map()
                modalHitboxes := []
                try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 5)
                try DllCall("RedrawWindow", "ptr", poleLink.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
            }
        } else {
            if (modalAnim < 1.0) {
                modalAnim := Min(1.0, modalAnim + dt * 5.4)
                modalRuch := true
            }
            colLerp := 1.0 - Exp(-14.0 * dt)
            if (modAnimC1 != modC1) {
                n1 := MieszajKolor(modAnimC1, modC1, colLerp)
                modAnimC1 := (n1 = modAnimC1) ? modC1 : n1
                modalRuch := true
            }
            if (modAnimC2 != modC2) {
                n2 := MieszajKolor(modAnimC2, modC2, colLerp)
                modAnimC2 := (n2 = modAnimC2) ? modC2 : n2
                modalRuch := true
            }
            pDiff := modPrzezr - modAnimPrzezr
            if (Abs(pDiff) >= 0.05) {
                modAnimPrzezr += pDiff * (1.0 - Exp(-24.0 * dt))
                modalRuch := true
            } else if (modAnimPrzezr != modPrzezr) {
                modAnimPrzezr := modPrzezr + 0.0
            }
            if (modalHoverId != "" && !modalHoverAnim.Has(modalHoverId))
                modalHoverAnim[modalHoverId] := 0.0
            mHovLerp := 1.0 - Exp(-20.0 * dt)
            for mk, mCur in modalHoverAnim {
                mTgt := (modalHoverId = mk) ? 1.0 : 0.0
                if (mCur != mTgt) {
                    md := mTgt - mCur
                    modalHoverAnim[mk] := (Abs(md) < 0.004) ? mTgt : (mCur + md * mHovLerp)
                    modalRuch := true
                }
            }
            if (modalTryb = "ai") {
                if (aiCopyFlash > 0.0) {
                    aiCopyFlash := Max(0.0, aiCopyFlash - dt * 0.95)
                    modalRuch := true
                }
                if (aiGenFlash > 0.0) {
                    aiGenFlash := Max(0.0, aiGenFlash - dt * 1.45)
                    modalRuch := true
                }
                if aiApiWToku {
                    aiApiPhase := Mod(aiApiPhase + dt * 4.6, 6.28318530718)
                    modalRuch := true
                }
            }
        }
    }

    ; Płynna, bezmigotaniowa animacja sprawdzania i instalacji aktualizacji (orbita + pasek postępu + miękki fade)
    updRuch := false
    updTgtVis := (updAnimTryb = "check" || updAnimTryb = "found" || autoUpdateWToku) ? 1.0 : 0.0
    if (updVis != updTgtVis) {
        du := updTgtVis - updVis
        updVis := (Abs(du) < 0.005) ? updTgtVis : (updVis + du * (1.0 - Exp(-14.0 * dt)))
        updRuch := true
    }
    if (updAnimTryb != "" || autoUpdateWToku) {
        updRuch := true
        updAnimPhase := Mod(updAnimPhase + dt * 5.0, 6.28318530718)
        if (updAnimTryb = "check") {
            updAnimT := Min(1.0, updAnimT + dt / 0.72)
        } else if (updAnimTryb = "found") {
            updAnimT := Min(1.0, updAnimT + dt / 0.88)
        } else if (updAnimTryb = "done") {
            updAnimT := Min(1.0, updAnimT + dt / 1.15)
            if (updAnimT >= 1.0) {
                updAnimTryb := ""
                updAnimT := 0.0
            }
        }
    }

    ; 4. Sprężynowe przełączniki macOS (zero alokacji Map() co klatkę!)
    splRuch := splitterBrudny
    splitterBrudny := false
    aktSplNow := (przeciaganySplitter != "") ? przeciaganySplitter : hoveredSplitter
    if (aktSplNow != "")
        animSplId := aktSplNow
    splTgtA := (aktSplNow != "") ? ((przeciaganySplitter != "") ? 1.0 : 0.72) : 0.0
    if (animSplAlpha != splTgtA) {
        sd := splTgtA - animSplAlpha
        animSplAlpha := (Abs(sd) < 0.005) ? splTgtA : (animSplAlpha + sd * (1.0 - Exp(-18.0 * dt)))
        if (animSplAlpha <= 0.005 && aktSplNow = "")
            animSplId := ""
        splRuch := true
    }
    aktywnaAnim := (splRuch || modalRuch || statusKolRuch || updRuch || uiReveal < 1.0 || themeMix < 1.0 || clickPulse > 0.0 || volSnapPulse > 0.0 || statusAnim < 1.0 || verdictAnim < 1.0 || scanVis > 0.003 || scanColMix > 0.003 || scanDoneFlash > 0.0 || logEntryAnim < 1.0 || thumbAnim < 1.0 || skanStrony.wTrakcie)
    static kluczeTgl := ["Y", "R", "L", "glosnosc", "fullscreen", "zapamietaj", "spotify", "autostart", "chowajSkok", "hud", "fade", "dzwieki"]
    for k in kluczeTgl {
        switch k {
            case "Y":          target := aktywnyY ? 1.0 : 0.0
            case "R":          target := aktywnyR ? 1.0 : 0.0
            case "L":          target := aktywnyL ? 1.0 : 0.0
            case "glosnosc":   target := optGlosnosc20 ? 1.0 : 0.0
            case "fullscreen": target := optFullscreen ? 1.0 : 0.0
            case "zapamietaj": target := optZapamietajStan ? 1.0 : 0.0
            case "spotify":    target := optSpotify ? 1.0 : 0.0
            case "autostart":  target := optAutostart ? 1.0 : 0.0
            case "chowajSkok": target := optChowajPoSkoku ? 1.0 : 0.0
            case "hud":        target := optHud ? 1.0 : 0.0
            case "fade":       target := optAudioFade ? 1.0 : 0.0
            default:           target := optDzwiekiUI ? 1.0 : 0.0
        }
        pos := animTgl[k]
        vel := velTgl[k]
        if (pos != target || vel != 0.0) {
            KrokSprezyny(&pos, &vel, target, 340.0, 23.0, dt)
            animTgl[k] := pos
            velTgl[k] := vel
            aktywnaAnim := true
        }
    }

    ; 5. Jedwabiste wygładzanie hover (wykładnicze dt, pomija nieruchome elementy)
    hovLerp := 1.0 - Exp(-18.0 * dt)
    for k, cur in animHover {
        target := (hoveredId = k) ? 1.0 : 0.0
        if (cur != target) {
            diff := target - cur
            animHover[k] := (Abs(diff) < 0.003) ? target : (cur + diff * hovLerp)
            aktywnaAnim := true
        }
    }

    ; 5b. Płynne przełączanie aktywnych kafelków stron (8 konfigurowalnych slotów)
    preLerp := 1.0 - Exp(-14.0 * dt)
    Loop 8 {
        curP := animPreset[A_Index]
        tgtP := (A_Index = aktywnyPresetIdx) ? 1.0 : 0.0
        if (curP != tgtP) {
            dP := tgtP - curP
            animPreset[A_Index] := (Abs(dP) < 0.003) ? tgtP : (curP + dP * preLerp)
            aktywnaAnim := true
        }
    }

    ; 6. Płynny suwak głośności + płynny pasek zakresu R + inercyjny scroll konsoli + jedwabista poświata kursora
    vDiff := optGlosnoscPoziom - animVol
    if (Abs(vDiff) >= 0.04) {
        animVol += vDiff * (1.0 - Exp(-26.0 * dt))
        aktywnaAnim := true
    } else if (animVol != optGlosnoscPoziom) {
        animVol := optGlosnoscPoziom + 0.0
    }

    rMinDiff := optZakresMin - animZakresMin
    if (Abs(rMinDiff) >= 0.04) {
        animZakresMin += rMinDiff * (1.0 - Exp(-22.0 * dt))
        aktywnaAnim := true
    } else if (animZakresMin != optZakresMin) {
        animZakresMin := optZakresMin + 0.0
    }

    rMaxDiff := optZakresMax - animZakresMax
    if (Abs(rMaxDiff) >= 0.04) {
        animZakresMax += rMaxDiff * (1.0 - Exp(-22.0 * dt))
        aktywnaAnim := true
    } else if (animZakresMax != optZakresMax) {
        animZakresMax := optZakresMax + 0.0
    }

    sDiff := logScroll - animLogScroll
    if (Abs(sDiff) >= 0.008) {
        animLogScroll += sDiff * (1.0 - Exp(-22.0 * dt))
        aktywnaAnim := true
    } else if (animLogScroll != logScroll) {
        animLogScroll := logScroll + 0.0
    }

    myszWewnatrz := (mouseLX > 0 && mouseLY > 0 && mouseLX < uiW && mouseLY < uiH)
    if myszWewnatrz {
        if (smoothMouseX < -500.0) {
            smoothMouseX := mouseLX
            smoothMouseY := mouseLY
        } else {
            mLerp := 1.0 - Exp(-22.0 * dt)
            if (Abs(mouseLX - smoothMouseX) > 0.3 || Abs(mouseLY - smoothMouseY) > 0.3) {
                smoothMouseX += (mouseLX - smoothMouseX) * mLerp
                smoothMouseY += (mouseLY - smoothMouseY) * mLerp
                aktywnaAnim := true
            }
        }
        if (cursorGlowAlpha < 1.0) {
            cursorGlowAlpha := Min(1.0, cursorGlowAlpha + dt * 7.0)
            aktywnaAnim := true
        }
    } else if (cursorGlowAlpha > 0.0) {
        cursorGlowAlpha := Max(0.0, cursorGlowAlpha - dt * 5.5)
        aktywnaAnim := true
        if (cursorGlowAlpha <= 0.005) {
            cursorGlowAlpha := 0.0
            smoothMouseX := -999.0
            smoothMouseY := -999.0
        }
    }

    ; 7. Płynny ruch zorzy, fali i połysku (niezależny od FPS)
    wavePhase += dt * 1.95
    if (wavePhase > 628.3)
        wavePhase := 0.0

    auroraPhase += dt * 0.56
    if (auroraPhase > 628.3)
        auroraPhase := 0.0


    RenderUI()

    ; Silnik Ultra 60–144 FPS: 120–144 FPS przy interakcji, 60 FPS gdy aktywne, oszczędne 20 FPS w tle bez fokusu
    frameMs := (PobierzCzasSek() - teraz) * 1000.0
    if aktywnaAnim {
        UstawSzybkiTimer(true)
        docInterwal := (frameMs < 6.5) ? 7 : ((frameMs < 11.0) ? 11 : 16)
    } else if (!WinActive(okno.Hwnd) && !myszWewnatrz) {
        UstawSzybkiTimer(false)
        docInterwal := 50
    } else {
        UstawSzybkiTimer(true)
        docInterwal := (frameMs < 12.0) ? 16 : 20
    }
    if (docInterwal != ostatniInterwalAnim) {
        ostatniInterwalAnim := docInterwal
        SetTimer(AnimTick, docInterwal)
    }
}

; ============================================================
; OBSŁUGA IPC, MYSZY I MALOWANIA
; ============================================================
OnWM_WakeUp(wParam, lParam, msg, hwnd) {
    SetTimer(PokazOknoPlynnie, -10)
    return 1
}

OnWM_ReplaceSelf(wParam, lParam, msg, hwnd) {
    SetTimer(() => ExitApp(), -15)
    return 1
}

OnWM_EnterSizeMove(wParam, lParam, msg, hwnd) {
    global okno, oknoPrzeciagane
    if (hwnd != okno.Hwnd)
        return
    UstawAlfaOknaSzybko(okno.Hwnd, PobierzDoceloweAlfaOkna())
    oknoPrzeciagane := true
    SetTimer(AnimTick, 0)
}

OnWM_GetMinMaxInfo(wParam, lParam, msg, hwnd) {
    global okno, scale
    if (hwnd != okno.Hwnd)
        return
    NumPut("int", Round(780 * scale), lParam, 24)
    NumPut("int", Round(680 * scale), lParam, 28)
    hMon := DllCall("MonitorFromWindow", "ptr", hwnd, "uint", 2, "ptr")
    if hMon {
        mi := Buffer(40, 0)
        NumPut("uint", 40, mi, 0)
        if DllCall("GetMonitorInfoW", "ptr", hMon, "ptr", mi) {
            mL := NumGet(mi, 4, "int"),  mT := NumGet(mi, 8, "int")
            wL := NumGet(mi, 20, "int"), wT := NumGet(mi, 24, "int")
            wR := NumGet(mi, 28, "int"), wB := NumGet(mi, 32, "int")
            NumPut("int", wR - wL, lParam, 8)
            NumPut("int", wB - wT, lParam, 12)
            NumPut("int", wL - mL, lParam, 16)
            NumPut("int", wT - mT, lParam, 20)
        }
    }
    return 0
}

OnWM_KeyDown(wParam, lParam, msg, hwnd) {
    global okno, modalTryb, modalZamykanie, aiPoleWejscie, aiPoleWynik, aiPoleKlucz
    if (modalTryb = "" || modalZamykanie)
        return
    if (modalTryb = "aiKey") {
        czyWKlucz := (hwnd = okno.Hwnd || (aiPoleKlucz && hwnd = aiPoleKlucz.Hwnd))
        if czyWKlucz {
            if (wParam = 27) { ; Escape wraca do AI Studio
                OdtworzDzwiekUI("click")
                ZamknijModalKluczAI()
                return 0
            }
            if (wParam = 13) { ; Enter zapisuje klucz
                ZapiszModalKluczAI()
                return 0
            }
            if (wParam = 65 && GetKeyState("Control", "P") && !GetKeyState("Alt", "P") && aiPoleKlucz && hwnd = aiPoleKlucz.Hwnd) {
                DllCall("SendMessageW", "ptr", hwnd, "uint", 0x00B1, "uptr", 0, "ptr", -1)
                return 0
            }
        }
        return
    }
    if (modalTryb = "changelog") {
        if (wParam = 27) {
            OdtworzDzwiekUI("click")
            ZamknijModalOverlay(false)
            return 0
        }
        return
    }
    if (modalTryb = "ai") {
        czyWAI := (hwnd = okno.Hwnd || (aiPoleWejscie && hwnd = aiPoleWejscie.Hwnd) || (aiPoleWynik && hwnd = aiPoleWynik.Hwnd))
        if czyWAI {
            if (wParam = 27) { ; Escape zamyka AI Studio
                OdtworzDzwiekUI("click")
                ZamknijModalOverlay(false)
                return 0
            }
            if (wParam = 13) {
                if (GetKeyState("Control", "P") || (aiPoleWejscie && hwnd = aiPoleWejscie.Hwnd && !GetKeyState("Shift", "P"))) {
                    UruchomZapytanieAI(true, true)
                    return 0
                }
            }
            if (wParam = 65 && GetKeyState("Control", "P") && !GetKeyState("Alt", "P")) { ; Ctrl+A w polach Edit AI
                if ((aiPoleWejscie && hwnd = aiPoleWejscie.Hwnd) || (aiPoleWynik && hwnd = aiPoleWynik.Hwnd)) {
                    DllCall("SendMessageW", "ptr", hwnd, "uint", 0x00B1, "uptr", 0, "ptr", -1)
                    return 0
                }
            }
        }
        return
    }
    if (hwnd != okno.Hwnd)
        return
    if (wParam = 27) { ; Escape
        OdtworzDzwiekUI("click")
        ZamknijModalOverlay(true)
        return 0
    }
    if (wParam = 13 && modalTryb = "motyw") { ; Enter
        ZapiszModalMotyw()
        return 0
    }
}

OnWM_Char(wParam, lParam, msg, hwnd) {
    global modalTryb, modalZamykanie, aiPoleWejscie, aiPoleWynik, aiPoleKlucz
    if (modalTryb = "" || modalZamykanie)
        return
    if (modalTryb = "aiKey" && aiPoleKlucz && hwnd = aiPoleKlucz.Hwnd) {
        if (wParam = 13 || wParam = 27 || wParam = 1) ; Enter / Esc / Ctrl+A (brak systemowego dźwięku błędu)
            return 0
    } else if (modalTryb = "ai") {
        if (aiPoleWejscie && hwnd = aiPoleWejscie.Hwnd) {
            if (wParam = 27 || wParam = 1)
                return 0
            if (wParam = 13 && !GetKeyState("Shift", "P")) ; Zablokuj pusty enter po wysłaniu zapytania!
                return 0
        } else if (aiPoleWynik && hwnd = aiPoleWynik.Hwnd) {
            if (wParam = 27 || wParam = 1 || wParam = 13)
                return 0
        }
    }
}

ZastosujNowyRozmiarOkna(noweW, noweH, pelneOdswiezenie := true) {
    global okno, poleLink, aiPoleWejscie, aiPoleWynik, aiPoleKlucz, oknoOtwarte, oknoZminimalizowane, modalTryb
    global physW, physH

    if (noweW < 200 || noweH < 200)
        return

    if (noweW != physW || noweH != physH || pelneOdswiezenie) {
        ZmienRozmiarBuforow(noweW, noweH, false, true)
        DopasujKontrolkiEdit()
        if (oknoOtwarte && !oknoZminimalizowane) {
            RenderUI(false)
            if (modalTryb = "") {
                try DllCall("RedrawWindow", "ptr", poleLink.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
            } else if (modalTryb = "ai") {
                if aiPoleWejscie
                    try DllCall("RedrawWindow", "ptr", aiPoleWejscie.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
                if aiPoleWynik
                    try DllCall("RedrawWindow", "ptr", aiPoleWynik.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
            } else if (modalTryb = "aiKey") {
                if aiPoleKlucz
                    try DllCall("RedrawWindow", "ptr", aiPoleKlucz.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
            }
        }
    }
}

OnWM_ExitSizeMove(wParam, lParam, msg, hwnd) {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, oknoPrzeciagane
    global winBazX, winBazY, winMaPozycje, lastWinY, animLastTime, ostatniInterwalAnim
    if (hwnd != okno.Hwnd)
        return
    oknoPrzeciagane := false
    if !oknoZmaksymalizowane {
        try {
            WinGetPos(&wx, &wy, , , okno.Hwnd)
            if (wx > -10000 && wy > -10000 && wx < 32000 && wy < 32000) {
                winBazX := wx
                winBazY := wy
                winMaPozycje := true
                lastWinY := -99999
                ZaplanujZapisUstawien()
            }
        }
    }
    if (oknoOtwarte && !oknoZminimalizowane) {
        animLastTime := PobierzCzasSek()
        UstawSzybkiTimer(true)
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
        RenderUI()
    }
}

OnWM_Move(wParam, lParam, msg, hwnd) {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, oknoPrzeciagane, winAnimTryb
    global winBazX, winBazY, winMaPozycje, lastWinY
    if (hwnd != okno.Hwnd || oknoPrzeciagane || oknoZmaksymalizowane)
        return
    if (oknoOtwarte && !oknoZminimalizowane && winAnimTryb = "idle") {
        try {
            WinGetPos(&wx, &wy, , , okno.Hwnd)
            if (wx > -10000 && wy > -10000 && wx < 32000 && wy < 32000) {
                winBazX := wx
                winBazY := wy
                winMaPozycje := true
                lastWinY := -99999
            }
        }
    }
}

OnWM_Size(wParam, lParam, msg, hwnd) {
    global okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, winAnimTryb, winAnimT
    global winBazX, winBazY, winMaPozycje, lastWinY, animLastTime, scale, ostatniInterwalAnim
    if (hwnd != okno.Hwnd)
        return
    if (wParam = 1) {
        oknoZminimalizowane := true
        winAnimTryb := "idle"
        SetTimer(AnimTick, 0)
        UstawSzybkiTimer(false)
        return
    }

    noweW := (lParam & 0xFFFF)
    noweH := ((lParam >> 16) & 0xFFFF)
    byloMax := oknoZmaksymalizowane
    oknoZmaksymalizowane := (wParam = 2)
    if (oknoZmaksymalizowane != byloMax) {
        try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", okno.Hwnd, "int", 33, "int*", oknoZmaksymalizowane ? 1 : 2, "int", 4)
        ZaplanujZapisUstawien()
    }

    if (byloMax && !oknoZmaksymalizowane && (noweW < Round(780 * scale) || noweH < Round(680 * scale))) {
        ObliczWycentrowanyRozmiarOkna(&cx, &cy, &cw, &ch)
        winBazX := cx, winBazY := cy, winMaPozycje := true
        DllCall("SetWindowPos", "ptr", okno.Hwnd, "ptr", 0, "int", cx, "int", cy, "int", cw, "int", ch, "uint", 0x0014)
        return
    }
    if (noweW >= 200 && noweH >= 200)
        ZastosujNowyRozmiarOkna(noweW, noweH, true)

    if (oknoOtwarte && oknoZminimalizowane) {
        oknoZminimalizowane := false
        lastWinY := -99999
        if (winMaPozycje && !oknoZmaksymalizowane) {
            UstawAlfaOknaSzybko(okno.Hwnd, 0)
            PrzesunOknoSzybko(okno.Hwnd, winBazX, winBazY + Round(40 * scale))
            winAnimTryb := "restore"
            winAnimT := 0.0
        }
        animLastTime := PobierzCzasSek()
        UstawSzybkiTimer(true)
        RenderUI()
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
}

OnWM_EraseBkgnd(wParam, lParam, msg, hwnd) {
    global okno
    if (hwnd = okno.Hwnd)
        return 1
}

OnWM_Paint(wParam, lParam, msg, hwnd) {
    global okno, memDC, physW, physH, fnBitBlt
    static ps := Buffer(72, 0)
    if (hwnd = okno.Hwnd && memDC) {
        hdc := DllCall("BeginPaint", "ptr", hwnd, "ptr", ps, "ptr")
        if hdc {
            DllCall(fnBitBlt, "ptr", hdc, "int", 0, "int", 0, "int", physW, "int", physH,
                "ptr", memDC, "int", 0, "int", 0, "uint", 0x00CC0020)
            DllCall("EndPaint", "ptr", hwnd, "ptr", ps)
        }
        return 0
    }
}

ZnajdzSplitter(lx, ly) {
    global ui
    if !IsObject(ui)
        return ""
    for sp in ui.splitters {
        if (lx >= sp.x && lx <= sp.x + sp.w && ly >= sp.y && ly <= sp.y + sp.h)
            return sp.id
    }
    return ""
}

ResetujUkladKafelkow() {
    global splitCol, splitYR, splitV, physW, physH
    splitCol := 0.655
    splitYR := 0.50
    splitV := [0.265, 0.125, 0.220, 0.230, 0.160]
    ObliczUkladUI(physW, physH)
    DopasujKontrolkiEdit()
    RenderUI()
    ZaplanujZapisUstawien()
    OdtworzDzwiekUI("click")
    LogujZdarzenie("ACT", "Przywrócono domyślne rozmiary kafelków")
    PokazHUD("Zresetowano układ kafelków", 0xFF38BDF8)
}

ZastosujPrzeciaganieSplittera(lx, ly) {
    global przeciaganySplitter, splitterBrudny, splitCol, splitYR, splitV, ui, physW, physH, ostatniInterwalAnim
    if (!IsObject(ui) || przeciaganySplitter = "")
        return

    zmiana := false
    if (przeciaganySplitter = "splCol") {
        noweCol := Clamp((lx - ui.pad - ui.gap * 0.5) / Max(100.0, ui.innerW - ui.gap), 0.50, 0.74)
        if (Abs(noweCol - splitCol) > 0.0015) {
            splitCol := noweCol
            zmiana := true
        }
    } else if (przeciaganySplitter = "splYR") {
        noweYR := Clamp((lx - ui.leftX - ui.gap * 0.5) / Max(100.0, ui.leftW - ui.gap), 0.36, 0.64)
        if (Abs(noweYR - splitYR) > 0.0015) {
            splitYR := noweYR
            zmiana := true
        }
    } else if (SubStr(przeciaganySplitter, 1, 4) = "splH") {
        idx := Integer(SubStr(przeciaganySplitter, 5)) ; 1..4 (granica między wierszem idx a idx+1)
        graniceY := [ui.topMainY, ui.cLY, ui.cSiteY, ui.cSysY, ui.conY, ui.footY - 6]
        gMin := graniceY[idx]
        gMax := graniceY[idx + 2]
        minPix := [176, 72, 146, 148, 80]
        yLo := gMin + minPix[idx]
        yHi := gMax - ui.gapV - minPix[idx + 1]
        if (yHi > yLo + 0.5) {
            nowyY := Clamp(ly - ui.gapV * 0.5, yLo, yHi)
            paraW := splitV[idx] + splitV[idx + 1]
            if (paraW < 0.005)
                paraW := 0.005
            ulam := Clamp((nowyY - yLo) / (yHi - yLo), 0.0, 1.0)
            noweA := paraW * ulam
            noweB := paraW * (1.0 - ulam)
            if (Abs(noweA - splitV[idx]) > 0.0008) {
                splitV[idx] := noweA
                splitV[idx + 1] := noweB
                zmiana := true
            }
        }
    }

    if zmiana {
        ObliczUkladUI(physW, physH)
        DopasujKontrolkiEdit()
        splitterBrudny := true
        if (ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
    }
}

ZakonczPrzeciaganieSplittera() {
    global przeciaganySplitter
    if (przeciaganySplitter = "")
        return
    przeciaganySplitter := ""
    try DllCall("ReleaseCapture")
    ZaplanujZapisUstawien()
}

ZnajdzModalHitbox(mx, my) {
    global modalHitboxes
    for hb in modalHitboxes {
        if (mx >= hb.x && mx <= hb.x + hb.w && my >= hb.y && my <= hb.y + hb.h)
            return hb.id
    }
    return ""
}

OnWM_MouseMove(wParam, lParam, msg, hwnd) {
    global okno, uiScale, uiOffX, uiOffY, hoveredId, hoveredSplitter, myszSledzona, przeciaganieSuwaka, przeciaganyZakres, przeciaganySplitter, mouseLX, mouseLY
    global modalTryb, modalZamykanie, modalHoverId, przeciaganyModPrzezr, przeciaganyAiScroll, aiPoleWejscie, aiPoleWynik
    if (hwnd != okno.Hwnd)
        return

    if !myszSledzona {
        static tmeSize := (A_PtrSize = 8) ? 24 : 16
        static tme := Buffer(tmeSize, 0)
        NumPut("uint", tmeSize, tme, 0)
        NumPut("uint", 0x00000002, tme, 4)
        NumPut("ptr", okno.Hwnd, tme, 8)
        DllCall("TrackMouseEvent", "ptr", tme)
        myszSledzona := true
    }

    mx := (lParam & 0xFFFF)
    my := ((lParam >> 16) & 0xFFFF)
    if (mx >= 32768)
        mx -= 65536
    if (my >= 32768)
        my -= 65536

    lx := (mx - uiOffX) / uiScale
    ly := (my - uiOffY) / uiScale
    mouseLX := lx
    mouseLY := ly

    if (modalTryb != "" && !modalZamykanie) {
        hoveredId := ""
        hoveredSplitter := ""
        if przeciaganyModPrzezr {
            if !(wParam & 1) {
                ZakonczPrzeciaganieModPrzezr()
            } else {
                UstawModalPrzezrZSuwaka(lx)
            }
            modalHoverId := "mPrzezrSlider"
            return
        }
        if (modalTryb = "ai" && przeciaganyAiScroll != "") {
            if !(wParam & 1) {
                przeciaganyAiScroll := ""
                try DllCall("ReleaseCapture")
            } else {
                geo := ObliczGeometrieAI()
                if (przeciaganyAiScroll = "in" && aiPoleWejscie) {
                    PrzewinPoleAiDoPozycji(aiPoleWejscie.Hwnd, ly, geo.inEditY, geo.inEditH, PobierzWidoczneLinieEdit(aiPoleWejscie.Hwnd, 5))
                    modalHoverId := "aiScrIn"
                    return
                } else if (przeciaganyAiScroll = "out" && aiPoleWynik) {
                    PrzewinPoleAiDoPozycji(aiPoleWynik.Hwnd, ly, geo.outEditY, geo.outEditH, PobierzWidoczneLinieEdit(aiPoleWynik.Hwnd, 16))
                    modalHoverId := "aiScrOut"
                    return
                }
            }
        }
        modalHoverId := ZnajdzModalHitbox(lx, ly)
        return
    }
    modalHoverId := ""

    if (przeciaganySplitter != "") {
        if !(wParam & 1) {
            ZakonczPrzeciaganieSplittera()
        } else {
            ZastosujPrzeciaganieSplittera(lx, ly)
        }
        hoveredId := ""
        return
    }

    if (przeciaganyZakres != "") {
        if !(wParam & 1) {
            ZakonczPrzeciaganieZakresu()
        } else {
            UstawZakresZSuwaka(lx)
        }
        hoveredId := "rngSlider"
        return
    }

    if przeciaganieSuwaka {
        if !(wParam & 1) {
            ZakonczPrzeciaganieSuwaka()
        } else {
            UstawGlosnoscZSuwaka(lx)
        }
    }

    hoveredSplitter := ZnajdzSplitter(lx, ly)
    hoveredId := (hoveredSplitter != "") ? "" : ZnajdzHitbox(lx, ly)
}

OnWM_MouseLeave(wParam, lParam, msg, hwnd) {
    global okno, hoveredId, hoveredSplitter, modalHoverId, myszSledzona, mouseLX, mouseLY
    if (hwnd = okno.Hwnd) {
        hoveredId := ""
        hoveredSplitter := ""
        modalHoverId := ""
        myszSledzona := false
        mouseLX := -999.0
        mouseLY := -999.0
    }
}

OnWM_LButtonUp(wParam, lParam, msg, hwnd) {
    global okno, przeciaganieSuwaka, przeciaganyZakres, przeciaganySplitter, przeciaganyModPrzezr, przeciaganyAiScroll
    if (hwnd = okno.Hwnd) {
        if (przeciaganyAiScroll != "") {
            przeciaganyAiScroll := ""
            try DllCall("ReleaseCapture")
        }
        if przeciaganyModPrzezr
            ZakonczPrzeciaganieModPrzezr()
        if (przeciaganySplitter != "")
            ZakonczPrzeciaganieSplittera()
        if (przeciaganyZakres != "")
            ZakonczPrzeciaganieZakresu()
        if przeciaganieSuwaka
            ZakonczPrzeciaganieSuwaka()
    }
}

OnWM_CaptureChanged(wParam, lParam, msg, hwnd) {
    global okno, przeciaganieSuwaka, przeciaganyZakres, przeciaganySplitter, przeciaganyModPrzezr, przeciaganyAiScroll
    if (hwnd = okno.Hwnd) {
        przeciaganyAiScroll := ""
        if przeciaganyModPrzezr
            ZakonczPrzeciaganieModPrzezr()
        if (przeciaganySplitter != "")
            ZakonczPrzeciaganieSplittera()
        if (przeciaganyZakres != "")
            ZakonczPrzeciaganieZakresu()
        if przeciaganieSuwaka
            ZakonczPrzeciaganieSuwaka()
    }
}

OnWM_RButtonDown(wParam, lParam, msg, hwnd) {
    global okno, uiScale, uiOffX, uiOffY, modalTryb
    if (hwnd != okno.Hwnd || modalTryb != "")
        return
    rawX := (lParam & 0xFFFF)
    rawY := ((lParam >> 16) & 0xFFFF)
    if (rawX >= 32768)
        rawX -= 65536
    if (rawY >= 32768)
        rawY -= 65536
    mx := (rawX - uiOffX) / uiScale
    my := (rawY - uiOffY) / uiScale
    id := ZnajdzHitbox(mx, my)
    if (id = "btnMotyw" || id = "btnMotywEdit") {
        OtworzKreatorMotywu()
        return 0
    }
    if (id = "btnUpdateSrc" || id = "btnUpdateDir") {
        OtworzKonfiguracjeZrodlaAktualizacji()
        return 0
    }
}

OnWM_MouseWheel(wParam, lParam, msg, hwnd) {
    global okno, logLista, logScroll, mouseLX, mouseLY, ui, uiScale, uiOffY, modalTryb
    global aiPoleWejscie, aiPoleWynik
    if ((modalTryb = "ai" || modalTryb = "changelog") && aiPoleWejscie && aiPoleWynik) {
        czyAiWheel := (hwnd = okno.Hwnd || hwnd = aiPoleWejscie.Hwnd || hwnd = aiPoleWynik.Hwnd)
        if czyAiWheel {
            deltaA := (wParam >> 16) & 0xFFFF
            if (deltaA >= 32768)
                deltaA -= 65536
            krokA := (deltaA > 0) ? -3 : 3
            celCtrl := 0
            if (hwnd = aiPoleWejscie.Hwnd) {
                celCtrl := aiPoleWejscie.Hwnd
            } else if (hwnd = aiPoleWynik.Hwnd) {
                celCtrl := aiPoleWynik.Hwnd
            } else {
                geo := ObliczGeometrieAI()
                celCtrl := (mouseLY < geo.outCardY) ? aiPoleWejscie.Hwnd : aiPoleWynik.Hwnd
            }
            if celCtrl {
                DllCall("SendMessageW", "ptr", celCtrl, "uint", 0x00B6, "uptr", 0, "ptr", krokA)
                RenderUI()
            }
            return 0
        }
    }
    if (hwnd != okno.Hwnd || !IsObject(ui) || modalTryb != "")
        return
    if !(mouseLX >= ui.conX && mouseLX <= ui.conX + ui.conW && mouseLY >= ui.conY && mouseLY <= ui.conY + ui.conH)
        return 0
    delta := (wParam >> 16) & 0xFFFF
    if (delta >= 32768)
        delta -= 65536
    maxScroll := Max(0, logLista.Length - ui.conVisLines)
    if (delta > 0)
        logScroll := Min(maxScroll, logScroll + 1)
    else if (delta < 0)
        logScroll := Max(0, logScroll - 1)
    return 0
}

OnWM_SetCursor(wParam, lParam, msg, hwnd) {
    global okno, hoveredId, hoveredSplitter, przeciaganySplitter, modalTryb, modalHoverId
    if (wParam != okno.Hwnd || (lParam & 0xFFFF) != 1)
        return
    if (modalTryb != "") {
        if (modalHoverId != "") {
            static hHandMod := DllCall("LoadCursor", "ptr", 0, "ptr", 32649, "ptr")
            DllCall("SetCursor", "ptr", hHandMod)
            return 1
        }
        return
    }
    aktSpl := (przeciaganySplitter != "") ? przeciaganySplitter : hoveredSplitter
    if (aktSpl != "") {
        static hSizeWE := DllCall("LoadCursor", "ptr", 0, "ptr", 32644, "ptr")
        static hSizeNS := DllCall("LoadCursor", "ptr", 0, "ptr", 32645, "ptr")
        DllCall("SetCursor", "ptr", (aktSpl = "splCol" || aktSpl = "splYR") ? hSizeWE : hSizeNS)
        return 1
    }
    if (hoveredId != "") {
        static hHand := DllCall("LoadCursor", "ptr", 0, "ptr", 32649, "ptr")
        DllCall("SetCursor", "ptr", hHand)
        return 1
    }
}

ObsluzKlikModala(mx, my) {
    global okno, modalTryb, modalZamykanie, modalCardRect, modalSwatches, modalDuety
    global optMotyw, customAccent1, customAccent2, customStyl, customPrzezr, modC1, modC2, modStyl, modPrzezr, przeciaganyModPrzezr
    global clickX, clickY, clickPulse

    if (modalZamykanie)
        return 0

    mId := ZnajdzModalHitbox(mx, my)
    if (mId != "") {
        clickX := mx
        clickY := my
        clickPulse := 1.0
    } else {
        if (mx < modalCardRect.x || mx > modalCardRect.x + modalCardRect.w || my < modalCardRect.y || my > modalCardRect.y + modalCardRect.h) {
            OdtworzDzwiekUI("click")
            if (modalTryb = "aiKey")
                ZamknijModalKluczAI()
            else
                ZamknijModalOverlay(true)
        }
        return 0
    }

    if (modalTryb = "motyw") {
        if (mId = "mBtnClose" || mId = "mCancel") {
            OdtworzDzwiekUI("click")
            ZamknijModalOverlay(true)
        } else if (mId = "mSave") {
            ZapiszModalMotyw()
        } else if (mId = "mRand") {
            duet := LosujHarmonijnyDuet()
            modC1 := duet.c1
            modC2 := duet.c2
            customAccent1 := modC1
            customAccent2 := modC2
            customStyl := modStyl
            optMotyw := "custom"
            ZastosujMotyw(true)
            OdtworzDzwiekUI("theme")
        } else if (mId = "mSwap") {
            tmp := modC1
            modC1 := modC2
            modC2 := tmp
            customAccent1 := modC1
            customAccent2 := modC2
            customStyl := modStyl
            optMotyw := "custom"
            ZastosujMotyw(true)
            OdtworzDzwiekUI("preset")
        } else if (mId = "mHexCopy") {
            try {
                A_Clipboard := "#" ArgbNaHex6(modC1) ", #" ArgbNaHex6(modC2)
                OdtworzDzwiekUI("click")
                PokazHUD("Skopiowano HEX motywu do schowka", modC1)
            } catch {
                OdtworzDzwiekUI("warn")
                PokazHUD("Schowek jest chwilowo zajęty", 0xFFFBBF24)
            }
        } else if (mId = "mHexPaste") {
            txt := ""
            try txt := Trim(A_Clipboard)
            znal := []
            pos := 1
            while RegExMatch(txt, "i)(?<![0-9A-F])#?([0-9A-F]{6})\b", &mh, pos) {
                znal.Push(0xFF000000 | Integer("0x" mh[1]))
                pos := mh.Pos + mh.Len
                if (znal.Length >= 2)
                    break
            }
            if (znal.Length >= 1) {
                modC1 := znal[1]
                if (znal.Length >= 2)
                    modC2 := znal[2]
                customAccent1 := modC1
                customAccent2 := modC2
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("theme")
                PokazHUD("Wklejono kolory HEX ze schowka", modC1)
            } else {
                OdtworzDzwiekUI("warn")
                PokazHUD("Schowek nie zawiera kodu koloru #RRGGBB", modC2)
            }
        } else if (mId = "mPrzezrSlider") {
            przeciaganyModPrzezr := true
            DllCall("SetCapture", "ptr", okno.Hwnd)
            UstawModalPrzezrZSuwaka(mx)
        } else if (mId = "mPrzezrDec" || mId = "mPrzezrInc") {
            stP := modPrzezr
            modPrzezr := Clamp(modPrzezr + (mId = "mPrzezrInc" ? 5 : -5), 0, 55)
            customPrzezr := modPrzezr
            customAccent1 := modC1
            customAccent2 := modC2
            customStyl := modStyl
            optMotyw := "custom"
            ZastosujMotyw(false)
            OdtworzDzwiekUI(modPrzezr != stP ? (mId = "mPrzezrInc" ? "stepUp" : "stepDown") : "click")
        } else if (mId = "mReset") {
            modC1 := 0xFFEC4899
            modC2 := 0xFF22D3EE
            modStyl := 2
            modPrzezr := 0
            customAccent1 := modC1
            customAccent2 := modC2
            customStyl := modStyl
            customPrzezr := 0
            optMotyw := "custom"
            ZastosujMotyw(true)
            OdtworzDzwiekUI("preset")
        } else if (SubStr(mId, 1, 5) = "mStyl") {
            stVal := Clamp(Integer(SubStr(mId, 6)), 1, 3)
            if (stVal != modStyl) {
                modStyl := stVal
                customStyl := modStyl
                customAccent1 := modC1
                customAccent2 := modC2
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("click")
            }
        } else if (mId = "mPickC1") {
            nowy := WybierzKolorWindows(modC1, okno.Hwnd)
            if nowy {
                modC1 := nowy
                customAccent1 := modC1
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("preset")
            }
        } else if (mId = "mPickC2") {
            nowy := WybierzKolorWindows(modC2, okno.Hwnd)
            if nowy {
                modC2 := nowy
                customAccent2 := modC2
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("preset")
            }
        } else if (SubStr(mId, 1, 5) = "mDuet") {
            idx := Integer(SubStr(mId, 6))
            if (idx >= 1 && idx <= modalDuety.Length) {
                modC1 := modalDuety[idx].c1
                modC2 := modalDuety[idx].c2
                customAccent1 := modC1
                customAccent2 := modC2
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("preset")
            }
        } else if (SubStr(mId, 1, 4) = "mC1_") {
            idx := Integer(SubStr(mId, 5))
            if (idx >= 1 && idx <= modalSwatches.Length) {
                modC1 := modalSwatches[idx]
                customAccent1 := modC1
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("click")
            }
        } else if (SubStr(mId, 1, 4) = "mC2_") {
            idx := Integer(SubStr(mId, 5))
            if (idx >= 1 && idx <= modalSwatches.Length) {
                modC2 := modalSwatches[idx]
                customAccent2 := modC2
                customStyl := modStyl
                optMotyw := "custom"
                ZastosujMotyw(true)
                OdtworzDzwiekUI("click")
            }
        }
    } else if (modalTryb = "ai") {
        ObsluzKlikModalaAI(mId, mx, my)
    } else if (modalTryb = "aiKey") {
        ObsluzKlikModalaKluczAI(mId)
    } else if (modalTryb = "changelog") {
        if (mId = "chgClose") {
            OdtworzDzwiekUI("click")
            ZamknijModalOverlay(false)
        } else if (mId = "chgGitHub") {
            OdtworzDzwiekUI("click")
            OtworzWydaniaGitHub()
        }
    }
    return 0
}

OnWM_LButtonDown(wParam, lParam, msg, hwnd) {
    global okno, oknoOtwarte, oknoZminimalizowane, winAnimTryb, ostatniInterwalAnim, uiScale, uiOffX, uiOffY
    global przeciaganieSuwaka, przeciaganySplitter, nagrywanieSkrotu, optCelStrona, aktywnyPresetIdx
    global clickX, clickY, clickPulse, volPrzedSuwakiem, volSnapLocked, optGlosnoscPoziom, modalTryb
    if (hwnd != okno.Hwnd)
        return

    rawX := (lParam & 0xFFFF)
    rawY := ((lParam >> 16) & 0xFFFF)
    if (rawX >= 32768)
        rawX -= 65536
    if (rawY >= 32768)
        rawY -= 65536

    mx := (rawX - uiOffX) / uiScale
    my := (rawY - uiOffY) / uiScale

    if (modalTryb != "")
        return ObsluzKlikModala(mx, my)

    ; Najpierw sprawdź interaktywne granice między kafelkami (2x klik resetuje układ!)
    splId := ZnajdzSplitter(mx, my)
    if (splId != "") {
        if (msg = 0x0203) {
            ResetujUkladKafelkow()
            return 0
        }
        przeciaganySplitter := splId
        DllCall("SetCapture", "ptr", okno.Hwnd)
        return 0
    }

    id := ZnajdzHitbox(mx, my)

    if (nagrywanieSkrotu != "" && id != "keyY" && id != "keyR" && id != "keyL")
        AnulujNagrywanieSkrotu()

    if (id != "") {
        clickX := mx
        clickY := my
        clickPulse := 1.0
    }

    switch id {
        case "btnMotyw":                 PrzelaczMotyw()
        case "btnMotywEdit":             OtworzKreatorMotywu()
        case "navY", "cardY":            PrzelaczSkrypt("Y")
        case "navR", "cardR":            PrzelaczSkrypt("R")
        case "navL", "cardL":            PrzelaczSkrypt("L")
        case "keyY":                     RozpocznijNagrywanieSkrotu("Y")
        case "keyR":                     RozpocznijNagrywanieSkrotu("R")
        case "keyL":                     RozpocznijNagrywanieSkrotu("L")
        case "navAuto", "optAutostart":  PrzelaczOpcje("autostart")
        case "btnVersion":               OtworzOknoChangelog()
        case "btnMin":                   MinimalizujNaPasek()
        case "btnMax":                   PrzelaczMaksymalizacjeOkna()
        case "btnCloseBg":               SchowajDoTla(false)
        case "btnKill":                  ZabijProcesNatychmiast(false)
        case "btnUpdateSrc":             PrzelaczZrodloAktualizacji()
        case "btnUpdateDir":             OtworzKonfiguracjeZrodlaAktualizacji()
        case "btnUpdate":                SprawdzAktualizacje(true)
        case "btnTrybBazy":              PrzelaczTrybBazy()
        case "btnPaste":                 DodajZeSchowka(false)
        case "btnDel":                   UsunAktywnyFilm()
        case "btnClear":                 WyczyscPoleLinku()
        case "btnPrev":                  PrzelaczFilm(-1)
        case "btnNext":                  PrzelaczFilm(1)
        case "rngMinDec":                ZmienZakres("minDec")
        case "rngMinInc":                ZmienZakres("minInc")
        case "rngMaxDec":                ZmienZakres("maxDec")
        case "rngMaxInc":                ZmienZakres("maxInc")
        case "introDec":                 ZmienIntroOutro("introDec")
        case "introInc":                 ZmienIntroOutro("introInc")
        case "outroDec":                 ZmienIntroOutro("outroDec")
        case "outroInc":                 ZmienIntroOutro("outroInc")
        case "rngSlider":                RozpocznijPrzeciaganieZakresu(mx)
        case "btnBrowser":               PrzelaczPrzegladarke()
        case "btnSiteMode":              PrzelaczTrybAkcjiStrony()
        case "sitePre1":                 WybierzPresetSlot(1)
        case "sitePre2":                 WybierzPresetSlot(2)
        case "sitePre3":                 WybierzPresetSlot(3)
        case "sitePre4":                 WybierzPresetSlot(4)
        case "sitePre5":                 WybierzPresetSlot(5)
        case "sitePre6":                 WybierzPresetSlot(6)
        case "sitePre7":                 WybierzPresetSlot(7)
        case "sitePre8":                 WybierzPresetSlot(8)
        case "btnSiteScan":
            OdtworzDzwiekUI("click")
            SkanujWlasciwosciStronyAsync(optCelStrona)
        case "optGlosnosc":              PrzelaczOpcje("glosnosc")
        case "volSlider":
            volPrzedSuwakiem := optGlosnoscPoziom
            volSnapLocked := 0
            przeciaganieSuwaka := true
            DllCall("SetCapture", "ptr", okno.Hwnd)
            UstawGlosnoscZSuwaka(mx)
        case "optFullscreen":            PrzelaczOpcje("fullscreen")
        case "optZapamietaj":            PrzelaczOpcje("zapamietaj")
        case "btnAudioMode":             PrzelaczTrybAudio()
        case "optSpotify":               PrzelaczOpcje("spotify")
        case "optChowajSkok":            PrzelaczOpcje("chowajSkok")
        case "optHud":                   PrzelaczOpcje("hud")
        case "optFade":                  PrzelaczOpcje("fade")
        case "optDzwieki":               PrzelaczOpcje("dzwieki")
        case "btnLogAi":                 OtworzOknoAI()
        case "btnLogCopy":               KopiujKonsole()
        case "btnLogClear":              WyczyscKonsole()
        default:
            if (msg = 0x0203 && my <= 56) {
                PrzelaczMaksymalizacjeOkna()
                return 0
            }
            PostMessage(0xA1, 2, 0, , okno.Hwnd)
            return
    }
    if (oknoOtwarte && !oknoZminimalizowane && winAnimTryb = "idle") {
        if (ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
    }
    return 0
}

ZnajdzHitbox(mx, my) {
    global hitboxes
    for hb in hitboxes {
        if (mx >= hb.x && mx <= hb.x + hb.w && my >= hb.y && my <= hb.y + hb.h)
            return hb.id
    }
    return ""
}

; ============================================================
; RENDEROWANIE GDI+ (CZYSTY, FUNKCJONALNY BENTO UI)
; ============================================================
UtworzSpritePoswiaty(rozmiar, centerARGB) {
    pBmp := 0
    if (DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", rozmiar, "int", rozmiar, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &pBmp) != 0 || !pBmp)
        return 0
    pImgG := 0
    if (DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", pBmp, "ptr*", &pImgG) = 0 && pImgG) {
        DllCall("gdiplus\GdipGraphicsClear", "ptr", pImgG, "uint", 0x00000000)
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", pImgG, "int", 4)
        RysujPoswiateRadialna(pImgG, 4, 4, rozmiar - 8, rozmiar - 8, centerARGB, 0x00000000)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", pImgG)
    }
    return pBmp
}

InicjalizujGrafike() {
    global gdipToken, gdipLoaded, memDC, memBM, memOldBM, pG
    global bgDC, bgBM, bgOldBM, pBgG
    global pSharedBrush, pSharedPen, pSharedPath
    global fnFillPath, fnDrawPath, fnResetPath, fnAddPathArc, fnClosePathFigure
    global fnSetSolidFillColor, fnSetPenColor, fnSetPenWidth, fnDrawString
    global fnFillEllipse, fnDrawEllipse, fnDrawImageRect, fnDrawLine, fnDrawBezier
    global fnGraphicsClear, fnCreateLineBrush, fnDeleteBrush, fnSetClipPath, fnResetClip
    global fnResetWorldTransform, fnScaleWorldTransform
    global fnBitBlt, fnAlphaBlend, fnFillRect, fnGetDC, fnReleaseDC
    global physW, physH, scale, czcionki, formaty
    global pCardRightPath, pThumbPath, pConsoleClipPath, hGdipLib, hMsimgLib

    hGdip := DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    hGdi32 := DllCall("GetModuleHandle", "str", "gdi32", "ptr")
    hMsimg := DllCall("LoadLibrary", "str", "msimg32", "ptr")
    hGdipLib := hGdip
    hMsimgLib := hMsimg
    hUser32 := DllCall("GetModuleHandle", "str", "user32", "ptr")

    fnFillPath          := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipFillPath", "ptr")
    fnDrawPath          := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawPath", "ptr")
    fnResetPath         := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipResetPath", "ptr")
    fnAddPathArc        := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipAddPathArc", "ptr")
    fnClosePathFigure   := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipClosePathFigure", "ptr")
    fnSetSolidFillColor := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipSetSolidFillColor", "ptr")
    fnSetPenColor       := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipSetPenColor", "ptr")
    fnSetPenWidth       := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipSetPenWidth", "ptr")
    fnDrawString        := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawString", "ptr")
    fnFillEllipse       := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipFillEllipse", "ptr")
    fnDrawEllipse       := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawEllipse", "ptr")
    fnDrawImageRect     := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawImageRect", "ptr")
    fnDrawLine          := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawLine", "ptr")
    fnDrawBezier        := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDrawBezier", "ptr")
    fnGraphicsClear     := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipGraphicsClear", "ptr")
    fnCreateLineBrush   := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipCreateLineBrush", "ptr")
    fnDeleteBrush       := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipDeleteBrush", "ptr")
    fnSetClipPath             := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipSetClipPath", "ptr")
    fnResetClip               := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipResetClip", "ptr")
    fnResetWorldTransform     := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipResetWorldTransform", "ptr")
    fnScaleWorldTransform     := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipScaleWorldTransform", "ptr")
    fnBitBlt            := DllCall("GetProcAddress", "ptr", hGdi32, "astr", "BitBlt", "ptr")
    fnAlphaBlend        := hMsimg ? DllCall("GetProcAddress", "ptr", hMsimg, "astr", "AlphaBlend", "ptr") : 0
    fnFillRect          := DllCall("GetProcAddress", "ptr", hGdip, "astr", "GdipFillRectangle", "ptr")
    fnGetDC             := DllCall("GetProcAddress", "ptr", hUser32, "astr", "GetDC", "ptr")
    fnReleaseDC         := DllCall("GetProcAddress", "ptr", hUser32, "astr", "ReleaseDC", "ptr")
    si := Buffer(24, 0)
    NumPut("uint", 1, si, 0)
    DllCall("gdiplus\GdiplusStartup", "ptr*", &gdipToken, "ptr", si, "ptr", 0)
    gdipLoaded := (gdipToken != 0)

    ZmienRozmiarBuforow(physW, physH, true)

    ; Segoe UI + Segoe UI Semibold zapewniają 100% ostrych polskich znaków (ą ć ę ł ń ó ś ź ż) w GDI+ na Win 10 i Win 11
    pFam := 0
    st := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &pFam)
    if (st != 0 || !pFam)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Arial", "ptr", 0, "ptr*", &pFam)

    pTextFam := pFam

    pSemiFam := 0
    stS := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI Semibold", "ptr", 0, "ptr*", &pSemiFam)
    if (stS != 0 || !pSemiFam)
        pSemiFam := pFam

    czcionki["family"]   := pFam
    czcionki["semiFam"]  := (pSemiFam != pFam) ? pSemiFam : 0
    czcionki["brand"]    := UtworzCzcionke(pFam, 16.8, 1)
    czcionki["cardH"]    := UtworzCzcionke(pFam, 14.4, 1)
    czcionki["cardP"]    := UtworzCzcionke(pTextFam, 10.2, 0)
    czcionki["pill"]     := UtworzCzcionke(pSemiFam, 9.9, 0)
    czcionki["pillNorm"] := UtworzCzcionke(pTextFam, 9.9, 0)
    czcionki["opt"]      := UtworzCzcionke(pSemiFam, 10.6, 0)
    czcionki["meta"]     := UtworzCzcionke(pSemiFam, 10.5, 0)
    czcionki["tiny"]     := UtworzCzcionke(pSemiFam, 9.2, 0)

    pMonoFam := 0
    stM := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Cascadia Mono", "ptr", 0, "ptr*", &pMonoFam)
    if (stM != 0 || !pMonoFam)
        stM := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Consolas", "ptr", 0, "ptr*", &pMonoFam)
    if (stM != 0 || !pMonoFam)
        stM := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Courier New", "ptr", 0, "ptr*", &pMonoFam)
    if (stM != 0 || !pMonoFam)
        pMonoFam := pFam
    czcionki["monoFam"]  := (pMonoFam != pFam) ? pMonoFam : 0
    czcionki["mono"]     := UtworzCzcionke(pMonoFam, 9.0, 0)
    czcionki["monoBold"] := UtworzCzcionke(pMonoFam, 8.7, 1)

    formaty["left"]   := UtworzFormat(0, 0, false)
    formaty["leftM"]  := UtworzFormat(0, 1, true)
    formaty["center"] := UtworzFormat(1, 1, true)
    formaty["rightM"] := UtworzFormat(2, 1, true)

    ObliczUkladUI(physW, physH)

    ; Zero-allocation persistent GDI+ pool (oszczędza ~350 alokacji na klatkę!)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &pSharedBrush)
    DllCall("gdiplus\GdipCreatePen1", "uint", 0xFFFFFFFF, "float", 1.0, "int", 2, "ptr*", &pSharedPen)
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &pSharedPath)

}

ObliczUkladUI(cw, ch) {
    global ui, uiScale, uiOffX, uiOffY, uiW, uiH, scale, hitboxes
    global splitCol, splitYR, splitV
    global pCardRightPath, pThumbPath, pConsoleClipPath, gdipLoaded

    minLW := 910.0
    minLH := 844.0
    if (cw < minLW * scale || ch < minLH * scale) {
        uiScale := Min(cw / minLW, ch / minLH)
    } else {
        extraZoom := Clamp(Min(cw / (1460.0 * scale), ch / (920.0 * scale)), 1.0, 1.12)
        uiScale := scale * extraZoom
    }

    uiOffX := 0.0
    uiOffY := 0.0
    uiW := cw / uiScale
    uiH := ch / uiScale

    pad := Clamp(Round(uiW * 0.021), 18, 28)
    gap := Clamp(Round(uiW * 0.013), 12, 18)
    innerW := uiW - pad * 2

    ; 1. Górny pasek (Logo | Wersja | Motyw + Kreator | Wyśrodkowana nawigacja | Przyciski okna)
    brandX := pad
    verX := pad + 82
    motywX := pad + 134
    motywW := Clamp(Round(84 + (uiW - 920) * 0.035), 84, 108)
    motywEditX := motywX + motywW + 5
    motywEditW := 26

    btnW := Clamp(Round(65 + (uiW - 920) * 0.025), 65, 84)
    killW := Clamp(Round(60 + (uiW - 920) * 0.018), 60, 74)
    bGap := 5
    killX := uiW - pad - killW
    closeX := killX - bGap - btnW
    maxX := closeX - bGap - btnW
    minX := maxX - bGap - btnW

    navAvail := Max(304, (minX - 8) - (motywEditX + motywEditW + 8))
    navW := Min(navAvail, Clamp(Round(344 + (uiW - 920) * 0.22), 304, 470))
    navX := Round((motywEditX + motywEditW + minX - navW) * 0.5)
    navGap := 5
    navInW := navW - 12
    navAutoW := Round(navInW * 0.275)
    navItemW := Floor((navInW - navAutoW - navGap * 3) / 3)
    navYX := navX + 6
    navRX := navYX + navItemW + navGap
    navLX := navRX + navItemW + navGap
    navAutoX := navLX + navItemW + navGap
    navAutoW := (navX + navW - 6) - navAutoX

    ; 2. Pasek statusu
    stX := pad, stY := 58, stW := innerW, stH := 28
    updW := Clamp(Round(164 + (uiW - 920) * 0.04), 160, 192)
    updX := stX + stW - 6 - updW
    updDirX := updX - 5 - 28
    updSrcW := 70
    updSrcX := updDirX - 5 - updSrcW
    stTxtX := stX + 30
    stTxtW := Max(120, updSrcX - stTxtX - 10)

    ; 3. Pionowy rozkład z wagami splitV (zmniejszasz jeden kafelek -> sąsiedni rośnie!)
    footY := uiH - 22
    topMainY := 98
    availV := footY - 6 - topMainY
    gapV := (availV >= 715) ? 11 : 9
    usableV := Max(672, availV - gapV * 4)

    minRowH := [176, 72, 146, 148, 80]
    minSum := 176 + 72 + 146 + 148 + 80
    extraV := Max(0.0, usableV - minSum)
    wSum := splitV[1] + splitV[2] + splitV[3] + splitV[4] + splitV[5]
    if (wSum <= 0.01)
        wSum := 1.0

    cYRH := Round(minRowH[1] + extraV * (splitV[1] / wSum))
    cLH := Round(minRowH[2] + extraV * (splitV[2] / wSum))
    cSiteH := Round(minRowH[3] + extraV * (splitV[3] / wSum))
    cSysH := Round(minRowH[4] + extraV * (splitV[4] / wSum))

    cLY := topMainY + cYRH + gapV
    cSiteY := cLY + cLH + gapV
    cSysY := cSiteY + cSiteH + gapV
    conY := cSysY + cSysH + gapV
    conH := Max(92, Round(footY - 6 - conY))
    mainH := (cSysY + cSysH) - topMainY
    conVisLines := Max(3, Floor((conH - 40) / 18))

    ; 4. Poziomy podział kolumn (kontrolowany przez splitCol)
    leftW := Clamp(Round((innerW - gap) * splitCol), 460, innerW - gap - 220)
    rightW := innerW - gap - leftW
    leftX := pad
    rightX := pad + leftW + gap

    ; Karta Y i Karta R (kontrolowane przez splitYR)
    cardYW := Clamp(Round((leftW - gap) * splitYR), 185, leftW - gap - 225)
    cardRX := leftX + cardYW + gap
    cardRW := leftW - cardYW - gap
    keyYW := Clamp(Round(cardYW * 0.50), 112, 186)
    keyRW := Clamp(Round(cardRW * 0.48), 116, 186)
    tglYX := leftX + cardYW - 64
    tglRX := cardRX + cardRW - 64

    ; 2 rzędy sterowania na Karcie R (% oraz Pomiń Intro/Outro) + interaktywny suwak (adaptacyjny odstęp przy zmniejszaniu karty)
    rCompact := (cYRH < 172)
    rngBarY := topMainY + cYRH - (rCompact ? 14 : 17)
    introRowY := rngBarY - (rCompact ? 28 : 34)
    rngRowY := introRowY - (rCompact ? 24 : 26)
    rngGroupW := 174
    rngStartX := cardRX + 16 + Max(44, Round((cardRW - 32 - rngGroupW) * 0.5 + 16))
    if (rngStartX + rngGroupW > cardRX + cardRW - 16)
        rngStartX := cardRX + cardRW - 16 - rngGroupW

    ; Karta L
    tglLX := leftX + leftW - 64

    ; Karta 4: Strona i przeglądarka — IDEALNA SYMETRIA (3 identyczne odstępy pionowe + pełnoszerokościowy pasek werdyktu)
    sInX := leftX + 16
    sInW := leftW - 32
    sGap := 7
    sPadV := (cSiteH < 152) ? 9 : 12
    sTopY := cSiteY + sPadV
    sRemW := Max(210, sInW - 186)
    sModeW := Clamp(Round(sRemW * 0.49), 112, 216)
    sBrW := Clamp(Round(sRemW * 0.49), 112, 216)
    sModeX := leftX + leftW - 16 - sModeW
    sBrX := sModeX - 6 - sBrW

    sGapV := Max(4.0, (cSiteH - (sPadV * 2 + 106.0)) / 3.0)
    sRow1Y := Round(sTopY + 24 + sGapV)
    sRow2Y := Round(sRow1Y + 26 + sGapV)
    sRow3Y := Round(cSiteY + cSiteH - sPadV - 30)

    scanW := 42
    scanX := sInX + sInW - scanW
    r1Avail := sInW - scanW - sGap * 4
    p1W := Floor(r1Avail / 4)
    p1X1 := sInX
    p1X2 := p1X1 + p1W + sGap
    p1X3 := p1X2 + p1W + sGap
    p1X4 := p1X3 + p1W + sGap
    p1W4 := (scanX - sGap) - p1X4

    r2Avail := sInW - sGap * 3
    p2W := Floor(r2Avail / 4)
    p2X1 := sInX
    p2X2 := p2X1 + p2W + sGap
    p2X3 := p2X2 + p2W + sGap
    p2X4 := p2X3 + p2W + sGap
    p2W4 := (sInX + sInW) - p2X4

    verdX := sInX
    verdW := sInW

    ; Karta 5: System i Audio (Głośność + 3 rzędy przełączników = 9 opcji)
    sysInX := leftX + 16
    sysInW := leftW - 32
    sysPadV := (cSysH < 154) ? 9 : 12
    sysGapV := Max(4.0, (cSysH - (sysPadV * 2 + 114.0)) / 3.0)
    volRowY := cSysY + sysPadV
    optRow1Y := Round(volRowY + 30 + sysGapV)
    optRow2Y := Round(optRow1Y + 28 + sysGapV)
    optRow3Y := Round(cSysY + cSysH - sysPadV - 28)
    volTrackX := sysInX + 186
    volTrackW := Max(120, sysInW - 200)

    r1Gap := 7
    r1Usable := sysInW - r1Gap * 2
    optFsW := Floor(r1Usable * 0.29)
    optZapW := Floor(r1Usable * 0.32)
    optFsX := sysInX
    optZapX := optFsX + optFsW + r1Gap
    optSpX := optZapX + optZapW + r1Gap
    optSpW := (sysInX + sysInW) - optSpX
    audModeW := Clamp(Round(optSpW * 0.31), 54, 72)
    audModeX := optSpX + optSpW - audModeW - 4

    optThirdW := Floor((sysInW - 16) / 3)
    optAuX := sysInX
    optStX := optAuX + optThirdW + 8
    optHdX := optStX + optThirdW + 8
    optHdW := (sysInX + sysInW) - optHdX

    optHalfW := Floor((sysInW - 8) / 2)
    optFadeX := sysInX
    optDzwX := optFadeX + optHalfW + 8
    optDzwW := (sysInX + sysInW) - optDzwX

    ; Prawa kolumna: Baza filmów YT
    rInX := rightX + 16
    rInW := rightW - 32
    trybW := 98
    trybX := rInX + rInW - trybW
    linkClrX := rInX + rInW - 30
    delW := Clamp(Round(rInW * 0.28), 72, 108)
    delX := rInX + rInW - delW
    pasteW := delX - rInX - 6
    prevX := rInX
    nextX := rInX + rInW - 36

    ; Miniaturka w idealnych proporcjach 16:9
    thY := topMainY + 162
    maxThH := Max(104, mainH - 162 - 132)
    thW := rInW
    thH := Round(thW * 9.0 / 16.0)
    if (thH > maxThH) {
        thH := maxThH
        thW := Round(thH * 16.0 / 9.0)
    }
    thX := rInX + Round((rInW - thW) * 0.5)
    metaY := thY + thH + 10
    waveY := topMainY + mainH - 84

    ; Konsola zdarzeń
    conX := pad, conW := innerW
    logClrW := 76, logCpW := 72, logAiW := 78
    logClrX := conX + conW - 12 - logClrW
    logCpX := logClrX - 6 - logCpW
    logAiX := logCpX - 6 - logAiW

    ; Interaktywne splittery w szczelinach między kafelkami
    splitters := [
        { id: "splCol", x: leftX + leftW - 3,   y: topMainY + 6,      w: gap + 6,    h: mainH - 12, orient: "v" },
        { id: "splYR",  x: leftX + cardYW - 3,  y: topMainY + 6,      w: gap + 6,    h: cYRH - 12,  orient: "v" },
        { id: "splH1",  x: leftX + 8,           y: topMainY + cYRH - 3, w: leftW - 16, h: gapV + 6, orient: "h" },
        { id: "splH2",  x: leftX + 8,           y: cLY + cLH - 3,     w: leftW - 16, h: gapV + 6,   orient: "h" },
        { id: "splH3",  x: leftX + 8,           y: cSiteY + cSiteH - 3, w: leftW - 16, h: gapV + 6, orient: "h" },
        { id: "splH4",  x: pad + 8,             y: cSysY + cSysH - 3, w: innerW - 16, h: gapV + 6,  orient: "h" }
    ]

    ui := {
        w: uiW, h: uiH, pad: pad, gap: gap, gapV: gapV, innerW: innerW, splitters: splitters,
        brandX: brandX, verX: verX, motywX: motywX, motywW: motywW, motywEditX: motywEditX, motywEditW: motywEditW,
        navX: navX, navW: navW, navYX: navYX, navRX: navRX, navLX: navLX, navAutoX: navAutoX, navItemW: navItemW, navAutoW: navAutoW,
        minX: minX, maxX: maxX, closeX: closeX, killX: killX, btnW: btnW, killW: killW,
        stX: stX, stY: stY, stW: stW, stH: stH, stTxtX: stTxtX, stTxtW: stTxtW, updSrcX: updSrcX, updSrcW: updSrcW, updDirX: updDirX, updX: updX, updW: updW,
        topMainY: topMainY, mainH: mainH, leftX: leftX, leftW: leftW, rightX: rightX, rightW: rightW,
        cardYW: cardYW, cardRX: cardRX, cardRW: cardRW, cYRH: cYRH, keyYW: keyYW, keyRW: keyRW, tglYX: tglYX, tglRX: tglRX,
        rngRowY: rngRowY, introRowY: introRowY, rngBarY: rngBarY, rngStartX: rngStartX,
        cLY: cLY, cLH: cLH, tglLX: tglLX,
        cSiteY: cSiteY, cSiteH: cSiteH, sInX: sInX, sInW: sInW, sTopY: sTopY, sBrX: sBrX, sBrW: sBrW, sModeX: sModeX, sModeW: sModeW,
        sRow1Y: sRow1Y, sRow2Y: sRow2Y, sRow3Y: sRow3Y, scanX: scanX, scanW: scanW,
        p1X1: p1X1, p1X2: p1X2, p1X3: p1X3, p1X4: p1X4, p1W: p1W, p1W4: p1W4,
        p2X1: p2X1, p2X2: p2X2, p2X3: p2X3, p2X4: p2X4, p2W: p2W, p2W4: p2W4,
        verdX: verdX, verdW: verdW,
        cSysY: cSysY, cSysH: cSysH, sysInX: sysInX, sysInW: sysInW, volRowY: volRowY, optRow1Y: optRow1Y, optRow2Y: optRow2Y, optRow3Y: optRow3Y,
        volTrackX: volTrackX, volTrackW: volTrackW,
        optFsX: optFsX, optFsW: optFsW, optZapX: optZapX, optZapW: optZapW, optSpX: optSpX, optSpW: optSpW, audModeX: audModeX, audModeW: audModeW,
        optAuX: optAuX, optStX: optStX, optHdX: optHdX, optThirdW: optThirdW, optHdW: optHdW,
        optHalfW: optHalfW, optFadeX: optFadeX, optDzwX: optDzwX, optDzwW: optDzwW,
        rInX: rInX, rInW: rInW, trybX: trybX, trybW: trybW, linkClrX: linkClrX,
        linkEditX: rInX + 12, linkEditY: topMainY + 54, linkEditW: Max(80, rInW - 46), linkEditH: 20,
        pasteW: pasteW, delX: delX, delW: delW, prevX: prevX, nextX: nextX,
        thX: thX, thY: thY, thW: thW, thH: thH, metaY: metaY, waveY: waveY,
        conX: conX, conY: conY, conW: conW, conH: conH, conVisLines: conVisLines,
        logAiX: logAiX, logAiW: logAiW, logCpX: logCpX, logCpW: logCpW, logClrX: logClrX, logClrW: logClrW, footY: footY
    }

    hitboxes := [
        { id: "btnVersion",    x: verX,             y: 21,              w: 46,              h: 24 },
        { id: "btnMotyw",      x: motywX,           y: 20,              w: motywW,          h: 26 },
        { id: "btnMotywEdit",  x: motywEditX,       y: 20,              w: motywEditW,      h: 26 },
        { id: "navY",          x: navYX,            y: 20,              w: navItemW,        h: 26 },
        { id: "navR",          x: navRX,            y: 20,              w: navItemW,        h: 26 },
        { id: "navL",          x: navLX,            y: 20,              w: navItemW,        h: 26 },
        { id: "navAuto",       x: navAutoX,         y: 20,              w: navAutoW,        h: 26 },
        { id: "btnMin",        x: minX,             y: 17,              w: btnW,            h: 32 },
        { id: "btnMax",        x: maxX,             y: 17,              w: btnW,            h: 32 },
        { id: "btnCloseBg",    x: closeX,           y: 17,              w: btnW,            h: 32 },
        { id: "btnKill",       x: killX,            y: 17,              w: killW,           h: 32 },
        { id: "btnUpdateSrc",  x: updSrcX,          y: 60,              w: updSrcW,         h: 24 },
        { id: "btnUpdateDir",  x: updDirX,          y: 60,              w: 28,              h: 24 },
        { id: "btnUpdate",     x: updX,             y: 60,              w: updW,            h: 24 },

        { id: "keyY",          x: leftX + 16,       y: topMainY + 14,   w: keyYW,           h: 26 },
        { id: "cardY",         x: leftX,            y: topMainY,        w: cardYW,          h: cYRH },

        { id: "keyR",          x: cardRX + 16,      y: topMainY + 14,   w: keyRW,           h: 26 },
        { id: "rngMinDec",     x: rngStartX,        y: rngRowY,         w: 22,              h: 22 },
        { id: "rngMinInc",     x: rngStartX + 56,   y: rngRowY,         w: 22,              h: 22 },
        { id: "rngMaxDec",     x: rngStartX + 94,   y: rngRowY,         w: 22,              h: 22 },
        { id: "rngMaxInc",     x: rngStartX + 152,  y: rngRowY,         w: 22,              h: 22 },
        { id: "introDec",      x: rngStartX,        y: introRowY,       w: 22,              h: 22 },
        { id: "introInc",      x: rngStartX + 56,   y: introRowY,       w: 22,              h: 22 },
        { id: "outroDec",      x: rngStartX + 94,   y: introRowY,       w: 22,              h: 22 },
        { id: "outroInc",      x: rngStartX + 152,  y: introRowY,       w: 22,              h: 22 },
        { id: "rngSlider",     x: cardRX + 10,      y: rngBarY - 10,    w: cardRW - 20,     h: 24 },
        { id: "cardR",         x: cardRX,           y: topMainY,        w: cardRW,          h: cYRH },

        { id: "keyL",          x: leftX + 16,       y: cLY + 12,        w: 146,             h: 26 },
        { id: "cardL",         x: leftX,            y: cLY,             w: leftW,           h: cLH },

        { id: "btnBrowser",    x: sBrX,             y: sTopY,           w: sBrW,            h: 24 },
        { id: "btnSiteMode",   x: sModeX,           y: sTopY,           w: sModeW,          h: 24 },
        { id: "sitePre1",      x: p1X1,             y: sRow1Y,          w: p1W,             h: 26 },
        { id: "sitePre2",      x: p1X2,             y: sRow1Y,          w: p1W,             h: 26 },
        { id: "sitePre3",      x: p1X3,             y: sRow1Y,          w: p1W,             h: 26 },
        { id: "sitePre4",      x: p1X4,             y: sRow1Y,          w: p1W4,            h: 26 },
        { id: "btnSiteScan",   x: scanX,            y: sRow1Y,          w: scanW,           h: 26 },
        { id: "sitePre5",      x: p2X1,             y: sRow2Y,          w: p2W,             h: 26 },
        { id: "sitePre6",      x: p2X2,             y: sRow2Y,          w: p2W,             h: 26 },
        { id: "sitePre7",      x: p2X3,             y: sRow2Y,          w: p2W,             h: 26 },
        { id: "sitePre8",      x: p2X4,             y: sRow2Y,          w: p2W4,            h: 26 },

        { id: "optGlosnosc",   x: sysInX,           y: volRowY,         w: 176,             h: 30 },
        { id: "volSlider",     x: volTrackX - 8,    y: volRowY,         w: volTrackW + 16,  h: 30 },
        { id: "optFullscreen", x: optFsX,           y: optRow1Y,        w: optFsW,          h: 28 },
        { id: "optZapamietaj", x: optZapX,          y: optRow1Y,        w: optZapW,         h: 28 },
        { id: "btnAudioMode",  x: audModeX,         y: optRow1Y + 3,    w: audModeW,        h: 22 },
        { id: "optSpotify",    x: optSpX,           y: optRow1Y,        w: optSpW,          h: 28 },
        { id: "optAutostart",  x: optAuX,           y: optRow2Y,        w: optThirdW,       h: 28 },
        { id: "optChowajSkok", x: optStX,           y: optRow2Y,        w: optThirdW,       h: 28 },
        { id: "optHud",        x: optHdX,           y: optRow2Y,        w: optHdW,          h: 28 },
        { id: "optFade",       x: optFadeX,         y: optRow3Y,        w: optHalfW,        h: 28 },
        { id: "optDzwieki",    x: optDzwX,          y: optRow3Y,        w: optDzwW,         h: 28 },

        { id: "btnTrybBazy",   x: trybX,            y: topMainY + 14,   w: trybW,           h: 24 },
        { id: "btnClear",      x: linkClrX,         y: topMainY + 50,   w: 28,              h: 28 },
        { id: "btnPaste",      x: rInX,             y: topMainY + 88,   w: pasteW,          h: 30 },
        { id: "btnDel",        x: delX,             y: topMainY + 88,   w: delW,            h: 30 },
        { id: "btnPrev",       x: prevX,            y: topMainY + 126,  w: 36,              h: 26 },
        { id: "btnNext",       x: nextX,            y: topMainY + 126,  w: 36,              h: 26 },

        { id: "btnLogAi",      x: logAiX,           y: conY + 8,        w: logAiW,          h: 22 },
        { id: "btnLogCopy",    x: logCpX,           y: conY + 8,        w: logCpW,          h: 22 },
        { id: "btnLogClear",   x: logClrX,          y: conY + 8,        w: logClrW,         h: 22 }
    ]

    if gdipLoaded {
        if pCardRightPath
            try DllCall("gdiplus\GdipDeletePath", "ptr", pCardRightPath)
        if pThumbPath
            try DllCall("gdiplus\GdipDeletePath", "ptr", pThumbPath)
        if pConsoleClipPath
            try DllCall("gdiplus\GdipDeletePath", "ptr", pConsoleClipPath)

        pCardRightPath := UtworzSciezkeZaokraglona(rightX, topMainY, rightW, mainH, 20)
        pThumbPath := UtworzSciezkeZaokraglona(thX, thY, thW, thH, 14)
        pConsoleClipPath := UtworzSciezkeZaokraglona(conX + 6, conY + 35, conW - 12, Max(36, conH - 38), 8)
    }
}

ZmienRozmiarBuforow(noweW, noweH, wymusAlok := false, przebudujTlo := true) {
    global memDC, memBM, memOldBM, pG, bgDC, bgBM, bgOldBM, pBgG, bgPrevDC, bgPrevBM, bgPrevOldBM, fnBitBlt
    global physW, physH, bufCapW, bufCapH, gdipLoaded

    if (!gdipLoaded || noweW < 100 || noweH < 100)
        return

    Critical("On")
    try {
        physW := noweW
        physH := noweH
        ObliczUkladUI(physW, physH)

        potrzebaAlok := wymusAlok || !memDC || !bgDC || !bgPrevDC || !pG || !pBgG || (noweW > bufCapW) || (noweH > bufCapH)
        if potrzebaAlok {
            if pG {
                try DllCall("gdiplus\GdipDeleteGraphics", "ptr", pG)
                pG := 0
            }
            if pBgG {
                try DllCall("gdiplus\GdipDeleteGraphics", "ptr", pBgG)
                pBgG := 0
            }
            if memDC {
                if memOldBM
                    try DllCall("SelectObject", "ptr", memDC, "ptr", memOldBM)
                if memBM
                    try DllCall("DeleteObject", "ptr", memBM)
                try DllCall("DeleteDC", "ptr", memDC)
                memDC := 0, memBM := 0, memOldBM := 0
            }
            if bgDC {
                if bgOldBM
                    try DllCall("SelectObject", "ptr", bgDC, "ptr", bgOldBM)
                if bgBM
                    try DllCall("DeleteObject", "ptr", bgBM)
                try DllCall("DeleteDC", "ptr", bgDC)
                bgDC := 0, bgBM := 0, bgOldBM := 0
            }
            if bgPrevDC {
                if bgPrevOldBM
                    try DllCall("SelectObject", "ptr", bgPrevDC, "ptr", bgPrevOldBM)
                if bgPrevBM
                    try DllCall("DeleteObject", "ptr", bgPrevBM)
                try DllCall("DeleteDC", "ptr", bgPrevDC)
                bgPrevDC := 0, bgPrevBM := 0, bgPrevOldBM := 0
            }

            ; Alokacja z zapasem (+320 px), dzięki czemu ciągnięcie narożnika ma 0 ms narzutu na realokację bitmap!
            bufCapW := Max(noweW + 320, 1440)
            bufCapH := Max(noweH + 240, 1080)

            screenDC := DllCall("GetDC", "ptr", 0, "ptr")
            if !screenDC
                return
            try {
                bi := Buffer(40, 0)
                NumPut("uint", 40, bi, 0)
                NumPut("int", bufCapW, bi, 4)
                NumPut("int", -bufCapH, bi, 8)
                NumPut("ushort", 1, bi, 12)
                NumPut("ushort", 32, bi, 14)

                memDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
                pBits1 := 0
                if memDC
                    memBM := DllCall("CreateDIBSection", "ptr", memDC, "ptr", bi, "uint", 0, "ptr*", &pBits1, "ptr", 0, "uint", 0, "ptr")
                if (memDC && memBM) {
                    memOldBM := DllCall("SelectObject", "ptr", memDC, "ptr", memBM, "ptr")
                    DllCall("gdiplus\GdipCreateFromHDC", "ptr", memDC, "ptr*", &pG)
                    if pG {
                        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", pG, "int", 4)
                        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", pG, "int", 3) ; Szybki Bilinear — 144 FPS!
                        DllCall("gdiplus\GdipSetCompositingQuality", "ptr", pG, "int", 1) ; HighSpeed — brak narzutu sRGB CPU!
                        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", pG, "int", 3) ; HighSpeed
                        DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", pG, "int", 4)
                    }
                }

                bgDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
                pBits2 := 0
                if bgDC
                    bgBM := DllCall("CreateDIBSection", "ptr", bgDC, "ptr", bi, "uint", 0, "ptr*", &pBits2, "ptr", 0, "uint", 0, "ptr")
                if (bgDC && bgBM) {
                    bgOldBM := DllCall("SelectObject", "ptr", bgDC, "ptr", bgBM, "ptr")
                    DllCall("gdiplus\GdipCreateFromHDC", "ptr", bgDC, "ptr*", &pBgG)
                    if pBgG {
                        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", pBgG, "int", 4)
                        DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", pBgG, "int", 4)
                    }
                }

                bgPrevDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
                pBits3 := 0
                if bgPrevDC
                    bgPrevBM := DllCall("CreateDIBSection", "ptr", bgPrevDC, "ptr", bi, "uint", 0, "ptr*", &pBits3, "ptr", 0, "uint", 0, "ptr")
                if (bgPrevDC && bgPrevBM)
                    bgPrevOldBM := DllCall("SelectObject", "ptr", bgPrevDC, "ptr", bgPrevBM, "ptr")
            } finally {
                if screenDC
                    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
            }
            if (!memDC || !memBM || !pG || !bgDC || !bgBM || !pBgG || !bgPrevDC || !bgPrevBM)
                return
            przebudujTlo := true
        }

        if przebudujTlo {
            ZbudujStatyczneTlo()
            if (bgDC && bgPrevDC && fnBitBlt) {
                DllCall(fnBitBlt, "ptr", bgPrevDC, "int", 0, "int", 0, "int", physW, "int", physH,
                    "ptr", bgDC, "int", 0, "int", 0, "uint", 0x00CC0020)
            }
        }
    } finally {
        Critical("Off")
    }
}

DopasujKontrolkiEdit() {
    global poleLink, ui, uiScale, scale, ostatniEditFontPt
    if !IsObject(ui)
        return

    nowyPt := Clamp(Round(9.5 * (uiScale / scale) * 2.0) / 2.0, 8.0, 11.5)
    if (Abs(nowyPt - ostatniEditFontPt) >= 0.5) {
        ostatniEditFontPt := nowyPt
        try poleLink.SetFont("s" nowyPt " Norm", "Segoe UI")
    }

    lx := Round(ui.linkEditX * uiScale), ly := Round(ui.linkEditY * uiScale)
    lw := Max(60, Round(ui.linkEditW * uiScale)), lh := Max(16, Round(ui.linkEditH * uiScale))
    DllCall("SetWindowPos", "ptr", poleLink.Hwnd, "ptr", 0, "int", lx, "int", ly, "int", lw, "int", lh, "uint", 0x0114)
    DopasujKontrolkiAI()
}

ZbudujStatyczneTlo() {
    global pBgG, physW, physH
    if !pBgG
        return
    pal := PobierzPaleteMotywu()
    WypelnijGradientProstokat(pBgG, 0, 0, physW, physH, pal.bg1, pal.bg2, true)
    ; Bogata, wielowarstwowa zorza Aurora wypalona w bgDC (0.2 ms BitBlt w RenderUI — zero spadku FPS, maksymalna głębia!)
    RysujPoswiateRadialna(pBgG, -physW * 0.16, -physH * 0.16, physW * 0.66, physH * 0.64, (0x7A << 24) | (pal.orb1 & 0xFFFFFF), 0x00000000)
    RysujPoswiateRadialna(pBgG,  physW * 0.42, -physH * 0.10, physW * 0.62, physH * 0.58, (0x66 << 24) | (pal.orb2 & 0xFFFFFF), 0x00000000)
    RysujPoswiateRadialna(pBgG, -physW * 0.06,  physH * 0.34, physW * 0.58, physH * 0.58, (0x5C << 24) | (pal.orb3 & 0xFFFFFF), 0x00000000)
    RysujPoswiateRadialna(pBgG,  physW * 0.48,  physH * 0.42, physW * 0.56, physH * 0.54, (0x54 << 24) | (pal.orb4 & 0xFFFFFF), 0x00000000)
    RysujPoswiateRadialna(pBgG,  physW * 0.22,  physH * 0.12, physW * 0.44, physH * 0.40, (0x1E << 24) | (pal.accent3 & 0xFFFFFF), 0x00000000)
}



RysujZewnetrznaPoswiateKarty(g, x, y, w, h, r, kolor, sila) {
    if (sila <= 0.06)
        return
    a := Round(28 * sila)
    if (a > 1)
        RysujZaokraglonyRect(g, x - 4.0, y - 3.0, w + 8.0, h + 8.0, r + 4.0, (a << 24) | (kolor & 0xFFFFFF), 0, 0)
}

RysujWewnetrznaPoswiateKarty(g, x, y, w, h, r, hov := 0.0, mx := -999.0, my := -999.0) {
    global pSharedPath, cursorSprite, fnSetClipPath, fnDrawImageRect, fnResetClip
    ; Zero kosztu w spoczynku — szybki 64x64 reflektor rysowany TYLKO na 1 najechanym kafelku!
    if (hov <= 0.05 || !cursorSprite)
        return
    if !(mx >= x - 24 && mx <= x + w + 24 && my >= y - 24 && my <= y + h + 24)
        return
    WypelnijSciezkeZaokraglona(pSharedPath, x, y, w, h, r)
    DllCall(fnSetClipPath, "ptr", g, "ptr", pSharedPath, "int", 0)
    sr := 148.0 + 42.0 * hov
    DllCall(fnDrawImageRect, "ptr", g, "ptr", cursorSprite,
        "float", mx - sr * 0.5, "float", my - sr * 0.5, "float", sr, "float", sr)
    DllCall(fnResetClip, "ptr", g)
}


RysujPasekSkanowaniaWerdyktu(g, x, y, w, h, r, faza, vis, kolGlow, kolAkcent) {
    global pSharedPath, fnSetClipPath, fnResetClip
    if (vis <= 0.004)
        return

    WypelnijSciezkeZaokraglona(pSharedPath, x, y, w, h, r)
    DllCall(fnSetClipPath, "ptr", g, "ptr", pSharedPath, "int", 0)

    ; Delikatny tor bazowy na samym dole pigułki
    barY := y + h - 3.0
    torAlfa := Round(42 * vis)
    RysujZaokraglonyRect(g, x + 12, barY, w - 24, 2.4, 1.2, (torAlfa << 24) | (kolGlow & 0xFFFFFF), 0, 0)

    ; Płynna krzywa przyspieszenia + oddychająca szerokość komety (bez odbijania i bez klatkowania subpikselowego)
    u := faza - Floor(faza)
    eased := (u < 0.5) ? (2.0 * u * u) : (1.0 - ((-2.0 * u + 2.0) ** 2) * 0.5)
    segW := 76.0 + 48.0 * Sin(u * 3.14159265)
    segX := (x - segW * 0.85) + (w + segW * 1.70) * eased
    polW := segW * 0.5

    ; Miękka poświata pod kometą (feathered 0 -> glow -> 0)
    haloCol := MieszajKolor(kolAkcent, kolGlow, 0.55) & 0xFFFFFF
    haloMid := (Round(95 * vis) << 24) | haloCol
    WypelnijGradientProstokat(g, segX - 10.0, barY - 2.6, polW + 10.5, 5.2, haloCol, haloMid, false)
    WypelnijGradientProstokat(g, segX + polW, barY - 2.6, polW + 10.5, 5.2, haloMid, haloCol, false)

    ; Jasny, jedwabisty rdzeń komety (feathered 0 -> 0xFFF8FAFC -> 0 — zero ostrych krawędzi!)
    coreCol := MieszajKolor(kolGlow, 0xFFFFFFFF, 0.65) & 0xFFFFFF
    coreMid := (Round(235 * vis) << 24) | coreCol
    WypelnijGradientProstokat(g, segX, barY - 0.2, polW + 0.5, 2.6, coreCol, coreMid, false)
    WypelnijGradientProstokat(g, segX + polW, barY - 0.2, polW + 0.5, 2.6, coreMid, coreCol, false)

    DllCall(fnResetClip, "ptr", g)
}

RenderUI(trybSzybki := false) {
    global APP_VERSION, okno, oknoOtwarte, oknoZminimalizowane, oknoZmaksymalizowane, memDC, bgDC, bgPrevDC, pG, physW, physH, scale, uiScale, uiW, uiH, ui
    global wavePhase, auroraPhase, animTgl, velTgl, animHover, animVol
    global czcionki, formaty, pCardRightPath, pThumbPath, pConsoleClipPath, pThumbBmp, pSharedPen
    global fnBitBlt, fnAlphaBlend, fnGetDC, fnReleaseDC, fnDrawImageRect, fnSetClipPath, fnResetClip, fnSetPenColor, fnSetPenWidth, fnDrawLine, fnDrawEllipse
    global fnResetWorldTransform, fnScaleWorldTransform
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL, nagrywanieSkrotu
    global optGlosnosc20, optGlosnoscPoziom, optAutostart, optZapamietajStan, optTrybLosowania, uiReveal
    global optZakresMin, optZakresMax, optPominIntro, optPominOutro, optCelStrona, optCelTrybAkcji, optPrzegladarka, optAudioTryb, skanStrony
    global presetyStron, aktywnyPresetIdx, hoveredSplitter, przeciaganySplitter, przeciaganyZakres, modalTryb, modalAnim
    global bazaLista, bazaIndex, bazaStatusTekst, animStatusKolor, r_ostatniSkokStr
    global clickX, clickY, clickPulse, volSnapPulse, statusAnim, verdictAnim, scanVis, scanPhase, scanColMix, scanDoneFlash, logEntryAnim, thumbAnim, logLista, logScroll, animLogScroll
    global animZakresMin, animZakresMax, animPreset
    global cursorSprite, bokehMotes, animSplAlpha, animSplId
    global smoothMouseX, smoothMouseY, cursorGlowAlpha, themeMix, renderWToku, autoUpdateWToku, updAnimTryb, updAnimT, updAnimPhase, updVis, updOczekujacaWersja, optUpdateZrodlo

    if (renderWToku || !memDC || !bgDC || !pG || !IsObject(ui))
        return
    Critical("On")
    renderWToku := true
    try {
    pal := PobierzAktywnaPalete()

    DllCall(fnResetWorldTransform, "ptr", pG)

    ; 0. NATYCHMIASTOWE TŁO AURORA + BEZSZWOWY CROSSFADE MOTYWU (0.3 ms AlphaBlend, ZERO skoków!)
    if (!trybSzybki && themeMix < 0.995 && bgPrevDC && fnAlphaBlend) {
        eTheme := 1.0 - (1.0 - themeMix) ** 3
        aTheme := Clamp(Round(eTheme * 255), 0, 255)
        DllCall(fnBitBlt, "ptr", memDC, "int", 0, "int", 0, "int", physW, "int", physH,
            "ptr", bgPrevDC, "int", 0, "int", 0, "uint", 0x00CC0020)
        DllCall(fnAlphaBlend, "ptr", memDC, "int", 0, "int", 0, "int", physW, "int", physH,
            "ptr", bgDC, "int", 0, "int", 0, "int", physW, "int", physH, "uint", (aTheme << 16))
    } else {
        DllCall(fnBitBlt, "ptr", memDC, "int", 0, "int", 0, "int", physW, "int", physH,
            "ptr", bgDC, "int", 0, "int", 0, "uint", 0x00CC0020)
    }

    mixA := 0.5 + 0.5 * Sin(auroraPhase)
    mixB := 0.5 + 0.5 * Cos(auroraPhase * 0.77 + 1.1)
    mixC := 0.5 + 0.5 * Sin(auroraPhase * 0.61 + 2.4)

    ; Przełącz na responsywną przestrzeń Bento UI (wypełnia 100% okna bez marginesów i bez zniekształceń!)
    if (uiScale != 1.0)
        DllCall(fnScaleWorldTransform, "ptr", pG, "float", uiScale, "float", uiScale, "int", 0)

    ; 0b. 8 ULTRALEKKICH DROBINEK BOKEH W TLE (< 0.08 ms — zero spadku FPS, zero mlecznej mgły!)
    if !trybSzybki {
        for pt in bokehMotes {
            py := Mod(pt.by - auroraPhase * pt.sp, 1.0)
            if (py < 0.0)
                py += 1.0
            px := pt.bx + 0.018 * Sin(auroraPhase * 0.52 + pt.ph)
            twinkle := 0.5 + 0.5 * Sin(auroraPhase * 1.1 + pt.ph * 2.1)
            edgeFade := Min(1.0, Min(py * 6.0, (1.0 - py) * 6.0))
            mA := Round((18 + 46 * twinkle) * edgeFade)
            if (mA > 5) {
                mxP := px * uiW, myP := py * uiH, mr := pt.r
                WypelnijKolo(pG, mxP - mr * 0.5, myP - mr * 0.5, mr, (mA << 24) | 0xFFFFFF)
            }
        }
    }

    if (cursorSprite && cursorGlowAlpha > 0.02 && smoothMouseX > -400.0 && smoothMouseY > -400.0) {
        gRoz := 190.0 + 36.0 * cursorGlowAlpha
        DllCall(fnDrawImageRect, "ptr", pG, "ptr", cursorSprite,
            "float", smoothMouseX - gRoz * 0.5, "float", smoothMouseY - gRoz * 0.5, "float", gRoz, "float", gRoz)
    }

    ; 1. GÓRNY PASEK
    akcentBrand := MieszajKolor(pal.accent1, pal.accent2, mixA)
    RysujTekst(pG, "YT",    ui.brandX,      19, 28, 28, czcionki["brand"], akcentBrand, formaty["leftM"])
    RysujTekst(pG, "Nexus", ui.brandX + 23, 19, 58, 28, czcionki["brand"], 0xFFFFFFFF,  formaty["leftM"])

    hVer := animHover["btnVersion"]
    RysujZaokraglonyGradientRect(pG, ui.verX, 22 - 0.8 * hVer, 46, 22, 11,
        MieszajKolor((0xA5 << 24) | (pal.accent1 & 0xFFFFFF), (0xE8 << 24) | (pal.accent1 & 0xFFFFFF), hVer),
        MieszajKolor((0xA5 << 24) | (pal.accent2 & 0xFFFFFF), (0xE8 << 24) | (pal.accent2 & 0xFFFFFF), hVer), 0x70FFFFFF, 0.9)
    RysujTekst(pG, "v" APP_VERSION, ui.verX, 22 - 0.8 * hVer, 46, 22, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])

    hMotyw := animHover["btnMotyw"]
    lMotyw := -1.3 * hMotyw
    RysujZaokraglonyRect(pG, ui.motywX, 20 + lMotyw, ui.motywW, 26, 13,
        MieszajKolor(0x700B1028, (0x9C << 24) | (pal.accent1 & 0xFFFFFF), hMotyw),
        MieszajKolor((0x55 << 24) | (pal.accent3 & 0xFFFFFF), 0xE8FFFFFF, hMotyw), 1.0)
    WypelnijKolo(pG, ui.motywX + 10, 29 + lMotyw, 8, pal.accent1)
    RysujTekst(pG, pal.nazwa, ui.motywX + 21, 20 + lMotyw, ui.motywW - 26, 26, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    hME := animHover["btnMotywEdit"]
    lME := -1.3 * hME
    RysujZaokraglonyGradientRect(pG, ui.motywEditX, 20 + lME, ui.motywEditW, 26, 13,
        MieszajKolor(0x780B1028, (0xC6 << 24) | (pal.accent1 & 0xFFFFFF), hME),
        MieszajKolor(0x78131A38, (0xC6 << 24) | (pal.accent2 & 0xFFFFFF), hME),
        MieszajKolor((0x62 << 24) | (pal.accent2 & 0xFFFFFF), 0xF0FFFFFF, hME), 1.0)
    WypelnijKolo(pG, ui.motywEditX + 5.5,  29 + lME, 7.5, pal.accent1)
    WypelnijKolo(pG, ui.motywEditX + 13.0, 29 + lME, 7.5, pal.accent2)

    RysujZaokraglonyRect(pG, ui.navX, 17, ui.navW, 32, 16, pal.glassBg, (0x46 << 24) | (pal.cardBorder & 0xFFFFFF), 1.0)
    RysujMiniPigulkeNav(pG, ui.navYX,    20, ui.navItemW, 26, "Y: " (aktywnyY ? "ON" : "OFF"),        animTgl["Y"],         animHover["navY"],    pal.yAccent,    pal.trackBg)
    RysujMiniPigulkeNav(pG, ui.navRX,    20, ui.navItemW, 26, "R: " (aktywnyR ? "ON" : "OFF"),        animTgl["R"],         animHover["navR"],    pal.rAccent,    pal.trackBg)
    RysujMiniPigulkeNav(pG, ui.navLX,    20, ui.navItemW, 26, "L: " (aktywnyL ? "ON" : "OFF"),        animTgl["L"],         animHover["navL"],    pal.lAccent,    pal.trackBg)
    RysujMiniPigulkeNav(pG, ui.navAutoX, 20, ui.navAutoW, 26, "Auto: " (optAutostart ? "ON" : "OFF"), animTgl["autostart"], animHover["navAuto"], pal.autoAccent, pal.trackBg)

    hMin := animHover["btnMin"]
    lMin := -1.5 * hMin
    RysujZaokraglonyRect(pG, ui.minX, 17 + lMin, ui.btnW, 32, 16,
        MieszajKolor(0x740C1230, (0x96 << 24) | (pal.accent1 & 0xFFFFFF), hMin),
        MieszajKolor(0x45FFFFFF, 0xD2FFFFFF, hMin), 1.0)
    RysujTekst(pG, "— Min", ui.minX, 17 + lMin, ui.btnW, 32, czcionki["tiny"], 0xFFF1F5F9, formaty["center"])

    hMax := animHover["btnMax"]
    lMax := -1.5 * hMax
    RysujZaokraglonyRect(pG, ui.maxX, 17 + lMax, ui.btnW, 32, 16,
        MieszajKolor(0x740E1538, (0x9C << 24) | (pal.accent2 & 0xFFFFFF), hMax),
        MieszajKolor(0x45C4B5FD, 0xDCFFFFFF, hMax), 1.0)
    RysujTekst(pG, oknoZmaksymalizowane ? "❐ Okno" : "□ Max", ui.maxX, 17 + lMax, ui.btnW, 32, czcionki["tiny"], 0xFFF1F5F9, formaty["center"])

    hCloseBg := animHover["btnCloseBg"]
    lClose := -1.5 * hCloseBg
    RysujZaokraglonyGradientRect(pG, ui.closeX, 17 + lClose, ui.btnW, 32, 16,
        MieszajKolor(0xF5F8FAFC, 0xFFE0E7FF, hCloseBg),
        MieszajKolor(0xEBE2E8F0, 0xFFC4B5FD, hCloseBg), 0, 0)
    RysujTekst(pG, "✕ Tło", ui.closeX, 17 + lClose, ui.btnW, 32, czcionki["tiny"], 0xFF0F0A26, formaty["center"])

    hKill := animHover["btnKill"]
    lKill := -1.5 * hKill
    RysujZaokraglonyGradientRect(pG, ui.killX, 17 + lKill, ui.killW, 32, 16,
        MieszajKolor(0xECE11D48, 0xFFFF2E63, hKill),
        MieszajKolor(0xEC9F1239, 0xFFE11D48, hKill),
        MieszajKolor(0x60FDA4AF, 0xEEFFFFFF, hKill), 1.0)
    RysujTekst(pG, "KILL", ui.killX, 17 + lKill, ui.killW, 32, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])

    ; 2. PASEK STATUSU
    pulse := 0.5 + 0.5 * Sin(wavePhase * 1.4)
    stEased := 1.0 - (1.0 - statusAnim) ** 3
    stOffY := (1.0 - stEased) * 4.5
    stAlpha := Round(75 + 180 * stEased)
    RysujZaokraglonyRect(pG, ui.stX, ui.stY, ui.stW, ui.stH, 14, pal.glassBg, MieszajKolor((0x46 << 24) | (pal.accent1 & 0xFFFFFF), (0x74 << 24) | (pal.accent2 & 0xFFFFFF), mixA), 1.0)
    WypelnijKolo(pG, ui.stX + 14 - 2.2 * pulse, ui.stY + 10 - 2.2 * pulse, 8 + 4.4 * pulse, (Round(48 + 60 * pulse) << 24) | (animStatusKolor & 0xFFFFFF))
    WypelnijKolo(pG, ui.stX + 14, ui.stY + 10, 8, animStatusKolor)
    RysujTekst(pG, bazaStatusTekst, ui.stTxtX, ui.stY + stOffY, ui.stTxtW, ui.stH, czcionki["pillNorm"], (stAlpha << 24) | 0xF1F5F9, formaty["leftM"])

    czyGH := (optUpdateZrodlo = "github")
    hUpdSrc := animHover["btnUpdateSrc"]
    lUpdSrc := -1.2 * hUpdSrc
    srcCol := czyGH ? pal.accent2 : pal.accent1
    RysujZaokraglonyRect(pG, ui.updSrcX, 60 + lUpdSrc, ui.updSrcW, 24, 12,
        MieszajKolor((0x44 << 24) | (srcCol & 0xFFFFFF), (0xA8 << 24) | (srcCol & 0xFFFFFF), hUpdSrc),
        MieszajKolor((0x74 << 24) | (srcCol & 0xFFFFFF), 0xF0FFFFFF, hUpdSrc), 1.0)
    WypelnijKolo(pG, ui.updSrcX + 8, 69 + lUpdSrc, 6, MieszajKolor(srcCol, 0xFFFFFFFF, hUpdSrc * 0.4))
    RysujTekst(pG, czyGH ? "GitHub" : "ZIP", ui.updSrcX + 15, 60 + lUpdSrc, ui.updSrcW - 19, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    hUpdDir := animHover["btnUpdateDir"]
    lUpdDir := -1.2 * hUpdDir
    RysujZaokraglonyRect(pG, ui.updDirX, 60 + lUpdDir, 28, 24, 12,
        MieszajKolor(0x74101736, (0xAC << 24) | (pal.accent2 & 0xFFFFFF), hUpdDir),
        MieszajKolor((0x52 << 24) | (pal.accent2 & 0xFFFFFF), 0xE8FFFFFF, hUpdDir), 1.0)
    ikonaKol := MieszajKolor(0xFFD0DCF0, 0xFFFFFFFF, hUpdDir)
    if czyGH {
        ; Ikona wektorowa repozytorium (gałąź / 3 węzły Git)
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", ikonaKol)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.3)
        DllCall(fnDrawLine, "ptr", pG, "ptr", pSharedPen, "float", ui.updDirX + 10.5, "float", 68.0 + lUpdDir, "float", ui.updDirX + 10.5, "float", 76.0 + lUpdDir)
        DllCall(fnDrawLine, "ptr", pG, "ptr", pSharedPen, "float", ui.updDirX + 10.5, "float", 73.0 + lUpdDir, "float", ui.updDirX + 17.5, "float", 69.5 + lUpdDir)
        WypelnijKolo(pG, ui.updDirX + 8.5,  66.0 + lUpdDir, 4.0, ikonaKol)
        WypelnijKolo(pG, ui.updDirX + 8.5,  74.2 + lUpdDir, 4.0, ikonaKol)
        WypelnijKolo(pG, ui.updDirX + 15.5, 67.5 + lUpdDir, 4.0, pal.accent2)
    } else {
        RysujZaokraglonyRect(pG, ui.updDirX + 8, 67 + lUpdDir, 6, 3, 1.2, ikonaKol, 0, 0)
        RysujZaokraglonyRect(pG, ui.updDirX + 8, 69 + lUpdDir, 12, 8.5, 2.0, 0, ikonaKol, 1.35)
    }

    ; Dolny pasek postępu / skanowania aktualizacji na krawędzi paska statusu (z płynnym fade-in / fade-out)
    if (updVis > 0.02) {
        barAlpha := Clamp(Round(235 * updVis), 0, 235)
        if (updAnimTryb = "check") {
            sPos := 0.5 - 0.5 * Cos(updAnimPhase * 1.15)
            segW := Min(190.0, ui.stW * 0.30)
            segX := ui.stX + 12 + (ui.stW - 24 - segW) * sPos
            RysujZaokraglonyGradientRect(pG, segX, ui.stY + ui.stH - 2.5, segW, 2.2, 1.1,
                (Round(barAlpha * 0.22) << 24) | (pal.accent1 & 0xFFFFFF), (barAlpha << 24) | (pal.accent2 & 0xFFFFFF), 0, 0)
        } else if (updAnimTryb = "found" || autoUpdateWToku) {
            pFill := autoUpdateWToku ? 1.0 : (1.0 - (1.0 - Clamp(updAnimT, 0.0, 1.0)) ** 2)
            barW := Max(10.0, (ui.stW - 24) * pFill)
            RysujZaokraglonyGradientRect(pG, ui.stX + 12, ui.stY + ui.stH - 2.5, barW, 2.2, 1.1,
                (barAlpha << 24) | (pal.accent1 & 0xFFFFFF), (barAlpha << 24) | (pal.autoAccent & 0xFFFFFF), 0, 0)
        }
    }

    hUpd := animHover["btnUpdate"]
    lUpd := -1.2 * hUpd
    updAktywny := (updAnimTryb = "check" || updAnimTryb = "found" || autoUpdateWToku)
    doneFlash := (updAnimTryb = "done") ? Sin(Clamp(updAnimT, 0.0, 1.0) * 3.14159) : 0.0
    updMoc := Max(hUpd, updVis * 0.88, doneFlash * 0.65)
    RysujZaokraglonyGradientRect(pG, ui.updX, 60 + lUpd, ui.updW, 24, 12,
        MieszajKolor(pal.glassBg, (0xCC << 24) | (pal.accent1 & 0xFFFFFF), updMoc),
        MieszajKolor(pal.cardBg,  (0xCC << 24) | ((updAnimTryb = "found" || updAnimTryb = "done") ? (pal.autoAccent & 0xFFFFFF) : (pal.accent2 & 0xFFFFFF)), updMoc),
        MieszajKolor((0x68 << 24) | (pal.accent2 & 0xFFFFFF), 0xF0FFFFFF, Max(hUpd, updVis * 0.75, doneFlash * 0.7)), 1.05)

    ; Płynny pasek wypełnienia wewnątrz przycisku podczas instalacji nowej wersji (zero migającego błysku!)
    if (updAnimTryb = "found" || autoUpdateWToku) {
        pBtn := autoUpdateWToku ? 1.0 : (1.0 - (1.0 - Clamp(updAnimT, 0.0, 1.0)) ** 2)
        RysujZaokraglonyGradientRect(pG, ui.updX + 1, 61 + lUpd, Max(22.0, (ui.updW - 2) * pBtn), 22, 11,
            (0x42 << 24) | (pal.accent2 & 0xFFFFFF), (0x5E << 24) | (pal.autoAccent & 0xFFFFFF), 0, 0)
    }

    ; Ikona statusu: wirująca orbita podczas sprawdzania / instalacji, pulsująca dioda w spoczynku
    if updAktywny {
        cx := ui.updX + 13.5, cy := 72.0 + lUpd
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", 0x55FFFFFF)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.35)
        DllCall(fnDrawEllipse, "ptr", pG, "ptr", pSharedPen, "float", cx - 5.0, "float", cy - 5.0, "float", 10.0, "float", 10.0)
        ox := cx + Cos(updAnimPhase * 2.2) * 4.8
        oy := cy + Sin(updAnimPhase * 2.2) * 4.8
        WypelnijKolo(pG, ox - 2.3, oy - 2.3, 4.6, 0xFFFFFFFF)
        WypelnijKolo(pG, cx - 1.8, cy - 1.8, 3.6, (updAnimTryb = "found" || autoUpdateWToku) ? pal.autoAccent : pal.accent2)
    } else {
        dotKol := MieszajKolor(pal.autoAccent, 0xFFFFFFFF, Max(hUpd * 0.45, doneFlash * 0.6))
        WypelnijKolo(pG, ui.updX + 9 - 1.5 * pulse, 68 - 1.5 * pulse + lUpd, 8 + 3.0 * pulse, (Round(42 + 48 * pulse) << 24) | (dotKol & 0xFFFFFF))
        WypelnijKolo(pG, ui.updX + 10.5, 69.5 + lUpd, 5.5, dotKol)
    }

    updEtykieta := "Sprawdź aktualizacje"
    if (updAnimTryb = "check")
        updEtykieta := "Sprawdzanie..."
    else if (updAnimTryb = "found")
        updEtykieta := "Aktualizuję v" updOczekujacaWersja "..."
    else if autoUpdateWToku
        updEtykieta := "Instaluję aktualizację..."
    else if (updAnimTryb = "done")
        updEtykieta := "Aktualna (v" APP_VERSION ")"
    RysujTekst(pG, updEtykieta,
        ui.updX + 20, 60 + lUpd, ui.updW - 26, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    revOff := (uiReveal < 0.999) ? ((1.0 - (1.0 - (1.0 - uiReveal) ** 3)) * 10.0) : 0.0

    ; 3. KARTA 1: SZYBKI SKOK (SKRÓT Y)
    tY := animTgl["Y"]
    hY := Max(animHover["cardY"], animHover["keyY"])
    liftY := -2.8 * hY + revOff
    colY1 := MieszajKolor(pal.cardBg, MieszajKolor(pal.y1a, pal.y1b, mixA), tY)
    colY2 := MieszajKolor((0xB8 << 24) | (pal.bg1 & 0xFFFFFF), MieszajKolor(pal.y2a, pal.y2b, mixB), tY)
    borderY := MieszajKolor(MieszajKolor((0x44 << 24) | (pal.yAccent & 0xFFFFFF), (0xB6 << 24) | (pal.yAccent & 0xFFFFFF), tY), 0xF5FFFFFF, hY)
    RysujZewnetrznaPoswiateKarty(pG, ui.leftX, ui.topMainY + liftY, ui.cardYW, ui.cYRH, 20, pal.yAccent, tY * (0.75 + 0.25 * hY))
    RysujZaokraglonyGradientRect(pG, ui.leftX, ui.topMainY + liftY, ui.cardYW, ui.cYRH, 20, colY1, colY2, borderY, 1.3)
    RysujWewnetrznaPoswiateKarty(pG, ui.leftX, ui.topMainY + liftY, ui.cardYW, ui.cYRH, 20, hY, smoothMouseX, smoothMouseY)

    hKeyY := animHover["keyY"]
    nagY := (nagrywanieSkrotu = "Y")
    kYX := ui.leftX + 16, kYY := ui.topMainY + 14 + liftY
    RysujZaokraglonyGradientRect(pG, kYX, kYY, ui.keyYW, 26, 13,
        nagY ? 0xF0F59E0B : MieszajKolor(MieszajKolor(pal.glassBg, 0x48070B22, tY), (0xB0 << 24) | (pal.yAccent & 0xFFFFFF), hKeyY * 0.72),
        nagY ? 0xF0EA580C : MieszajKolor(MieszajKolor(pal.cardBg,  0x3E111738, tY), (0xB0 << 24) | (pal.accent2 & 0xFFFFFF), hKeyY * 0.72),
        nagY ? 0xFFFFFFFF : MieszajKolor(MieszajKolor(0x4894A3B8, 0x86FFFFFF, tY), 0xF5FFFFFF, hKeyY), 1.05)
    dotY := nagY ? 0xFFFFFFFF : MieszajKolor(0xFF64748B, pal.yAccent, tY)
    if (tY > 0.1 || nagY)
        WypelnijKolo(pG, kYX + 8 - 1.5 * pulse, kYY + 9 - 1.5 * pulse, 8 + 3.0 * pulse, (Round((42 + 54 * pulse) * Max(tY, nagY ? 1.0 : 0.0)) << 24) | (dotY & 0xFFFFFF))
    WypelnijKolo(pG, kYX + 9.5, kYY + 10.5, 5.5, dotY)
    RysujTekst(pG, nagY ? "Wciśnij skrót..." : FormatujSkrot(skrotY), kYX + 17, kYY, ui.keyYW - 22, 26, czcionki["pill"],
        nagY ? 0xFF140B30 : MieszajKolor(0xFF94A3B8, 0xFFFFFFFF, Max(tY, hKeyY)), formaty["center"])
    RysujSuwak(pG, ui.tglYX, ui.topMainY + 15 + liftY, 48, 24, tY, pal.yAccent, pal.trackBg, velTgl["Y"])

    RysujTekst(pG, "Szybki skok", ui.leftX + 16, ui.topMainY + 48 + liftY, ui.cardYW - 32, 24, czcionki["cardH"],
        MieszajKolor(0xFFCBD5E1, 0xFFFFFFFF, Max(tY, hY * 0.6)), formaty["leftM"])
    RysujTekst(pG, "Natychmiast przełącza na " optCelStrona " (" NazwaPrzegladarki(optPrzegladarka) "). Drugie kliknięcie wraca.",
        ui.leftX + 16, ui.topMainY + 74 + liftY, ui.cardYW - 32, Max(38, ui.cYRH - 106), czcionki["cardP"], MieszajKolor(0xFF94A3B8, 0xFFF1F5F9, tY), formaty["left"])
    hintYY := ui.topMainY + ui.cYRH - 27 + liftY
    RysujZaokraglonyRect(pG, ui.leftX + 16, hintYY, ui.cardYW - 32, 18, 9,
        MieszajKolor(0x28070B20, 0x42070B20, tY), MieszajKolor(0x18FFFFFF, 0x30FFFFFF, tY), 0.8)
    RysujTekst(pG, "Kliknij skrót, aby zmienić  •  Karta: ON/OFF", ui.leftX + 16, hintYY, ui.cardYW - 32, 18, czcionki["tiny"],
        MieszajKolor(0x9494A3B8, 0xE6E0E7FF, tY), formaty["center"])

    ; 4. KARTA 2: LOSOWY MOMENT YT (SKRÓT R)
    tR := animTgl["R"]
    hR := Max(animHover["cardR"], animHover["keyR"], animHover["rngMinDec"], animHover["rngMinInc"], animHover["rngMaxDec"], animHover["rngMaxInc"], animHover["introDec"], animHover["introInc"], animHover["outroDec"], animHover["outroInc"], animHover["rngSlider"])
    liftR := -2.8 * hR + revOff * 1.15
    colR1 := MieszajKolor(pal.cardBg, MieszajKolor(pal.r1a, pal.r1b, mixB), tR)
    colR2 := MieszajKolor((0xB8 << 24) | (pal.bg1 & 0xFFFFFF), MieszajKolor(pal.r2a, pal.r2b, mixA), tR)
    borderR := MieszajKolor(MieszajKolor((0x44 << 24) | (pal.rAccent & 0xFFFFFF), (0xB6 << 24) | (pal.rAccent & 0xFFFFFF), tR), 0xF5FFFFFF, hR)
    RysujZewnetrznaPoswiateKarty(pG, ui.cardRX, ui.topMainY + liftR, ui.cardRW, ui.cYRH, 20, pal.rAccent, tR * (0.75 + 0.25 * hR))
    RysujZaokraglonyGradientRect(pG, ui.cardRX, ui.topMainY + liftR, ui.cardRW, ui.cYRH, 20, colR1, colR2, borderR, 1.3)
    RysujWewnetrznaPoswiateKarty(pG, ui.cardRX, ui.topMainY + liftR, ui.cardRW, ui.cYRH, 20, hR, smoothMouseX, smoothMouseY)

    hKeyR := animHover["keyR"]
    nagR := (nagrywanieSkrotu = "R")
    kRX := ui.cardRX + 16, kRY := ui.topMainY + 14 + liftR
    RysujZaokraglonyGradientRect(pG, kRX, kRY, ui.keyRW, 26, 13,
        nagR ? 0xF0F59E0B : MieszajKolor(MieszajKolor(pal.glassBg, 0x4807172C, tR), (0xB0 << 24) | (pal.rAccent & 0xFFFFFF), hKeyR * 0.72),
        nagR ? 0xF0EA580C : MieszajKolor(MieszajKolor(pal.cardBg,  0x3E0E243E, tR), (0xB0 << 24) | (pal.accent1 & 0xFFFFFF), hKeyR * 0.72),
        nagR ? 0xFFFFFFFF : MieszajKolor(MieszajKolor(0x4894A3B8, 0x86FFFFFF, tR), 0xF5FFFFFF, hKeyR), 1.05)
    dotR := nagR ? 0xFFFFFFFF : MieszajKolor(0xFF64748B, pal.rAccent, tR)
    if (tR > 0.1 || nagR)
        WypelnijKolo(pG, kRX + 8 - 1.5 * pulse, kRY + 9 - 1.5 * pulse, 8 + 3.0 * pulse, (Round((42 + 54 * pulse) * Max(tR, nagR ? 1.0 : 0.0)) << 24) | (dotR & 0xFFFFFF))
    WypelnijKolo(pG, kRX + 9.5, kRY + 10.5, 5.5, dotR)
    RysujTekst(pG, nagR ? "Wciśnij skrót..." : FormatujSkrot(skrotR), kRX + 17, kRY, ui.keyRW - 22, 26, czcionki["pill"],
        nagR ? 0xFF140B30 : MieszajKolor(0xFF94A3B8, 0xFFFFFFFF, Max(tR, hKeyR)), formaty["center"])
    RysujSuwak(pG, ui.tglRX, ui.topMainY + 15 + liftR, 48, 24, tR, pal.rAccent, pal.trackBg, velTgl["R"])

    RysujTekst(pG, "Losowy moment YT", ui.cardRX + 16, ui.topMainY + 48 + liftR, ui.cardRW - 32, 24, czcionki["cardH"],
        MieszajKolor(0xFFCBD5E1, 0xFFFFFFFF, Max(tR, hR * 0.6)), formaty["leftM"])
    RysujTekst(pG, "Otwiera losowy fragment filmu z bazy. Drugie kliknięcie zamyka kartę.",
        ui.cardRX + 16, ui.topMainY + 73 + liftR, ui.cardRW - 32, Max(32, ui.cYRH - 114), czcionki["cardP"], MieszajKolor(0xFF94A3B8, 0xFFE0F2FE, tR), formaty["left"])

    rRowY := ui.rngRowY + liftR
    rSX := ui.rngStartX
    RysujTekst(pG, "Zakres", ui.cardRX + 16, rRowY, Max(44, rSX - (ui.cardRX + 18)), 22, czcionki["tiny"], MieszajKolor(pal.accent3, 0xFFBAE6FD, tR), formaty["leftM"])
    RysujZaokraglonyRect(pG, rSX,      rRowY, 78, 22, 11, 0x52060D20, 0x3667E8F9, 0.9)
    RysujZaokraglonyRect(pG, rSX + 94, rRowY, 80, 22, 11, 0x52060D20, 0x3667E8F9, 0.9)
    RysujMiniPrzycisk(pG, rSX,       rRowY, 22, 22, "-", animHover["rngMinDec"], pal, pal.accent2)
    RysujTekst(pG, optZakresMin "%", rSX + 22, rRowY, 34, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 56,  rRowY, 22, 22, "+", animHover["rngMinInc"], pal, pal.accent2)
    RysujTekst(pG, "–",              rSX + 79, rRowY, 14, 22, czcionki["tiny"], 0xFF94A3B8, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 94,  rRowY, 22, 22, "-", animHover["rngMaxDec"], pal, pal.accent2)
    RysujTekst(pG, optZakresMax "%", rSX + 116, rRowY, 36, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 152, rRowY, 22, 22, "+", animHover["rngMaxInc"], pal, pal.accent2)

    iRowY := ui.introRowY + liftR
    RysujTekst(pG, "Pomiń", ui.cardRX + 16, iRowY, Max(44, rSX - (ui.cardRX + 18)), 22, czcionki["tiny"], MieszajKolor(0xFF94A3B8, pal.accent3, tR), formaty["leftM"])
    RysujZaokraglonyRect(pG, rSX,      iRowY, 78, 22, 11, 0x4C060D20, 0x32C4B5FD, 0.9)
    RysujZaokraglonyRect(pG, rSX + 94, iRowY, 80, 22, 11, 0x4C060D20, 0x32C4B5FD, 0.9)
    RysujMiniPrzycisk(pG, rSX,       iRowY, 22, 22, "-", animHover["introDec"], pal, pal.accent1)
    RysujTekst(pG, optPominIntro "s", rSX + 22, iRowY, 34, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 56,  iRowY, 22, 22, "+", animHover["introInc"], pal, pal.accent1)
    RysujTekst(pG, "/",              rSX + 79, iRowY, 14, 22, czcionki["tiny"], 0xFF64748B, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 94,  iRowY, 22, 22, "-", animHover["outroDec"], pal, pal.accent1)
    RysujTekst(pG, optPominOutro "s", rSX + 116, iRowY, 36, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    RysujMiniPrzycisk(pG, rSX + 152, iRowY, 22, 22, "+", animHover["outroInc"], pal, pal.accent1)

    ; Estetyczny, w pełni interaktywny suwak zakresu (można przeciągać lewą i prawą kulkę!)
    rngX := ui.cardRX + 18.0, rngY := ui.rngBarY + liftR, rngW := ui.cardRW - 36.0
    hRng := Max(animHover["rngSlider"], przeciaganyZakres != "" ? 1.0 : 0.0)
    RysujZaokraglonyRect(pG, rngX, rngY, rngW, 6.0, 3.0, 0x76060F22, 0x28FFFFFF, 0.8)
    Loop 3 {
        tkX := rngX + rngW * (A_Index * 0.25)
        WypelnijKolo(pG, tkX - 1.2, rngY + 1.8, 2.4, 0x4A94A3B8)
    }
    segX1 := rngX + rngW * Clamp(animZakresMin / 100.0, 0.0, 1.0)
    segX2 := rngX + rngW * Clamp(animZakresMax / 100.0, 0.0, 1.0)
    segW := Max(10.0, segX2 - segX1)
    cRng1 := MieszajKolor(0xFF64748B, pal.accent2, Max(tR, 0.55, hRng * 0.8))
    cRng2 := MieszajKolor(0xFF94A3B8, pal.accent3, Max(tR, 0.55, hRng * 0.8))
    RysujZaokraglonyGradientRect(pG, segX1, rngY, segW, 6.0, 3.0, cRng1, cRng2, 0, 0)

    gMin := (przeciaganyZakres = "min") ? 3.5 : (hRng * 2.0)
    gMax := (przeciaganyZakres = "max") ? 3.5 : (hRng * 2.0)
    aMin := Min(165, Round(58 + 55 * tR + 48 * hRng + (przeciaganyZakres = "min" ? 45 : 0)))
    aMax := Min(165, Round(58 + 55 * tR + 48 * hRng + (przeciaganyZakres = "max" ? 45 : 0)))
    WypelnijKolo(pG, segX1 - 8.5 - gMin,        rngY - 5.5 - gMin, 17.0 + gMin * 2.0, (aMin << 24) | (pal.accent2 & 0xFFFFFF))
    WypelnijKolo(pG, segX1 - 6.0,               rngY - 3.0,        12.0,              0xFFFFFFFF)
    WypelnijKolo(pG, segX1 - 2.2,               rngY + 0.8,        4.4,               cRng1)
    WypelnijKolo(pG, segX1 + segW - 8.5 - gMax, rngY - 5.5 - gMax, 17.0 + gMax * 2.0, (aMax << 24) | (pal.accent3 & 0xFFFFFF))
    WypelnijKolo(pG, segX1 + segW - 6.0,        rngY - 3.0,        12.0,              0xFFFFFFFF)
    WypelnijKolo(pG, segX1 + segW - 2.2,        rngY + 0.8,        4.4,               cRng2)

    ; 5. KARTA 3: BLOKADA EKRANU (SKRÓT L)
    tL := animTgl["L"]
    hL := Max(animHover["cardL"], animHover["keyL"])
    liftL := -2.3 * hL + revOff * 1.3
    colL1 := MieszajKolor(pal.cardBg, MieszajKolor(pal.l1a, pal.l1b, mixA), tL)
    colL2 := MieszajKolor((0xB8 << 24) | (pal.bg1 & 0xFFFFFF), MieszajKolor(pal.l2a, pal.l2b, mixC), tL)
    borderL := MieszajKolor(MieszajKolor((0x44 << 24) | (pal.lAccent & 0xFFFFFF), (0xB6 << 24) | (pal.lAccent & 0xFFFFFF), tL), 0xF5FFFFFF, hL)
    RysujZewnetrznaPoswiateKarty(pG, ui.leftX, ui.cLY + liftL, ui.leftW, ui.cLH, 20, pal.lAccent, tL * (0.75 + 0.25 * hL))
    RysujZaokraglonyGradientRect(pG, ui.leftX, ui.cLY + liftL, ui.leftW, ui.cLH, 20, colL1, colL2, borderL, 1.3)
    RysujWewnetrznaPoswiateKarty(pG, ui.leftX, ui.cLY + liftL, ui.leftW, ui.cLH, 20, hL, smoothMouseX, smoothMouseY)

    hKeyL := animHover["keyL"]
    nagL := (nagrywanieSkrotu = "L")
    kLX := ui.leftX + 16, kLY := ui.cLY + 12 + liftL
    RysujZaokraglonyGradientRect(pG, kLX, kLY, 146, 26, 13,
        nagL ? 0xF0F59E0B : MieszajKolor(MieszajKolor(pal.glassBg, 0x48180828, tL), (0xB0 << 24) | (pal.lAccent & 0xFFFFFF), hKeyL * 0.75),
        nagL ? 0xF0EA580C : MieszajKolor(MieszajKolor(pal.cardBg,  0x3E240E3A, tL), (0xB0 << 24) | (pal.accent1 & 0xFFFFFF), hKeyL * 0.75),
        nagL ? 0xFFFFFFFF : MieszajKolor(MieszajKolor(0x4894A3B8, 0x86FFFFFF, tL), 0xF5FFFFFF, hKeyL), 1.05)
    dotL := nagL ? 0xFFFFFFFF : MieszajKolor(0xFF64748B, pal.lAccent, tL)
    if (tL > 0.1 || nagL)
        WypelnijKolo(pG, kLX + 8 - 1.5 * pulse, kLY + 9 - 1.5 * pulse, 8 + 3.0 * pulse, (Round((42 + 54 * pulse) * Max(tL, nagL ? 1.0 : 0.0)) << 24) | (dotL & 0xFFFFFF))
    WypelnijKolo(pG, kLX + 9.5, kLY + 10.5, 5.5, dotL)
    RysujTekst(pG, nagL ? "Wciśnij skrót..." : FormatujSkrot(skrotL), kLX + 17, kLY, 124, 26, czcionki["pill"],
        nagL ? 0xFF140B30 : MieszajKolor(0xFF94A3B8, 0xFFFFFFFF, Max(tL, hKeyL)), formaty["center"])

    RysujTekst(pG, "Blokada ekranu", kLX + 158, kLY, ui.leftW - 250, 26, czcionki["cardH"],
        MieszajKolor(0xFFCBD5E1, 0xFFFFFFFF, Max(tL, hL * 0.6)), formaty["leftM"])
    RysujSuwak(pG, ui.tglLX, ui.cLY + 13 + liftL, 48, 24, tL, pal.lAccent, pal.trackBg, velTgl["L"])

    RysujTekst(pG, "1. klik: przełącza na " optCelStrona " i blokuje Windows  •  2. klik: szybki powrót",
        ui.leftX + 16, ui.cLY + ui.cLH - 30 + liftL, ui.leftW - 32, 20, czcionki["cardP"], MieszajKolor(0xFF94A3B8, 0xFFFCE7F3, tL), formaty["leftM"])

    ; 6. KARTA 4: STRONA I PRZEGLĄDARKA (CZYSTY, SYMETRYCZNY UKŁAD BEZ EDYTORA KAFELKÓW)
    aktPre := PobierzAktywnyPreset()
    brandAkt := { c1: aktPre.c1, c2: aktPre.c2, dot: MieszajKolor(aktPre.c1, 0xFFFFFFFF, 0.22) }
    hCard4 := Max(animHover["btnBrowser"], animHover["btnSiteMode"], animHover["btnSiteScan"],
        animHover["sitePre1"], animHover["sitePre2"], animHover["sitePre3"], animHover["sitePre4"],
        animHover["sitePre5"], animHover["sitePre6"], animHover["sitePre7"], animHover["sitePre8"])

    RysujZaokraglonyRect(pG, ui.leftX, ui.cSiteY, ui.leftW, ui.cSiteH, 20,
        MieszajKolor(pal.cardBg, (0xB0 << 24) | (brandAkt.c1 & 0xFFFFFF), 0.07),
        MieszajKolor((0x68 << 24) | (brandAkt.c1 & 0xFFFFFF), (0x82 << 24) | (pal.accent2 & 0xFFFFFF), Max(mixB * 0.55, hCard4)), 1.25)
    RysujWewnetrznaPoswiateKarty(pG, ui.leftX, ui.cSiteY, ui.leftW, ui.cSiteH, 20, hCard4 * 0.85, smoothMouseX, smoothMouseY)

    RysujTekst(pG, "Strona i przeglądarka", ui.sInX, ui.sTopY, Max(150, ui.sBrX - ui.sInX - 8), 24, czcionki["cardH"], 0xFFFFFFFF, formaty["leftM"])

    hBr := animHover["btnBrowser"]
    lBr := -1.3 * hBr
    if (hBr > 0.02) {
        RysujZaokraglonyGradientRect(pG, ui.sBrX, ui.sTopY + lBr, ui.sBrW, 24, 12,
            MieszajKolor(pal.glassBg, (0xC0 << 24) | (pal.accent2 & 0xFFFFFF), hBr),
            MieszajKolor(pal.cardBg,  (0xC0 << 24) | (pal.accent1 & 0xFFFFFF), hBr),
            MieszajKolor((0x62 << 24) | (pal.accent2 & 0xFFFFFF), 0xF0FFFFFF, hBr), 1.05)
    } else {
        RysujZaokraglonyRect(pG, ui.sBrX, ui.sTopY, ui.sBrW, 24, 12, pal.glassBg, (0x58 << 24) | (pal.accent2 & 0xFFFFFF), 1.0)
    }
    WypelnijKolo(pG, ui.sBrX + 10, ui.sTopY + 9 + lBr, 5.5, MieszajKolor(pal.accent2, 0xFFFFFFFF, hBr * 0.5))
    RysujTekst(pG, "Przeglądarka: " NazwaPrzegladarki(optPrzegladarka), ui.sBrX + 18, ui.sTopY + lBr, ui.sBrW - 24, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    static trybEtykieta := Map(
        "auto",  "Akcja: Auto",
        "wideo", "Akcja: Wideo (K+F)",
        "f11",   "Akcja: F11",
        "max",   "Akcja: Maks okno",
        "brak",  "Akcja: Tylko karta"
    )
    hSiteMode := animHover["btnSiteMode"]
    lSM := -1.3 * hSiteMode
    czyTrybAuto := (optCelTrybAkcji = "auto")
    RysujZaokraglonyGradientRect(pG, ui.sModeX, ui.sTopY + lSM, ui.sModeW, 24, 12,
        MieszajKolor(czyTrybAuto ? ((0xB8 << 24) | (pal.accent1 & 0xFFFFFF)) : 0x7A1E293B, (0xE5 << 24) | (pal.accent1 & 0xFFFFFF), hSiteMode),
        MieszajKolor(czyTrybAuto ? ((0xB8 << 24) | (pal.accent2 & 0xFFFFFF)) : 0x7A334155, (0xE5 << 24) | (pal.accent2 & 0xFFFFFF), hSiteMode),
        MieszajKolor(czyTrybAuto ? 0x82E0E7FF : 0x5894A3B8, 0xF5FFFFFF, hSiteMode), 1.05)
    RysujTekst(pG, trybEtykieta[optCelTrybAkcji], ui.sModeX, ui.sTopY + lSM, ui.sModeW, 24, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])

    RysujPresetStrony(pG, ui.p1X1, ui.sRow1Y, ui.p1W,  26, presetyStron[1], animPreset[1], animHover["sitePre1"], pal, pulse)
    RysujPresetStrony(pG, ui.p1X2, ui.sRow1Y, ui.p1W,  26, presetyStron[2], animPreset[2], animHover["sitePre2"], pal, pulse)
    RysujPresetStrony(pG, ui.p1X3, ui.sRow1Y, ui.p1W,  26, presetyStron[3], animPreset[3], animHover["sitePre3"], pal, pulse)
    RysujPresetStrony(pG, ui.p1X4, ui.sRow1Y, ui.p1W4, 26, presetyStron[4], animPreset[4], animHover["sitePre4"], pal, pulse)

    hScan := animHover["btnSiteScan"]
    lScan := -1.3 * hScan
    scanBtnC1 := MieszajKolor(brandAkt.c1, pal.accent2, scanColMix)
    scanBtnC2 := MieszajKolor(brandAkt.c2, pal.accent3, scanColMix)
    scanMoc := Max(hScan, scanColMix * (0.45 + 0.55 * pulse))
    if (scanMoc > 0.02) {
        RysujZaokraglonyGradientRect(pG, ui.scanX, ui.sRow1Y + lScan, ui.scanW, 26, 13,
            MieszajKolor(0x7010183A, (0xC8 << 24) | (scanBtnC1 & 0xFFFFFF), scanMoc),
            MieszajKolor(0x7017214C, (0xC8 << 24) | (scanBtnC2 & 0xFFFFFF), scanMoc),
            MieszajKolor(0x52C4B5FD, 0xF0FFFFFF, scanMoc), 1.0)
    } else {
        RysujZaokraglonyRect(pG, ui.scanX, ui.sRow1Y, ui.scanW, 26, 13, 0x7010183A, 0x50C4B5FD, 1.0)
    }
    RysujTekst(pG, "↻", ui.scanX, ui.sRow1Y + lScan, ui.scanW, 26, czcionki["pill"], 0xFFF8FAFC, formaty["center"])

    RysujPresetStrony(pG, ui.p2X1, ui.sRow2Y, ui.p2W,  26, presetyStron[5], animPreset[5], animHover["sitePre5"], pal, pulse)
    RysujPresetStrony(pG, ui.p2X2, ui.sRow2Y, ui.p2W,  26, presetyStron[6], animPreset[6], animHover["sitePre6"], pal, pulse)
    RysujPresetStrony(pG, ui.p2X3, ui.sRow2Y, ui.p2W,  26, presetyStron[7], animPreset[7], animHover["sitePre7"], pal, pulse)
    RysujPresetStrony(pG, ui.p2X4, ui.sRow2Y, ui.p2W4, 26, presetyStron[8], animPreset[8], animHover["sitePre8"], pal, pulse)

    ; Dolny rząd: pełnoszerokościowa, estetyczna kapsuła aktywnej strony + werdykt + status trybu
    bazaWerdyktKol := skanStrony.odtworzK ? brandAkt.dot : pal.autoAccent
    werdyktKol := MieszajKolor(bazaWerdyktKol, pal.accent2, scanColMix)
    vEased := 1.0 - (1.0 - verdictAnim) ** 3
    vOffY := (1.0 - vEased) * 4.5
    vAlpha := Round(75 + 180 * vEased)
    RysujZaokraglonyRect(pG, ui.verdX, ui.sRow3Y, ui.verdW, 30, 15,
        MieszajKolor(0x88081026, (0x62 << 24) | (werdyktKol & 0xFFFFFF), 0.12 + 0.08 * scanVis),
        (Round(128 + 55 * Max(scanVis, scanDoneFlash * 0.6)) << 24) | (werdyktKol & 0xFFFFFF), 1.1)

    badgeW := Clamp(StrLen(aktPre.nazwa) * 7 + 30, 76, 120)
    RysujZaokraglonyRect(pG, ui.verdX + 5, ui.sRow3Y + 4, badgeW, 22, 11, (0x44 << 24) | (brandAkt.c1 & 0xFFFFFF), (0x88 << 24) | (brandAkt.dot & 0xFFFFFF), 0.9)
    WypelnijKolo(pG, ui.verdX + 12 - 1.5 * pulse, ui.sRow3Y + 12 - 1.5 * pulse, 6.5 + 3.0 * pulse, (Round(48 + 58 * pulse) << 24) | (werdyktKol & 0xFFFFFF))
    WypelnijKolo(pG, ui.verdX + 12.5, ui.sRow3Y + 12.5, 5.5, werdyktKol)
    RysujTekst(pG, aktPre.nazwa, ui.verdX + 21, ui.sRow3Y + 4, badgeW - 22, 22, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])

    tagTxt := skanStrony.wTrakcie ? "SKANOWANIE..." : (optCelTrybAkcji = "auto" ? "AUTO" : "RĘCZNY")
    tagW := skanStrony.wTrakcie ? 92 : 58
    tagX := ui.verdX + ui.verdW - tagW - 6
    RysujZaokraglonyRect(pG, tagX, ui.sRow3Y + 5, tagW, 20, 10, (0x2E << 24) | (werdyktKol & 0xFFFFFF), (0x66 << 24) | (werdyktKol & 0xFFFFFF), 0.8)
    RysujTekst(pG, tagTxt, tagX, ui.sRow3Y + 5, tagW, 20, czcionki["monoBold"], (0xE8 << 24) | (werdyktKol & 0xFFFFFF), formaty["center"])

    vTxtX := ui.verdX + badgeW + 14
    vTxtW := Max(100, tagX - vTxtX - 8)
    RysujTekst(pG, skanStrony.werdykt, vTxtX, ui.sRow3Y + vOffY, vTxtW, 30, czcionki["tiny"], (vAlpha << 24) | 0xF1F5F9, formaty["leftM"])

    if (scanVis > 0.005)
        RysujPasekSkanowaniaWerdyktu(pG, ui.verdX, ui.sRow3Y, ui.verdW, 30, 15, scanPhase, scanVis, werdyktKol, brandAkt.c1)

    ; 7. KARTA 5: SYSTEM I AUDIO
    RysujZaokraglonyRect(pG, ui.leftX, ui.cSysY, ui.leftW, ui.cSysH, 20, pal.cardBg, pal.cardBorder, 1.2)

    hOptVol := animHover["optGlosnosc"]
    RysujZaokraglonyRect(pG, ui.sysInX, ui.volRowY, ui.sysInW, 32, 12,
        MieszajKolor(pal.glassBg, (0x6A << 24) | (pal.accent1 & 0xFFFFFF), hOptVol * 0.55),
        MieszajKolor((0x44 << 24) | (pal.cardBorder & 0xFFFFFF), (0xC0 << 24) | (pal.accent3 & 0xFFFFFF), hOptVol), 1.0)
    RysujSuwak(pG, ui.sysInX + 8, ui.volRowY + 5, 38, 22, animTgl["glosnosc"], pal.toggleOn, pal.trackBg, velTgl["glosnosc"])
    RysujTekst(pG, "Głośność: " optGlosnoscPoziom "%", ui.sysInX + 54, ui.volRowY, 122, 32, czcionki["opt"],
        MieszajKolor(0xFF94A3B8, 0xFFF8FAFC, Max(animTgl["glosnosc"], hOptVol * 0.7)), formaty["leftM"])

    volFrac := Clamp((animVol - 5.0) / 95.0, 0.0, 1.0)
    vtX := ui.volTrackX, vtY := ui.volRowY + 13, vtW := ui.volTrackW
    RysujZaokraglonyRect(pG, vtX, vtY, vtW, 6, 3, pal.trackBg, 0, 0)
    if (volFrac > 0.01) {
        RysujZaokraglonyGradientRect(pG, vtX, vtY, Max(6, vtW * volFrac), 6, 3,
            optGlosnosc20 ? pal.accent1 : 0xFF64748B,
            optGlosnosc20 ? pal.accent2 : 0xFF475569, 0, 0)
    }

    Loop 10 {
        tickVal := A_Index * 10
        tickFrac := (tickVal - 5.0) / 95.0
        tx := vtX + vtW * tickFrac
        czyNaPunkcie := (optGlosnoscPoziom = tickVal)
        czyMiniony := (animVol >= tickVal - 0.5)
        tKol := czyNaPunkcie ? 0xFFFFFFFF : (czyMiniony ? ((0xCC << 24) | (pal.accent3 & 0xFFFFFF)) : 0x6094A3B8)
        tRoz := czyNaPunkcie ? 4.6 : 2.8
        WypelnijKolo(pG, tx - tRoz / 2, vtY + 3 - tRoz / 2, tRoz, tKol)
    }

    knobVolX := vtX + vtW * volFrac - 7
    hVol := animHover["volSlider"]
    czySnap := (Mod(optGlosnoscPoziom, 10) = 0)
    glowExtra := hVol * 2.0 + volSnapPulse * 4.5 + (czySnap ? 1.0 : 0.0)
    glowAlfa := Min(160, Round(55 + 45 * hVol + 70 * volSnapPulse + (czySnap ? 20 : 0)))
    WypelnijKolo(pG, knobVolX - 3 - glowExtra, vtY - 7 - glowExtra, 20 + glowExtra * 2, (glowAlfa << 24) | (pal.accent2 & 0xFFFFFF))
    WypelnijKolo(pG, knobVolX, vtY - 4, 14, 0xFFFFFFFF)
    if czySnap
        WypelnijKolo(pG, knobVolX + 4.5, vtY + 0.5, 5, optGlosnosc20 ? pal.accent1 : 0xFF64748B)

    RysujWierszOpcjiKompakt(pG, ui.optFsX,  ui.optRow1Y, ui.optFsW,  28, "Pełny ekran",     animTgl["fullscreen"], animHover["optFullscreen"], pal, velTgl["fullscreen"])
    RysujWierszOpcjiKompakt(pG, ui.optZapX, ui.optRow1Y, ui.optZapW, 28, "Zapamiętaj stan", animTgl["zapamietaj"], animHover["optZapamietaj"], pal, velTgl["zapamietaj"])
    RysujWierszOpcjiKompakt(pG, ui.optSpX,  ui.optRow1Y, ui.optSpW,  28, "Pauza audio",     animTgl["spotify"],    animHover["optSpotify"],    pal, velTgl["spotify"], ui.audModeW + 8)

    hAud := animHover["btnAudioMode"]
    RysujZaokraglonyRect(pG, ui.audModeX, ui.optRow1Y + 3, ui.audModeW, 22, 10,
        MieszajKolor(pal.glassBg, (0xB0 << 24) | (pal.accent1 & 0xFFFFFF), hAud),
        MieszajKolor((0x56 << 24) | (pal.cardBorder & 0xFFFFFF), 0xE5FFFFFF, hAud), 1.0)
    RysujTekst(pG, NazwaTrybuAudio(optAudioTryb), ui.audModeX, ui.optRow1Y + 3, ui.audModeW, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    RysujWierszOpcjiKompakt(pG, ui.optAuX, ui.optRow2Y, ui.optThirdW, 28, "Autostart",      animTgl["autostart"], animHover["optAutostart"], pal, velTgl["autostart"])
    RysujWierszOpcjiKompakt(pG, ui.optStX, ui.optRow2Y, ui.optThirdW, 28, "Chowaj po skoku", animTgl["chowajSkok"], animHover["optChowajSkok"], pal, velTgl["chowajSkok"])
    RysujWierszOpcjiKompakt(pG, ui.optHdX, ui.optRow2Y, ui.optHdW,    28, "Banery HUD",     animTgl["hud"],       animHover["optHud"],       pal, velTgl["hud"])

    RysujWierszOpcjiKompakt(pG, ui.optFadeX, ui.optRow3Y, ui.optHalfW, 28, "Fade audio", animTgl["fade"],    animHover["optFade"],    pal, velTgl["fade"])
    RysujWierszOpcjiKompakt(pG, ui.optDzwX,  ui.optRow3Y, ui.optDzwW,  28, "Dźwięki UI", animTgl["dzwieki"], animHover["optDzwieki"], pal, velTgl["dzwieki"])

    ; 8. PRAWA KOLUMNA: BAZA FILMÓW YT + MINIATURKA 16:9 + FALA
    RysujZaokraglonyRect(pG, ui.rightX, ui.topMainY, ui.rightW, ui.mainH, 20, (0xB8 << 24) | (pal.cardBg & 0xFFFFFF), MieszajKolor(pal.cardBorder, (0x80 << 24) | (pal.accent1 & 0xFFFFFF), mixA), 1.25)
    RysujTekst(pG, "Baza filmów YT", ui.rInX, ui.topMainY + 14, Max(130, ui.trybX - ui.rInX - 8), 24, czcionki["cardH"], 0xFFFFFFFF, formaty["leftM"])

    hTryb := animHover["btnTrybBazy"]
    lTryb := -1.2 * hTryb
    RysujZaokraglonyRect(pG, ui.trybX, ui.topMainY + 14 + lTryb, ui.trybW, 24, 12,
        MieszajKolor(optTrybLosowania = "lista" ? ((0x7C << 24) | (pal.accent1 & 0xFFFFFF)) : pal.glassBg, (0xBA << 24) | (pal.accent1 & 0xFFFFFF), hTryb),
        MieszajKolor(pal.cardBorder, 0xE5FFFFFF, hTryb), 1.0)
    RysujTekst(pG, optTrybLosowania = "lista" ? "Tryb: Lista" : "Tryb: 1 film",
        ui.trybX, ui.topMainY + 14 + lTryb, ui.trybW, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    RysujZaokraglonyRect(pG, ui.rInX, ui.topMainY + 48, ui.rInW, 32, 16, pal.inputBg, (0x72 << 24) | (pal.accent1 & 0xFFFFFF), 1.15)
    RysujTekst(pG, "×", ui.linkClrX, ui.topMainY + 49, 28, 28, czcionki["cardH"],
        MieszajKolor(0xFF64748B, 0xFFF8FAFC, animHover["btnClear"]), formaty["center"])

    hPaste := animHover["btnPaste"]
    lPaste := -1.4 * hPaste
    RysujZaokraglonyGradientRect(pG, ui.rInX, ui.topMainY + 88 + lPaste, ui.pasteW, 30, 15,
        MieszajKolor((0xE2 << 24) | (pal.accent1 & 0xFFFFFF), 0xFFFFFFFF, hPaste * 0.22),
        MieszajKolor((0xE2 << 24) | (pal.accent2 & 0xFFFFFF), 0xFFFFFFFF, hPaste * 0.22),
        MieszajKolor(0x88FFFFFF, 0xF0FFFFFF, hPaste), 1.05)
    RysujTekst(pG, "+ Wklej ze schowka", ui.rInX, ui.topMainY + 88 + lPaste, ui.pasteW, 30, czcionki["pill"], 0xFFFFFFFF, formaty["center"])

    hDel := animHover["btnDel"]
    lDel := -1.4 * hDel
    RysujZaokraglonyRect(pG, ui.delX, ui.topMainY + 88 + lDel, ui.delW, 30, 15,
        MieszajKolor(pal.glassBg, 0x9CF43F5E, hDel), MieszajKolor(0x5CFDA4AF, 0xE5FFFFFF, hDel), 1.0)
    RysujTekst(pG, "Usuń", ui.delX, ui.topMainY + 88 + lDel, ui.delW, 30, czcionki["pillNorm"], MieszajKolor(0xFFFDA4AF, 0xFFFFFFFF, hDel), formaty["center"])

    RysujMiniPrzycisk(pG, ui.prevX, ui.topMainY + 126, 36, 26, "◄", animHover["btnPrev"], pal)
    RysujMiniPrzycisk(pG, ui.nextX, ui.topMainY + 126, 36, 26, "►", animHover["btnNext"], pal)
    licznikStr := (bazaLista.Length > 0) ? ("Film " bazaIndex " / " bazaLista.Length) : "Baza pusta (0)"
    RysujTekst(pG, licznikStr, ui.prevX + 40, ui.topMainY + 126, Max(80, ui.nextX - (ui.prevX + 44)), 26, czcionki["meta"], 0xFFE2E8F0, formaty["center"])

    film := PobierzAktywnyFilm()
    if (pThumbBmp && pThumbPath) {
        DllCall(fnSetClipPath, "ptr", pG, "ptr", pThumbPath, "int", 0)
        DllCall(fnDrawImageRect, "ptr", pG, "ptr", pThumbBmp,
            "float", ui.thX, "float", ui.thY, "float", ui.thW, "float", ui.thH)
        if (thumbAnim < 0.995) {
            tVeil := Round((1.0 - (1.0 - (1.0 - thumbAnim) ** 3)) * 225)
            RysujZaokraglonyRect(pG, ui.thX, ui.thY, ui.thW, ui.thH, 14, (tVeil << 24) | 0x080D24, 0, 0)
        }
        DllCall(fnResetClip, "ptr", pG)
        RysujZaokraglonyRect(pG, ui.thX, ui.thY, ui.thW, ui.thH, 14, 0, MieszajKolor((0x68 << 24) | (pal.accent3 & 0xFFFFFF), (0x88 << 24) | (pal.accent2 & 0xFFFFFF), mixA), 1.25)
        if (film && film.dlugosc > 0) {
            RysujZaokraglonyRect(pG, ui.thX + ui.thW - 58, ui.thY + ui.thH - 24, 50, 18, 6, 0xDC050612, 0x48FFFFFF, 0.8)
            RysujTekst(pG, FormatujCzas(film.dlugosc), ui.thX + ui.thW - 58, ui.thY + ui.thH - 24, 50, 18, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
        }
    } else {
        RysujZaokraglonyRect(pG, ui.thX, ui.thY, ui.thW, ui.thH, 14, pal.glassBg, pal.cardBorder, 1.0)
        RysujTekst(pG, film ? "Ładowanie miniaturki..." : "Miniaturka filmu YouTube",
            ui.thX, ui.thY, ui.thW, ui.thH, czcionki["tiny"], 0xFF64748B, formaty["center"])
    }

    if film {
        tyt := (film.tytul != "") ? film.tytul : ("ID: " film.id)
        RysujTekst(pG, tyt, ui.rInX, ui.metaY, ui.rInW, 34, czcionki["meta"], 0xFFF1F5F9, formaty["left"])
        dlStr := (film.dlugosc > 0) ? FormatujCzas(film.dlugosc) : "auto"
        RysujTekst(pG, "Czas: " dlStr "   •   Ostatni skok: " r_ostatniSkokStr,
            ui.rInX, ui.metaY + 36, ui.rInW, 18, czcionki["tiny"], pal.accent3, formaty["leftM"])
    } else {
        RysujTekst(pG, "Brak zapisanych filmów", ui.rInX, ui.metaY + 4, ui.rInW, 20, czcionki["meta"], 0xFF64748B, formaty["leftM"])
        RysujTekst(pG, "Wklej link YouTube powyżej", ui.rInX, ui.metaY + 26, ui.rInW, 18, czcionki["tiny"], 0xFF475569, formaty["leftM"])
    }

    if pCardRightPath {
        DllCall(fnSetClipPath, "ptr", pG, "ptr", pCardRightPath, "int", 0)
        RysujFaleMotywu(pG, ui.rightX - 4, ui.waveY, ui.rightW + 8, wavePhase, auroraPhase, pal)
        DllCall(fnResetClip, "ptr", pG)
    }

    ; 9. KONSOLA ZDARZEŃ (PEŁNA SZEROKOŚĆ + DYNAMICZNA LICZBA WIERSZY)
    RysujZaokraglonyRect(pG, ui.conX, ui.conY, ui.conW, ui.conH, 16, (0xC6 << 24) | (pal.bg1 & 0xFFFFFF), MieszajKolor((0x52 << 24) | (pal.accent1 & 0xFFFFFF), (0x72 << 24) | (pal.accent2 & 0xFFFFFF), mixA), 1.15)

    WypelnijKolo(pG, ui.conX + 14, ui.conY + 15, 7, pal.accent2)
    RysujTekst(pG, "Konsola zdarzeń (" logLista.Length ")" (logScroll > 0 ? "  ↑" : ""),
        ui.conX + 28, ui.conY + 7, Max(160, ui.logAiX - (ui.conX + 36)), 22, czcionki["meta"], 0xFFE2E8F0, formaty["leftM"])

    errCntCon := PoliczBledyWKonsoli()
    hLogAi := animHover["btnLogAi"]
    lLogAi := -1.2 * hLogAi
    aiGlowC := (errCntCon > 0) ? 0xFFF43F5E : pal.accent1
    RysujZaokraglonyGradientRect(pG, ui.logAiX, ui.conY + 8 + lLogAi, ui.logAiW, 22, 10,
        MieszajKolor((0x96 << 24) | (aiGlowC & 0xFFFFFF), (0xE8 << 24) | (pal.accent1 & 0xFFFFFF), hLogAi),
        MieszajKolor((0x96 << 24) | (pal.accent2 & 0xFFFFFF), (0xE8 << 24) | (pal.accent2 & 0xFFFFFF), hLogAi),
        MieszajKolor(0x88FFFFFF, 0xF5FFFFFF, hLogAi), 1.0)
    if (errCntCon > 0) {
        WypelnijKolo(pG, ui.logAiX + 8 - 1.2 * pulse, ui.conY + 16 - 1.2 * pulse + lLogAi, 6 + 2.4 * pulse, (Round(60 + 70 * pulse) << 24) | 0xFFF43F5E)
        WypelnijKolo(pG, ui.logAiX + 8.5, ui.conY + 16.5 + lLogAi, 5.0, 0xFFFFFFFF)
        RysujTekst(pG, "✦ AI (" errCntCon ")", ui.logAiX + 14, ui.conY + 8 + lLogAi, ui.logAiW - 18, 22, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    } else {
        RysujTekst(pG, "✦ AI", ui.logAiX, ui.conY + 8 + lLogAi, ui.logAiW, 22, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    }

    hLogCp := animHover["btnLogCopy"]
    lLogCp := -1.2 * hLogCp
    RysujZaokraglonyRect(pG, ui.logCpX, ui.conY + 8 + lLogCp, ui.logCpW, 22, 10,
        MieszajKolor(0x60121936, (0xA4 << 24) | (pal.accent2 & 0xFFFFFF), hLogCp),
        MieszajKolor(0x4594A3B8, 0xE5FFFFFF, hLogCp), 1.0)
    RysujTekst(pG, "Kopiuj", ui.logCpX, ui.conY + 8 + lLogCp, ui.logCpW, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])

    hLogCl := animHover["btnLogClear"]
    lLogCl := -1.2 * hLogCl
    RysujZaokraglonyRect(pG, ui.logClrX, ui.conY + 8 + lLogCl, ui.logClrW, 22, 10,
        MieszajKolor(0x55241428, 0x9CF43F5E, hLogCl),
        MieszajKolor(0x45FDA4AF, 0xE5FFFFFF, hLogCl), 1.0)
    RysujTekst(pG, "Wyczyść", ui.logClrX, ui.conY + 8 + lLogCl, ui.logClrW, 22, czcionki["tiny"], 0xFFFDA4AF, formaty["center"])

    DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (0x2A << 24) | (pal.accent3 & 0xFFFFFF))
    DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.0)
    DllCall(fnDrawLine, "ptr", pG, "ptr", pSharedPen, "float", ui.conX + 12, "float", ui.conY + 34, "float", ui.conX + ui.conW - 12, "float", ui.conY + 34)

    totalLogs := logLista.Length
    if (totalLogs = 0) {
        RysujTekst(pG, "Oczekiwanie na zdarzenia...", ui.conX + 14, ui.conY + 54, ui.conW - 28, 24, czcionki["mono"], 0xFF64748B, formaty["leftM"])
    } else {
        if pConsoleClipPath
            DllCall(fnSetClipPath, "ptr", pG, "ptr", pConsoleClipPath, "int", 0)
        baseScroll := Floor(animLogScroll)
        fracScroll := animLogScroll - baseScroll
        endIdx := Clamp(totalLogs - baseScroll, 1, totalLogs)
        startIdx := Max(1, endIdx - ui.conVisLines)
        visCount := Min(ui.conVisLines, endIdx)
        rowY := (ui.conY + 38) + (fracScroll * 18.0) - ((endIdx - startIdx + 1 - visCount) * 18.0)
        logEased := 1.0 - (1.0 - logEntryAnim) ** 3
        Loop (endIdx - startIdx + 1) {
            curIdx := startIdx + A_Index - 1
            entry := logLista[curIdx]
            czyNowy := (curIdx = totalLogs && logScroll = 0 && logEntryAnim < 0.995)
            dy := czyNowy ? (1.0 - logEased) * 6.0 : 0.0
            aRow := czyNowy ? Round(85 + 170 * logEased) : 255
            txtCol := entry.typ = "ERR" ? 0xFECDD3 : (entry.typ = "WARN" ? 0xFEF3C7 : 0xE2E8F0)

            RysujTekst(pG, entry.czas, ui.conX + 14, rowY + dy, 58, 17, czcionki["mono"], (aRow << 24) | 0x64748B, formaty["leftM"])
            RysujZaokraglonyRect(pG, ui.conX + 74, rowY + 1 + dy, 44, 15, 5, (Round(0x36 * aRow / 255) << 24) | (entry.kolor & 0xFFFFFF), (Round(0x75 * aRow / 255) << 24) | (entry.kolor & 0xFFFFFF), 0.8)
            RysujTekst(pG, entry.typ, ui.conX + 74, rowY + dy, 44, 17, czcionki["monoBold"], (aRow << 24) | (entry.kolor & 0xFFFFFF), formaty["center"])
            RysujTekst(pG, entry.tekst, ui.conX + 126, rowY + dy, Max(180, ui.conW - 140), 17, czcionki["mono"], (aRow << 24) | txtCol, formaty["leftM"])
            rowY += 18
        }
        if pConsoleClipPath
            DllCall(fnResetClip, "ptr", pG)
    }

    ; 9b. PŁYNNIE POJAWIAJĄCY SIĘ, ŚWIETLNY UCHWYT SPLITTERA MIĘDZY KAFELKAMI
    if (animSplAlpha > 0.02 && animSplId != "") {
        for sp in ui.splitters {
            if (sp.id = animSplId) {
                sA := Clamp(animSplAlpha, 0.0, 1.0)
                glowA := Round(58 * sA)
                barA := Round(210 * sA)
                dotA := Round(235 * sA)
                if (sp.orient = "v") {
                    cx := sp.x + sp.w * 0.5
                    bh := Min(84.0, sp.h * 0.32)
                    by := sp.y + (sp.h - bh) * 0.5
                    RysujZaokraglonyRect(pG, cx - 4.5, by - 3.0, 9.0, bh + 6.0, 4.5, (glowA << 24) | (pal.accent2 & 0xFFFFFF), 0, 0)
                    RysujZaokraglonyGradientRect(pG, cx - 2.0, by, 4.0, bh, 2.0,
                        (barA << 24) | (pal.accent1 & 0xFFFFFF), (barA << 24) | (pal.accent2 & 0xFFFFFF), 0, 0)
                    Loop 3
                        WypelnijKolo(pG, cx - 1.1, by + bh * 0.5 + (A_Index - 2) * 7.0 - 1.1, 2.2, (dotA << 24) | 0xFFFFFF)
                } else {
                    cy := sp.y + sp.h * 0.5
                    bw := Min(96.0, sp.w * 0.24)
                    bx := sp.x + (sp.w - bw) * 0.5
                    RysujZaokraglonyRect(pG, bx - 3.0, cy - 4.5, bw + 6.0, 9.0, 4.5, (glowA << 24) | (pal.accent2 & 0xFFFFFF), 0, 0)
                    RysujZaokraglonyGradientRect(pG, bx, cy - 2.0, bw, 4.0, 2.0,
                        (barA << 24) | (pal.accent1 & 0xFFFFFF), (barA << 24) | (pal.accent2 & 0xFFFFFF), 0, 0)
                    Loop 3
                        WypelnijKolo(pG, bx + bw * 0.5 + (A_Index - 2) * 7.0 - 1.1, cy - 1.1, 2.2, (dotA << 24) | 0xFFFFFF)
                }
                break
            }
        }
    }

    ; 10. STOPKA
    killOpis := optZapamietajStan ? "KILL: zamknij i zapisz stan" : "KILL: zamknij i zresetuj do Y"
    RysujTekst(pG, "Minimalizuj: pasek zadań  •  Maksymalizuj: pełny ekran / 2× klik  •  Tło: praca w tle  •  " killOpis "  •  Pokaż okno: Ctrl+Alt+N",
        16, ui.footY, uiW - 32, 18, czcionki["tiny"], 0x99CBD5E1, formaty["center"])

    ; 11. SZKLANE OKNO MODALNE GDI+ (KREATOR MOTYWU LUB EDYTOR KAFELKÓW)
    if (modalTryb != "" && modalAnim > 0.005)
        RysujModalOverlay(pG, pal, pulse, mixA)

    ; 12. ANIMACJA KLIKNIĘCIA (PODWÓJNA FALA LIQUID GLASS RIPPLE)
    if (clickPulse > 0.01) {
        cpE := 1.0 - (1.0 - clickPulse) ** 2
        rRad1 := 7.0 + (1.0 - cpE) * 36.0
        rAlfa1 := Round(clickPulse * 118)
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (rAlfa1 << 24) | (pal.accent3 & 0xFFFFFF))
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.7 * clickPulse + 0.5)
        DllCall(fnDrawEllipse, "ptr", pG, "ptr", pSharedPen,
            "float", clickX - rRad1, "float", clickY - rRad1, "float", rRad1 * 2, "float", rRad1 * 2)

        rRad2 := 4.0 + (1.0 - cpE) * 20.0
        rAlfa2 := Round(clickPulse * 72)
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (rAlfa2 << 24) | 0xFFFFFF)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.1 * clickPulse + 0.3)
        DllCall(fnDrawEllipse, "ptr", pG, "ptr", pSharedPen,
            "float", clickX - rRad2, "float", clickY - rRad2, "float", rRad2 * 2, "float", rRad2 * 2)
    }

    if (!trybSzybki && oknoOtwarte && !oknoZminimalizowane) {
        hdc := DllCall(fnGetDC, "ptr", okno.Hwnd, "ptr")
        if hdc {
            DllCall(fnBitBlt, "ptr", hdc, "int", 0, "int", 0, "int", physW, "int", physH,
                "ptr", memDC, "int", 0, "int", 0, "uint", 0x00CC0020)
            DllCall(fnReleaseDC, "ptr", okno.Hwnd, "ptr", hdc)
        }
    }
    } finally {
        renderWToku := false
        Critical("Off")
    }
}

RysujModalOverlay(g, pal, pulse, mixA) {
    global modalTryb, modalAnim, modalHoverAnim, modalHitboxes, modalCardRect, modalSwatches, modalDuety
    global uiW, uiH, czcionki, formaty
    global modC1, modC2, modAnimC1, modAnimC2, modStyl, modPrzezr, modAnimPrzezr, przeciaganyModPrzezr, modPrzezrTrack
    global pSharedPen, fnSetPenColor, fnSetPenWidth, fnDrawLine

    eased := 1.0 - (1.0 - Clamp(modalAnim, 0.0, 1.0)) ** 3
    slideY := (modalTryb = "ai" || modalTryb = "aiKey") ? 0.0 : ((1.0 - eased) * 14.0)
    hovOf := (id) => modalHoverAnim.Has(id) ? modalHoverAnim[id] : 0.0

    bgA := Round((modalTryb = "ai" || modalTryb = "aiKey" ? 214 : 178) * eased)
    RysujZaokraglonyRect(g, -4, -4, uiW + 8, uiH + 8, 0, (bgA << 24) | 0x040611, 0, 0)

    hbs := []

    if (modalTryb = "motyw") {
        c1 := modAnimC1
        c2 := modAnimC2
        pvPal := ZbudujPaleteWlasna(c1, c2, modStyl, modPrzezr)

        mw := 596.0, mh := 582.0
        mx := (uiW - mw) * 0.5
        my := (uiH - mh) * 0.5 + slideY
        modalCardRect := { x: mx, y: my, w: mw, h: mh }

        bdrCol := MieszajKolor(c1, c2, mixA)
        RysujZewnetrznaPoswiateKarty(g, mx, my, mw, mh, 22, bdrCol, 0.68 * eased)
        RysujZaokraglonyRect(g, mx - 8, my - 4, mw + 16, mh + 18, 26, (Round(108 * eased) << 24) | 0x000000, 0, 0)
        RysujZaokraglonyGradientRect(g, mx, my, mw, mh, 22,
            (Round(244 * eased) << 24) | (pvPal.bg1 & 0xFFFFFF),
            (Round(244 * eased) << 24) | (pvPal.bg2 & 0xFFFFFF),
            (Round(195 * eased) << 24) | (bdrCol & 0xFFFFFF), 1.45)

        WypelnijKolo(g, mx + 24, my + 24, 11, c1)
        WypelnijKolo(g, mx + 33, my + 24, 11, c2)
        RysujTekst(g, "Kreator własnego motywu", mx + 52, my + 16, 420, 26, czcionki["cardH"], 0xFFFFFFFF, formaty["leftM"])
        RysujTekst(g, "Dopasuj 2 akcenty, styl głębi lub wylosuj duet — cała aplikacja zmienia się na żywo", mx + 52, my + 40, 480, 16, czcionki["tiny"], 0xFF94A3B8, formaty["leftM"])

        hCl := hovOf("mBtnClose")
        RysujZaokraglonyRect(g, mx + mw - 46, my + 18, 28, 28, 14,
            MieszajKolor(pvPal.glassBg, 0xCCF43F5E, hCl), MieszajKolor(0x48FFFFFF, 0xE5FFFFFF, hCl), 1.0)
        RysujTekst(g, "✕", mx + mw - 46, my + 18, 28, 28, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mBtnClose", x: mx + mw - 46, y: my + 18, w: 28, h: 28 })

        pvX := mx + 24, pvY := my + 66, pvW := mw - 48, pvH := 86
        RysujZaokraglonyGradientRect(g, pvX, pvY, pvW, pvH, 16, pvPal.bg1, pvPal.bg2, (0x66 << 24) | (bdrCol & 0xFFFFFF), 1.1)

        RysujZaokraglonyGradientRect(g, pvX + 12,  pvY + 10, 126, 40, 11, pvPal.y1a, pvPal.y2b, (0x98 << 24) | (pvPal.yAccent & 0xFFFFFF), 1.0)
        WypelnijKolo(g, pvX + 20, pvY + 26, 6, pvPal.yAccent)
        RysujTekst(g, "Karta Y", pvX + 30, pvY + 10, 96, 40, czcionki["pill"], 0xFFFFFFFF, formaty["leftM"])

        RysujZaokraglonyGradientRect(g, pvX + 144, pvY + 10, 126, 40, 11, pvPal.r1a, pvPal.r2b, (0x98 << 24) | (pvPal.rAccent & 0xFFFFFF), 1.0)
        WypelnijKolo(g, pvX + 152, pvY + 26, 6, pvPal.rAccent)
        RysujTekst(g, "Karta R", pvX + 162, pvY + 10, 96, 40, czcionki["pill"], 0xFFFFFFFF, formaty["leftM"])

        RysujZaokraglonyGradientRect(g, pvX + 12, pvY + 55, 258, 22, 10, pvPal.l1a, pvPal.l2b, (0x98 << 24) | (pvPal.lAccent & 0xFFFFFF), 1.0)
        WypelnijKolo(g, pvX + 20, pvY + 63, 5.5, pvPal.lAccent)
        RysujTekst(g, "Karta L  •  Spójna triada motywu", pvX + 30, pvY + 55, 232, 22, czcionki["tiny"], 0xFFF8FAFC, formaty["leftM"])

        RysujZaokraglonyGradientRect(g, pvX + 282, pvY + 11, 152, 24, 12, c1, c2, 0x80FFFFFF, 1.0)
        RysujTekst(g, "#" ArgbNaHex6(modC1) " → #" ArgbNaHex6(modC2), pvX + 282, pvY + 11, 152, 24, czcionki["monoBold"], 0xFFFFFFFF, formaty["center"])

        hCp := hovOf("mHexCopy")
        RysujZaokraglonyRect(g, pvX + 438, pvY + 11 - 1.0 * hCp, 48, 24, 12,
            MieszajKolor(pvPal.glassBg, (0xB0 << 24) | (c1 & 0xFFFFFF), hCp), MieszajKolor(0x48FFFFFF, 0xE5FFFFFF, hCp), 0.95)
        RysujTekst(g, "Kopiuj", pvX + 438, pvY + 11 - 1.0 * hCp, 48, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mHexCopy", x: pvX + 438, y: pvY + 11, w: 48, h: 24 })

        hPs := hovOf("mHexPaste")
        RysujZaokraglonyRect(g, pvX + 490, pvY + 11 - 1.0 * hPs, 48, 24, 12,
            MieszajKolor(pvPal.glassBg, (0xB0 << 24) | (c2 & 0xFFFFFF), hPs), MieszajKolor(0x48FFFFFF, 0xE5FFFFFF, hPs), 0.95)
        RysujTekst(g, "Wklej", pvX + 490, pvY + 11 - 1.0 * hPs, 48, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mHexPaste", x: pvX + 490, y: pvY + 11, w: 48, h: 24 })

        RysujTekst(g, "Intensywność:", pvX + 282, pvY + 42, 254, 14, czcionki["tiny"], 0xFF94A3B8, formaty["leftM"])
        static stylNazwy := ["Subtelny", "Zrównoważony", "Żywy"]
        stW := 82, stGap := 4
        for idxS, sNaz in stylNazwy {
            stx := pvX + 282 + (idxS - 1) * (stW + stGap)
            sty := pvY + 57
            sId := "mStyl" idxS
            hSt := hovOf(sId)
            aktSt := (modStyl = idxS)
            RysujZaokraglonyRect(g, stx, sty - 1.0 * hSt, stW, 21, 10,
                aktSt ? ((0xB8 << 24) | (c1 & 0xFFFFFF)) : MieszajKolor(pvPal.glassBg, (0x78 << 24) | (c2 & 0xFFFFFF), hSt),
                aktSt ? 0xE5FFFFFF : MieszajKolor(0x3CFFFFFF, 0xCCFFFFFF, hSt), 0.95)
            RysujTekst(g, sNaz, stx, sty - 1.0 * hSt, stW, 21, czcionki["tiny"], aktSt ? 0xFFFFFFFF : 0xFFCBD5E1, formaty["center"])
            hbs.Push({ id: sId, x: stx, y: sty, w: stW, h: 21 })
        }

        duY := my + 164
        RysujTekst(g, "Gotowe duety kolorystyczne (1 klik)", mx + 24, duY, 340, 18, czcionki["tiny"], 0xFFCBD5E1, formaty["leftM"])
        duW := 105, duGap := 6
        for i, d in modalDuety {
            row := (i <= 5) ? 0 : 1
            colIdx := Mod(i - 1, 5)
            dx := mx + 24 + colIdx * (duW + duGap)
            dy := duY + 22 + row * 31
            dId := "mDuet" i
            hD := hovOf(dId)
            aktD := ((modC1 & 0xFFFFFF) = (d.c1 & 0xFFFFFF) && (modC2 & 0xFFFFFF) = (d.c2 & 0xFFFFFF))
            RysujZaokraglonyGradientRect(g, dx, dy - 1.4 * hD, duW, 25, 12,
                MieszajKolor(aktD ? ((0xD4 << 24) | (d.c1 & 0xFFFFFF)) : pvPal.glassBg, (0xEE << 24) | (d.c1 & 0xFFFFFF), hD),
                MieszajKolor(aktD ? ((0xD4 << 24) | (d.c2 & 0xFFFFFF)) : pvPal.cardBg,  (0xEE << 24) | (d.c2 & 0xFFFFFF), hD),
                aktD ? 0xF5FFFFFF : MieszajKolor((0x52 << 24) | (d.c1 & 0xFFFFFF), 0xE8FFFFFF, hD), 1.0)
            WypelnijKolo(g, dx + 9,  dy + 9 - 1.4 * hD, 7, d.c1)
            WypelnijKolo(g, dx + 14, dy + 9 - 1.4 * hD, 7, d.c2)
            RysujTekst(g, d.nazwa, dx + 23, dy - 1.4 * hD, duW - 27, 25, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
            hbs.Push({ id: dId, x: dx, y: dy, w: duW, h: 25 })
        }

        s1Y := my + 260
        RysujTekst(g, "Akcent 1 (główny)", mx + 24, s1Y, 146, 22, czcionki["pill"], 0xFFF8FAFC, formaty["leftM"])
        RysujZaokraglonyRect(g, mx + 162, s1Y + 2, 72, 18, 9, (0x45 << 24) | (c1 & 0xFFFFFF), (0x99 << 24) | (c1 & 0xFFFFFF), 0.9)
        RysujTekst(g, "#" ArgbNaHex6(modC1), mx + 162, s1Y + 2, 72, 18, czcionki["monoBold"], 0xFFFFFFFF, formaty["center"])

        hP1 := hovOf("mPickC1")
        RysujZaokraglonyGradientRect(g, mx + mw - 144, s1Y - 1.2 * hP1, 120, 24, 12,
            MieszajKolor(pvPal.glassBg, (0xCC << 24) | (c1 & 0xFFFFFF), hP1),
            MieszajKolor(pvPal.cardBg,  (0xCC << 24) | (c2 & 0xFFFFFF), hP1),
            MieszajKolor(pvPal.cardBorder, 0xF0FFFFFF, hP1), 1.0)
        RysujTekst(g, "Paleta własna...", mx + mw - 144, s1Y - 1.2 * hP1, 120, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mPickC1", x: mx + mw - 144, y: s1Y, w: 120, h: 24 })

        swStartX := mx + 24 + Round((548 - (12 * 28 + 11 * 17)) * 0.5)
        for i, col in modalSwatches {
            sx := swStartX + (i - 1) * 45
            sy := s1Y + 32
            swId := "mC1_" i
            hS := hovOf(swId)
            aktS := ((modC1 & 0xFFFFFF) = (col & 0xFFFFFF))
            grow := hS * 2.2
            if (aktS || hS > 0.03)
                WypelnijKolo(g, sx - 4 - grow, sy - 4 - grow, 36 + grow * 2, (Round(aktS ? 128 : 95 * hS) << 24) | (col & 0xFFFFFF))
            WypelnijKolo(g, sx - grow * 0.5, sy - grow * 0.5, 28 + grow, col)
            if aktS
                RysujZaokraglonyRect(g, sx - 2, sy - 2, 32, 32, 16, 0, 0xFFFFFFFF, 2.0)
            hbs.Push({ id: swId, x: sx - 4, y: sy - 4, w: 36, h: 36 })
        }

        s2Y := my + 344
        RysujTekst(g, "Akcent 2 (drugi)", mx + 24, s2Y, 146, 22, czcionki["pill"], 0xFFF8FAFC, formaty["leftM"])
        RysujZaokraglonyRect(g, mx + 162, s2Y + 2, 72, 18, 9, (0x45 << 24) | (c2 & 0xFFFFFF), (0x99 << 24) | (c2 & 0xFFFFFF), 0.9)
        RysujTekst(g, "#" ArgbNaHex6(modC2), mx + 162, s2Y + 2, 72, 18, czcionki["monoBold"], 0xFFFFFFFF, formaty["center"])

        hP2 := hovOf("mPickC2")
        RysujZaokraglonyGradientRect(g, mx + mw - 144, s2Y - 1.2 * hP2, 120, 24, 12,
            MieszajKolor(pvPal.glassBg, (0xCC << 24) | (c2 & 0xFFFFFF), hP2),
            MieszajKolor(pvPal.cardBg,  (0xCC << 24) | (c1 & 0xFFFFFF), hP2),
            MieszajKolor(pvPal.cardBorder, 0xF0FFFFFF, hP2), 1.0)
        RysujTekst(g, "Paleta własna...", mx + mw - 144, s2Y - 1.2 * hP2, 120, 24, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mPickC2", x: mx + mw - 144, y: s2Y, w: 120, h: 24 })

        for i, col in modalSwatches {
            sx := swStartX + (i - 1) * 45
            sy := s2Y + 32
            swId := "mC2_" i
            hS := hovOf(swId)
            aktS := ((modC2 & 0xFFFFFF) = (col & 0xFFFFFF))
            grow := hS * 2.2
            if (aktS || hS > 0.03)
                WypelnijKolo(g, sx - 4 - grow, sy - 4 - grow, 36 + grow * 2, (Round(aktS ? 128 : 95 * hS) << 24) | (col & 0xFFFFFF))
            WypelnijKolo(g, sx - grow * 0.5, sy - grow * 0.5, 28 + grow, col)
            if aktS
                RysujZaokraglonyRect(g, sx - 2, sy - 2, 32, 32, 16, 0, 0xFFFFFFFF, 2.0)
            hbs.Push({ id: swId, x: sx - 4, y: sy - 4, w: 36, h: 36 })
        }

        ; Sekcja: Przezroczystość okna i szkła (0% – 55%, podgląd na żywo!)
        pRowY := my + 428
        RysujTekst(g, "Przezroczystość okna i szkła", mx + 24, pRowY, 210, 22, czcionki["pill"], 0xFFF8FAFC, formaty["leftM"])
        pBadgeTxt := (modPrzezr = 0) ? "0% (pełne)" : (modPrzezr "%")
        pBadgeW := (modPrzezr = 0) ? 78 : 48
        RysujZaokraglonyRect(g, mx + 236, pRowY + 2, pBadgeW, 18, 9, (0x45 << 24) | (c2 & 0xFFFFFF), (0x99 << 24) | (c2 & 0xFFFFFF), 0.9)
        RysujTekst(g, pBadgeTxt, mx + 236, pRowY + 2, pBadgeW, 18, czcionki["monoBold"], 0xFFFFFFFF, formaty["center"])

        ; Przyciski - / + po prawej stronie wiersza
        hPDec := hovOf("mPrzezrDec")
        RysujZaokraglonyRect(g, mx + mw - 78, pRowY, 24, 22, 11,
            MieszajKolor(pvPal.glassBg, (0xB0 << 24) | (c1 & 0xFFFFFF), hPDec), MieszajKolor(pvPal.cardBorder, 0xF0FFFFFF, hPDec), 0.95)
        RysujTekst(g, "-", mx + mw - 78, pRowY, 24, 22, czcionki["pill"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mPrzezrDec", x: mx + mw - 78, y: pRowY, w: 24, h: 22 })

        hPInc := hovOf("mPrzezrInc")
        RysujZaokraglonyRect(g, mx + mw - 48, pRowY, 24, 22, 11,
            MieszajKolor(pvPal.glassBg, (0xB0 << 24) | (c2 & 0xFFFFFF), hPInc), MieszajKolor(pvPal.cardBorder, 0xF0FFFFFF, hPInc), 0.95)
        RysujTekst(g, "+", mx + mw - 48, pRowY, 24, 22, czcionki["pill"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mPrzezrInc", x: mx + mw - 48, y: pRowY, w: 24, h: 22 })

        ; Interaktywny suwak Liquid Glass (0% .. 55%)
        trackX := mx + 28.0, trackY := pRowY + 34.0, trackW := mw - 56.0
        modPrzezrTrack := { x: trackX, w: trackW }
        pFrac := Clamp(modAnimPrzezr / 55.0, 0.0, 1.0)
        hPSl := Max(hovOf("mPrzezrSlider"), przeciaganyModPrzezr ? 1.0 : 0.0)
        RysujZaokraglonyRect(g, trackX, trackY, trackW, 6.0, 3.0, pvPal.trackBg, 0x2EFFFFFF, 0.8)
        Loop 5 {
            tkX := trackX + trackW * ((A_Index * 10.0) / 55.0)
            WypelnijKolo(g, tkX - 1.3, trackY + 1.7, 2.6, (modAnimPrzezr >= A_Index * 10.0 - 0.5) ? 0xCCFFFFFF : 0x5594A3B8)
        }
        if (pFrac > 0.008)
            RysujZaokraglonyGradientRect(g, trackX, trackY, Max(8.0, trackW * pFrac), 6.0, 3.0, c1, c2, 0, 0)
        knX := trackX + trackW * pFrac
        gEx := hPSl * 2.5 + (przeciaganyModPrzezr ? 2.0 : 0.0)
        WypelnijKolo(g, knX - 9.0 - gEx, trackY - 6.0 - gEx, 18.0 + gEx * 2.0, (Min(170, Round(62 + 65 * hPSl)) << 24) | (c2 & 0xFFFFFF))
        WypelnijKolo(g, knX - 6.5, trackY - 3.5, 13.0, 0xFFFFFFFF)
        WypelnijKolo(g, knX - 2.3, trackY + 0.7, 4.6, c1)
        hbs.Push({ id: "mPrzezrSlider", x: trackX - 10, y: trackY - 11, w: trackW + 20, h: 28 })

        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (0x2E << 24) | (pvPal.accent3 & 0xFFFFFF))
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.0)
        DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", mx + 24, "float", my + 504, "float", mx + mw - 24, "float", my + 504)

        ftY := my + 524
        hRn := hovOf("mRand")
        RysujZaokraglonyGradientRect(g, mx + 24, ftY - 1.4 * hRn, 96, 34, 17,
            MieszajKolor(pvPal.glassBg, (0xC0 << 24) | (c1 & 0xFFFFFF), hRn),
            MieszajKolor(pvPal.cardBg,  (0xC0 << 24) | (c2 & 0xFFFFFF), hRn),
            MieszajKolor(pvPal.cardBorder, 0xF0FFFFFF, hRn), 1.0)
        RysujTekst(g, "✦ Losuj", mx + 24, ftY - 1.4 * hRn, 96, 34, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mRand", x: mx + 24, y: ftY, w: 96, h: 34 })

        hSw := hovOf("mSwap")
        RysujZaokraglonyRect(g, mx + 126, ftY - 1.4 * hSw, 82, 34, 17,
            MieszajKolor(pvPal.glassBg, (0xAA << 24) | (c2 & 0xFFFFFF), hSw),
            MieszajKolor(pvPal.cardBorder, 0xEBFFFFFF, hSw), 1.0)
        RysujTekst(g, "⇄ Zamień", mx + 126, ftY - 1.4 * hSw, 82, 34, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: "mSwap", x: mx + 126, y: ftY, w: 82, h: 34 })

        hRs := hovOf("mReset")
        RysujZaokraglonyRect(g, mx + 214, ftY - 1.4 * hRs, 74, 34, 17,
            MieszajKolor(pvPal.glassBg, 0x88334155, hRs),
            MieszajKolor(pvPal.cardBorder, 0xD8FFFFFF, hRs), 1.0)
        RysujTekst(g, "↺ Reset", mx + 214, ftY - 1.4 * hRs, 74, 34, czcionki["tiny"], 0xFFE2E8F0, formaty["center"])
        hbs.Push({ id: "mReset", x: mx + 214, y: ftY, w: 74, h: 34 })

        hAn := hovOf("mCancel")
        RysujZaokraglonyRect(g, mx + mw - 294, ftY - 1.4 * hAn, 96, 34, 17,
            MieszajKolor(pvPal.glassBg, 0x99283254, hAn), MieszajKolor(0x44FFFFFF, 0xCCFFFFFF, hAn), 1.0)
        RysujTekst(g, "Anuluj", mx + mw - 294, ftY - 1.4 * hAn, 96, 34, czcionki["pillNorm"], 0xFFE2E8F0, formaty["center"])
        hbs.Push({ id: "mCancel", x: mx + mw - 294, y: ftY, w: 96, h: 34 })

        hSv := hovOf("mSave")
        RysujZaokraglonyGradientRect(g, mx + mw - 190, ftY - 1.6 * hSv, 166, 34, 17,
            MieszajKolor(c1, 0xFFFFFFFF, hSv * 0.16),
            MieszajKolor(c2, 0xFFFFFFFF, hSv * 0.16), 0xB8FFFFFF, 1.1)
        RysujTekst(g, "Zapisz motyw Własny", mx + mw - 190, ftY - 1.6 * hSv, 166, 34, czcionki["pill"], 0xFFFFFFFF, formaty["center"])
        hbs.Push({ id: "mSave", x: mx + mw - 190, y: ftY, w: 166, h: 34 })
    } else if (modalTryb = "ai") {
        RysujModalAI(g, pal, pulse, mixA, eased, hovOf, hbs)
    } else if (modalTryb = "aiKey") {
        RysujModalKluczAI(g, pal, pulse, mixA, eased, hovOf, hbs)
    } else if (modalTryb = "changelog") {
        RysujModalChangelog(g, pal, pulse, mixA, eased, hovOf, hbs)
    }

    modalHitboxes := hbs
}

RysujPresetStrony(g, x, y, w, h, presetObj, aktAnim, hov, pal, pulse := 0.5) {
    global czcionki, formaty
    tekst := presetObj.nazwa
    c1 := presetObj.c1
    c2 := presetObj.c2
    dotBase := MieszajKolor(c1, 0xFFFFFFFF, 0.25)
    akt := Clamp(aktAnim, 0.0, 1.0)
    ly := y - 1.6 * hov - 0.8 * akt

    idleC1 := MieszajKolor(0x740C122D, (0x84 << 24) | (c1 & 0xFFFFFF), hov * 0.62)
    idleC2 := MieszajKolor(0x74111838, (0x84 << 24) | (c2 & 0xFFFFFF), hov * 0.62)
    actC1 := MieszajKolor((0xE2 << 24) | (c1 & 0xFFFFFF), (0xFA << 24) | (c1 & 0xFFFFFF), hov)
    actC2 := MieszajKolor((0xE2 << 24) | (c2 & 0xFFFFFF), (0xFA << 24) | (c2 & 0xFFFFFF), hov)

    fill1 := MieszajKolor(idleC1, actC1, akt)
    fill2 := MieszajKolor(idleC2, actC2, akt)
    idleBdr := MieszajKolor((0x44 << 24) | (c1 & 0xFFFFFF), (0xC8 << 24) | (dotBase & 0xFFFFFF), hov)
    bdr := MieszajKolor(idleBdr, MieszajKolor(0xD8FFFFFF, 0xFFFFFFFF, hov), akt)

    if (akt > 0.02 || hov > 0.02)
        RysujZaokraglonyGradientRect(g, x, ly, w, h, 12, fill1, fill2, bdr, 1.0 + 0.2 * akt)
    else
        RysujZaokraglonyRect(g, x, ly, w, h, 12, idleC1, bdr, 1.0)


    dotX := x + 10.0
    dotY := ly + (h - 5.5) * 0.5
    if (akt > 0.15) {
        WypelnijKolo(g, dotX - 2.0 - 1.2 * pulse, dotY - 2.0 - 1.2 * pulse, 9.5 + 2.4 * pulse,
            (Round((36 + 44 * pulse) * akt) << 24) | 0xFFFFFF)
    }
    dotCol := MieszajKolor((Round(145 + 110 * hov) << 24) | (dotBase & 0xFFFFFF), 0xFFFFFFFF, akt)
    WypelnijKolo(g, dotX, dotY, 5.5, dotCol)

    txtCol := MieszajKolor(MieszajKolor(0xFFB6C4DB, 0xFFFFFFFF, hov), 0xFFFFFFFF, akt)
    RysujTekst(g, tekst, x + 16, ly, w - 20, h, czcionki["tiny"], txtCol, formaty["center"])
}

RysujMiniPrzycisk(g, x, y, w, h, tekst, hov, pal := 0, akcent := 0) {
    global czcionki, formaty
    if !IsObject(pal)
        pal := PobierzAktywnaPalete()
    kolAkc := (akcent != 0) ? akcent : pal.accent1
    ly := y - 1.3 * hov
    if (hov > 0.02) {
        RysujZaokraglonyGradientRect(g, x, ly, w, h, 9,
            MieszajKolor(pal.glassBg, (0xC0 << 24) | (kolAkc & 0xFFFFFF), hov),
            MieszajKolor(pal.cardBg,  (0xC0 << 24) | (pal.accent1 & 0xFFFFFF), hov),
            MieszajKolor((0x52 << 24) | (kolAkc & 0xFFFFFF), 0xECFFFFFF, hov), 1.0)
    } else {
        RysujZaokraglonyRect(g, x, ly, w, h, 9, pal.glassBg, (0x52 << 24) | (kolAkc & 0xFFFFFF), 1.0)
    }
    RysujTekst(g, tekst, x, ly, w, h, czcionki["pill"], 0xFFF8FAFC, formaty["center"])
}

RysujMiniPigulkeNav(g, x, y, w, h, tekst, tVal, hov, kolorAkcent := 0xFF8B5CF6, kolorOff := 0x2E1E1B4B) {
    global czcionki, formaty
    t := Clamp(tVal, 0.0, 1.0)
    ly := y - 1.1 * hov
    offFill := (0x46 << 24) | (kolorOff & 0xFFFFFF)
    onFill := (0x5A << 24) | (kolorAkcent & 0xFFFFFF)
    hovFill := (0x98 << 24) | (kolorAkcent & 0xFFFFFF)
    bazaFill := MieszajKolor(offFill, onFill, t)
    bdr := MieszajKolor((Round(t * 72) << 24) | (kolorAkcent & 0xFFFFFF), 0xB8FFFFFF, hov)
    RysujZaokraglonyRect(g, x, ly, w, h, h / 2, MieszajKolor(bazaFill, hovFill, hov), bdr, (t > 0.05 || hov > 0.05) ? 0.95 : 0)
    if (t > 0.08)
        WypelnijKolo(g, x + 6.5, ly + (h - 12) / 2, 12, (Round(78 * t) << 24) | (kolorAkcent & 0xFFFFFF))
    WypelnijKolo(g, x + 9, ly + (h - 7) / 2, 7, MieszajKolor(0xFF64748B, kolorAkcent, t))
    RysujTekst(g, tekst, x + 17, ly, w - 20, h, czcionki["tiny"],
        MieszajKolor(0xFF94A3B8, 0xFFFFFFFF, Max(t, hov * 0.8)), formaty["center"])
}

RysujWierszOpcjiKompakt(g, x, y, w, h, etykieta, postep, hov, pal, vel := 0.0, prawyMarg := 0) {
    global czcionki, formaty
    ly := y - 1.0 * hov
    fill := MieszajKolor((0x5C << 24) | (pal.glassBg & 0xFFFFFF), (0x72 << 24) | (pal.accent1 & 0xFFFFFF), hov)
    border := MieszajKolor((0x38 << 24) | (pal.cardBorder & 0xFFFFFF), (0xB8 << 24) | (pal.accent3 & 0xFFFFFF), Max(hov, postep * 0.45))
    RysujZaokraglonyRect(g, x, ly, w, h, 10, fill, border, 1.0)
    RysujSuwak(g, x + 7, ly + 6, 34, 18, postep, pal.toggleOn, pal.trackBg, vel)
    RysujTekst(g, etykieta, x + 48, ly, Max(24, w - 54 - prawyMarg), h, czcionki["tiny"],
        MieszajKolor(0xFF94A3B8, 0xFFF8FAFC, Max(postep, hov * 0.65)), formaty["leftM"])
}

RysujSuwak(g, x, y, w, h, postep, kolorOn, kolorOff, vel := 0.0) {
    clamped := Clamp(postep, 0.0, 1.0)
    if (clamped > 0.05) {
        glowA := Round(40 * clamped)
        RysujZaokraglonyRect(g, x - 2.5, y - 2.2, w + 5.0, h + 4.4, (h + 4.4) / 2, (glowA << 24) | (kolorOn & 0xFFFFFF), 0, 0)
    }
    tlo := MieszajKolor(kolorOff, kolorOn, clamped)
    bdr := MieszajKolor(0x4EFFFFFF, 0xB8FFFFFF, clamped)
    RysujZaokraglonyRect(g, x, y, w, h, h / 2, tlo, bdr, 1.0)

    srednica := h - 6
    stretch := Min(7.0, Abs(vel) * 1.25)
    knobW := srednica + stretch
    knobX := Clamp(x + 3 + (w - knobW - 6) * postep, x + 2, x + w - knobW - 2)
    ruch := Sin(clamped * 3.14159)
    if (ruch > 0.05 || stretch > 0.4) {
        WypelnijKolo(g, knobX - 3, y, srednica + 6, (Round(Min(128, ruch * 98 + stretch * 16)) << 24) | 0xFFFFFF)
    }
    if (stretch <= 0.15) {
        WypelnijKolo(g, knobX, y + 4, srednica, 0x36000000)
        WypelnijKolo(g, knobX, y + 3, srednica, 0xFFFFFFFF)
    } else {
        RysujZaokraglonyRect(g, knobX, y + 4, knobW, srednica, srednica / 2, 0x36000000, 0, 0)
        RysujZaokraglonyRect(g, knobX, y + 3, knobW, srednica, srednica / 2, 0xFFFFFFFF, 0, 0)
    }
}

RysujFaleMotywu(g, x, baseY, w, faza, aurFaza, pal) {
    global pSharedPen, fnSetPenColor, fnSetPenWidth, fnDrawBezier
    mix := 0.5 + 0.5 * Sin(aurFaza)
    colA := MieszajKolor(pal.wave1, pal.wave2, mix)
    colB := MieszajKolor(pal.wave2, pal.wave1, mix)
    Loop 7 {
        i := A_Index - 1
        off := i * 5.0
        amp1 := 15 * Sin(faza + i * 0.40)
        amp2 := 17 * Cos(faza * 0.80 + i * 0.46)
        kolor := (i = 3) ? pal.waveCore : ((Mod(i, 2) = 0) ? colA : colB)
        grubosc := (i = 3) ? 1.85 : 1.25
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", kolor)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", grubosc)
        DllCall(fnDrawBezier, "ptr", g, "ptr", pSharedPen,
            "float", x,            "float", baseY + 12 + off,
            "float", x + w * 0.30, "float", baseY - 16 + amp1 + off * 0.52,
            "float", x + w * 0.70, "float", baseY + 20 + amp2 + off * 0.42,
            "float", x + w,        "float", baseY - 4 + off * 0.72)
    }
}

; ============================================================
; NARZĘDZIA GDI+
; ============================================================
UtworzCzcionke(pFam, rozmiar, styl) {
    pFont := 0
    st := DllCall("gdiplus\GdipCreateFont", "ptr", pFam, "float", rozmiar, "int", styl, "int", 2, "ptr*", &pFont)
    if ((st != 0 || !pFont) && styl != 0)
        DllCall("gdiplus\GdipCreateFont", "ptr", pFam, "float", rozmiar, "int", 0, "int", 2, "ptr*", &pFont)
    return pFont
}

UtworzFormat(hAlign, vAlign, noWrap := true) {
    pFmt := 0
    flags := noWrap ? 0x1000 : 0 ; 0x1000 = StringFormatFlagsNoWrap (zero obcinania pionowego!)
    DllCall("gdiplus\GdipCreateStringFormat", "int", flags, "int", 0, "ptr*", &pFmt)
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", pFmt, "int", hAlign)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", pFmt, "int", vAlign)
    DllCall("gdiplus\GdipSetStringFormatTrimming", "ptr", pFmt, "int", 3)
    return pFmt
}

WypelnijSciezkeZaokraglona(pPath, x, y, w, h, r) {
    global fnResetPath, fnAddPathArc, fnClosePathFigure
    r := Max(0.5, Min(r, w * 0.5, h * 0.5))
    d := r * 2
    DllCall(fnResetPath, "ptr", pPath)
    DllCall(fnAddPathArc, "ptr", pPath, "float", x,         "float", y,         "float", d, "float", d, "float", 180, "float", 90)
    DllCall(fnAddPathArc, "ptr", pPath, "float", x + w - d, "float", y,         "float", d, "float", d, "float", 270, "float", 90)
    DllCall(fnAddPathArc, "ptr", pPath, "float", x + w - d, "float", y + h - d, "float", d, "float", d, "float", 0,   "float", 90)
    DllCall(fnAddPathArc, "ptr", pPath, "float", x,         "float", y + h - d, "float", d, "float", d, "float", 90,  "float", 90)
    DllCall(fnClosePathFigure, "ptr", pPath)
}

UtworzSciezkeZaokraglona(x, y, w, h, r) {
    pPath := 0
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &pPath)
    WypelnijSciezkeZaokraglona(pPath, x, y, w, h, r)
    return pPath
}

RysujZaokraglonyRect(g, x, y, w, h, r, fillARGB, borderARGB, borderW) {
    global pSharedPath, pSharedBrush, pSharedPen, fnSetSolidFillColor, fnFillPath, fnFillRect, fnSetPenColor, fnSetPenWidth, fnDrawPath
    if (r <= 0.5 && borderARGB = 0 && fnFillRect) {
        if (fillARGB != 0) {
            DllCall(fnSetSolidFillColor, "ptr", pSharedBrush, "uint", fillARGB)
            DllCall(fnFillRect, "ptr", g, "ptr", pSharedBrush, "float", x, "float", y, "float", w, "float", h)
        }
        return
    }
    WypelnijSciezkeZaokraglona(pSharedPath, x, y, w, h, r)
    if (fillARGB != 0) {
        DllCall(fnSetSolidFillColor, "ptr", pSharedBrush, "uint", fillARGB)
        DllCall(fnFillPath, "ptr", g, "ptr", pSharedBrush, "ptr", pSharedPath)
    }
    if (borderARGB != 0 && borderW > 0) {
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", borderARGB)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", borderW)
        DllCall(fnDrawPath, "ptr", g, "ptr", pSharedPen, "ptr", pSharedPath)
    }
}

RysujZaokraglonyGradientRect(g, x, y, w, h, r, c1, c2, borderARGB, borderW) {
    global pSharedPath, pSharedPen, gPt1Buf, gPt2Buf, fnCreateLineBrush, fnFillPath, fnDeleteBrush, fnSetPenColor, fnSetPenWidth, fnDrawPath
    if (w <= 0.5 || h <= 0.5)
        return
    WypelnijSciezkeZaokraglona(pSharedPath, x, y, w, h, r)
    NumPut("float", x, "float", y, gPt1Buf)
    NumPut("float", x + w, "float", y + h, gPt2Buf)
    pBrush := 0
    DllCall(fnCreateLineBrush, "ptr", gPt1Buf, "ptr", gPt2Buf, "uint", c1, "uint", c2, "int", 3, "ptr*", &pBrush)
    if pBrush {
        DllCall(fnFillPath, "ptr", g, "ptr", pBrush, "ptr", pSharedPath)
        DllCall(fnDeleteBrush, "ptr", pBrush)
    }

    if (borderARGB != 0 && borderW > 0) {
        DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", borderARGB)
        DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", borderW)
        DllCall(fnDrawPath, "ptr", g, "ptr", pSharedPen, "ptr", pSharedPath)
    }
}

WypelnijGradientProstokat(g, x, y, w, h, c1, c2, pionowo := true) {
    global gPt1Buf, gPt2Buf, fnCreateLineBrush, fnDeleteBrush
    if (w <= 0.5 || h <= 0.5)
        return
    NumPut("float", x, "float", y, gPt1Buf)
    NumPut("float", pionowo ? x : x + w, "float", pionowo ? y + h : y, gPt2Buf)
    pBrush := 0
    DllCall(fnCreateLineBrush, "ptr", gPt1Buf, "ptr", gPt2Buf, "uint", c1, "uint", c2, "int", 3, "ptr*", &pBrush)
    if pBrush {
        DllCall("gdiplus\GdipFillRectangle", "ptr", g, "ptr", pBrush, "float", x, "float", y, "float", w, "float", h)
        DllCall(fnDeleteBrush, "ptr", pBrush)
    }
}

RysujPoswiateRadialna(g, x, y, w, h, centerARGB, edgeARGB) {
    pPath := 0
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &pPath)
    if !pPath
        return
    DllCall("gdiplus\GdipAddPathEllipse", "ptr", pPath, "float", x, "float", y, "float", w, "float", h)
    pBrush := 0
    DllCall("gdiplus\GdipCreatePathGradientFromPath", "ptr", pPath, "ptr*", &pBrush)
    if pBrush {
        DllCall("gdiplus\GdipSetPathGradientCenterColor", "ptr", pBrush, "uint", centerARGB)
        sur := Buffer(4, 0), NumPut("uint", edgeARGB, sur, 0), cnt := 1
        DllCall("gdiplus\GdipSetPathGradientSurroundColorsWithCount", "ptr", pBrush, "ptr", sur, "int*", &cnt)
        DllCall("gdiplus\GdipFillEllipse", "ptr", g, "ptr", pBrush, "float", x, "float", y, "float", w, "float", h)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", pBrush)
    }
    DllCall("gdiplus\GdipDeletePath", "ptr", pPath)
}

WypelnijKolo(g, x, y, d, argb) {
    global pSharedBrush, fnSetSolidFillColor, fnFillEllipse
    DllCall(fnSetSolidFillColor, "ptr", pSharedBrush, "uint", argb)
    DllCall(fnFillEllipse, "ptr", g, "ptr", pSharedBrush, "float", x, "float", y, "float", d, "float", d)
}

RysujTekst(g, tekst, x, y, w, h, pFont, argb, pFmt) {
    global pSharedBrush, gRcBuf, fnSetSolidFillColor, fnDrawString
    NumPut("float", x, "float", y, "float", w, "float", h, gRcBuf)
    DllCall(fnSetSolidFillColor, "ptr", pSharedBrush, "uint", argb)
    DllCall(fnDrawString, "ptr", g, "wstr", tekst, "int", -1, "ptr", pFont, "ptr", gRcBuf, "ptr", pFmt, "ptr", pSharedBrush)
}

MieszajKolor(c1, c2, t) {
    if (t <= 0.001 || c1 = c2)
        return c1
    if (t >= 0.999)
        return c2
    a := Round(((c1 >> 24) & 0xFF) + (((c2 >> 24) & 0xFF) - ((c1 >> 24) & 0xFF)) * t)
    r := Round(((c1 >> 16) & 0xFF) + (((c2 >> 16) & 0xFF) - ((c1 >> 16) & 0xFF)) * t)
    g := Round(((c1 >> 8)  & 0xFF) + (((c2 >> 8)  & 0xFF) - ((c1 >> 8)  & 0xFF)) * t)
    b := Round((c1 & 0xFF) + ((c2 & 0xFF) - (c1 & 0xFF)) * t)
    return (a << 24) | (r << 16) | (g << 8) | b
}

Clamp(v, lo, hi) {
    return (v < lo) ? lo : ((v > hi) ? hi : v)
}


; ============================================================
; LOKALNY AUTO-UPDATER (OPCJA 2: FOLDER AKTUALIZACJI NA DYSKU)
; ============================================================
PorownajWersjeSemver(vA, vB) {
    a := StrSplit(Trim(vA), ".")
    b := StrSplit(Trim(vB), ".")
    ile := Max(a.Length, b.Length)
    Loop ile {
        sa := (A_Index <= a.Length) ? RegExReplace(a[A_Index], "[^0-9].*", "") : ""
        sb := (A_Index <= b.Length) ? RegExReplace(b[A_Index], "[^0-9].*", "") : ""
        na := (sa != "") ? Integer(sa) : 0
        nb := (sb != "") ? Integer(sb) : 0
        if (na > nb)
            return 1
        if (na < nb)
            return -1
    }
    return 0
}

WyciagnijWersjeZNazwy(nazwaPliku) {
    if RegExMatch(nazwaPliku, "i)v?(\d+\.\d+(?:\.\d+)?)", &m)
        return m[1]
    return ""
}

OdczytajWersjeZPlikuAhk(sciezka) {
    f := 0
    try {
        f := FileOpen(sciezka, "r", "UTF-8")
        if !f
            return ""
        t := f.Read(2500)
        if (!InStr(t, "#Requires AutoHotkey v2") || !InStr(t, "YT Nexus Hub"))
            return ""
        if RegExMatch(t, 'APP_VERSION\s*:=\s*"(\d+\.\d+(?:\.\d+)?)"', &m)
            return m[1]
    } finally {
        if f
            try f.Close()
    }
    return ""
}

OdczytajCzyEdycjaAdminAhk(sciezka) {
    f := 0
    try {
        f := FileOpen(sciezka, "r", "UTF-8")
        if !f
            return false
        t := f.Read(2500)
        if (!InStr(t, "#Requires AutoHotkey v2") || !InStr(t, "YT Nexus Hub"))
            return false
        return (RegExMatch(t, 'APP_EDITION\s*:=\s*"Admin"') != 0)
    } finally {
        if f
            try f.Close()
    }
    return false
}
UruchomNowszySkryptJesliIstnieje() {
    global APP_VERSION
    if !A_IsCompiled
        return false

    najWersja := APP_VERSION
    najPlik := ""
    foldery := [A_ScriptDir]
    lokalApp := EnvGet("LOCALAPPDATA") "\YT Nexus Hub"
    if (StrLower(lokalApp) != StrLower(A_ScriptDir) && DirExist(lokalApp))
        foldery.Push(lokalApp)

    for kat in foldery {
        kandydaci := [kat "\.nexus_core.ahk", kat "\YT_Nexus_Hub.ahk"]
        Loop Files, kat "\*nexus*.ahk" {
            kandydaci.Push(A_LoopFileFullPath)
        }
        for plik in kandydaci {
            if !FileExist(plik)
                continue
            ver := OdczytajWersjeZPlikuAhk(plik)
            if (ver != "" && PorownajWersjeSemver(ver, najWersja) > 0) {
                najWersja := ver
                najPlik := plik
            }
        }
    }

    if (najPlik = "")
        return false
    if (StrLower(najPlik) = StrLower(A_ScriptFullPath))
        return false

    argStr := ""
    for arg in A_Args {
        if (arg = "/tray" || arg = "-tray" || arg = "/reload" || arg = "-reload" || arg = "/install" || arg = "-install" || arg = "/pick-folder" || arg = "-pick-folder")
            argStr .= " " arg
    }
    try {
        Run('"' A_ScriptFullPath '" /script "' najPlik '"' argStr)
        return true
    }
    return false
}

ZnajdzAhk2Exe() {
    pfDir := (A_ProgramFiles != "") ? A_ProgramFiles : EnvGet("ProgramFiles")
    pf86Dir := EnvGet("ProgramFiles(x86)")
    localApp := EnvGet("LOCALAPPDATA")
    kandydaci := [
        pfDir "\AutoHotkey\Compiler\Ahk2Exe.exe",
        pf86Dir "\AutoHotkey\Compiler\Ahk2Exe.exe",
        localApp "\Programs\AutoHotkey\Compiler\Ahk2Exe.exe"
    ]
    for root in ["HKLM\SOFTWARE\AutoHotkey", "HKCU\SOFTWARE\AutoHotkey"] {
        try {
            dir := Trim(RegRead(root, "InstallDir"), '" \')
            if (dir != "")
                kandydaci.Push(dir "\Compiler\Ahk2Exe.exe")
        }
    }
    for p in kandydaci {
        if (p != "" && FileExist(p))
            return p
    }
    return ""
}

ZnajdzAutoHotkeyV2() {
    pfDir := (A_ProgramFiles != "") ? A_ProgramFiles : EnvGet("ProgramFiles")
    pf86Dir := EnvGet("ProgramFiles(x86)")
    localApp := EnvGet("LOCALAPPDATA")
    kandydaci := [
        pfDir "\AutoHotkey\v2\AutoHotkey64.exe",
        localApp "\Programs\AutoHotkey\v2\AutoHotkey64.exe",
        pf86Dir "\AutoHotkey\v2\AutoHotkey64.exe",
        pfDir "\AutoHotkey\v2\AutoHotkey32.exe",
        pf86Dir "\AutoHotkey\v2\AutoHotkey32.exe",
        localApp "\Programs\AutoHotkey\v2\AutoHotkey32.exe"
    ]
    for root in ["HKLM\SOFTWARE\AutoHotkey", "HKCU\SOFTWARE\AutoHotkey"] {
        try {
            dir := Trim(RegRead(root, "InstallDir"), '" \')
            if (dir != "") {
                kandydaci.Push(dir "\v2\AutoHotkey64.exe")
                kandydaci.Push(dir "\v2\AutoHotkey32.exe")
                kandydaci.Push(dir "\AutoHotkey64.exe")
            }
        }
    }
    try {
        cmd := RegRead("HKCR\AutoHotkeyScript\Shell\Open\Command", "")
        if RegExMatch(cmd, '"([^"]+\.exe)"', &m) {
            if InStr(StrLower(m[1]), "v2") || InStr(StrLower(m[1]), "autohotkey64")
                kandydaci.Push(m[1])
        }
    }
    for p in kandydaci {
        if (p != "" && FileExist(p))
            return p
    }
    return ""
}

CzyFolderZapisywalny(kat) {
    try {
        ; FILE_ATTRIBUTE_TEMPORARY (0x100) | FILE_FLAG_DELETE_ON_CLOSE (0x04000000) — jądro Windows usuwa plik atomowo przy zamknięciu uchwytu (ZERO śmieci .tmp!)
        testPlik := kat "\._ytnexus_probe_" A_TickCount
        hFile := DllCall("CreateFileW", "wstr", testPlik, "uint", 0x40000000, "uint", 7, "ptr", 0, "uint", 2, "uint", 0x04000100, "ptr", 0, "ptr")
        if (hFile && hFile != -1) {
            DllCall("CloseHandle", "ptr", hFile)
            return true
        }
    }
    return false
}

UtworzSkrotyAplikacji(celExe, celKat, argSkrot := "", czyAutostart := -1, ikona := "") {
    global optAutostart
    icoPlik := (ikona != "") ? ikona : celExe
    FileCreateShortcut(celExe, A_Desktop "\YT Nexus Hub.lnk", celKat, argSkrot, "YT Nexus Hub", icoPlik)
    smDir := A_Programs "\YT Nexus Hub"
    DirCreate(smDir)
    FileCreateShortcut(celExe, smDir "\YT Nexus Hub.lnk", celKat, argSkrot, "YT Nexus Hub", icoPlik)
    if (czyAutostart = -1)
        czyAutostart := optAutostart ? 1 : 0
    stLnk := A_Startup "\YT_Nexus_Hub.lnk"
    if (czyAutostart = 1) {
        stArg := (argSkrot != "") ? (argSkrot " /tray") : "/tray"
        FileCreateShortcut(celExe, stLnk, celKat, stArg, "YT Nexus Hub", icoPlik)
    } else if FileExist(stLnk) {
        try FileDelete(stLnk)
    }
    try DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0, "ptr", 0, "ptr", 0)
}

UruchomSkryptCleanupBat(komendy, mojPid := 0) {
    batPath := A_Temp "\YT_Nexus_Apply_" ProcessExist() "_" A_TickCount ".bat"
    if !CzyBezpiecznaSciezkaDlaBat(batPath)
        return false
    pidNum := RegExMatch(String(mojPid), "^\d+$") ? Integer(mojPid) : 0
    linie := "@echo off`r`nchcp 65001 >nul`r`nsetlocal DisableDelayedExpansion`r`n"
    if (pidNum > 0) {
        mojPid := pidNum
        linie .= "set /a _W=0`r`n"
        linie .= ":wait_pid`r`n"
        linie .= "tasklist /NH /FI `"PID eq " mojPid "`" /FO CSV 2>nul | findstr /C:`"\`"" mojPid "\`"`" >nul`r`n"
        linie .= "if errorlevel 1 goto :run_cmd`r`n"
        linie .= "set /a _W+=1`r`n"
        linie .= "if %_W% GEQ 20 goto :run_cmd`r`n"
        linie .= "ping -n 2 127.0.0.1 >nul`r`n"
        linie .= "goto :wait_pid`r`n"
        linie .= ":run_cmd`r`n"
        linie .= "ping -n 2 127.0.0.1 >nul`r`n"
    }
    for cmdLine in komendy {
        if (InStr(cmdLine, "`r") || InStr(cmdLine, "`n") || StrLen(cmdLine) > 4000)
            return false
        linie .= cmdLine "`r`n"
    }
    linie .= "(goto) 2>nul & del /F /Q `"%~f0`" >nul 2>&1`r`n"
    f := FileOpen(batPath, "w", "UTF-8-RAW")
    if !f
        return false
    try {
        f.Write(linie)
    } finally {
        try f.Close()
    }
    try {
        Run('cmd.exe /c "' batPath '"', , "Min")
        return true
    }
    try FileDelete(batPath)
    return false
}
NaprawSkrotyAplikacji() {
    global optAutostart
    hostExe := PobierzSciezkeHostExe()
    czyHostScript := CzyHostSkompilowany()
    celSciezka := (hostExe != "") ? hostExe : A_AhkPath
    celKat := (hostExe != "") ? RegExReplace(hostExe, "\\[^\\]+$") : A_ScriptDir
    icoLocal := FileExist(celKat "\yt_nexus.ico") ? (celKat "\yt_nexus.ico") : (FileExist(celKat "\yt_random.ico") ? (celKat "\yt_random.ico") : ZnajdzSciezkeIkonyAplikacji())
    ikona := (hostExe != "") ? hostExe : ((icoLocal != "") ? icoLocal : A_AhkPath)
    argSkrot := (hostExe != "") ? (czyHostScript ? BudujArgumentySkryptu(A_ScriptFullPath) : "") : ('"' A_ScriptFullPath '"')

    try {
        ; Pulpit
        FileCreateShortcut(celSciezka, A_Desktop "\YT Nexus Hub.lnk", celKat, argSkrot, "YT Nexus Hub", ikona)
        ; Menu Start
        smDir := A_Programs "\YT Nexus Hub"
        DirCreate(smDir)
        FileCreateShortcut(celSciezka, smDir "\YT Nexus Hub.lnk", celKat, argSkrot, "YT Nexus Hub", ikona)
        ; Usuń przestarzałe skróty do plików .bat z Menu Start (teraz wszystko jest w aplikacji!)
        try FileDelete(smDir "\Ustaw folder aktualizacji.lnk")
        try FileDelete(smDir "\Odinstaluj YT Nexus Hub.lnk")
        ; Autostart
        SynchronizujAutostart()
        try DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0, "ptr", 0, "ptr", 0)

        LogujZdarzenie("OK", "Zaktualizowano skróty (Pulpit, Menu Start" (optAutostart ? ", Autostart" : "") ")")
        UstawStatusBazy("Skróty na Pulpicie i w Menu Start zostały odświeżone", 0xFF34D399)
        SetTimer(OdswiezStatusBazy, -4000)
        PokazHUD("Odświeżono skróty aplikacji", 0xFF34D399)
    } catch as err {
        LogujZdarzenie("ERR", "Błąd tworzenia skrótów: " err.Message)
        PokazHUD("Nie udało się utworzyć skrótów", 0xFFF43F5E)
    }
}

OdinstalujAplikacjeZGUI() {
    global okno, skrotY, skrotR, skrotL, skrotStealth, regUstawienia, zapisanoPrzyWyjsciu
    odp := MsgBox("Czy na pewno chcesz całkowicie odinstalować YT Nexus Hub?`n`nZostaną usunięte: skróty (Pulpit, Menu Start, Autostart), ustawienia w rejestrze oraz folder aplikacji.", "Odinstaluj YT Nexus Hub", "YesNo Icon! 262144")
    if (odp != "Yes")
        return

    try Hotkey(BudujWzorzecHotkey(skrotY), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotR), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotL), "Off")
    try Hotkey(BudujWzorzecHotkey(skrotStealth), "Off")
    SetTimer(SprawdzAktualizacje, 0)
    SetTimer(SprawdzFolderAktualizacji, 0)
    AnulujZapytanieGitHubAsync()
    SetTimer(OdswiezStatusBazy, 0)
    SetTimer(ZapiszUstawienia, 0)

    try FileDelete(A_Desktop "\YT Nexus Hub.lnk")
    try FileDelete(EnvGet("USERPROFILE") "\Desktop\YT Nexus Hub.lnk")
    try FileDelete(A_Startup "\YT_Nexus_Hub.lnk")
    try DirDelete(A_Programs "\YT Nexus Hub", true)
    try RegDelete("HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "YT_Nexus_Hub")
    try RegDeleteKey(regUstawienia)

    zapisanoPrzyWyjsciu := true
    appDir := EnvGet("LOCALAPPDATA") "\YT Nexus Hub"
    hostExe := PobierzSciezkeHostExe()
    mojPid := ProcessExist()

    cmds := []
    if (DirExist(appDir) && CzyBezpiecznaSciezkaDlaBat(appDir))
        cmds.Push('rmdir /S /Q "' appDir '" >nul 2>&1')
    if (hostExe != "") {
        SplitPath(hostExe, , &hostDir)
        SplitPath(hostDir, &hostLeaf)
        if (StrLower(hostDir) != StrLower(appDir)
            && !CzyFolderInstalacjiNiebezpieczny(hostDir)
            && !InStr(StrLower(hostDir), "updates")
            && RegExMatch(hostLeaf, "i)^yt[ _-]nexus(?:[ _-]hub)?$")
            && CzyBezpiecznaSciezkaDlaBat(hostDir)
            && DirExist(hostDir))
            cmds.Push('rmdir /S /Q "' hostDir '" >nul 2>&1')
    }
    if (cmds.Length > 0)
        UruchomSkryptCleanupBat(cmds, mojPid)
    try okno.Hide()
    A_IconHidden := true
    ExitApp()
}

ZainstalujNatywnieZAhk() {
    appDir := EnvGet("LOCALAPPDATA") "\YT Nexus Hub"
    if (StrLower(RTrim(A_ScriptDir, "\")) = StrLower(RTrim(appDir, "\")))
        return false
    try {
        DirCreate(appDir)
        celAhk := appDir "\YT_Nexus_Hub.ahk"
        FileCopy(A_ScriptFullPath, celAhk, true)

        ; Zachowaj ikone, jesli lezy obok zrodla (normalizuj do yt_nexus.ico)
        for icoName in ["yt_nexus.ico", "yt_random.ico"] {
            if FileExist(A_ScriptDir "\" icoName) {
                try FileCopy(A_ScriptDir "\" icoName, appDir "\yt_nexus.ico", true)
                break
            }
        }

        ; Usun stary plik z kropka bez ukrytych atrybutow
        staryCore := appDir "\.nexus_core.ahk"
        if FileExist(staryCore) {
            try FileSetAttrib("-HS", staryCore)
            try FileDelete(staryCore)
        }

        ; Utworz domyslny folder aktualizacji i zapisz w rejestrze (tylko jesli brak wpisu)
        regKey := "HKCU\Software\YT_Nexus_Hub"
        curUpd := ""
        try curUpd := Trim(RegRead(regKey, "FolderAktualizacji"))
        if (curUpd = "") {
            defUpd := EnvGet("USERPROFILE") "\Downloads\YT Nexus Updates"
            try DirCreate(defUpd)
            try RegWrite(defUpd, "REG_SZ", regKey, "FolderAktualizacji")
        }

        ; Skroty bezposrednio do podpisanego cyfrowo AutoHotkey64.exe
        ikona := FileExist(appDir "\yt_nexus.ico") ? (appDir "\yt_nexus.ico") : (FileExist(appDir "\yt_random.ico") ? (appDir "\yt_random.ico") : A_AhkPath)
        try FileCreateShortcut(A_AhkPath, A_Desktop "\YT Nexus Hub.lnk", appDir, '"' celAhk '"', "YT Nexus Hub", ikona)
        smDir := A_Programs "\YT Nexus Hub"
        try DirCreate(smDir)
        try FileCreateShortcut(A_AhkPath, smDir "\YT Nexus Hub.lnk", appDir, '"' celAhk '"', "YT Nexus Hub", ikona)
        try DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0, "ptr", 0, "ptr", 0)

        Run('"' A_AhkPath '" "' celAhk '" /reload')
        return true
    } catch {
        return false
    }
}

CzyFolderInstalacjiNiebezpieczny(kat) {
    p := RTrim(Trim(kat), "\")
    if (p = "")
        return true
    if RegExMatch(p, "^[A-Za-z]:$")
        return true
    pLow := StrLower(p)
    userProf := StrLower(RTrim(EnvGet("USERPROFILE"), "\"))
    for sysKat in [userProf, userProf "\desktop", userProf "\downloads", userProf "\documents",
                   StrLower(RTrim(A_Desktop, "\")), StrLower(RTrim(A_MyDocuments, "\"))] {
        if (sysKat != "" && pLow = sysKat)
            return true
    }
    SplitPath(p, &ost)
    ostLow := StrLower(ost)
    if (ostLow = "desktop" || ostLow = "pulpit" || ostLow = "downloads" || ostLow = "pobrane" || ostLow = "documents" || ostLow = "dokumenty")
        return true
    return false
}

MigrujZPulituJesliTrzeba() {
    global startWTray
    hostExe := PobierzSciezkeHostExe()
    if (hostExe = "")
        return false

    SplitPath(hostExe, , &hostDir)
    if !CzyFolderInstalacjiNiebezpieczny(hostDir)
        return false

    appDir := EnvGet("LOCALAPPDATA") "\YT Nexus Hub"
    celExe := appDir "\YT_Nexus_Hub.exe"
    celCore := appDir "\YT_Nexus_Hub.ahk"
    legacyCore := appDir "\.nexus_core.ahk"
    try DirCreate(appDir)

    mojPid := ProcessExist()
    extraStartArg := startWTray ? " /tray" : ""
    cmds := []

    tempDir := ""
    zbudowanoExe := false
    if (!A_IsCompiled && FileExist(A_ScriptFullPath)) {
        ahk2exe := ZnajdzAhk2Exe()
        ahkBase := ZnajdzAutoHotkeyV2()
        if (ahk2exe != "") {
            tempDir := A_Temp "\YT_Nexus_Update_Mig_" mojPid "_" A_TickCount
            try DirCreate(tempDir)
            tempExe := tempDir "\YT_Nexus_Hub_new.exe"
            ikonaPath := ZnajdzIkoneDoKompilacji(tempDir, hostExe)
            cmdComp := '"' ahk2exe '" /in "' A_ScriptFullPath '" /out "' tempExe '"'
            if (ahkBase != "")
                cmdComp .= ' /base "' ahkBase '"'
            if (ikonaPath != "" && FileExist(ikonaPath))
                cmdComp .= ' /icon "' ikonaPath '"'
            try RunWait(cmdComp, , "Min")
            if FileExist(tempExe) {
                try FileCopy(tempExe, celExe, true)
                if FileExist(legacyCore)
                    try FileSetAttrib("-HS", legacyCore)
                try FileDelete(legacyCore)
                try FileDelete(celCore)
                zbudowanoExe := FileExist(celExe) != ""
            }
        }
    }

    if !zbudowanoExe {
        try FileCopy(hostExe, celExe, true)
        if (!A_IsCompiled && FileExist(A_ScriptFullPath)) {
            try FileCopy(A_ScriptFullPath, celCore, true)
            if FileExist(legacyCore)
                try FileSetAttrib("-HS", legacyCore)
            try FileDelete(legacyCore)
        }
    }

    if !FileExist(celExe) {
        if (tempDir != "")
            try DirDelete(tempDir, true)
        return false
    }

    for scMig in [hostDir, hostExe, celExe, celCore, tempDir] {
        if (scMig != "" && !CzyBezpiecznaSciezkaDlaBat(scMig)) {
            if (tempDir != "")
                try DirDelete(tempDir, true)
            return false
        }
    }

    czyTrybScript := (!A_IsCompiled && !zbudowanoExe)
    argBase := czyTrybScript ? ('/script "' celCore '"') : ""
    try UtworzSkrotyAplikacji(celExe, appDir, argBase, -1)

    cmds.Push('del /F /Q "' hostDir '\YT_Nexus_Hub.ahk" >nul 2>&1')
    cmds.Push('del /F /Q "' hostDir '\.nexus_core.ahk" >nul 2>&1')
    if (!A_IsCompiled && StrLower(A_ScriptDir) = StrLower(hostDir) && CzyBezpiecznaSciezkaDlaBat(A_ScriptFullPath))
        cmds.Push('del /F /Q "' A_ScriptFullPath '" >nul 2>&1')
    cmds.Push('set /a _R=0')
    cmds.Push(':mig_wait')
    cmds.Push('if not exist "' hostExe '" goto :mig_done')
    cmds.Push('del /F /Q "' hostExe '" >nul 2>&1')
    cmds.Push('if not exist "' hostExe '" goto :mig_done')
    cmds.Push('set /a _R+=1')
    cmds.Push('if %_R% GEQ 10 goto :mig_done')
    cmds.Push('ping -n 2 127.0.0.1 >nul')
    cmds.Push('goto :mig_wait')
    cmds.Push(':mig_done')
    if czyTrybScript
        cmds.Push('start "" "' celExe '" /script "' celCore '" /reload' extraStartArg)
    else
        cmds.Push('start "" "' celExe '" /reload' extraStartArg)
    if (tempDir != "")
        cmds.Push('rmdir /S /Q "' tempDir '" >nul 2>&1')

    if UruchomSkryptCleanupBat(cmds, mojPid)
        return true
    if (tempDir != "")
        try DirDelete(tempDir, true)
    return false
}

OtworzWydaniaGitHub() {
    global GITHUB_REPO
    try Run("https://github.com/" GITHUB_REPO "/releases")
    LogujZdarzenie("ACT", "Otwarto oficjalne wydania GitHub: " GITHUB_REPO)
    PokazHUD("Oficjalne wydania GitHub (" GITHUB_REPO ")", PobierzPaleteMotywu().accent2)
}

PrzelaczZrodloAktualizacji() {
    global optUpdateZrodlo, GITHUB_REPO
    AnulujZapytanieGitHubAsync()
    optUpdateZrodlo := (optUpdateZrodlo = "github") ? "zip" : "github"
    ZapiszUstawienia()
    OdswiezMenuTray()
    OdtworzDzwiekUI("preset")
    if (optUpdateZrodlo = "github") {
        LogujZdarzenie("ACT", "Źródło aktualizacji: GitHub (" GITHUB_REPO ")")
        PokazHUD("Aktualizacje: GitHub (" GITHUB_REPO ")", PobierzPaleteMotywu().accent2)
    } else {
        LogujZdarzenie("ACT", "Źródło aktualizacji: Lokalny folder ZIP")
        PokazHUD("Aktualizacje: Lokalny folder ZIP", PobierzPaleteMotywu().accent1)
    }
}

OtworzKonfiguracjeZrodlaAktualizacji() {
    global optUpdateZrodlo
    if (optUpdateZrodlo = "github")
        OtworzWydaniaGitHub()
    else
        WybierzFolderAktualizacjiGUI()
}

AnulujZapytanieGitHubAsync() {
    global ghAsyncReq, ghAsyncGen, ghAsyncFaza
    SetTimer(SprawdzGitHubAsync, 0)
    ghAsyncGen += 1
    if ghAsyncReq {
        try ghAsyncReq.Abort()
        ghAsyncReq := 0
    }
    ghAsyncFaza := ""
}

SprawdzAktualizacje(recznie := false) {
    global optUpdateZrodlo
    if (optUpdateZrodlo = "zip")
        SprawdzFolderAktualizacji(recznie)
    else
        SprawdzGitHubAktualizacje(recznie)
}

SprawdzGitHubAktualizacje(recznie := false) {
    global APP_VERSION, GITHUB_REPO, autoUpdateWToku, updAnimTryb, updAnimT, updAnimPhase
    global ghAsyncFaza, ostatniCheckGitHubTick, oknoOtwarte, oknoZminimalizowane, ostatniInterwalAnim

    if (autoUpdateWToku || updAnimTryb = "check" || updAnimTryb = "found" || ghAsyncFaza != "") {
        if recznie {
            OdtworzDzwiekUI("click")
            UstawStatusBazy("Sprawdzanie / aktualizacja z GitHub już trwa...", PobierzPaleteMotywu().accent2)
            PokazHUD("Sprawdzanie GitHub już trwa...", PobierzPaleteMotywu().accent2)
        }
        return
    }

    ; Automatyczne sprawdzanie w tle maksymalnie co 15 min (ochrona limitu GitHub API 60 req/h)
    if (!recznie && ostatniCheckGitHubTick > 0 && (UplyneloMs(ostatniCheckGitHubTick) < 900000))
        return

    repo := GITHUB_REPO

    ostatniCheckGitHubTick := A_TickCount
    if recznie {
        OdtworzDzwiekUI("check")
        updAnimTryb := "check"
        updAnimT := 0.0
        updAnimPhase := 0.0
        UstawStatusBazy("Sprawdzanie GitHub (" repo ")...", PobierzPaleteMotywu().accent2)
        if (oknoOtwarte && !oknoZminimalizowane && ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
    }
    WyslijZapytanieGitHubAsync("release", "https://api.github.com/repos/" repo "/releases/latest", recznie)
}

WyslijZapytanieGitHubAsync(faza, url, recznie := false) {
    global APP_VERSION, ghAsyncReq, ghAsyncGen, ghAsyncStart, ghAsyncFaza, ghAsyncRecznie

    AnulujZapytanieGitHubAsync()
    if !CzyDozwolonyUrlSieciowy(url, "github") {
        ghAsyncFaza := ""
        ZakonczBladGitHub(recznie, "Zablokowano niedozwolony adres pobierania spoza oficjalnego repozytorium GitHub")
        return false
    }
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        if (faza = "download")
            req.SetTimeouts(5000, 8000, 15000, 45000)
        else
            req.SetTimeouts(3000, 4000, 5000, 8000)
        req.Open("GET", url, true)
        KonfigurujBezpiecznyWinHttp(req)
        req.SetRequestHeader("User-Agent", "YT-Nexus-Hub/" APP_VERSION)
        if (faza = "release")
            req.SetRequestHeader("Accept", "application/vnd.github+json")
        req.Send()

        ghAsyncGen += 1
        ghAsyncReq := req
        ghAsyncStart := A_TickCount
        ghAsyncFaza := faza
        ghAsyncRecznie := recznie
        SetTimer(SprawdzGitHubAsync, 50)
        return true
    } catch as err {
        ghAsyncFaza := ""
        ZakonczBladGitHub(recznie, "Błąd połączenia z GitHub: " PrzytnijTekstBezpiecznie(err.Message, 180))
        return false
    }
}

ZakonczBladGitHub(recznie, komunikat) {
    global updAnimTryb, updAnimT
    updAnimTryb := ""
    updAnimT := 0.0
    if recznie {
        OdtworzDzwiekUI("warn")
        LogujZdarzenie("WARN", komunikat)
        UstawStatusBazy(komunikat, PobierzPaleteMotywu().accent2)
        SetTimer(OdswiezStatusBazy, -5000)
        PokazHUD("GitHub: brak nowszego wydania lub błąd sieci", PobierzPaleteMotywu().accent2)
    }
}

SprawdzGitHubAsync() {
    global APP_VERSION, GITHUB_REPO, ghAsyncReq, ghAsyncGen, ghAsyncStart, ghAsyncFaza, ghAsyncRecznie
    global ghAsyncVer, ghAsyncUrl, ghAsyncExt
    global updAnimTryb, updAnimT, updOczekujacyPlik, updOczekujacaWersja
    global oknoOtwarte, oknoZminimalizowane, ostatniInterwalAnim

    if !ghAsyncReq {
        SetTimer(SprawdzGitHubAsync, 0)
        ghAsyncFaza := ""
        return
    }

    limitMs := (ghAsyncFaza = "download") ? 46000 : 9500
    if (UplyneloMs(ghAsyncStart) > limitMs) {
        rec := ghAsyncRecznie
        AnulujZapytanieGitHubAsync()
        ZakonczBladGitHub(rec, "Przekroczono czas oczekiwania na odpowiedź GitHub")
        return
    }

    gotowe := false
    try gotowe := ghAsyncReq.WaitForResponse(0)
    catch as err {
        rec := ghAsyncRecznie
        AnulujZapytanieGitHubAsync()
        ZakonczBladGitHub(rec, "Błąd połączenia z GitHub: " PrzytnijTekstBezpiecznie(err.Message, 180))
        return
    }
    if !gotowe
        return

    SetTimer(SprawdzGitHubAsync, 0)
    req := ghAsyncReq
    faza := ghAsyncFaza
    rec := ghAsyncRecznie
    ghAsyncReq := 0
    ghAsyncFaza := ""

    status := 0
    try status := req.Status
    pal := PobierzPaleteMotywu()
    repo := GITHUB_REPO

    if (faza = "release") {
        if (status = 200) {
            body := WyciagnijTekstUTF8ZResponse(req, 262144)
            tagVer := ""
            if RegExMatch(body, '"tag_name"\s*:\s*"([^"]+)"', &mTag)
                tagVer := WyciagnijWersjeZNazwy(mTag[1])
            if (tagVer = "" && RegExMatch(body, '"name"\s*:\s*"([^"]+)"', &mNm))
                tagVer := WyciagnijWersjeZNazwy(mNm[1])

            if (tagVer != "" && PorownajWersjeSemver(tagVer, APP_VERSION) <= 0) {
                if rec {
                    updAnimTryb := "done"
                    updAnimT := 0.0
                    OdtworzDzwiekUI("preset")
                    LogujZdarzenie("OK", "GitHub (" repo "): masz najnowszą wersję (v" APP_VERSION ")")
                    UstawStatusBazy("GitHub: masz już najnowszą wersję • v" APP_VERSION, pal.autoAccent)
                    SetTimer(OdswiezStatusBazy, -4000)
                    PokazHUD("GitHub: najnowsza wersja (v" APP_VERSION ")", pal.autoAccent)
                } else {
                    updAnimTryb := ""
                }
                return
            }

            if (tagVer != "" && PorownajWersjeSemver(tagVer, APP_VERSION) > 0) {
                bestUrl := "", bestExt := "", bestPrio := 0
                pos := 1
                while RegExMatch(body, '"browser_download_url"\s*:\s*"((?:\\.|[^"\\])*)"', &mUrl, pos) {
                    u := JsonOdkodujString(mUrl[1])
                    uLow := StrLower(u)
                    pos := mUrl.Pos + mUrl.Len
                    if !InStr(uLow, "nexus") || InStr(uLow, "setup") || !CzyDozwolonyUrlSieciowy(u, "github")
                        continue
                    prio := 0, extA := ""
                    if RegExMatch(uLow, "\.exe(?:\?|$)") {
                        prio := 3, extA := "exe"
                    } else if RegExMatch(uLow, "\.zip(?:\?|$)") {
                        prio := 2, extA := "zip"
                    } else if RegExMatch(uLow, "\.ahk(?:\?|$)") {
                        prio := 1, extA := "ahk"
                    }
                    if (prio > bestPrio) {
                        bestPrio := prio, bestUrl := u, bestExt := extA
                    }
                }
                if (bestUrl != "" && RegExMatch(tagVer, "^\d+\.\d+\.\d+$")) {
                    ghAsyncVer := tagVer, ghAsyncUrl := bestUrl, ghAsyncExt := bestExt
                    LogujZdarzenie("OK", "GitHub: znaleziono v" tagVer " — pobieram paczkę ." bestExt "...")
                    UstawStatusBazy("Pobieranie v" tagVer " z GitHub...", pal.accent2)
                    WyslijZapytanieGitHubAsync("download", bestUrl, rec)
                    return
                }
            }
        }
        ; Fallback: sprawdź manifest version.json na gałęzi main
        WyslijZapytanieGitHubAsync("manifest", "https://raw.githubusercontent.com/" repo "/main/version.json", rec)
        return
    }

    if (faza = "manifest") {
        if (status != 200) {
            ZakonczBladGitHub(rec, "GitHub (" repo "): brak wydania (HTTP " status ") — sprawdź połączenie lub przełącz na ZIP")
            return
        }
        body := WyciagnijTekstUTF8ZResponse(req, 262144)
        mVer := ""
        if RegExMatch(body, '"version"\s*:\s*"([^"]+)"', &mv)
            mVer := WyciagnijWersjeZNazwy(mv[1])
        if (mVer = "") {
            ZakonczBladGitHub(rec, "GitHub (" repo "): nieprawidłowy plik version.json")
            return
        }
        if (PorownajWersjeSemver(mVer, APP_VERSION) <= 0) {
            if rec {
                updAnimTryb := "done"
                updAnimT := 0.0
                OdtworzDzwiekUI("preset")
                LogujZdarzenie("OK", "GitHub (" repo "): masz najnowszą wersję (v" APP_VERSION ")")
                UstawStatusBazy("GitHub: masz już najnowszą wersję • v" APP_VERSION, pal.autoAccent)
                SetTimer(OdswiezStatusBazy, -4000)
                PokazHUD("GitHub: najnowsza wersja (v" APP_VERSION ")", pal.autoAccent)
            } else {
                updAnimTryb := ""
            }
            return
        }
        dlUrl := "", dlExt := "zip"
        if RegExMatch(body, '"download_url"\s*:\s*"((?:\\.|[^"\\])*)"', &mDl)
            dlUrl := JsonOdkodujString(mDl[1])
        if (dlUrl = "" && RegExMatch(body, '"ahk_url"\s*:\s*"((?:\\.|[^"\\])*)"', &mAhk)) {
            dlUrl := JsonOdkodujString(mAhk[1])
            dlExt := "ahk"
        }
        if (dlUrl = "" || !CzyDozwolonyUrlSieciowy(dlUrl, "github")) {
            ZakonczBladGitHub(rec, "GitHub (" repo "): nieprawidłowy lub niedozwolony link pobierania w version.json")
            return
        }
        uLow := StrLower(dlUrl)
        if RegExMatch(uLow, "\.exe(?:\?|$)")
            dlExt := "exe"
        else if RegExMatch(uLow, "\.ahk(?:\?|$)")
            dlExt := "ahk"
        else
            dlExt := "zip"
        if !RegExMatch(mVer, "^\d+\.\d+\.\d+$") {
            ZakonczBladGitHub(rec, "GitHub (" repo "): nieprawidłowy format wersji w version.json")
            return
        }
        ghAsyncVer := mVer, ghAsyncUrl := dlUrl, ghAsyncExt := dlExt
        LogujZdarzenie("OK", "GitHub: znaleziono v" mVer " — pobieram paczkę ." dlExt "...")
        UstawStatusBazy("Pobieranie v" mVer " z GitHub...", pal.accent2)
        WyslijZapytanieGitHubAsync("download", dlUrl, rec)
        return
    }

    if (faza = "download") {
        if (status != 200) {
            ZakonczBladGitHub(rec, "Błąd pobierania paczki z GitHub (HTTP " status ")")
            return
        }
        if !RegExMatch(ghAsyncVer, "^\d+\.\d+\.\d+$") || (ghAsyncExt != "exe" && ghAsyncExt != "zip" && ghAsyncExt != "ahk") {
            ZakonczBladGitHub(rec, "Odrzucono pobieranie — nieprawidłowa wersja lub rozszerzenie pliku")
            return
        }
        maxPobierania := (ghAsyncExt = "ahk") ? 10485760 : 52428800
        clGh := PobierzContentLengthWinHttp(req)
        if (clGh > maxPobierania) {
            ZakonczBladGitHub(rec, "Paczka z GitHub przekracza dozwolony limit rozmiaru")
            return
        }
        pobranyPlik := A_Temp "\YT_Nexus_GH_v" ghAsyncVer "_" ProcessExist() "_" A_TickCount "." ghAsyncExt
        try {
            arrBody := req.ResponseBody
            if (ComObjType(arrBody) != 0x2011)
                throw Error("Nieprawidłowy format odpowiedzi binarnej")
            pSA := ComObjValue(arrBody)
            lbGh := 0, ubGh := 0
            DllCall("oleaut32\SafeArrayGetLBound", "ptr", pSA, "uint", 1, "int*", &lbGh)
            DllCall("oleaut32\SafeArrayGetUBound", "ptr", pSA, "uint", 1, "int*", &ubGh)
            bodySize := ubGh - lbGh + 1
            if (bodySize < 1024 || bodySize > maxPobierania)
                throw Error("Rozmiar paczki poza dozwolonym zakresem")
            stream := ComObject("ADODB.Stream")
            stream.Type := 1
            stream.Open()
            try {
                stream.Write(arrBody)
                stream.SaveToFile(pobranyPlik, 2)
            } finally {
                stream.Close()
            }
        } catch as err {
            try FileDelete(pobranyPlik)
            ZakonczBladGitHub(rec, "Błąd zapisu paczki z GitHub: " PrzytnijTekstBezpiecznie(err.Message, 180))
            return
        }
        if (!FileExist(pobranyPlik) || FileGetSize(pobranyPlik) < 1024 || FileGetSize(pobranyPlik) > maxPobierania) {
            try FileDelete(pobranyPlik)
            ZakonczBladGitHub(rec, "Pobrany plik z GitHub jest pusty, uszkodzony lub za duży")
            return
        }

        updOczekujacyPlik := pobranyPlik
        updOczekujacaWersja := ghAsyncVer
        OdtworzDzwiekUI("update")
        LogujZdarzenie("OK", "Pobrano v" ghAsyncVer " z GitHub — uruchamiam instalację...")
        UstawStatusBazy("Pobrano v" ghAsyncVer " z GitHub — instaluję...", pal.autoAccent)
        PokazHUD("Aktualizowanie do v" ghAsyncVer " (GitHub)...", pal.accent2)

        if (oknoOtwarte && !oknoZminimalizowane) {
            updAnimTryb := "found"
            updAnimT := 0.0
            if (ostatniInterwalAnim != 7) {
                ostatniInterwalAnim := 7
                SetTimer(AnimTick, 7)
            }
            SetTimer(UruchomOczekujacaAktualizacje, -880)
        } else {
            SetTimer(UruchomOczekujacaAktualizacje, -250)
        }
    }
}

CzyFolderWymagaPodfolderuUpdate(sciezka) {
    p := RTrim(Trim(sciezka), "\")
    if (p = "")
        return true
    ; Korzeń dysku (np. C:, D:)
    if RegExMatch(p, "^[A-Za-z]:$")
        return true

    pLow := StrLower(p)
    userProf := StrLower(RTrim(EnvGet("USERPROFILE"), "\"))
    for sysKat in [userProf "\downloads", userProf "\desktop", userProf "\documents",
                   StrLower(RTrim(A_Desktop, "\")), StrLower(RTrim(A_MyDocuments, "\"))] {
        if (sysKat != "" && pLow = sysKat)
            return true
    }

    SplitPath(p, &ostatniSeg)
    segLow := StrLower(ostatniSeg)
    if (segLow = "downloads" || segLow = "pobrane" || segLow = "desktop" || segLow = "pulpit" || segLow = "documents" || segLow = "dokumenty")
        return true
    return false
}

CzySciezkaUpdateUszkodzona(sciezka) {
    p := Trim(sciezka)
    if (p = "")
        return false
    pLow := StrLower(p)
    ; Zablokuj stare ścieżki zawierające "Python" oraz podwójnie zagnieżdżone "YT Nexus Updates"
    if InStr(pLow, "python")
        return true
    if RegExMatch(pLow, "yt nexus updates[^\\]*\\.*yt nexus updates")
        return true
    return false
}

ZainicjalizujFolderAktualizacjiPrzyStarcie() {
    global regUstawienia, nazwaFolderuUpdate, folderAktualizacji, updStartUwaga
    domyslny := EnvGet("USERPROFILE") "\Downloads\" nazwaFolderuUpdate
    regFolder := ""
    try regFolder := Trim(RegRead(regUstawienia, "FolderAktualizacji"))

    if (regFolder = "") {
        folderAktualizacji := domyslny
        return
    }

    if CzySciezkaUpdateUszkodzona(regFolder) {
        folderAktualizacji := domyslny
        try RegWrite(domyslny, "REG_SZ", regUstawienia, "FolderAktualizacji")
        updStartUwaga := "Zresetowano błędną ścieżkę aktualizacji (" regFolder ") -> domyślna"
        return
    }

    if !DirExist(regFolder) {
        ; Nie odtwarzaj ręcznie usuniętego folderu użytkownika — bezpieczny powrót do domyślnej bez DirCreate!
        folderAktualizacji := domyslny
        if (StrLower(RTrim(regFolder, "\")) != StrLower(RTrim(domyslny, "\")))
            try RegWrite(domyslny, "REG_SZ", regUstawienia, "FolderAktualizacji")
        updStartUwaga := "Folder aktualizacji nie istnieje (" regFolder ") — przywrócono domyślny bez tworzenia na dysku"
        return
    }

    folderAktualizacji := RTrim(regFolder, "\")
}

WybierzFolderAktualizacjiStandalone() {
    regKey := "HKCU\Software\YT_Nexus_Hub"
    folderName := "YT Nexus Updates"
    defDir := EnvGet("USERPROFILE") "\Downloads\" folderName
    curDir := ""
    try curDir := Trim(RegRead(regKey, "FolderAktualizacji"))
    startKat := (curDir != "" && DirExist(curDir)) ? curDir : (EnvGet("USERPROFILE") "\Downloads")
    wybrany := DirSelect("*" startKat, 3, "Wybierz dokladny folder na aktualizacje YT Nexus")
    if (wybrany = "") {
        if (curDir != "") {
            MsgBox("Zachowano dotychczasowy folder aktualizacji:`n" curDir, "YT Nexus Hub", "Iconi")
            return
        }
        finalDir := defDir
    } else {
        wybrany := RTrim(wybrany, "\")
        if CzyFolderWymagaPodfolderuUpdate(wybrany)
            finalDir := wybrany "\" folderName
        else
            finalDir := wybrany
    }
    try DirCreate(finalDir)
    try RegWrite(finalDir, "REG_SZ", regKey, "FolderAktualizacji")
    MsgBox("Zapisano folder aktualizacji:`n" finalDir, "YT Nexus Hub", "Iconi")
}

WybierzFolderAktualizacjiGUI() {
    global regUstawienia, nazwaFolderuUpdate, folderAktualizacji, ostatniSprawdzonyPlik
    startKat := DirExist(folderAktualizacji) ? folderAktualizacji : (EnvGet("USERPROFILE") "\Downloads")
    wybrany := DirSelect("*" startKat, 3, "Wybierz dokładny folder na aktualizacje YT Nexus")
    if (wybrany = "")
        return

    wybrany := RTrim(wybrany, "\")
    if CzyFolderWymagaPodfolderuUpdate(wybrany)
        finalDir := wybrany "\" nazwaFolderuUpdate
    else
        finalDir := wybrany

    if !DirExist(finalDir)
        try DirCreate(finalDir)
    try RegWrite(finalDir, "REG_SZ", regUstawienia, "FolderAktualizacji")
    folderAktualizacji := finalDir
    ostatniSprawdzonyPlik := ""

    LogujZdarzenie("OK", "Ustawiono folder aktualizacji: " finalDir)
    UstawStatusBazy("Folder aktualizacji: " finalDir, 0xFF34D399)
    SetTimer(OdswiezStatusBazy, -4500)
    PokazHUD("Zapisano folder aktualizacji", 0xFF34D399)
    SetTimer(() => SprawdzFolderAktualizacji(true), -400)
}

CzyPlikGotowyDoOdczytu(sciezka) {
    try {
        if (!FileExist(sciezka) || FileGetSize(sciezka) <= 0)
            return false
        f := FileOpen(sciezka, "r -w")
        if !f
            return false
        f.Close()
        return true
    }
    return false
}

SprawdzFolderAktualizacji(recznie := false) {
    global APP_VERSION, autoUpdateWToku, updAnimTryb, updAnimT, updAnimPhase
    global oknoOtwarte, oknoZminimalizowane, ostatniInterwalAnim

    if (autoUpdateWToku || updAnimTryb = "check" || updAnimTryb = "found") {
        if recznie {
            OdtworzDzwiekUI("click")
            UstawStatusBazy("Sprawdzanie / aktualizacja jest już w trakcie...", PobierzPaleteMotywu().accent2)
            PokazHUD("Sprawdzanie aktualizacji już trwa...", PobierzPaleteMotywu().accent2)
        }
        return
    }

    ; Ręczne kliknięcie: najpierw płynna animacja sprawdzania (680 ms), potem wynik / animacja instalacji!
    if recznie {
        OdtworzDzwiekUI("check")
        updAnimTryb := "check"
        updAnimT := 0.0
        updAnimPhase := 0.0
        UstawStatusBazy("Sprawdzanie dostępności aktualizacji...", PobierzPaleteMotywu().accent2)
        if (oknoOtwarte && !oknoZminimalizowane && ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
        SetTimer(ZakonczFazeSprawdzaniaUpdate, -680)
        return
    }

    WykonajSkanAktualizacji(false)
}

ZakonczFazeSprawdzaniaUpdate() {
    WykonajSkanAktualizacji(true)
}

WykonajSkanAktualizacji(recznie := false) {
    global APP_VERSION, APP_EDITION, regUstawienia, nazwaFolderuUpdate, folderAktualizacji, ostatniSprawdzonyPlik, autoUpdateWToku
    global updAnimTryb, updAnimT, updAnimPhase, updOczekujacyPlik, updOczekujacaWersja
    global oknoOtwarte, oknoZminimalizowane, ostatniInterwalAnim

    if autoUpdateWToku
        return

    pal := PobierzPaleteMotywu()

    ; Odśwież ścieżkę z rejestru na żywo (z ochroną przed ścieżkami Python / podwójnie zagnieżdżonymi)
    regFolder := ""
    try regFolder := Trim(RegRead(regUstawienia, "FolderAktualizacji"))
    if (regFolder != "" && CzySciezkaUpdateUszkodzona(regFolder)) {
        domyslnyClean := EnvGet("USERPROFILE") "\Downloads\" nazwaFolderuUpdate
        folderAktualizacji := domyslnyClean
        try RegWrite(domyslnyClean, "REG_SZ", regUstawienia, "FolderAktualizacji")
        ostatniSprawdzonyPlik := ""
    } else if (regFolder != "" && regFolder != folderAktualizacji) {
        folderAktualizacji := RTrim(regFolder, "\")
        ostatniSprawdzonyPlik := ""
    }

    if (folderAktualizacji = "" || !DirExist(folderAktualizacji)) {
        updAnimTryb := ""
        updAnimT := 0.0
        if recznie {
            OdtworzDzwiekUI("warn")
            LogujZdarzenie("WARN", "Folder aktualizacji nie istnieje: " folderAktualizacji)
            UstawStatusBazy("Brak folderu aktualizacji — kliknij ikonę folderu obok", pal.accent2)
            SetTimer(OdswiezStatusBazy, -4500)
            PokazHUD("Wybierz folder aktualizacji (ikona obok)", pal.accent2)
        }
        return
    }

    najnowszaWersja := APP_VERSION
    najnowszyPlik := ""
    najPrio := 0 ; Priorytet przy tej samej wersji: 3=.exe, 2=.zip, 1=.ahk
    najAdmPrio := 0
    czyTenAdmin := (APP_EDITION = "Admin")

    ; Skanowanie rekurencyjne (.exe, .zip oraz .ahk) — wykrywa także rozpakowane podfoldery
    Loop Files, folderAktualizacji "\*.exe", "R" {
        lowN := StrLower(A_LoopFileName)
        if (!InStr(lowN, "nexus") || InStr(lowN, "setup"))
            continue
        ver := WyciagnijWersjeZNazwy(A_LoopFileName)
        if (ver != "") {
            por := PorownajWersjeSemver(ver, najnowszaWersja)
            if (por > 0 || (por = 0 && najnowszyPlik != "" && 3 > najPrio)) {
                najnowszaWersja := ver
                najnowszyPlik := A_LoopFileFullPath
                najPrio := 3
            }
        }
    }

    Loop Files, folderAktualizacji "\*.zip", "R" {
        lowZ := StrLower(A_LoopFileName)
        if !InStr(lowZ, "nexus")
            continue
        ver := WyciagnijWersjeZNazwy(A_LoopFileName)
        if (ver != "") {
            admP := InStr(lowZ, "admin") ? 1 : 0
            por := PorownajWersjeSemver(ver, najnowszaWersja)
            jestNowaEdycja := (por = 0 && najnowszyPlik = "" && admP = 1 && !czyTenAdmin && PorownajWersjeSemver(ver, APP_VERSION) = 0)
            if (por > 0 || jestNowaEdycja || (por = 0 && najnowszyPlik != "" && (2 > najPrio || (2 = najPrio && admP > najAdmPrio)))) {
                najnowszaWersja := ver
                najnowszyPlik := A_LoopFileFullPath
                najPrio := 2
                najAdmPrio := admP
            }
        }
    }

    Loop Files, folderAktualizacji "\*.ahk", "R" {
        lowA := StrLower(A_LoopFileName)
        if (!InStr(lowA, "nexus") && lowA != ".nexus_core.ahk")
            continue
        ver := OdczytajWersjeZPlikuAhk(A_LoopFileFullPath)
        if (ver != "") {
            por := PorownajWersjeSemver(ver, najnowszaWersja)
            if (por > 0 || (por = 0 && najnowszyPlik != "" && 1 > najPrio)) {
                najnowszaWersja := ver
                najnowszyPlik := A_LoopFileFullPath
                najPrio := 1
            }
        }
    }

    if (najnowszyPlik = "") {
        PosprzatajStarePaczkiUpdate(true)
        if recznie {
            updAnimTryb := "done"
            updAnimT := 0.0
            OdtworzDzwiekUI("preset")
            LogujZdarzenie("OK", "Aktualizacje: masz już najnowszą wersję (v" APP_VERSION ")")
            UstawStatusBazy("Masz już najnowszą wersję • v" APP_VERSION, pal.autoAccent)
            SetTimer(OdswiezStatusBazy, -4000)
            PokazHUD("Masz najnowszą wersję (v" APP_VERSION ")", pal.autoAccent)
        } else {
            updAnimTryb := ""
        }
        return
    }

    if (!recznie && najnowszyPlik = ostatniSprawdzonyPlik)
        return

    ; Jeśli plik jest jeszcze pobierany przez przeglądarkę, poczekaj do następnego sprawdzenia
    if !CzyPlikGotowyDoOdczytu(najnowszyPlik) {
        updAnimTryb := ""
        updAnimT := 0.0
        if recznie {
            OdtworzDzwiekUI("warn")
            LogujZdarzenie("WARN", "Paczka v" najnowszaWersja " jeszcze się pobiera — spróbuj za chwilę")
            UstawStatusBazy("Paczka v" najnowszaWersja " jeszcze się pobiera...", pal.accent2)
            SetTimer(OdswiezStatusBazy, -4000)
            PokazHUD("Paczka v" najnowszaWersja " jeszcze się pobiera...", pal.accent2)
        }
        return
    }

    ; Znaleziono nową wersję — pokaż płynną animację aktualizacji (880 ms) i fanfarę przed zamknięciem i podmianą!
    updOczekujacyPlik := najnowszyPlik
    updOczekujacaWersja := najnowszaWersja
    OdtworzDzwiekUI("update")
    LogujZdarzenie("OK", "Znaleziono aktualizację v" najnowszaWersja " — uruchamiam instalację...")
    UstawStatusBazy("Znaleziono v" najnowszaWersja " — przygotowywanie aktualizacji...", pal.autoAccent)
    PokazHUD("Aktualizowanie do v" najnowszaWersja "...", pal.accent2)

    if (oknoOtwarte && !oknoZminimalizowane) {
        updAnimTryb := "found"
        updAnimT := 0.0
        if (ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
        SetTimer(UruchomOczekujacaAktualizacje, -880)
    } else {
        SetTimer(UruchomOczekujacaAktualizacje, -250)
    }
}

UruchomOczekujacaAktualizacje() {
    global updOczekujacyPlik, updOczekujacaWersja, ostatniSprawdzonyPlik, autoUpdateWToku, updAnimTryb, updAnimT
    plik := updOczekujacyPlik
    wer := updOczekujacaWersja
    if (plik = "" || wer = "") {
        updAnimTryb := ""
        updAnimT := 0.0
        return
    }
    autoUpdateWToku := true
    try {
        wynik := ZastosujAktualizacjeZPliku(plik, wer)
        if (wynik = "skip")
            ostatniSprawdzonyPlik := plik
    } finally {
        autoUpdateWToku := false
        updAnimTryb := ""
        updAnimT := 0.0
        updOczekujacyPlik := ""
        updOczekujacaWersja := ""
    }
}

PosprzatajStarePaczkiUpdate(loguj := false) {
    global APP_VERSION, folderAktualizacji
    if (folderAktualizacji = "" || !DirExist(folderAktualizacji))
        return 0

    usuniete := 0
    stare := []
    Loop Files, folderAktualizacji "\*.zip" {
        if !InStr(StrLower(A_LoopFileName), "nexus")
            continue
        ver := WyciagnijWersjeZNazwy(A_LoopFileName)
        if (ver != "" && PorownajWersjeSemver(ver, APP_VERSION) < 0)
            stare.Push(A_LoopFileFullPath)
    }
    for sc in stare {
        try {
            FileDelete(sc)
            usuniete += 1
        }
    }
    if (usuniete > 0 && loguj)
        LogujZdarzenie("OK", "Wyczyszczono stare paczki ZIP z folderu aktualizacji (" usuniete ")")
    return usuniete
}

PosprzatajSmieciPoUpdate() {
    global APP_VERSION
    ; 1. Usuń ewentualne pozostałe foldery i paczki tymczasowe aktualizacji z %TEMP%
    Loop Files, A_Temp "\YT_Nexus_Update_*", "D" {
        try DirDelete(A_LoopFileFullPath, true)
    }
    Loop Files, A_Temp "\YT_Nexus_Apply_*.bat" {
        try FileDelete(A_LoopFileFullPath)
    }
    Loop Files, A_Temp "\YT_Nexus_GH_v*" {
        try FileDelete(A_LoopFileFullPath)
    }
    Loop Files, A_Temp "\YT_Nexus_ZipList_*.txt" {
        try FileDelete(A_LoopFileFullPath)
    }

    ; 2. Usuń zbędne luźne pliki .ahk i duplikat starego .exe z Pulpitu (gdy aplikacja działa już czysto z %LocalAppData%)
    if !CzyFolderInstalacjiNiebezpieczny(A_ScriptDir) {
        pulpity := [A_Desktop]
        profDesk := EnvGet("USERPROFILE") "\Desktop"
        if (StrLower(RTrim(profDesk, "\")) != StrLower(RTrim(A_Desktop, "\")) && DirExist(profDesk))
            pulpity.Push(profDesk)
        hostAkt := PobierzSciezkeHostExe()
        for pKat in pulpity {
            for deskAhk in [pKat "\YT_Nexus_Hub.ahk", pKat "\.nexus_core.ahk"] {
                if (FileExist(deskAhk) && OdczytajWersjeZPlikuAhk(deskAhk) != "")
                    try FileDelete(deskAhk)
            }
            if (hostAkt != "" && FileExist(hostAkt)) {
                for deskExe in [pKat "\YouTube NEXUS Hub.exe", pKat "\YT_Nexus_Hub.exe"] {
                    if (FileExist(deskExe) && StrLower(deskExe) != StrLower(hostAkt))
                        try FileDelete(deskExe)
                }
            }
        }
    }

    ; 3. W folderze instalacji usuń stare/zbędne pliki .ahk oraz zbędne .bat (wszystkie ich funkcje są wbudowane w aplikację!)
    if (A_IsCompiled || StrLower(A_ScriptName) = "yt_nexus_hub.ahk" || StrLower(A_ScriptName) = ".nexus_core.ahk") {
        for batSmiec in ["Odinstaluj_YT_Nexus.bat", "Ustaw_Folder_Update.bat"] {
            if FileExist(A_ScriptDir "\" batSmiec)
                try FileDelete(A_ScriptDir "\" batSmiec)
        }
        Loop Files, A_ScriptDir "\YouTube NEXUS Hub - YT Random TIME v*.ahk" {
            if (StrLower(A_LoopFileFullPath) = StrLower(A_ScriptFullPath))
                continue
            ver := OdczytajWersjeZPlikuAhk(A_LoopFileFullPath)
            if (ver != "" && PorownajWersjeSemver(ver, APP_VERSION) <= 0)
                try FileDelete(A_LoopFileFullPath)
        }
        for ovName in ["YT_Nexus_Hub.ahk", ".nexus_core.ahk"] {
            ovPath := A_ScriptDir "\" ovName
            if (FileExist(ovPath) && StrLower(ovPath) != StrLower(A_ScriptFullPath)) {
                verOv := OdczytajWersjeZPlikuAhk(ovPath)
                if (verOv != "" && PorownajWersjeSemver(verOv, APP_VERSION) <= 0)
                    try FileDelete(ovPath)
            }
        }
    }
}

WyciagnijIkoneZExe(exePath, outIcoPath) {
    if (!FileExist(exePath))
        return false

    hMod := DllCall("LoadLibraryExW", "wstr", exePath, "ptr", 0, "uint", 0x00000002, "ptr")
    if !hMod
        return false

    znaleziono := false
    resIsInt := false
    resVal := 0

    EnumGrpCb(hM, lpType, lpName, lParam) {
        znaleziono := true
        if (lpName < 0x10000) {
            resIsInt := true
            resVal := lpName
        } else {
            resIsInt := false
            resVal := StrGet(lpName, "UTF-16")
        }
        return 0
    }

    cb := CallbackCreate(EnumGrpCb, "F", 4)
    try {
        DllCall("EnumResourceNamesW", "ptr", hMod, "uptr", 14, "ptr", cb, "ptr", 0)
        if !znaleziono
            return false

        hRes := resIsInt
            ? DllCall("FindResourceW", "ptr", hMod, "uptr", resVal, "uptr", 14, "ptr")
            : DllCall("FindResourceW", "ptr", hMod, "wstr", resVal, "uptr", 14, "ptr")
        if !hRes
            return false

        grpSize := DllCall("SizeofResource", "ptr", hMod, "ptr", hRes, "uint")
        hData := DllCall("LoadResource", "ptr", hMod, "ptr", hRes, "ptr")
        pGrp := hData ? DllCall("LockResource", "ptr", hData, "ptr") : 0
        if (!pGrp || grpSize < 6)
            return false

        idType := NumGet(pGrp, 2, "ushort")
        idCount := NumGet(pGrp, 4, "ushort")
        if (idType != 1 || idCount < 1 || idCount > 64 || grpSize < 6 + idCount * 14)
            return false

        wpisy := []
        totalData := 0
        Loop idCount {
            idx := A_Index - 1
            entryOff := 6 + idx * 14
            nID := NumGet(pGrp, entryOff + 12, "ushort")
            hIconRes := DllCall("FindResourceW", "ptr", hMod, "uptr", nID, "uptr", 3, "ptr")
            if !hIconRes
                continue
            iconSize := DllCall("SizeofResource", "ptr", hMod, "ptr", hIconRes, "uint")
            hIconData := DllCall("LoadResource", "ptr", hMod, "ptr", hIconRes, "ptr")
            pIcon := hIconData ? DllCall("LockResource", "ptr", hIconData, "ptr") : 0
            if (!pIcon || iconSize <= 0 || iconSize > 4194304 || totalData + iconSize > 16777216)
                continue
            wpisy.Push({ headPtr: pGrp + entryOff, pData: pIcon, size: iconSize })
            totalData += iconSize
        }

        if (wpisy.Length = 0)
            return false

        headerSize := 6 + wpisy.Length * 16
        outBuf := Buffer(headerSize + totalData, 0)
        NumPut("ushort", 0, "ushort", 1, "ushort", wpisy.Length, outBuf, 0)

        dataOff := headerSize
        for i, w in wpisy {
            dirOff := 6 + (i - 1) * 16
            DllCall("RtlMoveMemory", "ptr", outBuf.Ptr + dirOff, "ptr", w.headPtr, "uptr", 8)
            NumPut("uint", w.size, "uint", dataOff, outBuf, dirOff + 8)
            DllCall("RtlMoveMemory", "ptr", outBuf.Ptr + dataOff, "ptr", w.pData, "uptr", w.size)
            dataOff += w.size
        }

        f := FileOpen(outIcoPath, "w")
        if !f
            return false
        try f.RawWrite(outBuf)
        finally {
            f.Close()
        }
        return FileExist(outIcoPath) != ""
    } catch {
        return false
    } finally {
        if cb
            CallbackFree(cb)
        DllCall("FreeLibrary", "ptr", hMod)
    }
}

ZnajdzSciezkeIkonyAplikacji() {
    appDir := EnvGet("LOCALAPPDATA") "\YT Nexus Hub"
    kandydaci := [
        A_ScriptDir "\yt_nexus.ico",
        A_ScriptDir "\yt_random.ico",
        appDir "\yt_nexus.ico",
        appDir "\yt_random.ico"
    ]
    for sc in kandydaci {
        if FileExist(sc)
            return sc
    }
    return ""
}

ZastosujIkoneOkna(hwnd) {
    global hWinIconBig, hWinIconSmall
    if (!hwnd || A_IsCompiled || CzyHostSkompilowany())
        return false
    icoPath := ZnajdzSciezkeIkonyAplikacji()
    if (icoPath = "")
        return false
    try {
        bigW := DllCall("user32\GetSystemMetrics", "int", 11, "int")
        bigH := DllCall("user32\GetSystemMetrics", "int", 12, "int")
        smW := DllCall("user32\GetSystemMetrics", "int", 49, "int")
        smH := DllCall("user32\GetSystemMetrics", "int", 50, "int")
        newBig := DllCall("user32\LoadImageW", "ptr", 0, "str", icoPath, "uint", 1, "int", bigW > 0 ? bigW : 32, "int", bigH > 0 ? bigH : 32, "uint", 0x10, "ptr")
        newSm := DllCall("user32\LoadImageW", "ptr", 0, "str", icoPath, "uint", 1, "int", smW > 0 ? smW : 16, "int", smH > 0 ? smH : 16, "uint", 0x10, "ptr")
        if newBig {
            if hWinIconBig
                try DllCall("user32\DestroyIcon", "ptr", hWinIconBig)
            hWinIconBig := newBig
            try DllCall("user32\SendMessageW", "ptr", hwnd, "uint", 0x0080, "ptr", 1, "ptr", hWinIconBig)
        }
        if newSm {
            if hWinIconSmall
                try DllCall("user32\DestroyIcon", "ptr", hWinIconSmall)
            hWinIconSmall := newSm
            try DllCall("user32\SendMessageW", "ptr", hwnd, "uint", 0x0080, "ptr", 0, "ptr", hWinIconSmall)
        }
        return (hWinIconBig || hWinIconSmall)
    } catch {
        return false
    }
}

ZnajdzIkoneDoKompilacji(tempDir, hostExe) {
    ; 1. Ikona z paczki aktualizacji (jeśli jest)
    Loop Files, tempDir "\*.ico", "R" {
        return A_LoopFileFullPath
    }
    ; 2. Ikona obok pliku aplikacji
    if (hostExe != "") {
        SplitPath(hostExe, , &hostDir)
        for nazwa in ["yt_nexus.ico", "yt_random.ico"] {
            if FileExist(hostDir "\" nazwa)
                return hostDir "\" nazwa
        }
        ; 3. Bezstratne wyciągnięcie bieżącej ikony bezpośrednio z działającego YT_Nexus_Hub.exe
        wyciagnieta := tempDir "\preserved_icon.ico"
        if WyciagnijIkoneZExe(hostExe, wyciagnieta)
            return wyciagnieta
    }
    return ""
}

ZastosujAktualizacjeZPliku(sciezkaPliku, nowaWersja) {
    global APP_VERSION, APP_EDITION, okno, oknoOtwarte, oknoZminimalizowane, skrotY, skrotR, skrotL, skrotStealth, zapisanoPrzyWyjsciu, folderAktualizacji

    if !RegExMatch(nowaWersja, "^\d+\.\d+\.\d+$") {
        LogujZdarzenie("WARN", "Odrzucono aktualizację — nieprawidłowy numer wersji")
        return "skip"
    }
    if !CzyBezpiecznaSciezkaDlaBat(sciezkaPliku) {
        LogujZdarzenie("WARN", "Odrzucono aktualizację — niebezpieczne znaki w ścieżce pliku")
        return "skip"
    }

    SplitPath(sciezkaPliku, , , &rawExt)
    ext := StrLower(rawExt)
    maxPlikRozm := (ext = "ahk") ? 10485760 : 52428800
    rozmPliku := 0
    try rozmPliku := FileGetSize(sciezkaPliku)
    if (rozmPliku <= 0 || rozmPliku > maxPlikRozm) {
        LogujZdarzenie("WARN", "Odrzucono paczkę v" nowaWersja " — rozmiar poza limitem bezpieczeństwa")
        return "skip"
    }

    tempDir := A_Temp "\YT_Nexus_Update_" ProcessExist() "_" A_TickCount
    if !CzyBezpiecznaSciezkaDlaBat(tempDir) {
        LogujZdarzenie("WARN", "Odrzucono aktualizację — nieprawidłowa ścieżka tymczasowa")
        return "skip"
    }
    nowyAhk := ""
    nowyExe := ""
    nowyIco := ""

    try {
        DirCreate(tempDir)

        if (ext = "ahk") {
            nowyAhk := tempDir "\YT_Nexus_Hub_v" nowaWersja ".ahk"
            FileCopy(sciezkaPliku, nowyAhk, true)
        } else if (ext = "exe") {
            nowyExe := tempDir "\YT_Nexus_Hub_v" nowaWersja ".exe"
            FileCopy(sciezkaPliku, nowyExe, true)
        } else if (ext = "zip") {
            zipCheck := SprawdzBezpieczenstwoZip(sciezkaPliku, 100)
            if !zipCheck.ok {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Odrzucono paczkę ZIP v" nowaWersja ": " zipCheck.powod)
                return "skip"
            }
            kodWyjscia := 1
            try kodWyjscia := RunWait('tar.exe -xf "' sciezkaPliku '" -C "' tempDir '"', , "Min")
            if (kodWyjscia != 0) {
                psCmd := "Expand-Archive -LiteralPath '" StrReplace(sciezkaPliku, "'", "''") "' -DestinationPath '" StrReplace(tempDir, "'", "''") "' -Force"
                try kodWyjscia := RunWait('powershell.exe -NoProfile -Command "' psCmd '"', , "Min")
            }
            if (kodWyjscia != 0) {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Nie udało się rozpakować paczki v" nowaWersja " (może jeszcze się pobiera)")
                return "retry"
            }
            Loop 3 {
                nowyAhk := ""
                nowyExe := ""
                nowyIco := ""
                Loop Files, tempDir "\*.ahk", "R" {
                    if InStr(StrLower(A_LoopFileName), "nexus") {
                        nowyAhk := A_LoopFileFullPath
                        break
                    }
                }
                Loop Files, tempDir "\*.exe", "R" {
                    if (InStr(StrLower(A_LoopFileName), "nexus") && !InStr(StrLower(A_LoopFileName), "setup")) {
                        nowyExe := A_LoopFileFullPath
                        break
                    }
                }
                Loop Files, tempDir "\*.ico", "R" {
                    nmLow := StrLower(A_LoopFileName)
                    if (nmLow = "yt_nexus.ico") {
                        nowyIco := A_LoopFileFullPath
                        break
                    } else if (nowyIco = "" && nmLow = "yt_random.ico") {
                        nowyIco := A_LoopFileFullPath
                    } else if (nowyIco = "") {
                        nowyIco := A_LoopFileFullPath
                    }
                }
                if (nowyExe != "" || nowyAhk != "")
                    break
                if (A_Index = 1) {
                    Sleep 180
                } else if (A_Index = 2) {
                    psCmd := "Expand-Archive -LiteralPath '" StrReplace(sciezkaPliku, "'", "''") "' -DestinationPath '" StrReplace(tempDir, "'", "''") "' -Force"
                    try RunWait('powershell.exe -NoProfile -Command "' psCmd '"', , "Min")
                    Sleep 150
                }
            }
        } else {
            try DirDelete(tempDir, true)
            return "skip"
        }

        tempPref := StrLower(RTrim(tempDir, "\") "\")
        if (nowyAhk != "" && StrLower(SubStr(nowyAhk, 1, StrLen(tempPref))) != tempPref) {
            try DirDelete(tempDir, true)
            LogujZdarzenie("WARN", "Odrzucono plik .ahk poza folderem tymczasowym")
            return "skip"
        }
        if (nowyExe != "" && StrLower(SubStr(nowyExe, 1, StrLen(tempPref))) != tempPref) {
            try DirDelete(tempDir, true)
            LogujZdarzenie("WARN", "Odrzucono plik .exe poza folderem tymczasowym")
            return "skip"
        }
        if (nowyIco != "" && StrLower(SubStr(nowyIco, 1, StrLen(tempPref))) != tempPref)
            nowyIco := ""
        sumaWypak := 0
        Loop Files, tempDir "\*.*", "R" {
            sumaWypak += A_LoopFileSize
            if (sumaWypak > 157286400) {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Odrzucono paczkę v" nowaWersja " — przekroczono limit 150 MB po rozpakowaniu")
                return "skip"
            }
        }
        if (nowyAhk != "" && FileExist(nowyAhk)) {
            verWewn := OdczytajWersjeZPlikuAhk(nowyAhk)
            if (verWewn = "") {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Plik .ahk z paczki v" nowaWersja " nie jest poprawnym skryptem YT Nexus Hub (AHK v2)")
                return "skip"
            }
            porWewn := PorownajWersjeSemver(verWewn, APP_VERSION)
            nowyJestAdmin := OdczytajCzyEdycjaAdminAhk(nowyAhk)
            if (porWewn < 0 || (porWewn = 0 && !(nowyJestAdmin && APP_EDITION != "Admin"))) {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Pominięto paczkę — wewnętrzna wersja (" verWewn ") nie jest nowsza niż v" APP_VERSION)
                return "skip"
            }
            nowaWersja := verWewn
        }

        if (nowyExe != "" && FileExist(nowyExe)) {
            exeVer := ""
            try exeVer := WyciagnijWersjeZNazwy(FileGetVersion(nowyExe))
            if (exeVer != "" && PorownajWersjeSemver(exeVer, "3.0.0") >= 0 && PorownajWersjeSemver(exeVer, APP_VERSION) <= 0 && (nowyAhk = "" || !FileExist(nowyAhk))) {
                try DirDelete(tempDir, true)
                LogujZdarzenie("WARN", "Pominięto plik .exe — zasób wersji (" exeVer ") nie jest nowszy niż v" APP_VERSION)
                return "skip"
            }
        }

        if (nowyExe = "" && (nowyAhk = "" || !FileExist(nowyAhk))) {
            cntWyp := 0
            Loop Files, tempDir "\*.*", "R"
                cntWyp += 1
            try DirDelete(tempDir, true)
            LogujZdarzenie("WARN", "Wykryto paczkę v" nowaWersja ", ale brak pliku aplikacji po rozpakowaniu (plików: " cntWyp ") — sprawdź kwarantannę antywirusa lub uruchom ponownie")
            return "skip"
        }

        LogujZdarzenie("OK", "Aktualizacja do v" nowaWersja " — przygotowuję pliki...")
        UstawStatusBazy("Instalowanie aktualizacji v" nowaWersja "...", 0xFF34D399)
        if (oknoOtwarte && !oknoZminimalizowane)
            RenderUI()
        PokazHUD("Aktualizacja do v" nowaWersja "...", 0xFF34D399)

        docelowyAhk := ""
        hostExe := PobierzSciezkeHostExe()
        mojPid := ProcessExist()
        cmds := []
        icoCel := ""

        if (hostExe != "") {
            SplitPath(hostExe, , &hostDir)
            niebezpiecznyHost := CzyFolderInstalacjiNiebezpieczny(hostDir)
            zapisywalnyHost := !niebezpiecznyHost && CzyFolderZapisywalny(hostDir)
            celKat := zapisywalnyHost ? hostDir : (EnvGet("LOCALAPPDATA") "\YT Nexus Hub")
            celExe := zapisywalnyHost ? hostExe : (celKat "\YT_Nexus_Hub.exe")
            try DirCreate(celKat)
            if (nowyIco != "" && FileExist(nowyIco) && CzyBezpiecznaSciezkaDlaBat(nowyIco)) {
                icoCel := celKat "\yt_nexus.ico"
                cmds.Push('copy /Y "' nowyIco '" "' icoCel '" >nul 2>&1')
            }

            exeDoPodmiany := ""
            if (nowyExe != "" && FileExist(nowyExe)) {
                exeDoPodmiany := nowyExe
            } else {
                ahk2exe := ZnajdzAhk2Exe()
                ahkBase := ZnajdzAutoHotkeyV2()
                if (ahk2exe != "" && nowyAhk != "" && FileExist(nowyAhk)) {
                    tempExe := tempDir "\YT_Nexus_Hub_new.exe"
                    ikonaPath := ZnajdzIkoneDoKompilacji(tempDir, hostExe)
                    cmdComp := '"' ahk2exe '" /in "' nowyAhk '" /out "' tempExe '"'
                    if (ahkBase != "")
                        cmdComp .= ' /base "' ahkBase '"'
                    if (ikonaPath != "" && FileExist(ikonaPath))
                        cmdComp .= ' /icon "' ikonaPath '"'
                    try RunWait(cmdComp, , "Min")
                    if FileExist(tempExe)
                        exeDoPodmiany := tempExe
                }
            }

            if (exeDoPodmiany != "") {
                cmds.Push('set /a _C=0')
                cmds.Push(':exe_copy')
                cmds.Push('copy /Y "' exeDoPodmiany '" "' celExe '" >nul 2>&1')
                cmds.Push('if not errorlevel 1 goto :exe_ok')
                cmds.Push('set /a _C+=1')
                cmds.Push('if %_C% GEQ 10 goto :exe_ok')
                cmds.Push('ping -n 2 127.0.0.1 >nul')
                cmds.Push('goto :exe_copy')
                cmds.Push(':exe_ok')
                cmds.Push('del /F /Q "' celKat '\YT_Nexus_Hub.ahk" >nul 2>&1')
                cmds.Push('del /F /Q "' celKat '\.nexus_core.ahk" >nul 2>&1')
                cmds.Push('del /F /Q "' celKat '\YouTube NEXUS Hub - YT Random TIME v*.ahk" >nul 2>&1')
                if niebezpiecznyHost {
                    cmds.Push('del /F /Q "' hostDir '\YT_Nexus_Hub.ahk" >nul 2>&1')
                    cmds.Push('del /F /Q "' hostDir '\.nexus_core.ahk" >nul 2>&1')
                    cmds.Push('del /F /Q "' hostExe '" >nul 2>&1')
                }
                stIstnieje := FileExist(A_Startup "\YT_Nexus_Hub.lnk") ? 1 : 0
                try UtworzSkrotyAplikacji(celExe, celKat, "", stIstnieje)
                cmds.Push('start "" "' celExe '" /reload')
            } else {
                if (nowyAhk = "" || !FileExist(nowyAhk))
                    throw Error("Brak pliku .ahk do uruchomienia w trybie /script")
                docelowyAhk := celKat "\YT_Nexus_Hub.ahk"
                if (StrLower(celExe) != StrLower(hostExe))
                    cmds.Push('copy /Y "' hostExe '" "' celExe '" >nul 2>&1')
                legacyCore := celKat "\.nexus_core.ahk"
                if FileExist(legacyCore)
                    try FileSetAttrib("-HS", legacyCore)
                cmds.Push('copy /Y "' nowyAhk '" "' docelowyAhk '" >nul 2>&1')
                cmds.Push('del /F /Q "' legacyCore '" >nul 2>&1')
                cmds.Push('del /F /Q "' celKat '\YouTube NEXUS Hub - YT Random TIME v*.ahk" >nul 2>&1')
                if niebezpiecznyHost {
                    cmds.Push('del /F /Q "' hostDir '\YT_Nexus_Hub.ahk" >nul 2>&1')
                    cmds.Push('del /F /Q "' hostDir '\.nexus_core.ahk" >nul 2>&1')
                    cmds.Push('del /F /Q "' hostExe '" >nul 2>&1')
                }
                stIstnieje := FileExist(A_Startup "\YT_Nexus_Hub.lnk") ? 1 : 0
                try UtworzSkrotyAplikacji(celExe, celKat, '/script "' docelowyAhk '"', stIstnieje)
                cmds.Push('start "" "' celExe '" /script "' docelowyAhk '" /reload')
            }
        } else {
            if (nowyAhk = "" || !FileExist(nowyAhk))
                throw Error("Paczka zawiera wyłącznie plik .exe — uruchom ją ręcznie lub zaktualizuj plik .ahk")
            celKat := CzyFolderZapisywalny(A_ScriptDir) ? A_ScriptDir : (EnvGet("LOCALAPPDATA") "\YT Nexus Hub")
            try DirCreate(celKat)
            if (nowyIco != "" && FileExist(nowyIco) && CzyBezpiecznaSciezkaDlaBat(nowyIco)) {
                icoCel := celKat "\yt_nexus.ico"
                cmds.Push('copy /Y "' nowyIco '" "' icoCel '" >nul 2>&1')
            } else if FileExist(celKat "\yt_nexus.ico") {
                icoCel := celKat "\yt_nexus.ico"
            } else if FileExist(celKat "\yt_random.ico") {
                icoCel := celKat "\yt_random.ico"
            }
            if (StrLower(A_ScriptName) = "yt_nexus_hub.ahk") {
                docelowyAhk := A_ScriptFullPath
                cmds.Push('copy /Y "' nowyAhk '" "' docelowyAhk '" >nul 2>&1')
                cmds.Push('del /F /Q "' A_ScriptDir '\YouTube NEXUS Hub - YT Random TIME v*.ahk" >nul 2>&1')
                if (icoCel != "") {
                    stIstnieje := FileExist(A_Startup "\YT_Nexus_Hub.lnk") ? 1 : 0
                    try UtworzSkrotyAplikacji(A_AhkPath, celKat, '"' docelowyAhk '"', stIstnieje, icoCel)
                }
                cmds.Push('start "" "' A_AhkPath '" "' docelowyAhk '" /reload')
            } else {
                docelowyAhk := celKat "\YouTube NEXUS Hub - YT Random TIME v" nowaWersja ".ahk"
                cmds.Push('copy /Y "' nowyAhk '" "' docelowyAhk '" >nul 2>&1')
                if (StrLower(docelowyAhk) != StrLower(A_ScriptFullPath))
                    cmds.Push('if exist "' docelowyAhk '" del /F /Q "' A_ScriptFullPath '" >nul 2>&1')
                if (icoCel != "") {
                    stIstnieje := FileExist(A_Startup "\YT_Nexus_Hub.lnk") ? 1 : 0
                    try UtworzSkrotyAplikacji(A_AhkPath, celKat, '"' docelowyAhk '"', stIstnieje, icoCel)
                }
                cmds.Push('start "" "' A_AhkPath '" "' docelowyAhk '" /reload')
            }
        }

        if (folderAktualizacji != "" && DirExist(folderAktualizacji)) {
            Loop Files, folderAktualizacji "\*.zip" {
                if !InStr(StrLower(A_LoopFileName), "nexus")
                    continue
                vZ := WyciagnijWersjeZNazwy(A_LoopFileName)
                if (vZ != "" && PorownajWersjeSemver(vZ, nowaWersja) < 0)
                    try FileDelete(A_LoopFileFullPath)
            }
        }
        cmds.Push('rmdir /S /Q "' tempDir '" >nul 2>&1')

        LogujZdarzenie("OK", "Aktualizacja v" nowaWersja " gotowa — uruchamiam nową wersję...")

        try Hotkey(BudujWzorzecHotkey(skrotY), "Off")
        try Hotkey(BudujWzorzecHotkey(skrotR), "Off")
        try Hotkey(BudujWzorzecHotkey(skrotL), "Off")
        try Hotkey(BudujWzorzecHotkey(skrotStealth), "Off")

        zapisanoPrzyWyjsciu := true
        ZapiszUstawienia()
        for scTest in [celKat, hostExe, nowyAhk, nowyExe, nowyIco, icoCel, docelowyAhk, A_ScriptFullPath, A_AhkPath] {
            if (scTest != "" && !CzyBezpiecznaSciezkaDlaBat(scTest))
                throw Error("Wykryto niebezpieczne znaki w ścieżce aktualizacji")
        }
        if !UruchomSkryptCleanupBat(cmds, mojPid)
            throw Error("Nie udało się uruchomić procesu aktualizacji")
        ExitApp()
    } catch as err {
        try DirDelete(tempDir, true)
        LogujZdarzenie("ERR", "Błąd aktualizacji v" nowaWersja ": " PrzytnijTekstBezpiecznie(err.Message, 200))
        UstawStatusBazy("Błąd aktualizacji v" nowaWersja " — sprawdź konsolę", 0xFFF43F5E)
        SetTimer(OdswiezStatusBazy, -5000)
        PokazHUD("Błąd aktualizacji v" nowaWersja, 0xFFF43F5E)
        return "retry"
    }
}

PosprzatajGrafike(*) {
    global gdipToken, gdipLoaded, memDC, memBM, memOldBM, pG, hGdipLib, hMsimgLib
    global bgDC, bgBM, bgOldBM, pBgG, bgPrevDC, bgPrevBM, bgPrevOldBM, pSharedBrush, pSharedPen, pSharedPath
    global czcionki, formaty, pCardRightPath, pThumbPath, pConsoleClipPath, cursorSprite, hudGui
    global szybkiTimerAktywny, zapisanoPrzyWyjsciu, fadeAktywny, aiPoleKlucz
    global optZapamietajStan, aktywnyY, aktywnyR, aktywnyL, hWinIconBig, hWinIconSmall

    SetTimer(InicjalizujDzwiekiUIKrok, 0)
    SetTimer(KrokFadeAudio, 0)
    fadeAktywny := false
    SetTimer(ZakonczFazeSprawdzaniaUpdate, 0)
    SetTimer(UruchomOczekujacaAktualizacje, 0)
    SetTimer(PrzetworzZmianeLinku, 0)
    SetTimer(OdswiezPodgladZgloszeniaAI, 0)
    SetTimer(PokazOknoPlynnie, 0)
    SetTimer(SprawdzAktualizacje, 0)
    SetTimer(SprawdzFolderAktualizacji, 0)
    SetTimer(OtworzKreatorMotywu, 0)
    SetTimer(UruchomSkryptR, 0)
    SetTimer(UruchomSkryptY, 0)
    AnulujZapytanieGitHubAsync()
    ZamknijSilnikAudioUI()
    SetTimer(OdswiezStatusBazy, 0)
    SetTimer(ZapiszUstawienia, 0)
    if !zapisanoPrzyWyjsciu {
        if !optZapamietajStan {
            aktywnyY := true
            aktywnyR := false
            aktywnyL := false
        }
        ZapiszUstawienia()
    }

    SetTimer(AnimTick, 0)
    SetTimer(HudTick, 0)
    if szybkiTimerAktywny {
        try DllCall("winmm\timeEndPeriod", "uint", 1)
        szybkiTimerAktywny := false
    }
    ZwolnijBuforHUD()
    if aiPoleKlucz
        try aiPoleKlucz.Value := ""
    if hudGui {
        try hudGui.Destroy()
        hudGui := 0
    }
    if hWinIconBig {
        try DllCall("user32\DestroyIcon", "ptr", hWinIconBig)
        hWinIconBig := 0
    }
    if hWinIconSmall {
        try DllCall("user32\DestroyIcon", "ptr", hWinIconSmall)
        hWinIconSmall := 0
    }
    AnulujZapytanieGeminiAsync()

    AnulujPobieranieInfo()
    AnulujPobieranieMiniatury()
    AnulujSkanowanieStrony()
    ZwolnijMiniature()
    ZwolnijSpriteyPoswiaty()
    if pSharedBrush
        try DllCall("gdiplus\GdipDeleteBrush", "ptr", pSharedBrush)
    if pSharedPen
        try DllCall("gdiplus\GdipDeletePen", "ptr", pSharedPen)
    if pSharedPath
        try DllCall("gdiplus\GdipDeletePath", "ptr", pSharedPath)
    if pCardRightPath
        try DllCall("gdiplus\GdipDeletePath", "ptr", pCardRightPath)
    if pThumbPath
        try DllCall("gdiplus\GdipDeletePath", "ptr", pThumbPath)
    if pConsoleClipPath
        try DllCall("gdiplus\GdipDeletePath", "ptr", pConsoleClipPath)
    for k, ptr in czcionki {
        if (k != "family" && k != "semiFam" && k != "monoFam" && ptr)
            try DllCall("gdiplus\GdipDeleteFont", "ptr", ptr)
    }
    baseFam := czcionki.Has("family") ? czcionki["family"] : 0
    if czcionki.Has("semiFam") && czcionki["semiFam"] && czcionki["semiFam"] != baseFam
        try DllCall("gdiplus\GdipDeleteFontFamily", "ptr", czcionki["semiFam"])
    if czcionki.Has("monoFam") && czcionki["monoFam"] && czcionki["monoFam"] != baseFam
        try DllCall("gdiplus\GdipDeleteFontFamily", "ptr", czcionki["monoFam"])
    if baseFam
        try DllCall("gdiplus\GdipDeleteFontFamily", "ptr", baseFam)
    for _, ptr in formaty {
        if ptr
            try DllCall("gdiplus\GdipDeleteStringFormat", "ptr", ptr)
    }
    if pG
        try DllCall("gdiplus\GdipDeleteGraphics", "ptr", pG)
    if pBgG
        try DllCall("gdiplus\GdipDeleteGraphics", "ptr", pBgG)
    if memDC {
        try DllCall("SelectObject", "ptr", memDC, "ptr", memOldBM)
        try DllCall("DeleteObject", "ptr", memBM)
        try DllCall("DeleteDC", "ptr", memDC)
    }
    if bgDC {
        try DllCall("SelectObject", "ptr", bgDC, "ptr", bgOldBM)
        try DllCall("DeleteObject", "ptr", bgBM)
        try DllCall("DeleteDC", "ptr", bgDC)
    }
    if bgPrevDC {
        try DllCall("SelectObject", "ptr", bgPrevDC, "ptr", bgPrevOldBM)
        try DllCall("DeleteObject", "ptr", bgPrevBM)
        try DllCall("DeleteDC", "ptr", bgPrevDC)
    }
    if (gdipLoaded && gdipToken)
        try DllCall("gdiplus\GdiplusShutdown", "ptr", gdipToken)
    if hMsimgLib {
        try DllCall("FreeLibrary", "ptr", hMsimgLib)
        hMsimgLib := 0
    }
    if hGdipLib {
        try DllCall("FreeLibrary", "ptr", hGdipLib)
        hGdipLib := 0
    }
}

; ============================================================
; FUNKCJE POMOCNICZE: INSTANCJA, YOUTUBE, SPOTIFY, OKNA
; ============================================================
ObsluzIstniejaceInstancje() {
    global APP_VERSION, APP_TITLE, startWTray
    staryStan := DetectHiddenWindows(true)
    mojPid := ProcessExist()
    znalezionoTaSama := 0
    starePidy := []

    try {
        for hwnd in WinGetList("ahk_class AutoHotkeyGUI") {
            pid := 0
            try pid := WinGetPID(hwnd)
            if (!pid || pid = mojPid)
                continue
            tytul := ""
            try tytul := WinGetTitle(hwnd)
            if (InStr(tytul, "YT Nexus Hub") != 1)
                continue

            innaVer := WyciagnijWersjeZNazwy(tytul)
            porVer := (innaVer != "") ? PorownajWersjeSemver(APP_VERSION, innaVer) : 1
            if (tytul = APP_TITLE || porVer <= 0) {
                znalezionoTaSama := hwnd
            } else {
                try PostMessage(0x070A, 0, 0, , hwnd)
                starePidy.Push(pid)
            }
        }
    } finally {
        DetectHiddenWindows(staryStan)
    }

    if (starePidy.Length > 0) {
        Sleep 180
        for pid in starePidy {
            if ProcessExist(pid) {
                try ProcessClose(pid)
            }
        }
        Sleep 120
    }

    if znalezionoTaSama {
        if !startWTray {
            try PostMessage(0x0709, 0, 0, , znalezionoTaSama)
        }
        return true
    }
    return false
}

ZamknijStareSkryptyYT() {
    staryStan := DetectHiddenWindows(true)
    try {
        for hwnd in WinGetList("ahk_class AutoHotkey") {
            if (hwnd = A_ScriptHwnd)
                continue
            tytul := ""
            try tytul := WinGetTitle(hwnd)
            if (InStr(tytul, "youtube.ahk") || InStr(tytul, "yt_random")) {
                try PostMessage(0x0010, 0, 0, , hwnd)
            }
        }
    } finally {
        DetectHiddenWindows(staryStan)
    }
}

WyciagnijIdYouTube(tekst) {
    if RegExMatch(tekst, "(?:[?&]v=|youtu\.be/|shorts/|embed/|live/)([A-Za-z0-9_-]{11})", &m)
        return m[1]
    return ""
}

DekodujEncjeHTML(tekst) {
    static nazwy := Map(
        "amp", "&", "quot", '"', "apos", "'", "lt", "<", "gt", ">",
        "nbsp", " ", "ndash", "–", "mdash", "—", "hellip", "…",
        "laquo", "«", "raquo", "»", "copy", "©", "reg", "®", "trade", "™"
    )
    wynik := ""
    pos := 1
    while RegExMatch(tekst, "&(?:#(\d+)|#[xX]([0-9A-Fa-f]+)|([A-Za-z]+));", &m, pos) {
        wynik .= SubStr(tekst, pos, m.Pos - pos)
        if (m[1] != "") {
            kod := 0
            if (StrLen(m[1]) <= 7)
                try kod := Integer(m[1])
            wynik .= (kod > 0 && kod <= 0x10FFFF) ? Chr(kod) : m[0]
        } else if (m[2] != "") {
            kod := 0
            if (StrLen(m[2]) <= 6)
                try kod := Integer("0x" m[2])
            wynik .= (kod > 0 && kod <= 0x10FFFF) ? Chr(kod) : m[0]
        } else {
            klucz := StrLower(m[3])
            wynik .= nazwy.Has(klucz) ? nazwy[klucz] : m[0]
        }
        pos := m.Pos + m.Len
    }
    wynik .= SubStr(tekst, pos)
    return wynik
}

WyciagnijTekstUTF8ZResponse(req, maxChars := 2097152) {
    html := ""
    maxBytes := (maxChars > 0) ? Min(10485760, maxChars * 4 + 65536) : 10485760
    clResp := PobierzContentLengthWinHttp(req)
    if (clResp > maxBytes)
        return ""
    stream := 0
    try {
        arrResp := req.ResponseBody
        if (ComObjType(arrResp) != 0x2011)
            return ""
        pSA := ComObjValue(arrResp)
        lbR := 0, ubR := 0
        DllCall("oleaut32\SafeArrayGetLBound", "ptr", pSA, "uint", 1, "int*", &lbR)
        DllCall("oleaut32\SafeArrayGetUBound", "ptr", pSA, "uint", 1, "int*", &ubR)
        szResp := ubR - lbR + 1
        if (szResp <= 0 || szResp > maxBytes)
            return ""
        stream := ComObject("ADODB.Stream")
        stream.Type := 1
        stream.Open()
        stream.Write(arrResp)
        stream.Position := 0
        stream.Type := 2
        stream.Charset := "utf-8"
        html := (maxChars > 0) ? stream.ReadText(maxChars) : stream.ReadText()
    } catch {
        try html := (maxChars > 0) ? SubStr(req.ResponseText, 1, maxChars) : req.ResponseText
    } finally {
        if stream
            try stream.Close()
    }
    return html
}

ParsujInfoYouTubeHtml(html, videoId) {
    wynik := { dlugosc: 0, tytul: "" }
    if (html = "" || !CzyPoprawnyVideoId(videoId))
        return wynik

    if RegExMatch(html, '"videoId":"' videoId '".{0,400}?"lengthSeconds":"(\d+)"', &m) {
        try wynik.dlugosc := Integer(m[1])
    } else if RegExMatch(html, '"lengthSeconds":"(\d+)"', &m) {
        try wynik.dlugosc := Integer(m[1])
    } else if RegExMatch(html, '"approxDurationMs":"(\d+)"', &m) {
        try wynik.dlugosc := Integer(m[1]) // 1000
    }

    if RegExMatch(html, "<title>(.*?)</title>", &mt) {
        t := DekodujEncjeHTML(mt[1])
        t := RegExReplace(t, "\s*-\s*YouTube\s*$")
        wynik.tytul := Trim(t)
    }
    return wynik
}

PobierzInfoYouTube(videoId) {
    wynik := { dlugosc: 0, tytul: "" }
    if !CzyPoprawnyVideoId(videoId)
        return wynik
    ytUrl := "https://www.youtube.com/watch?v=" videoId
    if !CzyDozwolonyUrlSieciowy(ytUrl, "youtube")
        return wynik
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2500, 2500, 2500, 4000)
        req.Open("GET", ytUrl, false)
        KonfigurujBezpiecznyWinHttp(req)
        req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
        req.SetRequestHeader("Cookie", "SOCS=CAESEwgDEgk0ODE3Nzk3MjQaAmVuIAEaBgiA_LyaBg")
        req.Send()

        html := WyciagnijTekstUTF8ZResponse(req)
        wynik := ParsujInfoYouTubeHtml(html, videoId)
    }
    return wynik
}

PobierzInfoYouTubeAsync(videoId, callback) {
    global infoAsyncReq, infoAsyncGen, infoAsyncStart, infoAsyncVid, infoAsyncCb

    AnulujPobieranieInfo()
    if !CzyPoprawnyVideoId(videoId) {
        if callback
            callback(videoId, { dlugosc: 0, tytul: "" })
        return
    }
    ytUrl := "https://www.youtube.com/watch?v=" videoId
    if !CzyDozwolonyUrlSieciowy(ytUrl, "youtube") {
        if callback
            callback(videoId, { dlugosc: 0, tytul: "" })
        return
    }
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2500, 2500, 2500, 4000)
        req.Open("GET", ytUrl, true)
        KonfigurujBezpiecznyWinHttp(req)
        req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
        req.SetRequestHeader("Cookie", "SOCS=CAESEwgDEgk0ODE3Nzk3MjQaAmVuIAEaBgiA_LyaBg")
        req.Send()

        infoAsyncGen += 1
        infoAsyncReq := req
        infoAsyncVid := videoId
        infoAsyncCb := callback
        infoAsyncStart := A_TickCount
        SetTimer(SprawdzInfoAsync, 35)
    } catch {
        if callback
            callback(videoId, { dlugosc: 0, tytul: "" })
    }
}

SprawdzInfoAsync() {
    global infoAsyncReq, infoAsyncGen, infoAsyncStart, infoAsyncVid, infoAsyncCb

    if !infoAsyncReq {
        SetTimer(SprawdzInfoAsync, 0)
        return
    }

    if (UplyneloMs(infoAsyncStart) > 5500) {
        vid := infoAsyncVid
        cb := infoAsyncCb
        AnulujPobieranieInfo()
        if cb
            cb(vid, { dlugosc: 0, tytul: "" })
        return
    }

    gotowe := false
    try {
        gotowe := infoAsyncReq.WaitForResponse(0)
    } catch {
        vid := infoAsyncVid
        cb := infoAsyncCb
        AnulujPobieranieInfo()
        if cb
            cb(vid, { dlugosc: 0, tytul: "" })
        return
    }

    if !gotowe
        return

    SetTimer(SprawdzInfoAsync, 0)
    req := infoAsyncReq
    vid := infoAsyncVid
    cb := infoAsyncCb
    gen := infoAsyncGen
    infoAsyncReq := 0
    infoAsyncVid := ""
    infoAsyncCb := 0

    dane := { dlugosc: 0, tytul: "" }
    try {
        html := WyciagnijTekstUTF8ZResponse(req)
        dane := ParsujInfoYouTubeHtml(html, vid)
    }

    if (cb && gen = infoAsyncGen)
        cb(vid, dane)
}

CzekajNaZwolnienieSkrotu(skrot) {
    if InStr(skrot, "^") {
        KeyWait "LCtrl", "T0.35"
        KeyWait "RCtrl", "T0.35"
    }
    if InStr(skrot, "!") {
        KeyWait "LAlt", "T0.35"
    }
    if InStr(skrot, "+") {
        KeyWait "LShift", "T0.35"
        KeyWait "RShift", "T0.35"
    }
    klawisz := RegExReplace(skrot, "^[\^!+#$<>]+")
    if (klawisz != "") {
        try KeyWait klawisz, "T0.35"
    }
    Sleep 25
}

CzyKursorWPoluTekstowym() {
    uia := UiaPobierzObiekt()
    if !uia
        return false
    try {
        elemPtr := 0
        ComCall(8, uia, "ptr*", &elemPtr)
        if !elemPtr
            return false
        ctrlType := 0
        try {
            ComCall(21, elemPtr, "int*", &ctrlType)
        } finally {
            ObjRelease(elemPtr)
        }
        return (ctrlType = 50004 || ctrlType = 50003)
    }
    return false
}

WyjdzZPolaTekstowego() {
    if !CzyKursorWPoluTekstowym()
        return
    Loop 2 {
        SendEvent "{Esc}"
        Sleep 35
        if !CzyKursorWPoluTekstowym() {
            Sleep 30
            return
        }
    }
    Loop 3 {
        SendEvent "{Tab}"
        Sleep 35
        if !CzyKursorWPoluTekstowym() {
            Sleep 30
            return
        }
    }
}

ZnajdzOknoSpotify() {
    staryStan := DetectHiddenWindows(true)
    wynik := 0
    fallback := 0
    try {
        for hwnd in WinGetList("ahk_exe Spotify.exe") {
            try {
                klasa := WinGetClass(hwnd)
                if (klasa != "Chrome_WidgetWin_1" && klasa != "Chrome_WidgetWin_0")
                    continue
                tytul := Trim(WinGetTitle(hwnd))
                if (tytul = "" || InStr(tytul, "AngleHiddenWindow") || InStr(tytul, "Default IME"))
                    continue
                if InStr(tytul, " - ") {
                    wynik := hwnd
                    break
                }
                if (!wynik && (WinGetStyle(hwnd) & 0x00C00000))
                    wynik := hwnd
                else if !fallback
                    fallback := hwnd
            }
        }
    } finally {
        DetectHiddenWindows(staryStan)
    }
    return wynik ? wynik : fallback
}

CzySpotifyGra(hwnd) {
    staryStan := DetectHiddenWindows(true)
    try {
        tytul := Trim(WinGetTitle(hwnd))
        return (tytul != "" && tytul != "Spotify" && tytul != "Spotify Free" && tytul != "Spotify Premium")
    } finally {
        DetectHiddenWindows(staryStan)
    }
    return false
}

ZatrzymajSpotifyJesliGra() {
    hwnd := ZnajdzOknoSpotify()
    if (!hwnd || !CzySpotifyGra(hwnd))
        return false
    staryStan := DetectHiddenWindows(true)
    try {
        PostMessage(0x0319, 0, 0xE0000, , hwnd)
        return true
    } finally {
        DetectHiddenWindows(staryStan)
    }
    return false
}

WznowSpotify() {
    hwnd := ZnajdzOknoSpotify()
    if (!hwnd || CzySpotifyGra(hwnd))
        return
    staryStan := DetectHiddenWindows(true)
    try {
        PostMessage(0x0319, 0, 0xE0000, , hwnd)
    } finally {
        DetectHiddenWindows(staryStan)
    }
}

AktywujOkno(hwnd) {
    try {
        if WinActive(hwnd)
            return true
        byloMin := CzyZminimalizowane(hwnd)
        if byloMin {
            WinRestore(hwnd)
            Sleep 120
        }
        Loop 3 {
            WinActivate(hwnd)
            if WinWaitActive(hwnd, , 0.4) {
                if !byloMin
                    Sleep 30
                return true
            }
            WinShow(hwnd)
            Sleep 30
        }
    }
    return false
}

MinimalizujOkno(hwnd) {
    Loop 4 {
        try WinMinimize(hwnd)
        Sleep 50
        try {
            if (WinGetMinMax(hwnd) = -1)
                break
        }
        Sleep 80
    }
}

CzyZminimalizowane(hwnd) {
    try return (WinGetMinMax(hwnd) = -1)
    return false
}

CzyTytulTymczasowy(tytul) {
    t := StrReplace(Trim(tytul), Chr(0x200B), "")
    return (t = "" || t = "Opera" || t = "Opera GX" || t = "Opera Air" || t = "Google Chrome" || t = "Microsoft Edge" || t = "Brave" || t = "Mozilla Firefox"
        || InStr(t, "Bez tytułu") || InStr(t, "Untitled") || InStr(t, "Ładowanie") || InStr(t, "Loading") || InStr(t, "Nowa karta") || InStr(t, "New Tab") || InStr(t, "Szybkie wybieranie") || InStr(t, "Speed Dial"))
}

CzyOknoToPrzegladarkaYT(hwnd) {
    if !hwnd
        return false
    return CzyToObslugiwanaPrzegladarka(hwnd) && CzyToYouTube(hwnd)
}

CzyOknoToPrzegladarkaDocelowa(hwnd) {
    if !hwnd
        return false
    return CzyToObslugiwanaPrzegladarka(hwnd) && CzyToDocelowaStrona(hwnd)
}

PobierzTytul(hwnd) {
    try return WinGetTitle(hwnd)
    return ""
}

CzyTytulYouTube(tytul) {
    return InStr(tytul, "YouTube") && !InStr(tytul, "YouTube Music")
}

CzyToYouTube(hwnd) {
    return CzyTytulYouTube(PobierzTytul(hwnd))
}

CzyTytulDocelowejStrony(tytul) {
    global optCelStrona
    czysty := StrReplace(Trim(tytul), Chr(0x200B), "")
    bezPrzegl := OczyscTytulKarty(czysty)

    klucz := WyciagnijKluczStrony(optCelStrona)
    if (klucz = "" || klucz = "youtube")
        return CzyTytulYouTube(czysty)
    if (klucz = "learningapps")
        return InStr(bezPrzegl, "LearningApps") > 0
    if (klucz = "wordwall")
        return InStr(bezPrzegl, "Wordwall") > 0
    if (klucz = "quizlet")
        return InStr(bezPrzegl, "Quizlet") > 0
    if (klucz = "netflix")
        return InStr(bezPrzegl, "Netflix") > 0
    if (klucz = "primevideo")
        return InStr(bezPrzegl, "Prime Video") > 0 || InStr(bezPrzegl, "PrimeVideo") > 0 || InStr(bezPrzegl, "Amazon Prime") > 0
    if (klucz = "hbomax")
        return InStr(bezPrzegl, "HBO Max") > 0 || InStr(bezPrzegl, "HBOMax") > 0 || InStr(bezPrzegl, "HBO") > 0
            || StrLower(bezPrzegl) = "max"
            || RegExMatch(bezPrzegl, "i)(?:^|[\-–—|•]\s*)max(?:\s*[\-–—|•]|$)") > 0
    if (klucz = "disneyplus")
        return InStr(bezPrzegl, "Disney+") > 0 || InStr(bezPrzegl, "Disney Plus") > 0 || InStr(bezPrzegl, "DisneyPlus") > 0
    if (klucz = "appletv")
        return InStr(bezPrzegl, "Apple TV") > 0
    if (klucz = "canalplus")
        return InStr(bezPrzegl, "CANAL+") > 0 || InStr(bezPrzegl, "Canal Plus") > 0
    if (klucz = "docs")
        return InStr(bezPrzegl, "Google Docs") > 0 || InStr(bezPrzegl, "Dokumenty Google") > 0 || InStr(bezPrzegl, "Docs") > 0
    if (klucz = "sheets")
        return InStr(bezPrzegl, "Google Sheets") > 0 || InStr(bezPrzegl, "Arkusze Google") > 0
    if (klucz = "slides")
        return InStr(bezPrzegl, "Google Slides") > 0 || InStr(bezPrzegl, "Prezentacje Google") > 0
    if (klucz = "drive")
        return InStr(bezPrzegl, "Google Drive") > 0 || InStr(bezPrzegl, "Dysk Google") > 0
    if (klucz = "classroom")
        return InStr(bezPrzegl, "Classroom") > 0
    if (klucz = "mail")
        return InStr(bezPrzegl, "Gmail") > 0 || InStr(bezPrzegl, "Poczta") > 0
    if (klucz = "meet")
        return InStr(bezPrzegl, "Google Meet") > 0 || InStr(bezPrzegl, "Meet") > 0
    return InStr(bezPrzegl, klucz) > 0 || InStr(bezPrzegl, Trim(optCelStrona)) > 0
}

CzyToDocelowaStrona(hwnd) {
    return CzyTytulDocelowejStrony(PobierzTytul(hwnd))
}


; ============================================================
; WBUDOWANY ASYSTENT YT NEXUS AI — ASYSTENT, DIAGNOZA I ZGŁOSZENIA v4.5.5
; ============================================================
PoliczBledyWKonsoli() {
    global logLista
    ile := 0
    for wpis in logLista {
        if (wpis.typ = "ERR")
            ile += 1
    }
    return ile
}


ObliczGeometrieAI() {
    global uiW, uiH
    mw := Clamp(uiW - 52.0, 760.0, Min(uiW - 36.0, 1080.0))
    mh := Clamp(uiH - 48.0, 690.0, Min(uiH - 36.0, 880.0))
    mx := (uiW - mw) * 0.5
    my := (uiH - mh) * 0.5
    padX := 22.0
    inW := mw - padX * 2.0

    tabTrackY := my + 66.0
    inCardX := mx + padX
    inCardY := tabTrackY + 42.0
    inCardW := inW
    inCardH := 118.0
    inBoxX := inCardX + 10.0
    inBoxY := inCardY + 34.0
    inBoxW := inCardW - 20.0
    inBoxH := inCardH - 44.0
    inEditX := inBoxX + 10.0
    inEditY := inBoxY + 6.0
    inEditW := inBoxW - 26.0
    inEditH := inBoxH - 12.0

    actY := inCardY + inCardH + 12.0

    outCardX := mx + padX
    outCardY := actY + 46.0
    outCardW := inW
    outCardH := Max(220.0, (my + mh - 30.0) - outCardY)
    outBoxX := outCardX + 10.0
    outBoxY := outCardY + 36.0
    outBoxW := outCardW - 20.0
    outBoxH := outCardH - 46.0
    outEditX := outBoxX + 10.0
    outEditY := outBoxY + 8.0
    outEditW := outBoxW - 26.0
    outEditH := outBoxH - 16.0

    return {
        mx: mx, my: my, mw: mw, mh: mh, padX: padX,
        tabTrackY: tabTrackY,
        inCardX: inCardX, inCardY: inCardY, inCardW: inCardW, inCardH: inCardH,
        inBoxX: inBoxX, inBoxY: inBoxY, inBoxW: inBoxW, inBoxH: inBoxH,
        inEditX: inEditX, inEditY: inEditY, inEditW: inEditW, inEditH: inEditH,
        actY: actY,
        outCardX: outCardX, outCardY: outCardY, outCardW: outCardW, outCardH: outCardH,
        outBoxX: outBoxX, outBoxY: outBoxY, outBoxW: outBoxW, outBoxH: outBoxH,
        outEditX: outEditX, outEditY: outEditY, outEditW: outEditW, outEditH: outEditH
    }
}

ObliczGeometrieKluczaAI() {
    global uiW, uiH
    mw := Clamp(Min(uiW - 80.0, 560.0), 460.0, 580.0)
    mh := 326.0
    mx := (uiW - mw) * 0.5
    my := (uiH - mh) * 0.5
    inBoxX := mx + 24.0
    inBoxY := my + 114.0
    inBoxW := mw - 48.0
    inBoxH := 38.0
    return {
        mx: mx, my: my, mw: mw, mh: mh,
        inBoxX: inBoxX, inBoxY: inBoxY, inBoxW: inBoxW, inBoxH: inBoxH,
        editX: inBoxX + 12.0, editY: inBoxY + 9.0, editW: inBoxW - 44.0, editH: 20.0
    }
}

DopasujKontrolkiAI() {
    global aiPoleWejscie, aiPoleWynik, aiPoleKlucz, uiScale, scale, ostatniAiFontPt
    if (!aiPoleWejscie || !aiPoleWynik)
        return
    geo := ObliczGeometrieAI()
    fInPt := Clamp(Round(9.5 * (uiScale / Max(0.5, scale)) * 2.0) / 2.0, 8.0, 11.5)
    if (Abs(fInPt - ostatniAiFontPt) >= 0.5) {
        ostatniAiFontPt := fInPt
        fOutPt := Clamp(Round((fInPt - 0.5) * 2.0) / 2.0, 7.5, 11.0)
        try aiPoleWejscie.SetFont("s" fInPt " Norm", "Segoe UI")
        try aiPoleWynik.SetFont("s" fOutPt " Norm", "Consolas")
        if aiPoleKlucz
            try aiPoleKlucz.SetFont("s" fInPt " Norm", "Consolas")
    }
    DllCall("SetWindowPos", "ptr", aiPoleWejscie.Hwnd, "ptr", 0,
        "int", Round(geo.inEditX * uiScale), "int", Round(geo.inEditY * uiScale),
        "int", Max(80, Round(geo.inEditW * uiScale)), "int", Max(32, Round(geo.inEditH * uiScale)), "uint", 0x0114)
    DllCall("SetWindowPos", "ptr", aiPoleWynik.Hwnd, "ptr", 0,
        "int", Round(geo.outEditX * uiScale), "int", Round(geo.outEditY * uiScale),
        "int", Max(80, Round(geo.outEditW * uiScale)), "int", Max(80, Round(geo.outEditH * uiScale)), "uint", 0x0114)
    if aiPoleKlucz {
        gk := ObliczGeometrieKluczaAI()
        DllCall("SetWindowPos", "ptr", aiPoleKlucz.Hwnd, "ptr", 0,
            "int", Round(gk.editX * uiScale), "int", Round(gk.editY * uiScale),
            "int", Max(80, Round(gk.editW * uiScale)), "int", Max(18, Round(gk.editH * uiScale)), "uint", 0x0114)
    }
}

PokazKontrolkiAI() {
    global aiPoleWejscie, aiPoleWynik
    if (!aiPoleWejscie || !aiPoleWynik)
        return
    DopasujKontrolkiAI()
    try DllCall("ShowWindow", "ptr", aiPoleWejscie.Hwnd, "int", 5)
    try DllCall("ShowWindow", "ptr", aiPoleWynik.Hwnd, "int", 5)
    try DllCall("RedrawWindow", "ptr", aiPoleWejscie.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
    try DllCall("RedrawWindow", "ptr", aiPoleWynik.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
}

UkryjKontrolkiAI() {
    global aiPoleWejscie, aiPoleWynik, aiPoleKlucz
    if aiPoleWejscie
        try DllCall("ShowWindow", "ptr", aiPoleWejscie.Hwnd, "int", 0)
    if aiPoleWynik
        try DllCall("ShowWindow", "ptr", aiPoleWynik.Hwnd, "int", 0)
    if aiPoleKlucz {
        try aiPoleKlucz.Value := ""
        try DllCall("ShowWindow", "ptr", aiPoleKlucz.Hwnd, "int", 0)
    }
}

PobierzWidoczneLinieEdit(ctrlHwnd, domyslne := 10) {
    if !ctrlHwnd
        return domyslne
    try {
        rc := Buffer(16, 0)
        DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00B2, "uptr", 0, "ptr", rc.Ptr)
        hPx := NumGet(rc, 12, "int") - NumGet(rc, 4, "int")
        if (hPx <= 0)
            return domyslne
        hFont := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x0031, "uptr", 0, "ptr", 0, "ptr")
        hdc := DllCall("GetDC", "ptr", ctrlHwnd, "ptr")
        if !hdc
            return domyslne
        oldF := hFont ? DllCall("SelectObject", "ptr", hdc, "ptr", hFont, "ptr") : 0
        tm := Buffer(60, 0)
        okTm := DllCall("GetTextMetricsW", "ptr", hdc, "ptr", tm.Ptr, "int")
        if oldF
            DllCall("SelectObject", "ptr", hdc, "ptr", oldF)
        DllCall("ReleaseDC", "ptr", ctrlHwnd, "ptr", hdc)
        if okTm {
            lineH := NumGet(tm, 0, "int")
            if (lineH > 4)
                return Max(2, Floor(hPx / lineH))
        }
    }
    return domyslne
}

PrzewinPoleAiDoPozycji(ctrlHwnd, ly, trackY, trackH, visLines) {
    if (!ctrlHwnd || trackH <= 1.0)
        return
    totLines := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00BA, "uptr", 0, "ptr", 0, "int")
    maxTop := Max(0, totLines - visLines)
    if (maxTop <= 0)
        return
    curTop := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00CE, "uptr", 0, "ptr", 0, "int")
    frac := Clamp((ly - trackY) / trackH, 0.0, 1.0)
    tgtTop := Round(frac * maxTop)
    delta := tgtTop - curTop
    if (delta != 0) {
        DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00B6, "uptr", 0, "ptr", delta)
        RenderUI()
    }
}

PrzewinPoleAiNaDol(ctrlHwnd) {
    if !ctrlHwnd
        return
    tot := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00BA, "uptr", 0, "ptr", 0, "int")
    if (tot > 2)
        DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00B6, "uptr", 0, "ptr", tot)
}

OtworzOknoAI(wymusBledy := false) {
    global okno, poleLink, aiPoleWejscie, aiPoleWynik, aiPoleKlucz, oknoOtwarte, oknoZminimalizowane
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, nagrywanieSkrotu
    global aiTryb, ostatniInterwalAnim

    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (modalTryb = "motyw")
        ZamknijModalOverlay(true, true)
    if aiPoleKlucz
        try DllCall("ShowWindow", "ptr", aiPoleKlucz.Hwnd, "int", 0)
    if (!oknoOtwarte || oknoZminimalizowane)
        PokazOknoPlynnie(true)

    OdtworzDzwiekUI("theme")
    if (wymusBledy || (PoliczBledyWKonsoli() > 0 && Trim(aiPoleWejscie.Value) = ""))
        aiTryb := "diag"

    modalTryb := "ai"
    modalZamykanie := false
    modalAnim := 0.08
    modalHoverId := ""
    modalHoverAnim := Map()

    try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 0)
    pal := PobierzPaleteMotywu()
    try aiPoleWejscie.Opt("+Background" ArgbNaHex6(pal.inputBg))
    try aiPoleWynik.Opt("+Background" ArgbNaHex6(pal.bg1))
    PokazKontrolkiAI()

    if (Trim(aiPoleWynik.Value) = "" || wymusBledy)
        UruchomZapytanieAI(false, false)

    if (ostatniInterwalAnim != 7) {
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
    RenderUI()
    try aiPoleWejscie.Focus()
}

UstawWynikAI(tekst, infoStatus := "", infoAnaliza := "", przewinNaDol := false) {
    global aiPoleWynik, aiStatusInfo, aiAnalizaInfo, aiPromptStats, aiZdrowieInfo, aiZdrowieOk
    global modalTryb, oknoOtwarte, oknoZminimalizowane

    norm := StrReplace(StrReplace(tekst, "`r`n", "`n"), "`n", "`r`n")
    if aiPoleWynik {
        aiPoleWynik.Value := norm
        if przewinNaDol
            PrzewinPoleAiNaDol(aiPoleWynik.Hwnd)
    }

    linieCnt := StrSplit(StrReplace(tekst, "`r`n", "`n"), "`n").Length
    aiPromptStats := StrLen(tekst) " zn. • " linieCnt " linii"
    if (infoStatus != "")
        aiStatusInfo := infoStatus
    if (infoAnaliza != "")
        aiAnalizaInfo := infoAnaliza

    bledyCnt := PoliczBledyWKonsoli()
    uwagi := SprawdzZdrowieAplikacjiAI()
    aiZdrowieOk := (bledyCnt = 0 && uwagi.Length = 0)
    aiZdrowieInfo := (bledyCnt > 0) ? (bledyCnt " ERR") : ((uwagi.Length > 0) ? (uwagi.Length " uwag") : "System OK")

    if (oknoOtwarte && !oknoZminimalizowane && modalTryb = "ai")
        RenderUI()
}

DopiszDoCzatuAI(pytanie, odpowiedz, infoStatus := "", infoAnaliza := "") {
    global aiCzatLog
    czas := Format("{:02}:{:02}", A_Hour, A_Min)
    blok := "[" czas "] TY:  " pytanie "`n"
    blok .= "AI:  " Trim(odpowiedz) "`n"
    if (aiCzatLog != "")
        aiCzatLog .= "`n──────────────────────────────────────────────────────────────────────`n`n" . blok
    else
        aiCzatLog := blok
    UstawWynikAI(aiCzatLog, infoStatus, infoAnaliza, true)
}

; ============================================================
; WŁASNE WEKTOROWE IKONY GDI+ (ZERO EMOJI / ZERO KWADRATÓW TOFU!)
; ============================================================
RysujIkoneWektorowaAI(g, typ, cx, cy, col, r := 5.5) {
    global pSharedPen, fnSetPenColor, fnSetPenWidth, fnDrawLine, fnDrawEllipse
    DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", col)
    DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.35)

    switch typ {
        case "spark":
            ; 4-ramienna gwiazda AI + kropka w środku
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx, "float", cy - r, "float", cx, "float", cy + r)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - r, "float", cy, "float", cx + r, "float", cy)
            d := r * 0.45
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - d, "float", cy - d, "float", cx + d, "float", cy + d)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + d, "float", cy - d, "float", cx - d, "float", cy + d)
            WypelnijKolo(g, cx - 1.8, cy - 1.8, 3.6, col)
        case "key":
            ; Wektorowy klucz (kółko + trzon + 2 ząbki)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - r, "float", cy - 2.6, "float", 5.2, "float", 5.2)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - r + 5.0, "float", cy, "float", cx + r, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + r - 2.2, "float", cy, "float", cx + r - 2.2, "float", cy + 2.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + r, "float", cy, "float", cx + r, "float", cy + 2.2)
        case "chip":
            ; Procesor AI (zaokrąglony kwadrat + rdzeń + piny)
            RysujZaokraglonyRect(g, cx - 3.6, cy - 3.6, 7.2, 7.2, 1.8, 0, col, 1.25)
            WypelnijKolo(g, cx - 1.3, cy - 1.3, 2.6, col)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 1.8, "float", cy - 5.6, "float", cx - 1.8, "float", cy - 3.8)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 1.8, "float", cy - 5.6, "float", cx + 1.8, "float", cy - 3.8)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 1.8, "float", cy + 3.8, "float", cx - 1.8, "float", cy + 5.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 1.8, "float", cy + 3.8, "float", cx + 1.8, "float", cy + 5.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 5.6, "float", cy, "float", cx - 3.8, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 3.8, "float", cy, "float", cx + 5.6, "float", cy)
        case "code":
            ; Nawiasy kodu < / >
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 2.6, "float", cy - 3.2, "float", cx - 5.6, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 5.6, "float", cy, "float", cx - 2.6, "float", cy + 3.2)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 2.6, "float", cy - 3.2, "float", cx + 5.6, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 5.6, "float", cy, "float", cx + 2.6, "float", cy + 3.2)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 1.2, "float", cy - 3.8, "float", cx - 1.2, "float", cy + 3.8)
        case "pulse":
            ; Wykres diagnostyczny / puls EKG
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 5.8, "float", cy, "float", cx - 2.8, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 2.8, "float", cy, "float", cx - 1.0, "float", cy - 4.4)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 1.0, "float", cy - 4.4, "float", cx + 1.4, "float", cy + 4.0)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 1.4, "float", cy + 4.0, "float", cx + 3.0, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 3.0, "float", cy, "float", cx + 5.8, "float", cy)
        case "target":
            ; Celownik (2 kręgi + punkt)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - 5.0, "float", cy - 5.0, "float", 10.0, "float", 10.0)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - 2.4, "float", cy - 2.4, "float", 4.8, "float", 4.8)
            WypelnijKolo(g, cx - 1.0, cy - 1.0, 2.0, col)
        case "export":
            ; Pudełko ze strzałką w prawo-górę (nowy czat)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 4.4, "float", cy - 3.8, "float", cx - 4.4, "float", cy + 4.4)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 4.4, "float", cy + 4.4, "float", cx + 3.8, "float", cy + 4.4)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 4.4, "float", cy - 3.8, "float", cx - 0.6, "float", cy - 3.8)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 3.8, "float", cy + 4.4, "float", cx + 3.8, "float", cy + 0.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 0.6, "float", cy + 0.6, "float", cx + 4.4, "float", cy - 4.4)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 1.2, "float", cy - 4.4, "float", cx + 4.4, "float", cy - 4.4)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 4.4, "float", cy - 4.4, "float", cx + 4.4, "float", cy - 1.2)
        case "radar":
            ; Skaner kart (kółko + promień + środek)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - 4.8, "float", cy - 4.8, "float", 9.6, "float", 9.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx, "float", cy, "float", cx + 3.4, "float", cy - 3.0)
            WypelnijKolo(g, cx - 1.4, cy - 1.4, 2.8, col)
        case "wrench":
            ; Tarcza / narzędzie Auto-Naprawy (tarcza + ptaszek)
            RysujZaokraglonyRect(g, cx - 4.2, cy - 4.6, 8.4, 9.2, 2.6, 0, col, 1.25)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 2.0, "float", cy + 0.2, "float", cx - 0.4, "float", cy + 2.0)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 0.4, "float", cy + 2.0, "float", cx + 2.4, "float", cy - 1.8)
        case "palette":
            ; Dwa nachodzące koła kolorów
            WypelnijKolo(g, cx - 4.6, cy - 2.6, 5.4, col)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - 0.6, "float", cy - 2.6, "float", 5.4, "float", 5.4)
        case "film":
            ; Ikona play w ramce (Tryb filmowy)
            RysujZaokraglonyRect(g, cx - 5.0, cy - 3.8, 10.0, 7.6, 2.0, 0, col, 1.25)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 1.2, "float", cy - 1.8, "float", cx + 2.2, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 2.2, "float", cy, "float", cx - 1.2, "float", cy + 1.8)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 1.2, "float", cy - 1.8, "float", cx - 1.2, "float", cy + 1.8)
        case "copy":
            ; Podwójna kartka (Kopiuj)
            RysujZaokraglonyRect(g, cx - 4.2, cy - 4.6, 6.2, 7.2, 1.4, 0, col, 1.2)
            RysujZaokraglonyRect(g, cx - 1.8, cy - 2.2, 6.2, 7.2, 1.4, 0, col, 1.25)
        case "send":
            ; Strzałka wysyłania
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 4.8, "float", cy, "float", cx + 4.4, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 0.8, "float", cy - 3.4, "float", cx + 4.6, "float", cy)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 0.8, "float", cy + 3.4, "float", cx + 4.6, "float", cy)
        case "clear":
            ; Ikona czyszczenia (X w kółku)
            DllCall(fnDrawEllipse, "ptr", g, "ptr", pSharedPen, "float", cx - 4.8, "float", cy - 4.8, "float", 9.6, "float", 9.6)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx - 2.0, "float", cy - 2.0, "float", cx + 2.0, "float", cy + 2.0)
            DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", cx + 2.0, "float", cy - 2.0, "float", cx - 2.0, "float", cy + 2.0)
    }
}

; ============================================================
; SILNIK JSON + ASYNCHRONICZNE GEMINI API / LOKALNA OLLAMA
; ============================================================
JsonEscape(tekst) {
    out := ""
    len := StrLen(tekst)
    Loop len {
        ch := SubStr(tekst, A_Index, 1)
        kod := Ord(ch)
        if (ch = "\")
            out .= "\\"
        else if (ch = '"')
            out .= '\"'
        else if (kod = 10)
            out .= "\n"
        else if (kod = 13)
            out .= "\r"
        else if (kod = 9)
            out .= "\t"
        else if (kod < 32)
            out .= Format("\u{:04x}", kod)
        else
            out .= ch
    }
    return out
}

JsonParsuj(src) {
    if (Trim(String(src)) = "")
        return ""
    pos := 1
    len := StrLen(src)
    try return JsonCzytajWartosc(src, &pos, len, 0)
    return ""
}

JsonPominSpacje(src, &pos, len) {
    while (pos <= len) {
        ch := Ord(SubStr(src, pos, 1))
        if (ch = 32 || ch = 9 || ch = 10 || ch = 13)
            pos += 1
        else
            break
    }
}

JsonCzytajWartosc(src, &pos, len, depth) {
    if (depth > 32)
        throw Error("JSON depth limit")
    JsonPominSpacje(src, &pos, len)
    if (pos > len)
        throw Error("JSON EOF")
    ch := SubStr(src, pos, 1)
    if (ch = "{")
        return JsonCzytajObiekt(src, &pos, len, depth + 1)
    if (ch = "[")
        return JsonCzytajTablice(src, &pos, len, depth + 1)
    if (ch = '"')
        return JsonCzytajString(src, &pos, len)
    if (SubStr(src, pos, 4) = "true") {
        pos += 4
        return true
    }
    if (SubStr(src, pos, 5) = "false") {
        pos += 5
        return false
    }
    if (SubStr(src, pos, 4) = "null") {
        pos += 4
        return ""
    }
    if RegExMatch(src, "A)-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?", &mn, pos) {
        pos += mn.Len
        return Number(mn[0])
    }
    throw Error("JSON unexpected char at " pos)
}

JsonCzytajObiekt(src, &pos, len, depth) {
    obj := Map()
    obj.CaseSense := "On"
    pos += 1
    JsonPominSpacje(src, &pos, len)
    if (pos <= len && SubStr(src, pos, 1) = "}") {
        pos += 1
        return obj
    }
    while (pos <= len) {
        JsonPominSpacje(src, &pos, len)
        if (SubStr(src, pos, 1) != '"')
            throw Error("JSON expected key")
        k := JsonCzytajString(src, &pos, len)
        JsonPominSpacje(src, &pos, len)
        if (SubStr(src, pos, 1) != ":")
            throw Error("JSON expected colon")
        pos += 1
        v := JsonCzytajWartosc(src, &pos, len, depth)
        obj[k] := v
        JsonPominSpacje(src, &pos, len)
        nxt := SubStr(src, pos, 1)
        if (nxt = "}") {
            pos += 1
            return obj
        }
        if (nxt != ",")
            throw Error("JSON expected comma")
        pos += 1
    }
    throw Error("JSON unterminated object")
}

JsonCzytajTablice(src, &pos, len, depth) {
    arr := []
    pos += 1
    JsonPominSpacje(src, &pos, len)
    if (pos <= len && SubStr(src, pos, 1) = "]") {
        pos += 1
        return arr
    }
    while (pos <= len) {
        arr.Push(JsonCzytajWartosc(src, &pos, len, depth))
        JsonPominSpacje(src, &pos, len)
        nxt := SubStr(src, pos, 1)
        if (nxt = "]") {
            pos += 1
            return arr
        }
        if (nxt != ",")
            throw Error("JSON expected comma in array")
        pos += 1
    }
    throw Error("JSON unterminated array")
}

JsonCzytajString(src, &pos, len) {
    pos += 1
    out := ""
    while (pos <= len) {
        ch := SubStr(src, pos, 1)
        if (ch = '"') {
            pos += 1
            return out
        }
        if (ch = "\") {
            pos += 1
            esc := SubStr(src, pos, 1)
            switch esc {
                case '"': out .= '"'
                case "\": out .= "\"
                case "/": out .= "/"
                case "b": out .= Chr(8)
                case "f": out .= Chr(12)
                case "n": out .= "`n"
                case "r": out .= "`r"
                case "t": out .= "`t"
                case "u":
                    hx := SubStr(src, pos + 1, 4)
                    if RegExMatch(hx, "i)^[0-9a-f]{4}$") {
                        cp := Integer("0x" hx)
                        if (cp >= 0xD800 && cp <= 0xDBFF && SubStr(src, pos + 5, 2) = "\u") {
                            hx2 := SubStr(src, pos + 7, 4)
                            if RegExMatch(hx2, "i)^[0-9a-f]{4}$") {
                                cp2 := Integer("0x" hx2)
                                if (cp2 >= 0xDC00 && cp2 <= 0xDFFF) {
                                    fullCp := 0x10000 + ((cp - 0xD800) << 10) + (cp2 - 0xDC00)
                                    out .= Chr(fullCp)
                                    pos += 11
                                    continue
                                }
                            }
                        }
                        out .= Chr(cp)
                        pos += 5
                        continue
                    }
                    out .= "\u"
                default: out .= esc
            }
            pos += 1
        } else {
            out .= ch
            pos += 1
        }
    }
    throw Error("JSON unterminated string")
}

PobierzTekstChangelog() {
    txt := "HISTORIA ZMIAN — YOUTUBE NEXUS HUB (WSZYSTKIE WYDANIA GITHUB)`r`n"
    txt .= "============================================================`r`n`r`n"
    txt .= "v4.5.5 (2026-12-31)`r`n"
    txt .= "  • Nowy silnik AI: modele gemini-3.5-flash-lite / gemini-3.8-flash, pełny parser JSON (zero wycieku myśli), dłuższy timeout Ollamy (90 s).`r`n"
    txt .= "  • Naprawione polskie komendy ((*UCP) dla ścisz/podgłoś/dźwięki/hud) i kalkulator (.5, potęgi ^, procenty, pytania).`r`n"
    txt .= "  • Naprawione Zgłoś problem (URL do 7500 zn., wieloliniowe opisy, Windows 11, bezpieczniejsza anonimizacja).`r`n"
    txt .= "  • Podgląd historii wszystkich wydań GitHub po kliknięciu numeru wersji w górnym pasku.`r`n`r`n"
    txt .= "v4.5.0 (2026-12-31)`r`n"
    txt .= "  • Spójność skanowania lokalnego folderu aktualizacji oraz nazewnictwa wariantów paczek ZIP.`r`n`r`n"
    txt .= "v4.4.5 (2026-12-31)`r`n"
    txt .= "  • Rozpoznawanie edycji i deterministyczny priorytet lokalnych paczek ZIP tej samej wersji (bez pętli przeładowań).`r`n`r`n"
    txt .= "v4.4.0 (2026-12-30)`r`n"
    txt .= "  • Wielowarstwowa ikona yt_nexus.ico (16–256 px) w paczce ZIP (7 plików), w instalatorze, zasobniku, autostarcie i oknie (WM_SETICON).`r`n`r`n"
    txt .= "v4.3.5 (2026-12-30)`r`n"
    txt .= "  • Uproszczone 3-zakładkowe AI Studio dla użytkowników (Asystent, Diagnoza, Zgłoś problem — zero zbierania IP, zero funkcji dev).`r`n`r`n"
    txt .= "v4.3.0 (2026-12-30)`r`n"
    txt .= "  • Audyt kodu: ochrona SSRF, czyszczenie pola klucza API, UplyneloMs(), bezpieczne operacje schowka i osłony GDI+.`r`n`r`n"
    txt .= "v4.2.5 (2026-12-30)`r`n"
    txt .= "  • Limity bazy YT (<=500), maskowanie x-goog-api-key, migracja z Pulpitu do YT_Nexus_Hub.ahk, poprawki waveOut.`r`n`r`n"
    txt .= "v4.2.0 (2026-12-29)`r`n"
    txt .= "  • Zamknięte wycieki ADODB.Stream i bibliotek GDI+, bezpieczniejszy deinstalator i aktualizacje.`r`n`r`n"
    txt .= "v4.1.5 (2026-12-29)`r`n"
    txt .= "  • Lekki Ustaw_Folder_Update.bat (natywny wybór folderu /pick-folder w AutoHotkey v2, bez PowerShell i reg add).`r`n`r`n"
    txt .= "v4.1.0 (2026-12-29)`r`n"
    txt .= "  • Lekki Zainstaluj_YT_Nexus.bat i natywna instalacja /install przez podpisany AutoHotkey64.exe.`r`n`r`n"
    txt .= "v4.0.5 (2026-12-29)`r`n"
    txt .= "  • Limit 150 MB rozpakowanego ZIP, ochrona przed podwójnym zwolnieniem czcionki GDI+, walidacja klucza API.`r`n`r`n"
    txt .= "v4.0.0 (2026-12-29)`r`n"
    txt .= "  • Przejście numeracji z v3.9.5 na v4.0.0 i ujednolicenie nazw wszystkich plików.`r`n`r`n"
    txt .= "v3.9.5 (2026-12-29)`r`n"
    txt .= "  • Szyfrowanie klucza API przez Windows DPAPI, wymuszone HTTPS / TLS 1.2+, ochrona ZIP-Slip i czystsze repozytorium.`r`n`r`n"
    txt .= "v3.9.0 (2026-12-28)`r`n"
    txt .= "  • Repozytorium aktualizacji ustawione fabrycznie i zablokowane na Sn6000w/YT-Nexus-Hub.`r`n`r`n"
    txt .= "v3.8.5 (2026-12-27)`r`n"
    txt .= "  • Automatyczna naprawa starego wpisu repozytorium w rejestrze (brak HTTP 404 po migracji z v3.6.5).`r`n`r`n"
    txt .= "v3.8.0 (2026-12-27)`r`n"
    txt .= "  • Uproszczony instalator i aktualizacje przez wbudowane tar.exe oraz odświeżone README.`r`n`r`n"
    txt .= "v3.7.5 (2026-12-27)`r`n"
    txt .= "  • Publikacja gotowych paczek ZIP bezpośrednio w zakładce GitHub Releases.`r`n`r`n"
    txt .= "v3.7.0 (2026-12-27)`r`n"
    txt .= "  • Poprawki ścieżek ze spacjami, rozpoznawania wersji .exe oraz pierwsze podłączenie aktualizacji GitHub."
    return txt
}

OtworzOknoChangelog() {
    global okno, poleLink, aiPoleWejscie, aiPoleWynik, aiPoleKlucz, oknoOtwarte, oknoZminimalizowane
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, nagrywanieSkrotu, ostatniInterwalAnim
    if (nagrywanieSkrotu != "")
        AnulujNagrywanieSkrotu()
    if (!oknoOtwarte || oknoZminimalizowane)
        PokazOknoPlynnie(true)
    OdtworzDzwiekUI("click")
    modalTryb := "changelog"
    modalZamykanie := false
    modalAnim := 0.08
    modalHoverId := ""
    modalHoverAnim := Map()
    try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 0)
    if aiPoleWejscie
        try DllCall("ShowWindow", "ptr", aiPoleWejscie.Hwnd, "int", 0)
    if aiPoleKlucz {
        try aiPoleKlucz.Value := ""
        try DllCall("ShowWindow", "ptr", aiPoleKlucz.Hwnd, "int", 0)
    }
    pal := PobierzPaleteMotywu()
    if aiPoleWynik {
        try aiPoleWynik.Opt("+Background" ArgbNaHex6(pal.bg1))
        aiPoleWynik.Value := PobierzTekstChangelog()
        geo := ObliczGeometrieAI()
        DllCall("SetWindowPos", "ptr", aiPoleWynik.Hwnd, "ptr", 0,
            "int", Round((geo.mx + 30) * uiScale), "int", Round((geo.my + 74) * uiScale),
            "int", Max(120, Round((geo.mw - 60) * uiScale)), "int", Max(140, Round((geo.mh - 134) * uiScale)), "uint", 0x0114)
        try DllCall("ShowWindow", "ptr", aiPoleWynik.Hwnd, "int", 5)
        try DllCall("RedrawWindow", "ptr", aiPoleWynik.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
        try DllCall("SendMessageW", "ptr", aiPoleWynik.Hwnd, "uint", 0x00B1, "uptr", 0, "ptr", 0)
        try DllCall("SendMessageW", "ptr", aiPoleWynik.Hwnd, "uint", 0x00B7, "uptr", 0, "ptr", 0)
    }
    if (ostatniInterwalAnim != 7) {
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
    RenderUI()
}

RysujModalChangelog(g, pal, pulse, mixA, eased, hovOf, hbs) {
    global modalCardRect, czcionki, formaty, aiPoleWynik, APP_VERSION
    geo := ObliczGeometrieAI()
    mx := geo.mx, my := geo.my, mw := geo.mw, mh := geo.mh
    modalCardRect := { x: mx, y: my, w: mw, h: mh }
    bdrCol := MieszajKolor(pal.accent1, pal.accent2, mixA)
    RysujZewnetrznaPoswiateKarty(g, mx, my, mw, mh, 24, bdrCol, 0.58 * eased)
    RysujZaokraglonyRect(g, mx - 10, my - 4, mw + 20, mh + 22, 28, (Round(135 * eased) << 24) | 0x000000, 0, 0)
    RysujZaokraglonyGradientRect(g, mx, my, mw, mh, 24,
        (Round(250 * eased) << 24) | (pal.bg1 & 0xFFFFFF),
        (Round(250 * eased) << 24) | (pal.bg2 & 0xFFFFFF),
        (Round(195 * eased) << 24) | (bdrCol & 0xFFFFFF), 1.45)

    WypelnijKolo(g, mx + 18, my + 14, 36, (0x26 << 24) | (pal.accent2 & 0xFFFFFF))
    RysujZaokraglonyGradientRect(g, mx + 22, my + 18, 28, 28, 14, pal.accent1, pal.accent2, 0x90FFFFFF, 1.0)
    RysujIkoneWektorowaAI(g, "spark", mx + 36.0, my + 32.0, 0xFFFFFFFF, 5.8)

    RysujTekst(g, "Lista zmian — wszystkie wydania GitHub", mx + 60, my + 14, mw - 230, 22, czcionki["brand"], 0xFFFFFFFF, formaty["leftM"])
    RysujTekst(g, "Aktualna wersja: v" APP_VERSION "  •  18 wydań (v3.7.0 → v" APP_VERSION ")", mx + 60, my + 36, mw - 230, 16, czcionki["tiny"], 0xFFB8C5DB, formaty["leftM"])

    clX := mx + mw - 50
    hCl := hovOf("chgClose")
    RysujZaokraglonyRect(g, clX, my + 18, 28, 28, 14,
        MieszajKolor(pal.glassBg, 0xCCF43F5E, hCl), MieszajKolor(0x4CFFFFFF, 0xF0FFFFFF, hCl), 1.0)
    RysujTekst(g, "✕", clX, my + 18, 28, 28, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    hbs.Push({ id: "chgClose", x: clX, y: my + 18, w: 28, h: 28 })

    RysujZaokraglonyRect(g, mx + 20, my + 66, mw - 40, mh - 118, 14, (0xF2 << 24) | (pal.bg1 & 0xFFFFFF), (0x5A << 24) | (pal.accent2 & 0xFFFFFF), 1.0)
    if (aiPoleWynik && RysujSuwakScrollAiInApp(g, aiPoleWynik.Hwnd, mx + mw - 26, my + 74, mh - 134, 20, pal, hovOf("chgScr")))
        hbs.Push({ id: "chgScr", x: mx + mw - 34, y: my + 74, w: 14, h: mh - 134 })

    hGh := hovOf("chgGitHub")
    RysujZaokraglonyGradientRect(g, mx + 20, my + mh - 42, 198, 28, 14,
        MieszajKolor(pal.accent1, 0xFFFFFFFF, hGh * 0.16),
        MieszajKolor(pal.accent2, 0xFFFFFFFF, hGh * 0.16), 0xB8FFFFFF, 1.0)
    RysujTekst(g, "Otwórz wydania na GitHubie", mx + 20, my + mh - 42, 198, 28, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    hbs.Push({ id: "chgGitHub", x: mx + 20, y: my + mh - 42, w: 198, h: 28 })

    RysujTekst(g, "Esc lub kliknij obok, aby zamknąć", mx + 230, my + mh - 42, mw - 250, 28, czcionki["tiny"], 0x99CBD5E1, formaty["rightM"])
}

SanityzujTekstWieloliniowy(tekst) {
    s := StrReplace(StrReplace(String(tekst), "`r`n", "`n"), "`r", "`n")
    s := RegExReplace(s, "[\x00-\x08\x0B\x0C\x0E-\x1F]+", " ")
    s := RegExReplace(s, "AIza[0-9A-Za-z_\-]{15,}", "[UKRYTY_KLUCZ_API]")
    s := RegExReplace(s, "(?:ghp|gho)_[0-9A-Za-z]{16,}", "[UKRYTY_TOKEN_GH]")
    s := RegExReplace(s, "github_pat_[0-9A-Za-z_]{16,}", "[UKRYTY_TOKEN_GH]")
    s := RegExReplace(s, "sk-[0-9A-Za-z_\-]{18,}", "[UKRYTY_KLUCZ_API]")
    s := RegExReplace(s, "AKIA[0-9A-Z]{16}", "[UKRYTY_KLUCZ]")
    s := RegExReplace(s, "i)([?&]key=)[^&\s]+", "$1[UKRYTY]")
    s := RegExReplace(s, "i)(x-goog-api-key\s*[:=]\s*)\S+", "$1[UKRYTY]")
    s := RegExReplace(s, "i)(Bearer\s+)[A-Za-z0-9._\-]{16,}", "$1[UKRYTY]")
    return s
}

PobierzNazweSystemuDoRaportu() {
    if RegExMatch(A_OSVersion, "^10\.0\.(\d+)$", &mOs) {
        bld := Integer(mOs[1])
        return (bld >= 22000 ? "Windows 11" : "Windows 10") " (build " bld ")"
    }
    return "Windows " A_OSVersion
}

JsonOdkodujString(raw) {
    out := ""
    i := 1
    len := StrLen(raw)
    while (i <= len) {
        ch := SubStr(raw, i, 1)
        if (ch = "\" && i < len) {
            nxt := SubStr(raw, i + 1, 1)
            switch nxt {
                case "n":
                    out .= "`n"
                    i += 2
                case "r":
                    out .= "`r"
                    i += 2
                case "t":
                    out .= "`t"
                    i += 2
                case "b":
                    out .= Chr(8)
                    i += 2
                case "f":
                    out .= Chr(12)
                    i += 2
                case '"':
                    out .= '"'
                    i += 2
                case "\":
                    out .= "\"
                    i += 2
                case "/":
                    out .= "/"
                    i += 2
                case "u":
                    hex4 := SubStr(raw, i + 2, 4)
                    if RegExMatch(hex4, "i)^[0-9a-f]{4}$") {
                        cp := Integer("0x" hex4)
                        if (cp >= 0xD800 && cp <= 0xDBFF && SubStr(raw, i + 6, 2) = "\u") {
                            hexLow := SubStr(raw, i + 8, 4)
                            if RegExMatch(hexLow, "i)^[0-9a-f]{4}$") {
                                cp2 := Integer("0x" hexLow)
                                if (cp2 >= 0xDC00 && cp2 <= 0xDFFF) {
                                    fullCp := 0x10000 + ((cp - 0xD800) << 10) + (cp2 - 0xDC00)
                                    out .= Chr(fullCp)
                                    i += 12
                                    continue
                                }
                            }
                        }
                        out .= Chr(cp)
                        i += 6
                    } else {
                        out .= "\u"
                        i += 2
                    }
                default:
                    out .= nxt
                    i += 2
            }
        } else {
            out .= ch
            i += 1
        }
    }
    return out
}

JsonWyciagnijTekstGemini(jsonStr, czyOllama := false) {
    if (Trim(String(jsonStr)) = "")
        return { ok: false, tekst: "Otrzymano pustą odpowiedź od serwera AI.", code: 0 }

    parsed := JsonParsuj(jsonStr)
    if (IsObject(parsed) && parsed is Map) {
        if czyOllama {
            if (parsed.Has("error") && parsed["error"] != "")
                return { ok: false, tekst: "Błąd Ollama: " String(parsed["error"]), code: 500 }
            if (parsed.Has("message") && parsed["message"] is Map && parsed["message"].Has("content")) {
                cOl := Trim(String(parsed["message"]["content"]))
                if (cOl != "")
                    return { ok: true, tekst: cOl, code: 200 }
            }
            if (parsed.Has("response") && Trim(String(parsed["response"])) != "")
                return { ok: true, tekst: Trim(String(parsed["response"])), code: 200 }
            return { ok: false, tekst: "Lokalna Ollama nie zwróciła treści odpowiedzi (sprawdź nazwę modelu).", code: 500 }
        }

        if (parsed.Has("error") && parsed["error"] is Map) {
            errObj := parsed["error"]
            errCode := (errObj.Has("code") && RegExMatch(String(errObj["code"]), "^\d+$")) ? Integer(errObj["code"]) : 0
            errMsg := errObj.Has("message") ? String(errObj["message"]) : "Nieznany błąd API"
            return { ok: false, tekst: "Błąd Gemini API (" errCode "): " errMsg, code: errCode }
        }

        if (parsed.Has("candidates") && parsed["candidates"] is Array && parsed["candidates"].Length >= 1) {
            cand := parsed["candidates"][1]
            if (cand is Map && cand.Has("content") && cand["content"] is Map && cand["content"].Has("parts") && cand["content"]["parts"] is Array) {
                wynik := ""
                for pt in cand["content"]["parts"] {
                    if !(pt is Map)
                        continue
                    if (pt.Has("thought") && pt["thought"] = true)
                        continue
                    if (pt.Has("text") && pt["text"] != "")
                        wynik .= (wynik != "" ? "`n" : "") . String(pt["text"])
                }
                if (Trim(wynik) != "")
                    return { ok: true, tekst: Trim(wynik), code: 200 }
            }
        }
        return { ok: false, tekst: "Model nie zwrócił tekstu odpowiedzi (sprawdź limit zapytań lub treść pytania).", code: 0 }
    }
    return { ok: false, tekst: "Nie udało się odczytać odpowiedzi JSON z serwera AI.", code: 0 }
}

TekstNaBajtyUTF8(tekst) {
    stream := ComObject("ADODB.Stream")
    stream.Type := 2
    stream.Charset := "utf-8"
    stream.Open()
    try {
        stream.WriteText(tekst)
        stream.Position := 0
        stream.Type := 1
        if (stream.Size >= 3)
            stream.Position := 3
        return stream.Read()
    } finally {
        try stream.Close()
    }
}

CzyTrybOllama() {
    global optGeminiApiKey
    return (SubStr(StrLower(Trim(optGeminiApiKey)), 1, 6) = "ollama")
}

PobierzNazweModeluOllama() {
    global optGeminiApiKey
    t := Trim(optGeminiApiKey)
    if RegExMatch(t, "i)^ollama\s*:\s*(.+)$", &m)
        return Trim(m[1])
    return "llama3.2"
}

KonfigurujKluczGeminiGUI() {
    global okno, poleLink, aiPoleWejscie, aiPoleWynik, aiPoleKlucz, optGeminiApiKey, optGeminiModel
    global modalTryb, modalZamykanie, modalAnim, modalHoverId, modalHoverAnim, aiKluczStatus, ostatniInterwalAnim

    schowek := ""
    try schowek := Trim(A_Clipboard)
    maKluczWSchowku := (RegExMatch(schowek, "^AIza[0-9A-Za-z_\-]{20,100}$") && WalidujKluczAPI(schowek).ok && schowek != optGeminiApiKey)

    if aiPoleWejscie
        try DllCall("ShowWindow", "ptr", aiPoleWejscie.Hwnd, "int", 0)
    if aiPoleWynik
        try DllCall("ShowWindow", "ptr", aiPoleWynik.Hwnd, "int", 0)
    try DllCall("ShowWindow", "ptr", poleLink.Hwnd, "int", 0)

    pal := PobierzPaleteMotywu()
    if aiPoleKlucz {
        try aiPoleKlucz.Opt("+Background" ArgbNaHex6(pal.inputBg))
        aiPoleKlucz.Value := optGeminiApiKey
    }
    aiKluczStatus := (optGeminiApiKey != "") ? ("Aktywny: " MaskujKluczAPI(optGeminiApiKey) (CzyTrybOllama() ? " (lokalny)" : " (zaszyfrowany DPAPI)")) : "Wklej klucz Gemini (AIza...) lub wpisz ollama:llama3.2"

    modalTryb := "aiKey"
    modalZamykanie := false
    modalAnim := 1.0
    modalHoverId := ""
    modalHoverAnim := Map()

    DopasujKontrolkiAI()
    if aiPoleKlucz {
        try DllCall("ShowWindow", "ptr", aiPoleKlucz.Hwnd, "int", 5)
        try DllCall("RedrawWindow", "ptr", aiPoleKlucz.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
    }
    if (ostatniInterwalAnim != 7) {
        ostatniInterwalAnim := 7
        SetTimer(AnimTick, 7)
    }
    RenderUI()
    if aiPoleKlucz {
        try aiPoleKlucz.Focus()
        try PostMessage(0x00B1, 0, -1, , aiPoleKlucz.Hwnd)
    }
}

ZamknijModalKluczAI() {
    global aiPoleKlucz, aiPoleWejscie, modalTryb, modalZamykanie, modalHoverId, modalHoverAnim
    if aiPoleKlucz {
        try aiPoleKlucz.Value := ""
        try DllCall("ShowWindow", "ptr", aiPoleKlucz.Hwnd, "int", 0)
    }
    modalTryb := "ai"
    modalZamykanie := false
    modalHoverId := ""
    modalHoverAnim := Map()
    PokazKontrolkiAI()
    RenderUI()
    if aiPoleWejscie
        try aiPoleWejscie.Focus()
}

ZapiszModalKluczAI() {
    global aiPoleKlucz, optGeminiApiKey, optGeminiModel, aiKluczStatus
    nowyKlucz := aiPoleKlucz ? Trim(aiPoleKlucz.Value) : ""

    if (nowyKlucz = "") {
        optGeminiApiKey := ""
        ZapiszUstawienia()
        OdtworzDzwiekUI("off")
        LogujZdarzenie("ACT", "YT Nexus AI: usunięto klucz API (tryb Lokalny Offline)")
        PokazHUD("Tryb AI: Lokalny Offline", 0xFF94A3B8)
        ZamknijModalKluczAI()
        UstawWynikAI("Przełączono na wbudowany tryb lokalny (sterowanie aplikacją po polsku, skaner kart, profile i kalkulator).",
            "Tryb Lokalny Offline", "Wpisz polecenie i naciśnij Enter")
        return
    }

    wal := WalidujKluczAPI(nowyKlucz)
    if !wal.ok {
        aiKluczStatus := "Nieprawidłowy format — wklej AIza... lub ollama:model"
        OdtworzDzwiekUI("warn")
        LogujZdarzenie("WARN", "YT Nexus AI: odrzucono nieprawidłowy format klucza API")
        PokazHUD("Nieprawidłowy format klucza (AIza... lub ollama:model)", 0xFFF43F5E)
        RenderUI()
        return
    }
    optGeminiApiKey := wal.wartosc
    ZapiszUstawienia()
    OdtworzDzwiekUI("update")
    ZamknijModalKluczAI()
    if CzyTrybOllama() {
        mOl := PobierzNazweModeluOllama()
        LogujZdarzenie("OK", "YT Nexus AI: włączono lokalny serwer Ollama (" mOl ")")
        PokazHUD("Połączono z Ollama (" mOl ")", PobierzPaleteMotywu().autoAccent)
        UstawWynikAI("Aktywowano lokalny serwer Ollama!`nModel: " mOl " (http://127.0.0.1:11434)`n`nWpisz pytanie lub polecenie i naciśnij Enter.",
            "Ollama aktywna (" mOl ")", "Lokalny LLM gotowy")
    } else {
        LogujZdarzenie("OK", "YT Nexus AI: zapisano klucz Gemini API (" optGeminiModel ")")
        PokazHUD("Zapisano klucz Gemini API (" optGeminiModel ")", PobierzPaleteMotywu().autoAccent)
        UstawWynikAI("Zapisano klucz Gemini API!`nAktywny model: " optGeminiModel "`n`nMożesz pytać po polsku albo wydawać polecenia (np. tryb filmowy, głośność 30%, 185s na mm:ss)!",
            "Gemini API aktywne (" optGeminiModel ")", "Cloud AI gotowe")
    }
}

RysujModalKluczAI(g, pal, pulse, mixA, eased, hovOf, hbs) {
    global modalCardRect, czcionki, formaty, optGeminiApiKey, optGeminiModel, aiKluczStatus
    global pSharedPen, fnSetPenColor, fnSetPenWidth, fnDrawLine

    gk := ObliczGeometrieKluczaAI()
    mx := gk.mx, my := gk.my, mw := gk.mw, mh := gk.mh
    modalCardRect := { x: mx, y: my, w: mw, h: mh }

    bdrCol := MieszajKolor(pal.accent1, pal.accent2, mixA)
    RysujZewnetrznaPoswiateKarty(g, mx, my, mw, mh, 22, bdrCol, 0.70 * eased)
    RysujZaokraglonyRect(g, mx - 10, my - 4, mw + 20, mh + 20, 26, (Round(145 * eased) << 24) | 0x000000, 0, 0)
    RysujZaokraglonyGradientRect(g, mx, my, mw, mh, 22,
        (Round(250 * eased) << 24) | (pal.bg1 & 0xFFFFFF),
        (Round(250 * eased) << 24) | (pal.bg2 & 0xFFFFFF),
        (Round(210 * eased) << 24) | (bdrCol & 0xFFFFFF), 1.45)

    ; Nagłówek
    WypelnijKolo(g, mx + 20, my + 16, 40, (0x28 << 24) | (pal.accent2 & 0xFFFFFF))
    RysujZaokraglonyGradientRect(g, mx + 24, my + 20, 32, 32, 16, pal.accent1, pal.accent2, 0x90FFFFFF, 1.0)
    RysujIkoneWektorowaAI(g, "key", mx + 40.0, my + 36.0, 0xFFFFFFFF, 5.8)

    ; Status połączenia + przycisk X
    clX := mx + mw - 48
    hCl := hovOf("akClose")
    RysujZaokraglonyRect(g, clX, my + 20, 28, 28, 14,
        MieszajKolor(pal.glassBg, 0xCCF43F5E, hCl), MieszajKolor(0x4CFFFFFF, 0xF0FFFFFF, hCl), 1.0)
    RysujTekst(g, "✕", clX, my + 20, 28, 28, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    hbs.Push({ id: "akClose", x: clX, y: my + 20, w: 28, h: 28 })

    maK := (optGeminiApiKey != "")
    stCol := maK ? pal.autoAccent : 0xFF94A3B8
    stTxt := CzyTrybOllama() ? "Ollama: ON" : (maK ? "Gemini: ON" : "Offline")
    stW := 94.0, stX := clX - 10 - stW
    hdrKW := Max(120.0, stX - (mx + 66.0) - 8.0)
    RysujTekst(g, "Połączenie z modelem AI", mx + 66, my + 16, hdrKW, 22, czcionki["cardH"], 0xFFFFFFFF, formaty["leftM"])
    RysujTekst(g, "Gemini 2.5 Flash / Pro API lub lokalna Ollama", mx + 66, my + 39, hdrKW, 16, czcionki["tiny"], 0xFF94A3B8, formaty["leftM"])
    RysujZaokraglonyRect(g, stX, my + 22, stW, 24, 12, (0x3A << 24) | (stCol & 0xFFFFFF), (0x88 << 24) | (stCol & 0xFFFFFF), 0.95)
    WypelnijKolo(g, stX + 11, my + 31, 6, stCol)
    RysujTekst(g, stTxt, stX + 18, my + 22, stW - 22, 24, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])

    DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (0x28 << 24) | (pal.accent3 & 0xFFFFFF))
    DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.0)
    DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", mx + 24, "float", my + 66, "float", mx + mw - 24, "float", my + 66)

    ; Pole wprowadzania klucza (ciemne, spójne ze szkłem aplikacji)
    RysujTekst(g, "Klucz Gemini API (AIza...) lub model Ollama (ollama:llama3.2):", mx + 24, my + 84, mw - 48, 20, czcionki["pill"], 0xFFE2E8F0, formaty["leftM"])
    RysujZaokraglonyRect(g, gk.inBoxX, gk.inBoxY, gk.inBoxW, gk.inBoxH, 14, pal.inputBg, (0x88 << 24) | (pal.accent2 & 0xFFFFFF), 1.2)
    hClrI := hovOf("akClearInput")
    RysujTekst(g, "×", gk.inBoxX + gk.inBoxW - 30, gk.inBoxY + 5, 26, 28, czcionki["cardH"],
        MieszajKolor(0xFF64748B, 0xFFF8FAFC, hClrI), formaty["center"])
    hbs.Push({ id: "akClearInput", x: gk.inBoxX + gk.inBoxW - 30, y: gk.inBoxY + 4, w: 26, h: 30 })

    ; 3 szybkie akcje pod polem
    pY := gk.inBoxY + gk.inBoxH + 14.0
    pGap := 8.0
    pW := Floor((gk.inBoxW - pGap * 2.0) / 3.0)
    pX1 := gk.inBoxX
    pX2 := pX1 + pW + pGap
    pX3 := pX2 + pW + pGap
    pW3 := (gk.inBoxX + gk.inBoxW) - pX3

    akPills := [
        { id: "akPaste",  x: pX1, w: pW,  ico: "copy",   txt: "Wklej ze schowka" },
        { id: "akOpen",   x: pX2, w: pW,  ico: "export", txt: "Pobierz klucz" },
        { id: "akOllama", x: pX3, w: pW3, ico: "chip",   txt: "Użyj Ollama" }
    ]
    for ap in akPills {
        hP := hovOf(ap.id)
        pyL := pY - 1.2 * hP
        RysujZaokraglonyRect(g, ap.x, pyL, ap.w, 30, 15,
            MieszajKolor(pal.glassBg, (0x9C << 24) | (pal.accent2 & 0xFFFFFF), hP),
            MieszajKolor((0x56 << 24) | (pal.cardBorder & 0xFFFFFF), 0xE8FFFFFF, hP), 1.0)
        RysujIkoneWektorowaAI(g, ap.ico, ap.x + 17.0, pyL + 15.0, MieszajKolor(pal.accent2, 0xFFFFFFFF, hP), 4.6)
        RysujTekst(g, ap.txt, ap.x + 25, pyL, ap.w - 30, 30, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
        hbs.Push({ id: ap.id, x: ap.x, y: pY, w: ap.w, h: 30 })
    }

    ; Pasek informacyjny
    infY := pY + 42.0
    RysujZaokraglonyRect(g, gk.inBoxX, infY, gk.inBoxW, 28, 12, (0x62 << 24) | (pal.glassBg & 0xFFFFFF), (0x34 << 24) | (pal.cardBorder & 0xFFFFFF), 0.9)
    WypelnijKolo(g, gk.inBoxX + 12, infY + 11, 6, pal.accent2)
    RysujTekst(g, aiKluczStatus, gk.inBoxX + 24, infY, gk.inBoxW - 34, 28, czcionki["tiny"], 0xFFB8C5DB, formaty["leftM"])

    ; Dolne przyciski (Usuń klucz / Anuluj / Zapisz)
    ftY := my + mh - 52.0
    hDel := hovOf("akDelete")
    RysujZaokraglonyRect(g, mx + 24, ftY - 1.2 * hDel, 154, 34, 17,
        MieszajKolor(pal.glassBg, 0x9CF43F5E, hDel), MieszajKolor(0x52FDA4AF, 0xF0FFFFFF, hDel), 1.0)
    RysujIkoneWektorowaAI(g, "clear", mx + 41.0, ftY + 17.0 - 1.2 * hDel, MieszajKolor(0xFFFDA4AF, 0xFFFFFFFF, hDel), 4.6)
    RysujTekst(g, "Tryb Offline (usuń)", mx + 48, ftY - 1.2 * hDel, 124, 34, czcionki["tiny"], MieszajKolor(0xFFFDA4AF, 0xFFFFFFFF, hDel), formaty["center"])
    hbs.Push({ id: "akDelete", x: mx + 24, y: ftY, w: 154, h: 34 })

    hCan := hovOf("akCancel")
    RysujZaokraglonyRect(g, mx + mw - 246, ftY - 1.2 * hCan, 92, 34, 17,
        MieszajKolor(pal.glassBg, 0x88334155, hCan), MieszajKolor(0x48FFFFFF, 0xD8FFFFFF, hCan), 1.0)
    RysujTekst(g, "Anuluj", mx + mw - 246, ftY - 1.2 * hCan, 92, 34, czcionki["tiny"], 0xFFE2E8F0, formaty["center"])
    hbs.Push({ id: "akCancel", x: mx + mw - 246, y: ftY, w: 92, h: 34 })

    hSv := hovOf("akSave")
    RysujZaokraglonyGradientRect(g, mx + mw - 146, ftY - 1.4 * hSv, 122, 34, 17,
        MieszajKolor(pal.accent1, 0xFFFFFFFF, hSv * 0.16),
        MieszajKolor(pal.accent2, 0xFFFFFFFF, hSv * 0.16), 0xC8FFFFFF, 1.05)
    RysujTekst(g, "Zapisz klucz", mx + mw - 146, ftY - 1.4 * hSv, 122, 34, czcionki["pill"], 0xFFFFFFFF, formaty["center"])
    hbs.Push({ id: "akSave", x: mx + mw - 146, y: ftY, w: 122, h: 34 })
}

ObsluzKlikModalaKluczAI(mId) {
    global aiPoleKlucz, aiKluczStatus
    switch mId {
        case "akClose", "akCancel":
            OdtworzDzwiekUI("click")
            ZamknijModalKluczAI()
        case "akSave":
            ZapiszModalKluczAI()
        case "akClearInput":
            OdtworzDzwiekUI("click")
            if aiPoleKlucz {
                aiPoleKlucz.Value := ""
                try aiPoleKlucz.Focus()
            }
            aiKluczStatus := "Wyczyszczono pole — kliknij Zapisz, aby przejść w tryb Offline"
        case "akPaste":
            sch := ""
            try sch := Trim(A_Clipboard)
            if (sch != "" && aiPoleKlucz) {
                aiPoleKlucz.Value := sch
                if WalidujKluczAPI(sch).ok {
                    aiKluczStatus := "Wklejono poprawny format — kliknij 'Zapisz klucz' lub naciśnij Enter"
                    OdtworzDzwiekUI("preset")
                } else {
                    aiKluczStatus := "Uwaga: nieznany format (oczekiwano AIza... lub ollama:model)"
                    OdtworzDzwiekUI("warn")
                }
                try aiPoleKlucz.Focus()
            } else {
                aiKluczStatus := "Schowek jest pusty"
                OdtworzDzwiekUI("warn")
            }
        case "akOpen":
            OdtworzDzwiekUI("click")
            try Run("https://aistudio.google.com/apikey")
            aiKluczStatus := "Otwarto aistudio.google.com/apikey — skopiuj klucz i kliknij 'Wklej ze schowka'"
            PokazHUD("Otwarto Google AI Studio w przeglądarce", PobierzPaleteMotywu().accent2)
        case "akOllama":
            OdtworzDzwiekUI("preset")
            if aiPoleKlucz {
                aiPoleKlucz.Value := "ollama:llama3.2"
                try aiPoleKlucz.Focus()
            }
            aiKluczStatus := "Ustawiono lokalny model Ollama — kliknij 'Zapisz klucz'"
        case "akDelete":
            if aiPoleKlucz
                aiPoleKlucz.Value := ""
            ZapiszModalKluczAI()
    }
}

PrzelaczModelGemini() {
    global optGeminiModel, optGeminiApiKey, aiStatusInfo, aiAnalizaInfo
    if CzyTrybOllama() {
        KonfigurujKluczGeminiGUI()
        return
    }
    optGeminiModel := (optGeminiModel = "gemini-3.5-flash-lite") ? "gemini-3.8-flash" : "gemini-3.5-flash-lite"
    ZapiszUstawienia()
    OdtworzDzwiekUI("preset")
    LogujZdarzenie("ACT", "YT Nexus AI: zmieniono model na " optGeminiModel)
    opisM := (optGeminiModel = "gemini-3.8-flash") ? "3.8 Flash (dokładniejszy)" : "3.5 Lite (szybki)"
    PokazHUD("Model AI: " opisM, PobierzPaleteMotywu().accent2)
    aiStatusInfo := "Aktywny model: " optGeminiModel " (" opisM ")"
    aiAnalizaInfo := "Gemini • " opisM " • gotowy na pytanie"
    RenderUI()
}

AnulujZapytanieGeminiAsync() {
    global aiApiReq, aiApiGen, aiApiWToku
    SetTimer(SprawdzOdpowiedzGeminiAsync, 0)
    aiApiGen += 1
    if aiApiReq {
        try aiApiReq.Abort()
        aiApiReq := 0
    }
    aiApiWToku := false
}

ZbudujKontekstSystemowyGemini(tryb, zapytanie) {
    global APP_VERSION, optMotyw, customAccent1, customAccent2, customStyl, customPrzezr
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL
    global optCelStrona, optCelTrybAkcji, optPrzegladarka, optGlosnosc20, optGlosnoscPoziom
    global optZakresMin, optZakresMax, optPominIntro, optPominOutro, optTrybLosowania
    global optFullscreen, optSpotify, optAudioTryb, optAutostart, optZapamietajStan, optChowajPoSkoku, optHud
    global optAudioFade, optDzwiekiUI, bazaLista, logLista

    skan := SkanujSrodowiskoNaZywoAI(true)

    sys := "Jesteś pomocnym asystentem użytkownika w aplikacji YouTube NEXUS Hub v" APP_VERSION " dla Windows.`n"
    sys .= "Odpowiadaj po polsku, prostym językiem i bez emotikon (używaj zwykłego tekstu). Nie ujawniaj wewnętrznej architektury ani kodu źródłowego.`n"
    sys .= "MOŻESZ POMAGAĆ W USTAWIENIACH APLIKACJI! Aby wykonać akcję, dopisz na końcu odpowiedzi tag:`n"
    sys .= "[[ACTION:Y=on|off]], [[ACTION:R=on|off]], [[ACTION:L=on|off]], [[ACTION:VOL=5..100|off]], [[ACTION:SITE=YouTube|Netflix|HBO Max|Disney+|Prime Video|Quizlet|Wordwall|LearningApps]], "
    sys .= "[[ACTION:BROWSER=auto|opera|chrome|edge|brave|firefox]], [[ACTION:THEME=aurora|emerald|crimson|arctic|custom|random]], [[ACTION:ALPHA=0..55]], "
    sys .= "[[ACTION:HEX=#RRGGBB,#RRGGBB]], [[ACTION:FULLSCREEN=on|off]], [[ACTION:HUD=on|off]], [[ACTION:SOUNDS=on|off]], [[ACTION:FADE=on|off]], "
    sys .= "[[ACTION:SYSMUTE=on|off]], [[ACTION:AUTOSTART=on|off]], [[ACTION:REMEMBER=on|off]], [[ACTION:HIDEONJUMP=on|off]], [[ACTION:PAUSAUDIO=on|off]], "
    sys .= "[[ACTION:RANGE=min,max]], [[ACTION:INTRO=sek]], [[ACTION:OUTRO=sek]], [[ACTION:PROFILE=filmowy|nauki|nocny|stealth|domyslny]], [[ACTION:UPDMODE=github|zip]], [[ACTION:AUTOFIX=1]], [[ACTION:CHECKUPDATE=1]], [[ACTION:CLEARLOG=1]], [[ACTION:RESETLAYOUT=1]], [[ACTION:PASTECLIP=1]], [[ACTION:OPENCREATOR=1]], [[ACTION:RUNY=1]], [[ACTION:RUNR=1]].`n"
    if (tryb = "diag")
        sys .= "TRYB DIAGNOZA: Przeanalizuj stan aplikacji, ostatnie błędy/ostrzeżenia i otwarte karty. Wyjaśnij przyczynę prostym językiem i podaj proste kroki naprawy (lub zaproponuj zakładkę Zgłoś błąd / pomysł).`n"

    sys .= "`nSTAN APLIKACJI:`n"
    sys .= "Y=" (aktywnyY ? "ON" : "OFF") " [" FormatujSkrot(skrotY) "], R=" (aktywnyR ? "ON" : "OFF") " [" FormatujSkrot(skrotR) "] (" optZakresMin "-" optZakresMax "%, intro " optPominIntro "s, outro " optPominOutro "s), L=" (aktywnyL ? "ON" : "OFF") " [" FormatujSkrot(skrotL) "]`n"
    sys .= "Strona=" optCelStrona " (akcja=" optCelTrybAkcji "), Przegladarka=" optPrzegladarka ", Glosnosc=" (optGlosnosc20 ? optGlosnoscPoziom "%" : "OFF") ", Motyw=" optMotyw " (#" ArgbNaHex6(customAccent1) "/#" ArgbNaHex6(customAccent2) ", przezr=" customPrzezr "%)`n"
    sys .= "Opcje: FS=" (optFullscreen ? "ON" : "OFF") ", PauzaAudio=" (optSpotify ? optAudioTryb : "OFF") ", Auto=" (optAutostart ? "ON" : "OFF") ", Zapamietaj=" (optZapamietajStan ? "ON" : "OFF") ", Chowaj=" (optChowajPoSkoku ? "ON" : "OFF") ", HUD=" (optHud ? "ON" : "OFF") ", Fade=" (optAudioFade ? "ON" : "OFF") ", DzwiekiUI=" (optDzwiekiUI ? "ON" : "OFF") ", BazaYT=" bazaLista.Length "`n"
    sys .= "`nSKAN SYSTEMU I PRZEGLĄDAREK:`n" skan.tekst "`n"

    if (logLista.Length > 0) {
        sys .= "`nOSTATNIE LOGI:`n"
        stI := Max(1, logLista.Length - 8)
        Loop (logLista.Length - stI + 1) {
            it := logLista[stI + A_Index - 1]
            sys .= "[" it.czas "] [" it.typ "] " AnonimizujSciezkeDoZgloszenia(it.tekst) "`n"
        }
    }
    return sys
}

WyslijZapytanieGeminiAsync(zapytanie, tryb, modelNadpisz := "", czyFallback := false) {
    global optGeminiApiKey, optGeminiModel, aiApiReq, aiApiGen, aiApiStart, aiApiWToku, aiApiPhase
    global aiApiOstatniPrompt, aiApiTryb, aiApiModelAkt, aiApiFallbackUsed
    global aiHistoria, aiStatusInfo, aiAnalizaInfo, ostatniInterwalAnim

    AnulujZapytanieGeminiAsync()
    if (optGeminiApiKey = "")
        return false

    sysPrompt := ZbudujKontekstSystemowyGemini(tryb, zapytanie)
    czyOl := CzyTrybOllama()

    if czyOl {
        modelUzyty := PobierzNazweModeluOllama()
        url := "http://127.0.0.1:11434/api/chat"
        msgs := '{"role":"system","content":"' JsonEscape(sysPrompt) '"}'
        for tura in aiHistoria {
            rOl := (tura.role = "model") ? "assistant" : "user"
            msgs .= ',{"role":"' rOl '","content":"' JsonEscape(tura.text) '"}'
        }
        msgs .= ',{"role":"user","content":"' JsonEscape(zapytanie) '"}'
        payload := '{"model":"' JsonEscape(modelUzyty) '","stream":false,"messages":[' msgs ']}'
    } else {
        modelUzyty := (modelNadpisz != "") ? modelNadpisz : optGeminiModel
        if (modelUzyty != "gemini-3.5-flash-lite" && modelUzyty != "gemini-3.8-flash" && modelUzyty != "gemini-2.5-flash-lite")
            modelUzyty := "gemini-3.5-flash-lite"
        url := "https://generativelanguage.googleapis.com/v1beta/models/" modelUzyty ":generateContent"
        contentsJson := ""
        for tura in aiHistoria {
            contentsJson .= (contentsJson != "" ? "," : "")
                . '{"role":"' tura.role '","parts":[{"text":"' JsonEscape(tura.text) '"}]}'
        }
        contentsJson .= (contentsJson != "" ? "," : "")
            . '{"role":"user","parts":[{"text":"' JsonEscape(zapytanie) '"}]}'
        payload := '{"systemInstruction":{"parts":[{"text":"' JsonEscape(sysPrompt) '"}]},'
            . '"contents":[' contentsJson '],'
            . '"generationConfig":{"maxOutputTokens":4096}}'
    }

    if !CzyDozwolonyUrlSieciowy(url, czyOl ? "ollama" : "gemini") {
        LogujZdarzenie("ERR", "YT Nexus AI: zablokowano niedozwolony adres API")
        return false
    }

    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(4000, 5000, 12000, czyOl ? 90000 : 40000)
        req.Open("POST", url, true)
        KonfigurujBezpiecznyWinHttp(req)
        req.SetRequestHeader("Content-Type", "application/json; charset=utf-8")
        if !czyOl
            req.SetRequestHeader("x-goog-api-key", optGeminiApiKey)
        req.Send(TekstNaBajtyUTF8(payload))

        aiApiGen += 1
        aiApiReq := req
        aiApiStart := A_TickCount
        aiApiWToku := true
        aiApiPhase := 0.0
        aiApiOstatniPrompt := zapytanie
        aiApiTryb := tryb
        aiApiModelAkt := modelUzyty
        aiApiFallbackUsed := czyFallback
        aiStatusInfo := modelUzyty " myśli i generuje odpowiedź..."
        aiAnalizaInfo := (czyOl ? "Ollama lokalnie" : "Gemini API") " • " modelUzyty " • generowanie w toku..."
        if (ostatniInterwalAnim != 7) {
            ostatniInterwalAnim := 7
            SetTimer(AnimTick, 7)
        }
        SetTimer(SprawdzOdpowiedzGeminiAsync, 45)
        RenderUI()
        return true
    } catch as err {
        aiApiWToku := false
        LogujZdarzenie("ERR", "YT Nexus AI: " PrzytnijTekstBezpiecznie(err.Message, 180))
        return false
    }
}

SprawdzOdpowiedzGeminiAsync() {
    global aiApiReq, aiApiGen, aiApiStart, aiApiWToku, aiApiOstatniPrompt, aiApiTryb, aiApiModelAkt, aiApiFallbackUsed
    global aiHistoria, modalTryb, aiGenFlash, aiPoleWejscie

    if !aiApiReq {
        aiApiWToku := false
        SetTimer(SprawdzOdpowiedzGeminiAsync, 0)
        return
    }

    if (UplyneloMs(aiApiStart) > (CzyTrybOllama() ? 95000 : 42000)) {
        AnulujZapytanieGeminiAsync()
        OdtworzDzwiekUI("warn")
        UstawWynikAI("Przekroczono czas oczekiwania na odpowiedź modelu (36 s). Sprawdź połączenie sieciowe lub spróbuj ponownie.",
            "Timeout połączenia AI", "Przekroczono limit czasu")
        return
    }

    gotowe := false
    try gotowe := aiApiReq.WaitForResponse(0)
    catch as err {
        AnulujZapytanieGeminiAsync()
        OdtworzDzwiekUI("warn")
        UstawWynikAI("Błąd połączenia z " (CzyTrybOllama() ? "lokalną Ollamą (czy usługa działa na porcie 11434?)" : "Gemini API") ": " PrzytnijTekstBezpiecznie(err.Message, 180),
            "Błąd połączenia AI", "Sprawdź połączenie lub klucz API")
        return
    }
    if !gotowe
        return

    SetTimer(SprawdzOdpowiedzGeminiAsync, 0)
    req := aiApiReq
    aiApiReq := 0
    aiApiWToku := false
    czasMs := UplyneloMs(aiApiStart)
    czyOl := CzyTrybOllama()

    httpStatus := 0
    try httpStatus := req.Status
    rawJson := ""
    try rawJson := WyciagnijTekstUTF8ZResponse(req, 524288)
    parsed := JsonWyciagnijTekstGemini(rawJson, czyOl)
    if (!parsed.ok && parsed.code = 0 && httpStatus >= 400)
        parsed := { ok: false, tekst: (czyOl ? "Błąd HTTP Ollama (" : "Błąd HTTP Gemini API (") httpStatus "): " parsed.tekst, code: httpStatus }

    ; Automatyczny fallback do gemini-3.5-flash-lite wyłącznie przy chwilowej niedostępności 3.8
    if (!parsed.ok && !czyOl && !aiApiFallbackUsed && (parsed.code = 404 || parsed.code = 503) && aiApiModelAkt = "gemini-3.8-flash") {
        LogujZdarzenie("WARN", "YT Nexus AI: model " aiApiModelAkt " niedostępny (" parsed.code ") — ponawiam na gemini-3.5-flash-lite")
        WyslijZapytanieGeminiAsync(aiApiOstatniPrompt, aiApiTryb, "gemini-3.5-flash-lite", true)
        return
    }

    if !parsed.ok {
        OdtworzDzwiekUI("warn")
        LogujZdarzenie("ERR", "YT Nexus AI: " PrzytnijTekstBezpiecznie(parsed.tekst, 260))
        UstawWynikAI(parsed.tekst "`n`nWskazówka: kliknij 'Klucz Gemini' w prawym górnym rogu, aby zweryfikować klucz lub wrócić do silnika lokalnego.",
            "Błąd odpowiedzi AI", "Sprawdź klucz lub limit zapytań")
        return
    }

    akcjeRes := WykonajTagiAkcjiAI(parsed.tekst)
    finalTekst := akcjeRes.czystyTekst
    if (akcjeRes.wykonane.Length > 0) {
        finalTekst .= "`n`nWykonane akcje w aplikacji:`n"
        for ak in akcjeRes.wykonane
            finalTekst .= "  + " ak "`n"
    }

    if (aiApiTryb = "chat" && (Trim(akcjeRes.czystyTekst) != "" || akcjeRes.wykonane.Length > 0)) {
        aiHistoria.Push({ role: "user", text: aiApiOstatniPrompt })
        aiHistoria.Push({ role: "model", text: Trim(akcjeRes.czystyTekst) != "" ? akcjeRes.czystyTekst : "Wykonano polecenie w aplikacji." })
        while (aiHistoria.Length > 12)
            aiHistoria.RemoveAt(1)
    }

    aiGenFlash := 1.0
    OdtworzDzwiekUI("update")
    sekStr := Format("{:.1f}s", czasMs / 1000.0)
    statStr := aiApiModelAkt " odpowiedział w " sekStr
    analStr := (czyOl ? "Ollama" : "Gemini") " (" aiApiModelAkt ") • pamięć: " (aiHistoria.Length // 2) " tur" (akcjeRes.wykonane.Length > 0 ? (" • " akcjeRes.wykonane.Length " akcji") : "")

    if (aiApiTryb = "chat") {
        if aiPoleWejscie
            aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(aiApiOstatniPrompt, finalTekst, statStr, analStr)
    } else {
        UstawWynikAI(finalTekst, statStr, analStr, false)
    }
    if (modalTryb != "ai")
        PokazHUD("YT Nexus AI zakończyło generowanie", PobierzPaleteMotywu().accent2)
}

; ============================================================
; WYKONYWANIE AKCJI NA ŻYWO (TAGI + INTELIGENTNY POLSKI NLU + PROFILE)
; ============================================================
ZastosujProfilAI(profil) {
    global optGlosnoscPoziom, optGlosnosc20, optFullscreen, optSpotify, optAudioFade, optDzwiekiUI
    global optHud, optChowajPoSkoku, optMotyw, customPrzezr, aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL, okno, audioVoices
    pLow := StrLower(Trim(profil))
    zmiany := ""
    switch pLow {
        case "filmowy", "kino", "wideo":
            WybierzPresetSlot(1)
            optGlosnosc20 := true, optGlosnoscPoziom := 35
            optFullscreen := true, optSpotify := true, optAudioFade := true
            zmiany := "Profil FILMOWY: YouTube, Fullscreen ON, Pauza audio ON, Fade ON, Głośność 35%"
        case "nauki", "szkola", "szkoła", "praca":
            WybierzPresetSlot(2)
            optFullscreen := true, optSpotify := false, optDzwiekiUI := false
            zmiany := "Profil NAUKI: LearningApps, Fullscreen ON, Pauza audio OFF, Dźwięki UI OFF"
        case "nocny", "cichy", "noc":
            optGlosnosc20 := true, optGlosnoscPoziom := 15
            optDzwiekiUI := false, optHud := false
            customPrzezr := 15, optMotyw := "custom"
            ZastosujMotyw(true)
            UstawAlfaOknaSzybko(okno.Hwnd, PobierzDoceloweAlfaOkna())
            zmiany := "Profil NOCNY: Głośność 15%, Dźwięki UI OFF, HUD OFF, Szkło 15%"
        case "stealth", "ukryty", "dyskretny":
            optChowajPoSkoku := true, optHud := false, optDzwiekiUI := false
            zmiany := "Profil STEALTH: Chowaj po skoku ON, HUD OFF, Dźwięki UI OFF"
        case "domyslny", "domyślny", "reset":
            aktywnyY := true, aktywnyR := false, aktywnyL := false
            ZarejestrujSkrotY(skrotY, true), ZarejestrujSkrotR(skrotR, false), ZarejestrujSkrotL(skrotL, false)
            WybierzPresetSlot(1)
            optGlosnosc20 := true, optGlosnoscPoziom := 20
            optFullscreen := true, optSpotify := true, optHud := true, optAudioFade := true
            customPrzezr := 0, optMotyw := "aurora"
            ZastosujMotyw(true)
            UstawAlfaOknaSzybko(okno.Hwnd, 255)
            zmiany := "Profil DOMYŚLNY: Y=ON, YouTube, Głośność 20%, Aurora, Przezroczystość 0%"
        default:
            return ""
    }
    if !optDzwiekiUI {
        SetTimer(InicjalizujDzwiekiUIKrok, 0)
        ZamknijSilnikAudioUI()
    } else if (audioVoices.Length = 0) {
        SetTimer(InicjalizujDzwiekiUIKrok, 20)
    }
    if !optHud
        UkryjHUDNatychmiast()
    ZapiszUstawienia()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    return zmiany
}

WykonajPojedynczaAkcjeAI(klucz, wartosc) {
    global aktywnyY, aktywnyR, aktywnyL, optGlosnosc20, optGlosnoscPoziom
    global optFullscreen, optSpotify, optAutostart, optZapamietajStan, optChowajPoSkoku, optHud, optAudioFade, optDzwiekiUI
    global optPrzegladarka, optMotyw, customAccent1, customAccent2, customPrzezr, optZakresMin, optZakresMax, optPominIntro, optPominOutro
    global presetyStron, okno, optUpdateZrodlo, GITHUB_REPO, ostatniCheckGitHubTick, oknoOtwarte, oknoZminimalizowane

    k := StrUpper(Trim(klucz))
    v := Trim(wartosc)
    vLow := StrLower(v)
    czyOn := (vLow = "on" || vLow = "1" || vLow = "true" || vLow = "tak" || vLow = "yes" || vLow = "wlacz" || vLow = "włącz")

    switch k {
        case "Y":
            if (aktywnyY != czyOn)
                PrzelaczSkrypt("Y")
            return "Skrót Y: " (aktywnyY ? "ON" : "OFF")
        case "R":
            if (aktywnyR != czyOn)
                PrzelaczSkrypt("R")
            return "Skrót R: " (aktywnyR ? "ON" : "OFF")
        case "L":
            if (aktywnyL != czyOn)
                PrzelaczSkrypt("L")
            return "Skrót L: " (aktywnyL ? "ON" : "OFF")
        case "VOL":
            if (vLow = "off" || vLow = "0") {
                if optGlosnosc20
                    PrzelaczOpcje("glosnosc")
                return "Docelowa głośność: OFF"
            }
            if (vLow = "up" || vLow = "+") {
                optGlosnoscPoziom := Clamp(optGlosnoscPoziom + 10, 5, 100)
                optGlosnosc20 := true
                ZapiszUstawienia()
                if (oknoOtwarte && !oknoZminimalizowane)
                    RenderUI()
                return "Docelowa głośność: " optGlosnoscPoziom "% (+10%)"
            }
            if (vLow = "down" || vLow = "-") {
                optGlosnoscPoziom := Clamp(optGlosnoscPoziom - 10, 5, 100)
                optGlosnosc20 := true
                ZapiszUstawienia()
                if (oknoOtwarte && !oknoZminimalizowane)
                    RenderUI()
                return "Docelowa głośność: " optGlosnoscPoziom "% (-10%)"
            }
            if RegExMatch(v, "(\d+)", &mv) {
                optGlosnoscPoziom := Clamp(Integer(mv[1]), 5, 100)
                optGlosnosc20 := true
                ZapiszUstawienia()
                if (oknoOtwarte && !oknoZminimalizowane)
                    RenderUI()
                return "Docelowa głośność: " optGlosnoscPoziom "%"
            }
        case "SYSMUTE":
            try SoundSetMute(czyOn)
            return czyOn ? "Wyciszono dźwięk Windows" : "Odciszono dźwięk Windows"
        case "SITE":
            for idxS, pr in presetyStron {
                if (StrLower(pr.nazwa) = vLow || WyciagnijKluczStrony(pr.cel) = WyciagnijKluczStrony(v)) {
                    WybierzPresetSlot(idxS)
                    return "Strona docelowa: " pr.nazwa
                }
            }
        case "BROWSER":
            if (vLow = "auto" || vLow = "opera" || vLow = "chrome" || vLow = "edge" || vLow = "brave" || vLow = "firefox") {
                optPrzegladarka := vLow
                ZapiszUstawienia()
                OdswiezMenuTray()
                OdswiezStatusBazy()
                return "Przeglądarka: " NazwaPrzegladarki(optPrzegladarka)
            }
        case "THEME":
            if (vLow = "random" || vLow = "losuj") {
                duet := LosujHarmonijnyDuet()
                customAccent1 := duet.c1
                customAccent2 := duet.c2
                optMotyw := "custom"
                ZastosujMotyw(true)
                ZapiszUstawienia()
                return "Wylosowano motyw: #" ArgbNaHex6(customAccent1) " -> #" ArgbNaHex6(customAccent2)
            }
            if (vLow = "aurora" || vLow = "emerald" || vLow = "crimson" || vLow = "arctic" || vLow = "custom") {
                optMotyw := vLow
                ZastosujMotyw(true)
                ZapiszUstawienia()
                return "Motyw: " PobierzPaleteMotywu().nazwa
            }
        case "ALPHA":
            if RegExMatch(v, "(\d+)", &ma) {
                customPrzezr := Clamp(Integer(ma[1]), 0, 55)
                if (customPrzezr > 0)
                    optMotyw := "custom"
                ZastosujMotyw(false)
                UstawAlfaOknaSzybko(okno.Hwnd, PobierzDoceloweAlfaOkna())
                ZapiszUstawienia()
                return "Przezroczystość szkła: " customPrzezr "%"
            }
        case "HEX":
            znal := []
            posH := 1
            while RegExMatch(v, "i)(?<![0-9A-F])#?([0-9A-F]{6})(?![0-9A-F])", &mh, posH) {
                znal.Push(0xFF000000 | Integer("0x" mh[1]))
                posH := mh.Pos + mh.Len
                if (znal.Length >= 2)
                    break
            }
            if (znal.Length >= 1) {
                customAccent1 := znal[1]
                if (znal.Length >= 2)
                    customAccent2 := znal[2]
                optMotyw := "custom"
                ZastosujMotyw(true)
                ZapiszUstawienia()
                return "Kolory motywu: #" ArgbNaHex6(customAccent1) " -> #" ArgbNaHex6(customAccent2)
            }
        case "PROFILE":
            return ZastosujProfilAI(v)
        case "FULLSCREEN":
            if (optFullscreen != czyOn)
                PrzelaczOpcje("fullscreen")
            return "Pełny ekran: " (optFullscreen ? "ON" : "OFF")
        case "HUD":
            if (optHud != czyOn)
                PrzelaczOpcje("hud")
            return "Banery HUD: " (optHud ? "ON" : "OFF")
        case "SOUNDS":
            if (optDzwiekiUI != czyOn)
                PrzelaczOpcje("dzwieki")
            return "Dźwięki UI: " (optDzwiekiUI ? "ON" : "OFF")
        case "FADE":
            if (optAudioFade != czyOn)
                PrzelaczOpcje("fade")
            return "Fade audio: " (optAudioFade ? "ON" : "OFF")
        case "AUTOSTART":
            if (optAutostart != czyOn)
                PrzelaczOpcje("autostart")
            return "Autostart: " (optAutostart ? "ON" : "OFF")
        case "REMEMBER":
            if (optZapamietajStan != czyOn)
                PrzelaczOpcje("zapamietaj")
            return "Zapamiętaj stan: " (optZapamietajStan ? "ON" : "OFF")
        case "HIDEONJUMP":
            if (optChowajPoSkoku != czyOn)
                PrzelaczOpcje("chowajSkok")
            return "Chowaj po skoku: " (optChowajPoSkoku ? "ON" : "OFF")
        case "PAUSAUDIO":
            if (optSpotify != czyOn)
                PrzelaczOpcje("spotify")
            return "Pauza audio: " (optSpotify ? "ON" : "OFF")
        case "RANGE":
            if RegExMatch(v, "(\d+)\D+(\d+)", &mr) {
                rA := Clamp(Integer(mr[1]), 0, 100)
                rB := Clamp(Integer(mr[2]), 0, 100)
                nMin := Min(rA, rB), nMax := Max(rA, rB)
                if (nMin > 90)
                    nMin := 90
                if (nMax - nMin < 10)
                    nMax := Min(100, nMin + 10)
                optZakresMin := nMin
                optZakresMax := nMax
                ZapiszUstawienia()
                return "Zakres R: " optZakresMin "%-" optZakresMax "%"
            }
        case "INTRO":
            if RegExMatch(v, "(\d+)", &mi) {
                optPominIntro := Clamp(Integer(mi[1]), 0, 300)
                ZapiszUstawienia()
                return "Pomiń Intro R: " optPominIntro "s"
            }
        case "OUTRO":
            if RegExMatch(v, "(\d+)", &mo) {
                optPominOutro := Clamp(Integer(mo[1]), 0, 300)
                ZapiszUstawienia()
                return "Pomiń Outro R: " optPominOutro "s"
            }
        case "AUTOFIX":
            rap := WykonajAutoNapraweAI()
            return "Auto-Naprawa: " rap.podsumowanie
        case "UPDMODE":
            if (vLow = "github" || vLow = "repo" || vLow = "gh") {
                optUpdateZrodlo := "github"
                ZapiszUstawienia()
                OdswiezMenuTray()
                return "Źródło aktualizacji: GitHub (" GITHUB_REPO ")"
            } else if (vLow = "zip" || vLow = "folder" || vLow = "lokalne") {
                optUpdateZrodlo := "zip"
                ZapiszUstawienia()
                OdswiezMenuTray()
                return "Źródło aktualizacji: Lokalny folder ZIP"
            }
        case "REPO":
            return "Repozytorium aktualizacji jest ustawione fabrycznie na " GITHUB_REPO " (brak możliwości zmiany)."
        case "CHECKUPDATE":
            SprawdzAktualizacje(true)
            return "Uruchomiono sprawdzanie aktualizacji (" (optUpdateZrodlo = "github" ? "GitHub" : "ZIP") ")"
        case "CLEARLOG":
            WyczyscKonsole()
            return "Wyczyszczono konsolę zdarzeń"
        case "RESETLAYOUT":
            ResetujUkladKafelkow()
            return "Zresetowano układ kafelków"
        case "PASTECLIP":
            DodajZeSchowka(false)
            return "Dodano link YT ze schowka (jeśli obecny)"
        case "ADDLINK":
            if (WyciagnijIdYouTube(v) != "") {
                DodajLubWybierzLink(v, false, false)
                return "Dodano film YouTube do bazy: " WyciagnijIdYouTube(v)
            }
        case "DELVIDEO":
            UsunAktywnyFilm()
            return "Usunięto aktywny film z bazy YT"
        case "OPENCREATOR":
            SetTimer(OtworzKreatorMotywu, -50)
            return "Otwieram Kreator własnego motywu"
        case "RUNY":
            if !aktywnyY
                return "Skrót Y jest wyłączony — napisz najpierw 'włącz Y'"
            ZamknijModalOverlay(false, true)
            SetTimer(UruchomSkryptY, -60)
            return "Uruchamiam skrót Y (Szybki skok)"
        case "RUNR":
            if !aktywnyR
                return "Skrót R jest wyłączony — napisz najpierw 'włącz R'"
            ZamknijModalOverlay(false, true)
            SetTimer(UruchomSkryptR, -60)
            return "Uruchamiam skrót R (Losowy moment YT)"
    }
    return ""
}

WykonajTagiAkcjiAI(tekst) {
    wykonane := []
    bezBlokow := RegExReplace(tekst, "s)``````.*?``````", " ")
    pos := 1
    while (wykonane.Length < 12 && RegExMatch(bezBlokow, "\[\[ACTION:([A-Za-z]+)=([^\]]+)\]\]", &m, pos)) {
        res := WykonajPojedynczaAkcjeAI(m[1], m[2])
        if (res != "")
            wykonane.Push(res)
        pos := m.Pos + m.Len
    }
    czysty := Trim(RegExReplace(tekst, "[ \t]*\[\[ACTION:[A-Za-z]+=[^\]]+\]\][ \t]*", " "))
    czysty := RegExReplace(czysty, "`n{3,}", "`n`n")
    return { czystyTekst: czysty, wykonane: wykonane }
}

WykonajPoleceniaNaturalneAI(tekst) {
    wykonane := []
    low := StrLower(Trim(tekst))
    if (low = "")
        return wykonane

    dodaj(res) {
        if (res != "")
            wykonane.Push(res)
    }

    ; Nie zmieniaj ustawień, gdy użytkownik zadaje pytanie informacyjne ("jak działa...", "dlaczego...", "co to...")
    if RegExMatch(low, "i)(*UCP)^(?:jak\s+działa|jak\s+dziala|co\s+to|dlaczego|czemu|czy\s+warto|wyjaśnij|wyjasnij|pomóż\s+zrozumieć)")
        return wykonane

    ; 0. Bezpośredni link YouTube wklejony w pole AI
    if RegExMatch(tekst, "i)(https?://(?:www\.|m\.)?(?:youtube\.com/[^\s\)\],.;]+|youtu\.be/[^\s\)\],.;]+))", &mUrl)
        dodaj(WykonajPojedynczaAkcjeAI("ADDLINK", mUrl[1]))

    ; 1. Smart Profile (1 hasło = zestaw ustawień)
    if RegExMatch(low, "i)tryb\s+(filmowy|kino|wideo|nauki|szkola|szkoła|praca|nocny|cichy|noc|stealth|ukryty|dyskretny|domyslny|domyślny)", &mPr)
        dodaj(WykonajPojedynczaAkcjeAI("PROFILE", mPr[1]))

    ; 2. Skróty Y / R / L
    if RegExMatch(low, "i)(włącz|wlacz|aktywuj|enable)\b[^.,;]*\bwszystkie\s+skróty|wszystkie\s+skróty\s+(on|włącz|wlacz)") {
        dodaj(WykonajPojedynczaAkcjeAI("Y", "on"))
        dodaj(WykonajPojedynczaAkcjeAI("R", "on"))
        dodaj(WykonajPojedynczaAkcjeAI("L", "on"))
    } else if RegExMatch(low, "i)(wyłącz|wylacz|disable)\b[^.,;]*\bwszystkie\s+skróty|wszystkie\s+skróty\s+(off|wyłącz|wylacz)") {
        dodaj(WykonajPojedynczaAkcjeAI("Y", "off"))
        dodaj(WykonajPojedynczaAkcjeAI("R", "off"))
        dodaj(WykonajPojedynczaAkcjeAI("L", "off"))
    } else {
        for lit in ["Y", "R", "L"] {
            lLow := StrLower(lit)
            if RegExMatch(low, "i)(*UCP)(?:włącz|wlacz|aktywuj|enable)\s+(?:skrót\s+|skrot\s+)?(?:[yrl]\s*(?:,|i|oraz)\s*)*\b" lLow "\b|\b" lLow "\s*[:=]\s*on\b")
                dodaj(WykonajPojedynczaAkcjeAI(lit, "on"))
            else if RegExMatch(low, "i)(*UCP)(?:wyłącz|wylacz|dezaktywuj|disable)\s+(?:skrót\s+|skrot\s+)?(?:[yrl]\s*(?:,|i|oraz)\s*)*\b" lLow "\b|\b" lLow "\s*[:=]\s*off\b")
                dodaj(WykonajPojedynczaAkcjeAI(lit, "off"))
        }
    }

    ; 3. Głośność (konkretna, względna, wycisz/odcisz Windows) — z (*UCP) dla polskich znaków!
    if RegExMatch(low, "i)(*UCP)\b(?:głośność|glosnosc|volume|vol)\b(?:\s+na|\s*[:=])?\s*(\d{1,3})\s*%?", &mVol) {
        dodaj(WykonajPojedynczaAkcjeAI("VOL", mVol[1]))
    } else if RegExMatch(low, "i)(*UCP)\b(?:głośność|glosnosc|volume|vol)\b\s*-\s*\d") {
        dodaj(WykonajPojedynczaAkcjeAI("VOL", "down"))
    } else if RegExMatch(low, "i)(*UCP)(?:wyłącz|wylacz)\s+(?:docelow[aą]\s+)?(?:głośność|glosnosc)") {
        dodaj(WykonajPojedynczaAkcjeAI("VOL", "off"))
    } else if RegExMatch(low, "i)(*UCP)\b(ciszej|ścisz|scisz)\b") {
        dodaj(WykonajPojedynczaAkcjeAI("VOL", "down"))
    } else if RegExMatch(low, "i)(*UCP)\b(głośniej|glosniej|podgłoś|podglos)\b") {
        dodaj(WykonajPojedynczaAkcjeAI("VOL", "up"))
    }
    if RegExMatch(low, "i)(*UCP)\b(odcisz|unmute)\b")
        dodaj(WykonajPojedynczaAkcjeAI("SYSMUTE", "off"))
    else if RegExMatch(low, "i)(*UCP)\b(wycisz|mute)\b")
        dodaj(WykonajPojedynczaAkcjeAI("SYSMUTE", "on"))

    ; 4. Strona docelowa
    if RegExMatch(low, "i)(?:przełącz|przelacz|ustaw|zmień|zmien|wybierz|cel|strona|otwórz|otworz)") {
        for sNaz in ["YouTube", "LearningApps", "Wordwall", "Quizlet", "Netflix", "Prime Video", "HBO Max", "Disney+"] {
            if InStr(low, StrLower(sNaz)) || (sNaz = "HBO Max" && RegExMatch(low, "\bhbo\b")) || (sNaz = "Disney+" && InStr(low, "disney")) {
                dodaj(WykonajPojedynczaAkcjeAI("SITE", sNaz))
                break
            }
        }
    }

    ; 5. Przeglądarka
    if RegExMatch(low, "i)(?:przeglądark|przegladark|browser|przełącz|przelacz|ustaw|zmień|zmien)") {
        for bKod in ["opera", "chrome", "edge", "brave", "firefox"] {
            if RegExMatch(low, "\b" bKod "\b") {
                dodaj(WykonajPojedynczaAkcjeAI("BROWSER", bKod))
                break
            }
        }
        if RegExMatch(low, "i)przeglądark\w*\s+(?:na\s+)?auto\b|przegladark\w*\s+(?:na\s+)?auto\b")
            dodaj(WykonajPojedynczaAkcjeAI("BROWSER", "auto"))
    }

    ; 6. Motyw, HEX i przezroczystość
    if RegExMatch(low, "i)(?:wylosuj|losuj|losowy)\s+(?:nowy\s+)?motyw") {
        dodaj(WykonajPojedynczaAkcjeAI("THEME", "random"))
    } else if RegExMatch(low, "i)(?:otwórz|otworz|pokaż|pokaz)\s+kreator\s+motyw") {
        dodaj(WykonajPojedynczaAkcjeAI("OPENCREATOR", "1"))
    } else {
        for mKod in ["aurora", "emerald", "crimson", "arctic"] {
            if RegExMatch(low, "i)(?:motyw|theme|styl)\D{0,12}\b" mKod "\b|\b" mKod "\s+motyw") {
                dodaj(WykonajPojedynczaAkcjeAI("THEME", mKod))
                break
            }
        }
    }
    hexFound := ""
    pH := 1
    while RegExMatch(tekst, "i)#([0-9A-F]{6})\b", &mH, pH) {
        hexFound .= (hexFound != "" ? "," : "") "#" mH[1]
        pH := mH.Pos + mH.Len
    }
    if (hexFound != "")
        dodaj(WykonajPojedynczaAkcjeAI("HEX", hexFound))

    if RegExMatch(low, "i)(*UCP)(?:przezroczystoś\w*|przezroczystos\w*|szkło|szklo|alpha|opacity)\D{0,10}(\d{1,3})\s*%?", &mAl)
        dodaj(WykonajPojedynczaAkcjeAI("ALPHA", mAl[1]))

    ; 7. Zakres R i Intro / Outro
    if RegExMatch(low, "i)(*UCP)zakres\D{0,8}(\d{1,3})\s*%?\s*(?:[-–—]|\bdo\b)\s*(\d{1,3})\s*%?", &mRng)
        dodaj(WykonajPojedynczaAkcjeAI("RANGE", mRng[1] "," mRng[2]))
    if RegExMatch(low, "i)intro\D{0,8}(\d{1,3})\s*s?", &mIn)
        dodaj(WykonajPojedynczaAkcjeAI("INTRO", mIn[1]))
    if RegExMatch(low, "i)outro\D{0,8}(\d{1,3})\s*s?", &mOut)
        dodaj(WykonajPojedynczaAkcjeAI("OUTRO", mOut[1]))

    ; 8. Przełączniki systemowe
    static opcjeMap := [
        { k: "FULLSCREEN", wz: "(?:pełny\s+ekran|pelny\s+ekran|fullscreen)" },
        { k: "HUD",        wz: "(?:baner\w*\s+hud|\bhud\b|powiadomieni\w*)" },
        { k: "SOUNDS",     wz: "(?:dźwięk\w*(?:\s*ui)?|dzwiek\w*(?:\s*ui)?|efekt\w*\s+dźwięk\w*)" },
        { k: "FADE",       wz: "(?:fade\s*audio|audio\s*fade|płynne?\s+ścisz)" },
        { k: "AUTOSTART",  wz: "autostart" },
        { k: "REMEMBER",   wz: "(?:zapamiętaj\s+stan|zapamietaj\s+stan)" },
        { k: "HIDEONJUMP", wz: "(?:chowaj\s+po\s+skoku|ukrywaj\s+po\s+skoku)" },
        { k: "PAUSAUDIO",  wz: "(?:pauz\w*\s+audio|pauz\w*\s+spotify)" }
    ]
    for op in opcjeMap {
        if RegExMatch(low, "i)(*UCP)(?:włącz|wlacz|enable|turn on)\s+" op.wz "|" op.wz "\s+(?:na\s+)?(?:on|włącz|wlacz)\b")
            dodaj(WykonajPojedynczaAkcjeAI(op.k, "on"))
        else if RegExMatch(low, "i)(*UCP)(?:wyłącz|wylacz|disable|turn off)\s+" op.wz "|" op.wz "\s+(?:na\s+)?(?:off|wyłącz|wylacz)\b")
            dodaj(WykonajPojedynczaAkcjeAI(op.k, "off"))
    }

    ; 9. Komendy bezpośrednie
    if RegExMatch(low, "i)(?:auto[- ]?napraw|napraw\s+aplikacj|napraw\s+wszystko|autofix)")
        dodaj(WykonajPojedynczaAkcjeAI("AUTOFIX", "1"))
    if RegExMatch(low, "i)(?:aktualizacj\w*|update\w*)\s+(?:z\s+|na\s+)?(?:github\w*|repo\w*)")
        dodaj(WykonajPojedynczaAkcjeAI("UPDMODE", "github"))
    else if RegExMatch(low, "i)(?:aktualizacj\w*|update\w*)\s+(?:z\s+|na\s+)?(?:zip\w*|folder\w*|lokaln\w*)")
        dodaj(WykonajPojedynczaAkcjeAI("UPDMODE", "zip"))
    if RegExMatch(tekst, "i)(?:ustaw\s+repo(?:zytorium)?|repo(?:zytorium)?\s*[:=])\s*(\S+)", &mRep)
        dodaj(WykonajPojedynczaAkcjeAI("REPO", mRep[1]))
    if RegExMatch(low, "i)(?:sprawdź|sprawdz)\s+aktualizacj")
        dodaj(WykonajPojedynczaAkcjeAI("CHECKUPDATE", "1"))
    if RegExMatch(low, "i)(?:wyczyść|wyczysc)\s+konsol")
        dodaj(WykonajPojedynczaAkcjeAI("CLEARLOG", "1"))
    if RegExMatch(low, "i)(?:zresetuj|resetuj|reset)\s+(?:układ|uklad|kafelk|split)")
        dodaj(WykonajPojedynczaAkcjeAI("RESETLAYOUT", "1"))
    if RegExMatch(low, "i)(?:wklej|dodaj)\s+(?:link|film)\s+(?:ze\s+)?schowk")
        dodaj(WykonajPojedynczaAkcjeAI("PASTECLIP", "1"))
    if RegExMatch(low, "i)(?:usuń|usun)\s+(?:aktywny\s+)?film")
        dodaj(WykonajPojedynczaAkcjeAI("DELVIDEO", "1"))
    if RegExMatch(low, "i)(?:skocz\s+na\s+(?:yt|youtube|stron)|odpal\s+y\b)")
        dodaj(WykonajPojedynczaAkcjeAI("RUNY", "1"))
    if RegExMatch(low, "i)(?:zablokuj\s+komputer|odpal\s+l\b)")
        dodaj(WykonajPojedynczaAkcjeAI("L", "on"))
    if RegExMatch(low, "i)(?:losuj\s+moment|odpal\s+r\b)")
        dodaj(WykonajPojedynczaAkcjeAI("RUNR", "1"))

    if (wykonane.Length > 0)
        LogujZdarzenie("ACT", "YT Nexus AI wykonało " wykonane.Length " akcji w aplikacji")
    return wykonane
}

; ============================================================
; REALNY SKANER KART UIA + ŚRODOWISKA PC + KALKULATOR + KOD ŹRÓDŁOWY
; ============================================================
UiaPobierzListeKartOkna(hwnd, maxKart := 18) {
    karty := []
    uia := UiaPobierzObiekt()
    if (!uia || !hwnd)
        return karty

    walkerPtr := 0, rootPtr := 0, stack := []
    try {
        ComCall(14, uia, "ptr*", &walkerPtr)
        if !walkerPtr
            return karty
        ComCall(6, uia, "ptr", hwnd, "ptr*", &rootPtr)
        if !rootPtr
            return karty

        stack.Push({ ptr: rootPtr, depth: 0 })
        rootPtr := 0
        odw := 0
        while (stack.Length > 0 && odw < 900 && karty.Length < maxKart) {
            node := stack.Pop()
            curPtr := node.ptr, curDepth := node.depth
            odw += 1
            ctrlType := UiaPobierzTypElementu(curPtr)
            if (ctrlType = 50019) {
                naz := OczyscTytulKarty(UiaPobierzNazweElementu(curPtr))
                if (naz != "") {
                    akt := UiaCzyKartaZaznaczona(curPtr)
                    karty.Push({ nazwa: naz, aktywna: akt })
                }
            } else if (ctrlType != 50030 && ctrlType != 50009 && ctrlType != 50014 && ctrlType != 50017 && curDepth < 14) {
                dzieci := []
                childPtr := 0
                try ComCall(4, walkerPtr, "ptr", curPtr, "ptr*", &childPtr)
                while (childPtr && dzieci.Length < 120) {
                    dzieci.Push(childPtr)
                    nextPtr := 0
                    try ComCall(6, walkerPtr, "ptr", childPtr, "ptr*", &nextPtr)
                    childPtr := nextPtr
                }
                if childPtr
                    ObjRelease(childPtr)
                idxD := dzieci.Length
                while (idxD >= 1) {
                    stack.Push({ ptr: dzieci[idxD], depth: curDepth + 1 })
                    idxD -= 1
                }
            }
            ObjRelease(curPtr)
        }
    } finally {
        for item in stack {
            if item.ptr
                try ObjRelease(item.ptr)
        }
        if rootPtr
            try ObjRelease(rootPtr)
        if walkerPtr
            try ObjRelease(walkerPtr)
    }
    return karty
}

SkanujSrodowiskoNaZywoAI(kompakt := false, skanujKartyUIA := false) {
    global optCelStrona, optPrzegladarka, folderAktualizacji, audioVoices, optDzwiekiUI
    global stanYT, r_wTrakcie, APP_VERSION

    okna := PobierzOknaPrzegladarki()
    znalezionoCel := false
    znalezionoFilmYT := false
    przeglOpis := ""
    razemKart := 0

    for idxO, hwnd in okna {
        proc := ""
        try proc := WinGetProcessName(hwnd)
        tytRaw := PobierzTytul(hwnd)
        tyt := OczyscTytulKarty(tytRaw)
        czyCel := CzyTytulDocelowejStrony(tytRaw)
        czyFilm := CzyTytulYouTube(tytRaw) && CzyNaYouTubeJestFilm(tytRaw)
        if czyCel
            znalezionoCel := true
        if czyFilm
            znalezionoFilmYT := true
        tag := czyFilm ? " [CEL + FILM YT]" : (czyCel ? " [CEL]" : "")
        if (idxO <= (kompakt ? 4 : 8)) {
            przeglOpis .= "  • [" proc "] " (StrLen(tyt) > 56 ? SubStr(tyt, 1, 55) "..." : tyt) tag "`n"
            if (skanujKartyUIA && idxO <= 3) {
                karty := UiaPobierzListeKartOkna(hwnd, 14)
                razemKart += karty.Length
                for idxK, kt in karty {
                    kCel := CzyTytulDocelowejStrony(kt.nazwa)
                    kFilm := CzyTytulYouTube(kt.nazwa) && CzyNaYouTubeJestFilm(kt.nazwa)
                    if kCel
                        znalezionoCel := true
                    if kFilm
                        znalezionoFilmYT := true
                    kTag := kFilm ? " [FILM YT]" : (kCel ? " [CEL]" : "")
                    znAkt := kt.aktywna ? ">" : "-"
                    przeglOpis .= "      " znAkt " " (StrLen(kt.nazwa) > 54 ? SubStr(kt.nazwa, 1, 53) "..." : kt.nazwa) kTag "`n"
                }
            }
        }
    }
    if (okna.Length = 0)
        przeglOpis := "  • Brak otwartych okien przeglądarki (filtr: " NazwaPrzegladarki(optPrzegladarka) ")`n"

    sysVol := -1, sysMute := false
    try sysVol := Round(SoundGetVolume())
    try sysMute := SoundGetMute()

    spHwnd := ZnajdzOknoSpotify()
    spStan := !spHwnd ? "nie uruchomiony" : (CzySpotifyGra(spHwnd) ? ("GRA: " SubStr(Trim(PobierzTytul(spHwnd)), 1, 40)) : "zatrzymany")

    updPliki := 0, updNowsza := ""
    if (folderAktualizacji != "" && DirExist(folderAktualizacji)) {
        najFVer := APP_VERSION
        Loop Files, folderAktualizacji "\*.*", "R" {
            if !InStr(StrLower(A_LoopFileName), "nexus")
                continue
            extL := StrLower(A_LoopFileExt)
            if (extL = "zip" || extL = "ahk" || extL = "exe") {
                updPliki += 1
                vF := WyciagnijWersjeZNazwy(A_LoopFileName)
                if (vF != "" && PorownajWersjeSemver(vF, najFVer) > 0) {
                    najFVer := vF
                    updNowsza := vF
                }
            }
        }
    }

    zablokowane := ""
    if stanYT["Y"].wTrakcie
        zablokowane .= "Y "
    if stanYT["L"].wTrakcie
        zablokowane .= "L "
    if r_wTrakcie
        zablokowane .= "R "

    out := "Przeglądarki (" okna.Length " okien" (razemKart > 0 ? (", " razemKart " kart UIA") : "") ", cel: " optCelStrona "):`n" przeglOpis
    out .= "Audio Windows: " (sysVol >= 0 ? sysVol "%" : "?") (sysMute ? " [WYCISZONY]" : "") " | Spotify: " spStan " | waveOut: " audioVoices.Length "/4 (" (optDzwiekiUI ? "ON" : "OFF") ")`n"
    out .= "Aktualizacje: " (DirExist(folderAktualizacji) ? ("folder OK, plików=" updPliki (updNowsza != "" ? (", NOWA v" updNowsza "!") : "")) : "BRAK FOLDERU") "`n"
    out .= "Wątki skrótów: " (zablokowane != "" ? ("ZABLOKOWANE: " zablokowane) : "0 blokad") " | Autostart .lnk: " (FileExist(A_Startup "\YT_Nexus_Hub.lnk") ? "OK" : "brak")

    return {
        tekst: out,
        liczbaOkien: okna.Length,
        razemKart: razemKart,
        znalezionoCel: znalezionoCel,
        znalezionoFilmYT: znalezionoFilmYT,
        sysVol: sysVol,
        updNowsza: updNowsza,
        zablokowane: zablokowane
    }
}

FormatujLiczbeAI(v) {
    if (Abs(v) < 1e15 && v = Round(v))
        return String(Round(v))
    if (Abs(v) >= 1e15 || (Abs(v) > 0 && Abs(v) < 1e-4))
        return Format("{:.6g}", v)
    return RTrim(RTrim(Format("{:.6f}", v), "0"), ".")
}

ObliczBezNawiasowAI(wyr) {
    toks := []
    pos := 1
    while RegExMatch(wyr, "((?:\d+(?:\.\d+)?|\.\d+)(?:[eE][+\-]?\d+)?|[\+\-\*\/\^])", &m, pos) {
        tok := m[1]
        if (tok = "-" && (toks.Length = 0 || RegExMatch(toks[toks.Length], "^[\+\-\*\/\^]$"))) {
            if RegExMatch(wyr, "A)\s*((?:\d+(?:\.\d+)?|\.\d+)(?:[eE][+\-]?\d+)?)", &mn, m.Pos + m.Len) {
                toks.Push("-" mn[1])
                pos := mn.Pos + mn.Len
                continue
            }
        }
        toks.Push(tok)
        pos := m.Pos + m.Len
    }
    if (toks.Length = 1)
        return { ok: true, val: Number(toks[1]), err: "" }
    if (toks.Length < 3 || Mod(toks.Length, 2) = 0)
        return { ok: false, val: 0, err: "" }
    try {
        ; 1. Potęgowanie ^ (prawo-łączne)
        st0 := [Number(toks[1])]
        op0 := []
        idx := 2
        while (idx <= toks.Length) {
            op := toks[idx], val := Number(toks[idx + 1])
            if (op = "^")
                st0[st0.Length] := st0[st0.Length] ** val
            else {
                op0.Push(op)
                st0.Push(val)
            }
            idx += 2
        }
        ; 2. Mnożenie / dzielenie
        st1 := [st0[1]]
        op1 := []
        for i0, op in op0 {
            val := st0[i0 + 1]
            if (op = "*")
                st1[st1.Length] := st1[st1.Length] * val
            else if (op = "/") {
                if (val = 0)
                    return { ok: false, val: 0, err: "Nie można dzielić przez 0." }
                st1[st1.Length] := st1[st1.Length] / val
            } else {
                op1.Push(op)
                st1.Push(val)
            }
        }
        ; 3. Dodawanie / odejmowanie
        acc := st1[1]
        for i1, op in op1
            acc := (op = "+") ? (acc + st1[i1 + 1]) : (acc - st1[i1 + 1])
        return { ok: true, val: acc, err: "" }
    }
    return { ok: false, val: 0, err: "" }
}

ObliczWyrazenieMatematyczneAI(tekst) {
    raw := Trim(tekst)
    ; 1. Konwersja czasu (np. "185s na mm:ss" lub "04:25 na sekundy")
    if RegExMatch(raw, "i)^(?:przelicz|zamień|zamien|konwertuj)?\s*(\d+)\s*s(?:ek(?:und[y]?)?)?\s+(?:na|to)\s+(?:mm:ss|min|czas)\??$", &mt1) {
        sekC := Integer(mt1[1])
        return sekC "s = " FormatujCzas(sekC)
    }
    if RegExMatch(raw, "i)^(?:przelicz|zamień|zamien|konwertuj)?\s*(\d{1,2}):(\d{2})(?::(\d{2}))?\s+(?:na|to)\s+s(?:ek(?:und[y]?)?)?\??$", &mt2) {
        if (mt2[3] != "" && (Integer(mt2[2]) >= 60 || Integer(mt2[3]) >= 60)) || (mt2[3] = "" && Integer(mt2[2]) >= 60)
            return "Nieprawidłowy czas (minuty i sekundy muszą być < 60)."
        sekW := (mt2[3] != "") ? (Integer(mt2[1]) * 3600 + Integer(mt2[2]) * 60 + Integer(mt2[3])) : (Integer(mt2[1]) * 60 + Integer(mt2[2]))
        return mt2[1] ":" mt2[2] (mt2[3] != "" ? (":" mt2[3]) : "") " = " sekW " s"
    }

    t := RegExReplace(raw, "i)^(?:policz|oblicz|ile\s+(?:to|jest|wynosi)|calc|=)\s*")
    t := Trim(RegExReplace(t, "[=\?]+$"))
    t := StrReplace(t, ",", ".")
    ; 2. Procenty: "20% z 350", "350 + 15%", "350 * 20%"
    if RegExMatch(t, "i)^((?:\d+(?:\.\d+)?|\.\d+))\s*%\s*(?:z|of)\s*((?:\d+(?:\.\d+)?|\.\d+))$", &mp)
        return mp[1] "% z " mp[2] " = " FormatujLiczbeAI(Number(mp[1]) * Number(mp[2]) / 100.0)
    if RegExMatch(t, "^((?:\d+(?:\.\d+)?|\.\d+))\s*([\+\-])\s*((?:\d+(?:\.\d+)?|\.\d+))\s*%$", &mp2) {
        bazaP := Number(mp2[1]), deltaP := bazaP * Number(mp2[3]) / 100.0
        return mp2[1] " " mp2[2] " " mp2[3] "% = " FormatujLiczbeAI(mp2[2] = "+" ? (bazaP + deltaP) : (bazaP - deltaP))
    }
    if RegExMatch(t, "^((?:\d+(?:\.\d+)?|\.\d+))\s*[*×xX]\s*((?:\d+(?:\.\d+)?|\.\d+))\s*%$", &mp3)
        return mp3[1] " * " mp3[2] "% = " FormatujLiczbeAI(Number(mp3[1]) * Number(mp3[2]) / 100.0)

    t := StrReplace(StrReplace(StrReplace(StrReplace(t, "×", "*"), "÷", "/"), "X", "*"), "x", "*")
    if !RegExMatch(t, "^[\d\.\s\+\-\*\/\^\(\)]+$") || !RegExMatch(t, "[\+\-\*\/\^]")
        return ""
    ; Mnożenie niejawne: "2(3+4)" -> "2*(3+4)"
    t := RegExReplace(t, "(\d)\s*\(", "$1*(")
    t := RegExReplace(t, "\)\s*\(", ")*(")

    rob := t
    Loop 24 {
        if !RegExMatch(rob, "\(([^\(\)]+)\)", &mPar)
            break
        pod := ObliczBezNawiasowAI(mPar[1])
        if !pod.ok
            return pod.err
        rob := SubStr(rob, 1, mPar.Pos - 1) . Format("{:.12g}", pod.val) . SubStr(rob, mPar.Pos + mPar.Len)
    }
    if (InStr(rob, "(") || InStr(rob, ")"))
        return ""

    res := ObliczBezNawiasowAI(rob)
    if !res.ok
        return res.err
    return t " = " FormatujLiczbeAI(res.val)
}

WykonajAutoNapraweAI() {
    global aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL
    global stanYT, r_wTrakcie, folderAktualizacji, optDzwiekiUI, audioVoices
    global optZakresMin, optZakresMax, optAutostart

    naprawy := []
    if (stanYT["Y"].wTrakcie || stanYT["L"].wTrakcie || r_wTrakcie) {
        stanYT["Y"].wTrakcie := false
        stanYT["L"].wTrakcie := false
        r_wTrakcie := false
        naprawy.Push("Odblokowano zawieszone flagi wTrakcie (Y/R/L)")
    }
    if (!aktywnyY && !aktywnyR && !aktywnyL) {
        aktywnyY := true
        naprawy.Push("Włączono domyślny skrót Y (wszystkie skróty były OFF)")
    }
    ZarejestrujSkrotY(skrotY, aktywnyY)
    ZarejestrujSkrotR(skrotR, aktywnyR)
    ZarejestrujSkrotL(skrotL, aktywnyL)

    if (folderAktualizacji != "" && !DirExist(folderAktualizacji) && RegExMatch(folderAktualizacji, "^([A-Za-z]:\\)", &mDrv) && DirExist(mDrv[1])) {
        try {
            DirCreate(folderAktualizacji)
            naprawy.Push("Utworzono brakujący folder aktualizacji: " folderAktualizacji)
        }
    }
    usun := PosprzatajStarePaczkiUpdate(false)
    if (usun > 0)
        naprawy.Push("Usunięto stare archiwa aktualizacji (" usun ")")

    if (optDzwiekiUI && audioVoices.Length = 0) {
        OtworzSilnikAudioUI()
        if (audioVoices.Length > 0)
            naprawy.Push("Uruchomiono 4-głosowy silnik audio waveOut")
    }
    if (optZakresMax - optZakresMin < 10) {
        optZakresMin := 15, optZakresMax := 85
        naprawy.Push("Skorygowano zakres losowania R do 15%-85%")
    }
    if optAutostart && !FileExist(A_Startup "\YT_Nexus_Hub.lnk") {
        SynchronizujAutostart()
        naprawy.Push("Naprawiono skrót Autostartu Windows")
    }

    ZapiszUstawienia()
    OdswiezMenuTray()
    OdswiezStatusBazy()
    LogujZdarzenie("OK", "YT Nexus AI Auto-Naprawa: wykonano " naprawy.Length " operacji")
    PokazHUD("Auto-Naprawa zakończona (" naprawy.Length ")", PobierzPaleteMotywu().autoAccent)
    if (naprawy.Length = 0)
        naprawy.Push("Wszystko wygląda dobrze — odświeżono skróty Y/R/L")
    return { lista: naprawy, podsumowanie: naprawy.Length " sprawdzonych/naprawionych pozycji" }
}

; ============================================================
; JAWNE ZGŁASZANIE BŁĘDÓW / POMYSŁÓW (GITHUB ISSUES, ZERO IP)
; ============================================================
AnonimizujSciezkeDoZgloszenia(tekst, zachowajLinie := false) {
    s := zachowajLinie ? SanityzujTekstWieloliniowy(tekst) : SanityzujLog(tekst)
    for par in [
        [EnvGet("LOCALAPPDATA"), "%LOCALAPPDATA%"],
        [EnvGet("APPDATA"), "%APPDATA%"],
        [EnvGet("USERPROFILE"), "%USERPROFILE%"]
    ] {
        if (par[1] != "") {
            escP := RegExReplace(par[1], "([\\^$.|?*+()\[\]{}])", "\$1")
            s := RegExReplace(s, "i)" escP "(?=[\\/\s\x22\x27]|$)", par[2])
        }
    }
    s := RegExReplace(s, "i)([A-Za-z]:\\Users\\)[^\\/\x22\x27\r\n]+(?=[\\/])", "$1<uzytkownik>")
    s := RegExReplace(s, "i)([A-Za-z]:\\Users\\)[^\\/\s\x22\x27\r\n]+", "$1<uzytkownik>")
    return s
}

KodujUrlRFC3986(tekst) {
    s := String(tekst)
    if (s = "")
        return ""
    cb := StrPut(s, "UTF-8") - 1
    if (cb <= 0)
        return ""
    buf := Buffer(cb, 0)
    StrPut(s, buf, cb, "UTF-8")
    out := ""
    Loop cb {
        b := NumGet(buf, A_Index - 1, "uchar")
        if ((b >= 48 && b <= 57) || (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b = 45 || b = 95 || b = 46 || b = 126)
            out .= Chr(b)
        else
            out .= Format("%{:02X}", b)
    }
    return out
}

OnZmianaPolaAiReport(*) {
    global modalTryb, aiTryb
    if (modalTryb = "ai" && aiTryb = "report")
        SetTimer(OdswiezPodgladZgloszeniaAI, -220)
}

OdswiezPodgladZgloszeniaAI() {
    global modalTryb, aiTryb, aiPoleWejscie, aiReportTyp, aiReportLogs
    if (modalTryb != "ai" || aiTryb != "report")
        return
    opis := aiPoleWejscie ? Trim(aiPoleWejscie.Value) : ""
    rep := ZbudujZgloszenieGitHub(opis, aiReportTyp, aiReportLogs)
    typOpis := (aiReportTyp = "idea") ? "Pomysł" : ((aiReportTyp = "question") ? "Pytanie" : "Błąd")
    logInfo := aiReportLogs ? "z oczyszczonymi logami" : "bez logów"
    UstawWynikAI(rep.body "`n`n---`nTytuł: " rep.title,
        "Podgląd gotowy (" typOpis ", " logInfo ") — sprawdź i kliknij 'Otwórz na GitHubie'",
        "Zero zbierania IP • pełna kontrola przed wysłaniem", false)
}

ZbudujZgloszenieGitHub(opis, typ := "bug", dolaczLogi := false) {
    global APP_VERSION, GITHUB_REPO, scale, optMotyw, optCelStrona, optPrzegladarka
    global aktywnyY, aktywnyR, aktywnyL, optGlosnosc20, optGlosnoscPoziom, logLista

    etyk := "bug"
    pref := "[Błąd] "
    if (typ = "idea") {
        etyk := "enhancement"
        pref := "[Pomysł] "
    } else if (typ = "question") {
        etyk := "question"
        pref := "[Pytanie] "
    }

    czystyOpis := Trim(AnonimizujSciezkeDoZgloszenia(opis, true))
    jednaLinia := Trim(RegExReplace(czystyOpis, "\s+", " "))
    tytulBody := (jednaLinia != "") ? SubStr(jednaLinia, 1, 64) : ((typ = "idea") ? "Pomysł na ulepszenie aplikacji" : ((typ = "question") ? "Pytanie o działanie aplikacji" : "Coś nie działa poprawnie"))
    tytul := pref . tytulBody

    body := "### Co się dzieje?`n"
    body .= (czystyOpis != "" ? czystyOpis : "(Napisz krótko, co próbowałeś zrobić i co poszło nie tak — albo jaki masz pomysł.)") "`n`n"
    body .= "### Podstawowe informacje (bez danych osobowych i bez IP)`n"
    body .= "- Wersja: ``v" APP_VERSION "```n"
    body .= "- System: " PobierzNazweSystemuDoRaportu() " (skalowanie " Round(scale * 100) "%)`n"
    body .= "- Strona / Przeglądarka: " optCelStrona " / " NazwaPrzegladarki(optPrzegladarka) "`n"
    body .= "- Aktywne skróty: Y=" (aktywnyY ? "ON" : "OFF") ", R=" (aktywnyR ? "ON" : "OFF") ", L=" (aktywnyL ? "ON" : "OFF") "`n"
    body .= "- Motyw / Głośność: " optMotyw " / " (optGlosnosc20 ? (optGlosnoscPoziom "%") : "OFF") "`n"

    if dolaczLogi {
        body .= "`n### Ostatnie logi konsoli (bez kluczy API i ścieżek użytkownika)`n"
        body .= "``````text`n"
        if (logLista.Length = 0) {
            body .= "(brak wpisów w konsoli)`n"
        } else {
            st := Max(1, logLista.Length - 14)
            Loop (logLista.Length - st + 1) {
                it := logLista[st + A_Index - 1]
                liniaLog := StrReplace(AnonimizujSciezkeDoZgloszenia(it.tekst), "``````", "'''")
                body .= "[" it.czas "] [" it.typ "] " liniaLog "`n"
            }
        }
        body .= "```````n"
    }

    body .= "`n---`n*Zgłoszenie przygotowane lokalnie — przed wysłaniem możesz je jeszcze poprawić na GitHubie. Aplikacja nie zbiera adresu IP ani żadnych danych w tle.*"

    baseUrl := "https://github.com/" GITHUB_REPO "/issues/new?labels=" KodujUrlRFC3986(etyk) "&title=" KodujUrlRFC3986(tytul)
    fullUrl := baseUrl "&body=" KodujUrlRFC3986(body)
    skrocono := false
    if (StrLen(fullUrl) > 7000) {
        skrocono := true
        krotkieBody := "### Opis`n" (czystyOpis != "" ? SubStr(czystyOpis, 1, 800) : "(Wklej pełną treść ze schowka: Ctrl+V)") "`n`n*(Pełne zgłoszenie zostało skopiowane do schowka — naciśnij Ctrl+V, aby je wkleić.)*"
        fullUrl := baseUrl "&body=" KodujUrlRFC3986(krotkieBody)
    }
    return { title: tytul, body: body, labels: etyk, url: fullUrl, skrocono: skrocono }
}

OtworzZgloszenieGitHub() {
    global aiPoleWejscie, aiReportTyp, aiReportLogs, aiCopyFlash
    opis := aiPoleWejscie ? Trim(aiPoleWejscie.Value) : ""
    if (opis = "") {
        OdtworzDzwiekUI("warn")
        OdswiezPodgladZgloszeniaAI()
        PokazHUD("Napisz krótko, co chcesz zgłosić w górnym polu", 0xFFFBBF24)
        if aiPoleWejscie
            try aiPoleWejscie.Focus()
        return
    }
    rep := ZbudujZgloszenieGitHub(opis, aiReportTyp, aiReportLogs)
    UstawWynikAI(rep.body "`n`n---`nTytuł zgłoszenia: " rep.title,
        rep.skrocono ? "Skopiowano pełną treść — wklej (Ctrl+V) w formularzu GitHub" : "Otwarto formularz GitHub Issues — sam decydujesz o wysłaniu",
        "Zero zbierania IP • ręczne wysłanie przez przeglądarkę", false)
    if rep.skrocono {
        try {
            A_Clipboard := rep.body
            aiCopyFlash := 1.0
        }
    }
    if !CzyDozwolonyUrlSieciowy(rep.url, "github-issue") {
        OdtworzDzwiekUI("warn")
        PokazHUD("Nie udało się zbudować bezpiecznego adresu zgłoszenia", 0xFFF43F5E)
        return
    }
    try {
        Run(rep.url)
        OdtworzDzwiekUI("update")
        LogujZdarzenie("OK", "Otwarto jawny formularz zgłoszenia na GitHub Issues (bez IP)")
        PokazHUD(rep.skrocono ? "Otwarto GitHub Issues (wklej treść Ctrl+V)" : "Otwarto formularz na GitHubie — sprawdź i wyślij", PobierzPaleteMotywu().autoAccent)
    } catch {
        try {
            A_Clipboard := rep.body
            aiCopyFlash := 1.0
        }
        OdtworzDzwiekUI("warn")
        PokazHUD("Skopiowano zgłoszenie — otwórz Issues na GitHubie", 0xFFFBBF24)
    }
}
; ============================================================
; GŁÓWNY ORKIESTRATOR AI (ASYSTENT + DIAGNOZA + ZGŁOSZENIA)
; ============================================================
UruchomZapytanieAI(dzwiek := true, uzyjCloudJesliMozliwe := true) {
    global APP_VERSION, aiPoleWejscie, aiTryb, optGeminiApiKey, optGeminiModel, aiGenFlash, logLista
    global bazaLista, aktywnyY, aktywnyR, aktywnyL, skrotY, skrotR, skrotL, optCelStrona, optPrzegladarka

    if !aiPoleWejscie
        return
    opis := Trim(aiPoleWejscie.Value)

    ; 1. Tryb "Zgłoś błąd / pomysł" (jawny podgląd zgłoszenia — zero IP, wysyłane ręcznie przez użytkownika)
    if (aiTryb = "report") {
        OdswiezPodgladZgloszeniaAI()
        if dzwiek
            OdtworzDzwiekUI("click")
        return
    }

    ; 2. Tryb "Diagnoza" (skan kart UIA + czytelne wskazówki dla użytkownika)
    if (aiTryb = "diag") {
        if (uzyjCloudJesliMozliwe && optGeminiApiKey != "" && opis != "") {
            if WyslijZapytanieGeminiAsync(opis, "diag") {
                if dzwiek
                    OdtworzDzwiekUI("check")
                return
            }
        }
        skan := SkanujSrodowiskoNaZywoAI(false, true)
        bledy := [], ostrz := []
        for wpis in logLista {
            if (wpis.typ = "ERR")
                bledy.Push(wpis)
            else if (wpis.typ = "WARN")
                ostrz.Push(wpis)
        }
        uwagi := SprawdzZdrowieAplikacjiAI()

        rap := "RAPORT DIAGNOSTYCZNY NA ŻYWO — YT NEXUS v" APP_VERSION "`n`n"
        rap .= "1. ŚRODOWISKO PC I OTWARTE KARTY (UIA LIVE):`n" skan.tekst "`n`n"
        rap .= "2. AUTO-TEST ZDROWIA (" (uwagi.Length = 0 ? "100% OK" : (uwagi.Length " UWAG")) "):`n"
        if (uwagi.Length = 0)
            rap .= "  + Wszystkie komponenty sprawne.`n"
        else {
            for u in uwagi
                rap .= "  ! " u "`n"
        }
        rap .= "`n3. KONSOLA ZDARZEŃ (ERR: " bledy.Length ", WARN: " ostrz.Length "):`n"
        if (bledy.Length = 0 && ostrz.Length = 0) {
            rap .= "  + Brak błędów i ostrzeżeń w bieżącej sesji.`n"
        } else {
            for b in bledy
                rap .= "  [ERR " b.czas "] " b.tekst "`n"
            for w in ostrz
                rap .= "  [WARN " w.czas "] " w.tekst "`n"
            diagTxt := DiagnozujBledyKonsoli(bledy)
            if (diagTxt != "")
                rap .= "`nWykryte przyczyny:`n" diagTxt
        }
        rap .= "`nJeśli problem nadal występuje, przejdź do zakładki 'Zgłoś błąd / pomysł' — przygotuje gotowe zgłoszenie na GitHubie (bez IP i bez wysyłania w tle)."
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("preset")
        }
        UstawWynikAI(rap,
            "Przeskanowano " skan.liczbaOkien " okien (" skan.razemKart " kart UIA)",
            "Diagnoza • ERR: " bledy.Length " • WARN: " ostrz.Length, false)
        return
    }

    ; 4. Tryb "Asystent" (Czat + Akcje na żywo)
    ; 4a. Puste pole -> ekran powitalny z konkretnymi przykładami
    if (opis = "") {
        skanInit := SkanujSrodowiskoNaZywoAI(true, false)
        odp := "ASYSTENT YT NEXUS HUB v" APP_VERSION "`n`n"
        odp .= "W czym mogę pomóc? Wpisz polecenie lub pytanie powyżej i naciśnij Enter:`n`n"
        odp .= "  Szybkie polecenia (działają od razu lokalnie):`n"
        odp .= "    • włącz R, ustaw głośność 35%, przełącz na Netflix`n"
        odp .= "    • tryb filmowy / tryb nauki / tryb nocny / tryb stealth`n"
        odp .= "    • wylosuj motyw, przezroczystość 20%, ciszej / głośniej`n"
        odp .= "    • jakie mam otwarte karty / pokaż bazę filmów / jakie mam skróty`n"
        odp .= "    • przelicz 185s na mm:ss / policz (1840 + 60) / 2`n`n"
        odp .= "  Coś nie działa lub masz pomysł na nową funkcję?`n"
        odp .= "    • Otwórz zakładkę 'Zgłoś błąd / pomysł' (sam widzisz treść i wysyłasz przez GitHub Issues — bez zbierania IP).`n`n"
        if (optGeminiApiKey = "")
            odp .= "  Opcjonalny czat AI (Gemini lub lokalna Ollama):`n    • Kliknij 'Klucz Gemini' w prawym górnym rogu.`n`n"
        else
            odp .= "  Połączono z modelem: " (CzyTrybOllama() ? ("Ollama (" PobierzNazweModeluOllama() ")") : ("Gemini (" optGeminiModel ")")) "`n`n"
        odp .= "Szybki podgląd środowiska:`n" skanInit.tekst
        UstawWynikAI(odp,
            optGeminiApiKey != "" ? ("Model aktywny (" (CzyTrybOllama() ? PobierzNazweModeluOllama() : optGeminiModel) ") — napisz coś i wciśnij Enter") : "Gotowy — wpisz polecenie i naciśnij Enter",
            "Asystent • Enter = wyślij • Shift+Enter = nowa linia", false)
        return
    }

    ; 4b. Najpierw błyskawicznie wykonaj kalkulator i proste komendy lokalnie (działa od razu nawet bez sieci!)
    low := StrLower(opis)
    wynMat := ObliczWyrazenieMatematyczneAI(opis)
    if (wynMat != "") {
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("preset")
        }
        aiPoleWejscie.Value := ""
        prefMat := InStr(wynMat, "=") ? "Wynik: " : ""
        DopiszDoCzatuAI(opis, prefMat . wynMat, "Obliczono lokalnie", "Kalkulator")
        return
    }

    wykonaneAkcje := WykonajPoleceniaNaturalneAI(opis)
    if (wykonaneAkcje.Length > 0) {
        odpAk := "Gotowe! Zmieniono w aplikacji:`n"
        for ak in wykonaneAkcje
            odpAk .= "  + " ak "`n"
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("update")
        }
        aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(opis, odpAk, "Wykonano " wykonaneAkcje.Length " akcji", "Ustawienia zapisane")
        return
    }

    ; 4c. Jeśli podłączono Gemini API lub Ollama -> wyślij pytanie do modelu w chmurze / lokalnie!
    cloudErrNota := ""
    if (uzyjCloudJesliMozliwe && optGeminiApiKey != "") {
        if WyslijZapytanieGeminiAsync(opis, "chat") {
            if dzwiek
                OdtworzDzwiekUI("check")
            return
        }
        cloudErrNota := "`n`n(Uwaga: nie udało się uruchomić zapytania do modelu AI — odpowiadam lokalnie.)"
    }

    ; Zapytania o otwarte karty (REALNY SKAN UIA!)
    if RegExMatch(low, "i)(otwarte\s+kart|jakie\s+kart|skanuj\s+kart|co\s+mam\s+otwart|przeglądark|przegladark)") {
        skK := SkanujSrodowiskoNaZywoAI(false, true)
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("preset")
        }
        aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(opis, skK.tekst, "Zeskanowano " skK.razemKart " kart w " skK.liczbaOkien " oknach", "Live UIA Tab Scanner")
        return
    }

    ; Zapytania o bazę filmów YT
    if RegExMatch(low, "i)(ile\s+mam\s+film|pokaż\s+baz|pokaz\s+baz|lista\s+film|jakie\s+film)") {
        if (bazaLista.Length = 0) {
            odpB := "Twoja baza filmów YT jest obecnie pusta (0 filmów). Wklej link YouTube tutaj lub w prawej kolumnie, aby go dodać."
        } else {
            odpB := "Zapisane filmy w bazie YT (" bazaLista.Length "):`n"
            for idxF, fl in bazaLista
                odpB .= "  " idxF ") " (fl.tytul != "" ? fl.tytul : fl.id) " [" (fl.dlugosc > 0 ? FormatujCzas(fl.dlugosc) : "auto") "]`n"
        }
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("preset")
        }
        aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(opis, odpB, "Baza filmów YT: " bazaLista.Length, "Live Database Inspector")
        return
    }

    ; Zapytania o aktualne skróty / status
    if RegExMatch(low, "i)(jakie\s+mam\s+skrót|jakie\s+mam\s+skrot|pokaż\s+skrót|pokaz\s+skrot|status\s+aplikacj|co\s+jest\s+włączon|co\s+jest\s+wlaczon)") {
        odpS := "Aktualne skróty i cel:`n"
            . "  • Y (Szybki skok): " (aktywnyY ? "ON" : "OFF") "  [" FormatujSkrot(skrotY) "]`n"
            . "  • R (Losowy YT):   " (aktywnyR ? "ON" : "OFF") "  [" FormatujSkrot(skrotR) "]`n"
            . "  • L (Blokada):     " (aktywnyL ? "ON" : "OFF") "  [" FormatujSkrot(skrotL) "]`n"
            . "  • Pokaż/schowaj:   CTRL + ALT + N`n"
            . "  • Cel: " optCelStrona "  |  Przeglądarka: " NazwaPrzegladarki(optPrzegladarka)
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("preset")
        }
        aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(opis, odpS, "Odczytano stan skrótów", "Live State Inspector")
        return
    }

    ; Zbyt krótki / niejasny tekst -> czytelna podpowiedź dla użytkownika
    if (StrLen(opis) < 4 || RegExMatch(low, "^(test|hej|cześć|czesc|siema|elo|hi|hello|ping|\?+)$")) {
        odpP := (RegExMatch(low, "^(hej|cześć|czesc|siema|elo|hi|hello|test|ping)$"))
            ? "Cześć! Jestem asystentem YT Nexus Hub v" APP_VERSION ". Możesz napisać np.:`n"
            : "Nie rozpoznałem polecenia '" opis "' w trybie lokalnym. Przykłady:`n"
        odpP .= "  • tryb filmowy / tryb nauki / tryb nocny / tryb stealth`n"
            . "  • włącz R, głośność 40%, przełącz na Netflix`n"
            . "  • wylosuj motyw, przezroczystość 20%, ciszej / głośniej`n"
            . "  • jakie mam otwarte karty / pokaż bazę filmów / jakie mam skróty`n`n"
            . "Aby zgłosić błąd lub pomysł autorowi, otwórz zakładkę 'Zgłoś błąd / pomysł'."
        if dzwiek {
            aiGenFlash := 1.0
            OdtworzDzwiekUI("click")
        }
        if (RegExMatch(low, "^(hej|cześć|czesc|siema|elo|hi|hello|test|ping)$"))
            aiPoleWejscie.Value := ""
        DopiszDoCzatuAI(opis, odpP . cloudErrNota, "Gotowy na kolejne pytanie", "Asystent lokalny")
        return
    }

    ; Rozbudowane pytanie / zgłoszenie problemu offline -> pomocne wskazówki bez ujawniania kodu
    bledyL := [], ostrzL := []
    for wpis in logLista {
        if (wpis.typ = "ERR")
            bledyL.Push(wpis)
        else if (wpis.typ = "WARN")
            ostrzL.Push(wpis)
    }
    analiza := AnalizujIntencjeAI(opis, "auto", bledyL, ostrzL)

    odp := "Obszar: " analiza.katStr "`n"
    if (analiza.hipotezy.Length > 0) {
        odp .= "`nMożliwa przyczyna:`n"
        for h in analiza.hipotezy
            odp .= "  • " h "`n"
    }
    odp .= "`nCo warto sprawdzić:`n"
    for iK, kr in analiza.kroki
        odp .= "  " iK ") " kr "`n"
    odp .= "`nJeśli problem dalej występuje albo chcesz zaproponować zmianę, otwórz zakładkę 'Zgłoś błąd / pomysł' (sam podglądasz i wysyłasz przez GitHub Issues — bez zbierania IP)."

    if dzwiek {
        aiGenFlash := 1.0
        OdtworzDzwiekUI("preset")
    }
    aiPoleWejscie.Value := ""
    DopiszDoCzatuAI(opis, odp . cloudErrNota, "Wskazówka lokalna: " analiza.katStr, "Pomoc • " analiza.katStr)
}

KopiujPromptAI() {
    global aiPoleWynik, aiCopyFlash, aiStatusInfo
    if !aiPoleWynik
        return
    txt := Trim(aiPoleWynik.Value)
    global aiTryb, aiReportTyp, aiReportLogs, aiPoleWejscie
    if (aiTryb = "report") {
        opisR := aiPoleWejscie ? Trim(aiPoleWejscie.Value) : ""
        repR := ZbudujZgloszenieGitHub(opisR, aiReportTyp, aiReportLogs)
        txt := repR.body
    }
    if (txt = "") {
        UruchomZapytanieAI(false, false)
        txt := Trim(aiPoleWynik.Value)
    }
    if (txt = "")
        return
    try {
        A_Clipboard := txt
    } catch {
        aiStatusInfo := "Schowek jest chwilowo zajęty"
        OdtworzDzwiekUI("warn")
        PokazHUD("Schowek jest chwilowo zajęty", 0xFFFBBF24)
        return
    }
    aiCopyFlash := 1.0
    aiStatusInfo := "Skopiowano wynik AI do schowka (Ctrl+V)"
    OdtworzDzwiekUI("update")
    LogujZdarzenie("OK", "YT Nexus AI: skopiowano wynik do schowka")
    PokazHUD("Skopiowano wynik AI do schowka!", PobierzPaleteMotywu().accent2)
    RenderUI()
}

SprawdzZdrowieAplikacjiAI() {
    global aktywnyY, aktywnyR, aktywnyL, bazaLista, folderAktualizacji, audioVoices, optDzwiekiUI, skanStrony
    uwagi := []
    if (!aktywnyY && !aktywnyR && !aktywnyL)
        uwagi.Push("Wszystkie skróty (Y / R / L) są aktualnie wyłączone.")
    if (aktywnyR && bazaLista.Length = 0)
        uwagi.Push("Skrót R jest włączony, ale baza filmów YT ma 0 linków.")
    if (folderAktualizacji = "" || !DirExist(folderAktualizacji))
        uwagi.Push("Folder aktualizacji nie istnieje (" folderAktualizacji ").")
    if (optDzwiekiUI && audioVoices.Length = 0)
        uwagi.Push("Silnik audio waveOut nie został jeszcze otwarty (fallback PlaySoundW).")
    if (IsObject(skanStrony) && skanStrony.HasOwnProp("blad") && skanStrony.blad)
        uwagi.Push("Ostatnie skanowanie strony docelowej zakończyło się ostrzeżeniem.")
    return uwagi
}

AnalizujIntencjeAI(opisUzytkownika, tryb, bledy, ostrz) {
    szuk := StrLower(opisUzytkownika)
    if (tryb = "diag") {
    for b in bledy
        szuk .= " " StrLower(b.tekst)
    for w in ostrz
        szuk .= " " StrLower(w.tekst)
    }

    ma := (wz) => (RegExMatch(szuk, "i)" wz) > 0)
    kategorie := [], hipotezy := [], kroki := []
    priorytet := (bledy.Length > 0 || tryb = "diag" || ma("crash|nie odpala|error|błąd|blad|wywala|nie działa|nie dziala|popsut")) ? "Wysoki" : "Standardowy"

    if ma("fps|plynn|płynn|wolno|lag|zacin|tnie|klatk|cpu") {
        kategorie.Push("Wydajność")
        hipotezy.Push("Chwilowe obciążenie komputera lub duża liczba otwartych kart w przeglądarce.")
        kroki.Push("Zamknij zbędne okna lub zmniejsz przezroczystość motywu Własny do 0%.")
    }
    if ma("skrot|skrót|przelacz|przełącz|youtube|\byt\b|stron|kart|przeglad|przegląd|opera|chrome|edge|brave|firefox|fullscreen|pelny|pełny|f11|blokad|losow") {
        kategorie.Push("Skróty i przeglądarka")
        hipotezy.Push("Wybrana karta nie jest otwarta albo filtr przeglądarki wskazuje inną przeglądarkę.")
        kroki.Push("Kliknij 'Skan kart' w zakładce Diagnoza, sprawdź filtr przeglądarki (np. Auto) oraz użyj przycisku Auto-Naprawa.")
    }
    if ma("wyglad|wygląd|kolor|motyw|styl|kafel|przycisk|tekst|czcionk|przezrocz|szkl|glass|kreator|ramk|ikon") {
        kategorie.Push("Wygląd i motywy")
        hipotezy.Push("Układ kafelków lub kontrast wybranego motywu wymaga dopasowania.")
        kroki.Push("Wpisz 'wylosuj motyw' albo wybierz gotowy motyw (Aurora / Emerald / Crimson / Arctic). Możesz też zresetować układ kafelków z menu ikony obok zegara.")
    }
    if ma("dzwiek|dźwięk|audio|glosn|głośn|fade|spotify|waveout|muzyk") {
        kategorie.Push("Dźwięk i audio")
        hipotezy.Push("Dźwięki UI lub pauza audio mogą być wyłączone albo ustawione pod inny odtwarzacz.")
        kroki.Push("Sprawdź przełączniki 'Dźwięki UI', 'Fade audio' oraz tryb 'Pauza audio' (Auto / Spotify / Media Key).")
    }
    if ma("update|aktualiz|zip|folder|wersj|instal") {
        kategorie.Push("Aktualizacje")
        hipotezy.Push("Problem z połączeniem z GitHubem albo nieistniejącym lokalnym folderem paczek ZIP.")
        kroki.Push("Sprawdź przełącznik GitHub / ZIP na pasku statusu i kliknij Auto-Naprawa.")
    }
    if ma("\bai\b|gemini|ollama|klucz|zgłos|zglos|błąd|blad") {
        kategorie.Push("Asystent i zgłoszenia")
        hipotezy.Push("Konfiguracja opcjonalnego klucza API lub chęć zgłoszenia uwagi autorowi.")
        kroki.Push("Zweryfikuj klucz w 'Klucz Gemini' albo przejdź do zakładki 'Zgłoś błąd / pomysł'.")
    }

    if (kategorie.Length = 0) {
        kategorie.Push("Pomoc ogólna")
        kroki.Push("Sprawdź zakładkę Diagnoza i kliknij Auto-Naprawa, a jeśli problem się powtórzy — zgłoś go w zakładce 'Zgłoś błąd / pomysł'.")
    }
    katStr := ""
    for iK, kNaz in kategorie
        katStr .= (iK > 1 ? " + " : "") kNaz
    return { priorytet: priorytet, katStr: katStr, hipotezy: hipotezy, kroki: kroki }
}

DiagnozujBledyKonsoli(bledyLista) {
    if (bledyLista.Length = 0)
        return ""
    diag := ""
    widziane := Map()
    dodajDiag(klucz, opis) {
        if !widziane.Has(klucz) {
            widziane[klucz] := true
            diag .= "  - " opis "`n"
        }
    }
    for b in bledyLista {
        low := StrLower(b.tekst)
        if InStr(low, "brak otwartej przeglądarki")
            dodajDiag("przegl", "Brak aktywnego okna wybranej przeglądarki — sprawdź filtr przeglądarki (Auto/Opera/Chrome/Edge/Brave/Firefox).")
        if InStr(low, "nie znaleziono otwartej karty") || InStr(low, "nie znaleziono karty")
            dodajDiag("karta", "Nie dopasowano tytułu karty docelowej — upewnij się, że karta jest otwarta i tytuł zawiera nazwę strony.")
        if InStr(low, "brak włączonego filmu na youtube")
            dodajDiag("ytfilm", "Otwarta karta YouTube nie ma włączonego konkretnego filmu (strona główna/feed).")
        if InStr(low, "baza filmów yt jest pusta")
            dodajDiag("baza", "Baza filmów YT dla skrótu R jest pusta — wklej link YouTube w prawej kolumnie.")
        if InStr(low, "aktualizacj") || InStr(low, "folderu aktualizacji") || InStr(low, "paczka")
            dodajDiag("update", "Problem z folderem aktualizacji lub pobieraną paczką — kliknij Auto-Naprawa.")
        else if InStr(low, "ollama")
            dodajDiag("ollama", "Brak odpowiedzi lokalnej Ollamy — upewnij się, że Ollama działa na 127.0.0.1:11434 i model jest pobrany.")
        else if InStr(low, "gemini api")
            dodajDiag("gemini", "Błąd połączenia lub klucza Gemini API — sprawdź klucz w przycisku Klucz Gemini.")
        else if InStr(low, "altgr") || InStr(low, "zajęty") || InStr(low, "nieobsługiwana kombinacja")
            dodajDiag("hotkey", "Problem ze skrótem klawiszowym — wybierz inną kombinację (np. Ctrl+Alt+Y) i unikaj prawego Alt (AltGr).")
        else if InStr(low, "nie udało się") || InStr(low, "błąd")
            dodajDiag("gen_" b.czas, "Błąd o " b.czas ": '" b.tekst "'.")
    }
    return diag
}

; ============================================================
; RENDEROWANIE I INTERAKCJA IN-APP AI STUDIO (ESTETYKA LIQUID GLASS)
; ============================================================
RysujSuwakScrollAiInApp(g, ctrlHwnd, sx, sy, sh, visLines, pal, hov) {
    if !ctrlHwnd
        return false
    visLines := PobierzWidoczneLinieEdit(ctrlHwnd, visLines)
    totLines := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00BA, "uptr", 0, "ptr", 0, "int")
    if (totLines <= visLines)
        return false
    topLine := DllCall("SendMessageW", "ptr", ctrlHwnd, "uint", 0x00CE, "uptr", 0, "ptr", 0, "int")
    maxTop := Max(1, totLines - visLines)
    frac := Clamp(topLine / maxTop, 0.0, 1.0)
    thumbH := Clamp(sh * (visLines / totLines), 22.0, sh - 6.0)
    thumbY := sy + (sh - thumbH) * frac
    trW := 3.6 + 1.2 * hov
    tx := sx - trW * 0.5
    RysujZaokraglonyRect(g, tx, sy, trW, sh, trW * 0.5, (0x36 << 24) | (pal.trackBg & 0xFFFFFF), 0, 0)
    RysujZaokraglonyGradientRect(g, tx, thumbY, trW, thumbH, trW * 0.5,
        MieszajKolor((0xB8 << 24) | (pal.accent1 & 0xFFFFFF), 0xF5FFFFFF, hov * 0.35),
        MieszajKolor((0xB8 << 24) | (pal.accent2 & 0xFFFFFF), 0xF5FFFFFF, hov * 0.35), 0, 0)
    return true
}

RysujModalAI(g, pal, pulse, mixA, eased, hovOf, hbs) {
    global APP_VERSION, modalCardRect, czcionki, formaty
    global aiPoleWejscie, aiPoleWynik, aiTryb, aiCopyFlash, aiGenFlash
    global aiStatusInfo, aiAnalizaInfo, aiZdrowieInfo, aiZdrowieOk, aiPromptStats
    global optGeminiApiKey, optGeminiModel, aiApiWToku, aiApiPhase
    global pSharedPen, fnSetPenColor, fnSetPenWidth, fnDrawLine

    geo := ObliczGeometrieAI()
    mx := geo.mx, my := geo.my, mw := geo.mw, mh := geo.mh
    modalCardRect := { x: mx, y: my, w: mw, h: mh }

    ; Główna szklana tafla AI Studio (głęboki kontrast, wyraźna ramka Aurora, zero prześwitów tła)
    bdrCol := MieszajKolor(pal.accent1, pal.accent2, mixA)
    RysujZewnetrznaPoswiateKarty(g, mx, my, mw, mh, 24, bdrCol, 0.62 * eased)
    RysujZaokraglonyRect(g, mx - 10, my - 4, mw + 20, mh + 22, 28, (Round(135 * eased) << 24) | 0x000000, 0, 0)
    RysujZaokraglonyGradientRect(g, mx, my, mw, mh, 24,
        (Round(250 * eased) << 24) | (pal.bg1 & 0xFFFFFF),
        (Round(250 * eased) << 24) | (pal.bg2 & 0xFFFFFF),
        (Round(195 * eased) << 24) | (bdrCol & 0xFFFFFF), 1.45)

    ; 1. NAGŁÓWEK: Emblem wektorowy + tytuł + pigułka wersji + zintegrowany panel LLM/Zamknij
    WypelnijKolo(g, mx + 18, my + 13, 40, (0x26 << 24) | (pal.accent1 & 0xFFFFFF))
    RysujZaokraglonyGradientRect(g, mx + 22, my + 17, 32, 32, 16, pal.accent1, pal.accent2, 0x90FFFFFF, 1.0)
    RysujIkoneWektorowaAI(g, "spark", mx + 38.0, my + 33.0, 0xFFFFFFFF, 6.4)

    RysujTekst(g, "YT Nexus AI", mx + 64, my + 12, 128, 24, czcionki["brand"], 0xFFFFFFFF, formaty["leftM"])
    RysujZaokraglonyRect(g, mx + 186, my + 15, 58, 19, 9.5, (0x3A << 24) | (pal.accent2 & 0xFFFFFF), (0x88 << 24) | (pal.accent2 & 0xFFFFFF), 0.9)
    RysujTekst(g, "v" APP_VERSION, mx + 186, my + 15, 58, 19, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    ; Prawa strona nagłówka wyliczana przed statusem, aby napis nigdy nie wchodził na przyciski!
    clX := mx + mw - 50
    maKlucz := (optGeminiApiKey != "")
    czyOl := CzyTrybOllama()
    keyW := maKlucz ? 114 : 126
    keyX := clX - 10 - keyW
    modW := maKlucz ? 104 : 96
    modX := keyX - 8 - modW
    RysujTekst(g, aiStatusInfo, mx + 64, my + 36, Max(140.0, modX - (mx + 64.0) - 10.0), 16, czcionki["tiny"], 0xFFB8C5DB, formaty["leftM"])

    hCl := hovOf("aiBtnClose")
    RysujZaokraglonyRect(g, clX, my + 19, 28, 28, 14,
        MieszajKolor(pal.glassBg, 0xCCF43F5E, hCl), MieszajKolor(0x4CFFFFFF, 0xF0FFFFFF, hCl), 1.0)
    RysujTekst(g, "✕", clX, my + 19, 28, 28, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    hbs.Push({ id: "aiBtnClose", x: clX, y: my + 19, w: 28, h: 28 })

    hKey := hovOf("aiBtnKey")
    keyCol := maKlucz ? pal.autoAccent : pal.accent2
    RysujZaokraglonyRect(g, keyX, my + 19 - 1.1 * hKey, keyW, 28, 14,
        MieszajKolor((((maKlucz ? 0x42 : 0x56) << 24) | (keyCol & 0xFFFFFF)), (0xBA << 24) | (keyCol & 0xFFFFFF), hKey),
        MieszajKolor((0x92 << 24) | (keyCol & 0xFFFFFF), 0xF5FFFFFF, hKey), 1.0)
    RysujIkoneWektorowaAI(g, "key", keyX + 16.0, my + 33.0 - 1.1 * hKey, maKlucz ? 0xFFFFFFFF : pal.accent3, 4.8)
    keyTxt := czyOl ? "Ollama: ON" : (maKlucz ? "Gemini: ON" : "Klucz Gemini")
    RysujTekst(g, keyTxt, keyX + 24, my + 19 - 1.1 * hKey, keyW - 30, 28, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    hbs.Push({ id: "aiBtnKey", x: keyX, y: my + 19, w: keyW, h: 28 })
    hMod := hovOf("aiBtnModel")
    RysujZaokraglonyRect(g, modX, my + 19 - 1.1 * hMod, modW, 28, 14,
        MieszajKolor(pal.glassBg, (0x9C << 24) | (pal.accent1 & 0xFFFFFF), hMod),
        MieszajKolor(pal.cardBorder, 0xE8FFFFFF, hMod), 1.0)
    RysujIkoneWektorowaAI(g, "chip", modX + 16.0, my + 33.0 - 1.1 * hMod, pal.accent3, 4.6)
    modTxt := czyOl ? "Ollama" : (maKlucz ? (optGeminiModel = "gemini-3.8-flash" ? "3.8 Flash" : (optGeminiModel = "gemini-2.5-flash-lite" ? "2.5 Lite" : "3.5 Lite")) : "Lokalny")
    RysujTekst(g, modTxt, modX + 24, my + 19 - 1.1 * hMod, modW - 30, 28, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    hbs.Push({ id: "aiBtnModel", x: modX, y: my + 19, w: modW, h: 28 })

    ; Subtelny separator pod nagłówkiem
    DllCall(fnSetPenColor, "ptr", pSharedPen, "uint", (0x28 << 24) | (pal.accent3 & 0xFFFFFF))
    DllCall(fnSetPenWidth, "ptr", pSharedPen, "float", 1.0)
    DllCall(fnDrawLine, "ptr", g, "ptr", pSharedPen, "float", mx + geo.padX, "float", my + 58.0, "float", mx + mw - geo.padX, "float", my + 58.0)

    ; 2. SEGMENTOWANY PASEK 3 PRZYJAZNYCH ZAKŁADEK (Asystent | Diagnoza | Zgłoś błąd / pomysł)
    global aiReportTyp, aiReportLogs
    RysujZaokraglonyRect(g, geo.inCardX, geo.tabTrackY, geo.inCardW, 34, 17,
        (0x74 << 24) | (pal.glassBg & 0xFFFFFF), (0x44 << 24) | (pal.cardBorder & 0xFFFFFF), 1.0)

    static aiTryby := [
        { id: "chat",   etyk: "Asystent",             ico: "spark",  wFrac: 0.33 },
        { id: "diag",   etyk: "Diagnoza",             ico: "pulse",  wFrac: 0.33 },
        { id: "report", etyk: "Zgłoś problem",        ico: "export", wFrac: 0.34 }
    ]
    tGap := 4.0
    tAvail := geo.inCardW - 8.0 - tGap * (aiTryby.Length - 1)
    cx := geo.inCardX + 4.0
    for idxM, mObj in aiTryby {
        cw := (idxM = aiTryby.Length) ? ((geo.inCardX + geo.inCardW - 4.0) - cx) : Round(tAvail * mObj.wFrac)
        hbId := "aiMode_" mObj.id
        hM := hovOf(hbId)
        aktM := (aiTryb = mObj.id)
        ty := geo.tabTrackY + 3.0
        if aktM {
            RysujZaokraglonyGradientRect(g, cx, ty, cw, 28, 14,
                (0xE0 << 24) | (pal.accent1 & 0xFFFFFF),
                (0xE0 << 24) | (pal.accent2 & 0xFFFFFF), 0xB8FFFFFF, 1.0)
        } else {
            bdrT := (mObj.id = "report")
                ? MieszajKolor((0x52 << 24) | (pal.accent2 & 0xFFFFFF), 0xD8FFFFFF, hM)
                : ((hM > 0.04) ? (Round(hM * 140) << 24) | (pal.accent3 & 0xFFFFFF) : 0)
            fillT := (hM > 0.02) ? (Round(hM * 95) << 24) | (pal.accent1 & 0xFFFFFF) : 0
            if (fillT != 0 || bdrT != 0)
                RysujZaokraglonyRect(g, cx, ty, cw, 28, 14, fillT, bdrT, bdrT != 0 ? 0.95 : 0)
        }
        icoCol := aktM ? 0xFFFFFFFF : MieszajKolor((mObj.id = "report") ? pal.accent2 : pal.accent3, 0xFFFFFFFF, hM)
        txtCol := aktM ? 0xFFFFFFFF : MieszajKolor(0xFFB8C5DB, 0xFFFFFFFF, hM)
        RysujIkoneWektorowaAI(g, mObj.ico, cx + 20.0, ty + 14.0, icoCol, 4.8)
        RysujTekst(g, mObj.etyk, cx + 28, ty, cw - 34, 28, czcionki["tiny"], txtCol, formaty["center"])
        hbs.Push({ id: hbId, x: cx, y: ty, w: cw, h: 28 })
        cx += cw + tGap
    }

    ; 3. KARTA WEJŚCIOWA (ASYSTENT / DIAGNOZA: szybkie akcje | ZGŁOŚ BŁĄD: typ + jawna zgoda na logi)
    RysujZaokraglonyRect(g, geo.inCardX, geo.inCardY, geo.inCardW, geo.inCardH, 16, pal.cardBg, pal.cardBorder, 1.1)
    if (aiTryb = "report") {
        RysujTekst(g, "Napisz, co poprawić lub zgłosić", geo.inCardX + 14, geo.inCardY + 6, Max(160, geo.inCardW - 340), 22, czcionki["pill"], 0xFFF8FAFC, formaty["leftM"])
        static repChips := [
            { id: "bug",      etyk: "Błąd",    w: 62 },
            { id: "idea",     etyk: "Pomysł",  w: 72 },
            { id: "question", etyk: "Pytanie", w: 72 }
        ]
        rx := geo.inCardX + geo.inCardW - 10 - (62 + 72 + 72 + 94 + 18)
        for rc in repChips {
            rId := "aiRepTyp_" rc.id
            hR := hovOf(rId)
            aktR := (aiReportTyp = rc.id)
            ry := geo.inCardY + 6.0 - 1.0 * hR
            colR := (rc.id = "bug") ? 0xFFF43F5E : ((rc.id = "idea") ? pal.autoAccent : pal.accent2)
            RysujZaokraglonyRect(g, rx, ry, rc.w, 22, 11,
                aktR ? ((0xCC << 24) | (colR & 0xFFFFFF)) : MieszajKolor(pal.glassBg, (0x88 << 24) | (colR & 0xFFFFFF), hR),
                aktR ? 0xF0FFFFFF : MieszajKolor((0x4A << 24) | (colR & 0xFFFFFF), 0xE8FFFFFF, hR), 0.9)
            RysujTekst(g, rc.etyk, rx, ry, rc.w, 22, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
            hbs.Push({ id: rId, x: rx, y: geo.inCardY + 6, w: rc.w, h: 22 })
            rx += rc.w + 6
        }
        hLg := hovOf("aiRepLogs")
        lyR := geo.inCardY + 6.0 - 1.0 * hLg
        colLg := aiReportLogs ? pal.autoAccent : 0xFF64748B
        RysujZaokraglonyRect(g, rx, lyR, 94, 22, 11,
            aiReportLogs ? ((0x58 << 24) | (pal.autoAccent & 0xFFFFFF)) : MieszajKolor(pal.glassBg, 0x72334155, hLg),
            aiReportLogs ? ((0xC0 << 24) | (pal.autoAccent & 0xFFFFFF)) : MieszajKolor(0x4894A3B8, 0xD8FFFFFF, hLg), 0.9)
        WypelnijKolo(g, rx + 9, lyR + 8, 6, colLg)
        RysujTekst(g, aiReportLogs ? "Logi: ON" : "Logi: OFF", rx + 16, lyR, 74, 22, czcionki["tiny"], aiReportLogs ? 0xFFFFFFFF : 0xFFCBD5E1, formaty["center"])
        hbs.Push({ id: "aiRepLogs", x: rx, y: geo.inCardY + 6, w: 94, h: 22 })
    } else {
        inTitle := (aiTryb = "diag") ? "Opisz problem do sprawdzenia (opcjonalnie)" : "Polecenie lub pytanie"
        RysujTekst(g, inTitle, geo.inCardX + 14, geo.inCardY + 6, Max(160, geo.inCardW - 418), 22, czcionki["pill"], 0xFFF8FAFC, formaty["leftM"])

        static aiQuick := [
            { id: "scan",   etyk: "Skan kart",    ico: "radar",   w: 88 },
            { id: "film",   etyk: "Tryb filmowy", ico: "film",    w: 102 },
            { id: "theme",  etyk: "Losuj motyw",  ico: "palette", w: 98 },
            { id: "report", etyk: "Zgłoś błąd",   ico: "export",  w: 92 }
        ]
        qx := geo.inCardX + geo.inCardW - 10 - (88 + 102 + 98 + 92 + 18)
        for qObj in aiQuick {
            qId := "aiQck_" qObj.id
            hQ := hovOf(qId)
            qy := geo.inCardY + 6.0 - 1.0 * hQ
            RysujZaokraglonyRect(g, qx, qy, qObj.w, 22, 11,
                MieszajKolor(pal.glassBg, (0x9C << 24) | (pal.accent2 & 0xFFFFFF), hQ),
                MieszajKolor((0x4A << 24) | (pal.accent3 & 0xFFFFFF), 0xE8FFFFFF, hQ), 0.9)
            RysujIkoneWektorowaAI(g, qObj.ico, qx + 13.0, qy + 11.0, MieszajKolor(pal.accent2, 0xFFFFFFFF, hQ), 4.2)
            RysujTekst(g, qObj.etyk, qx + 21, qy, qObj.w - 25, 22, czcionki["tiny"], MieszajKolor(0xFFD6E0F0, 0xFFFFFFFF, hQ), formaty["center"])
            hbs.Push({ id: qId, x: qx, y: geo.inCardY + 6, w: qObj.w, h: 22 })
            qx += qObj.w + 6
        }
    }

    RysujZaokraglonyRect(g, geo.inBoxX, geo.inBoxY, geo.inBoxW, geo.inBoxH, 12, pal.inputBg, (0x72 << 24) | (pal.accent1 & 0xFFFFFF), 1.1)
    if (aiPoleWejscie && RysujSuwakScrollAiInApp(g, aiPoleWejscie.Hwnd, geo.inBoxX + geo.inBoxW - 7, geo.inEditY, geo.inEditH, 5, pal, hovOf("aiScrIn")))
        hbs.Push({ id: "aiScrIn", x: geo.inBoxX + geo.inBoxW - 14, y: geo.inEditY, w: 14, h: geo.inEditH })

    ; 4. CZYSTY PASEK AKCJI (1 GŁÓWNY PRZYCISK CTA + 3 ELEGANCKIE PRZYCISKI SZKLANE)
    bGap := 10.0
    genW := 214.0, fixW := 148.0, clrW := 104.0
    bx := geo.inCardX

    hGen := hovOf("aiBtnGen")
    gy := geo.actY - 1.3 * hGen
    RysujZaokraglonyGradientRect(g, bx, gy, genW, 34, 17,
        MieszajKolor(pal.accent1, 0xFFFFFFFF, Max(hGen * 0.16, aiGenFlash * 0.22)),
        MieszajKolor(pal.accent2, 0xFFFFFFFF, Max(hGen * 0.16, aiGenFlash * 0.22)),
        0xC8FFFFFF, 1.05)
    RysujIkoneWektorowaAI(g, (aiTryb = "report") ? "export" : (aiApiWToku ? "radar" : "send"), bx + 20.0, gy + 17.0, 0xFFFFFFFF, 5.0)
    genTxt := (aiTryb = "report") ? "Otwórz na GitHubie" : (aiApiWToku ? "Generowanie..." : (aiGenFlash > 0.25 ? "Gotowe!" : (maKlucz ? "Wyślij do AI (Enter)" : "Wyślij / Wykonaj")))
    RysujTekst(g, genTxt, bx + 28, gy, genW - 36, 34, czcionki["pill"], 0xFFFFFFFF, formaty["center"])
    hbs.Push({ id: "aiBtnGen", x: bx, y: geo.actY, w: genW, h: 34 })
    bx += genW + bGap

    errCnt := PoliczBledyWKonsoli()
    hFx := hovOf("aiBtnFix")
    fy := geo.actY - 1.2 * hFx
    fxC := (errCnt > 0) ? 0xFFF43F5E : pal.autoAccent
    RysujZaokraglonyRect(g, bx, fy, fixW, 34, 17,
        MieszajKolor((((errCnt > 0 ? 0x52 : 0x62) << 24) | (errCnt > 0 ? (fxC & 0xFFFFFF) : (pal.glassBg & 0xFFFFFF))), (0xA8 << 24) | (fxC & 0xFFFFFF), hFx),
        MieszajKolor((0x78 << 24) | (fxC & 0xFFFFFF), 0xF0FFFFFF, hFx), 1.0)
    RysujIkoneWektorowaAI(g, "wrench", bx + 18.0, fy + 17.0, MieszajKolor(fxC, 0xFFFFFFFF, hFx), 4.8)
    RysujTekst(g, errCnt > 0 ? ("Napraw (" errCnt " ERR)") : "Auto-Naprawa", bx + 26, fy, fixW - 32, 34, czcionki["tiny"], 0xFFF8FAFC, formaty["center"])
    hbs.Push({ id: "aiBtnFix", x: bx, y: geo.actY, w: fixW, h: 34 })
    bx += fixW + bGap

    hClr := hovOf("aiBtnClear")
    cyB := geo.actY - 1.2 * hClr
    RysujZaokraglonyRect(g, bx, cyB, clrW, 34, 17,
        MieszajKolor(pal.glassBg, 0x88334155, hClr), MieszajKolor(pal.cardBorder, 0xD8FFFFFF, hClr), 1.0)
    RysujIkoneWektorowaAI(g, "clear", bx + 17.0, cyB + 17.0, MieszajKolor(0xFF94A3B8, 0xFFFFFFFF, hClr), 4.6)
    RysujTekst(g, "Wyczyść", bx + 24, cyB, clrW - 28, 34, czcionki["tiny"], 0xFFE2E8F0, formaty["center"])
    hbs.Push({ id: "aiBtnClear", x: bx, y: geo.actY, w: clrW, h: 34 })

    ; Kopiuj wynik — wyrównany elegancko do prawej krawędzi
    copW := 136.0
    copX := geo.inCardX + geo.inCardW - copW
    hCop := hovOf("aiBtnCopy")
    copY := geo.actY - 1.2 * hCop
    copDone := (aiCopyFlash > 0.15)
    RysujZaokraglonyRect(g, copX, copY, copW, 34, 17,
        copDone ? ((0xB8 << 24) | (pal.autoAccent & 0xFFFFFF)) : MieszajKolor(pal.glassBg, (0xAA << 24) | (pal.accent2 & 0xFFFFFF), hCop),
        copDone ? 0xF0FFFFFF : MieszajKolor((0x68 << 24) | (pal.accent2 & 0xFFFFFF), 0xF0FFFFFF, hCop), 1.0)
    RysujIkoneWektorowaAI(g, "copy", copX + 18.0, copY + 17.0, copDone ? 0xFFFFFFFF : MieszajKolor(pal.accent2, 0xFFFFFFFF, hCop), 4.8)
    RysujTekst(g, copDone ? "Skopiowano!" : (aiTryb = "report" ? "Kopiuj treść" : "Kopiuj wynik"), copX + 26, copY, copW - 32, 34, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    hbs.Push({ id: "aiBtnCopy", x: copX, y: geo.actY, w: copW, h: 34 })

    ; 5. KARTA WYJŚCIOWA (ZINTEGROWANY STATUS + HEALTH BADGE + ANIMACJA MYŚLENIA)
    RysujZaokraglonyRect(g, geo.outCardX, geo.outCardY, geo.outCardW, geo.outCardH, 16, pal.cardBg,
        MieszajKolor(pal.cardBorder, (0xD0 << 24) | (pal.autoAccent & 0xFFFFFF), aiCopyFlash), 1.1)

    dotK := aiApiWToku ? pal.accent1 : pal.accent2
    WypelnijKolo(g, geo.outCardX + 14 - (aiApiWToku ? 1.5 * pulse : 0), geo.outCardY + 14 - (aiApiWToku ? 1.5 * pulse : 0),
        7 + (aiApiWToku ? 3.0 * pulse : 0), dotK)
    RysujTekst(g, aiAnalizaInfo, geo.outCardX + 28, geo.outCardY + 7, Max(180, geo.outCardW - 290), 22, czcionki["tiny"], 0xFFE2E8F0, formaty["leftM"])

    ; Prawa strona nagłówka wyjścia: statystyki + kapsuła zdrowia
    zdKol := aiZdrowieOk ? pal.autoAccent : 0xFFF43F5E
    zdW := 86.0
    zdX := geo.outCardX + geo.outCardW - 10 - zdW
    RysujZaokraglonyRect(g, zdX, geo.outCardY + 8, zdW, 20, 10, (0x3A << 24) | (zdKol & 0xFFFFFF), (0x88 << 24) | (zdKol & 0xFFFFFF), 0.9)
    RysujTekst(g, aiZdrowieInfo, zdX, geo.outCardY + 8, zdW, 20, czcionki["tiny"], 0xFFFFFFFF, formaty["center"])
    RysujTekst(g, aiPromptStats, zdX - 166, geo.outCardY + 7, 158, 22, czcionki["tiny"], 0xFF94A3B8, formaty["rightM"])

    if aiApiWToku {
        sPos := 0.5 - 0.5 * Cos(aiApiPhase * 1.4)
        segW := Min(220.0, geo.outCardW * 0.36)
        segX := geo.outCardX + 12 + (geo.outCardW - 24 - segW) * sPos
        RysujZaokraglonyGradientRect(g, segX, geo.outCardY + 32.5, segW, 2.4, 1.2, pal.accent1, pal.accent2, 0, 0)
    }

    RysujZaokraglonyRect(g, geo.outBoxX, geo.outBoxY, geo.outBoxW, geo.outBoxH, 12, (0xF2 << 24) | (pal.bg1 & 0xFFFFFF), (0x5A << 24) | (pal.accent2 & 0xFFFFFF), 1.0)
    if (aiPoleWynik && RysujSuwakScrollAiInApp(g, aiPoleWynik.Hwnd, geo.outBoxX + geo.outBoxW - 7, geo.outEditY, geo.outEditH, 16, pal, hovOf("aiScrOut")))
        hbs.Push({ id: "aiScrOut", x: geo.outBoxX + geo.outBoxW - 14, y: geo.outEditY, w: 14, h: geo.outEditH })

    ; 6. STOPKA
    RysujTekst(g, "Enter = wyślij  •  Shift+Enter = nowa linia  •  Kółko myszy = przewijaj  •  Esc / klik obok = zamknij",
        mx + 22, my + mh - 24, mw - 44, 16, czcionki["tiny"], 0x88CBD5E1, formaty["center"])
}

ObsluzKlikModalaAI(mId, mx, my) {
    global okno, aiPoleWejscie, aiPoleWynik, aiTryb, aiReportTyp, aiReportLogs, aiHistoria, aiCzatLog, przeciaganyAiScroll, optGeminiApiKey

    if (mId = "aiBtnClose") {
        OdtworzDzwiekUI("click")
        ZamknijModalOverlay(false)
    } else if (mId = "aiBtnKey") {
        OdtworzDzwiekUI("click")
        KonfigurujKluczGeminiGUI()
    } else if (mId = "aiBtnModel") {
        if (optGeminiApiKey = "")
            KonfigurujKluczGeminiGUI()
        else
            PrzelaczModelGemini()
    } else if (mId = "aiBtnGen") {
        if (aiTryb = "report")
            OtworzZgloszenieGitHub()
        else
            UruchomZapytanieAI(true, true)
    } else if (mId = "aiBtnFix") {
        rap := WykonajAutoNapraweAI()
        OdtworzDzwiekUI("update")
        txt := "AUTO-NAPRAWA YT NEXUS HUB`n`n"
        for it in rap.lista
            txt .= "  + " it "`n"
        txt .= "`nStan po naprawie:`n" SkanujSrodowiskoNaZywoAI(true, false).tekst
        UstawWynikAI(txt, "Auto-Naprawa zakończona (" rap.podsumowanie ")", "Wszystkie naprawy zastosowane i zapisane", false)
    } else if (mId = "aiBtnCopy") {
        KopiujPromptAI()
    } else if (mId = "aiBtnClear") {
        OdtworzDzwiekUI("click")
        AnulujZapytanieGeminiAsync()
        if (aiPoleWejscie)
            aiPoleWejscie.Value := ""
        if (aiTryb = "report") {
            OdswiezPodgladZgloszeniaAI()
        } else {
            aiHistoria := []
            aiCzatLog := ""
            aiTryb := "chat"
            UruchomZapytanieAI(false, false)
        }
        try aiPoleWejscie.Focus()
    } else if (mId = "aiScrIn" && aiPoleWejscie) {
        geo := ObliczGeometrieAI()
        przeciaganyAiScroll := "in"
        DllCall("SetCapture", "ptr", okno.Hwnd)
        PrzewinPoleAiDoPozycji(aiPoleWejscie.Hwnd, my, geo.inEditY, geo.inEditH, PobierzWidoczneLinieEdit(aiPoleWejscie.Hwnd, 5))
    } else if (mId = "aiScrOut" && aiPoleWynik) {
        geo := ObliczGeometrieAI()
        przeciaganyAiScroll := "out"
        DllCall("SetCapture", "ptr", okno.Hwnd)
        PrzewinPoleAiDoPozycji(aiPoleWynik.Hwnd, my, geo.outEditY, geo.outEditH, PobierzWidoczneLinieEdit(aiPoleWynik.Hwnd, 16))
    } else if (SubStr(mId, 1, 9) = "aiRepTyp_") {
        aiReportTyp := SubStr(mId, 10)
        OdtworzDzwiekUI("click")
        OdswiezPodgladZgloszeniaAI()
    } else if (mId = "aiRepLogs") {
        aiReportLogs := !aiReportLogs
        OdtworzDzwiekUI(aiReportLogs ? "on" : "off")
        OdswiezPodgladZgloszeniaAI()
    } else if (SubStr(mId, 1, 7) = "aiMode_") {
        nowyTryb := SubStr(mId, 8)
        aiTryb := nowyTryb
        OdtworzDzwiekUI(nowyTryb = "report" ? "theme" : "preset")
        if (nowyTryb = "chat" && aiCzatLog != "")
            UstawWynikAI(aiCzatLog, "Wrócono do rozmowy AI", "Asystent • historia: " (aiHistoria.Length // 2) " tur", true)
        else if (nowyTryb = "report")
            OdswiezPodgladZgloszeniaAI()
        else
            UruchomZapytanieAI(false, false)
    } else if (SubStr(mId, 1, 6) = "aiQck_") {
        qId := SubStr(mId, 7)
        switch qId {
            case "scan":
                aiTryb := "diag"
                UruchomZapytanieAI(true, false)
            case "film":
                resF := ZastosujProfilAI("filmowy")
                OdtworzDzwiekUI("update")
                DopiszDoCzatuAI("Tryb filmowy", resF, "Zastosowano profil filmowy", "Smart Profile")
                aiTryb := "chat"
            case "theme":
                resM := WykonajPojedynczaAkcjeAI("THEME", "random")
                OdtworzDzwiekUI("theme")
                DopiszDoCzatuAI("Losuj motyw", resM " (zastosowano i zapisano)", "Wylosowano nowy motyw!", "Smart Action")
                aiTryb := "chat"
            case "report":
                aiTryb := "report"
                OdtworzDzwiekUI("theme")
                OdswiezPodgladZgloszeniaAI()
                if aiPoleWejscie
                    try aiPoleWejscie.Focus()
        }
    }
}

FormatujCzas(sek) {
    godz := sek // 3600
    minuty := Mod(sek // 60, 60)
    s := Mod(sek, 60)
    if (godz > 0)
        return Format("{}:{:02}:{:02}", godz, minuty, s)
    return Format("{}:{:02}", minuty, s)
}
