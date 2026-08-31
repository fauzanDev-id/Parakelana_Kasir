@echo off
title Parakelana Kasir Launcher
color 0A
echo =========================================================
echo       PARAKELANA KASIR - LAUNCHER
echo =========================================================
echo.
echo [1/4] Menyiapkan environment variable...
set ANDROID_HOME=C:\Users\fauza\AppData\Local\Android\Sdk
set PATH=%PATH%;D:\flutter\bin;%ANDROID_HOME%\platform-tools

echo [2/4] Mengecek emulator yang sedang berjalan...
adb devices 2>nul | findstr "emulator" >nul
if %errorlevel%==0 (
    echo        Emulator sudah berjalan!
    goto WAIT_BOOT
)

echo [3/4] Membuka Emulator Android...
start "" "%ANDROID_HOME%\emulator\emulator.exe" -avd Medium_Phone_API_36.1

:WAIT_BOOT
echo.
echo =========================================================
echo Menunggu emulator siap...
echo (Proses ini bisa memakan waktu 1-2 menit)
echo =========================================================

:WAIT_LOOP
timeout /t 5 /nobreak >nul
adb devices 2>nul | findstr "device" | findstr /v "List" >nul
if %errorlevel% neq 0 (
    echo        Masih menunggu emulator...
    goto WAIT_LOOP
)

echo.
echo        Emulator sudah siap!
echo.

REM Tunggu sebentar agar emulator benar-benar stabil
timeout /t 10 /nobreak >nul

echo [4/4] Menjalankan Aplikasi Flutter ke Emulator...
flutter run
echo.
echo =========================================================
echo Aplikasi selesai. Tekan tombol apa saja untuk menutup.
echo =========================================================
pause
