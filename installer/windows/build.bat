@echo off
rem Glyde. Designed and made by Arham Shah. (c) 2026 Arham Shah.
rem Builds GlydeInstaller.exe, the app that installs the Glyde parts, with the C# compiler that comes with Windows.
rem Every part is packed inside the app, so it downloads nothing.
rem
rem   build.bat                                     free edition: the lock screen only (this is what goes on GitHub)
rem   set EDITION=full & set PAID_PARTS=C:\path & build.bat
rem                                                 full edition: also packs the paid parts, for Gumroad and testers.
rem                                                 PAID_PARTS holds Glyde-Clock-Windows.zip and Glyde-Widgets-Windows.zip.
rem                                                 Never put the full edition or the paid zips on GitHub.
rem
rem The lock screen zip is made from ..\..\lockscreen, or taken from LOCKSCREEN_ZIP if that is set.
setlocal
cd /d "%~dp0"
set FW=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319
if not exist "%FW%\csc.exe" set FW=%WINDIR%\Microsoft.NET\Framework\v4.0.30319
if not exist "%FW%\csc.exe" (
  echo Could not find csc.exe. It comes with the .NET Framework 4, which is part of Windows 10 and 11.
  exit /b 1
)
if exist build rmdir /s /q build
mkdir build
if defined LOCKSCREEN_ZIP (
  copy /y "%LOCKSCREEN_ZIP%" build\part-lockscreen.zip >nul
) else (
  powershell -NoProfile -Command "$s='build\Glyde-Lockscreen'; New-Item -ItemType Directory -Force $s | Out-Null; Copy-Item -Recurse ..\..\lockscreen\images,..\..\lockscreen\today.html,..\..\lockscreen\set-windows-lockscreen.ps1,..\..\lockscreen\README.md,..\..\LICENSE $s; Compress-Archive -Force -Path $s -DestinationPath build\part-lockscreen.zip"
)
if errorlevel 1 exit /b 1
set RES=/resource:pictures\wallpaper.png,wallpaper.png /resource:pictures\screensaver.png,screensaver.png /resource:pictures\widgets.png,widgets.png /resource:pictures\lockscreen.png,lockscreen.png /resource:build\part-lockscreen.zip,part-lockscreen.zip
set DEF=
set OUT=build\GlydeInstaller.exe
if /i "%EDITION%"=="full" (
  if not defined PAID_PARTS ( echo Set PAID_PARTS to the folder with the paid zips. & exit /b 1 )
  if not exist "%PAID_PARTS%\Glyde-Clock-Windows.zip" ( echo Missing %PAID_PARTS%\Glyde-Clock-Windows.zip & exit /b 1 )
  if not exist "%PAID_PARTS%\Glyde-Widgets-Windows.zip" ( echo Missing %PAID_PARTS%\Glyde-Widgets-Windows.zip & exit /b 1 )
  set DEF=/define:FULL
  set OUT=build\GlydeInstaller-Full.exe
)
if /i "%EDITION%"=="full" set RES=%RES% /resource:"%PAID_PARTS%\Glyde-Clock-Windows.zip",part-screensaver.zip /resource:"%PAID_PARTS%\Glyde-Widgets-Windows.zip",part-widgets.zip
"%FW%\csc.exe" /nologo /target:winexe /optimize+ %DEF% /out:%OUT% /win32icon:GlydeInstaller.ico /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll %RES% GlydeInstaller.cs
if errorlevel 1 exit /b 1
echo Built %OUT%
