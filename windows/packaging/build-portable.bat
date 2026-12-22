@echo off
rem Baut die portable Windows-Version. Doppelklick genuegt.
rem ExecutionPolicy Bypass gilt nur fuer dieses eine Skript, nicht systemweit.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-portable.ps1"
pause
