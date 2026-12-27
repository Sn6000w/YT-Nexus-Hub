@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title YT Nexus Hub v3.7.0 - Publikacja na GitHub

echo ============================================================
echo   YT Nexus Hub v3.7.0 - Publikacja repozytorium i wydania
echo ============================================================
echo.

where git >nul 2>&1
if errorlevel 1 (
    echo [BLAD] Nie znaleziono narzedzia Git. Zainstaluj Git z https://git-scm.com/
    pause
    exit /b 1
)

if not exist ".git" (
    echo Podaj adres swojego publicznego repozytorium GitHub
    echo np. https://github.com/Sn6000w/YT-Nexus-Hub.git
    set /p "REPO_URL=> "
    if not defined REPO_URL (
        echo [INFO] Anulowano.
        pause
        exit /b 0
    )
    git init
    git branch -M main
    git remote add origin "%REPO_URL%"
)

git add -A
git commit -m "Release v3.7.0"
git push -u origin main
if errorlevel 1 (
    echo [BLAD] Nie udalo sie wyslac zmian na GitHub. Sprawdz logowanie Git.
    pause
    exit /b 1
)

where gh >nul 2>&1
if not errorlevel 1 (
    if exist "YT Nexus 3.7.0.zip" (
        echo Tworzenie GitHub Release v3.7.0...
        gh release create v3.7.0 "YT Nexus 3.7.0.zip" --title "YT Nexus Hub v3.7.0" --notes "Wydanie v3.7.0"
    )
) else (
    echo.
    echo [INFO] Pliki wyslane na galaz main!
    echo Mozesz teraz na GitHubie kliknac Releases -^> Draft a new release ^(tag: v3.7.0^)
    echo i wrzucic plik "YT Nexus 3.7.0.zip" ^(aplikacja wykryje go automatycznie^).
)

echo.
echo [OK] Zakonczono publikacje v3.7.0.
pause
exit /b 0
