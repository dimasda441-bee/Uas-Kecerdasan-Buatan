@echo off
REM ============================================================
REM  Aktifkan jalur USB: HP -> backend di laptop (port 5000)
REM  Jalankan file ini SETIAP kali HP dicabut/colok ulang
REM  atau saat aplikasi error "Tidak dapat terhubung ke server".
REM ============================================================
setlocal

set "ADB=adb"
where adb >nul 2>nul
if errorlevel 1 set "ADB=C:\Users\DIMAS\AppData\Local\Android\Sdk\platform-tools\adb.exe"

echo [1/2] Cek perangkat...
"%ADB%" devices

echo.
echo [2/2] Memasang jalur USB (tcp:5000)...
"%ADB%" reverse tcp:5000 tcp:5000

echo.
echo Daftar reverse aktif:
"%ADB%" reverse --list

echo.
echo Selesai. Pastikan backend berjalan:  python backend\app.py
pause
