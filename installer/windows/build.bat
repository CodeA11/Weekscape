@echo off
rem Weekscape. Designed and made by Arham Shah. (c) 2026 Arham Shah.
rem Builds WeekscapeInstaller.exe, the app that installs the Weekscape parts, with the C# compiler that comes with Windows.
setlocal
cd /d "%~dp0"
set FW=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319
if not exist "%FW%\csc.exe" set FW=%WINDIR%\Microsoft.NET\Framework\v4.0.30319
if not exist "%FW%\csc.exe" (
  echo Could not find csc.exe. It comes with the .NET Framework 4, which is part of Windows 10 and 11.
  exit /b 1
)
if not exist build mkdir build
rem RELEASE_BASE is where the app downloads parts from, for example https://github.com/USER/weekscape/releases/latest/download
if defined RELEASE_BASE (
  powershell -NoProfile -Command "(Get-Content -Raw -Encoding UTF8 WeekscapeInstaller.cs) -replace '__RELEASE_BASE__', $env:RELEASE_BASE | Set-Content -Encoding UTF8 build\src.cs"
) else (
  copy /y WeekscapeInstaller.cs build\src.cs >nul
)
"%FW%\csc.exe" /nologo /target:winexe /optimize+ /out:build\WeekscapeInstaller.exe /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /resource:pictures\wallpaper.png,wallpaper.png /resource:pictures\screensaver.png,screensaver.png /resource:pictures\widgets.png,widgets.png /resource:pictures\lockscreen.png,lockscreen.png build\src.cs
if errorlevel 1 exit /b 1
echo Built build\WeekscapeInstaller.exe
