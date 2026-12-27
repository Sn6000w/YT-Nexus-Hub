@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title YT Nexus Hub v3.7.5 - Publikacja na GitHub

echo ============================================================
echo   YT Nexus Hub v3.7.5 - Publikacja repozytorium i wydania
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
git commit -m "Release v3.7.5"
git tag -f v3.7.5
git push -u origin main --tags
if errorlevel 1 (
    echo [BLAD] Nie udalo sie wyslac zmian na GitHub. Sprawdz logowanie Git.
    pause
    exit /b 1
)

echo.
echo [INFO] Wyslano galaz main oraz tag v3.7.5.
echo GitHub Actions (.github/workflows/release.yml) automatycznie zbuduje
echo paczke "YT Nexus 3.7.5.zip" i opublikuje ja w zakladce Releases!
echo.
where gh >nul 2>&1
if not errorlevel 1 (
    gh run list --limit 3
)
echo.
echo [OK] Zakonczono publikacje v3.7.5.
pause
exit /b 0
