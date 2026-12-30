@echo off
setlocal

rem Deploy Qt runtime next to build\Release\aurora_hub.exe.
rem If windeployqt is not on PATH, set QTDIR to your Qt MSVC kit first:
rem   set QTDIR=C:\Qt\6.8.1\msvc2022_64

set "ROOT=%~dp0.."
set "EXE=%ROOT%\build\Release\aurora_hub.exe"
set "QMLDIR=%ROOT%\qml"

if not exist "%EXE%" (
    echo Aurora Hub executable not found: "%EXE%"
    echo Build it first:
    echo   cmake -B build -G "Visual Studio 17 2022" -A x64
    echo   cmake --build build --config Release
    exit /b 1
)

set "WINDEPLOYQT="
if defined QTDIR (
    if exist "%QTDIR%\bin\windeployqt.exe" set "WINDEPLOYQT=%QTDIR%\bin\windeployqt.exe"
)
if not defined WINDEPLOYQT (
    for /f "delims=" %%I in ('where windeployqt.exe 2^>nul') do if not defined WINDEPLOYQT set "WINDEPLOYQT=%%I"
)
if not defined WINDEPLOYQT (
    echo windeployqt.exe was not found.
    echo Set QTDIR to your Qt kit, for example: set QTDIR=C:\Qt\6.8.1\msvc2022_64
    exit /b 1
)

echo Using "%WINDEPLOYQT%"
"%WINDEPLOYQT%" --release --qmldir "%QMLDIR%" "%EXE%"
if errorlevel 1 exit /b %errorlevel%

if exist "%ROOT%\LICENSES.txt" copy /Y "%ROOT%\LICENSES.txt" "%ROOT%\build\Release\LICENSES.txt" >nul

echo Deployed to "%ROOT%\build\Release"
endlocal
