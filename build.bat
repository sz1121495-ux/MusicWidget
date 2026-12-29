@echo off
cd /d "%~dp0"
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
"%CSC%" /nologo /target:winexe /codepage:65001 /r:System.Windows.Forms.dll /r:System.Drawing.dll /win32icon:src\icon.ico /resource:src\Widget.ps1,s /out:MusicWidget_Setup.exe src\App.cs
pause
