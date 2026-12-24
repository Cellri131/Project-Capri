@echo off
REM Lance Capri en arriere-plan (sans fenetre console)
cd /d "%~dp0"
if exist "%~dp0.capri-env\Scripts\pythonw.exe" (
    start "" "%~dp0.capri-env\Scripts\pythonw.exe" "%~dp0assistant_vocal.py"
) else (
    start "" pythonw "%~dp0assistant_vocal.py"
)
