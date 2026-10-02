@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Cyberfox Environment Setup

set "folder=%~dp0Cyberfox Portable"
set "cyberfox_url=https://github.com/sahmsec/cyberfox/releases/download/v1.0/CyberfoxPortable.zip"
set "cyberfox_zip=%folder%\CyberfoxPortable.zip"
set "cyberfox_zip_temp=%folder%\CyberfoxPortable.zip.download"
set "password=aws"

rem Pin the official 64-bit WinRAR installer and its SHA-256 checksum.
set "winrar_url=https://www.rarlab.com/rar/winrar-x64-723.exe"
set "winrar_sha256=8FF0DAF3ED564CC743C0E23FF2E253997FFC74460F9673F0B6DD037B2DB4CE7B"
set "winrar_installer=%TEMP%\cyberfox-winrar-723-%RANDOM%.exe"

echo =============================================
echo Cyberfox Environment Setup
echo =============================================

if not exist "%folder%\" mkdir "%folder%"
if not exist "%folder%\" (
    echo [ERROR] Could not create "%folder%".
    exit /b 1
)

call :find_winrar
if defined winrar_exe goto :have_winrar

if /I "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 (
    echo [ERROR] Automatic WinRAR installation requires 64-bit Windows.
    exit /b 1
)

echo [STEP] WinRAR was not found. Downloading WinRAR 7.23...
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { Invoke-WebRequest -UseBasicParsing -Uri $env:winrar_url -OutFile $env:winrar_installer } catch { Write-Error $_; exit 1 }"
if errorlevel 1 goto :winrar_download_error
if not exist "%winrar_installer%" goto :winrar_download_error

echo [STEP] Verifying WinRAR installer...
powershell.exe -NoProfile -Command "try { if ((Get-FileHash -LiteralPath $env:winrar_installer -Algorithm SHA256).Hash -ne $env:winrar_sha256) { exit 1 } } catch { exit 1 }"
if errorlevel 1 (
    del /f /q "%winrar_installer%" >nul 2>&1
    echo [ERROR] WinRAR installer checksum did not match. Installation stopped.
    exit /b 1
)

echo [STEP] Installing WinRAR...
start "" /wait "%winrar_installer%" -s1
set "install_exit=%errorlevel%"
del /f /q "%winrar_installer%" >nul 2>&1
if not "%install_exit%"=="0" (
    echo [ERROR] WinRAR installer failed with code %install_exit%.
    exit /b 1
)

call :find_winrar
if not defined winrar_exe (
    echo [ERROR] WinRAR installation finished, but WinRAR.exe was not found.
    exit /b 1
)

:have_winrar
echo [INFO] Using "%winrar_exe%".

echo [STEP] Downloading Cyberfox package...
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { Invoke-WebRequest -UseBasicParsing -Uri $env:cyberfox_url -OutFile $env:cyberfox_zip_temp; if ((Get-Item -LiteralPath $env:cyberfox_zip_temp).Length -eq 0) { throw 'Downloaded file is empty.' } } catch { Write-Error $_; exit 1 }"
if errorlevel 1 goto :cyberfox_download_error
move /y "%cyberfox_zip_temp%" "%cyberfox_zip%" >nul
if errorlevel 1 (
    echo [ERROR] Could not save the downloaded Cyberfox package.
    exit /b 1
)

echo [STEP] Checking archive integrity and password...
start "" /wait "%winrar_exe%" t "-p%password%" "%cyberfox_zip%"
set "archive_exit=%errorlevel%"
if not "%archive_exit%"=="0" (
    echo [ERROR] Archive test failed with code %archive_exit%. The ZIP was kept for inspection.
    exit /b 1
)

echo [STEP] Extracting Cyberfox package...
start "" /wait "%winrar_exe%" x -o+ -y "-p%password%" "%cyberfox_zip%" "%folder%\"
set "extract_exit=%errorlevel%"
if not "%extract_exit%"=="0" (
    echo [ERROR] Extraction failed with code %extract_exit%. The ZIP was kept for inspection.
    exit /b 1
)

del /f /q "%cyberfox_zip%" >nul 2>&1
if exist "%cyberfox_zip%" echo [WARNING] Extraction succeeded, but the ZIP could not be deleted.
echo [SUCCESS] Cyberfox extracted to "%folder%".
start "" explorer.exe "%folder%"
exit /b 0

:winrar_download_error
del /f /q "%winrar_installer%" >nul 2>&1
echo [ERROR] WinRAR could not be downloaded.
exit /b 1

:cyberfox_download_error
del /f /q "%cyberfox_zip_temp%" >nul 2>&1
echo [ERROR] Cyberfox could not be downloaded.
exit /b 1

:find_winrar
set "winrar_exe="
rem Query both registry views and both machine and user App Paths entries.
for %%K in ("HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\WinRAR.exe" "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\WinRAR.exe") do for %%V in (64 32) do for /f "tokens=2,*" %%A in ('reg query "%%~K" /ve /reg:%%V 2^>nul') do if /I "%%A"=="REG_SZ" if not defined winrar_exe if exist "%%B" set "winrar_exe=%%B"
if defined winrar_exe exit /b 0

rem Some installations record their installation directory in this key.
for %%K in ("HKLM\SOFTWARE\WinRAR" "HKCU\SOFTWARE\WinRAR") do for %%V in (64 32) do for /f "tokens=2,*" %%A in ('reg query "%%~K" /v Path /reg:%%V 2^>nul') do if /I "%%A"=="REG_SZ" if not defined winrar_exe if exist "%%B\WinRAR.exe" set "winrar_exe=%%B\WinRAR.exe"
if defined winrar_exe exit /b 0

for %%D in ("%ProgramFiles%" "%ProgramFiles(x86)%") do if not defined winrar_exe if exist "%%~D\WinRAR\WinRAR.exe" set "winrar_exe=%%~D\WinRAR\WinRAR.exe"
if defined winrar_exe exit /b 0

for /f "delims=" %%F in ('where.exe WinRAR.exe 2^>nul') do if not defined winrar_exe if exist "%%F" set "winrar_exe=%%F"
exit /b 0
