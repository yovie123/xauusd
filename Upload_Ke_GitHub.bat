@echo off
title Upload Animebot 3D iOS ke GitHub untuk Build IPA (KSign)
cd /d "%~dp0"

echo ==============================================================
echo   UPLOAD ANIMEBOT 3D KE GITHUB -> AUTO-BUILD FILE .IPA GRATIS
echo ==============================================================
echo.
echo LANGKAH PENTING:
echo 1. Buka https://github.com/new lalu buat repository BARU (kosong)
echo    misalnya beri nama: animebot-ipa
echo    (Jangan centang Add README / .gitignore)
echo 2. Salin URL REPOSITORY-nya (harus ada nama repo):
echo    Contoh BENAR : https://github.com/USERNAME/animebot-ipa.git
echo    Contoh SALAH : https://github.com/USERNAME
echo.
set /p REPO_URL=Masukkan URL repository GitHub Anda: 

if "%REPO_URL%"=="" (
    echo [ERROR] URL repository tidak boleh kosong!
    pause
    exit /b 1
)

powershell -NoProfile -Command "if ('%REPO_URL%' -notmatch '^https://github\.com/[^/]+/[^/]+') { exit 1 }"
if errorlevel 1 (
    echo.
    echo [ERROR] Format URL salah! Pastikan bentuknya:
    echo   https://github.com/USERNAME/NAMA-REPO.git
    echo.
    pause
    exit /b 1
)

if not exist ".git" (
    git init
)

git config user.name >nul 2>&1
if errorlevel 1 git config user.name "Animebot Builder"
git config user.email >nul 2>&1
if errorlevel 1 git config user.email "builder@animebot.local"

git branch -M main
git add .
git diff --cached --quiet
if errorlevel 1 (
    git commit -m "Build Animebot 3D iOS app (ID/EN/KR)"
    if errorlevel 1 (
        echo [ERROR] Gagal membuat commit Git.
        pause
        exit /b 1
    )
)

git remote remove origin 2>nul
git remote add origin "%REPO_URL%"

echo.
echo Mengupload Animebot 3D ke %REPO_URL% ...
echo (Jika muncul jendela login GitHub di browser, klik Sign in / Authorize)
echo.
git push -u origin main --force
if errorlevel 1 (
    echo.
    echo [ERROR] Upload gagal!
    echo Pastikan:
    echo  - Repository "%REPO_URL%" sudah dibuat di https://github.com/new
    echo  - Sudah login akun GitHub saat diminta.
    echo.
    pause
    exit /b 1
)

echo.
echo ==============================================================
echo BERHASIL TERUPLOAD!
echo 1. Buka %REPO_URL% di browser (atau Safari iPhone)
echo 2. Klik tab "Actions" -^> pilih "Build Animebot IPA (Unsigned for KSign)"
echo 3. Tunggu ~3-5 menit hingga centang hijau (Success)
echo 4. Scroll ke bawah -^> download Artifact "Animebot-IPA"
echo 5. Unzip untuk dapat Animebot.ipa -^> Sign ^& Install di KSign!
echo ==============================================================
pause
